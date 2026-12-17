$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$tmp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $tmp | Out-Null
function Run-Case {
 $s | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "$tmp/input.json"
 & "$root/Assess.ps1" -Snapshot "$tmp/input.json" -OutputRoot $tmp
}
function Check($ok,$name) {if (!$ok) {throw "FAILED $name"}; "PASS $name"}
try {
 $s=Get-Content "$root/sample/lab.json" -Raw | ConvertFrom-Json
 $r=Run-Case
 Check ($r.Count -eq 3 -and $r.Decision -eq 'HOLD') 'sample'
 Check ($r.Checks -contains 'SMTP_DUPLICATE') 'case-insensitive address collision'
 Check ($r.Checks -contains 'UPN_SUFFIX') 'unknown suffix'
 Check ($r.Checks -contains 'phsPilot') 'missing evidence'
 $s.users[1].upn='kim@woodland.example'
 $s.users[1].smtp=@('kim@woodland.example')
 $s.evidence.phsPilot=$true
 $r=Run-Case
 Check ($r.Count -eq 0 -and $r.Decision -eq 'HUMAN REVIEW') 'clean fixture'
 $s.users[2].upn='KIM@woodland.example'
 Check ((Run-Case).Checks -contains 'UPN_DUPLICATE') 'duplicate UPN'
 $s.servers[1].staging=$false
 Check ((Run-Case).Checks -contains 'ACTIVE_COUNT') 'two active servers'
 Check ((Run-Case).Checks -contains 'STANDBY') 'missing standby'
 $s.servers[0].exportHealthy=$false
 Check ((Run-Case).Checks -contains 'EXPORT') 'failed export'
 $s.users[2].id='A01'
 $caught=$false
 try {Run-Case | Out-Null} catch {$caught=$_.Exception.Message -like '*duplicate user ID*'}
 Check $caught 'reject duplicate ID'
} finally {Remove-Item -LiteralPath $tmp -Recurse -Force}
