function Get-RingDefinition {
    <#
    .SYNOPSIS
        Loads Windows Update deployment ring definitions (deferral policy, target
        rollout percentage) from a config file.

    .DESCRIPTION
        Reads a ring-definitions .psd1 file — defaulting to the module's built-in
        Config/RingDefinitions.psd1 — and returns each ring as a typed object.
        This is the model consumed by New-WindowsUpdateRingReport to compute
        deferral-based compliance instead of a static "current build" list.

        Ship your own Config/RingDefinitions.psd1 (same shape) and pass it via
        -Path to match your org's actual ring names and deferral policy.

    .PARAMETER Path
        Path to a ring-definitions .psd1 file. Defaults to the module's
        built-in Config/RingDefinitions.psd1.

    .PARAMETER Name
        Optional filter to return only rings matching these name(s).

    .EXAMPLE
        Get-RingDefinition

    .EXAMPLE
        Get-RingDefinition -Name "Fast","Broad"

    .EXAMPLE
        Get-RingDefinition -Path "C:\Config\OrgRingDefinitions.psd1"

    .OUTPUTS
        PSCustomObject[] with Name, Description, FeatureDeferralDays,
        QualityDeferralDays, DriverDeferralDays, DriverApprovalMethod,
        TargetPercentage
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Path,

        [Parameter(Mandatory = $false)]
        [string[]]$Name
    )

    if (-not $Path) {
        # Module root is one level up from Public/, cross-platform safe.
        $ModuleRoot = Split-Path -Path $PSScriptRoot -Parent
        $Path = Join-Path -Path $ModuleRoot -ChildPath (Join-Path 'Config' 'RingDefinitions.psd1')
    }

    if (-not (Test-Path -Path $Path)) {
        throw "Ring definitions file not found at '$Path'."
    }

    $Data = Import-PowerShellDataFile -Path $Path

    if (-not $Data.Rings) {
        throw "Ring definitions file '$Path' does not contain a 'Rings' array."
    }

    $Rings = foreach ($Ring in $Data.Rings) {
        [PSCustomObject]@{
            Name                 = $Ring.Name
            Description          = $Ring.Description
            FeatureDeferralDays  = [int]$Ring.FeatureDeferralDays
            QualityDeferralDays  = [int]$Ring.QualityDeferralDays
            DriverDeferralDays   = if ($null -ne $Ring.DriverDeferralDays) { [int]$Ring.DriverDeferralDays } else { $null }
            DriverApprovalMethod = $Ring.DriverApprovalMethod
            TargetPercentage     = [int]$Ring.TargetPercentage
        }
    }

    if ($Name) {
        $Rings = $Rings | Where-Object { $_.Name -in $Name }
    }

    $Rings
}
