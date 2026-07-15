BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '..\WindowsUpdateRingIntelligence.psd1') -Force
}

Describe 'Get-WindowsRelease' {

    It 'Resolves Windows 11 23H2 from build 22631' {
        Get-WindowsRelease -OSVersion '10.0.22631.3593' | Should -Be 'Windows 11 23H2'
    }

    It 'Resolves Windows 11 24H2 from build 26100' {
        Get-WindowsRelease -OSVersion '10.0.26100.1000' | Should -Be 'Windows 11 24H2'
    }

    It 'Resolves Windows 10 22H2 from build 19045' {
        Get-WindowsRelease -OSVersion '10.0.19045.4291' | Should -Be 'Windows 10 22H2'
    }

    It 'Returns Unknown for empty input' {
        Get-WindowsRelease -OSVersion '' | Should -Be 'Unknown'
    }

    It 'Returns Unknown (Build) for an unmapped build number' {
        Get-WindowsRelease -OSVersion '10.0.99999.1' | Should -Be 'Unknown (Build 99999)'
    }

    It 'Accepts pipeline input' {
        $Results = @('10.0.19045.4291', '10.0.22631.3593') | Get-WindowsRelease
        $Results | Should -Be @('Windows 10 22H2', 'Windows 11 23H2')
    }
}
