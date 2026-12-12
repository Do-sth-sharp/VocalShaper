<#
.SYNOPSIS
    Configures the NuGet source required by the vcpkg binary cache on all platforms.

.PARAMETER VcpkgExe
    The path to the vcpkg executable.

.PARAMETER FeedUrl
    The NuGet feed URL.

.PARAMETER Username
    The username for the NuGet source.

.PARAMETER Token
    The API token used for authentication (stored in clear text).

.PARAMETER UseSystemNuGet
    If $true, uses the system-installed nuget (for Linux ARM64).
    Otherwise, gets nuget.exe through vcpkg fetch nuget (for Windows, macOS, and Linux x64).
#>
param(
    [Parameter(Mandatory)][string]$VcpkgExe,
    [Parameter(Mandatory)][string]$FeedUrl,
    [Parameter(Mandatory)][string]$Username,
    [Parameter(Mandatory)][string]$Token,
    [switch]$UseSystemNuGet
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Invoke-NuGet {
    param([string]$NuGetExe, [string[]]$Arguments)

    # Invoke directly on Windows; CIL assemblies on Linux/macOS require execution through mono.
    if ($IsWindows) {
        & $NuGetExe @Arguments
    } else {
        & mono $NuGetExe @Arguments
    }

    if ($LASTEXITCODE -ne 0) {
        throw "nuget exited with code $LASTEXITCODE"
    }
}


# Get the nuget path.
if ($UseSystemNuGet) {
    # Prefer nuget.exe downloaded by installNuGet.ps1 and exported as SYSTEM_NUGET_EXE.
    $nugetExe = $env:SYSTEM_NUGET_EXE
    if (-not $nugetExe) {
        $nugetExe = (Get-Command nuget -ErrorAction SilentlyContinue)?.Source
    }
    if (-not $nugetExe) { $nugetExe = "$HOME/.local/nuget" }
    Write-Host "Using system nuget: $nugetExe"
} else {
    $nugetExe = (& $VcpkgExe fetch nuget 2>&1) | Select-Object -Last 1
    Write-Host "Using vcpkg-fetched nuget: $nugetExe"
}

# Remove the existing source, ignoring errors when it does not exist.
try {
    Invoke-NuGet $nugetExe @('sources', 'remove', '-Name', 'GitHubPackages')
} catch {
    Write-Host "No existing source 'GitHubPackages' to remove, continuing..."
}

# Add the new source.
Invoke-NuGet $nugetExe @(
    'sources', 'add',
    '-Source', $FeedUrl,
    '-StorePasswordInClearText',
    '-Name', 'GitHubPackages',
    '-UserName', $Username,
    '-Password', $Token
)

# Set the API key.
Invoke-NuGet $nugetExe @('setapikey', $Token, '-Source', $FeedUrl)

Write-Host "NuGet source 'GitHubPackages' configured successfully."
