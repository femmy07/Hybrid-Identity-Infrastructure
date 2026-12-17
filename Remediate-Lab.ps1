#requires -Version 7.2
# Offline demonstration only. No changes to AD, Entra ID or actual PHS settings.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$folder = Join-Path $PSScriptRoot 'sample'
$source = Join-Path $folder 'lab.json'
$target = Join-Path $folder 'remediated.json'
if (Test-Path -LiteralPath $source -PathType Leaf) {
    $lab = Get-Content -LiteralPath $source -Raw | ConvertFrom-Json
} else {
    $lab = @'
{
  "verifiedDomains": [
    "woodland.example"
  ],
  "users": [
    {
      "id": "A01",
      "upn": "alex@woodland.example",
      "smtp": [
        "alex@woodland.example"
      ]
    },
    {
      "id": "A02",
      "upn": "kim@woodland.local",
      "smtp": [
        "ALEX@woodland.example"
      ]
    },
    {
      "id": "A03",
      "upn": "lee@woodland.example",
      "smtp": []
    }
  ],
  "servers": [
    {
      "name": "SYNC01",
      "staging": false,
      "scheduler": true,
      "phsConfigured": true,
      "exportHealthy": true
    },
    {
      "name": "SYNC02",
      "staging": true,
      "scheduler": true,
      "phsConfigured": true,
      "exportHealthy": true
    }
  ],
  "evidence": {
    "dnsResolution": true,
    "gpoReview": true,
    "phsPilot": null,
    "scopeApproved": true,
    "stagingParity": true
  }
}
'@ | ConvertFrom-Json
}
# Check the demo identity before changing the second user.
if ($lab.users -isnot [array] -or $lab.users.Count -lt 2 -or
    $lab.users[1].id -ne 'A02' -or $lab.users[1].upn -ne 'kim@woodland.local') {
    throw 'Expected the original A02 demo account in the second row. No file written.'
}
$lab.users[1].upn = 'kim@woodland.example'
$lab.users[1].smtp = @('kim@woodland.example')
$lab.evidence.phsPilot = $true
[void][IO.Directory]::CreateDirectory($folder)
$lab | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $target -Encoding utf8
Write-Host "Saved simulated remediation to $target"
