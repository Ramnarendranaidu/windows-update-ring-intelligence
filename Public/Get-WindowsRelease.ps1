function Get-WindowsRelease {
    <#
    .SYNOPSIS
        Resolves a Windows OS version string to a release name, with optional
        edition-aware end-of-servicing metadata.

    .DESCRIPTION
        Parses an OS version string (e.g. "10.0.22631.3593") and maps the build
        number segment to the corresponding Windows 10 / Windows 11 release
        (e.g. "Windows 11 23H2"). Used as the core lookup for Update Ring
        Intelligence reporting so raw build numbers pulled from Intune / MDM /
        WSUS / Nerdio inventory can be translated into readable release labels.

        Pass -AsObject to get a full object back (release name, build, whether
        it's an enablement-package release sharing a servicing branch, and
        edition-aware end-of-servicing date) instead of a plain string.

    .PARAMETER OSVersion
        The full OS version string, typically in the form "Major.Minor.Build.Revision"
        (e.g. from Win32_OperatingSystem.Version, Get-ComputerInfo, or Intune device inventory).

    .PARAMETER Edition
        Device edition, used only to resolve the correct end-of-servicing date
        when -AsObject is used. Enterprise/Education get a longer servicing
        window (36 months) than Home/Pro (24 months). Defaults to "Enterprise"
        since that's the common case for managed enterprise fleets.

    .PARAMETER AsObject
        Return a structured [PSCustomObject] instead of a plain release-name string.

    .EXAMPLE
        Get-WindowsRelease -OSVersion "10.0.22631.3593"
        Windows 11 23H2

    .EXAMPLE
        Get-WindowsRelease -OSVersion "10.0.26200.5074" -Edition Pro -AsObject

        Build            : 26200
        Release          : Windows 11 25H2
        MajorOS          : Windows 11
        ServicingBranch  : 24H2/25H2 (shared)
        Edition          : Pro
        EndOfServicing   : 2027-09-30
        IsSupported      : True

    .OUTPUTS
        System.String, or PSCustomObject when -AsObject is specified.
    #>
    [CmdletBinding()]
    [OutputType([string], [PSCustomObject])]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [string]$OSVersion,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Home', 'Pro', 'Enterprise', 'Education')]
        [string]$Edition = 'Enterprise',

        [Parameter(Mandatory = $false)]
        [switch]$AsObject
    )

    process {
        # Uses the shared $script:WindowsReleaseTable populated once at module
        # import by Private/ReleaseTable.ps1 — the single source of truth also
        # consumed by New-WindowsUpdateRingReport for deferral math.
        if ([string]::IsNullOrWhiteSpace($OSVersion)) {
            if ($AsObject) {
                return [PSCustomObject]@{
                    Build = $null; Release = "Unknown"; MajorOS = "Unknown"
                    ServicingBranch = $null; Edition = $Edition
                    EndOfServicing = $null; IsSupported = $false
                }
            }
            return "Unknown"
        }

        $Parts = $OSVersion -split '\.'

        if ($Parts.Count -lt 3) {
            if ($AsObject) {
                return [PSCustomObject]@{
                    Build = $null; Release = "Unknown"; MajorOS = "Unknown"
                    ServicingBranch = $null; Edition = $Edition
                    EndOfServicing = $null; IsSupported = $false
                }
            }
            return "Unknown"
        }

        $Build = $Parts[2]
        $Entry = $script:WindowsReleaseTable[$Build]

        if (-not $AsObject) {
            if ($Entry) { return $Entry.Release }
            return "Unknown (Build $Build)"
        }

        if (-not $Entry) {
            return [PSCustomObject]@{
                Build           = $Build
                Release         = "Unknown (Build $Build)"
                MajorOS         = "Unknown"
                ServicingBranch = $null
                Edition         = $Edition
                EndOfServicing  = $null
                IsSupported     = $false
            }
        }

        $EolKey = if ($Edition -in @('Home', 'Pro')) { 'HomePro' } else { 'EntEdu' }
        $EolDate = [datetime]$Entry.EOL[$EolKey]

        [PSCustomObject]@{
            Build           = $Build
            Release         = $Entry.Release
            MajorOS         = $Entry.MajorOS
            ServicingBranch = $Entry.Branch
            Edition         = $Edition
            EndOfServicing  = $EolDate
            IsSupported     = ((Get-Date) -lt $EolDate)
        }
    }
}
