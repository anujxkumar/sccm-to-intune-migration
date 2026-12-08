# Hybrid Autopilot

## Build
1. **Intune Connector for Active Directory** on a domain-joined server (current version), with rights to create computer objects in the target OU (delegate *Create/Delete Computer objects*).
2. **Domain Join** configuration profile (Intune → Devices → Configuration → Domain Join): computer name prefix, domain, **OU**. Assign to the Autopilot device group.
3. **Autopilot deployment profile**: *User-driven*, **Microsoft Entra hybrid joined**, *Skip AD connectivity check* only if you use a VPN solution that supports it.
4. **Enrollment Status Page**: block until required apps installed; keep the required-app list short.
5. **Device group**: dynamic on the Autopilot ZTDID (`(device.devicePhysicalIDs -any (_ -startsWith "[ZTDId]"))`) or on a group tag (`[OrderID]:HYB`).
6. Device must reach a **domain controller** during the device phase (office network or supported VPN).

## Problem: device gets the Entra join profile instead of Hybrid
**Symptom:** at OOBE the device shows the organisation's sign-in and ends up **Entra joined**, or `Get-AutopilotProfileState.ps1` shows join method = Entra.

**Why it happens**
| Cause | Check |
|---|---|
| Device is in groups targeted by **two** Autopilot profiles | Intune → Devices → Enrollment → Windows Autopilot → Devices → device → *Profile assigned*. With multiple assignments the **oldest-created profile** wins |
| A profile is assigned to **All devices** | Remove or exclude the hybrid group |
| Profile assignment not finished when the device booted | Device's *Profile status* must be **Assigned** (not *Not assigned* / *Assigning*) before imaging |
| Device joined the dynamic group late (group tag added after upload) | Check membership; wait for dynamic group processing |
| The device had already downloaded a profile in an earlier attempt | Reset / reimage after the profile shows Assigned; the profile is cached on the device |

**Fix**
1. Make group targeting exclusive: hybrid group → hybrid profile; exclude it from the Entra profile.
2. Wait for *Profile status: Assigned* and the correct profile name.
3. Reset the device (or reinstall) so it downloads the profile again.
4. Verify with [`Get-AutopilotProfileState.ps1`](../scripts/Get-AutopilotProfileState.ps1) at OOBE (Shift+F10) or after setup.

## Other hybrid failures
| Symptom | Check |
|---|---|
| ESP stuck at "Joining your organization's network" | Connector event log (*ODJ Connector Service*); OU permissions; DC line-of-sight |
| 80070774 error | Domain/OU in the Domain Join profile wrong, or no DC reachable |
| Device appears twice in Entra | Normal for a while (Autopilot object + hybrid object); Entra Connect must sync the computer OU |
