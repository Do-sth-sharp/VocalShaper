if(NOT _VCPKG_LINUX_LLVM_TOOLCHAIN)
    set(_VCPKG_LINUX_LLVM_TOOLCHAIN 1)

    if(POLICY CMP0056)
        cmake_policy(SET CMP0056 NEW)
    endif()
    if(POLICY CMP0066)
        cmake_policy(SET CMP0066 NEW)
    endif()
    if(POLICY CMP0067)
        cmake_policy(SET CMP0067 NEW)
    endif()
    if(POLICY CMP0137)
        cmake_policy(SET CMP0137 NEW)
    endif()
    list(APPEND CMAKE_TRY_COMPILE_PLATFORM_VARIABLES
        VCPKG_CRT_LINKAGE VCPKG_TARGET_ARCHITECTURE 
        VCPKG_C_FLAGS VCPKG_CXX_FLAGS
        VCPKG_C_FLAGS_DEBUG VCPKG_CXX_FLAGS_DEBUG
        VCPKG_C_FLAGS_RELEASE VCPKG_CXX_FLAGS_RELEASE
        VCPKG_LINKER_FLAGS VCPKG_LINKER_FLAGS_RELEASE VCPKG_LINKER_FLAGS_DEBUG
    )

    # Set Target
    if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
        set(CMAKE_CROSSCOMPILING OFF CACHE BOOL "")
    endif()

    set(CMAKE_SYSTEM_NAME Linux CACHE STRING "" FORCE)

    if(VCPKG_TARGET_ARCHITECTURE STREQUAL "x86")
       set(CMAKE_SYSTEM_PROCESSOR i686 CACHE STRING "")
    elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "x64")
       set(CMAKE_SYSTEM_PROCESSOR x86_64 CACHE STRING "")
    elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm")
       set(CMAKE_SYSTEM_PROCESSOR armv7 CACHE STRING "")
    elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm64")
       set(CMAKE_SYSTEM_PROCESSOR aarch64 CACHE STRING "")
    endif()

    foreach(lang C CXX)
      set(CMAKE_${lang}_COMPILER_TARGET "${CMAKE_SYSTEM_PROCESSOR}-pc-linux-gnu" CACHE STRING "")
    endforeach()

    # Set Compilers
    find_program(CLANG_EXECUTABLE NAMES "clang" PATHS ENV PATH NO_DEFAULT_PATH)

    if(NOT CLANG_EXECUTABLE)
      message(SEND_ERROR "Clang was not found!") # Not a FATAL_ERROR due to being a toolchain!
    endif()

    get_filename_component(LLVM_BIN_DIR "${CLANG_EXECUTABLE}" DIRECTORY)
    list(INSERT CMAKE_PROGRAM_PATH 0 "${LLVM_BIN_DIR}")

    set(CMAKE_MSVC_DEBUG_INFORMATION_FORMAT "Embedded")

    set(CMAKE_CXX_COMPILER "${LLVM_BIN_DIR}/clang++" CACHE STRING "" FORCE)
    set(CMAKE_C_COMPILER "${LLVM_BIN_DIR}/clang" CACHE STRING "" FORCE)

    # Detect GCC installation for Clang.
    # This toolchain assumes native Linux builds.
    if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
        find_program(_VCPKG_GCC_EXECUTABLE
            NAMES gcc
            REQUIRED
        )

        execute_process(
            COMMAND "${_VCPKG_GCC_EXECUTABLE}" -print-file-name=crtbeginS.o
            OUTPUT_VARIABLE _VCPKG_GCC_CRTBEGIN
            OUTPUT_STRIP_TRAILING_WHITESPACE
            RESULT_VARIABLE _VCPKG_GCC_RESULT
        )

        if(NOT _VCPKG_GCC_RESULT EQUAL 0
            OR NOT IS_ABSOLUTE "${_VCPKG_GCC_CRTBEGIN}"
            OR NOT EXISTS "${_VCPKG_GCC_CRTBEGIN}"
        )
        message(FATAL_ERROR
            "Could not locate GCC crtbeginS.o. "
            "GCC: ${_VCPKG_GCC_EXECUTABLE}, "
            "Result: ${_VCPKG_GCC_CRTBEGIN}"
        )
        endif()

        get_filename_component(
            _VCPKG_GCC_INSTALL_DIR
            "${_VCPKG_GCC_CRTBEGIN}"
            DIRECTORY
        )

        message(STATUS
            "Clang GCC installation: ${_VCPKG_GCC_INSTALL_DIR}"
        )

        string(APPEND CMAKE_C_FLAGS_INIT
            " --gcc-install-dir=${_VCPKG_GCC_INSTALL_DIR}"
        )

        string(APPEND CMAKE_CXX_FLAGS_INIT
            " --gcc-install-dir=${_VCPKG_GCC_INSTALL_DIR}"
        )
    endif()

    # Set Flags
    string(APPEND CMAKE_C_FLAGS_INIT " ${VCPKG_C_FLAGS} ")
    string(APPEND CMAKE_CXX_FLAGS_INIT " ${VCPKG_CXX_FLAGS} ")
    string(APPEND CMAKE_C_FLAGS_DEBUG_INIT " ${VCPKG_C_FLAGS_DEBUG} ")
    string(APPEND CMAKE_CXX_FLAGS_DEBUG_INIT " ${VCPKG_CXX_FLAGS_DEBUG} ")
    string(APPEND CMAKE_C_FLAGS_RELEASE_INIT " ${VCPKG_C_FLAGS_RELEASE} ")
    string(APPEND CMAKE_CXX_FLAGS_RELEASE_INIT " ${VCPKG_CXX_FLAGS_RELEASE} ")

    string(APPEND CMAKE_MODULE_LINKER_FLAGS_INIT " ${VCPKG_LINKER_FLAGS} ")
    string(APPEND CMAKE_SHARED_LINKER_FLAGS_INIT " ${VCPKG_LINKER_FLAGS} ")
    string(APPEND CMAKE_EXE_LINKER_FLAGS_INIT " ${VCPKG_LINKER_FLAGS} ")
    if(VCPKG_CRT_LINKAGE STREQUAL "static")
        string(APPEND CMAKE_MODULE_LINKER_FLAGS_INIT "-static ")
        string(APPEND CMAKE_SHARED_LINKER_FLAGS_INIT "-static ")
        string(APPEND CMAKE_EXE_LINKER_FLAGS_INIT "-static ")
    endif()
    string(APPEND CMAKE_MODULE_LINKER_FLAGS_DEBUG_INIT " ${VCPKG_LINKER_FLAGS_DEBUG} ")
    string(APPEND CMAKE_SHARED_LINKER_FLAGS_DEBUG_INIT " ${VCPKG_LINKER_FLAGS_DEBUG} ")
    string(APPEND CMAKE_EXE_LINKER_FLAGS_DEBUG_INIT " ${VCPKG_LINKER_FLAGS_DEBUG} ")
    string(APPEND CMAKE_MODULE_LINKER_FLAGS_RELEASE_INIT " ${VCPKG_LINKER_FLAGS_RELEASE} ")
    string(APPEND CMAKE_SHARED_LINKER_FLAGS_RELEASE_INIT " ${VCPKG_LINKER_FLAGS_RELEASE} ")
    string(APPEND CMAKE_EXE_LINKER_FLAGS_RELEASE_INIT " ${VCPKG_LINKER_FLAGS_RELEASE} ")

endif()
