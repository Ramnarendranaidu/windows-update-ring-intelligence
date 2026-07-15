# Windows Update Ring Intelligence

Resolves Windows OS build numbers into release names (Windows 10 2004 through
Windows 11 25H2), and reports device compliance against **real Windows Update
for Business deferral policy** per deployment ring — across **Intune**,
**Nerdio Manager for Enterprise (NME/NMM)**, and **WSUS**.

Replaces manual "what build is this device on, and should it be further along
given its ring?" troubleshooting with a repeatable, testable PowerShell module.

## Why

Enterprise AVD / endpoint teams manage feature update rollout through
deployment rings (Pilot → Fast → Broad → Critical, or similar), each with its
own feature/quality update deferral policy. Two problems show up constantly:

1. Translating a raw `Win32_OperatingSystem.Version` string into a release
   name is a manual lookup.
2. "Is this device compliant?" isn't a single static answer — a Critical-ring
   device with a 120-day feature deferral is *supposed* to lag Pilot. A naive
   "current build" check flags it as behind when it's actually fine.

This module solves both: release resolution is centralized and versioned, and
ring compliance is computed from each ring's actual deferral policy against
real release dates — not a hardcoded "latest build" constant that goes stale
every September.

## Features

- **`Get-WindowsRelease`** — maps an OS version string (`Major.Minor.Build.Revision`)
  to a release name (e.g. `10.0.26200.5074` → `Windows 11 25H2`). Pass
  `-AsObject -Edition <Home|Pro|Enterprise|Education>` for a full object with
  servicing branch, edition-aware end-of-servicing date, and support status.
- **`Get-RingDefinition`** — loads deployment ring definitions (feature/quality
  deferral days, target rollout percentage) from `Config/RingDefinitions.psd1`.
  Bring your own file with `-Path` to match your org's actual ring policy.
- **`Get-RingInputSelection`** — interactive prompt to select devices by Ring
  Name or Ring ID for ad-hoc reporting.
- **`New-WindowsUpdateRingReport`** — takes device inventory and produces a
  report of resolved release, ring assignment, that ring's current expected
  minimum release (derived from its deferral policy and real release dates),
  a compliance flag, and days behind.
- **`Get-IntuneDeviceInventory`** — live connector using Microsoft Graph
  (`Microsoft.Graph.DeviceManagement` / `Microsoft.Graph.Groups`) that pulls
  managed devices and resolves ring assignment from Entra ID group membership,
  ready to pipe straight into `New-WindowsUpdateRingReport`.

## How ring compliance is actually calculated

Each ring in `Config/RingDefinitions.psd1` has a `FeatureDeferralDays` value —
the same knob as Windows Update for Business's
`DeferFeatureUpdatesPeriodInDays`. For a ring with `N` days of deferral, the
module finds the newest shipped release whose GA date is at least `N` days in
the past — that's the ring's **current expected minimum release**. A device is
ring-compliant if it's on that release or newer.

```
Pilot    (0-day deferral)   → must be on the newest shipped release
Fast     (30-day deferral)  → must be on whatever was newest 30+ days ago
Broad    (60-day deferral)  → must be on whatever was newest 60+ days ago
Critical (120-day deferral) → must be on whatever was newest 120+ days ago
```

This means the same build can be compliant for Critical and non-compliant for
Pilot, correctly — no more one-size-fits-all "current build" list to keep
manually updated.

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
Get-WindowsRelease -OSVersion "10.0.26200.5074"
# Windows 11 25H2
```

### Resolve with full servicing metadata

```powershell
Get-WindowsRelease -OSVersion "10.0.22631.3593" -Edition Pro -AsObject

# Build            : 22631
# Release          : Windows 11 23H2
# MajorOS          : Windows 11
# ServicingBranch  : 23H2
# Edition          : Pro
# EndOfServicing   : 2025-11-11 00:00:00
# IsSupported      : False
```

### Resolve a batch from pipeline

```powershell
"10.0.19045.4291", "10.0.26200.5074" | Get-WindowsRelease
```

### Inspect ring policy

```powershell
Get-RingDefinition | Format-Table Name, FeatureDeferralDays, QualityDeferralDays, TargetPercentage
```

### Build a deferral-aware ring compliance report

```powershell
# Example: pulling from Intune managed devices
$Devices = Get-MgDeviceManagementManagedDevice | Select-Object `
    @{N='DeviceName'; E={$_.DeviceName}}, `
    @{N='OSVersion';  E={$_.OSVersion}}, `
    @{N='RingName';   E={$_.EnrollmentProfileName}}

$Report = $Devices | New-WindowsUpdateRingReport -RingName "Pilot", "Broad"

$Report | Format-Table -AutoSize
$Report | Where-Object { -not $_.IsRingCompliant } | Export-Csv -Path "./ring-noncompliance.csv" -NoTypeInformation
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

$Report | Where-Object { -not $_.IsRingCompliant } |
    Sort-Object DaysBehindRingExpectation -Descending |
    Format-Table DeviceName, Ring, ResolvedRelease, RingExpectedMinimumRelease, DaysBehindRingExpectation -AutoSize
```

### Interactive ring selection

```powershell
$Selection = Get-RingInputSelection
# Choose input type: 1 = Ring Name, 2 = Ring ID
# Enter ring Name values (comma separated): Pilot, Broad
```

### Using your own ring policy

Copy `Config/RingDefinitions.psd1`, edit the names/deferral days/percentages
to match your Intune Windows Update rings, then point at it:

```powershell
$Report = $Devices | New-WindowsUpdateRingReport -RingDefinitionsPath "C:\Config\OrgRingDefinitions.psd1"
```

## Build number reference

| Build  | Release          | Servicing branch          |
|--------|------------------|----------------------------|
| 19041  | Windows 10 2004  | 2004                       |
| 19042  | Windows 10 20H2  | 20H2                       |
| 19043  | Windows 10 21H1  | 21H1                       |
| 19044  | Windows 10 21H2  | 21H2                       |
| 19045  | Windows 10 22H2  | 22H2                       |
| 22000  | Windows 11 21H2  | 21H2                       |
| 22621  | Windows 11 22H2  | 22H2                       |
| 22631  | Windows 11 23H2  | 23H2                       |
| 26100  | Windows 11 24H2  | 24H2/25H2 (shared branch)  |
| 26200  | Windows 11 25H2  | 24H2/25H2 (shared branch)  |

25H2 ships as an enablement package on the same servicing branch as 24H2 —
that's why they share cumulative updates each Patch Tuesday. The table (and
each release's GA date, used for ring deferral math) lives in
`Private/ReleaseTable.ps1`. Update it as new builds ship.

## Testing

Pester tests live in `/Tests` and cover release resolution, ring definition
loading, and deferral-based compliance:

```powershell
Invoke-Pester -Path ./Tests
```

## Roadmap

- [ ] Nerdio Manager REST API connector (parallel to the Intune connector)
- [ ] HTML/PowerBI-ready export format
- [ ] GitHub Actions CI running Pester on push
- [ ] Quality-update (not just feature-update) deferral compliance

## License

MIT — see [LICENSE](LICENSE).
