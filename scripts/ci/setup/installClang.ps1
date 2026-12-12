
[CmdletBinding()]
param(
    [string]$Version = "latest",

    [string]$InstallRoot = "",

    [ValidateSet("User", "Machine", "Process")]
    [string]$EnvironmentScope = "User",

    [ValidateSet("Auto", "x64", "ARM64", "x86", "ARM")]
    [string]$Architecture = "Auto",

    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$Repository = "llvm/llvm-project"
$ApiBase = "https://api.github.com/repos/$Repository/releases"

# ------------------------------------------------------------
# Detect platform
# ------------------------------------------------------------

function ConvertTo-NormalizedArchitecture {
    param(
        [string]$Architecture
    )

    switch -Regex ($Architecture) {
        '^(?i:x64|amd64|x86_64)$' {
            return "x64"
        }

        '^(?i:arm64|aarch64)$' {
            return "ARM64"
        }

        '^(?i:x86|i386|i686)$' {
            return "x86"
        }

        '^(?i:arm|arm32|armv7|armv7l)$' {
            return "ARM"
        }

        default {
            throw "Unsupported architecture: $Architecture"
        }
    }
}

function Get-PlatformInfo {
    $os = if ($IsWindows) {
        "Windows"
    }
    elseif ($IsLinux) {
        "Linux"
    }
    elseif ($IsMacOS) {
        "macOS"
    }
    else {
        throw "Unsupported operating system."
    }

    $hostArch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
    $arch = ConvertTo-NormalizedArchitecture $hostArch

    if ($Architecture -ne "Auto") {
        $requestedArch = ConvertTo-NormalizedArchitecture $Architecture

        if ($requestedArch -ne $arch) {
            throw "Native package installation requires host architecture $arch. Requested: $requestedArch"
        }
    }

    [PSCustomObject]@{
        OS = $os
        Architecture = $arch
    }
}

# ------------------------------------------------------------
# Get release
# ------------------------------------------------------------


function Get-LLVMRelease {
    if ($Version -eq "latest") {
        $url = "$ApiBase/latest"

        $release = Invoke-RestMethod `
            -Uri $url `
            -Headers @{
                "Accept" = "application/vnd.github+json"
                "User-Agent" = "LLVM-PowerShell-Installer"
            }

        return $release
    }

    $normalizedVersion = $Version -replace '^llvmorg-', ''

    if ($normalizedVersion -notmatch '^\d+(\.\d+){0,2}$') {
        throw "Invalid LLVM version: $Version"
    }

    $parts = $normalizedVersion.Split('.')

    if ($parts.Count -eq 3) {
        # Exact version lookup.
        $tag = "llvmorg-$normalizedVersion"

        $url = "$ApiBase/tags/$tag"

        return Invoke-RestMethod `
            -Uri $url `
            -Headers @{
                "Accept" = "application/vnd.github+json"
                "User-Agent" = "LLVM-PowerShell-Installer"
            }
    }

    # Partial version lookup.
    $releases = Invoke-RestMethod `
        -Uri "$ApiBase?per_page=100" `
        -Headers @{
            "Accept" = "application/vnd.github+json"
            "User-Agent" = "LLVM-PowerShell-Installer"
        }

    $prefix = "llvmorg-$normalizedVersion"

    $matched = @(
        $releases | Where-Object {
            $_.tag_name -match '^llvmorg-\d+(\.\d+){2}$' -and
            $_.tag_name.StartsWith("$prefix.")
        }
    )

    if ($matched.Count -eq 0) {
        throw "No LLVM release found for version: $Version"
    }

    return $matched |
        Sort-Object {
            [version]($_.tag_name -replace '^llvmorg-', '')
        } -Descending |
        Select-Object -First 1
}

# ------------------------------------------------------------
# Select binary package
# ------------------------------------------------------------

function Get-LLVMAsset {
    param(
        $Release,
        $Platform,
        $Arch
    )

    $assets = @(
        $Release.assets |
        Where-Object {
            $_.name -match '\.tar\.xz$'
        }
    )

    switch ($Platform) {
        "Windows" {
            $osPattern = "(windows-msvc|win64|woa64)"
        }
        "Linux" {
            $osPattern = "(Linux|linux)"
        }
        "macOS" {
            $osPattern = "(Darwin|macOS|macos)"
        }
    }

    switch ($Arch) {
        "x64" {
            $archPattern = "(x86_64|X64|win64)"
        }
        "ARM64" {
            $archPattern = "(aarch64|ARM64|arm64|woa64)"
        }
        "x86" {
            $archPattern = "(i386|i686|win32)"
        }
        "ARM" {
            $archPattern = "(armv7|armhf|arm32)"
        }
    }

    $candidates = @(
        $assets | Where-Object {
            $_.name -match $osPattern -and
            $_.name -match $archPattern -and
            $_.name -match '^(clang\+llvm-|LLVM-)'
        }
    )

    # Prefer complete clang+llvm development archives.
    $asset = $candidates |
        Sort-Object @{
            Expression = {
                if ($_.name.StartsWith("clang+llvm-")) { 0 } else { 1 }
            }
        } |
        Select-Object -First 1

    if (-not $asset) {
        Write-Warning "No official LLVM archive found for $Platform / $Arch."
        return $null
    }

    return $asset
}

# ------------------------------------------------------------
# System package manager fallback (macOS / Homebrew)
# ------------------------------------------------------------

function Get-HomebrewCommand {
    $command = Get-Command brew -ErrorAction SilentlyContinue
    if ($command) {
        return $command.Source
    }

    $candidates = @(
        "/opt/homebrew/bin/brew",
        "/usr/local/bin/brew"
    )

    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) {
            return $candidate
        }
    }

    throw "Homebrew was not found. Install Homebrew before using the macOS fallback."
}

