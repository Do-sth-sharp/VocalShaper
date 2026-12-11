cmake_minimum_required (VERSION 3.25)
project (VocalShaper VERSION 0.0.0 LANGUAGES CXX C)

if (NOT DEFINED CMAKE_BUILD_TYPE)
	set (CMAKE_BUILD_TYPE "Release"  CACHE STRING "Choose the type of build." FORCE)
endif (NOT DEFINED CMAKE_BUILD_TYPE)

set(CMAKE_CXX_STANDARD 20)# Using C++20
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_C_STANDARD 17)# Using C17
set(CMAKE_C_EXTENSIONS OFF)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)# For Clang-Tidy

set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>DLL")# Using /MD and /MDd on MSVC
if (WIN32)
	add_compile_definitions ("_CRT_SECURE_NO_WARNINGS")
endif (WIN32)

# Enable C++20 __cplusplus macro on MSVC
if (MSVC)
	add_compile_options ("/Zc:__cplusplus")
endif (MSVC)

# Enable Edit and Continue on MSVC Debug builds
if (MSVC AND CMAKE_BUILD_TYPE STREQUAL "Debug")
	string (REPLACE "/Zi" "" CMAKE_C_FLAGS_DEBUG "${CMAKE_C_FLAGS_DEBUG}")
	string (REPLACE "/Zi" "" CMAKE_CXX_FLAGS_DEBUG "${CMAKE_CXX_FLAGS_DEBUG}")
	set(CMAKE_MSVC_DEBUG_INFORMATION_FORMAT "$<$<CONFIG:Debug>:EditAndContinue>")
	add_link_options ("/INCREMENTAL")
endif (MSVC AND CMAKE_BUILD_TYPE STREQUAL "Debug")

