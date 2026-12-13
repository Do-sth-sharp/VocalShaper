#pragma once

/**
 * @file Platform.h
 * @brief Program version, compiler detection, platform detection, instruction set detection, and export macros
 */

/** @name Program Version */
/** @{ */

/**
 * @def VS_AUDIO_PLATFORM_NAME
 * @brief Application name
 */
#define VS_AUDIO_PLATFORM_NAME			"VocalShaper"

/**
 * @def VS_RELEASE_BRANCH
 * @brief Release branch name
 */
#define VS_RELEASE_BRANCH				"Community"

/**
 * @def VS_RELEASE_NAME
 * @brief Release codename
 */
#define VS_RELEASE_NAME					"Pinellia"

/**
 * @def VS_MAJOR_VERSION
 * @brief Major component of the current application version
 */
#define VS_MAJOR_VERSION				PROJECT_VERSION_MAJOR

/**
 * @def VS_MINOR_VERSION
 * @brief Minor component of the current application version
 */
#define VS_MINOR_VERSION				PROJECT_VERSION_MINOR

/**
 * @def VS_PATCH_VERSION
 * @brief Patch component of the current application version
 */
#define VS_PATCH_VERSION				PROJECT_VERSION_PATCH

/**
 * @def VS_PRE_RELEASE_SUFFIX
 * @brief Pre-release suffix for the current application version
 */
#define VS_PRE_RELEASE_SUFFIX			PROJECT_VERSION_PRE_RELEASE_SUFFIX

/**
 * @def VS_VERSION_STRING
 * @brief String representation of the current application version
 */
#define VS_VERSION_STRING				PROJECT_VERSION_STRING

/**
 * @def VS_MINIMUM_SUPPORTED_MAJOR_VERSION
 * @brief Major component of the minimum project version this application can read
 */
#define VS_MINIMUM_SUPPORTED_MAJOR_VERSION		0

/**
 * @def VS_MINIMUM_SUPPORTED_MINOR_VERSION
 * @brief Minor component of the minimum project version this application can read
 */
#define VS_MINIMUM_SUPPORTED_MINOR_VERSION		0

/**
 * @def VS_MINIMUM_SUPPORTED_PATCH_VERSION
 * @brief Patch component of the minimum project version this application can read
 */
#define VS_MINIMUM_SUPPORTED_PATCH_VERSION		3

/**
 * @def VS_PROJECT_MINIMUM_SUPPORTED_MAJOR_VERSION
 * @brief Major component of the minimum application version required to read projects saved by this application
 */
#define VS_PROJECT_MINIMUM_SUPPORTED_MAJOR_VERSION		0

/**
 * @def VS_PROJECT_MINIMUM_SUPPORTED_MINOR_VERSION
 * @brief Minor component of the minimum application version required to read projects saved by this application
 */
#define VS_PROJECT_MINIMUM_SUPPORTED_MINOR_VERSION		0

/**
 * @def VS_PROJECT_MINIMUM_SUPPORTED_PATCH_VERSION
 * @brief Patch component of the minimum application version required to read projects saved by this application
 */
#define VS_PROJECT_MINIMUM_SUPPORTED_PATCH_VERSION		3

/** @} */


/** @name Compiler Detection */
/** @{ */

/**
 * The following compiler macros use Boolean flags: they are defined as 1 when detected and left undefined otherwise.
 */

/**
 * @def VS_CLANG
 * @brief Defined as 1 when the current compiler is Clang
 */

/**
 * @def VS_CLANG_CL
 * @brief Defined as 1 when the current compiler is Clang-CL
 */

/**
 * @def VS_GCC
 * @brief Defined as 1 when the current compiler is GCC or a GCC-compatible compiler
 */

/**
 * @def VS_MSVC
 * @brief Defined as 1 when the current compiler is MSVC
 */

/**
 * @def VS_INTEL
 * @brief Defined as 1 when the current compiler is Intel C++ Compiler
 */

/**
 * @def VS_MINGW
 * @brief Defined as 1 when the current compiler toolchain is MinGW
 */

/**
 * @def VS_EMSCRIPTEN
 * @brief Defined as 1 when the current compiler toolchain is Emscripten
 */

#if defined(DOXYGEN)
#define VS_CLANG 1
#define VS_CLANG_CL 1
#define VS_GCC 1
#define VS_MSVC 1
#define VS_INTEL 1
#define VS_MINGW 1
#define VS_EMSCRIPTEN 1
#elif defined(__clang__)
#define VS_CLANG 1
#if defined(_MSC_VER)
#define VS_CLANG_CL 1
#endif
#elif defined(__INTEL_LLVM_COMPILER) || defined(__INTEL_COMPILER)
#define VS_INTEL 1
#elif defined(__GNUC__)
#define VS_GCC 1
#elif defined(_MSC_VER)
#define VS_MSVC 1
#endif

#if defined(__MINGW32__) || defined(__MINGW64__)
#define VS_MINGW 1
#endif
#if defined(__EMSCRIPTEN__)
#define VS_EMSCRIPTEN 1
#endif

/**
 * @def VS_COMPILER_STR
 * @brief String identifier for the current compiler
 *
 * This string macro expands from the compiler Boolean flags above for use in logs and documentation.
 */

#if defined(DOXYGEN)
#define VS_COMPILER_STR
#elif defined(VS_EMSCRIPTEN)
#define VS_COMPILER_STR "Emscripten"
#elif defined(VS_CLANG_CL)
#define VS_COMPILER_STR "Clang-CL"
#elif defined(VS_CLANG)
#define VS_COMPILER_STR "Clang"
#elif defined(VS_INTEL)
#define VS_COMPILER_STR "Intel"
#elif defined(VS_MINGW)
#define VS_COMPILER_STR "MinGW"
#elif defined(VS_GCC)
#define VS_COMPILER_STR "GCC"
#elif defined(VS_MSVC)
#define VS_COMPILER_STR "MSVC"
#else
#define VS_COMPILER_STR "Unknown"
#endif

