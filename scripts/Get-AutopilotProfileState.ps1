<#
.SYNOPSIS
  Show the Autopilot profile the device received (from the local diagnostics registry), especially the join method.
  Works at OOBE (Shift+F10 → powershell) and after setup.
#>
$k = 'HKLM:\SOFTWARE\Microsoft\Provisioning\Diagnostics\Autopilot'
if (-not (Test-Path $k)) { 'No Autopilot diagnostics on this device (no profile downloaded).'; return }
$a = Get-ItemProperty $k
$join = switch ($a.CloudAssignedDomainJoinMethod) { 0 { 'Microsoft Entra join' } 1 { 'Microsoft Entra hybrid join' } default { "unknown ($($a.CloudAssignedDomainJoinMethod))" } }
[pscustomobject]@{
    ProfileName      = $a.DeploymentProfileName
    JoinMethod       = $join
    Tenant           = $a.CloudAssignedTenantDomain
    TenantId         = $a.CloudAssignedTenantId
    ForcedEnrollment = $a.CloudAssignedForcedEnrollment
    OobeConfig       = $a.CloudAssignedOobeConfig
    ZtdId            = $a.ZtdRegistrationId
    AutopilotDisabled = $a.IsAutopilotDisabled
} | Format-List
if ($a.CloudAssignedDomainJoinMethod -ne 1) { Write-Warning 'Not a hybrid profile. Check profile assignment / group targeting in Intune, then reset the device after the profile shows Assigned.' }
