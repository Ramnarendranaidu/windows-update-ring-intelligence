function New-WindowsUpdateRingReport {
    <#
    .SYNOPSIS
        Builds a Windows Update Ring Intelligence report from device inventory,
        with deferral-policy-aware compliance instead of a static build list.

    .DESCRIPTION
        Takes a collection of device objects (e.g. exported from Intune,
        Nerdio Manager, or WSUS) containing at minimum a DeviceName, OSVersion,
        and RingName/RingId, resolves each device's build number to a readable
        release via Get-WindowsRelease, and evaluates compliance against the
        actual deferral policy of the ring it's in (via Get-RingDefinition) —
        mirroring how Windows Update for Business / Intune feature and quality
        deferral actually works, rather than checking against a single hardcoded
        "current build" value.

        Compliance logic: for a ring with FeatureDeferralDays = N, the ring's
        expected minimum release is the newest shipped release whose GA date is
        at least N days in the past. A device is "ring compliant" if it's on
        that release or newer. This means Pilot and Critical are correctly held
        to different bars — a Critical-ring device three releases behind Pilot
        is expected and compliant if its deferral policy says so.

        Typical source data:
          - Intune: Get-IntuneDeviceInventory (bundled), or
                    Get-MgDeviceManagementManagedDevice directly
          - Nerdio Manager: Get-NmeDevice / host pool session host export
          - WSUS: Get-WsusComputer

    .PARAMETER Devices
        Array of device objects. Each object must expose DeviceName, OSVersion,
        and either RingName or RingId.

    .PARAMETER RingName
        Optional array of ring names to filter to (e.g. "Pilot","Broad").

    .PARAMETER RingId
        Optional array of ring IDs to filter to.

    .PARAMETER RingDefinitionsPath
        Optional path to a custom ring-definitions .psd1 (see Config/RingDefinitions.psd1
        for the expected shape). Defaults to the module's built-in definitions.

    .EXAMPLE
        $Devices | New-WindowsUpdateRingReport -RingName "Pilot","Broad"

    .EXAMPLE
        $Devices | New-WindowsUpdateRingReport -RingDefinitionsPath "C:\Config\OrgRings.psd1" |
            Where-Object { -not $_.IsRingCompliant }

    .OUTPUTS
        PSCustomObject[] with DeviceName, OSVersion, ResolvedRelease, Ring,
        RingExpectedMinimumRelease, IsRingCompliant, DaysBehindRingExpectation
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [object[]]$Devices,

        [Parameter(Mandatory = $false)]
        [string[]]$RingName,

        [Parameter(Mandatory = $false)]
        [string[]]$RingId,

        [Parameter(Mandatory = $false)]
        [string]$RingDefinitionsPath
    )

    begin {
        $Results = [System.Collections.Generic.List[PSCustomObject]]::new()

        $RingDefParams = @{}
        if ($RingDefinitionsPath) { $RingDefParams['Path'] = $RingDefinitionsPath }
        $RingDefinitions = @(Get-RingDefinition @RingDefParams)

        if (-not $RingDefinitions -or $RingDefinitions.Count -eq 0) {
            throw "No ring definitions were loaded. Check the ring definitions file."
        }

        # Sort the shared release table by release date once, so we can find
        # each ring's "expected minimum release" without re-sorting per device.
        $SortedReleases = $script:WindowsReleaseTable.GetEnumerator() |
            ForEach-Object {
                [PSCustomObject]@{
                    Build       = $_.Key
                    Release     = $_.Value.Release
                    ReleaseDate = [datetime]$_.Value.ReleaseDate
                }
            } | Sort-Object ReleaseDate

        $Today = Get-Date

        # Pre-compute each ring's current expected-minimum release given its
        # feature deferral window, so per-device work is just a lookup.
        $RingExpectations = @{}
        foreach ($Ring in $RingDefinitions) {
            $Cutoff = $Today.AddDays(-1 * $Ring.FeatureDeferralDays)
            $Eligible = $SortedReleases | Where-Object { $_.ReleaseDate -le $Cutoff }
            $Expected = $Eligible | Select-Object -Last 1
            $RingExpectations[$Ring.Name] = $Expected
        }
    }

    process {
        foreach ($Device in $Devices) {

            if ($RingName -and $Device.RingName -notin $RingName) { continue }
            if ($RingId -and $Device.RingId -notin $RingId) { continue }

            $Release = Get-WindowsRelease -OSVersion $Device.OSVersion
            $BuildNum = ($Device.OSVersion -split '\.')[2]
            $RingLabel = if ($Device.RingName) { $Device.RingName } else { $Device.RingId }

            $Expectation = $RingExpectations[$RingLabel]
            $IsCompliant = $null
            $ExpectedMinRelease = $null
            $DaysBehind = $null

            if ($Expectation) {
                $ExpectedMinRelease = $Expectation.Release
                $DeviceTableEntry = $script:WindowsReleaseTable[$BuildNum]
                $DeviceReleaseDate = if ($DeviceTableEntry) { $DeviceTableEntry.ReleaseDate } else { $null }

                if ($DeviceReleaseDate) {
                    $DeviceDate = [datetime]$DeviceReleaseDate
                    $IsCompliant = $DeviceDate -ge $Expectation.ReleaseDate
                    $DaysBehind = [math]::Max(0, ($Expectation.ReleaseDate - $DeviceDate).Days)
                }
                else {
                    # Build not in the release table at all (very old / unknown) — non-compliant by definition.
                    $IsCompliant = $false
                }
            }

            $Results.Add([PSCustomObject]@{
                DeviceName                  = $Device.DeviceName
                OSVersion                   = $Device.OSVersion
                ResolvedRelease             = $Release
                Ring                        = $RingLabel
                RingExpectedMinimumRelease  = $ExpectedMinRelease
                IsRingCompliant             = $IsCompliant
                DaysBehindRingExpectation   = $DaysBehind
            })
        }
    }

    end {
        $Results
    }
}
