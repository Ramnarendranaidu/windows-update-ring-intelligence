@{
    RootModule        = 'WindowsUpdateRingIntelligence.psm1'
    ModuleVersion     = '3.0.0'
    GUID              = '3f2a6b8e-9c1d-4e2a-9b7e-1f5c6d8a2b40'
    Author            = 'Ramnarendra Naidu Gadi Sri Venkata'
    CompanyName       = 'Independent'
    Copyright         = '(c) Ramnarendra Naidu Gadi Sri Venkata. MIT Licensed.'
    Description       = 'Resolves Windows OS build numbers to release names (through 25H2) and reports Windows Autopatch / Intune ring compliance (feature, quality, and driver deferral) for any Intune-managed Windows endpoint fleet.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @('Get-WindowsRelease', 'Get-RingInputSelection', 'New-WindowsUpdateRingReport', 'Get-IntuneDeviceInventory', 'Get-RingDefinition', 'Get-FleetHealthSummary')
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('Windows', 'WindowsUpdate', 'Intune', 'WindowsAutopatch', 'WUfB', 'FeatureUpdate', 'QualityUpdate', 'DeploymentRings', 'EndpointManagement')
            LicenseUri = 'https://opensource.org/licenses/MIT'
            ProjectUri = 'https://github.com/Ramnarendranaidu/windows-update-ring-intelligence'
        }
    }
}