/** @} */

/** @name Build Mode */
/** @{ */

/**
 * The following build-mode macros use Boolean flags: they are defined as 1 when detected and left undefined otherwise.
 */

/**
 * @def VS_BUILD_DEBUG
 * @brief Defined as 1 when the current translation unit is built in Debug mode
 */

/**
 * @def VS_BUILD_RELEASE
 * @brief Defined as 1 when the current translation unit is built in Release mode
 */

#if defined(DOXYGEN)
#define VS_BUILD_DEBUG 1
#define VS_BUILD_RELEASE 1
#elif defined(NDEBUG) && !defined(_DEBUG)
#define VS_BUILD_RELEASE 1
#else
#define VS_BUILD_DEBUG 1
#endif

/**
 * @def VS_BUILD_MODE_STR
 * @brief String identifier for the current build mode
 *
 * This string macro expands from the build-mode Boolean flags above for use in logs and documentation.
 */

#if defined(DOXYGEN)
#define VS_BUILD_MODE_STR
#elif defined(VS_BUILD_DEBUG)
#define VS_BUILD_MODE_STR "Debug"
#else
#define VS_BUILD_MODE_STR "Release"
#endif

/** @} */

/** @name Symbol Export */
/** @{ */

/**
 * @def VS_Export
 * @brief Symbol export attribute
 *
 * Expands to `__declspec(dllexport)` with MSVC, Clang-CL, and MinGW. Other compilers that
 * support visibility attributes use `__attribute__((visibility("default")))`.
 */

/**
 * @def VS_Import
 * @brief Symbol import attribute
 *
 * Expands to `__declspec(dllimport)` with MSVC, Clang-CL, and MinGW. Other compilers that
 * support visibility attributes use `__attribute__((visibility("default")))`.
 */

#if defined(DOXYGEN)
#define VS_Export
#define VS_Import
#elif VS_MSVC || VS_CLANG_CL || VS_MINGW
#define VS_Export __declspec(dllexport)
#define VS_Import __declspec(dllimport)
#else
#define VS_Export __attribute__((visibility("default")))
#define VS_Import __attribute__((visibility("default")))
#endif

/**
 * @def VS_API
 * @brief Public API visibility modifier
 *
 * - Expands to VS_Export when building a DLL (`@c VS_DLL_BUILD`)
 * - Expands to VS_Import when using a DLL (`@c VS_DLL`)
 * - Expands to nothing for static linking
 */

#if defined(DOXYGEN)
#define VS_API
#elif VS_DLL_BUILD
#define VS_API VS_Export
#elif VS_DLL
#define VS_API VS_Import
#else
#define VS_API
#endif

/** @} */

/** @name Calling Convention */
/** @{ */

/**
 * @def VS_Call
 * @brief Function calling convention
 *
 * Uses `__fastcall` with MSVC and Clang-CL; it is empty with Intel compilers for compatibility and
 * with all other compilers.
 */

#if defined(DOXYGEN)
#define VS_Call
#elif VS_MSVC || VS_CLANG_CL
#define VS_Call __fastcall
#else
#define VS_Call
#endif

/** @} */

/** @name Inline Attributes */
/** @{ */

/**
 * @def VS_INLINE
 * @brief Force-inline attribute
 *
 * Expands to `inline`, `[[msvc::forceinline]] inline`, `__forceinline`,
 * `inline [[gnu::always_inline]]`, or `inline [[clang::always_inline]]`, depending on the compiler.
 */

#if defined(DOXYGEN)
#define VS_INLINE
#elif VS_MSVC || VS_CLANG_CL
#define VS_INLINE [[msvc::forceinline]] inline
#elif VS_INTEL
#define VS_INLINE __forceinline
#elif VS_GCC || VS_EMSCRIPTEN
#define VS_INLINE [[gnu::always_inline]] inline
#elif VS_CLANG
#define VS_INLINE [[clang::always_inline]] inline
#else
#define VS_INLINE inline
#endif

/** @} */

/** @name Platform Detection */
/** @{ */

/**
 * The following platform macros use Boolean flags: they are defined as 1 when detected and left undefined otherwise.
 */

/**
 * @def VS_PLATFORM_WINDOWS
 * @brief Defined as 1 when the target platform is Windows
 */

/**
 * @def VS_PLATFORM_MINGW
 * @brief Defined as 1 when the target platform is MinGW
 */

/**
 * @def VS_PLATFORM_CYGWIN
 * @brief Defined as 1 when the target platform is Cygwin
 */

/**
 * @def VS_PLATFORM_APPLE
 * @brief Defined as 1 when the target platform is Apple platforms
 */

/**
 * @def VS_PLATFORM_MACCATALYST
 * @brief Defined as 1 when the target platform is macOS Catalyst
 */

/**
 * @def VS_PLATFORM_TVOS
 * @brief Defined as 1 when the target platform is tvOS
 */

/**
 * @def VS_PLATFORM_WATCHOS
 * @brief Defined as 1 when the target platform is watchOS
 */

/**
 * @def VS_PLATFORM_IOS
 * @brief Defined as 1 when the target platform is iOS
 */

/**
 * @def VS_PLATFORM_MACOS
 * @brief Defined as 1 when the target platform is macOS
 */

/**
 * @def VS_PLATFORM_ANDROID
 * @brief Defined as 1 when the target platform is Android
 */

/**
 * @def VS_PLATFORM_EMSCRIPTEN
 * @brief Defined as 1 when the target platform is Emscripten
 */

