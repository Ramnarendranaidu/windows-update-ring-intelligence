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

    It 'Loads the default built-in ring definitions' {
        $Rings = Get-RingDefinition
        $Rings.Name | Should -Contain 'Pilot'
        $Rings.Name | Should -Contain 'Broad'
        $Rings.Name | Should -Contain 'Critical'
    }

    It 'Filters by ring name' {
        $Rings = Get-RingDefinition -Name 'Pilot'
        $Rings.Count | Should -Be 1
        $Rings[0].FeatureDeferralDays | Should -Be 0
    }

    It 'Orders deferral days so Pilot <= Fast <= Broad <= Critical' {
        $Rings = Get-RingDefinition
        $Pilot    = ($Rings | Where-Object Name -eq 'Pilot').FeatureDeferralDays
        $Fast     = ($Rings | Where-Object Name -eq 'Fast').FeatureDeferralDays
        $Broad    = ($Rings | Where-Object Name -eq 'Broad').FeatureDeferralDays
        $Critical = ($Rings | Where-Object Name -eq 'Critical').FeatureDeferralDays
        $Pilot | Should -BeLessOrEqual $Fast
        $Fast | Should -BeLessOrEqual $Broad
        $Broad | Should -BeLessOrEqual $Critical
    }
}

Describe 'New-WindowsUpdateRingReport' {

    It 'Flags a Pilot-ring device on an old build as non-compliant' {
        $Devices = @(
            [PSCustomObject]@{ DeviceName = 'PILOT-01'; OSVersion = '10.0.19045.4291'; RingName = 'Pilot' }
        )
        $Report = $Devices | New-WindowsUpdateRingReport
        $Report[0].IsRingCompliant | Should -Be $false
    }

    It 'Holds Critical ring to a looser (further-behind) bar than Pilot' {
        # Same build, different ring: Pilot has 0-day deferral so it must be on
        # the newest release; Critical has a 120-day deferral so it's allowed
        # to lag. A build that's non-compliant for Pilot may still be
        # non-compliant for Critical, but Critical's "days behind" should never
        # exceed Pilot's for the same device.
        $PilotDevice = [PSCustomObject]@{ DeviceName = 'D1'; OSVersion = '10.0.22631.3593'; RingName = 'Pilot' }
        $CriticalDevice = [PSCustomObject]@{ DeviceName = 'D1'; OSVersion = '10.0.22631.3593'; RingName = 'Critical' }

        $PilotReport = $PilotDevice | New-WindowsUpdateRingReport
        $CriticalReport = $CriticalDevice | New-WindowsUpdateRingReport

        $CriticalReport[0].DaysBehindRingExpectation | Should -BeLessOrEqual $PilotReport[0].DaysBehindRingExpectation
    }

    It 'Filters by RingName' {
        $Devices = @(
            [PSCustomObject]@{ DeviceName = 'PILOT-01'; OSVersion = '10.0.26200.5074'; RingName = 'Pilot' }
            [PSCustomObject]@{ DeviceName = 'BROAD-01'; OSVersion = '10.0.22631.3593'; RingName = 'Broad' }
        )
        $Report = $Devices | New-WindowsUpdateRingReport -RingName 'Pilot'
        $Report.Count | Should -Be 1
        $Report[0].DeviceName | Should -Be 'PILOT-01'
    }
}
