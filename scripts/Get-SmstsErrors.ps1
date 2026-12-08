<#
.SYNOPSIS
  Find smsts*.log files in the usual locations and show errors and the last actions of the task sequence.
.EXAMPLE
  .\Get-SmstsErrors.ps1 -Last 40
#>
param([int] $Last = 30)
$paths = @(
    (Join-Path $env:windir 'CCM\Logs\SMSTSLog'),
    (Join-Path $env:windir 'CCM\Logs'),
    'C:\_SMSTaskSequence\Logs\Smstslog',
    'X:\Windows\Temp\SMSTSLog',
    (Join-Path $env:windir 'Temp\SMSTSLog')
)
$logs = foreach ($p in $paths) { if (Test-Path $p) { Get-ChildItem $p -Filter 'smsts*.log' -ErrorAction SilentlyContinue } }
if (-not $logs) { 'No smsts logs found.'; return }
foreach ($l in $logs | Sort-Object LastWriteTime) {
    ''
    "=== $($l.FullName)  ($([math]::Round($l.Length/1MB,1)) MB, $($l.LastWriteTime))"
    $text = Get-Content $l.FullName
    $err = $text | Select-String -Pattern 'Failed|failure|error|0x8[0-9A-Fa-f]{7}|exit code [1-9]' | Select-Object -Last $Last
    '--- errors / failures'
    $err | ForEach-Object { ($_.Line -replace '<!\[LOG\[', '' -replace '\]LOG\]!>.*', '').Trim() }
    '--- last lines'
    $text | Select-Object -Last 10 | ForEach-Object { ($_ -replace '<!\[LOG\[', '' -replace '\]LOG\]!>.*', '').Trim() }
}
''
'Also check: ContentTransferManager.log, DataTransferService.log, CAS.log, LocationServices.log in %windir%\CCM\Logs.'
