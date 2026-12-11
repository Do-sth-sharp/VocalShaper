file (GLOB_RECURSE PLUGINSEARCHER_SRC CONFIGURE_DEPENDS "*.cpp" "*.c" "*.hpp" "*.h")

add_executable (PluginSearcher ${PLUGINSEARCHER_SRC})
target_compile_definitions (PluginSearcher PRIVATE
	"PROJECT_VERSION_MAJOR=${PROJECT_VERSION_MAJOR}"
	"PROJECT_VERSION_MINOR=${PROJECT_VERSION_MINOR}"
	"PROJECT_VERSION_PATCH=${PROJECT_VERSION_PATCH}"
	"PROJECT_VERSION_PRE_RELEASE_SUFFIX=\"${PROJECT_VERSION_PRE_RELEASE_SUFFIX}\""
	"PROJECT_VERSION_STRING=\"${PROJECT_VERSION}\""
)
if (WIN32)
	target_link_libraries (PluginSearcher PRIVATE juce-host-dev-kit::juce-full)
else ()
	target_link_libraries (PluginSearcher PRIVATE juce-host-dev-kit::juce-full)
endif ()

set_target_properties (PluginSearcher PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${OUTPUT_DIR}")