# Configuration Manager (SCCM / MECM) to Intune

> **Use this when:** an estate managed by Configuration Manager is moving to Intune: co-management first, workloads switched in stages, new devices through Autopilot, apps repackaged as Win32, and finally SCCM retired.
> **Platforms:** Configuration Manager current branch, Microsoft Intune, Entra hybrid join, Intune Connector for Active Directory, Windows Autopilot, Windows 10/11  ·  **Effort:** months (pilot 200 devices → waves of thousands)  ·  **Risk:** Medium–High
>
> **Try it:** [Interactive simulation: Challenge: device enrollment troubleshooting](https://anujxkumar.github.io/challenge-autopilot.html), practise the console steps in a safe, modelled environment.

> [!NOTE]
> **In plain words:** Many companies manage their PCs with Configuration Manager (SCCM), which needs servers on site. Intune does the same job from the cloud. This guide moves across in safe stages: both tools run side by side, jobs move to Intune one at a time, new PCs set themselves up with Autopilot, and SCCM is finally retired.
>
> **Who it helps:** Organisations modernising how they manage PCs.  
> **What you end up with:** PCs managed from the cloud, and the SCCM servers switched off.  
> **Real-world size:** Months: a pilot of about 200 devices, then waves of thousands.

**At a glance**

```mermaid
flowchart LR
  A["Configuration Manager<br/>estate"] --> B["Co-management"]
  B --> C["Move workloads<br/>to Intune one by one"]
  C --> D["Apps, policies,<br/>updates in Intune"]
  D --> E["Retire ConfigMgr<br/>client"]
```

## See it in action

[![Troubleshooting challenge: Autopilot devices showing 'Not assigned' in Intune](https://anujxkumar.github.io/assets/shot-autopilot-challenge.jpg)](https://anujxkumar.github.io/challenge-autopilot.html)

*Troubleshooting challenge: Autopilot devices showing 'Not assigned' in Intune. The simulation uses a fictional company (Contoso) and runs in your browser. [Try it yourself](https://anujxkumar.github.io/challenge-autopilot.html) (free, no sign-up).*

## Contents
- [Repository contents](#repository-contents)
- [1. Overview & scope](#1-overview--scope)
- [2. Review / discovery](#2-review--discovery)
- [3. Planning](#3-planning)
- [4. Deployment / configuration](#4-deployment--configuration)
- [5. Validation & testing](#5-validation--testing)
- [6. Rollback](#6-rollback)
- [7. Findings & exceptions (issues met in delivery)](#7-findings--exceptions-issues-met-in-delivery)
- [8. Lessons learned](#8-lessons-learned)
- [9. Close-out](#9-close-out)
- [References](#references)

## Repository contents
| Path | What it is |
|---|---|
| [`docs/workload-plan.md`](docs/workload-plan.md) | Order to switch the 7 co-management workloads, pilot collections, go/no-go per workload |
| [`docs/hybrid-autopilot.md`](docs/hybrid-autopilot.md) | Hybrid Autopilot build + the "device gets the Entra join profile instead of Hybrid" problem |
| [`docs/apps-and-gpo-migration.md`](docs/apps-and-gpo-migration.md) | Win32 packaging/migration, GPO analysis → settings catalog, what not to migrate |
| [`docs/task-sequence-and-content.md`](docs/task-sequence-and-content.md) | In-place upgrade TS stuck copying the WIM; feature-update content growing past 300 GB |
| [`docs/sccm-decommission.md`](docs/sccm-decommission.md) | Exit criteria and the order to remove roles, clients and infrastructure |
| [`scripts/Get-CoManagementState.ps1`](scripts/Get-CoManagementState.ps1) | On a client: co-management, MDM enrollment, hybrid join, workload flags from the logs |
| [`scripts/Get-AutopilotProfileState.ps1`](scripts/Get-AutopilotProfileState.ps1) | On a device: which Autopilot profile it received (join method, tenant, profile name) |
| [`scripts/Get-SmstsErrors.ps1`](scripts/Get-SmstsErrors.ps1) | Find every smsts.log on a machine and extract failures and the last steps |
| [`scripts/Get-ContentSourceReport.ps1`](scripts/Get-ContentSourceReport.ps1) | Size the package source share by folder and age (find what's eating the disk) |
| [`templates/wave-tracker.csv`](templates/wave-tracker.csv) | Wave tracker layout |

---

## 1. Overview & scope
~~~text
Phase 0  Readiness: Entra Connect, hybrid join, licences, CMG (if remote devices), Intune tenant baseline
Phase 1  Co-management on (auto-enroll existing SCCM clients into Intune), pilot collection
Phase 2  Switch workloads: Compliance → Windows Update → Office C2R → Device config (+resource access, EP) → Client apps
Phase 3  New devices: Hybrid Autopilot (or Entra join where possible), ESP, Win32 apps, settings catalog
Phase 4  Apps & GPO: repackage/migrate Win32 apps; convert GPOs that still matter
Phase 5  Decommission SCCM when exit criteria are met
~~~

## 2. Review / discovery
| Item | How |
|---|---|
| Client health, versions, boundary groups | SCCM console → Monitoring → Client Status; `Get-CoManagementState.ps1` on samples |
| Join state | `dsregcmd /status` on samples; Entra → Devices (hybrid joined count) |
| Apps: count, install type, detection, dependencies, usage | SCCM app export; usage from software metering/inventory |
| GPOs | Group Policy analytics in Intune (import GPO backups) |
| Task sequences in use (OSD, in-place upgrade) | Which still run, how often, on what |
| Feature/quality update method | ADR, WSUS, deployment packages, content size |
| Remote devices | CMG present? VPN dependency? |

## 3. Planning
- **Pilot collection per workload** (Pilot Intune) before moving a workload to everyone.
- Switch **Compliance** first (enables Conditional Access with device compliance).
- Device configuration moves **Resource access** and **Endpoint Protection** with it; plan them together.
- Decide for new devices: **Entra join** where nothing needs line-of-sight to AD, **Hybrid** only where it's required.
- Don't migrate apps you can't prove are used; don't migrate GPOs whose settings are already defaults.

## 4. Deployment / configuration

### Phase 0 — Readiness
1. Entra Connect syncing the device OUs; hybrid join working (`dsregcmd /status` → `AzureAdJoined : YES`, `DomainJoined : YES`).
2. Intune licences assigned; MDM user scope set (Entra → Mobility (MDM and MAM) → Microsoft Intune).
3. Cloud management gateway if devices are mostly off-network.
4. Sample clients checked before you start:
   ```powershell
   # On a client, as admin: co-management, MDM enrollment, hybrid join, workload flags
   .\scripts\Get-CoManagementState.ps1
   ```

### Phase 1 — Enable co-management
1. ConfigMgr console → Administration → Cloud Services → Cloud Attach → **Configure Cloud Attach**.
2. Automatic enrollment in Intune: **Pilot**, target a pilot collection (~200 devices).
3. Leave every workload on **Configuration Manager** for now.
4. Confirm on pilot devices: Intune → device → *Managed by* = **Co-managed**, and `Get-CoManagementState.ps1` shows MDM enrolled.

### Phase 2 — Switch workloads
Order, pilot collections and go/no-go per workload: [`docs/workload-plan.md`](docs/workload-plan.md). Track waves in [`templates/wave-tracker.csv`](templates/wave-tracker.csv).
1. **Compliance policies** → Pilot Intune → Intune (enables Conditional Access with device compliance).
2. **Windows Update policies** → build WUfB rings in Intune first, then move the slider. Check `WUAHandler.log` on pilots.
3. **Office Click-to-Run apps**.
4. **Device configuration** (moves **Resource access** and **Endpoint Protection** with it) after the settings catalog profiles exist.
5. **Client apps** last, once Win32 apps are ready (Phase 4).

### Phase 3 — New devices with Autopilot
1. Entra join where nothing needs line-of-sight to AD; **Hybrid** Autopilot (Intune Connector for Active Directory, domain join profile) only where required.
2. Deployment profile + ESP assigned to a device group; import hardware hashes.
3. **Before imaging**, prove which profile the device received:
   ```powershell
   # On the device: join method, tenant, profile name
   .\scripts\Get-AutopilotProfileState.ps1
   ```
Build steps and the "Entra join profile instead of Hybrid" fix: [`docs/hybrid-autopilot.md`](docs/hybrid-autopilot.md).

### Phase 4 — Apps and GPOs
1. Prune the app catalogue by usage, then repackage/migrate as Win32 (`.intunewin`) with detection rules and dependencies.
2. Import GPO backups into **Group Policy analytics**; convert what still matters to settings catalog profiles; drop settings that are already defaults.
Details: [`docs/apps-and-gpo-migration.md`](docs/apps-and-gpo-migration.md).

While SCCM still runs in-place upgrades, use these on stuck task sequences and full content shares (see [`docs/task-sequence-and-content.md`](docs/task-sequence-and-content.md)):
```powershell
# On the failing machine: every smsts.log, failures and the last 40 steps
.\scripts\Get-SmstsErrors.ps1 -Last 40

# On the site server: what is eating the source share
.\scripts\Get-ContentSourceReport.ps1 -Path \\cm01\Sources$\SoftwareUpdates -Depth 1 | Sort-Object SizeGB -Descending | Select-Object -First 25
```

### Phase 5 — Decommission SCCM
Only when the exit criteria are met (all workloads on Intune, no task sequences in use, no app deployments left). Order for removing roles, clients and infrastructure: [`docs/sccm-decommission.md`](docs/sccm-decommission.md).

## 5. Validation & testing
| Check | Expected |
|---|---|
| `Get-CoManagementState.ps1` on pilot devices | Co-managed, MDM enrolled, workload flags match the plan |
| Intune → device → *Managed by* | "Co-managed" |
| Compliance in Entra sign-in logs | Device compliant, CA allows |
| Autopilot pilot device | Correct profile (hybrid vs Entra), ESP completes, apps in place |
| Updates | WUfB rings applied; `WUAHandler.log` shows Intune managing updates |

## 6. Rollback
Per workload: slider back to Configuration Manager (or Pilot Intune). Expect leftovers (e.g. Office/Windows stay at the newer version Intune installed). Autopilot: remove the profile assignment / group.

## 7. Findings & exceptions (issues met in delivery)
| # | Issue | Cause / handling |
|---|---|---|
| F1 | Hybrid Autopilot device showed the **Entra join** profile instead of Hybrid | Profile assignment precedence / group membership; see [hybrid-autopilot.md](docs/hybrid-autopilot.md) |
| F2 | In-place upgrade **task sequence stalled while copying the WIM** | Content download path, disk, boundary, AV; see [task-sequence-and-content.md](docs/task-sequence-and-content.md) |
| F3 | **Feature update content folder grew beyond 300 GB** | Old deployment packages and superseded content never removed; same doc |
| F4 | Large app catalogue (100+ packages) | Migrated with a tool (RIMO3 / Win32App Migration Tool) after usage pruning; manual fix-ups for detection rules |

## 8. Lessons learned
1. Move **Compliance** early. It gives security value (Conditional Access) with little user impact.
2. Prove profile assignment **before** imaging an Autopilot device; check the assigned profile in Intune or with the script.
3. Measure content before you add more: feature-update packages are the usual reason distribution points and source shares fill up.
4. Treat SCCM decommission as a project with **exit criteria**, not a date.

## 9. Close-out
- [ ] Workload state per collection recorded
- [ ] Autopilot profiles and their groups documented
- [ ] App catalogue: migrated / retired list
- [ ] Converted GPO list and the settings catalog profiles that replaced them
- [ ] Update rings documented
- [ ] Decommission checklist signed off ([`docs/sccm-decommission.md`](docs/sccm-decommission.md))

---

## Symptoms and error messages this guide helps with

If you searched for one of these, you're in the right place:

- **Move from SCCM/MECM to Intune with co-management**: Workload switching order.
- **Migrate Win32 apps from Configuration Manager to Intune**: Packaging with the Win32 Content Prep Tool.
- **Convert Group Policy to Intune settings catalog**: Group Policy analytics.
- **Hybrid Autopilot error `0x80070774`**: Intune Connector for Active Directory and domain controller reachability.

## References
**Microsoft Learn**
- [Co-management overview](https://learn.microsoft.com/intune/configmgr/comanage/overview) · [Enable co-management](https://learn.microsoft.com/intune/configmgr/comanage/how-to-enable) · [Workloads](https://learn.microsoft.com/intune/configmgr/comanage/workloads) · [Switch workloads](https://learn.microsoft.com/intune/configmgr/comanage/how-to-switch-workloads) · [Monitor](https://learn.microsoft.com/intune/configmgr/comanage/how-to-monitor)
- [Cloud management gateway overview](https://learn.microsoft.com/intune/configmgr/core/clients/manage/cmg/overview)
- [Configure Microsoft Entra hybrid join](https://learn.microsoft.com/entra/identity/devices/how-to-hybrid-join)
- [Windows Autopilot: hybrid join](https://learn.microsoft.com/autopilot/windows-autopilot-hybrid) · [Deployment profiles](https://learn.microsoft.com/autopilot/profiles)
- [Win32 app management](https://learn.microsoft.com/intune/app-management/deployment/win32)
- [Group Policy analytics](https://learn.microsoft.com/intune/device-configuration/import-group-policy-analytics) · [Settings catalog](https://learn.microsoft.com/intune/device-configuration/settings-catalog/)
- [Windows updates in Intune](https://learn.microsoft.com/intune/device-updates/windows/)
- [Task sequences](https://learn.microsoft.com/intune/configmgr/osd/deploy-use/manage-task-sequences-to-automate-tasks) · [Upgrade Windows with a task sequence](https://learn.microsoft.com/intune/configmgr/osd/deploy-use/upgrade-windows-to-the-latest-version) · [Log files](https://learn.microsoft.com/intune/configmgr/core/plan-design/hierarchy/log-files)
- [Uninstall sites and hierarchies](https://learn.microsoft.com/intune/configmgr/core/servers/deploy/install/uninstall-sites-and-hierarchies)
