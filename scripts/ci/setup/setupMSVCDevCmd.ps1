[CmdletBinding()]
param(
    [ValidateSet(
        'x64', 'amd64', 'win64', 'x86_64', 'x86-64',
        'x86', 'win32',
        'arm64',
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

$ErrorActionPreference = 'Stop'

$EDITIONS = @('Enterprise', 'Professional', 'Community', 'BuildTools')
$YEARS = @('2026', '2022', '2019', '2017')

$VsYearVersion = @{
    '2026' = '18.0'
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

function Write-ActionWarning {
    param([string]$Message)
    Write-Host "::warning::$Message"
}

function ConvertTo-VsVersionNumber {
    param([string]$VsVersion)

    if (-not $VsVersion) {
        return $null
    }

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

        [string[]]$VersionArguments = @()
    )

    try {
        $vswhere = Get-Command vswhere.exe `
            -CommandType Application `
            -ErrorAction SilentlyContinue

        if (-not $vswhere) {
            Write-ActionWarning 'vswhere.exe not found in PATH'
            return $null
        }

        $arguments = @(
            '-products', '*'
        ) + $VersionArguments + @(
            '-prerelease',
            '-property', 'installationPath'
        )

        Write-Info "Running vswhere: $($arguments -join ' ')"

        $output = @(& $vswhere.Source @arguments 2>&1)
        $exitCode = $LASTEXITCODE

        if ($exitCode -ne 0) {
            Write-ActionWarning "vswhere exited with code $exitCode"
            Write-ActionWarning ($output -join "`n")
            return $null
        }

        $installationPath = $output |
            ForEach-Object { "$_".Trim() } |
            Where-Object { $_ } |
            Select-Object -First 1

        if (-not $installationPath) {
            Write-Info 'vswhere returned no installation path'
            return $null
        }

        $result = Join-Path $installationPath $Pattern

        Write-Info "vswhere installation path: $installationPath"
        Write-Info "Checking vcvars path: $result"

        return $result
    }
    catch {
        Write-ActionWarning "vswhere failed: $_"
        return $null
    }
}

function Find-Vcvarsall {
    param([string]$VsVersion)

    $versionNumber = ConvertTo-VsVersionNumber $VsVersion

    if ($versionNumber) {
        $majorVersion = $versionNumber.Split('.')[0]
        $upperBound = "$majorVersion.9"

        # -version and its version range must be separate arguments.
        # Do not embed literal quote characters in the arguments.
        $versionArguments = @(
            '-version',
            "$versionNumber,$upperBound"
        )
    }
    else {
        $versionArguments = @('-latest')
    }

    # Try vswhere first.
    $path = Find-WithVswhere `
        -Pattern 'VC\Auxiliary\Build\vcvarsall.bat' `
        -VersionArguments $versionArguments

    if ($path -and (Test-Path -LiteralPath $path)) {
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
                # The directory version is usually the same as the year, except for Visual Studio 2026.
                $directoryVersion = if ($year -eq '2026') {
                    '18'
                }
                else {
                    $year
                }

                $path = Join-Path $programFiles `
                    "Microsoft Visual Studio\$directoryVersion\$edition\VC\Auxiliary\Build\vcvarsall.bat"

                Write-Info "Trying standard location: $path"

                if (Test-Path -LiteralPath $path) {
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

        if (Test-Path -LiteralPath $path) {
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
        'PATH',
        'INCLUDE',
        'LIB',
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

function ConvertFrom-EnvironmentLines {
    param([string[]]$Lines)

    $environment = @{}

    foreach ($line in $Lines) {
        # Ignore cmd.exe pseudo environment variables such as =C:=...
        if ($line -match '^([^=]+)=(.*)$') {
            $environment[$Matches[1]] = $Matches[2]
        }
    }

    return $environment
}

function Invoke-Vcvarsall {
    param(
        [string]$Vcvarsall,
        [string[]]$Arguments
    )

    # Prevent command injection through user-supplied arguments.
    foreach ($argument in $Arguments) {
        if ($argument -match '[\r\n&|<>^%!"]') {
            throw "Invalid vcvarsall argument: $argument"
        }
    }

    $tempDirectory = Join-Path $env:TEMP (
        'setup-msvc-' + [guid]::NewGuid().ToString('N')
    )

    New-Item -ItemType Directory -Path $tempDirectory -Force |
        Out-Null

    $beforeFile = Join-Path $tempDirectory 'before.txt'
    $afterFile = Join-Path $tempDirectory 'after.txt'
    $cmdFile = Join-Path $tempDirectory 'setup.cmd'
    $stdoutFile = Join-Path $tempDirectory 'stdout.txt'
    $stderrFile = Join-Path $tempDirectory 'stderr.txt'

    try {
        $argumentString = $Arguments -join ' '

        $commands = @(
            '@echo off'
            "set > `"$beforeFile`""
            "call `"$Vcvarsall`" $argumentString"
            'set "VCVARS_EXIT=%ERRORLEVEL%"'
            "set > `"$afterFile`""
            'exit /b %VCVARS_EXIT%'
        )

        # Write the batch file as UTF-8 without BOM.
        [System.IO.File]::WriteAllText(
            $cmdFile,
            ($commands -join "`r`n") + "`r`n",
            [System.Text.UTF8Encoding]::new($false)
        )

        Write-Info "Executing vcvarsall: `"$Vcvarsall`" $argumentString"

        $process = Start-Process `
            -FilePath $env:ComSpec `
            -ArgumentList @('/d', '/c', "`"$cmdFile`"") `
            -Wait `
            -PassThru `
            -NoNewWindow `
            -RedirectStandardOutput $stdoutFile `
            -RedirectStandardError $stderrFile

        $output = @()

        if (Test-Path $stdoutFile) {
            $output += Get-Content -LiteralPath $stdoutFile
        }

        if (Test-Path $stderrFile) {
            $output += Get-Content -LiteralPath $stderrFile
        }

        if ($process.ExitCode -ne 0) {
            throw (
                "vcvarsall.bat failed with exit code $($process.ExitCode)`n" +
                ($output -join "`n")
            )
        }

        # vcvarsall may print [ERROR...] while still returning exit code 0.
        $errorMessages = @(
            $output | Where-Object {
                $_ -match '^\[ERROR.*\]' -and
                $_ -notmatch 'Error in script usage\. The correct usage is:$'
            }
        )

        if ($errorMessages.Count -gt 0) {
            throw "Invalid vcvarsall parameters:`n$($errorMessages -join "`n")"
        }

        if (-not (Test-Path $beforeFile) -or -not (Test-Path $afterFile)) {
            throw 'Failed to capture environment variables from cmd.exe'
        }

        $oldLines = @(Get-Content -LiteralPath $beforeFile)
        $newLines = @(Get-Content -LiteralPath $afterFile)

        return [PSCustomObject]@{
            OldEnvironment = ConvertFrom-EnvironmentLines $oldLines
            NewEnvironment = ConvertFrom-EnvironmentLines $newLines
            Output         = $output
        }
    }
    finally {
        Remove-Item -LiteralPath $tempDirectory `
            -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Export-GitHubEnvironment {
    param(
        [string]$Name,
        [string]$Value
    )

    if (-not $env:GITHUB_ENV) {
        return
    }

    $delimiter = 'ghadelimiter_' + [guid]::NewGuid().ToString('N')

    while ($Value.Contains($delimiter)) {
        $delimiter = 'ghadelimiter_' + [guid]::NewGuid().ToString('N')
    }

    $content = @(
        "$Name<<$delimiter"
        $Value
        $delimiter
        ''
    ) -join "`n"

    # Append UTF-8 without BOM. This is compatible with Windows
    # PowerShell 5.1 and PowerShell 7.
    [System.IO.File]::AppendAllText(
        $env:GITHUB_ENV,
        $content,
        [System.Text.UTF8Encoding]::new($false)
    )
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
    
    # Add vswhere locations to PATH before resolving vswhere.
    $vswherePaths = @(
        (Join-Path $env:ChocolateyInstall 'bin')
        $VSWHERE_PATH
    ) | Where-Object {
        $_ -and (Test-Path -LiteralPath $_ -PathType Container)
    }
    
    $pathEntries = @(
        $env:PATH -split ';' |
            Where-Object { $_ }
    )
    
    foreach ($path in $vswherePaths) {
        if (-not ($pathEntries | Where-Object {
            $_.TrimEnd('\') -ieq $path.TrimEnd('\')
        })) {
            $env:PATH = "$env:PATH;$path"
            $pathEntries += $path
        }
    }

    # Normalize architecture aliases.
    $archAliases = @{
        'amd64'  = 'x64'
        'win64'  = 'x64'
        'x86_64' = 'x64'
        'x86-64' = 'x64'
        'win32'  = 'x86'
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

    # Run vcvarsall and capture the environment before and after execution.
    $result = Invoke-Vcvarsall `
        -Vcvarsall $vcvarsall `
        -Arguments $arguments

    $oldEnvironment = $result.OldEnvironment
    $newEnvironment = $result.NewEnvironment

    Write-Host '::group::Environment variables'

    foreach ($name in $newEnvironment.Keys) {
        $newValue = $newEnvironment[$name]

        $oldValue = $null
        $oldExists = $oldEnvironment.ContainsKey($name)

        if ($oldExists) {
            $oldValue = $oldEnvironment[$name]
        }

        if (-not $oldExists -or $newValue -cne $oldValue) {
            Write-Info "Setting $name"

            # Remove duplicate entries from PATH-like variables.
            if (Test-PathVariable $name) {
                $newValue = Remove-DuplicatePathEntries $newValue
            }

            # Update the current PowerShell process.
            Set-Item -Path "Env:$name" -Value $newValue

            # Persist the variable for subsequent GitHub Actions steps.
            Export-GitHubEnvironment `
                -Name $name `
                -Value $newValue
        }
    }

    Write-Host '::endgroup::'

    Write-Info 'Configured Developer Command Prompt'
}

# Script entry point.
Setup-MsvcDevCmd `
    -Arch $Arch `
    -Sdk $Sdk `
    -Toolset $Toolset `
    -Uwp $Uwp `
    -Spectre $Spectre `
    -VsVersion $VsVersion
