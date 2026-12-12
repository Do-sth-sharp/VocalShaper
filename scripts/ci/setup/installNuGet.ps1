<#
.SYNOPSIS
    Downloads NuGet.exe, adds it to PATH for vcpkg on Linux/macOS,
    and exports its path to GITHUB_ENV.

.DESCRIPTION
    Downloads the official NuGet command-line executable.

    Windows:
        Saves NuGet.exe as $HOME/.local/nuget.exe.

    Linux/macOS:
        Saves the CIL assembly as $HOME/.local/nuget without the .exe
        extension, grants execute permission, and adds its directory
        to GITHUB_PATH.

    Exports SYSTEM_NUGET_EXE through GITHUB_ENV.

.PARAMETER NuGetUrl
    The official NuGet download URL.

.PARAMETER Destination
    The destination path.
    Defaults to $HOME/.local/nuget.exe on Windows.
    Defaults to $HOME/.local/nuget on Linux/macOS.
#>
[CmdletBinding()]
param(
    [string]$NuGetUrl = 'https://dist.nuget.org/win-x86-commandline/latest/nuget.exe',

    [string]$Destination = $(
        if ($IsWindows) {
            "$HOME/.local/nuget.exe"
        } else {
            "$HOME/.local/nuget"
        }
    )
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Resolve destination.
$Destination = [System.IO.Path]::GetFullPath($Destination)
$destDir = Split-Path -Parent $Destination

if (-not (Test-Path -LiteralPath $destDir)) {
    New-Item -ItemType Directory -Path $destDir -Force |
        Out-Null
}

# Download NuGet.
Write-Host "Downloading NuGet from: $NuGetUrl"

& curl --fail --location --silent --show-error `
    $NuGetUrl `
    --output $Destination

if ($LASTEXITCODE -ne 0) {
    throw "NuGet download failed with exit code $LASTEXITCODE."
}

if (-not (Test-Path -LiteralPath $Destination)) {
    throw "NuGet executable was not downloaded: $Destination"
}

if ((Get-Item -LiteralPath $Destination).Length -eq 0) {
    throw "Downloaded NuGet executable is empty: $Destination"
}

# On Unix, NuGet is a CIL assembly executed through Mono by vcpkg.
if (-not $IsWindows) {
    & chmod +x $Destination

    if ($LASTEXITCODE -ne 0) {
        throw "chmod failed with exit code $LASTEXITCODE."
    }
}

# Add the executable directory to the current process PATH.
$pathSeparator = [System.IO.Path]::PathSeparator
$env:PATH = "$destDir$pathSeparator$env:PATH"

# Add the executable directory to subsequent GitHub Actions steps.
if ($env:GITHUB_PATH) {
    $destDir |
        Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append
}

# Export NuGet executable path.
if ($env:GITHUB_ENV) {
    "SYSTEM_NUGET_EXE=$Destination" |
        Out-File -FilePath $env:GITHUB_ENV -Encoding utf8 -Append
}

Write-Host "NuGet executable: $Destination"
Write-Host "NuGet directory added to PATH: $destDir"
