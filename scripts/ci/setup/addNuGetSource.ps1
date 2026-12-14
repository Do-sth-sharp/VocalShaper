<#
.SYNOPSIS
    Configures an authenticated NuGet source for the vcpkg binary cache.

.DESCRIPTION
    Creates a dedicated NuGet.Config containing:
      - The configured NuGet package source.
      - The required defaultPushSource setting.
      - packageSourceCredentials that read credentials from environment variables.

    Credentials are not written into NuGet.Config. NuGet expands the %NAME%
    environment-variable references when it reads the configuration.

    Configures NUGET_API_KEY for NuGet push operations (NuGet 7.6+).
    Configures VCPKG_BINARY_SOURCES to use the generated NuGet.Config.

    Does not invoke nuget.exe.

.PARAMETER FeedUrl
    NuGet v3 feed URL, for example:
    https://nuget.pkg.github.com/OWNER/index.json

.PARAMETER Username
    Username required by the NuGet feed. For GitHub Packages, use the
    GitHub account or organization name expected by the feed.

.PARAMETER Token
    Personal access token or other feed token. For GitHub Packages, the token
    must have the permissions required to read and/or publish packages.

.PARAMETER ConfigPath
    Generated NuGet.Config path. Defaults to RUNNER_TEMP on GitHub Actions;
    otherwise ~/.config/vcpkg/NuGet.Config.

.PARAMETER SourceName
    NuGet package source key. Must match the suffix of the credential
    environment variable exactly. Defaults to GitHubPackages.

.PARAMETER CredentialEnvironmentPrefix
    Prefix used for environment variables referenced by NuGet.Config.
    Defaults to VCPKG_NUGET.

