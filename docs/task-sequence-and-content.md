# Task sequences and content

## In-place upgrade task sequence stalls while copying the WIM
Run [`Get-SmstsErrors.ps1`](../scripts/Get-SmstsErrors.ps1) on the device. Then:
| Check | Where |
|---|---|
| Is it downloading or stuck? | `smsts.log` (download progress), `ContentTransferManager.log`, `DataTransferService.log`, `CAS.log` |
| Package distributed to a DP in the device's **boundary group**? | Console → Monitoring → Distribution Status → Content Status; `LocationServices.log` |
| Free disk space for the WIM + upgrade (dozens of GB) | `Get-PSDrive C` |
| Deployment option: *Download all content locally before starting* vs *Download content locally when needed* | TS deployment properties |
| BITS throttling / client settings | Client settings → BITS; network throughput |
| AV scanning the ccmcache | Exclusions for `%windir%\ccmcache` |
| Cache size too small | Client cache size vs WIM size |
| Wrong/corrupt content | Redistribute; validate content on DP |

## Feature update content grew past 300 GB
Feature updates (and the old upgrade WIMs) are large; ADRs and manual deployments keep adding packages.
1. Run [`Get-ContentSourceReport.ps1`](../scripts/Get-ContentSourceReport.ps1) on the source share → which folders are biggest and oldest.
2. In the console: **Software Library → Software Updates → Deployment Packages** → sort by size; find packages for versions no longer deployed.
3. Expire / remove superseded and no-longer-needed updates from software update groups; let the **WSUS / SUP clean-up** run.
4. Delete deployment packages and old OS upgrade packages you no longer target (remove from DPs first).
5. Long term: move feature updates to **WUfB / Intune feature update profiles** (part of the Windows Update workload) and stop downloading them into SCCM.

Never delete source folders that a package still references; check package references first.
