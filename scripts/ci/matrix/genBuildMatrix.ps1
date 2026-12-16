param(
    [Parameter(Mandatory = $false)]
    [ValidateSet('Debug', 'Release')]
    [string] $BuildType = 'Debug',

    [Parameter(Mandatory = $false)] [string] $EnableWindowsMSVCX64 = 'false',
    [Parameter(Mandatory = $false)] [string] $EnableWindowsMSVCArm64 = 'false',
    [Parameter(Mandatory = $false)] [string] $EnableWindowsLLVMX64 = 'false',
    [Parameter(Mandatory = $false)] [string] $EnableWindowsLLVMArm64 = 'false',
    [Parameter(Mandatory = $false)] [string] $EnableMacosLLVMArm64 = 'false',
    [Parameter(Mandatory = $false)] [string] $EnableMacosLLVMX64 = 'false',
    [Parameter(Mandatory = $false)] [string] $EnableLinuxGCCX64 = 'false',
    [Parameter(Mandatory = $false)] [string] $EnableLinuxGCCArm64 = 'false',
    [Parameter(Mandatory = $false)] [string] $EnableLinuxLLVMX64 = 'false',
    [Parameter(Mandatory = $false)] [string] $EnableLinuxLLVMArm64 = 'false'
)

$enabled = @{
    'windows-x64-msvc'    = $EnableWindowsMSVCX64    -eq 'true'
    'windows-arm64-msvc'  = $EnableWindowsMSVCArm64  -eq 'true'
    'windows-x64-llvm'    = $EnableWindowsLLVMX64    -eq 'true'
    'windows-arm64-llvm'  = $EnableWindowsLLVMArm64  -eq 'true'
    'macos-arm64-llvm'    = $EnableMacosLLVMArm64    -eq 'true'
    'macos-x64-llvm'      = $EnableMacosLLVMX64      -eq 'true'
    'linux-x64-gcc'       = $EnableLinuxGCCX64       -eq 'true'
    'linux-arm64-gcc'     = $EnableLinuxGCCArm64     -eq 'true'
    'linux-x64-llvm'      = $EnableLinuxLLVMX64      -eq 'true'
    'linux-arm64-llvm'    = $EnableLinuxLLVMArm64    -eq 'true'
}

# build matrix: one entry per enabled platform/arch x Debug/Release
$buildAll = @(
    @{ 'target-os'='Windows';       arch='x64';   os='windows-2025';     'compiler'='MSVC';    key='windows-x64-msvc' }
    @{ 'target-os'='Windows';       arch='arm64'; os='windows-11-arm';   'compiler'='MSVC';    key='windows-arm64-msvc' }
    @{ 'target-os'='Windows';       arch='x64';   os='windows-2025';     'compiler'='Clang';   key='windows-x64-llvm' }
    @{ 'target-os'='Windows';       arch='arm64'; os='windows-11-arm';   'compiler'='Clang';   key='windows-arm64-llvm' }
    @{ 'target-os'='MacOS';         arch='arm64'; os='macos-26';         'compiler'='Clang';   key='macos-arm64-llvm' }
    @{ 'target-os'='MacOS';         arch='x64';   os='macos-26-intel';   'compiler'='Clang';   key='macos-x64-llvm' }
    @{ 'target-os'='Linux';         arch='x64';   os='ubuntu-26.04';     'compiler'='GCC';     key='linux-x64-gcc' }
    @{ 'target-os'='Linux';         arch='arm64'; os='ubuntu-26.04-arm'; 'compiler'='GCC';     key='linux-arm64-gcc'; 'vcpkg-force-system-binaries'=$true }
    @{ 'target-os'='Linux';         arch='x64';   os='ubuntu-26.04';     'compiler'='Clang';   key='linux-x64-llvm' }
    @{ 'target-os'='Linux';         arch='arm64'; os='ubuntu-26.04-arm'; 'compiler'='Clang';   key='linux-arm64-llvm'; 'vcpkg-force-system-binaries'=$true }
)

# Generate build matrix
$build = @(
    $buildAll |
        Where-Object { $enabled[$_.key] } |
        ForEach-Object {
            $entry = $_

            $entry['build-type'] = $BuildType
            $entry['cmake-preset'] = "$($entry['key'])-$($BuildType.ToLowerInvariant())"

            $entry['lib-path'] = if ($entry['target-os'] -eq 'Windows') {
                "$($BuildType.ToLowerInvariant())/bin"
            }
            else {
                "$($BuildType.ToLowerInvariant())/lib"
            }

            $entry.Remove('key')

            $entry
        }
)

# Ensure ConvertTo-Json receives the whole array (use -InputObject)
$json = ConvertTo-Json -InputObject $build -Compress -Depth 5

Write-Output $json
