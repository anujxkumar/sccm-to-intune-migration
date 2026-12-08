# Co-management workload plan

| Order | Workload | Pilot criteria | Watch for |
|---|---|---|---|
| 1 | Compliance policies | Compliance policy assigned; devices report compliant | CA policies requiring compliant devices: start report-only |
| 2 | Windows Update policies | WUfB rings + feature update profile assigned to pilot | SCCM ADRs still targeting the same devices (remove them) |
| 3 | Office Click-to-Run apps | M365 Apps channel/policy in Intune | Office versions jump forward; can't easily go back |
| 4 | Device configuration (+ Resource access, Endpoint Protection) | Settings catalog baseline, Wi-Fi/VPN/certs, Defender policies | Policy conflicts with GPO; certificate profiles (SCEP/PKCS) ready before resource access moves |
| 5 | Client apps | Required apps available in Intune; Company Portal | Apps deployed from both systems; detection rule mismatches |

**Per workload go/no-go:** pilot ≥ 2 weeks, no P1 incidents, help-desk tickets reviewed, logs clean.

## Logs on the client (%WinDir%\CCM\Logs)
| Log | Shows |
|---|---|
| `CoManagementHandler.log` | Enrollment and the **workloadFlags** value |
| `ComplRelayAgent.log` | Compliance workload (Intune vs SCCM) |
| `WUAHandler.log` | Windows Update workload |
| `CIAgent.log` | Resource access / configuration items |

The log lines look like `Verifying if workload 2 is enabled in workloadFlags 7`; [`Get-CoManagementState.ps1`](../scripts/Get-CoManagementState.ps1) extracts the latest value.

## Switch
SCCM console → **Administration → Cloud Services → Cloud Attach** → properties → **Workloads** tab → slider per workload: Configuration Manager → **Pilot Intune** (pilot collection on the Staging tab) → Intune.
