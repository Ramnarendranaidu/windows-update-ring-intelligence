function New-WindowsUpdateRingReport {
    <#
    .SYNOPSIS
        Builds a Windows Update Ring Intelligence report from device inventory.

    .DESCRIPTION
        Takes a collection of device objects (e.g. exported from Intune,
        Nerdio Manager, or WSUS) containing at minimum a DeviceName, OSVersion,
        and RingName/RingId, resolves each device's build number to a readable
        release name via Get-WindowsRelease, and optionally filters to a
        specific set of rings.

        Typical source data:
          - Intune: Get-MgDeviceManagementManagedDevice
          - Nerdio Manager: Get-NmeDevice / host pool session host export
          - WSUS: Get-WsusComputer

    .PARAMETER Devices
        Array of device objects. Each object must expose DeviceName, OSVersion,
        and either RingName or RingId.

    .PARAMETER RingName
        Optional array of ring names to filter to (e.g. "Pilot","Broad").

    .PARAMETER RingId
        Optional array of ring IDs to filter to.

    .EXAMPLE
        $Devices | New-WindowsUpdateRingReport -RingName "Pilot","Broad"

    .OUTPUTS
        PSCustomObject[] with DeviceName, OSVersion, ResolvedRelease, Ring, IsCurrent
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

        # Builds considered "current" for a simple compliance flag.
        # Update this list as new feature updates ship.
        [Parameter(Mandatory = $false)]
        [string[]]$CurrentBuilds = @("22631", "26100")
    )

    begin {
        $Results = [System.Collections.Generic.List[PSCustomObject]]::new()
    }

    process {
        foreach ($Device in $Devices) {

            if ($RingName -and $Device.RingName -notin $RingName) { continue }
            if ($RingId -and $Device.RingId -notin $RingId) { continue }

            $Release = Get-WindowsRelease -OSVersion $Device.OSVersion
            $BuildNum = ($Device.OSVersion -split '\.')[2]

            $Results.Add([PSCustomObject]@{
                DeviceName      = $Device.DeviceName
                OSVersion       = $Device.OSVersion
                ResolvedRelease = $Release
                Ring            = if ($Device.RingName) { $Device.RingName } else { $Device.RingId }
                IsCurrent       = $BuildNum -in $CurrentBuilds
            })
        }
    }

    end {
        $Results
    }
}
