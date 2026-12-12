param(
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

# release matrix: same combos as package but without artifact-match
$releaseAll = @(
    @{ 'target-os'='Windows';       arch='x64';   os='windows-latest';   'compiler'='MSVC';    'build-type'='Debug';    'artifacts-id'='windows-x64-msvc-debug';      key='windows-x64-msvc' }
    @{ 'target-os'='Windows';       arch='x64';   os='windows-latest';   'compiler'='MSVC';    'build-type'='Release';  'artifacts-id'='windows-x64-msvc-release';    key='windows-x64-msvc' }
    @{ 'target-os'='Windows';       arch='arm64'; os='windows-11-arm';   'compiler'='MSVC';    'build-type'='Debug';    'artifacts-id'='windows-arm64-msvc-debug';    key='windows-arm64-msvc' }
    @{ 'target-os'='Windows';       arch='arm64'; os='windows-11-arm';   'compiler'='MSVC';    'build-type'='Release';  'artifacts-id'='windows-arm64-msvc-release';  key='windows-arm64-msvc' }
    @{ 'target-os'='Windows';       arch='x64';   os='windows-latest';   'compiler'='Clang';   'build-type'='Debug';    'artifacts-id'='windows-x64-llvm-debug';      key='windows-x64-llvm' }
    @{ 'target-os'='Windows';       arch='x64';   os='windows-latest';   'compiler'='Clang';   'build-type'='Release';  'artifacts-id'='windows-x64-llvm-release';    key='windows-x64-llvm' }
    @{ 'target-os'='Windows';       arch='arm64'; os='windows-11-arm';   'compiler'='Clang';   'build-type'='Debug';    'artifacts-id'='windows-arm64-llvm-debug';    key='windows-arm64-llvm' }
    @{ 'target-os'='Windows';       arch='arm64'; os='windows-11-arm';   'compiler'='Clang';   'build-type'='Release';  'artifacts-id'='windows-arm64-llvm-release';  key='windows-arm64-llvm' }
    @{ 'target-os'='MacOS';         arch='arm64'; os='macos-latest';     'compiler'='Clang';   'build-type'='Debug';    'artifacts-id'='osx-arm64-llvm-debug';        key='macos-arm64-llvm' }
    @{ 'target-os'='MacOS';         arch='arm64'; os='macos-latest';     'compiler'='Clang';   'build-type'='Release';  'artifacts-id'='osx-arm64-llvm-release';      key='macos-arm64-llvm' }
    @{ 'target-os'='MacOS';         arch='x64';   os='macos-26-intel';   'compiler'='Clang';   'build-type'='Debug';    'artifacts-id'='osx-x64-llvm-debug';          key='macos-x64-llvm' }
    @{ 'target-os'='MacOS';         arch='x64';   os='macos-26-intel';   'compiler'='Clang';   'build-type'='Release';  'artifacts-id'='osx-x64-llvm-release';        key='macos-x64-llvm' }
    @{ 'target-os'='Linux';         arch='x64';   os='ubuntu-latest';    'compiler'='GCC';     'build-type'='Debug';    'artifacts-id'='linux-x64-gcc-debug';         key='linux-x64-gcc' }
    @{ 'target-os'='Linux';         arch='x64';   os='ubuntu-latest';    'compiler'='GCC';     'build-type'='Release';  'artifacts-id'='linux-x64-gcc-release';       key='linux-x64-gcc' }
    @{ 'target-os'='Linux';         arch='arm64'; os='ubuntu-24.04-arm'; 'compiler'='GCC';     'build-type'='Debug';    'artifacts-id'='linux-arm64-gcc-debug';       key='linux-arm64-gcc' }
    @{ 'target-os'='Linux';         arch='arm64'; os='ubuntu-24.04-arm'; 'compiler'='GCC';     'build-type'='Release';  'artifacts-id'='linux-arm64-gcc-release';     key='linux-arm64-gcc' }
    @{ 'target-os'='Linux';         arch='x64';   os='ubuntu-latest';    'compiler'='Clang';   'build-type'='Debug';    'artifacts-id'='linux-x64-llvm-debug';        key='linux-x64-llvm' }
    @{ 'target-os'='Linux';         arch='x64';   os='ubuntu-latest';    'compiler'='Clang';   'build-type'='Release';  'artifacts-id'='linux-x64-llvm-release';      key='linux-x64-llvm' }
    @{ 'target-os'='Linux';         arch='arm64'; os='ubuntu-24.04-arm'; 'compiler'='Clang';   'build-type'='Debug';    'artifacts-id'='linux-arm64-llvm-debug';      key='linux-arm64-llvm' }
    @{ 'target-os'='Linux';         arch='arm64'; os='ubuntu-24.04-arm'; 'compiler'='Clang';   'build-type'='Release';  'artifacts-id'='linux-arm64-llvm-release';    key='linux-arm64-llvm' }
)
$release = @($releaseAll | Where-Object { $enabled[$_.key] } | ForEach-Object { $_.Remove('key'); $_ })

# Ensure ConvertTo-Json receives the array as a whole
$json = ConvertTo-Json -InputObject $release -Compress -Depth 5

Write-Output $json