function Test-LLVMVersionRequest {
    param(
        [Parameter(Mandatory)]
        [string]$InstalledVersion,

        [Parameter(Mandatory)]
        [string]$RequestedVersion
    )

    $requested = $RequestedVersion -replace '^llvmorg-', ''
    $installed = $InstalledVersion.Trim()

    if ($requested -eq "latest") {
        return $true
    }

    if ($requested -notmatch '^\d+(\.\d+){0,2}$') {
        throw "Invalid LLVM version request: $RequestedVersion"
    }

    return $installed -eq $requested -or
        ($requested.Split('.').Count -lt 3 -and
         $installed.StartsWith("$requested."))
}

function Install-LLVMViaHomebrew {
    param(
        [Parameter(Mandatory)]
        [string]$ExpectedVersion
    )

    if ($InstallRoot) {
        throw "InstallRoot cannot be used with the Homebrew fallback. Homebrew manages the installation prefix."
    }

    $brew = Get-HomebrewCommand

    Write-Host "Falling back to Homebrew..."
    Write-Host "Running: brew install llvm"

    & $brew install llvm
    if ($LASTEXITCODE -ne 0) {
        throw "Homebrew failed to install LLVM (exit code $LASTEXITCODE)."
    }

    $versionOutput = & $brew list --versions llvm
    if ($LASTEXITCODE -ne 0 -or -not $versionOutput) {
        throw "Unable to determine the installed Homebrew LLVM version."
    }

    # Expected output: llvm 23.1.7
    $versionParts = ($versionOutput | Select-Object -First 1).Trim() -split '\s+'
    if ($versionParts.Count -lt 2) {
        throw "Unexpected output from 'brew list --versions llvm': $versionOutput"
    }

    $installedVersion = $versionParts[-1]

    # Homebrew may append a formula revision, e.g. 23.1.7_1.
    # The suffix is Homebrew packaging metadata, not an upstream LLVM version.
    # Compare the upstream version while retaining the full value for diagnostics.
    $versionMatch = [regex]::Match(
        $installedVersion,
        '^(?<upstream>\d+(?:\.\d+){0,2})(?:_(?<revision>\d+))?$'
    )

    if (-not $versionMatch.Success) {
        throw "Unable to parse Homebrew LLVM version: $installedVersion"
    }

    $installedUpstreamVersion = $versionMatch.Groups["upstream"].Value

    if ($installedUpstreamVersion -ne $ExpectedVersion) {
        throw @"
Homebrew installed LLVM $installedVersion (upstream version $installedUpstreamVersion), but the requested release is $ExpectedVersion.
The fallback will not silently substitute a different LLVM version.
"@
    }

    if ($versionMatch.Groups["revision"].Success) {
        Write-Host "Homebrew formula revision: $($versionMatch.Groups['revision'].Value)"
    }

    $prefixOutput = & $brew --prefix llvm
    if ($LASTEXITCODE -ne 0 -or -not $prefixOutput) {
        throw "Unable to determine the Homebrew LLVM installation prefix."
    }

    $llvmHome = ($prefixOutput | Select-Object -First 1).Trim()
    $clang = Join-Path $llvmHome "bin/clang"
    $clangxx = Join-Path $llvmHome "bin/clang++"

    if (-not (Test-Path $clang) -or -not (Test-Path $clangxx)) {
        throw "Homebrew LLVM installation is incomplete. Expected clang and clang++ under: $llvmHome/bin"
    }

    return $llvmHome
}

