<#
.SYNOPSIS
    Configures the NuGet source required by the vcpkg binary cache.

.DESCRIPTION
    Generates a dedicated NuGet.Config containing:
        - GitHub Packages source
        - Package source credentials
        - API key

    Configures VCPKG_BINARY_SOURCES to use the generated configuration
    through vcpkg's nugetconfig binary source provider.

    Does not invoke nuget.exe. This avoids depending on the NuGet
    executable selected by vcpkg.

.PARAMETER FeedUrl
    The NuGet feed URL.

.PARAMETER Username
    The username for the NuGet source.

.PARAMETER Token
    The API token used for authentication.

.PARAMETER ConfigPath
    The generated NuGet.Config path.
    Defaults to RUNNER_TEMP on GitHub Actions.
    Otherwise uses $HOME/.config/vcpkg/NuGet.Config.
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
    )
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Validate parameters.
if ([string]::IsNullOrWhiteSpace($FeedUrl)) {
    throw 'FeedUrl cannot be empty.'
}

if ([string]::IsNullOrWhiteSpace($Username)) {
    throw 'Username cannot be empty.'
}

if ([string]::IsNullOrWhiteSpace($Token)) {
    throw 'Token cannot be empty.'
}

# Normalize paths.
$ConfigPath = [System.IO.Path]::GetFullPath($ConfigPath)
$configDir = Split-Path -Parent $ConfigPath

if (-not (Test-Path -LiteralPath $configDir)) {
    New-Item -ItemType Directory -Path $configDir -Force |
        Out-Null
}

# Create XML document.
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
$source.SetAttribute('key', 'GitHubPackages')
$source.SetAttribute('value', $FeedUrl)
[void]$packageSources.AppendChild($source)

# Default push source.
$config = $xml.CreateElement('config')
[void]$configuration.AppendChild($config)

$defaultPushSource = $xml.CreateElement('add')
$defaultPushSource.SetAttribute('key', 'DefaultPushSource')
$defaultPushSource.SetAttribute('value', $FeedUrl)
[void]$config.AppendChild($defaultPushSource)

# packageSourceCredentials.
$credentials = $xml.CreateElement('packageSourceCredentials')
[void]$configuration.AppendChild($credentials)

$githubPackages = $xml.CreateElement('GitHubPackages')
[void]$credentials.AppendChild($githubPackages)

$usernameElement = $xml.CreateElement('add')
$usernameElement.SetAttribute('key', 'Username')
$usernameElement.SetAttribute('value', $Username)
[void]$githubPackages.AppendChild($usernameElement)

$passwordElement = $xml.CreateElement('add')
$passwordElement.SetAttribute('key', 'ClearTextPassword')
$passwordElement.SetAttribute('value', $Token)
[void]$githubPackages.AppendChild($passwordElement)

# Save NuGet.Config.
$settings = New-Object System.Xml.XmlWriterSettings
$settings.Encoding = New-Object System.Text.UTF8Encoding($false)
$settings.Indent = $true

$writer = [System.Xml.XmlWriter]::Create($ConfigPath, $settings)

try {
    $xml.Save($writer)
} finally {
    $writer.Dispose()
}

# Restrict permissions because NuGet.Config contains a clear-text token.
if (-not $IsWindows) {
    & chmod 600 $ConfigPath

    if ($LASTEXITCODE -ne 0) {
        Remove-Item -LiteralPath $ConfigPath -Force `
            -ErrorAction SilentlyContinue

        throw 'Failed to restrict NuGet.Config permissions.'
    }
}

# Configure NuGet API key through environment variable.
$env:NUGET_API_KEY = $Token

# Export API key to subsequent GitHub Actions steps.
if ($env:GITHUB_ENV) {
    "NUGET_API_KEY=$Token" |
        Out-File -FilePath $env:GITHUB_ENV -Encoding utf8 -Append
}

# Configure vcpkg binary cache.
$binarySources = "clear;nugetconfig,$ConfigPath,readwrite"

$env:VCPKG_BINARY_SOURCES = $binarySources

# Export to subsequent GitHub Actions steps.
if ($env:GITHUB_ENV) {
    "VCPKG_BINARY_SOURCES=$binarySources" |
        Out-File -FilePath $env:GITHUB_ENV -Encoding utf8 -Append
}

Write-Host 'NuGet configuration generated successfully.'
Write-Host "NuGet.Config: $ConfigPath"
Write-Host 'VCPKG_BINARY_SOURCES configured successfully.'
