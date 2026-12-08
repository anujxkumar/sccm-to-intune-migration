<#
.SYNOPSIS
  Client-side view of co-management: SCCM client, MDM enrollment, join state and the latest workload flags.
  Run as admin on the device (or via Invoke-Command).
#>
$o = [ordered]@{}
$o.Computer = $env:COMPUTERNAME
$svc = Get-Service CcmExec -ErrorAction SilentlyContinue
$o.SccmClient = if ($svc) { $svc.Status } else { 'Not installed' }
$o.SccmVersion = (Get-CimInstance -Namespace root\ccm -ClassName SMS_Client -ErrorAction SilentlyContinue).ClientVersion
$o.SiteCode = (Get-CimInstance -Namespace root\ccm -ClassName SMS_Authority -ErrorAction SilentlyContinue).Name

$ds = dsregcmd /status
function DS($k) { (($ds | Select-String "^\s*$k\s*:") -replace '.*:\s*', '').Trim() }
$o.AzureAdJoined  = DS 'AzureAdJoined'
$o.DomainJoined   = DS 'DomainJoined'
$o.TenantName     = DS 'TenantName'
$o.MdmUrl         = DS 'MdmUrl'

$enr = Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Enrollments' -ErrorAction SilentlyContinue | ForEach-Object { Get-ItemProperty $_.PSPath } |
    Where-Object { $_.ProviderID -eq 'MS DM Server' -and $_.EnrollmentState -eq 1 }
$o.IntuneEnrolled = [bool]$enr
$o.EnrollmentUPN = ($enr | Select-Object -First 1).UPN

$log = Join-Path $env:windir 'CCM\Logs\CoManagementHandler.log'
if (Test-Path $log) {
    $m = Select-String -Path $log -Pattern 'workloadFlags\s+(\d+)' | Select-Object -Last 1
    if ($m) {
        $flags = [int]$m.Matches[0].Groups[1].Value
        $o.WorkloadFlags = $flags
        # Values commonly referenced in the co-management logs. Confirm against your build's documentation.
        $map = [ordered]@{ 2 = 'Compliance'; 4 = 'ResourceAccess'; 8 = 'DeviceConfiguration'; 16 = 'WindowsUpdate'; 32 = 'EndpointProtection'; 64 = 'ClientApps'; 128 = 'OfficeClickToRun' }
        $o.IntuneWorkloads = ($map.GetEnumerator() | Where-Object { $flags -band $_.Key } | ForEach-Object Value) -join ', '
    }
    $o.CoMgmtLastLine = (Get-Content $log -Tail 1)
} else { $o.WorkloadFlags = 'CoManagementHandler.log not found' }
[pscustomobject]$o | Format-List
