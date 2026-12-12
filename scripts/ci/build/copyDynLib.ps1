param (
    [Parameter(Mandatory = $true)]
    [string]$SourceDir,

    [Parameter(Mandatory = $true)]
    [string]$LibPath,

    [Parameter(Mandatory = $true)]
    [string]$TargetDir
)

$ErrorActionPreference = 'Stop'

# Do nothing if the source directory does not exist.
if (-not (Test-Path $SourceDir)) {
    Write-Host "Source directory not found: $SourceDir"
    return
}

# Create the destination directory if it does not exist.
if (-not (Test-Path $TargetDir)) {
    New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
}

# Resolve paths to absolute paths.
$SourceDir = (Resolve-Path $SourceDir).Path
$TargetDir = (Resolve-Path $TargetDir).Path

# Traverse all directories under SourceDir.
$count = 0
$paths = Get-ChildItem -Path $SourceDir -Directory
foreach ($path in $paths) {
    $fullLibPath = Join-Path $path.FullName $LibPath
    if (Test-Path $fullLibPath) {
        # Follow directory symlinks and include versioned shared libraries such as libfoo.so.1.
        $extensions = @("*.so*", "*.dylib", "*.dll", "*.pdb", "*.wasm")
        $files = Get-ChildItem -LiteralPath $fullLibPath -Recurse -FollowSymlink -Include $extensions -File -ErrorAction Stop

        foreach ($file in $files) {
            # Get the relative path.
            $relativePath = $file.FullName.Substring($fullLibPath.Length).TrimStart('\','/')

            # Build the destination file path.
            $destPath = Join-Path $TargetDir $relativePath

            # Create the destination directory if it does not exist.
            $destDir = Split-Path $destPath -Parent
            if (!(Test-Path $destDir)) {
                New-Item -Path $destDir -ItemType Directory -Force | Out-Null
            }

            # Copy the resolved file so the destination does not depend on source symlinks.
            $sourceFile = $file
            while ($sourceFile.LinkType -eq 'SymbolicLink') {
                if ($sourceFile.PSObject.Methods.Name -contains 'ResolveLinkTarget') {
                    $sourceFile = $sourceFile.ResolveLinkTarget($true)
                } else {
                    $linkTarget = @($sourceFile.Target)[0]
                    if (-not $linkTarget) {
                        throw "Could not resolve symbolic link: $($sourceFile.FullName)"
                    }
                    if (-not [IO.Path]::IsPathRooted($linkTarget)) {
                        $linkTarget = Join-Path $sourceFile.DirectoryName $linkTarget
                    }
                    $sourceFile = Get-Item -LiteralPath $linkTarget -Force -ErrorAction Stop
                }
                if (-not $sourceFile) {
                    throw "Could not resolve symbolic link: $($file.FullName)"
                }
            }

            Write-Host "Copying file: $($file.FullName) -> $destPath"
            Copy-Item -LiteralPath $sourceFile.FullName -Destination $destPath -Force -ErrorAction Stop
            $count++
        }
    }
}

Write-Host "Copy completed; processed $count files."
