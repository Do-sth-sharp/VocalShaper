include("${CMAKE_SOURCE_DIR}/scripts/cmake/FetchDoxygen.cmake")

if(DOXYGEN_FOUND)
	include("${CMAKE_SOURCE_DIR}/scripts/cmake/FetchDoxygenAwesome.cmake")
	include("${CMAKE_SOURCE_DIR}/scripts/cmake/FetchGraphviz.cmake")

	if(GRAPHVIZ_FOUND)
		set(DOXYGEN_HAVE_DOT "YES")
	else()
		set(DOXYGEN_HAVE_DOT "NO")
		set(DOT_PATH "")
	endif()

	set(DOXYGEN_OUT_ROOT "${CMAKE_CURRENT_BINARY_DIR}/out")

	file(GLOB_RECURSE DOXYGEN_ICON_FILES
			CONFIGURE_DEPENDS
			APPEND "${CMAKE_SOURCE_DIR}/docs/icons/*")

	function(add_doxygen_language_with_favicon_target language output_language project_brief mainpage)
		set(DOXYGEN_OUTPUT_DIR "${DOXYGEN_OUT_ROOT}/${language}")
		set(DOXYGEN_OUTPUT_LANGUAGE "${output_language}")
		set(DOXYGEN_PROJECT_BRIEF "${project_brief}")
		set(DOXYGEN_MAINPAGE "${mainpage}")
		set(DOXYGEN_CONFIG "${CMAKE_CURRENT_BINARY_DIR}/Doxyfile.${language}")

		file(MAKE_DIRECTORY "${DOXYGEN_OUTPUT_DIR}")
		configure_file(
			"${CMAKE_SOURCE_DIR}/docs/Doxyfile.in"
			"${DOXYGEN_CONFIG}"
			@ONLY)

		add_custom_target(docs-${language}
			COMMAND ${DOXYGEN_EXECUTABLE} "${DOXYGEN_CONFIG}"
			COMMAND ${CMAKE_COMMAND}
				"-DOUT_ROOT=${DOXYGEN_OUT_ROOT}"
				"-DLANGUAGE=${language}"
				-P "${CMAKE_SOURCE_DIR}/scripts/cmake/AddLanguageSelector.cmake"
			COMMAND ${CMAKE_COMMAND}
				"-DHTML_ROOT=${DOXYGEN_OUTPUT_DIR}"
				"-DFAVICON_ROOT=${DOXYGEN_OUT_ROOT}"
				"-DFAVICON_FILES=${DOXYGEN_ICON_FILES}"
				-P "${CMAKE_SOURCE_DIR}/scripts/cmake/AddFavicon.cmake"
			WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
			COMMENT "Generating ${output_language} documentation with Doxygen"
			VERBATIM)
	endfunction()

	file(MAKE_DIRECTORY "${DOXYGEN_OUT_ROOT}")
	configure_file(
		"${CMAKE_SOURCE_DIR}/docs/LanguageIndex.html.in"
		"${DOXYGEN_OUT_ROOT}/index.html"
		COPYONLY)

	include ("${CMAKE_SOURCE_DIR}/scripts/cmake/CopyFiles.cmake")
	copy_files_target(docs-favicon "${CMAKE_SOURCE_DIR}/docs/icons" "${DOXYGEN_OUT_ROOT}" "Copying documentation favicon resources" "*")

	add_doxygen_language_with_favicon_target(
		en English
		"VocalShaper Digital Audio Workstation"
		"${CMAKE_SOURCE_DIR}/docs/dox/mainpage.dox")
	add_doxygen_language_with_favicon_target(
		zh Chinese
		"VocalShaper 数字音频工作站"
		"${CMAKE_SOURCE_DIR}/docs/dox/mainpage.zh.dox")

	add_custom_target(docs DEPENDS docs-en docs-zh docs-favicon)
else()
	message(STATUS "Doxygen not available, 'docs' target will not be created")
endif()
