function Get-FleetHealthSummary {
    <#
    .SYNOPSIS
        Produces a Monitor-tab-style rollup of ring compliance across the fleet.

    .DESCRIPTION
        Takes the output of New-WindowsUpdateRingReport and aggregates it into
        the kind of summary you'd see on the Intune "Devices > Windows updates >
        Monitor" pane: total devices, a per-ring breakdown, and non-compliance
        counts/rates.

        This is intentionally scoped to what can be computed from device +
        ring + release data alone. It does not attempt to reproduce Intune's
        built-in "devices with error" / "devices with conflict" figures, since
        those come from actual policy assignment and deployment telemetry in
        Graph that this module doesn't have access to — conflating the two
        would be misleading. Pair this with the real Monitor tab for
        deployment-error/conflict data; use this for ring-deferral compliance.

    .PARAMETER Report
        The object array returned by New-WindowsUpdateRingReport.

    .EXAMPLE
        $Report = $Devices | New-WindowsUpdateRingReport
        $Report | Get-FleetHealthSummary

    .EXAMPLE
        $Summary = $Report | Get-FleetHealthSummary
        $Summary.RingBreakdown | Format-Table -AutoSize

    .OUTPUTS
        PSCustomObject with TotalDevices, CompliantDevices, NonCompliantDevices,
        CompliancePercentage, and a RingBreakdown array (per-ring counts/rates).
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [object[]]$Report
    )

    begin {
        $AllRows = [System.Collections.Generic.List[object]]::new()
    }

    process {
        foreach ($Row in $Report) { $AllRows.Add($Row) }
    }

    end {
        $Total = $AllRows.Count
        $Compliant = @($AllRows | Where-Object { $_.IsRingCompliant -eq $true }).Count
        $NonCompliant = @($AllRows | Where-Object { $_.IsRingCompliant -eq $false }).Count
        $Unknown = $Total - $Compliant - $NonCompliant

        $RingGroups = $AllRows | Group-Object -Property Ring

        $RingBreakdown = foreach ($Group in $RingGroups) {
            $RingTotal = $Group.Count
            $RingCompliant = @($Group.Group | Where-Object { $_.IsRingCompliant -eq $true }).Count
            $RingNonCompliant = @($Group.Group | Where-Object { $_.IsRingCompliant -eq $false }).Count
            $WorstDaysBehind = ($Group.Group | Measure-Object -Property DaysBehindRingExpectation -Maximum).Maximum

            [PSCustomObject]@{
                Ring                 = $Group.Name
                DeviceCount          = $RingTotal
                CompliantDevices     = $RingCompliant
                NonCompliantDevices  = $RingNonCompliant
                CompliancePercentage = if ($RingTotal -gt 0) { [math]::Round(($RingCompliant / $RingTotal) * 100, 1) } else { 0 }
                WorstDaysBehind      = if ($WorstDaysBehind) { $WorstDaysBehind } else { 0 }
            }
        }

        [PSCustomObject]@{
            TotalDevices         = $Total
            CompliantDevices     = $Compliant
            NonCompliantDevices  = $NonCompliant
            UnknownDevices       = $Unknown
            CompliancePercentage = if ($Total -gt 0) { [math]::Round(($Compliant / $Total) * 100, 1) } else { 0 }
            RingBreakdown        = $RingBreakdown | Sort-Object NonCompliantDevices -Descending
        }
    }
}
