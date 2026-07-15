# Windows Update Ring Intelligence

Automated resolution of Windows OS build numbers into release names, plus
reporting against Windows Update / Feature Update deployment rings across
**Intune**, **Nerdio Manager for Enterprise (NME/NMM)**, and **WSUS**.

Replaces manual "what build is this device on, and is it in the right ring?"
troubleshooting with a repeatable PowerShell module.

## Why

Enterprise AVD / endpoint teams manage feature update rollout through
deployment rings (Pilot → Broad → Critical, or similar). Confirming a device's
actual release from its raw `Win32_OperatingSystem.Version` string, and
cross-referencing that against expected ring assignment, is normally a manual,
error-prone lookup. This module automates it.

## Features

- **`Get-WindowsRelease`** — maps an OS version string (`Major.Minor.Build.Revision`)
  to a human-readable release name (e.g. `10.0.22631.3593` → `Windows 11 23H2`).
- **`Get-RingInputSelection`** — interactive prompt to select devices by Ring
  Name or Ring ID for ad-hoc reporting.
- **`New-WindowsUpdateRingReport`** — takes device inventory (from Intune,
  Nerdio, or WSUS exports) and produces a report of resolved release, ring
  assignment, and current-build compliance flag.
- **`Get-IntuneDeviceInventory`** — live connector using Microsoft Graph
  (`Microsoft.Graph.DeviceManagement` / `Microsoft.Graph.Groups`) that pulls
  managed devices and resolves ring assignment from Entra ID group membership,
  ready to pipe straight into `New-WindowsUpdateRingReport`.

## Prerequisites for the Intune connector

```powershell
Install-Module Microsoft.Graph.DeviceManagement -Scope CurrentUser
Install-Module Microsoft.Graph.Groups -Scope CurrentUser
```

Requires a Graph connection with:
- `DeviceManagementManagedDevices.Read.All`
- `GroupMember.Read.All`
- `Device.Read.All`

## Installation

```powershell
git clone https://github.com/Ramnarendranaidu/windows-update-ring-intelligence.git
Import-Module ./windows-update-ring-intelligence/WindowsUpdateRingIntelligence.psd1
```

## Usage

### Resolve a single build

```powershell
Get-WindowsRelease -OSVersion "10.0.22631.3593"
# Windows 11 23H2
```

### Resolve a batch from pipeline

```powershell
"10.0.19045.4291", "10.0.26100.1000" | Get-WindowsRelease
```

### Build a full ring compliance report

```powershell
# Example: pulling from Intune managed devices
$Devices = Get-MgDeviceManagementManagedDevice | Select-Object `
    @{N='DeviceName'; E={$_.DeviceName}}, `
    @{N='OSVersion';  E={$_.OSVersion}}, `
    @{N='RingName';   E={$_.EnrollmentProfileName}}

$Report = $Devices | New-WindowsUpdateRingReport -RingName "Pilot", "Broad"

$Report | Format-Table -AutoSize
$Report | Export-Csv -Path "./ring-report.csv" -NoTypeInformation
```

### Live Intune report end-to-end

```powershell
Connect-MgGraph -Scopes "DeviceManagementManagedDevices.Read.All","GroupMember.Read.All","Device.Read.All"

# Map your Windows Update ring names to the Entra ID group each ring's policy targets
$RingMap = @{
    "Pilot"    = "11111111-1111-1111-1111-111111111111"
    "Broad"    = "22222222-2222-2222-2222-222222222222"
    "Critical" = "33333333-3333-3333-3333-333333333333"
}

$Devices = Get-IntuneDeviceInventory -RingGroupMap $RingMap
$Report  = $Devices | New-WindowsUpdateRingReport

$Report | Where-Object { -not $_.IsCurrent } | Format-Table -AutoSize
$Report | Export-Csv -Path "./ring-report.csv" -NoTypeInformation
```

### Interactive ring selection

```powershell
$Selection = Get-RingInputSelection
# Choose input type: 1 = Ring Name, 2 = Ring ID
# Enter ring Name values (comma separated): Pilot, Broad
```

## Build number reference

| Build  | Release          |
|--------|------------------|
| 19041  | Windows 10 2004  |
| 19042  | Windows 10 20H2  |
| 19043  | Windows 10 21H1  |
| 19044  | Windows 10 21H2  |
| 19045  | Windows 10 22H2  |
| 22000  | Windows 11 21H2  |
| 22621  | Windows 11 22H2  |
| 22631  | Windows 11 23H2  |
| 26100  | Windows 11 24H2  |

Update `Get-WindowsRelease.ps1` as new builds ship.

## Testing

Pester tests live in `/Tests`:

```powershell
Invoke-Pester -Path ./Tests
```

## Roadmap

- [ ] Direct Graph API connector for live Intune device pulls
- [ ] Nerdio Manager REST API connector
- [ ] HTML/PowerBI-ready export format
- [ ] Automatic "days behind current build" calculation
- [ ] GitHub Actions CI running Pester on push

## License

MIT — see [LICENSE](LICENSE).
