#requires -Version 7.2
[CmdletBinding()]
param([string]$Snapshot="$PSScriptRoot/sample/lab.json",[string]$OutputRoot="$PSScriptRoot/reports")
$ErrorActionPreference='Stop'
$s=Get-Content -LiteralPath $Snapshot -Raw | ConvertFrom-Json
foreach ($k in 'verifiedDomains','users','servers') {
 if ($s.$k -isnot [array] -or !$s.$k.Count) {throw "Missing or empty collection: $k"}
}
function Is-Address($v) {return ($v -is [string] -and $v -match '^[^@\s]+@[^@\s]+\.[^@\s]+$')}
function Finding($target,$code,$action) {
 [pscustomobject]@{Target=$target;Check=$code;Action=$action}
}
$upns=@{}; $aliases=@{}; $ids=@{}; $servers=@{}
foreach ($d in $s.verifiedDomains) {
 if ($d -isnot [string] -or $d -notmatch '^[a-z0-9][a-z0-9.-]*\.[a-z0-9-]+$') {throw 'Invalid verified domain'}
}
$issues=@(
 foreach ($u in $s.users) {
  if ($u.id -isnot [string] -or !$u.id.Trim() -or $ids.ContainsKey($u.id)) {throw 'Invalid or duplicate user ID'}
  $ids[$u.id]=$true
  if (!(Is-Address $u.upn)) { Finding $u.id UPN_FORMAT 'Check the sign-in name' }
  else {
   if ($s.verifiedDomains -notcontains ($u.upn.Split('@')[1])) {Finding $u.id UPN_SUFFIX 'Confirm a verified sign-in suffix'}
   if ($upns.ContainsKey($u.upn)) {Finding $u.id UPN_DUPLICATE "Compare with $($upns[$u.upn])"} else {$upns[$u.upn]=$u.id}
  }
  if ($u.smtp -isnot [array]) {throw 'SMTP must be an array of plain addresses'}
  foreach ($address in $u.smtp) {
   if (!(Is-Address $address)) {Finding $u.id SMTP_FORMAT 'Supply a plain SMTP address'; continue}
   if ($aliases.ContainsKey($address) -and $aliases[$address] -ne $u.id) {Finding $u.id SMTP_DUPLICATE "Compare with $($aliases[$address])"}
   else {$aliases[$address]=$u.id}
  }
 }
 foreach ($node in $s.servers) {
  if ($node.name -isnot [string] -or !$node.name.Trim() -or $servers.ContainsKey($node.name)) {throw 'Invalid or duplicate server name'}
  $servers[$node.name]=$true
  if ($node.staging -isnot [bool]) {throw 'Server staging state must be true or false'}
  foreach ($k in 'scheduler','phsConfigured') {
   if ($node.$k -isnot [bool] -or !$node.$k) {Finding $node.name $k 'Confirm configuration against the reference design'}
  }
  if (!$node.staging -and ($node.exportHealthy -isnot [bool] -or !$node.exportHealthy)) {Finding $node.name EXPORT 'Review connector run history'}
 }
 if (@($s.servers | Where-Object {$_.staging -eq $false}).Count -ne 1) {Finding Tenant ACTIVE_COUNT 'Confirm exactly one active server'}
 if (@($s.servers | Where-Object {$_.staging -eq $true}).Count -lt 1) {Finding Tenant STANDBY 'Review the recovery design'}
 foreach ($k in 'dnsResolution','gpoReview','phsPilot','scopeApproved','stagingParity') {
  if ($s.evidence.$k -isnot [bool] -or !$s.evidence.$k) {Finding Evidence $k 'Verify and record evidence before approval'}
 }
)
$status=if ($issues.Count) {'HOLD'} else {'HUMAN REVIEW'}
$dir=Join-Path $OutputRoot ([guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir -Force | Out-Null
if ($issues.Count) {
 $issues | ForEach-Object {
  $row=[ordered]@{}
  foreach ($k in 'Target','Check','Action') {
   $v=[string]$_.$k
   if ($v -match '^[\s\p{C}]*[=+@-]') {$v="'$v"}
   $row[$k]=$v
  }
  [pscustomobject]$row
 } | Export-Csv -LiteralPath "$dir/Findings.csv" -Encoding utf8BOM
} else {'Target,Check,Action' | Set-Content "$dir/Findings.csv"}
& {
 '<!doctype html><html lang="en"><meta charset="utf-8"><title>Hybrid identity review</title><style>body{font:16px system-ui;background:#edf4f6;color:#153650;margin:5%}h1,th{background:#13334d;color:white;padding:18px}table{background:white;width:100%;border-collapse:collapse}td{padding:14px;border-bottom:1px solid #adc7d3}th{text-align:left}</style>'
 "<h1>Hybrid identity readiness</h1><h2>$status | $($issues.Count) findings</h2><p>$($s.users.Count) users and $($s.servers.Count) servers in supplied snapshot. No live checks performed.</p>"
 '<table><tr><th>Target</th><th>Check</th><th>Action</th></tr>'
 foreach ($r in $issues) {
  '<tr>'
  foreach ($c in 'Target','Check','Action') {"<td>$([Net.WebUtility]::HtmlEncode([string]$r.$c))</td>"}
  '</tr>'
 }
 '</table></html>'
} | Set-Content -LiteralPath "$dir/Review.html" -Encoding utf8
[pscustomobject]@{Decision=$status;Count=$issues.Count;Checks=@($issues.Check);Report=(Resolve-Path -LiteralPath "$dir/Review.html").Path}
