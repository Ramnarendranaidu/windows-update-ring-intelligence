$Public  = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Public')  -Filter '*.ps1' -ErrorAction SilentlyContinue)
$Private = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Private') -Filter '*.ps1' -ErrorAction SilentlyContinue)

foreach ($File in @($Public + $Private)) {
    try {
        . $File.FullName
    }
    catch {
        Write-Error "Failed to import function $($File.FullName): $_"
    }
}

Export-ModuleMember -Function $Public.BaseName
