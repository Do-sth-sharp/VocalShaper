
<#
.SYNOPSIS
    Install Mono on Linux and macOS.

.DESCRIPTION
    Linux:
        Installs mono-complete and ca-certificates.
        Updates system CA certificates.
        Configures Mono to use the system CA certificate directory.

    macOS:
        Installs Mono via Homebrew.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Invoke-CommandChecked {
    param(
        [Parameter(Mandatory)]
        [string]$Command,

        [string[]]$Arguments = @()
    )

    Write-Host "Running: $Command $($Arguments -join ' ')"

    & $Command @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "$Command failed with exit code $LASTEXITCODE."
    }
}

if ($IsMacOS) {
    Write-Host ':: Installing Mono via Homebrew...'

    Invoke-CommandChecked -Command 'brew' -Arguments @(
        'install',
        'mono'
    )

} elseif ($IsLinux) {
    Write-Host ':: Installing Mono and CA certificates via APT...'

    Invoke-CommandChecked -Command 'sudo' -Arguments @(
        'apt-get',
        'update'
    )

    Invoke-CommandChecked -Command 'sudo' -Arguments @(
        'apt-get',
        'install',
        '-y',
        '--no-install-recommends',
        'mono-complete',
        'ca-certificates'
    )

    Write-Host ':: Updating system CA certificates...'

    Invoke-CommandChecked -Command 'sudo' -Arguments @(
        'update-ca-certificates'
    )

    $certificateDirectory = '/etc/ssl/certs'

    if (-not (Test-Path -LiteralPath "$certificateDirectory/ca-certificates.crt")) {
        throw "System CA certificates not found: $certificateDirectory"
    }

    # Configure Mono's user-level certificate trust directory.
    # This is a workaround for distributions that no longer provide cert-sync.
    $configHome = if ([string]::IsNullOrWhiteSpace($env:XDG_CONFIG_HOME)) {
        Join-Path $HOME '.config'
    } else {
        $env:XDG_CONFIG_HOME
    }

    $monoCertificateDirectory = Join-Path $configHome '.mono/new-certs'
    $monoTrustDirectory = Join-Path $monoCertificateDirectory 'Trust'

    Write-Host ":: Configuring Mono CA certificate directory: $monoTrustDirectory"

    if (-not (Test-Path -LiteralPath $monoCertificateDirectory)) {
        New-Item -ItemType Directory -Path $monoCertificateDirectory -Force |
            Out-Null
    }

    # Do not silently replace an existing real directory.
    if (Test-Path -LiteralPath $monoTrustDirectory) {
        $item = Get-Item -LiteralPath $monoTrustDirectory -Force

        if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) {
            throw "Mono trust path already exists and is not a symbolic link: $monoTrustDirectory"
        }

        Remove-Item -LiteralPath $monoTrustDirectory -Force
    }

    Invoke-CommandChecked -Command 'ln' -Arguments @(
        '-s',
        $certificateDirectory,
        $monoTrustDirectory
    )

} else {
    Write-Host ':: Mono installation is not required on this platform.'
    exit 0
}

Write-Host ':: Verifying Mono installation...'

Invoke-CommandChecked -Command 'mono' -Arguments @(
    '-V'
)

Write-Host ':: Mono installation completed successfully.'