/**
 * @def VS_PLATFORM_WASM
 * @brief Defined as 1 when the target platform is the WebAssembly runtime
 */

/**
 * @def VS_PLATFORM_LINUX
 * @brief Defined as 1 when the target platform is Linux
 */

/**
 * @def VS_PLATFORM_FREEBSD
 * @brief Defined as 1 when the target platform is FreeBSD
 */

/**
 * @def VS_PLATFORM_OPENBSD
 * @brief Defined as 1 when the target platform is OpenBSD
 */

/**
 * @def VS_PLATFORM_NETBSD
 * @brief Defined as 1 when the target platform is NetBSD
 */

/**
 * @def VS_PLATFORM_DRAGONFLY
 * @brief Defined as 1 when the target platform is DragonFly BSD
 */

/**
 * @def VS_PLATFORM_HAIKU
 * @brief Defined as 1 when the target platform is Haiku
 */

/**
 * @def VS_PLATFORM_SOLARIS
 * @brief Defined as 1 when the target platform is Solaris
 */

/**
 * @def VS_PLATFORM_AIX
 * @brief Defined as 1 when the target platform is AIX
 */

/**
 * @def VS_PLATFORM_QNX
 * @brief Defined as 1 when the target platform is QNX
 */

/**
 * @def VS_PLATFORM_UNKNOWN
 * @brief Defined as 1 when the target platform does not match any known branch
 */

#if defined(DOXYGEN)
#define VS_PLATFORM_WINDOWS 1
#define VS_PLATFORM_MINGW 1
#define VS_PLATFORM_CYGWIN 1
#define VS_PLATFORM_APPLE 1
#define VS_PLATFORM_MACCATALYST 1
#define VS_PLATFORM_TVOS 1
#define VS_PLATFORM_WATCHOS 1
#define VS_PLATFORM_IOS 1
#define VS_PLATFORM_MACOS 1
#define VS_PLATFORM_ANDROID 1
#define VS_PLATFORM_EMSCRIPTEN 1
#define VS_PLATFORM_WASM 1
#define VS_PLATFORM_LINUX 1
#define VS_PLATFORM_FREEBSD 1
#define VS_PLATFORM_OPENBSD 1
#define VS_PLATFORM_NETBSD 1
#define VS_PLATFORM_DRAGONFLY 1
#define VS_PLATFORM_HAIKU 1
#define VS_PLATFORM_SOLARIS 1
#define VS_PLATFORM_AIX 1
#define VS_PLATFORM_QNX 1
#define VS_PLATFORM_UNKNOWN 1
#elif defined(_WIN32)
#define VS_PLATFORM_WINDOWS 1
#if defined(__MINGW32__) || defined(__MINGW64__)
#define VS_PLATFORM_MINGW 1
#endif
#if defined(__CYGWIN__)
#define VS_PLATFORM_CYGWIN 1
#endif
#elif defined(__APPLE__)
#define VS_PLATFORM_APPLE 1
#include <TargetConditionals.h>
#if TARGET_OS_MACCATALYST
#define VS_PLATFORM_MACCATALYST 1
#endif
#if TARGET_OS_TV
#define VS_PLATFORM_TVOS 1
#endif
#if TARGET_OS_WATCH
#define VS_PLATFORM_WATCHOS 1
#endif
#if TARGET_OS_IPHONE
#define VS_PLATFORM_IOS 1
#endif
#if TARGET_OS_MAC
#define VS_PLATFORM_MACOS 1
#endif
#elif defined(__ANDROID__)
#define VS_PLATFORM_ANDROID 1
#elif defined(__EMSCRIPTEN__)
#define VS_PLATFORM_EMSCRIPTEN 1
#define VS_PLATFORM_WASM 1
#elif defined(__linux__)
#define VS_PLATFORM_LINUX 1
#elif defined(__FreeBSD__)
#define VS_PLATFORM_FREEBSD 1
#elif defined(__OpenBSD__)
#define VS_PLATFORM_OPENBSD 1
#elif defined(__NetBSD__)
#define VS_PLATFORM_NETBSD 1
#elif defined(__DragonFly__)
#define VS_PLATFORM_DRAGONFLY 1
#elif defined(__HAIKU__)
#define VS_PLATFORM_HAIKU 1
#elif defined(__sun) || defined(sun)
#define VS_PLATFORM_SOLARIS 1
#elif defined(_AIX)
#define VS_PLATFORM_AIX 1
#elif defined(__QNXNTO__)
#define VS_PLATFORM_QNX 1
#else
#define VS_PLATFORM_UNKNOWN 1
#endif

/**
 * @def VS_PLATFORM_STR
 * @brief String identifier for the target operating system
 *
 * This string macro expands from the platform Boolean flags above for use in logs and documentation.
 */

