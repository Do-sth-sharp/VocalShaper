find_package (Lua REQUIRED)
find_package (vsp4 CONFIG REQUIRED)
find_package (flowui CONFIG REQUIRED)
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
	find_package(CpuFeatures CONFIG REQUIRED)
	message(STATUS "Using google cpu_features")
endif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")

file (GLOB_RECURSE VOCALSHAPER_SRC CONFIGURE_DEPENDS "*.cpp" "*.c" "*.rc" "*.hpp" "*.h")

add_executable (VocalShaper ${VOCALSHAPER_SRC})
target_include_directories (VocalShaper PRIVATE ${LUA_INCLUDE_DIR} "./")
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
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
	target_link_libraries(VocalShaper PRIVATE CpuFeatures::cpu_features)
endif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
if (WIN32)
	target_link_libraries (VocalShaper PRIVATE juce-host-dev-kit::juce-full)
	target_link_libraries (VocalShaper PRIVATE Dbghelp ntdll)
else ()
	target_link_libraries (VocalShaper PRIVATE juce-host-dev-kit::juce-full)
endif (WIN32)

set_target_properties (VocalShaper PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${OUTPUT_DIR}")