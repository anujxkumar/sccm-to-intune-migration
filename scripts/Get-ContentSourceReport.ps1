<#
.SYNOPSIS
  Size the folders of a content source share (or DP content library parent) to find what is filling the disk.
.EXAMPLE
  .\Get-ContentSourceReport.ps1 -Path \\cm01\Sources$\SoftwareUpdates -Depth 1 | Sort-Object SizeGB -Descending | Select -First 25
#>
param(
    [Parameter(Mandatory)] [string] $Path,
    [int] $Depth = 1
)
$folders = Get-ChildItem $Path -Directory -Depth ($Depth - 1) -ErrorAction SilentlyContinue
foreach ($f in $folders) {
    $files = Get-ChildItem $f.FullName -File -Recurse -ErrorAction SilentlyContinue
    $size = ($files | Measure-Object Length -Sum).Sum
    $newest = ($files | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime
    [pscustomobject]@{
        Folder   = $f.FullName
        SizeGB   = [math]::Round($size / 1GB, 2)
        Files    = $files.Count
        Newest   = $newest
        AgeDays  = if ($newest) { [int]((Get-Date) - $newest).TotalDays } else { $null }
    }
}