#if defined(DOXYGEN)
#define VS_PLATFORM_STR
#elif defined(VS_PLATFORM_MINGW)
#define VS_PLATFORM_STR "MinGW"
#elif defined(VS_PLATFORM_CYGWIN)
#define VS_PLATFORM_STR "Cygwin"
#elif defined(VS_PLATFORM_WINDOWS)
#define VS_PLATFORM_STR "Windows"
#elif defined(VS_PLATFORM_MACCATALYST)
#define VS_PLATFORM_STR "macOS(Catalyst)"
#elif defined(VS_PLATFORM_TVOS)
#define VS_PLATFORM_STR "tvOS"
#elif defined(VS_PLATFORM_WATCHOS)
#define VS_PLATFORM_STR "watchOS"
#elif defined(VS_PLATFORM_IOS)
#define VS_PLATFORM_STR "iOS"
#elif defined(VS_PLATFORM_MACOS)
#define VS_PLATFORM_STR "macOS"
#elif defined(VS_PLATFORM_ANDROID)
#define VS_PLATFORM_STR "Android"
#elif defined(VS_PLATFORM_EMSCRIPTEN)
#define VS_PLATFORM_STR "Emscripten"
#elif defined(VS_PLATFORM_WASM)
#define VS_PLATFORM_STR "WebAssembly"
#elif defined(VS_PLATFORM_LINUX)
#define VS_PLATFORM_STR "Linux"
#elif defined(VS_PLATFORM_FREEBSD)
#define VS_PLATFORM_STR "FreeBSD"
#elif defined(VS_PLATFORM_OPENBSD)
#define VS_PLATFORM_STR "OpenBSD"
#elif defined(VS_PLATFORM_NETBSD)
#define VS_PLATFORM_STR "NetBSD"
#elif defined(VS_PLATFORM_DRAGONFLY)
#define VS_PLATFORM_STR "DragonFly BSD"
#elif defined(VS_PLATFORM_HAIKU)
#define VS_PLATFORM_STR "Haiku"
#elif defined(VS_PLATFORM_SOLARIS)
#define VS_PLATFORM_STR "Solaris"
#elif defined(VS_PLATFORM_AIX)
#define VS_PLATFORM_STR "AIX"
#elif defined(VS_PLATFORM_QNX)
#define VS_PLATFORM_STR "QNX"
#else
#define VS_PLATFORM_STR "Unknown"
#endif

/** @} */

/** @name Architecture Information */
/** @{ */

/**
 * The following architecture macros use Boolean flags: they are defined as 1 when detected and left undefined otherwise.
 */

/**
 * @def VS_ARCH_ARM64
 * @brief Defined as 1 when the target architecture is ARM64/AArch64
 */

/**
 * @def VS_ARCH_ARM
 * @brief Defined as 1 when the target architecture is 32-bit ARM
 */

/**
 * @def VS_ARCH_X86_64
 * @brief Defined as 1 when the target architecture is x86_64/AMD64
 */

/**
 * @def VS_ARCH_X86
 * @brief Defined as 1 when the target architecture is 32-bit x86
 */

/**
 * @def VS_ARCH_RISCV64
 * @brief Defined as 1 when the target architecture is 64-bit RISC-V
 */

/**
 * @def VS_ARCH_RISCV32
 * @brief Defined as 1 when the target architecture is 32-bit RISC-V
 */

/**
 * @def VS_ARCH_PPC64
 * @brief Defined as 1 when the target architecture is 64-bit PowerPC
 */

/**
 * @def VS_ARCH_PPC32
 * @brief Defined as 1 when the target architecture is 32-bit PowerPC
 */

/**
 * @def VS_ARCH_MIPS64
 * @brief Defined as 1 when the target architecture is MIPS64
 */

/**
 * @def VS_ARCH_MIPS32
 * @brief Defined as 1 when the target architecture is MIPS32
 */

/**
 * @def VS_ARCH_S390X
 * @brief Defined as 1 when the target architecture is s390x
 */

/**
 * @def VS_ARCH_WASM32
 * @brief Defined as 1 when the target architecture is 32-bit WebAssembly
 */

/**
 * @def VS_ARCH_UNKNOWN
 * @brief Defined as 1 when the target architecture does not match any known branch
 */

#if defined(DOXYGEN)
#define VS_ARCH_ARM64 1
#define VS_ARCH_ARM 1
#define VS_ARCH_X86_64 1
#define VS_ARCH_X86 1
#define VS_ARCH_RISCV64 1
#define VS_ARCH_RISCV32 1
#define VS_ARCH_PPC64 1
#define VS_ARCH_PPC32 1
#define VS_ARCH_MIPS64 1
#define VS_ARCH_MIPS32 1
#define VS_ARCH_S390X 1
#define VS_ARCH_WASM32 1
#define VS_ARCH_UNKNOWN 1
#elif defined(__aarch64__) || defined(_M_ARM64)
#define VS_ARCH_ARM64 1
#elif defined(__arm__) || defined(_M_ARM)
#define VS_ARCH_ARM 1
#elif defined(__x86_64__) || defined(_M_X64)
#define VS_ARCH_X86_64 1
#elif defined(__i386__) || defined(_M_IX86)
#define VS_ARCH_X86 1
#elif defined(__riscv) && __riscv_xlen == 64
#define VS_ARCH_RISCV64 1
#elif defined(__riscv) && __riscv_xlen == 32
#define VS_ARCH_RISCV32 1
#elif defined(__powerpc64__) || defined(_M_PPC64)
#define VS_ARCH_PPC64 1
#elif defined(__powerpc__) || defined(_M_PPC)
#define VS_ARCH_PPC32 1
#elif defined(__mips64)
#define VS_ARCH_MIPS64 1
#elif defined(__mips__)
#define VS_ARCH_MIPS32 1
#elif defined(__s390x__)
#define VS_ARCH_S390X 1
#elif defined(__wasm32__) || defined(__EMSCRIPTEN__)
#define VS_ARCH_WASM32 1
#else
#define VS_ARCH_UNKNOWN 1
#endif

/**
 * @def VS_ARCH_STR
 * @brief String identifier for the target CPU architecture
 *
 * This string macro expands from the architecture Boolean flags above for use in logs and documentation.
 */

