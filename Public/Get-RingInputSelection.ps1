function Get-RingInputSelection {
    <#
    .SYNOPSIS
        Interactively prompts for update ring identifiers by Name or ID.

    .DESCRIPTION
        Asks the operator whether they want to filter/report on rings by
        Ring Name (e.g. "Pilot", "Broad", "Critical") or Ring ID (GUID or
        numeric identifier from Intune / Nerdio / WSUS), then collects a
        comma-separated list and returns it as a trimmed string array.

        Designed to feed the -RingName or -RingId parameters of
        New-WindowsUpdateRingReport.

    .EXAMPLE
        $Selection = Get-RingInputSelection
        Choose input type: 1 = Ring Name, 2 = Ring ID
        Enter ring Name values (comma separated): Pilot, Broad

    .OUTPUTS
        PSCustomObject with InputType ("Name"/"Id") and Values (string[])
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param()

    $Selection = Read-Host "Choose input type: 1 = Ring Name, 2 = Ring ID"
    $InputType = if ($Selection -eq '2') { 'Id' } else { 'Name' }

    $RawValues = Read-Host "Enter ring $InputType values (comma separated)"
    $Values = @($RawValues -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })

    [PSCustomObject]@{
        InputType = $InputType
        Values    = $Values
    }
}
