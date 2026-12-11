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

	function(add_doxygen_language_target language output_language project_brief mainpage)
		set(DOXYGEN_OUTPUT_DIR "${CMAKE_CURRENT_BINARY_DIR}/out/${language}")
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
				-DHTML_INDEX=${DOXYGEN_OUTPUT_DIR}/index.html
				-DLANGUAGE=${language}
				-P "${CMAKE_SOURCE_DIR}/scripts/cmake/AddLanguageSelector.cmake"
			WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
			COMMENT "Generating ${output_language} documentation with Doxygen"
			VERBATIM)
	endfunction()

	file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/out")
	configure_file(
		"${CMAKE_SOURCE_DIR}/docs/LanguageIndex.html.in"
		"${CMAKE_CURRENT_BINARY_DIR}/out/index.html"
		COPYONLY)

	add_doxygen_language_target(
		en English
		"VocalShaper Digital Audio Workstation"
		"${CMAKE_SOURCE_DIR}/docs/dox/mainpage.dox")
	add_doxygen_language_target(
		zh Chinese
		"VocalShaper 数字音频工作站"
		"${CMAKE_SOURCE_DIR}/docs/dox/mainpage.zh.dox")

	add_custom_target(docs DEPENDS docs-en docs-zh)
else()
	message(STATUS "Doxygen not available, 'docs' target will not be created")
endif()
