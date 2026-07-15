function Get-WindowsRelease {
    <#
    .SYNOPSIS
        Resolves a Windows OS version string to a human-readable release name.

    .DESCRIPTION
        Parses an OS version string (e.g. "10.0.22631.3593") and maps the build
        number segment to the corresponding Windows 10 / Windows 11 release
        (e.g. "Windows 11 23H2"). Used as the core lookup for Update Ring
        Intelligence reporting so raw build numbers pulled from Intune / MDM /
        WSUS / Nerdio inventory can be translated into readable release labels.

    .PARAMETER OSVersion
        The full OS version string, typically in the form "Major.Minor.Build.Revision"
        (e.g. from Win32_OperatingSystem.Version, Get-ComputerInfo, or Intune device inventory).

    .EXAMPLE
        Get-WindowsRelease -OSVersion "10.0.22631.3593"
        Windows 11 23H2

    .EXAMPLE
        "10.0.19045.4291","10.0.26100.1000" | ForEach-Object { Get-WindowsRelease -OSVersion $_ }
        Windows 10 22H2
        Windows 11 24H2

    .OUTPUTS
        System.String
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [string]$OSVersion
    )

    process {
        if ([string]::IsNullOrWhiteSpace($OSVersion)) {
            return "Unknown"
        }

        $Parts = $OSVersion -split '\.'

        if ($Parts.Count -lt 3) {
            return "Unknown"
        }

        $Build = $Parts[2]

        switch ($Build) {
            "19041" { "Windows 10 2004" }
            "19042" { "Windows 10 20H2" }
            "19043" { "Windows 10 21H1" }
            "19044" { "Windows 10 21H2" }
            "19045" { "Windows 10 22H2" }
            "22000" { "Windows 11 21H2" }
            "22621" { "Windows 11 22H2" }
            "22631" { "Windows 11 23H2" }
            "26100" { "Windows 11 24H2" }
            default { "Unknown (Build $Build)" }
        }
    }
}
