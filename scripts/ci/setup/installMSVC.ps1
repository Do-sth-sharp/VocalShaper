<#
.SYNOPSIS
	Installs a specific MSVC toolset into an existing Visual Studio installation.

.DESCRIPTION
	Uses the Visual Studio Installer to add the versioned MSVC component that matches
	the requested compiler and Visual Studio release versions. Requires an existing
	Visual Studio or Build Tools installation and administrator privileges.

.PARAMETER CompilerVersion
	The MSVC compiler version in major.minor form, for example 19.52.

.PARAMETER Architecture
	The target architecture to install: x64 or ARM64.

.NOTES
	Installs into the latest Visual Studio or Build Tools instance discovered by vswhere,
	using that instance's configured installation location.
#>
[CmdletBinding()]
param(
	[Parameter(Mandatory = $true)]
	[ValidatePattern('^19\.\d+$')]
	[string]$CompilerVersion,

	[ValidateSet('x64', 'ARM64')]
	[string]$Architecture = 'x64'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
	throw 'MSVC can only be installed on Windows.'
}

$compilerMinorVersion = ($CompilerVersion -split '\.')[1]
$toolsetVersionPrefix = "14.$compilerMinorVersion."

$programFilesX86 = [Environment]::GetEnvironmentVariable('ProgramFiles(x86)')
$vswherePath = Join-Path $programFilesX86 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path -LiteralPath $vswherePath)) {
	throw "Could not find vswhere.exe: $vswherePath"
}

$vswhereOutput = & $vswherePath -latest -products '*' -format json
if ($LASTEXITCODE -ne 0 -or -not $vswhereOutput) {
	throw 'Could not find an existing Visual Studio or Build Tools installation.'
}

$vsInstallation = @($vswhereOutput | ConvertFrom-Json)[0]
$InstallationPath = $vsInstallation.installationPath
if ($vsInstallation.installationVersion -notmatch '^(\d+\.\d+)\.') {
	throw "Could not determine the Visual Studio release version from '$($vsInstallation.installationVersion)'."
}
$visualStudioReleaseVersion = $Matches[1]

if (-not (Test-Path -LiteralPath $InstallationPath -PathType Container)) {
	throw "Visual Studio installation path does not exist: $InstallationPath"
}

$toolsetRoot = Join-Path $InstallationPath 'VC\Tools\MSVC'
function Get-InstalledTargetToolsets {
	Get-ChildItem -LiteralPath $toolsetRoot -Directory -ErrorAction SilentlyContinue |
		Where-Object {
			$_.Name.StartsWith($toolsetVersionPrefix, [StringComparison]::OrdinalIgnoreCase) -and
			(Test-Path -Path (Join-Path $_.FullName "bin\Host*\$($Architecture.ToLowerInvariant())\cl.exe"))
		}
}

$installedToolsets = @(Get-InstalledTargetToolsets)
if ($installedToolsets.Count -gt 0) {
	Write-Host "MSVC $CompilerVersion ($Architecture) is already installed at $($installedToolsets[0].FullName)."
	exit 0
}

$architectureComponent = if ($Architecture -eq 'ARM64') { 'ARM64' } else { 'x86.x64' }
$componentId = "Microsoft.VisualStudio.Component.VC.$toolsetVersionPrefix$VisualStudioReleaseVersion.$architectureComponent"
$programFilesX86 = [Environment]::GetEnvironmentVariable('ProgramFiles(x86)')
$installerPath = Join-Path $programFilesX86 'Microsoft Visual Studio\Installer\vs_installer.exe'
if (-not (Test-Path -LiteralPath $installerPath)) {
	throw "Could not find the Visual Studio Installer: $installerPath"
}

Write-Host "Installing MSVC $CompilerVersion ($Architecture) using component $componentId..."
& $installerPath modify --installPath $InstallationPath --add $componentId --quiet --norestart --wait
if ($LASTEXITCODE -ne 0) {
	throw "Visual Studio Installer failed with exit code $LASTEXITCODE."
}

$installedToolsets = @(Get-InstalledTargetToolsets)
if ($installedToolsets.Count -eq 0) {
	throw "MSVC $CompilerVersion ($Architecture) installation completed, but the toolset was not found under $toolsetRoot. Check that the Visual Studio release version and component ID are valid."
}

Write-Host "MSVC $CompilerVersion ($Architecture) installed at $($installedToolsets[0].FullName)."
