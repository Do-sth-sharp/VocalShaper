#Requires -Version 5.1

$ErrorActionPreference = 'Stop'

$EDITIONS = @('Enterprise', 'Professional', 'Community', 'BuildTools')
$YEARS = @('2022', '2019', '2017')

$VsYearVersion = @{
    '2022' = '17.0'
    '2019' = '16.0'
    '2017' = '15.0'
    '2015' = '14.0'
    '2013' = '12.0'
}

$PROGRAM_FILES_X86 = ${env:ProgramFiles(x86)}
$PROGRAM_FILES = @(
    ${env:ProgramFiles(x86)}
    $env:ProgramFiles
) | Where-Object { $_ } | Select-Object -Unique

$VSWHERE_PATH = if ($PROGRAM_FILES_X86) {
    Join-Path $PROGRAM_FILES_X86 'Microsoft Visual Studio\Installer'
}

function Write-Info {
    param([string]$Message)
    Write-Host "::notice::$Message"
}

function Write-Warning {
    param([string]$Message)
    Write-Host "::warning::$Message"
}

function ConvertTo-VsVersionNumber {
    param([string]$VsVersion)

    if ($VsVersion -in $VsYearVersion.Values) {
        return $VsVersion
    }

    if ($VsYearVersion.ContainsKey($VsVersion)) {
        return $VsYearVersion[$VsVersion]
    }

    return $VsVersion
}

function ConvertTo-VsYear {
    param([string]$VsVersion)

    if ($VsYearVersion.ContainsKey($VsVersion)) {
        return $VsVersion
    }

    foreach ($year in $VsYearVersion.Keys) {
        if ($VsYearVersion[$year] -eq $VsVersion) {
            return $year
        }
    }

    return $VsVersion
}

function Find-WithVswhere {
    param(
        [string]$Pattern,
        [string]$VersionPattern
    )

    try {
        $vswhere = Get-Command vswhere.exe -ErrorAction SilentlyContinue

        if (-not $vswhere -and $VSWHERE_PATH) {
            $candidate = Join-Path $VSWHERE_PATH 'vswhere.exe'
            if (Test-Path $candidate) {
                $vswhere = Get-Item $candidate
            }
        }

        if (-not $vswhere) {
            return $null
        }

        $arguments = @(
            '-products', '*'
        ) + $VersionPattern.Split(' ') + @(
            '-prerelease'
            '-property', 'installationPath'
        )

        $installationPath = & $vswhere.Source @arguments 2>$null |
            Select-Object -First 1

        if ($LASTEXITCODE -ne 0 -or -not $installationPath) {
            return $null
        }

        return Join-Path $installationPath $Pattern
    }
    catch {
        Write-Warning "vswhere failed: $_"
        return $null
    }
}

