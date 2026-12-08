# Apps and GPO migration

## Apps
1. **Inventory and prune:** export SCCM applications; join with usage data; retire what's unused or duplicated.
2. **Classify:** Store / M365 Apps / LOB MSI / Win32 (EXE, scripts) / needs repackaging (MSIX or PSADT).
3. **Migrate:** for large catalogues use a migration tool (e.g. RIMO3 or the community Win32App Migration Tool) to read SCCM deployment types and build `.intunewin` packages with install/uninstall commands and detection rules.
4. **Fix-ups:** detection rules (registry/file/MSI code), return codes (3010 soft reboot), install context (system vs user), dependencies and supersedence.
5. **Test** each on a pilot device: install, detection, uninstall, upgrade over the old version.

| Watch | Why |
|---|---|
| Apps deployed from both SCCM and Intune | Double installs or detection loops; client-apps workload decides who wins for Intune-assigned apps |
| User-context installs | Behave differently from SCCM's per-user deployments |
| Big content | Intune Win32 package size limit and delivery optimisation settings |

## GPO → Intune
1. Back up GPOs (`Backup-GPO -All -Path ...`) → Intune **Group Policy analytics** → import.
2. Review the **MDM support** column; migrate supported settings to a **settings catalog** profile (the tool can create one).
3. Unsupported: ADMX ingestion, PowerShell/remediation scripts, or keep in GPO for hybrid devices.
4. Don't migrate settings that are already Windows defaults or no longer apply (old IE, Windows 7).
5. Watch conflicts while both GPO and MDM apply: on co-managed hybrid devices set **MDMWinsOverGP** where you want MDM to win.
