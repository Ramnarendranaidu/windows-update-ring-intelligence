@{
    RootModule        = 'WindowsUpdateRingIntelligence.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '3f2a6b8e-9c1d-4e2a-9b7e-1f5c6d8a2b40'
    Author            = 'Ramnarendra Naidu Gadi Sri Venkata'
    CompanyName       = 'Independent'
    Copyright         = '(c) Ramnarendra Naidu Gadi Sri Venkata. MIT Licensed.'
    Description       = 'Resolves Windows OS build numbers to release names and reports device compliance against Windows Update / Feature Update deployment rings (Intune, Nerdio Manager, WSUS).'
    PowerShellVersion = '5.1'
    FunctionsToExport = @('Get-WindowsRelease', 'Get-RingInputSelection', 'New-WindowsUpdateRingReport', 'Get-IntuneDeviceInventory')
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('Windows', 'WindowsUpdate', 'Intune', 'AVD', 'NerdioManager', 'FeatureUpdate', 'DeploymentRings', 'WSUS')
            LicenseUri = 'https://opensource.org/licenses/MIT'
            ProjectUri = 'https://github.com/Ramnarendranaidu/windows-update-ring-intelligence'
        }
    }
}
