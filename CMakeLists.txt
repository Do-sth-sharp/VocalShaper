cmake_minimum_required (VERSION 3.18)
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
	set(CMAKE_MSVC_DEBUG_INFORMATION_FORMAT "$<$<CONFIG:Debug>:EditAndContinue>")
	add_link_options ("/INCREMENTAL")
endif (MSVC AND CMAKE_BUILD_TYPE STREQUAL "Debug")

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
find_package (SynthEngineDemo CONFIG REQUIRED)
find_package (Lua REQUIRED)
find_package (cmake-lame CONFIG REQUIRED)
find_package (vsp4 CONFIG REQUIRED)
find_package (flowui CONFIG REQUIRED)
if (UNIX AND NOT APPLE)
	find_package (Fontconfig REQUIRED)
endif ()
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
	find_package(CpuFeatures CONFIG REQUIRED)
	message(STATUS "Using google cpu_features")
endif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")

# Output Directories
set (OUTPUT_DIR "${CMAKE_BINARY_DIR}/bin")
set (ENGINES_DIR "${OUTPUT_DIR}/synth-engines")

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
file (GLOB_RECURSE APP_CONFIG_SRC CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/app/*")
set (APP_CONFIG_OUTPUT "")
foreach (ITEM ${APP_CONFIG_SRC})
	string (REPLACE "${CMAKE_CURRENT_SOURCE_DIR}/app" "${OUTPUT_DIR}" ITEM_TARGET ${ITEM})
	list (APPEND APP_CONFIG_OUTPUT ${ITEM_TARGET})

	cmake_path (CONVERT ${ITEM} TO_NATIVE_PATH_LIST ITEM_INPUT)
	cmake_path (CONVERT ${ITEM_TARGET} TO_NATIVE_PATH_LIST ITEM_OUTPUT)

	add_custom_command (
		OUTPUT ${ITEM_TARGET}
		COMMAND ${COPY_COMMAND} ${ITEM_INPUT} ${ITEM_OUTPUT}
		DEPENDS ${ITEM}
		COMMENT "Copying application config file: ${ITEM}"
		VERBATIM)
endforeach (ITEM ${APP_CONFIG_SRC})
add_custom_target (app_config_copy
	DEPENDS ${APP_CONFIG_OUTPUT}
	COMMENT "Copy application configs"
	VERBATIM)

# RemixIcon
file (GLOB_RECURSE REMIXICON_SRC CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/RemixIcon/icons/*.svg")
set (REMIXICON_OUTPUT "")
foreach (ITEM ${REMIXICON_SRC})
	string(REPLACE "${CMAKE_CURRENT_SOURCE_DIR}/RemixIcon/icons" "${OUTPUT_DIR}/RemixIcon" ITEM_TARGET ${ITEM})
	list (APPEND REMIXICON_OUTPUT ${ITEM_TARGET})

	cmake_path (CONVERT ${ITEM} TO_NATIVE_PATH_LIST ITEM_INPUT)
	cmake_path (CONVERT ${ITEM_TARGET} TO_NATIVE_PATH_LIST ITEM_OUTPUT)

	add_custom_command (
		OUTPUT ${ITEM_TARGET}
		COMMAND ${COPY_COMMAND} ${ITEM_INPUT} ${ITEM_OUTPUT}
		DEPENDS ${ITEM}
		COMMENT "Copying icon file: ${ITEM}"
		VERBATIM)
endforeach (ITEM ${REMIXICON_SRC})
add_custom_target (remix_icon_copy
	DEPENDS ${REMIXICON_OUTPUT}
	COMMENT "Copy RemixIcon files"
	VERBATIM)

# Engines
function (engine_get_pdb var vst3_path)
	get_filename_component (vst3_dir ${vst3_path} DIRECTORY)
	get_filename_component (vst3_name ${vst3_path} NAME_WE)
	set (${var} "${vst3_dir}/${vst3_name}.pdb" PARENT_SCOPE)
endfunction (engine_get_pdb var vst3_path)

if (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
	get_target_property (ENGINE_PATH SynthEngineDemo::SynthEngineDemo IMPORTED_LOCATION_DEBUG)
	engine_get_pdb (ENGINE_PDB_PATH ${ENGINE_PATH})
else (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
	get_target_property (ENGINE_PATH SynthEngineDemo::SynthEngineDemo IMPORTED_LOCATION_RELEASE)
	set (ENGINE_PDB_PATH "")
endif (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
set (ENGINE_LIST ${ENGINE_LIST} "${ENGINE_PATH}")
if (MSVC)
	set (ENGINE_LIST ${ENGINE_LIST} "${ENGINE_PDB_PATH}")
endif (MSVC)

set (ENGINE_OUTPUT "")
foreach (ITEM ${ENGINE_LIST})
	get_filename_component (ITEM_NAME ${ITEM} NAME)

	if (UNIX AND NOT APPLE)
		get_filename_component (ITEME_NAME_WE ${ITEM} NAME_WE)
		set (ITEM_TARGET_NAME "${ITEME_NAME_WE}.so")

		set (ITEM_PACK_PATH "${ITEM_NAME}/Contents/${MACHINE_NAME}-linux")

		get_filename_component (ENGINE_BUILD_DIR ${ENGINE_PATH} DIRECTORY)
		file (RELATIVE_PATH RPATH_REL_PATH "${ENGINES_DIR}/${ITEM_PACK_PATH}" "${ENGINE_BUILD_DIR}/../lib")

		set (ITEM_TARGET "${ENGINES_DIR}/${ITEM_PACK_PATH}/${ITEM_TARGET_NAME}")
	else ()
		set (ITEM_TARGET_NAME "${ITEM_NAME}")

		get_filename_component (ENGINE_BUILD_DIR ${ENGINE_PATH} DIRECTORY)
		file (RELATIVE_PATH RPATH_REL_PATH "${ENGINES_DIR}" "${ENGINE_BUILD_DIR}/../lib")

		set (ITEM_TARGET "${ENGINES_DIR}/${ITEM_TARGET_NAME}")
	endif ()

	list (APPEND ENGINE_OUTPUT ${ITEM_TARGET})

	cmake_path (CONVERT ${ITEM} TO_NATIVE_PATH_LIST ITEM_INPUT)
	cmake_path (CONVERT ${ITEM_TARGET} TO_NATIVE_PATH_LIST ITEM_OUTPUT)

	if (UNIX AND NOT APPLE)
		add_custom_command (
			OUTPUT "${ITEM_TARGET}.temp"
			COMMAND ${COPY_COMMAND} "${ITEM_INPUT}" "${ITEM_OUTPUT}.temp"
			DEPENDS ${ITEM}
			COMMENT "Copying engine file: ${ITEM_TARGET}"
			VERBATIM)

		add_custom_command (
			OUTPUT ${ITEM_TARGET}
			COMMAND ${PATCHELF} --set-rpath "$ORIGIN:$ORIGIN/${RPATH_REL_PATH}" "${ITEM_OUTPUT}.temp"
			COMMAND mv "${ITEM_TARGET}.temp" "${ITEM_TARGET}"
			DEPENDS "${ITEM_TARGET}.temp"
			COMMENT "Patch engine file ELF RPATH: ${ITEM_TARGET}"
			VERBATIM)
	else ()
		add_custom_command (
			OUTPUT ${ITEM_TARGET}
			COMMAND ${COPY_COMMAND} ${ITEM_INPUT} ${ITEM_OUTPUT}
			DEPENDS ${ITEM}
			COMMENT "Copying engine file: ${ITEM_TARGET}"
			VERBATIM)
	endif ()
endforeach (ITEM ${ENGINE_LIST})
add_custom_target (engines_copy
	DEPENDS ${ENGINE_OUTPUT}
	COMMENT "Copy engines"
	VERBATIM)
add_dependencies (engines_copy
	SynthEngineDemo::SynthEngineDemo
)

# lame
function (lame_get_pdb var bin_path)
	get_filename_component (bin_dir ${bin_path} DIRECTORY)
	get_filename_component (bin_name ${bin_path} NAME_WE)
	set (${var} "${bin_dir}/${bin_name}.pdb" PARENT_SCOPE)
endfunction (lame_get_pdb var bin_path)

if (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
	get_target_property (LAME_PATH cmake-lame::lame IMPORTED_LOCATION_DEBUG)
	lame_get_pdb (LAME_PDB_PATH ${LAME_PATH})
else (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
	get_target_property (LAME_PATH cmake-lame::lame IMPORTED_LOCATION_RELEASE)
	set (LAME_PDB_PATH "")
endif (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
set (LAME_LIST ${LAME_LIST} "${LAME_PATH}")
if (MSVC)
	set (LAME_LIST ${LAME_LIST} "${LAME_PDB_PATH}")
endif (MSVC)

set (LAME_OUTPUT "")
foreach (ITEM ${LAME_LIST})
	get_filename_component (ITEM_NAME ${ITEM} NAME)
	set (ITEM_TARGET "${OUTPUT_DIR}/${ITEM_NAME}")
	list (APPEND LAME_OUTPUT ${ITEM_TARGET})

	cmake_path (CONVERT ${ITEM} TO_NATIVE_PATH_LIST ITEM_INPUT)
	cmake_path (CONVERT ${ITEM_TARGET} TO_NATIVE_PATH_LIST ITEM_OUTPUT)

	add_custom_command (
		OUTPUT ${ITEM_TARGET}
		COMMAND ${COPY_COMMAND} ${ITEM_INPUT} ${ITEM_OUTPUT}
		DEPENDS ${ITEM}
		COMMENT "Copying lame executable file: ${ITEM}"
		VERBATIM)
endforeach (ITEM ${LAME_LIST})
add_custom_target (lame_copy
	DEPENDS ${LAME_OUTPUT}
	COMMENT "Copy lame executable file"
	VERBATIM)
add_dependencies (lame_copy
	cmake-lame::lame
)

# Plugin Searcher Target
file (GLOB_RECURSE PLUGINSEARCHER_SRC CONFIGURE_DEPENDS "./pluginSearcher/*.cpp" "./pluginSearcher/*.h")
add_executable (PluginSearcher ${PLUGINSEARCHER_SRC})
target_compile_definitions (PluginSearcher PRIVATE
	"PROJECT_VERSION_MAJOR=${PROJECT_VERSION_MAJOR}"
	"PROJECT_VERSION_MINOR=${PROJECT_VERSION_MINOR}"
	"PROJECT_VERSION_PATCH=${PROJECT_VERSION_PATCH}"
	"PROJECT_VERSION_PRE_RELEASE_SUFFIX=\"${PROJECT_VERSION_PRE_RELEASE_SUFFIX}\""
	"PROJECT_VERSION_STRING=\"${PROJECT_VERSION}\""
)
if (NOT MSVC)
	target_compile_options (PluginSearcher PRIVATE -pthread)
	if (NOT (("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang") AND WIN32))
		target_compile_options (PluginSearcher PRIVATE -fPIE)
	endif ()
	if (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
		target_compile_options (PluginSearcher PRIVATE -g)
	endif (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
endif (NOT MSVC)
if (WIN32)
	target_link_libraries (PluginSearcher PRIVATE juce-host-dev-kit::juce-full)
else ()
	target_link_libraries (PluginSearcher PRIVATE Fontconfig::Fontconfig)
	target_link_libraries (PluginSearcher PRIVATE juce-host-dev-kit::juce-full)
endif ()
if (MSVC)
	target_link_options (PluginSearcher PRIVATE /SUBSYSTEM:WINDOWS)
elseif (("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang") AND WIN32)
	target_link_options (PluginSearcher PRIVATE -Xlinker /SUBSYSTEM:WINDOWS)
endif ()

set_target_properties (PluginSearcher PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${OUTPUT_DIR}")

# File Registrar Target
file (GLOB_RECURSE FILEREGISTRAR_SRC CONFIGURE_DEPENDS "./fileRegistrar/*.cpp" "./fileRegistrar/*.h")
add_executable (FileRegistrar ${FILEREGISTRAR_SRC})
target_compile_definitions (FileRegistrar PRIVATE
	"PROJECT_VERSION_MAJOR=${PROJECT_VERSION_MAJOR}"
	"PROJECT_VERSION_MINOR=${PROJECT_VERSION_MINOR}"
	"PROJECT_VERSION_PATCH=${PROJECT_VERSION_PATCH}"
	"PROJECT_VERSION_PRE_RELEASE_SUFFIX=\"${PROJECT_VERSION_PRE_RELEASE_SUFFIX}\""
	"PROJECT_VERSION_STRING=\"${PROJECT_VERSION}\""
)
if (NOT MSVC)
	target_compile_options (FileRegistrar PRIVATE -pthread)
	if (NOT (("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang") AND WIN32))
		target_compile_options (FileRegistrar PRIVATE -fPIE)
	endif ()
	if (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
		target_compile_options (FileRegistrar PRIVATE -g)
	endif (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
endif (NOT MSVC)
target_link_libraries (FileRegistrar PRIVATE juce-host-dev-kit::juce-core)
if (UNIX AND NOT APPLE)
	target_link_libraries (FileRegistrar PRIVATE Fontconfig::Fontconfig)
endif ()
if (MSVC)
	target_link_options (FileRegistrar PRIVATE /SUBSYSTEM:WINDOWS)
elseif (("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang") AND WIN32)
	target_link_options (FileRegistrar PRIVATE -Xlinker /SUBSYSTEM:WINDOWS)
endif ()

set_target_properties (FileRegistrar PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${OUTPUT_DIR}")

# Main Target
file (GLOB_RECURSE VOCALSHAPER_SRC CONFIGURE_DEPENDS "./src/*.cpp" "./src/*.c" "./src/*.rc" "./src/*.hpp" "./src/*.h")
add_executable (VocalShaper ${VOCALSHAPER_SRC})
target_include_directories (VocalShaper PRIVATE ${LUA_INCLUDE_DIR} "./src")
target_compile_definitions (VocalShaper PRIVATE ${COMPILE_SYS_DEF})
target_compile_definitions (VocalShaper PRIVATE
	"PROJECT_VERSION_MAJOR=${PROJECT_VERSION_MAJOR}"
	"PROJECT_VERSION_MINOR=${PROJECT_VERSION_MINOR}"
	"PROJECT_VERSION_PATCH=${PROJECT_VERSION_PATCH}"
	"PROJECT_VERSION_PRE_RELEASE_SUFFIX=\"${PROJECT_VERSION_PRE_RELEASE_SUFFIX}\""
	"PROJECT_VERSION_STRING=\"${PROJECT_VERSION}\""
)
target_link_libraries (VocalShaper PRIVATE
	flowui::flowui
	${LUA_LIBRARIES}
	vsp4::vsp4
)
if (UNIX AND NOT APPLE)
	target_link_libraries (VocalShaper PRIVATE Fontconfig::Fontconfig)
endif ()
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
	target_link_libraries(VocalShaper PRIVATE CpuFeatures::cpu_features)
endif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
if (NOT MSVC)
	target_compile_options (VocalShaper PRIVATE -pthread)
	if (NOT (("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang") AND WIN32))
		target_compile_options (VocalShaper PRIVATE -fPIE)
	endif ()
	if (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
		target_compile_options (VocalShaper PRIVATE -g)
	endif (${CMAKE_BUILD_TYPE} STREQUAL "Debug")
endif (NOT MSVC)
if (WIN32)
	target_link_libraries (VocalShaper PRIVATE juce-host-dev-kit::juce-full)
	target_link_libraries (VocalShaper PRIVATE Dbghelp ntdll)
else ()
	target_link_libraries (VocalShaper PRIVATE juce-host-dev-kit::juce-full)
	target_link_libraries (VocalShaper PRIVATE Fontconfig::Fontconfig)
endif (WIN32)

if (MSVC)
	target_link_options (VocalShaper PRIVATE /SUBSYSTEM:WINDOWS)
elseif (("${CMAKE_CXX_COMPILER_ID}" MATCHES "Clang") AND WIN32)
	target_link_options (VocalShaper PRIVATE -Xlinker /SUBSYSTEM:WINDOWS)
endif ()

add_dependencies (VocalShaper
	PluginSearcher FileRegistrar
	app_config_copy remix_icon_copy engines_copy lame_copy
)

set_target_properties (VocalShaper PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${OUTPUT_DIR}")
