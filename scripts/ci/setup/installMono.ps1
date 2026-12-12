
<#
.SYNOPSIS
    Install Mono on Linux and macOS.

.DESCRIPTION
    Linux:
        Installs mono-complete and CA certificate dependencies.
        Updates system CA certificates.
        Synchronizes system CA certificates into the Mono certificate store.

    macOS:
        Installs Mono via Homebrew.

    Windows:
        Mono installation is not required.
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
        'ca-certificates',
        'ca-certificates-mono'
    )

    Write-Host ':: Updating system CA certificates...'

    Invoke-CommandChecked -Command 'sudo' -Arguments @(
        'update-ca-certificates'
    )

    $certificateBundle = '/etc/ssl/certs/ca-certificates.crt'

    if (-not (Test-Path -LiteralPath $certificateBundle)) {
        throw "System CA certificate bundle not found: $certificateBundle"
    }

    Write-Host ':: Synchronizing CA certificates into Mono certificate store...'

    Invoke-CommandChecked -Command 'sudo' -Arguments @(
        'cert-sync',
        $certificateBundle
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