#if defined(DOXYGEN)
#define VS_ARCH_STR
#elif defined(VS_ARCH_ARM64)
#define VS_ARCH_STR "arm64"
#elif defined(VS_ARCH_ARM)
#define VS_ARCH_STR "arm"
#elif defined(VS_ARCH_X86_64)
#define VS_ARCH_STR "x86_64"
#elif defined(VS_ARCH_X86)
#define VS_ARCH_STR "x86"
#elif defined(VS_ARCH_RISCV64)
#define VS_ARCH_STR "riscv64"
#elif defined(VS_ARCH_RISCV32)
#define VS_ARCH_STR "riscv32"
#elif defined(VS_ARCH_PPC64)
#define VS_ARCH_STR "ppc64"
#elif defined(VS_ARCH_PPC32)
#define VS_ARCH_STR "ppc32"
#elif defined(VS_ARCH_MIPS64)
#define VS_ARCH_STR "mips64"
#elif defined(VS_ARCH_MIPS32)
#define VS_ARCH_STR "mips32"
#elif defined(VS_ARCH_S390X)
#define VS_ARCH_STR "s390x"
#elif defined(VS_ARCH_WASM32)
#define VS_ARCH_STR "wasm32"
#else
#define VS_ARCH_STR "unknown"
#endif

/** @} */

/** @name Instruction Set Detection */
/** @{ */

/**
 * The following instruction-set macros use Boolean flags: they are defined as 1 when detected and left undefined otherwise.
 */

/**
 * @def VS_SIMD_SSE2
 * @brief Defined as 1 when the current translation unit supports SSE2
 */

#if defined(DOXYGEN)
#define VS_SIMD_SSE2 1
#elif defined(__SSE2__) || defined(_M_X64)
#define VS_SIMD_SSE2 1
#endif

/**
 * @def VS_SIMD_SSE3
 * @brief Defined as 1 when the current translation unit supports SSE3
 */

#if defined(DOXYGEN)
#define VS_SIMD_SSE3 1
#elif defined(__SSE3__) || defined(_M_X64)
#define VS_SIMD_SSE3 1
#endif

/**
 * @def VS_SIMD_SSSE3
 * @brief Defined as 1 when the current translation unit supports SSSE3
 */

#if defined(DOXYGEN)
#define VS_SIMD_SSSE3 1
#elif defined(__SSSE3__) || defined(_M_X64)
#define VS_SIMD_SSSE3 1
#endif

/**
 * @def VS_SIMD_SSE4_1
 * @brief Defined as 1 when the current translation unit supports SSE4.1
 */

#if defined(DOXYGEN)
#define VS_SIMD_SSE4_1 1
#elif defined(__SSE4_1__) || defined(_M_X64)
#define VS_SIMD_SSE4_1 1
#endif

/**
 * @def VS_SIMD_SSE4_2
 * @brief Defined as 1 when the current translation unit supports SSE4.2
 */

#if defined(DOXYGEN)
#define VS_SIMD_SSE4_2 1
#elif defined(__SSE4_2__) || defined(_M_X64)
#define VS_SIMD_SSE4_2 1
#endif

/**
 * @def VS_SIMD_AVX
 * @brief Defined as 1 when the current translation unit supports AVX
 */

#if defined(DOXYGEN)
#define VS_SIMD_AVX 1
#elif defined(__AVX__) || defined(_M_X64)
#define VS_SIMD_AVX 1
#endif

/**
 * @def VS_SIMD_AVX2
 * @brief Defined as 1 when the current translation unit supports AVX2
 */

#if defined(DOXYGEN)
#define VS_SIMD_AVX2 1
#elif defined(__AVX2__) || defined(_M_X64)
#define VS_SIMD_AVX2 1
#endif

/**
 * @def VS_SIMD_AVX512F
 * @brief Defined as 1 when the current translation unit supports AVX-512F
 */

#if defined(DOXYGEN)
#define VS_SIMD_AVX512F 1
#elif defined(__AVX512F__) || defined(_M_X64)
#define VS_SIMD_AVX512F 1
#endif

/**
 * @def VS_SIMD_FMA
 * @brief Defined as 1 when the current translation unit supports FMA
 */

#if defined(DOXYGEN)
#define VS_SIMD_FMA 1
#elif defined(__FMA__) || defined(_M_X64)
#define VS_SIMD_FMA 1
#endif

/**
 * @def VS_SIMD_AES
 * @brief Defined as 1 when the current translation unit supports the AES instruction set
 */

#if defined(DOXYGEN)
#define VS_SIMD_AES 1
#elif defined(__AES__) || defined(_M_X64)
#define VS_SIMD_AES 1
#endif

/**
 * @def VS_SIMD_BMI
 * @brief Defined as 1 when the current translation unit supports the BMI1 instruction set
 */

#if defined(DOXYGEN)
#define VS_SIMD_BMI 1
#elif defined(__BMI__)
#define VS_SIMD_BMI 1
#endif

/**
 * @def VS_SIMD_BMI2
 * @brief Defined as 1 when the current translation unit supports BMI2 instructions
 */

#if defined(DOXYGEN)
#define VS_SIMD_BMI2 1
#elif defined(__BMI2__)
#define VS_SIMD_BMI2 1
#endif

/**
 * @def VS_SIMD_POPCNT
 * @brief Defined as 1 when the current translation unit supports POPCNT
 */

#if defined(DOXYGEN)
#define VS_SIMD_POPCNT 1
#elif defined(__POPCNT__) || defined(_M_X64)
#define VS_SIMD_POPCNT 1
#endif

/**
 * @def VS_SIMD_ARM_NEON
 * @brief Defined as 1 when the current translation unit supports ARM NEON
 */

#if defined(DOXYGEN)
#define VS_SIMD_ARM_NEON 1
#elif defined(__ARM_NEON) || defined(_M_ARM64)
#define VS_SIMD_ARM_NEON 1
#endif

/**
 * @def VS_SIMD_ARM_SVE
 * @brief Defined as 1 when the current translation unit supports ARM SVE
 */

#if defined(DOXYGEN)
#define VS_SIMD_ARM_SVE 1
#elif defined(__ARM_FEATURE_SVE)
#define VS_SIMD_ARM_SVE 1
#endif

/**
 * @def VS_SIMD_ARM_SME
 * @brief Defined as 1 when the current translation unit supports ARM SME
 */

