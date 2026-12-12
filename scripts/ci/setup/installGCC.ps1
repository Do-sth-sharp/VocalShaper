
[CmdletBinding()]
param(
    [string]$Version = "latest",

    [ValidateSet("Auto", "x64", "ARM64", "x86", "ARM")]
    [string]$Architecture = "Auto",

    [ValidateSet("User", "Machine", "Process")]
    [string]$EnvironmentScope = "User",

    [string]$InstallRoot = "",

    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ------------------------------------------------------------
# Common utilities
# ------------------------------------------------------------

function Invoke-Native {
    param(
        [string]$Command,
        [string[]]$Arguments
    )

    Write-Host "> $Command $($Arguments -join ' ')"

    # Capture native stdout to prevent it from contaminating
    # the PowerShell function's return value.
    $output = & $Command @Arguments
    $exitCode = $LASTEXITCODE

    # Display native output without emitting it to the success stream.
    if ($null -ne $output) {
        $output | ForEach-Object {
            Write-Host $_
        }
    }

    if ($exitCode -ne 0) {
        throw "Command failed: $Command (exit code $exitCode)"
    }
}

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

function Get-HostInfo {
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

function Get-VersionRequest {
    $normalized = $Version -replace '^gcc-', ''

    if ($normalized -eq "latest") {
        return [PSCustomObject]@{
            Original = $Version
            Major = $null
            Minor = $null
            Patch = $null
            Precision = 0
        }
    }

    if ($normalized -notmatch '^\d+(\.\d+){0,2}$') {
        throw "Invalid GCC version: $Version"
    }

    $parts = @($normalized.Split('.'))

    [PSCustomObject]@{
        Original = $Version
        Major = [int]$parts[0]
        Minor = if ($parts.Count -ge 2) { [int]$parts[1] } else { $null }
        Patch = if ($parts.Count -ge 3) { [int]$parts[2] } else { $null }
        Precision = $parts.Count
    }
}

function Test-Version {
    param(
        [string]$ActualVersion,
        $Requested
    )

    if ($Requested.Precision -eq 0) {
        return $true
    }

    $actual = @($ActualVersion.Split('.'))

    if ([int]$actual[0] -ne $Requested.Major) {
        return $false
    }

    if ($Requested.Precision -ge 2) {
        if ($actual.Count -lt 2 -or
            [int]$actual[1] -ne $Requested.Minor) {
            return $false
        }
    }

    if ($Requested.Precision -ge 3) {
        if ($actual.Count -lt 3 -or
            [int]$actual[2] -ne $Requested.Patch) {
            return $false
        }
    }

    return $true
}

function Get-GCCVersion {
    param([string]$Compiler)

    $output = & $Compiler -dumpfullversion -dumpversion

    if ($LASTEXITCODE -ne 0) {
        throw "Unable to query GCC version: $Compiler"
    }

    $result = "$output".Trim()

    if ($result -notmatch '^\d+(\.\d+)+') {
        throw "Unrecognized GCC version: $result"
    }

    return $Matches[0]
}

# ------------------------------------------------------------
# Windows: MSYS2 UCRT64
# ------------------------------------------------------------

function Install-GCCWindows {
    param($Requested)

    if ($Requested.Major -and
        $Requested.Major -lt 10) {
        throw "This installer only supports modern MSYS2 GCC packages."
    }

    $msysRoot = "C:\msys64"

    if (-not (Test-Path "$msysRoot\usr\bin\bash.exe")) {
        $winget = Get-Command winget -ErrorAction SilentlyContinue

        if (-not $winget) {
            throw "winget is required to install MSYS2."
        }

        Invoke-Native winget @(
            "install",
            "--id", "MSYS2.MSYS2",
            "--exact",
            "--silent",
            "--accept-package-agreements",
            "--accept-source-agreements"
        )
    }

    if (-not (Test-Path "$msysRoot\usr\bin\bash.exe")) {
        $msysRoot = Join-Path $env:LOCALAPPDATA "Programs\msys64"
    }

    $bash = Join-Path $msysRoot "usr\bin\bash.exe"

    if (-not (Test-Path $bash)) {
        throw "MSYS2 installation not found."
    }

    # Update MSYS2 core and packages.
    $env:MSYSTEM = "UCRT64"
    $env:CHERE_INVOKING = "yes"

    Invoke-Native $bash @(
        "-lc", "pacman --noconfirm -Syuu"
    )

    Invoke-Native $bash @(
        "-lc", "pacman --noconfirm -Syuu"
    )

    # Install native GCC toolchain.
    Invoke-Native $bash @(
        "-lc",
        "pacman --noconfirm -S --needed mingw-w64-ucrt-x86_64-gcc"
    )

    return Join-Path $msysRoot "ucrt64"
}

# ------------------------------------------------------------
# Linux: APT / DNF / Pacman
# ------------------------------------------------------------

function Install-GCCLinux {
    param($Requested)

    $manager = $null

    foreach ($candidate in @("apt-get", "dnf", "pacman")) {
        if (Get-Command $candidate -ErrorAction SilentlyContinue) {
            $manager = $candidate
            break
        }
    }

    if (-not $manager) {
        throw "Unsupported Linux package manager."
    }

    $prefix = "/usr"

    switch ($manager) {
        "apt-get" {
            Invoke-Native sudo @("apt-get", "update")

            if ($Requested.Major) {
                $gccPackage = "gcc-$($Requested.Major)"
                $gxxPackage = "g++-$($Requested.Major)"

                Invoke-Native sudo @(
                    "apt-get", "install", "-y",
                    $gccPackage, $gxxPackage
                )

                $script:GCCCompiler = "/usr/bin/$gccPackage"
                $script:GXXCompiler = "/usr/bin/$gxxPackage"
            }
            else {
                Invoke-Native sudo @(
                    "apt-get", "install", "-y",
                    "gcc", "g++"
                )

                $script:GCCCompiler = "/usr/bin/gcc"
                $script:GXXCompiler = "/usr/bin/g++"
            }
        }

        "dnf" {
            Invoke-Native sudo @(
                "dnf", "install", "-y",
                "gcc", "gcc-c++"
            )

            $script:GCCCompiler = "/usr/bin/gcc"
            $script:GXXCompiler = "/usr/bin/g++"
        }

        "pacman" {
            Invoke-Native sudo @(
                "pacman", "-Sy", "--noconfirm", "--needed", "gcc"
            )

            $script:GCCCompiler = "/usr/bin/gcc"
            $script:GXXCompiler = "/usr/bin/g++"
        }
    }

    return $prefix
}

# ------------------------------------------------------------
# macOS: Homebrew
# ------------------------------------------------------------

function Install-GCCMacOS {
    param($Requested)

    if (-not (Get-Command brew -ErrorAction SilentlyContinue)) {
        throw "Homebrew is required. Install it from https://brew.sh/"
    }

    if ($Requested.Major) {
        $formula = "gcc@$($Requested.Major)"

        # Check whether a versioned formula exists.
        $formulaInfo = & brew info --json=v2 $formula 2>$null

        if ($LASTEXITCODE -ne 0) {
            throw "Homebrew formula not available: $formula"
        }
    }
    else {
        $formula = "gcc"
    }

    Invoke-Native brew @("install", $formula)

    $prefix = (& brew --prefix $formula).Trim()

    if ($LASTEXITCODE -ne 0 -or -not $prefix) {
        throw "Unable to determine Homebrew GCC prefix."
    }

    return $prefix
}

# ------------------------------------------------------------
# Find installed compilers
# ------------------------------------------------------------

function Find-GCCCompilers {
    param(
        [string]$Prefix,
        $Requested,
        [string]$Platform
    )

    $bin = Join-Path $Prefix "bin"

    if ($Platform -eq "Windows") {
        $gcc = Join-Path $bin "gcc.exe"
        $gxx = Join-Path $bin "g++.exe"
    }
    elseif ($Platform -eq "macOS" -and $Requested.Major) {
        $gcc = Join-Path $bin "gcc-$($Requested.Major)"
        $gxx = Join-Path $bin "g++-$($Requested.Major)"
    }
    elseif ($Platform -eq "Linux" -and $Requested.Major) {
        $gcc = Join-Path "/usr/bin" "gcc-$($Requested.Major)"
        $gxx = Join-Path "/usr/bin" "g++-$($Requested.Major)"
    }
    else {
        $gcc = Join-Path $bin "gcc"
        $gxx = Join-Path $bin "g++"
    }

    if (-not (Test-Path $gcc)) {
        throw "GCC executable not found: $gcc"
    }

    if (-not (Test-Path $gxx)) {
        throw "G++ executable not found: $gxx"
    }

    [PSCustomObject]@{
        GCC = $gcc
        GXX = $gxx
        Version = Get-GCCVersion $gcc
    }
}

# ------------------------------------------------------------
# Configure environment
# ------------------------------------------------------------

function Set-GCCEnvironment {
    param(
        [string]$Prefix,
        [string]$GCC,
        [string]$GXX
    )

    $bin = Join-Path $Prefix "bin"

    $variables = @{
        GCC_HOME = $Prefix
        CC = $GCC
        CXX = $GXX
    }

    if ($EnvironmentScope -eq "Process") {
        foreach ($key in $variables.Keys) {
            [Environment]::SetEnvironmentVariable(
                $key, $variables[$key], "Process"
            )
        }

        if ($IsWindows) {
            $separator = ";"
        }
        else {
            $separator = ":"
        }

        if (($env:PATH -split [regex]::Escape($separator)) -notcontains $bin) {
            $env:PATH = "$bin$separator$env:PATH"
        }
    }
    elseif ($IsWindows) {
        $target = if ($EnvironmentScope -eq "Machine") {
            [EnvironmentVariableTarget]::Machine
        }
        else {
            [EnvironmentVariableTarget]::User
        }

        foreach ($key in $variables.Keys) {
            [Environment]::SetEnvironmentVariable(
                $key, $variables[$key], $target
            )
            [Environment]::SetEnvironmentVariable(
                $key, $variables[$key], "Process"
            )
        }

        $oldPath = [Environment]::GetEnvironmentVariable("PATH", $target)

        $entries = @(
            $oldPath -split ';' |
            Where-Object {
                $_ -and $_.TrimEnd('\') -ine $bin.TrimEnd('\')
            }
        )

        [Environment]::SetEnvironmentVariable(
            "PATH", (@($bin) + $entries) -join ';', $target
        )

        $env:PATH = "$bin;$env:PATH"
    }
    else {
        if ($EnvironmentScope -eq "Machine") {
            throw "Machine scope is not supported on Linux/macOS."
        }

        $profileFile = $PROFILE

        if (-not (Test-Path $profileFile)) {
            New-Item -ItemType File -Force -Path $profileFile | Out-Null
        }

        $begin = "# BEGIN GCC ENVIRONMENT"
        $end = "# END GCC ENVIRONMENT"

        $block = @"
$begin
`$env:GCC_HOME = '$Prefix'
`$env:CC = '$GCC'
`$env:CXX = '$GXX'
if (`$env:PATH -notlike "*$bin*") {
    `$env:PATH = '$bin' + [System.IO.Path]::PathSeparator + `$env:PATH
}
$end
"@

        $content = Get-Content $profileFile -Raw

        $pattern = "(?s)" + [regex]::Escape($begin) +
            ".*?" + [regex]::Escape($end)

        if ($content -match $pattern) {
            $content = [regex]::Replace(
                $content,
                $pattern,
                [System.Text.RegularExpressions.MatchEvaluator]{
                    param($match)
                    $block
                }
            )
        }
        else {
            $content += "`n$block`n"
        }

        Set-Content $profileFile $content -Encoding utf8

        foreach ($key in $variables.Keys) {
            [Environment]::SetEnvironmentVariable(
                $key, $variables[$key], "Process"
            )
        }

        $env:PATH = "${bin}:$env:PATH"
    }

    # GitHub Actions environment integration.
    if ($env:GITHUB_ENV) {
        foreach ($key in $variables.Keys) {
            "$key=$($variables[$key])" |
                Out-File $env:GITHUB_ENV -Encoding utf8 -Append
        }

        $bin |
            Out-File $env:GITHUB_PATH -Encoding utf8 -Append
    }
}

# ------------------------------------------------------------
# Main
# ------------------------------------------------------------

$hostInfo = Get-HostInfo
$requested = Get-VersionRequest

Write-Host "Operating System: $($hostInfo.OS)"
Write-Host "Architecture: $($hostInfo.Architecture)"
Write-Host "Requested GCC: $Version"

$prefix = switch ($hostInfo.OS) {
    "Windows" {
        if ($hostInfo.Architecture -ne "x64") {
            throw "Native GCC installation on Windows currently supports x64 only."
        }

        Install-GCCWindows $requested
    }

    "Linux" {
        Install-GCCLinux $requested
    }

    "macOS" {
        Install-GCCMacOS $requested
    }
}

$compilers = Find-GCCCompilers `
    -Prefix $prefix `
    -Requested $requested `
    -Platform $hostInfo.OS

if (-not (Test-Version $compilers.Version $requested)) {
    throw @"
Installed GCC version does not match the requested version.

Requested: $Version
Installed: $($compilers.Version)

The native package manager may not provide the requested version.
"@
}

Set-GCCEnvironment `
    -Prefix $prefix `
    -GCC $compilers.GCC `
    -GXX $compilers.GXX

Write-Host ""
Write-Host "GCC installation completed." -ForegroundColor Green
Write-Host "GCC_HOME = $prefix"
Write-Host "CC = $($compilers.GCC)"
Write-Host "CXX = $($compilers.GXX)"
Write-Host "GCC Version = $($compilers.Version)"

& $compilers.GCC --version
& $compilers.GXX --version
