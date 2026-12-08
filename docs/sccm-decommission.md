# SCCM decommission

## Exit criteria (all true)
- [ ] All 7 workloads on Intune for all collections for ≥ 1 month.
- [ ] No required apps deployed from SCCM; Company Portal lists Intune apps only.
- [ ] No task sequences in use (OSD replaced by Autopilot / reset; IPU replaced by feature update profiles).
- [ ] Reporting/inventory needs met (Intune, Defender, Log Analytics).
- [ ] Remote-device dependency (CMG) gone.
- [ ] Sign-off from desktop, security and service desk.

## Order
1. Stop new deployments; freeze changes.
2. **Uninstall the SCCM client** from devices (Intune remediation / script: `ccmsetup.exe /uninstall`), in waves; confirm devices stay Intune-managed (they are, once workloads are Intune).
3. Remove CMG, cloud attach.
4. Remove site system roles (DPs, SUP, MP, reporting) → SQL backups archived.
5. Uninstall the site; clean AD (System Management container), WSUS, DNS, GPOs that deployed the client.
6. Decommission servers; keep a final DB backup per retention policy.