# ------------------------------------------------------------
# Extract package
# ------------------------------------------------------------

function Install-LLVMArchive {
    param(
        $Asset,
        $Destination
    )

    $downloadDir = Join-Path ([System.IO.Path]::GetTempPath()) "llvm-installer"
    $archive = Join-Path $downloadDir $Asset.name
    $extractDir = Join-Path $downloadDir "extract"

    New-Item -ItemType Directory -Force -Path $downloadDir | Out-Null

    if (Test-Path $extractDir) {
        Remove-Item $extractDir -Recurse -Force
    }

    New-Item -ItemType Directory -Force -Path $extractDir | Out-Null

    Write-Host "Downloading $($Asset.name)..."

    Invoke-WebRequest `
        -Uri $Asset.browser_download_url `
        -OutFile $archive

    Write-Host "Extracting archive..."

    tar -xf $archive -C $extractDir

    # Locate the actual LLVM installation directory.
    $clang = Get-ChildItem $extractDir `
        -Filter "clang.exe" -Recurse -File -ErrorAction SilentlyContinue |
        Select-Object -First 1

    if (-not $clang) {
        $clang = Get-ChildItem $extractDir `
            -Filter "clang" -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object {
                $_.Directory.Name -eq "bin"
            } |
            Select-Object -First 1
    }

    if (-not $clang) {
        throw "clang executable not found in archive."
    }

    $sourceRoot = Split-Path $clang.Directory.FullName -Parent

    if (Test-Path $Destination) {
        if (-not $Force) {
            throw "Installation directory already exists: $Destination. Use -Force to replace it."
        }

        Remove-Item $Destination -Recurse -Force
    }

    New-Item -ItemType Directory -Force `
        -Path (Split-Path $Destination -Parent) | Out-Null

    Move-Item -Path $sourceRoot -Destination $Destination

    Remove-Item $downloadDir -Recurse -Force

    return $Destination
}

# ------------------------------------------------------------
# Configure environment variables
# ------------------------------------------------------------

function Set-LLVMEnvironment {
    param(
        [string]$LLVMHome
    )

    $bin = Join-Path $LLVMHome "bin"

    if (-not (Test-Path $bin)) {
        throw "LLVM bin directory does not exist: $bin"
    }

    if ($EnvironmentScope -eq "Process") {
        [Environment]::SetEnvironmentVariable("LLVM_HOME", $LLVMHome, "Process")

        if (($env:PATH -split [System.IO.Path]::PathSeparator) -notcontains $bin) {
            $env:PATH = "$bin$([System.IO.Path]::PathSeparator)$env:PATH"
        }

        return
    }

    if ($IsWindows -or $env:OS -eq "Windows_NT") {
        $target = if ($EnvironmentScope -eq "Machine") {
            [EnvironmentVariableTarget]::Machine
        }
        else {
            [EnvironmentVariableTarget]::User
        }

        [Environment]::SetEnvironmentVariable("LLVM_HOME", $LLVMHome, $target)

        $oldPath = [Environment]::GetEnvironmentVariable("PATH", $target)

        $entries = @($oldPath -split ';' | Where-Object { $_ })

        $entries = @(
            $entries | Where-Object {
                $_.TrimEnd('\') -ine $bin.TrimEnd('\')
            }
        )

        $newPath = (@($bin) + $entries) -join ';'

        [Environment]::SetEnvironmentVariable("PATH", $newPath, $target)

        $env:LLVM_HOME = $LLVMHome
        $env:PATH = "$bin;$env:PATH"
    }
    else {
        if ($EnvironmentScope -eq "Machine") {
            throw "Machine scope is not supported on this platform."
        }

        $profileFile = $PROFILE
        $profileDirectory = Split-Path -Parent $profileFile

        if (-not (Test-Path $profileDirectory)) {
            New-Item -ItemType Directory -Force -Path $profileDirectory | Out-Null
        }

        if (-not (Test-Path $profileFile)) {
            New-Item -ItemType File -Force -Path $profileFile | Out-Null
        }

        $begin = "# BEGIN LLVM ENVIRONMENT"
        $end = "# END LLVM ENVIRONMENT"

        $content = Get-Content $profileFile -Raw -ErrorAction SilentlyContinue

        if (-not $content) {
            $content = ""
        }

        $block = @"
$begin
`$env:LLVM_HOME = '$LLVMHome'
if (`$env:PATH -notlike "*$bin*") {
    `$env:PATH = '$bin' + [System.IO.Path]::PathSeparator + `$env:PATH
}
$end
"@

        $pattern = "(?s)" + [regex]::Escape($begin) +
            ".*?" + [regex]::Escape($end)

        if ($content -match $pattern) {
            $content = [regex]::Replace($content, $pattern, [System.Text.RegularExpressions.MatchEvaluator]{
                param($match)
                $block
            })
        }
        else {
            $content += "`n$block`n"
        }

        Set-Content -Path $profileFile -Value $content -Encoding utf8

        $env:LLVM_HOME = $LLVMHome
        $env:PATH = "$bin$([System.IO.Path]::PathSeparator)$env:PATH"
    }
}

function Set-GitHubActionsEnvironment {
    param(
        [string]$LLVMHome
    )

    if (-not $env:GITHUB_ENV -or -not $env:GITHUB_PATH) {
        return
    }

    $bin = Join-Path $LLVMHome "bin"

    # Set LLVM_HOME for subsequent GitHub Actions steps.
    "LLVM_HOME=$LLVMHome" |
        Out-File -FilePath $env:GITHUB_ENV -Encoding utf8 -Append

    # Add LLVM bin to the beginning of PATH.
    $bin |
        Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append

    Write-Host "GitHub Actions environment configured."
    Write-Host "LLVM_HOME=$LLVMHome"
    Write-Host "PATH priority: $bin"
}

# ------------------------------------------------------------
# Main
# ------------------------------------------------------------

$platformInfo = Get-PlatformInfo

Write-Host "Platform: $($platformInfo.OS)"
Write-Host "Architecture: $($platformInfo.Architecture)"

$release = Get-LLVMRelease

$releaseVersion = $release.tag_name -replace '^llvmorg-', ''
Write-Host "LLVM version: $($release.tag_name)"

$asset = Get-LLVMAsset `
    -Release $release `
    -Platform $platformInfo.OS `
    -Arch $platformInfo.Architecture

if ($asset) {
    Write-Host "Selected package: $($asset.name)"

    if (-not $InstallRoot) {
        $base = if ($platformInfo.OS -eq "Windows") {
            Join-Path $HOME ".local\opt"
        }
        else {
            Join-Path $HOME ".local/opt"
        }

        $InstallRoot = Join-Path $base "llvm-$releaseVersion"
    }

    $InstallRoot = [System.IO.Path]::GetFullPath($InstallRoot)

    $llvmHome = Install-LLVMArchive `
        -Asset $asset `
        -Destination $InstallRoot
}
elseif ($platformInfo.OS -eq "macOS") {
    # The official LLVM release has no macOS archive for this platform.
    # Homebrew is the native macOS package-manager fallback.
    if (-not (Test-LLVMVersionRequest `
        -InstalledVersion $releaseVersion `
        -RequestedVersion $Version)) {
        throw "The selected GitHub release does not satisfy the requested LLVM version: $Version"
    }

    $llvmHome = Install-LLVMViaHomebrew -ExpectedVersion $releaseVersion
}
else {
    throw @"
No matching official LLVM binary package is available.

Platform: $($platformInfo.OS)
Architecture: $($platformInfo.Architecture)
Version: $($release.tag_name)

No system package-manager fallback is configured for this platform.
"@
}

Set-LLVMEnvironment -LLVMHome $llvmHome

Set-GitHubActionsEnvironment -LLVMHome $llvmHome

Write-Host ""
Write-Host "LLVM installation completed." -ForegroundColor Green
Write-Host "LLVM_HOME = $llvmHome"
Write-Host "Version: $releaseVersion"

$clangPath = Join-Path $llvmHome "bin/clang"

if ($platformInfo.OS -eq "Windows") {
    $clangPath += ".exe"
}

if (Test-Path $clangPath) {
    & $clangPath --version
}
