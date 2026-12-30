if(NOT DEFINED OUT_ROOT OR NOT IS_DIRECTORY "${OUT_ROOT}")
	message(FATAL_ERROR "OUT_ROOT does not exist: ${OUT_ROOT}")
endif()

if(NOT DEFINED LANGUAGE)
	message(FATAL_ERROR "LANGUAGE is not defined")
endif()

if(LANGUAGE STREQUAL "zh")
	set(LANGUAGE_LABEL "语言：")
else()
	set(LANGUAGE_LABEL "Language: ")
endif()

set(HTML_ROOT "${OUT_ROOT}/${LANGUAGE}")

set(EN_HTML_ROOT "${OUT_ROOT}/en")
set(ZH_HTML_ROOT "${OUT_ROOT}/zh")

# Collect generated HTML files
file(GLOB_RECURSE HTML_FILES
	LIST_DIRECTORIES false
	"${HTML_ROOT}/*.html")

foreach(HTML_FILE IN LISTS HTML_FILES)
	get_filename_component(HTML_DIR "${HTML_FILE}" DIRECTORY)

	# Determine corresponding pages in both languages
	file(RELATIVE_PATH HTML_RELATIVE_PATH
		"${HTML_ROOT}"
		"${HTML_FILE}")

	set(EN_HTML_FILE "${EN_HTML_ROOT}/${HTML_RELATIVE_PATH}")
	set(ZH_HTML_FILE "${ZH_HTML_ROOT}/${HTML_RELATIVE_PATH}")

	# Fall back to the language index if the corresponding page does not exist
	if(NOT EXISTS "${EN_HTML_FILE}")
		set(EN_HTML_FILE "${EN_HTML_ROOT}/index.html")
	endif()

	if(NOT EXISTS "${ZH_HTML_FILE}")
		set(ZH_HTML_FILE "${ZH_HTML_ROOT}/index.html")
	endif()

	# Calculate relative URLs
	file(RELATIVE_PATH EN_HREF
		"${HTML_DIR}"
		"${EN_HTML_FILE}")

	file(RELATIVE_PATH ZH_HREF
		"${HTML_DIR}"
		"${ZH_HTML_FILE}")

	file(TO_CMAKE_PATH "${EN_HREF}" EN_HREF)
	file(TO_CMAKE_PATH "${ZH_HREF}" ZH_HREF)

	# Read HTML content
	file(READ "${HTML_FILE}" HTML_CONTENT)

	# Avoid duplicate injection
	if(HTML_CONTENT MATCHES "class=\"language-selector\"")
		continue()
	endif()

	# Find the opening body tag
	string(REGEX MATCH "<body[^>]*>" BODY_TAG "${HTML_CONTENT}")

	if(NOT BODY_TAG)
		message(WARNING "Could not find the body element in ${HTML_FILE}")
		continue()
	endif()

	# Generate language selector
	set(LANGUAGE_SELECTOR
		"<nav class=\"language-selector\" aria-label=\"Language\">${LANGUAGE_LABEL}<a href=\"${EN_HREF}\">English</a> | <a href=\"${ZH_HREF}\">简体中文</a></nav>")

	# Inject language selector
	string(REPLACE
		"${BODY_TAG}"
		"${BODY_TAG}\n${LANGUAGE_SELECTOR}"
		HTML_CONTENT
		"${HTML_CONTENT}")

	file(WRITE "${HTML_FILE}" "${HTML_CONTENT}")
endforeach()