#if defined(DOXYGEN)
#define VS_SIMD_ARM_SME 1
#elif defined(__ARM_FEATURE_SME)
#define VS_SIMD_ARM_SME 1
#endif

/**
 * @def VS_SIMD_ARM_CRYPTO
 * @brief Defined as 1 when the current translation unit supports ARM Crypto
 */

#if defined(DOXYGEN)
#define VS_SIMD_ARM_CRYPTO 1
#elif defined(__ARM_FEATURE_CRYPTO)
#define VS_SIMD_ARM_CRYPTO 1
#endif

/**
 * @def VS_SIMD_ARM_FP16
 * @brief Defined as 1 when the current translation unit supports ARM FP16 vector arithmetic
 */

#if defined(DOXYGEN)
#define VS_SIMD_ARM_FP16 1
#elif defined(__ARM_FEATURE_FP16_VECTOR_ARITHMETIC) || defined(__ARM_FP16_FORMAT_IEEE)
#define VS_SIMD_ARM_FP16 1
#endif

/**
 * @def VS_SIMD_ARM_DOTPROD
 * @brief Defined as 1 when the current translation unit supports ARM dot-product instructions
 */

#if defined(DOXYGEN)
#define VS_SIMD_ARM_DOTPROD 1
#elif defined(__ARM_FEATURE_DOTPROD)
#define VS_SIMD_ARM_DOTPROD 1
#endif

/**
 * @def VS_SIMD_ARM_BF16
 * @brief Defined as 1 when the current translation unit supports ARM BF16
 */

#if defined(DOXYGEN)
#define VS_SIMD_ARM_BF16 1
#elif defined(__ARM_FEATURE_BF16)
#define VS_SIMD_ARM_BF16 1
#endif

/**
 * @def VS_SIMD_ARM_I8MM
 * @brief Defined as 1 when the current translation unit supports ARM I8MM
 */

#if defined(DOXYGEN)
#define VS_SIMD_ARM_I8MM 1
#elif defined(__ARM_FEATURE_MATMUL_INT8)
#define VS_SIMD_ARM_I8MM 1
#endif

/**
 * @def VS_SIMD_ARM_SVE2
 * @brief Defined as 1 when the current translation unit supports ARM SVE2
 */

#if defined(DOXYGEN)
#define VS_SIMD_ARM_SVE2 1
#elif defined(__ARM_FEATURE_SVE2)
#define VS_SIMD_ARM_SVE2 1
#endif

/**
 * @def VS_SIMD_RISCV_VECTOR
 * @brief Defined as 1 when the current translation unit supports RISC-V Vector
 */

#if defined(DOXYGEN)
#define VS_SIMD_RISCV_VECTOR 1
#elif defined(__riscv_vector) && (defined(VS_ARCH_RISCV64) || defined(VS_ARCH_RISCV32))
#define VS_SIMD_RISCV_VECTOR 1
#endif

/**
 * @def VS_SIMD_PPC_ALTIVEC
 * @brief Defined as 1 when the current translation unit supports PowerPC AltiVec
 */

#if defined(DOXYGEN)
#define VS_SIMD_PPC_ALTIVEC 1
#elif (defined(__ALTIVEC__) || defined(__VEC__)) && (defined(VS_ARCH_PPC64) || defined(VS_ARCH_PPC32))
#define VS_SIMD_PPC_ALTIVEC 1
#endif

/**
 * @def VS_SIMD_PPC_VSX
 * @brief Defined as 1 when the current translation unit supports PowerPC VSX
 */

#if defined(DOXYGEN)
#define VS_SIMD_PPC_VSX 1
#elif defined(__VSX__) && (defined(VS_ARCH_PPC64) || defined(VS_ARCH_PPC32))
#define VS_SIMD_PPC_VSX 1
#endif

/**
 * @def VS_SIMD_MIPS_MSA
 * @brief Defined as 1 when the current translation unit supports MIPS MSA
 */

#if defined(DOXYGEN)
#define VS_SIMD_MIPS_MSA 1
#elif defined(__mips_msa) && (defined(VS_ARCH_MIPS64) || defined(VS_ARCH_MIPS32))
#define VS_SIMD_MIPS_MSA 1
#endif

/**
 * @def VS_SIMD_S390X_VX
 * @brief Defined as 1 when the current translation unit supports the s390x Vector Facility
 */

#if defined(DOXYGEN)
#define VS_SIMD_S390X_VX 1
#elif (defined(__VEC__) || defined(__VX__)) && defined(VS_ARCH_S390X)
#define VS_SIMD_S390X_VX 1
#endif

/**
 * @def VS_SIMD_WASM_SIMD128
 * @brief Defined as 1 when the current translation unit supports WebAssembly SIMD128
 */

#if defined(DOXYGEN)
#define VS_SIMD_WASM_SIMD128 1
#elif defined(__wasm_simd128__) && defined(VS_ARCH_WASM32)
#define VS_SIMD_WASM_SIMD128 1
#endif

/** @} */


/** @name SIMD Target Attributes */
/** @{ */

/**
 * Per-function instruction-set target attributes corresponding to the
 * VS_SIMD_* feature-detection macros above.
 *
 * A target macro changes the compilation target of the annotated function;
 * it does not perform runtime CPU detection. Callers must ensure that the
 * executing CPU supports the required instruction set.
 *
 * Function-level target attributes are provided where the compiler and
 * architecture have a supported, well-defined mechanism. Other combinations
 * expand to nothing; use a separate translation unit and compiler options
 * when function-level targeting is unavailable.
 */