function Find-Vcvarsall {
    param([string]$VsVersion)

    $versionNumber = ConvertTo-VsVersionNumber $VsVersion

    if ($versionNumber) {
        $upperBound = $versionNumber.Split('.')[0] + '.9'
        $versionPattern = @(
            '-version'
            "`"$versionNumber,$upperBound`""
        )
    }
    else {
        $versionPattern = @('-latest')
    }

    # Try vswhere first.
    $path = Find-WithVswhere `
        -Pattern 'VC\Auxiliary\Build\vcvarsall.bat' `
        -VersionPattern ($versionPattern -join ' ')

    if ($path -and (Test-Path $path)) {
        Write-Info "Found with vswhere: $path"
        return $path
    }

    Write-Info 'Not found with vswhere'

    # Try standard installation locations.
    $years = if ($VsVersion) {
        @(ConvertTo-VsYear $VsVersion)
    }
    else {
        $YEARS
    }

    foreach ($programFiles in $PROGRAM_FILES) {
        foreach ($year in $years) {
            foreach ($edition in $EDITIONS) {
                $path = Join-Path $programFiles `
                    "Microsoft Visual Studio\$year\$edition\VC\Auxiliary\Build\vcvarsall.bat"

                Write-Info "Trying standard location: $path"

                if (Test-Path $path) {
                    Write-Info "Found standard location: $path"
                    return $path
                }
            }
        }
    }

    Write-Info 'Not found in standard locations'

    # Special case for Visual Studio 2015.
    if ($PROGRAM_FILES_X86) {
        $path = Join-Path $PROGRAM_FILES_X86 `
            'Microsoft Visual C++ Build Tools\vcbuildtools.bat'

        if (Test-Path $path) {
            Write-Info "Found VS 2015: $path"
            return $path
        }

        Write-Info "Not found in VS 2015 location: $path"
    }

    throw 'Microsoft Visual Studio not found'
}

function Test-PathVariable {
    param([string]$Name)

    return $Name.ToUpperInvariant() -in @(
        'PATH'
        'INCLUDE'
        'LIB'
        'LIBPATH'
    )
}

function Remove-DuplicatePathEntries {
    param([string]$Value)

    $seen = [System.Collections.Generic.HashSet[string]]::new(
        [System.StringComparer]::OrdinalIgnoreCase
    )

    $result = foreach ($entry in $Value.Split(';')) {
        if ($seen.Add($entry)) {
            $entry
        }
    }

    return $result -join ';'
}

function Invoke-Vcvarsall {
    param(
        [string]$Vcvarsall,
        [string[]]$Arguments
    )

    # Capture the environment before and after vcvarsall.bat.
    # cmd.exe is required because vcvarsall.bat modifies its process environment.

    $command = 'call "{0}" {1} >nul && set' -f `
        $Vcvarsall, ($Arguments -join ' ')

    $output = & $env:ComSpec /d /s /c $command 2>&1

    if ($LASTEXITCODE -ne 0) {
        throw "vcvarsall.bat failed with exit code $LASTEXITCODE`n$($output -join "`n")"
    }

    return $output
}

function Setup-MsvcDevCmd {
    param(
        [string]$Arch,
        [string]$Sdk,
        [string]$Toolset,
        [string]$Uwp,
        [string]$Spectre,
        [string]$VsVersion
    )

    if ($env:OS -ne 'Windows_NT') {
        Write-Info 'This is not a Windows virtual environment, bye!'
        return
    }

    # Add standard vswhere location to PATH.
    if ($VSWHERE_PATH -and (Test-Path $VSWHERE_PATH)) {
        $env:PATH = "$env:PATH;$VSWHERE_PATH"
    }

    # Normalize architecture aliases.
    $archAliases = @{
        'amd64' = 'x64'
        'win64' = 'x64'
        'x86_64' = 'x64'
        'x86-64' = 'x64'
        'win32' = 'x86'
    }

    $normalizedArch = $Arch.ToLowerInvariant()
    
    if ($archAliases.ContainsKey($normalizedArch)) {
        $Arch = $archAliases[$normalizedArch]
    }

    # Build vcvarsall arguments.
    $arguments = @($Arch)

    if ($Uwp -eq 'true') {
        $arguments += 'uwp'
    }

    if ($Sdk) {
        $arguments += $Sdk
    }

    if ($Toolset) {
        $arguments += "-vcvars_ver=$Toolset"
    }

    if ($Spectre -eq 'true') {
        $arguments += '-vcvars_spectre_libs=spectre'
    }

    $vcvarsall = Find-Vcvarsall $VsVersion

    Write-Info "vcvars command-line: `"$vcvarsall`" $($arguments -join ' ')"

    # Snapshot the current process environment.
    $oldEnvironment = @{}
    foreach ($item in Get-ChildItem Env:) {
        $oldEnvironment[$item.Name] = $item.Value
    }

    # Run vcvarsall and retrieve the resulting environment.
    $newEnvironment = Invoke-Vcvarsall `
        -Vcvarsall $vcvarsall `
        -Arguments $arguments

    Write-Host '::group::Environment variables'

    foreach ($line in $newEnvironment) {
        if ($line -notmatch '^([^=]+)=(.*)$') {
            continue
        }

        $name = $Matches[1]
        $newValue = $Matches[2]

        $oldValue = $oldEnvironment[$name]

        if ($newValue -cne $oldValue) {
            Write-Info "Setting $name"

            if (Test-PathVariable $name) {
                $newValue = Remove-DuplicatePathEntries $newValue
            }

            # Update current PowerShell process.
            Set-Item -Path "Env:$name" -Value $newValue

            # Persist for subsequent GitHub Actions steps.
            if ($env:GITHUB_ENV) {
                # GitHub Actions supports multiline environment values
                # using its delimiter-based syntax.
                $delimiter = [guid]::NewGuid().ToString('N')

                while ($newValue.Contains($delimiter)) {
                    $delimiter = [guid]::NewGuid().ToString('N')
                }

                Add-Content -Path $env:GITHUB_ENV `
                    -Value "$name<<$delimiter" `
                    -Encoding utf8

                Add-Content -Path $env:GITHUB_ENV `
                    -Value $newValue `
                    -Encoding utf8

                Add-Content -Path $env:GITHUB_ENV `
                    -Value $delimiter `
                    -Encoding utf8
            }
        }
    }

    Write-Host '::endgroup::'

    Write-Info 'Configured Developer Command Prompt'
}

# Script entry point.
[CmdletBinding()]
param(
    [ValidateSet(
        'x64', 'amd64', 'win64', 'x86_64', 'x86-64',
        'x86', 'win32',
        'x86_amd64', 'x86_arm', 'x86_arm64',
        'amd64_x86', 'amd64_arm', 'amd64_arm64'
    )]
    [string]$Arch = 'x64',

    [string]$Sdk,

    [string]$Toolset,

    [ValidateSet('true', 'false')]
    [string]$Uwp = 'false',

    [ValidateSet('true', 'false')]
    [string]$Spectre = 'false',

    [string]$VsVersion
)

Setup-MsvcDevCmd `
    -Arch $Arch `
    -Sdk $Sdk `
    -Toolset $Toolset `
    -Uwp $Uwp `
    -Spectre $Spectre `
    -VsVersion $VsVersion
