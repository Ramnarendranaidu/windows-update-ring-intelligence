BeforeAll {
    $ModuleRoot = Split-Path -Path $PSScriptRoot -Parent
    Import-Module (Join-Path -Path $ModuleRoot -ChildPath 'WindowsUpdateRingIntelligence.psd1') -Force
}

Describe 'Get-WindowsRelease' {

    It 'Resolves Windows 11 23H2 from build 22631' {
        Get-WindowsRelease -OSVersion '10.0.22631.3593' | Should -Be 'Windows 11 23H2'
    }

    It 'Resolves Windows 11 24H2 from build 26100' {
        Get-WindowsRelease -OSVersion '10.0.26100.1000' | Should -Be 'Windows 11 24H2'
    }

    It 'Resolves Windows 11 25H2 from build 26200' {
        Get-WindowsRelease -OSVersion '10.0.26200.5074' | Should -Be 'Windows 11 25H2'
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

    It 'Returns a structured object with -AsObject' {
        $Obj = Get-WindowsRelease -OSVersion '10.0.26200.5074' -Edition Enterprise -AsObject
        $Obj.Release | Should -Be 'Windows 11 25H2'
        $Obj.Build | Should -Be '26200'
        $Obj.ServicingBranch | Should -Be '24H2/25H2 (shared)'
    }

    It 'Resolves a shorter Home/Pro servicing window than Enterprise/Education for the same build' {
        $Pro = Get-WindowsRelease -OSVersion '10.0.22631.3593' -Edition Pro -AsObject
        $Ent = Get-WindowsRelease -OSVersion '10.0.22631.3593' -Edition Enterprise -AsObject
        $Pro.EndOfServicing | Should -BeLessThan $Ent.EndOfServicing
    }
}

Describe 'Get-RingDefinition' {

    It 'Loads the default Windows Autopatch rings (Test, First, Fast, Broad)' {
        $Rings = Get-RingDefinition
        $Rings.Name | Should -Contain 'Test'
        $Rings.Name | Should -Contain 'First'
        $Rings.Name | Should -Contain 'Fast'
        $Rings.Name | Should -Contain 'Broad'
    }

    It 'Filters by ring name' {
        $Rings = Get-RingDefinition -Name 'Test'
        $Rings.Count | Should -Be 1
        $Rings[0].FeatureDeferralDays | Should -Be 0
        $Rings[0].QualityDeferralDays | Should -Be 0
    }

    It 'Orders quality deferral days so Test <= First <= Fast <= Broad, matching Autopatch defaults' {
        $Rings = Get-RingDefinition
        $Test  = ($Rings | Where-Object Name -eq 'Test').QualityDeferralDays
        $First = ($Rings | Where-Object Name -eq 'First').QualityDeferralDays
        $Fast  = ($Rings | Where-Object Name -eq 'Fast').QualityDeferralDays
        $Broad = ($Rings | Where-Object Name -eq 'Broad').QualityDeferralDays
        $Test | Should -BeLessOrEqual $First
        $First | Should -BeLessOrEqual $Fast
        $Fast | Should -BeLessOrEqual $Broad
    }

    It 'Includes driver deferral and approval method metadata' {
        $Rings = Get-RingDefinition -Name 'Broad'
        $Rings[0].DriverDeferralDays | Should -Not -BeNullOrEmpty
        $Rings[0].DriverApprovalMethod | Should -Not -BeNullOrEmpty
    }
}

Describe 'New-WindowsUpdateRingReport' {

    It 'Flags a Test-ring device on an old build as non-compliant' {
        $Devices = @(
            [PSCustomObject]@{ DeviceName = 'TEST-01'; OSVersion = '10.0.19045.4291'; RingName = 'Test' }
        )
        $Report = $Devices | New-WindowsUpdateRingReport
        $Report[0].IsRingCompliant | Should -Be $false
    }

    It 'Holds VIP ring to a looser (further-behind) bar than Test' {
        # Same build, different ring: Test has 0-day feature deferral so it must
        # be on the newest release; VIP has a 30-day feature deferral so it's
        # allowed to lag. VIP's "days behind" should never exceed Test's for
        # the same device/build.
        $TestDevice = [PSCustomObject]@{ DeviceName = 'D1'; OSVersion = '10.0.22631.3593'; RingName = 'Test' }
        $VipDevice  = [PSCustomObject]@{ DeviceName = 'D1'; OSVersion = '10.0.22631.3593'; RingName = 'VIP' }

        $TestReport = $TestDevice | New-WindowsUpdateRingReport
        $VipReport  = $VipDevice  | New-WindowsUpdateRingReport

        $VipReport[0].DaysBehindRingExpectation | Should -BeLessOrEqual $TestReport[0].DaysBehindRingExpectation
    }

    It 'Filters by RingName' {
        $Devices = @(
            [PSCustomObject]@{ DeviceName = 'TEST-01'; OSVersion = '10.0.26200.5074'; RingName = 'Test' }
            [PSCustomObject]@{ DeviceName = 'BROAD-01'; OSVersion = '10.0.22631.3593'; RingName = 'Broad' }
        )
        $Report = $Devices | New-WindowsUpdateRingReport -RingName 'Test'
        $Report.Count | Should -Be 1
        $Report[0].DeviceName | Should -Be 'TEST-01'
    }
}

Describe 'Get-FleetHealthSummary' {

    It 'Rolls up total, compliant, and non-compliant device counts' {
        $Devices = @(
            [PSCustomObject]@{ DeviceName = 'D1'; OSVersion = '10.0.26200.5074'; RingName = 'Test' }
            [PSCustomObject]@{ DeviceName = 'D2'; OSVersion = '10.0.19045.4291'; RingName = 'Test' }
            [PSCustomObject]@{ DeviceName = 'D3'; OSVersion = '10.0.22631.3593'; RingName = 'Broad' }
        )
        $Report  = $Devices | New-WindowsUpdateRingReport
        $Summary = $Report | Get-FleetHealthSummary

        $Summary.TotalDevices | Should -Be 3
        ($Summary.CompliantDevices + $Summary.NonCompliantDevices + $Summary.UnknownDevices) | Should -Be 3
    }

    It 'Produces a per-ring breakdown' {
        $Devices = @(
            [PSCustomObject]@{ DeviceName = 'D1'; OSVersion = '10.0.26200.5074'; RingName = 'Test' }
            [PSCustomObject]@{ DeviceName = 'D2'; OSVersion = '10.0.22631.3593'; RingName = 'Broad' }
        )
        $Report  = $Devices | New-WindowsUpdateRingReport
        $Summary = $Report | Get-FleetHealthSummary

        $Summary.RingBreakdown.Ring | Should -Contain 'Test'
        $Summary.RingBreakdown.Ring | Should -Contain 'Broad'
    }
}
