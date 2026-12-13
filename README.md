# VocalShaper [![Build Artifacts](https://github.com/Do-sth-sharp/VocalShaper/actions/workflows/buildArtifacts.yml/badge.svg)](https://github.com/Do-sth-sharp/VocalShaper/actions/workflows/buildArtifacts.yml)

[![forthebadge](https://github.com/FangCunWuChang/for-the-badge/blob/master/src/images/badges/built-with-love.svg)](https://github.com/FangCunWuChang/for-the-badge/)
[![forthebadge](https://github.com/FangCunWuChang/for-the-badge/blob/master/src/images/badges/made-with-c-plus-plus.svg)](https://github.com/FangCunWuChang/for-the-badge/)
[![forthebadge](https://github.com/FangCunWuChang/for-the-badge/blob/master/src/images/badges/fixed-bugs.svg)](https://github.com/FangCunWuChang/for-the-badge/)
[![forthebadge](https://github.com/FangCunWuChang/for-the-badge/blob/master/src/images/badges/open-source.svg)](https://github.com/FangCunWuChang/for-the-badge/)
[![forthebadge](https://github.com/FangCunWuChang/for-the-badge/blob/master/src/images/badges/powered-by-black-magic.svg)](https://github.com/FangCunWuChang/for-the-badge/)
[![forthebadge](https://github.com/FangCunWuChang/for-the-badge/blob/master/src/images/badges/works-on-my-machine.svg)](https://github.com/FangCunWuChang/for-the-badge/)
  
A JUCE-based Open Source DAW. This DAW is lightweight and can meet most daily usage needs.  
> [!IMPORTANT]
> Under development, not released.  

## Supported Technologies
### Audio Plugins
- VST
- VST3
- LV2
- ARA
- AU (TODO)

### Audio Drivers
- WASAPI
- DirectSound
- ASIO
- CoreAudio (TODO)

### Sequence File Formats
- mid
- musicxml (TODO)
- ufdata (TODO)
- json (OpenSVIP model file)(TODO)

### Audio File Formats
- wav
- bwf
- flac
- mp3
- ogg
- aiff / aif
- wma
- wmv
- asf
- wm
- aac (TODO)
- m4a (TODO)
- 3gp (TODO)

### Others
- MIDI IO
- MIDI CC
- MMC
- Mackie Control (TODO)

## Get Source Code
```
git clone https://github.com/Do-sth-sharp/VocalShaper.git
cd VocalShaper
git checkout develop
git submodule update --init --recursive
```

### Linux (Clang-LLVM)
#### Requirements:

- libasound2-dev
- libfreetype-dev
- libcurl4-openssl-dev
- libfontconfig-dev
- libgtk-3-dev
- libwebkit2gtk-4.0-dev / libwebkit2gtk-4.1-dev
- patchelf

## Compile

The following configure and build presets are defined in `CMakePresets.json`:

| Platform | Architecture | Toolchain | Configuration | Preset |
|---|---|---|---|---|
| Windows | x64 | MSVC | Debug | `windows-x64-msvc-debug` |
| Windows | x64 | MSVC | Release | `windows-x64-msvc-release` |
| Windows | ARM64 | MSVC | Debug | `windows-arm64-msvc-debug` |
| Windows | ARM64 | MSVC | Release | `windows-arm64-msvc-release` |
| Windows | x64 | LLVM | Debug | `windows-x64-llvm-debug` |
| Windows | x64 | LLVM | Release | `windows-x64-llvm-release` |
| Windows | ARM64 | LLVM | Debug | `windows-arm64-llvm-debug` |
| Windows | ARM64 | LLVM | Release | `windows-arm64-llvm-release` |
| Linux | x64 | GCC | Debug | `linux-x64-gcc-debug` |
| Linux | x64 | GCC | Release | `linux-x64-gcc-release` |
| Linux | ARM64 | GCC | Debug | `linux-arm64-gcc-debug` |
| Linux | ARM64 | GCC | Release | `linux-arm64-gcc-release` |
| Linux | x64 | LLVM | Debug | `linux-x64-llvm-debug` |
| Linux | x64 | LLVM | Release | `linux-x64-llvm-release` |
| Linux | ARM64 | LLVM | Debug | `linux-arm64-llvm-debug` |
| Linux | ARM64 | LLVM | Release | `linux-arm64-llvm-release` |
| macOS | x64 | LLVM | Debug | `osx-x64-llvm-debug` |
| macOS | x64 | LLVM | Release | `osx-x64-llvm-release` |
| macOS | ARM64 | LLVM | Debug | `osx-arm64-llvm-debug` |
| macOS | ARM64 | LLVM | Release | `osx-arm64-llvm-release` |

Run the commands below from the repository root, replacing `<preset>` with a preset from the table. The configure and build preset names are identical. For MSVC presets, first open a Visual Studio Developer Command Prompt or initialize the appropriate Visual Studio environment.

```sh
cmake --preset <preset>
cmake --build --preset <preset>
```

For example, to build a Windows x64 Debug version with MSVC:

```bat
cmake --preset windows-x64-msvc-debug
cmake --build --preset windows-x64-msvc-debug
```

## Linux Requirements for Running the Application

| Linux Distribution    | ALSA            | FreeType       | cURL (OpenSSL) | Fontconfig       | GTK 3           | WebKitGTK 4.1         |
| --------------------- | --------------- | -------------- | -------------- | ---------------- | --------------- | --------------------- |
| Ubuntu 26.04          | `libasound2t64` | `libfreetype6` | `libcurl4t64`  | `libfontconfig1` | `libgtk-3-0t64` | `libwebkit2gtk-4.1-0` |
| Debian 13             | `libasound2t64` | `libfreetype6` | `libcurl4t64`  | `libfontconfig1` | `libgtk-3-0t64` | `libwebkit2gtk-4.1-0` |
| Fedora 45             | `alsa-lib`      | `freetype`     | `libcurl`      | `fontconfig`     | `gtk3`          | `webkit2gtk4.1`       |
| Arch Linux (Rolling)  | `alsa-lib`      | `freetype2`    | `curl`         | `fontconfig`     | `gtk3`          | `webkit2gtk-4.1`      |
| openSUSE Tumbleweed   | `libasound2`    | `libfreetype6` | `libcurl4`     | `libfontconfig1` | `libgtk-3-0`    | `libwebkit2gtk-4_1-0` |
| Linux Mint 22.x       | `libasound2t64` | `libfreetype6` | `libcurl4t64`  | `libfontconfig1` | `libgtk-3-0t64` | `libwebkit2gtk-4.1-0` |
