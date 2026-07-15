function Get-IntuneDeviceInventory {
    <#
    .SYNOPSIS
        Pulls managed device inventory from Microsoft Graph / Intune for use
        with New-WindowsUpdateRingReport.

    .DESCRIPTION
        Wraps Get-MgDeviceManagementManagedDevice (Microsoft.Graph.DeviceManagement
        module) and projects the result into the DeviceName / OSVersion / RingName
        shape expected by New-WindowsUpdateRingReport.

        Ring assignment in Intune isn't a first-class device property — it's
        derived from Windows Update ring/deployment ring policy assignment
        (via Feature Update / Quality Update profiles, or Autopatch/Windows
        Update rings). This function resolves ring membership by matching the
        device's Azure AD group membership against a supplied ring-to-group map,
        since that's the most common way ring assignment is modeled (Entra ID
        security groups feeding Update Ring policy assignments).

        Requires the Microsoft.Graph.DeviceManagement and
        Microsoft.Graph.Groups modules, and an active Graph connection
        (Connect-MgGraph) with at minimum:
          DeviceManagementManagedDevices.Read.All
          GroupMember.Read.All
          Device.Read.All

    .PARAMETER RingGroupMap
        Hashtable mapping ring name -> Entra ID group Object ID, e.g.:
        @{ "Pilot" = "<group-guid>"; "Broad" = "<group-guid>"; "Critical" = "<group-guid>" }

    .PARAMETER Filter
        Optional OData filter passed through to Get-MgDeviceManagementManagedDevice
        (e.g. "operatingSystem eq 'Windows'").

    .EXAMPLE
        Connect-MgGraph -Scopes "DeviceManagementManagedDevices.Read.All","GroupMember.Read.All"

        $RingMap = @{
            "Pilot"    = "11111111-1111-1111-1111-111111111111"
            "Broad"    = "22222222-2222-2222-2222-222222222222"
            "Critical" = "33333333-3333-3333-3333-333333333333"
        }

        $Devices = Get-IntuneDeviceInventory -RingGroupMap $RingMap
        $Devices | New-WindowsUpdateRingReport -RingName "Pilot"

    .OUTPUTS
        PSCustomObject[] with DeviceName, OSVersion, RingName, AzureADDeviceId
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param(
        [Parameter(Mandatory = $false)]
        [hashtable]$RingGroupMap = @{},

        [Parameter(Mandatory = $false)]
        [string]$Filter = "operatingSystem eq 'Windows'"
    )

    if (-not (Get-Module -Name Microsoft.Graph.DeviceManagement -ListAvailable)) {
        throw "Microsoft.Graph.DeviceManagement module not found. Install-Module Microsoft.Graph.DeviceManagement -Scope CurrentUser"
    }
    if (-not (Get-Module -Name Microsoft.Graph.Groups -ListAvailable) -and $RingGroupMap.Count -gt 0) {
        throw "Microsoft.Graph.Groups module not found. Install-Module Microsoft.Graph.Groups -Scope CurrentUser"
    }

    try {
        $Context = Get-MgContext
        if (-not $Context) {
            throw "No active Graph session. Run Connect-MgGraph first."
        }
    }
    catch {
        throw "Unable to verify Graph connection: $_"
    }

    Write-Verbose "Pulling managed devices from Graph with filter: $Filter"
    $ManagedDevices = Get-MgDeviceManagementManagedDevice -Filter $Filter -All

    # Pre-fetch group membership per ring so we don't re-query Graph per device.
    $RingMembership = @{}
    foreach ($Ring in $RingGroupMap.Keys) {
        $GroupId = $RingGroupMap[$Ring]
        Write-Verbose "Resolving members of ring '$Ring' (group $GroupId)"
        try {
            $Members = Get-MgGroupMember -GroupId $GroupId -All |
                Select-Object -ExpandProperty Id
            foreach ($MemberId in $Members) {
                $RingMembership[$MemberId] = $Ring
            }
        }
        catch {
            Write-Warning "Could not resolve members for ring '$Ring' (group $GroupId): $_"
        }
    }

    $Results = foreach ($Device in $ManagedDevices) {

        $Ring = if ($Device.AzureAdDeviceId -and $RingMembership.ContainsKey($Device.AzureAdDeviceId)) {
            $RingMembership[$Device.AzureAdDeviceId]
        }
        else {
            "Unassigned"
        }

        [PSCustomObject]@{
            DeviceName      = $Device.DeviceName
            OSVersion       = $Device.OsVersion
            RingName        = $Ring
            AzureADDeviceId = $Device.AzureAdDeviceId
            ManagedDeviceId = $Device.Id
            LastSyncDateTime = $Device.LastSyncDateTime
        }
    }

    $Results
}