#if defined(DOXYGEN)
/**
 * @def VS_SIMD_TARGET_SSE2
 * @brief Applies the SSE2 target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_SSE2
/**
 * @def VS_SIMD_TARGET_SSE3
 * @brief Applies the SSE3 target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_SSE3
/**
 * @def VS_SIMD_TARGET_SSSE3
 * @brief Applies the SSSE3 target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_SSSE3
/**
 * @def VS_SIMD_TARGET_SSE4_1
 * @brief Applies the SSE4.1 target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_SSE4_1
/**
 * @def VS_SIMD_TARGET_SSE4_2
 * @brief Applies the SSE4.2 target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_SSE4_2
/**
 * @def VS_SIMD_TARGET_AVX
 * @brief Applies the AVX target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_AVX
/**
 * @def VS_SIMD_TARGET_AVX2
 * @brief Applies the AVX2 target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_AVX2
/**
 * @def VS_SIMD_TARGET_AVX512F
 * @brief Applies the AVX-512F target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_AVX512F
/**
 * @def VS_SIMD_TARGET_FMA
 * @brief Applies the FMA target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_FMA
/**
 * @def VS_SIMD_TARGET_AES
 * @brief Applies the AES target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_AES
/**
 * @def VS_SIMD_TARGET_BMI
 * @brief Applies the BMI1 target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_BMI
/**
 * @def VS_SIMD_TARGET_BMI2
 * @brief Applies the BMI2 target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_BMI2
/**
 * @def VS_SIMD_TARGET_POPCNT
 * @brief Applies the POPCNT target to the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_POPCNT
/**
 * @def VS_SIMD_TARGET_ARM_NEON
 * @brief Applies the ARM NEON target where function-level NEON targeting is supported; empty on AArch64 baseline targets.
 */
#define VS_SIMD_TARGET_ARM_NEON
/**
 * @def VS_SIMD_TARGET_ARM_SVE
 * @brief Enables the ARM SVE target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_ARM_SVE
/**
 * @def VS_SIMD_TARGET_ARM_SME
 * @brief Enables the ARM SME target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_ARM_SME
/**
 * @def VS_SIMD_TARGET_ARM_CRYPTO
 * @brief Enables the ARM Crypto target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_ARM_CRYPTO
/**
 * @def VS_SIMD_TARGET_ARM_FP16
 * @brief Enables the ARM FP16 vector arithmetic target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_ARM_FP16
/**
 * @def VS_SIMD_TARGET_ARM_DOTPROD
 * @brief Enables the ARM dot-product target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_ARM_DOTPROD
/**
 * @def VS_SIMD_TARGET_ARM_BF16
 * @brief Enables the ARM BF16 target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_ARM_BF16
/**
 * @def VS_SIMD_TARGET_ARM_I8MM
 * @brief Enables the ARM integer matrix-multiply target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_ARM_I8MM
/**
 * @def VS_SIMD_TARGET_ARM_SVE2
 * @brief Enables the ARM SVE2 target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_ARM_SVE2
/**
 * @def VS_SIMD_TARGET_RISCV_VECTOR
 * @brief Enables the RISC-V Vector extension target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_RISCV_VECTOR
/**
 * @def VS_SIMD_TARGET_PPC_ALTIVEC
 * @brief Enables the PowerPC AltiVec target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_PPC_ALTIVEC
/**
 * @def VS_SIMD_TARGET_PPC_VSX
 * @brief Enables the PowerPC VSX target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_PPC_VSX
/**
 * @def VS_SIMD_TARGET_MIPS_MSA
 * @brief Enables the MIPS MSA target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_MIPS_MSA
/**
 * @def VS_SIMD_TARGET_S390X_VX
 * @brief Enables the s390x Vector Facility target for the annotated function when supported by the compiler.
 */
#define VS_SIMD_TARGET_S390X_VX
/**
 * @def VS_SIMD_TARGET_WASM_SIMD128
 * @brief Identifies the WebAssembly SIMD128 target; currently empty because it is generally enabled at module compile time.
 */
#define VS_SIMD_TARGET_WASM_SIMD128

#elif (defined(VS_CLANG) || defined(VS_GCC)) && \
      (defined(VS_ARCH_X86_64) || defined(VS_ARCH_X86))

#define VS_SIMD_TARGET_SSE2       __attribute__((target("sse2")))
#define VS_SIMD_TARGET_SSE3       __attribute__((target("sse3")))
#define VS_SIMD_TARGET_SSSE3      __attribute__((target("ssse3")))
#define VS_SIMD_TARGET_SSE4_1     __attribute__((target("sse4.1")))
#define VS_SIMD_TARGET_SSE4_2     __attribute__((target("sse4.2")))
#define VS_SIMD_TARGET_AVX        __attribute__((target("avx")))
#define VS_SIMD_TARGET_AVX2       __attribute__((target("avx2")))
#define VS_SIMD_TARGET_AVX512F    __attribute__((target("avx512f")))
#define VS_SIMD_TARGET_FMA        __attribute__((target("fma")))
#define VS_SIMD_TARGET_AES        __attribute__((target("aes")))
#define VS_SIMD_TARGET_BMI        __attribute__((target("bmi")))
#define VS_SIMD_TARGET_BMI2       __attribute__((target("bmi2")))
#define VS_SIMD_TARGET_POPCNT     __attribute__((target("popcnt")))

#define VS_SIMD_TARGET_ARM_NEON
#define VS_SIMD_TARGET_ARM_SVE
#define VS_SIMD_TARGET_ARM_SME
#define VS_SIMD_TARGET_ARM_CRYPTO
#define VS_SIMD_TARGET_ARM_FP16
#define VS_SIMD_TARGET_ARM_DOTPROD
#define VS_SIMD_TARGET_ARM_BF16
#define VS_SIMD_TARGET_ARM_I8MM
#define VS_SIMD_TARGET_ARM_SVE2
#define VS_SIMD_TARGET_RISCV_VECTOR
#define VS_SIMD_TARGET_PPC_ALTIVEC
#define VS_SIMD_TARGET_PPC_VSX
#define VS_SIMD_TARGET_MIPS_MSA
#define VS_SIMD_TARGET_S390X_VX
#define VS_SIMD_TARGET_WASM_SIMD128

