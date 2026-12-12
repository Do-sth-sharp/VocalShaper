<#
.SYNOPSIS
    Downloads NuGet.exe, adds it to PATH for vcpkg on Linux/macOS, and writes the path to GITHUB_ENV.

.DESCRIPTION
    Downloads the latest NuGet.exe from the official address.
    On Linux/macOS, saves the assembly as `nuget` without the .exe extension so vcpkg can
    find it through PATH in VCPKG_FORCE_SYSTEM_BINARIES mode and invoke it through
    mono (vcpkg automatically adds the mono prefix to the nuget executable it finds).
    Also writes the path to $GITHUB_ENV as SYSTEM_NUGET_EXE for use by addNuGetSource.ps1.

.PARAMETER NuGetUrl
    The download URL for NuGet.exe. Defaults to the official latest-release URL.

.PARAMETER Destination
    The path where the NuGet assembly is saved.
    Defaults to $HOME/.local/nuget (without the .exe extension) on Linux/macOS.
    Defaults to $HOME/.local/nuget.exe on Windows.
#>
param(
    [string]$NuGetUrl    = 'https://dist.nuget.org/win-x86-commandline/latest/nuget.exe',
    [string]$Destination = $(if ($IsWindows) { "$HOME/.local/nuget.exe" } else { "$HOME/.local/nuget" })
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$destDir = Split-Path -Parent $Destination
if (-not (Test-Path $destDir)) {
    New-Item -ItemType Directory -Path $destDir | Out-Null
}

Write-Host ":: Downloading NuGet from $NuGetUrl..."
& curl -sL $NuGetUrl -o $Destination
Write-Host "   Saved to: $Destination"

if (-not $IsWindows) {
    # vcpkg automatically invokes the discovered nuget executable with mono in VCPKG_FORCE_SYSTEM_BINARIES mode.
    # The file must be a CIL assembly (not a shell script), so save it without an extension and grant execute permission.
    & chmod +x $Destination

    # Write the directory to GITHUB_PATH so subsequent steps include it in PATH.
    $githubPath = $env:GITHUB_PATH
    if ($githubPath) {
        $destDir | Out-File -FilePath $githubPath -Encoding utf8 -Append
        Write-Host ":: $destDir added to GITHUB_PATH"
    } else {
        $env:PATH = "${destDir}:$($env:PATH)"
        Write-Host ":: $destDir added to current PATH"
    }
}

$githubEnv = $env:GITHUB_ENV
if ($githubEnv) {
    "SYSTEM_NUGET_EXE=$Destination" | Out-File -FilePath $githubEnv -Encoding utf8 -Append
    Write-Host ":: SYSTEM_NUGET_EXE written to GITHUB_ENV"
} else {
    Write-Warning 'GITHUB_ENV is not set; skipping environment export.'
}
