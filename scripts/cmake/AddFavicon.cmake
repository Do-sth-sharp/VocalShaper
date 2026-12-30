
if(NOT DEFINED HTML_ROOT OR NOT IS_DIRECTORY "${HTML_ROOT}")
	message(FATAL_ERROR "HTML_ROOT does not exist: ${HTML_ROOT}")
endif()

if(NOT DEFINED FAVICON_FILES)
	message(FATAL_ERROR "FAVICON_FILES is not defined")
endif()

# Collect generated HTML files
file(GLOB_RECURSE HTML_FILES
	LIST_DIRECTORIES false
	"${HTML_ROOT}/*.html")

foreach(HTML_FILE IN LISTS HTML_FILES)
	file(READ "${HTML_FILE}" HTML_CONTENT)

	# Calculate relative path to favicon files
	get_filename_component(HTML_DIR "${HTML_FILE}" DIRECTORY)
	file(RELATIVE_PATH FAVICON_PREFIX "${HTML_DIR}" "${HTML_ROOT}")

	if(FAVICON_PREFIX STREQUAL ".")
		set(FAVICON_PREFIX "")
	else()
		string(APPEND FAVICON_PREFIX "/")
	endif()

	# Generate favicon links
	set(FAVICON_LINKS "")

	foreach(FAVICON IN LISTS FAVICON_FILES)
		get_filename_component(FAVICON_NAME "${FAVICON}" NAME)

		if(FAVICON_NAME STREQUAL "favicon.ico")
			string(APPEND FAVICON_LINKS
				"<link rel=\"icon\" href=\"${FAVICON_PREFIX}${FAVICON_NAME}\" sizes=\"48x48\">\n")
		elseif(FAVICON_NAME STREQUAL "favicon.svg")
			string(APPEND FAVICON_LINKS
				"<link rel=\"icon\" type=\"image/svg+xml\" href=\"${FAVICON_PREFIX}${FAVICON_NAME}\">\n")
		elseif(FAVICON_NAME STREQUAL "apple-touch-icon.png")
			string(APPEND FAVICON_LINKS
				"<link rel=\"apple-touch-icon\" sizes=\"180x180\" href=\"${FAVICON_PREFIX}${FAVICON_NAME}\">\n")
		elseif(FAVICON_NAME STREQUAL "site.webmanifest")
			string(APPEND FAVICON_LINKS
				"<link rel=\"manifest\" href=\"${FAVICON_PREFIX}${FAVICON_NAME}\">\n")
		elseif(FAVICON_NAME MATCHES "^favicon-([0-9]+x[0-9]+)\\.png$")
			string(APPEND FAVICON_LINKS
				"<link rel=\"icon\" type=\"image/png\" sizes=\"${CMAKE_MATCH_1}\" href=\"${FAVICON_PREFIX}${FAVICON_NAME}\">\n")
		endif()
	endforeach()

	# Inject favicon links into <head>
	string(FIND "${HTML_CONTENT}" "</head>" HEAD_POSITION)

	if(HEAD_POSITION EQUAL -1)
		message(WARNING "HTML head not found: ${HTML_FILE}")
		continue()
	endif()

	# Avoid duplicate injection
	if(HTML_CONTENT MATCHES "<link[^>]+rel=\"icon\"")
		continue()
	endif()

	string(REPLACE
		"</head>"
		"${FAVICON_LINKS}</head>"
		HTML_CONTENT
		"${HTML_CONTENT}")

	file(WRITE "${HTML_FILE}" "${HTML_CONTENT}")
endforeach()