#elif (defined(VS_CLANG) || defined(VS_GCC)) && defined(VS_ARCH_ARM64)

/* NEON/Advanced SIMD is part of the AArch64 baseline. */
#define VS_SIMD_TARGET_ARM_NEON
#define VS_SIMD_TARGET_ARM_SVE       __attribute__((target("+sve")))
#define VS_SIMD_TARGET_ARM_SME       __attribute__((target("+sme")))
#define VS_SIMD_TARGET_ARM_CRYPTO    __attribute__((target("+crypto")))
#define VS_SIMD_TARGET_ARM_FP16      __attribute__((target("+fullfp16")))
#define VS_SIMD_TARGET_ARM_DOTPROD   __attribute__((target("+dotprod")))
#define VS_SIMD_TARGET_ARM_BF16      __attribute__((target("+bf16")))
#define VS_SIMD_TARGET_ARM_I8MM      __attribute__((target("+i8mm")))
#define VS_SIMD_TARGET_ARM_SVE2      __attribute__((target("+sve2")))

#define VS_SIMD_TARGET_SSE2
#define VS_SIMD_TARGET_SSE3
#define VS_SIMD_TARGET_SSSE3
#define VS_SIMD_TARGET_SSE4_1
#define VS_SIMD_TARGET_SSE4_2
#define VS_SIMD_TARGET_AVX
#define VS_SIMD_TARGET_AVX2
#define VS_SIMD_TARGET_AVX512F
#define VS_SIMD_TARGET_FMA
#define VS_SIMD_TARGET_AES
#define VS_SIMD_TARGET_BMI
#define VS_SIMD_TARGET_BMI2
#define VS_SIMD_TARGET_POPCNT
#define VS_SIMD_TARGET_RISCV_VECTOR
#define VS_SIMD_TARGET_PPC_ALTIVEC
#define VS_SIMD_TARGET_PPC_VSX
#define VS_SIMD_TARGET_MIPS_MSA
#define VS_SIMD_TARGET_S390X_VX
#define VS_SIMD_TARGET_WASM_SIMD128

#elif (defined(VS_CLANG) || defined(VS_GCC)) && defined(VS_ARCH_ARM)

#define VS_SIMD_TARGET_ARM_NEON __attribute__((target("fpu=neon")))
#define VS_SIMD_TARGET_ARM_SVE
#define VS_SIMD_TARGET_ARM_SME
#define VS_SIMD_TARGET_ARM_CRYPTO
#define VS_SIMD_TARGET_ARM_FP16
#define VS_SIMD_TARGET_ARM_DOTPROD
#define VS_SIMD_TARGET_ARM_BF16
#define VS_SIMD_TARGET_ARM_I8MM
#define VS_SIMD_TARGET_ARM_SVE2

#define VS_SIMD_TARGET_SSE2
#define VS_SIMD_TARGET_SSE3
#define VS_SIMD_TARGET_SSSE3
#define VS_SIMD_TARGET_SSE4_1
#define VS_SIMD_TARGET_SSE4_2
#define VS_SIMD_TARGET_AVX
#define VS_SIMD_TARGET_AVX2
#define VS_SIMD_TARGET_AVX512F
#define VS_SIMD_TARGET_FMA
#define VS_SIMD_TARGET_AES
#define VS_SIMD_TARGET_BMI
#define VS_SIMD_TARGET_BMI2
#define VS_SIMD_TARGET_POPCNT
#define VS_SIMD_TARGET_RISCV_VECTOR
#define VS_SIMD_TARGET_PPC_ALTIVEC
#define VS_SIMD_TARGET_PPC_VSX
#define VS_SIMD_TARGET_MIPS_MSA
#define VS_SIMD_TARGET_S390X_VX
#define VS_SIMD_TARGET_WASM_SIMD128

#else

/* Unsupported compiler/architecture combinations: keep every macro usable. */
#define VS_SIMD_TARGET_SSE2
#define VS_SIMD_TARGET_SSE3
#define VS_SIMD_TARGET_SSSE3
#define VS_SIMD_TARGET_SSE4_1
#define VS_SIMD_TARGET_SSE4_2
#define VS_SIMD_TARGET_AVX
#define VS_SIMD_TARGET_AVX2
#define VS_SIMD_TARGET_AVX512F
#define VS_SIMD_TARGET_FMA
#define VS_SIMD_TARGET_AES
#define VS_SIMD_TARGET_BMI
#define VS_SIMD_TARGET_BMI2
#define VS_SIMD_TARGET_POPCNT
#define VS_SIMD_TARGET_ARM_NEON
#define VS_SIMD_TARGET_ARM_SVE
#define VS_SIMD_TARGET_ARM_SME
#define VS_SIMD_TARGET_ARM_CRYPTO
#define VS_SIMD_TARGET_ARM_FP16
#define VS_SIMD_TARGET_ARM_DOTPROD
#define VS_SIMD_TARGET_ARM_BF16
#define VS_SIMD_TARGET_ARM_I8MM
#define VS_SIMD_TARGET_ARM_SVE2
#define VS_SIMD_TARGET_RISCV_VECTOR
#define VS_SIMD_TARGET_PPC_ALTIVEC
#define VS_SIMD_TARGET_PPC_VSX
#define VS_SIMD_TARGET_MIPS_MSA
#define VS_SIMD_TARGET_S390X_VX
#define VS_SIMD_TARGET_WASM_SIMD128

#endif

/** @} */