# Enable pthread and position-independent code on non-MSVC compilers
if (NOT MSVC)
	add_compile_options ("-pthread")
	if (NOT (("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang") AND WIN32))
		add_compile_options ("$<IF:$<STREQUAL:$<TARGET_PROPERTY:TYPE>,EXECUTABLE>,-fPIE,-fPIC>")
	endif ()
	if (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
		add_compile_options ("-g")
	endif (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
endif (NOT MSVC)

# Set the subsystem to Windows for MSVC and Clang on Windows
if (MSVC)
	add_link_options ("/SUBSYSTEM:WINDOWS")
elseif (("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang") AND WIN32)
	add_link_options ("-Xlinker /SUBSYSTEM:WINDOWS")
endif ()

# Platform-specific command settings
if (WIN32)
	set (COMPILE_SYS_DEF "WIN32=1")
	set (COPY_COMMAND "copy")
elseif (UNIX AND NOT APPLE)
	set (COMPILE_SYS_DEF "LINUX=1")
	set (COPY_COMMAND "cp")
elseif (APPLE)
	set (COMPILE_SYS_DEF "DARWIN=1")
	set (COPY_COMMAND "cp")
endif ()

# Get Git Tag for Versioning
execute_process(
    COMMAND git describe --tags --abbrev=0
    WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
    OUTPUT_VARIABLE GIT_TAG
    ERROR_QUIET
    OUTPUT_STRIP_TRAILING_WHITESPACE
)

# Parse the Git tag to extract version numbers and pre-release suffix
if(NOT GIT_TAG)
    set(PROJECT_VERSION_MAJOR 0)
    set(PROJECT_VERSION_MINOR 0)
    set(PROJECT_VERSION_PATCH 0)
    set(PRE_RELEASE_SUFFIX "")
else()
    # Use regex to match the version pattern vX.Y.Z(-suffix)
    string(REGEX MATCH "v([0-9]+)\\.([0-9]+)\\.([0-9]+)(-.*)?" GIT_VERSION ${GIT_TAG})
    
    if(GIT_VERSION)
        set(PROJECT_VERSION_MAJOR ${CMAKE_MATCH_1})  # Get the major version number
        set(PROJECT_VERSION_MINOR ${CMAKE_MATCH_2})  # Get the minor version number
        set(PROJECT_VERSION_PATCH ${CMAKE_MATCH_3})  # Get the patch version number

        # Get the pre-release suffix (if it exists)
        if(CMAKE_MATCH_4)
            set(PROJECT_VERSION_PRE_RELEASE_SUFFIX ${CMAKE_MATCH_4})  # Get the pre-release suffix (e.g., -xxx)
        else()
            set(PROJECT_VERSION_PRE_RELEASE_SUFFIX "")  # If no suffix exists, set it to an empty string
        endif()
    else()
        set(PROJECT_VERSION_MAJOR 0)
        set(PROJECT_VERSION_MINOR 0)
        set(PROJECT_VERSION_PATCH 0)
        set(PROJECT_VERSION_PRE_RELEASE_SUFFIX "")
    endif()
endif()

# Set the project version, including the suffix (if any)
set(PROJECT_VERSION "${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}.${PROJECT_VERSION_PATCH}${PROJECT_VERSION_PRE_RELEASE_SUFFIX}")
message(STATUS "Project version: ${PROJECT_VERSION}")

# Check for patchelf on Linux
if (UNIX AND NOT APPLE)
	find_program (PATCHELF patchelf REQUIRED)

	# Check the machine name
	execute_process (
		COMMAND uname -m
		OUTPUT_VARIABLE MACHINE_NAME
		OUTPUT_STRIP_TRAILING_WHITESPACE
	)
	message(STATUS "Machine name: ${MACHINE_NAME}")
endif ()

# Packages
find_package (juce-host-dev-kit CONFIG REQUIRED)

# Output Directories
set (OUTPUT_DIR "${CMAKE_BINARY_DIR}/bin")

# RPATH Settings
if(LINUX)
	# Use $ORIGIN for Linux (library loading library)
	set(CMAKE_INSTALL_RPATH "$ORIGIN")
	set(CMAKE_BUILD_WITH_INSTALL_RPATH TRUE)
	set(CMAKE_INSTALL_RPATH_USE_LINK_PATH FALSE)
elseif(CMAKE_SYSTEM_NAME MATCHES "Darwin")
	# Use @executable_path and @loader_path for macOS (library loading library)
	set(CMAKE_INSTALL_RPATH "@executable_path;@loader_path")# set(CMAKE_INSTALL_RPATH "@executable_path/../Frameworks;@loader_path/../Frameworks")
	set(CMAKE_BUILD_WITH_INSTALL_RPATH TRUE)
	set(CMAKE_INSTALL_RPATH_USE_LINK_PATH FALSE)
endif()

# App Configs
include ("${CMAKE_CURRENT_SOURCE_DIR}/scripts/cmake/CopyFiles.cmake")
copy_files_target (app_config_copy "${CMAKE_CURRENT_SOURCE_DIR}/app" "${OUTPUT_DIR}" "Copying application config files" "*")

# RemixIcon
include ("${CMAKE_CURRENT_SOURCE_DIR}/scripts/cmake/CopyFiles.cmake")
copy_files_target (remix_icon_copy "${CMAKE_CURRENT_SOURCE_DIR}/RemixIcon/icons" "${OUTPUT_DIR}/RemixIcon" "Copying RemixIcon files" "*.svg")

# Engines
include ("${CMAKE_CURRENT_SOURCE_DIR}/scripts/cmake/Engines.cmake")

# lame
include ("${CMAKE_CURRENT_SOURCE_DIR}/scripts/cmake/Lame.cmake")

# Plugin Searcher Target
add_subdirectory ("${CMAKE_CURRENT_SOURCE_DIR}/pluginSearcher")

# File Registrar Target
add_subdirectory ("${CMAKE_CURRENT_SOURCE_DIR}/fileRegistrar")

# Main Target
add_subdirectory ("${CMAKE_CURRENT_SOURCE_DIR}/src")

add_dependencies (VocalShaper
	PluginSearcher FileRegistrar
	app_config_copy remix_icon_copy engines_copy lame_copy
)
