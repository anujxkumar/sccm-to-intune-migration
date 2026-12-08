# Configuration Manager (SCCM / MECM) to Intune

> **Use this when:** an estate managed by Configuration Manager is moving to Intune: co-management first, workloads switched in stages, new devices through Autopilot, apps repackaged as Win32, and finally SCCM retired.
> **Platforms:** Configuration Manager current branch, Microsoft Intune, Entra hybrid join, Intune Connector for Active Directory, Windows Autopilot, Windows 10/11  ·  **Effort:** months (pilot 200 devices → waves of thousands)  ·  **Risk:** Medium–High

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
Docs above, in order: [workload-plan.md](docs/workload-plan.md) → [hybrid-autopilot.md](docs/hybrid-autopilot.md) → [apps-and-gpo-migration.md](docs/apps-and-gpo-migration.md) → [sccm-decommission.md](docs/sccm-decommission.md).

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

## 9. Handover
Workload state per collection, Autopilot profiles + groups, app catalogue (migrated / retired), converted GPO list, update rings, decommission checklist.
