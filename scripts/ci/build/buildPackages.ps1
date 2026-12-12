param(
    [Parameter(Mandatory = $true)]
    [string]$PresetName,

    [string]$CMakePresetsPath = "CMakePresets.json"
)

# Read CMakePresets.json.
if (-not (Test-Path $CMakePresetsPath)) {
    Write-Error "Could not find $CMakePresetsPath"
    exit 1
}

$presetsJson = Get-Content $CMakePresetsPath -Raw | ConvertFrom-Json

function Get-PresetByName($name) {
    return $presetsJson.configurePresets | Where-Object { $_.name -eq $name }
}

# Find the selected preset.
$preset = Get-PresetByName $PresetName
if (-not $preset) {
    Write-Error "Preset not found: $PresetName"
    exit 1
}

# Resolve inherited cache variables recursively.
$cache = @{}
function Resolve-Preset($p) {
    if ($p.inherits) {
        foreach ($inheritedName in @($p.inherits)) {
            $base = Get-PresetByName $inheritedName
            if ($base) {
                Resolve-Preset $base
            } else {
                Write-Error "Inherited preset not found: $inheritedName"
                exit 1
            }
        }
    }
    if ($p.cacheVariables) {
        foreach ($kv in $p.cacheVariables.PSObject.Properties) {
            $cache[$kv.Name] = $kv.Value
        }
    }
}
Resolve-Preset $preset

Write-Host "Resolved cache variables:"
$cache.GetEnumerator() | ForEach-Object { Write-Host "  $($_.Key): $($_.Value)" }

# Get a cache variable from the resolved preset chain.
function Get-CacheValue([string]$name) {
    if ($cache.ContainsKey($name)) { return $cache[$name] }
    return $null
}

# Pass CMAKE_OSX_DEPLOYMENT_TARGET to vcpkg only when the resolved preset defines it.
$deploymentTarget = $null
if ($cache.ContainsKey("CMAKE_OSX_DEPLOYMENT_TARGET")) {
    $deploymentTarget = $cache["CMAKE_OSX_DEPLOYMENT_TARGET"]
}

if ($deploymentTarget) {
    # Export and pass it only when it is explicitly provided by the selected preset chain.
    $env:CMAKE_OSX_DEPLOYMENT_TARGET = $deploymentTarget
    $env:VCPKG_ENV_PASSTHROUGH = "CMAKE_OSX_DEPLOYMENT_TARGET"
    Write-Host "Using CMAKE_OSX_DEPLOYMENT_TARGET: $deploymentTarget"
} else {
    Write-Host "CMAKE_OSX_DEPLOYMENT_TARGET was not found in the selected preset cache; skipping vcpkg passthrough."
}

# Resolve ${sourceDir} and $env{VAR} path variables.
function Resolve-PathVars([string]$path, [string]$sourceDir) {
    if (-not $path) { return $null }

    $output = $path.Replace('${sourceDir}', $sourceDir)

    $output = [Regex]::Replace($output, '\$env\{([^}]+)\}', {
        param($m)
        $envVar = $m.Groups[1].Value
        $envValue = [Environment]::GetEnvironmentVariable($envVar)
        if ($envValue) { return $envValue }
        return ''
    })

    return $output
}

# The source directory is the directory containing CMakePresets.json.
$sourceDir = Split-Path -Parent (Resolve-Path $CMakePresetsPath)
Write-Host "CMakePresets.json directory: $sourceDir"

# Resolve ${sourceDir} and $env{} values.
$vcpkgToolchainFixed = Resolve-PathVars (Get-CacheValue "CMAKE_TOOLCHAIN_FILE") $sourceDir
Write-Host "Resolved CMAKE_TOOLCHAIN_FILE: $vcpkgToolchainFixed"

$vcpkgRoot = ""
if ($vcpkgToolchainFixed -match '(?i)^(.+)[\\/]vcpkg[\\/]scripts[\\/]buildsystems[\\/]vcpkg\.cmake$') {
    $vcpkgRoot = Join-Path $Matches[1] "vcpkg"
}

Write-Host "Resolved vcpkg root: $vcpkgRoot"

if (-not $vcpkgRoot -or -not (Test-Path $vcpkgRoot)) {
    Write-Error "Could not resolve the vcpkg root directory"
    exit 1
}

$triplet = Get-CacheValue "VCPKG_TARGET_TRIPLET"
if (-not $triplet) {
    Write-Error "VCPKG_TARGET_TRIPLET was not found in the preset"
    exit 1
}

# Locate vcpkg and generate the manifest.
$vcpkgExe = Join-Path $vcpkgRoot "vcpkg.exe"
if (-not (Test-Path $vcpkgExe)) {
    $vcpkgExe = Join-Path $vcpkgRoot "vcpkg"
}
if (-not (Test-Path $vcpkgExe)) {
    Write-Error "Could not find the vcpkg executable"
    exit 1
}

Write-Host "Preset: $PresetName"
Write-Host "Triplet: $triplet"
Write-Host "VCPKG Root: $vcpkgRoot"

$generateManifestScript = Join-Path $sourceDir "scripts/cmake/GenerateManifest.cmake"
if (-not (Test-Path $generateManifestScript)) {
    Write-Error "Could not find GenerateManifest.cmake: $generateManifestScript"
    exit 1
}

$cmakeExe = Get-Command cmake -ErrorAction SilentlyContinue
if (-not $cmakeExe) {
    Write-Error "Could not find the cmake executable"
    exit 1
}

Write-Host "Generating vcpkg.json with: $generateManifestScript"
& $cmakeExe.Source "-DVCPKG_TARGET_TRIPLET=$triplet" "-DREPO_ROOT_DIR=$sourceDir" -P $generateManifestScript
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to generate vcpkg.json"
    exit $LASTEXITCODE
}

# Run package installation.
$cmd = "& `"$vcpkgExe`" install --triplet=$triplet"
Write-Host "Executing command: $cmd"
Invoke-Expression $cmd
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}