.EXAMPLE
    ./addNuGetSource.ps1 `
        -FeedUrl 'https://nuget.pkg.github.com/OWNER/index.json' `
        -Username $env:GITHUB_ACTOR `
        -Token $env:GITHUB_TOKEN
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$FeedUrl,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Username,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Token,

    [string]$ConfigPath = $(
        if ($env:RUNNER_TEMP) {
            Join-Path $env:RUNNER_TEMP 'vcpkg-nuget/NuGet.Config'
        } else {
            Join-Path $HOME '.config/vcpkg/NuGet.Config'
        }
    ),

    [ValidateNotNullOrEmpty()]
    [string]$SourceName = 'GitHubPackages',

    [ValidatePattern('^[A-Za-z_][A-Za-z0-9_]*$')]
    [string]$CredentialEnvironmentPrefix = 'VCPKG_NUGET'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

foreach ($parameter in @(
    @{ Name = 'FeedUrl'; Value = $FeedUrl },
    @{ Name = 'Username'; Value = $Username },
    @{ Name = 'Token'; Value = $Token },
    @{ Name = 'SourceName'; Value = $SourceName }
)) {
    if ([string]::IsNullOrWhiteSpace($parameter.Value)) {
        throw "$($parameter.Name) cannot be empty."
    }
}

if ($SourceName -match '[^A-Za-z0-9_.-]') {
    throw 'SourceName may contain only letters, digits, underscore, dot, and hyphen.'
}

# NuGet source credential environment-variable references.
$usernameVariable = "${CredentialEnvironmentPrefix}_USERNAME"
$passwordVariable = "${CredentialEnvironmentPrefix}_PASSWORD"

# Resolve the output path and create its parent directory.
$ConfigPath = [System.IO.Path]::GetFullPath($ConfigPath)
$configDirectory = Split-Path -Parent $ConfigPath

if (-not (Test-Path -LiteralPath $configDirectory -PathType Container)) {
    New-Item -ItemType Directory -Path $configDirectory -Force |
        Out-Null
}

# Build NuGet.Config.
$xml = New-Object System.Xml.XmlDocument
$xml.PreserveWhitespace = $false

$declaration = $xml.CreateXmlDeclaration('1.0', 'utf-8', $null)
[void]$xml.AppendChild($declaration)

$configuration = $xml.CreateElement('configuration')
[void]$xml.AppendChild($configuration)

# packageSources.
$packageSources = $xml.CreateElement('packageSources')
[void]$configuration.AppendChild($packageSources)

$source = $xml.CreateElement('add')
$source.SetAttribute('key', $SourceName)
$source.SetAttribute('value', $FeedUrl)
[void]$packageSources.AppendChild($source)

# packageSourceCredentials.
# NuGet replaces %ENVIRONMENT_VARIABLE% references at runtime.
$packageSourceCredentials = $xml.CreateElement('packageSourceCredentials')
[void]$configuration.AppendChild($packageSourceCredentials)

# NuGet encodes spaces in source names as _x0020_ in XML element names.
$credentialElementName = $SourceName.Replace(' ', '_x0020_')
$sourceCredential = $xml.CreateElement($credentialElementName)
[void]$packageSourceCredentials.AppendChild($sourceCredential)

$usernameEntry = $xml.CreateElement('add')
$usernameEntry.SetAttribute('key', 'Username')
$usernameEntry.SetAttribute('value', "%$usernameVariable%")
[void]$sourceCredential.AppendChild($usernameEntry)

$passwordEntry = $xml.CreateElement('add')
$passwordEntry.SetAttribute('key', 'ClearTextPassword')
$passwordEntry.SetAttribute('value', "%$passwordVariable%")
[void]$sourceCredential.AppendChild($passwordEntry)

# vcpkg requires defaultPushSource for NuGet binary-cache uploads.
$config = $xml.CreateElement('config')
[void]$configuration.AppendChild($config)

$defaultPushSource = $xml.CreateElement('add')
$defaultPushSource.SetAttribute('key', 'defaultPushSource')
$defaultPushSource.SetAttribute('value', $FeedUrl)
[void]$config.AppendChild($defaultPushSource)

# Write atomically so an interrupted run does not leave a partial config file.
$tempConfigPath = "$ConfigPath.tmp"
$settings = New-Object System.Xml.XmlWriterSettings
$settings.Encoding = New-Object System.Text.UTF8Encoding($false)
$settings.Indent = $true

$writer = [System.Xml.XmlWriter]::Create($tempConfigPath, $settings)
try {
    $xml.Save($writer)
} finally {
    $writer.Dispose()
}

Move-Item -LiteralPath $tempConfigPath -Destination $ConfigPath -Force

# Restrict file permissions on Unix-like systems.
$isWindowsPlatform = [System.Environment]::OSVersion.Platform -eq
    [System.PlatformID]::Win32NT

if (-not $isWindowsPlatform) {
    & chmod 600 $ConfigPath
    if ($LASTEXITCODE -ne 0) {
        Remove-Item -LiteralPath $ConfigPath -Force -ErrorAction SilentlyContinue
        throw 'Failed to restrict NuGet.Config permissions.'
    }
}

# Set credentials for the current process.
[Environment]::SetEnvironmentVariable(
    $usernameVariable,
    $Username,
    [EnvironmentVariableTarget]::Process
)
[Environment]::SetEnvironmentVariable(
    $passwordVariable,
    $Token,
    [EnvironmentVariableTarget]::Process
)

# Configure NuGet source-specific credentials.
# The variable suffix must exactly match the packageSources key.
$sourceCredentialsVariable = "NuGetPackageSourceCredentials_$SourceName"
$sourceCredentialsValue = "Username=$Username;Password=$Token;ValidAuthenticationTypes=Basic"

[Environment]::SetEnvironmentVariable(
    $sourceCredentialsVariable,
    $sourceCredentialsValue,
    [EnvironmentVariableTarget]::Process
)

# NuGet 7.6+ recognizes NUGET_API_KEY for push operations.
$env:NUGET_API_KEY = $Token

# Configure vcpkg to use this exact NuGet.Config.
$binarySources = "clear;nugetconfig,$ConfigPath,readwrite"
$env:VCPKG_BINARY_SOURCES = $binarySources

# Persist values for subsequent GitHub Actions steps.
if (-not [string]::IsNullOrWhiteSpace($env:GITHUB_ENV)) {
    $githubEnvValues = @(
        "$usernameVariable=$Username"
        "$passwordVariable=$Token"
        "NUGET_API_KEY=$Token"
        "VCPKG_BINARY_SOURCES=$binarySources"
        "$sourceCredentialsVariable=$sourceCredentialsValue"
    )

    # GITHUB_ENV uses newline-delimited NAME=VALUE records. Reject values
    # containing line breaks to prevent writing additional environment entries.
    foreach ($entry in $githubEnvValues) {
        if ($entry -match '[\r\n]') {
            throw 'Environment values written to GITHUB_ENV cannot contain line breaks.'
        }
    }

    $githubEnvText = ($githubEnvValues -join [Environment]::NewLine) +
        [Environment]::NewLine

    # UTF-8 without BOM avoids corrupting the first variable name in
    # GITHUB_ENV when the script runs under Windows PowerShell 5.1.
    [System.IO.File]::AppendAllText(
        $env:GITHUB_ENV,
        $githubEnvText,
        (New-Object System.Text.UTF8Encoding($false))
    )
}

Write-Host 'NuGet configuration generated successfully.'
Write-Host "NuGet.Config: $ConfigPath"
Write-Host "NuGet source: $SourceName"
Write-Host 'NuGet credentials configured through environment-variable references.'
Write-Host 'NUGET_API_KEY configured.'
Write-Host "VCPKG_BINARY_SOURCES=$binarySources"
