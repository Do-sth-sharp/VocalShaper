if(NOT DEFINED HTML_INDEX OR NOT EXISTS "${HTML_INDEX}")
	message(FATAL_ERROR "Doxygen index file not found: ${HTML_INDEX}")
endif()

file(READ "${HTML_INDEX}" HTML_CONTENT)
string(FIND "${HTML_CONTENT}" "<body>" BODY_POSITION)
if(BODY_POSITION EQUAL -1)
	message(FATAL_ERROR "Could not find the body element in ${HTML_INDEX}")
endif()

if(LANGUAGE STREQUAL "zh")
	set(LANGUAGE_SELECTOR "<nav class=\"language-selector\" aria-label=\"Language\">语言：<a href=\"../en/index.html\">English</a> | <a href=\"../zh/index.html\">简体中文</a></nav>")
else()
	set(LANGUAGE_SELECTOR "<nav class=\"language-selector\" aria-label=\"Language\">Language: <a href=\"../en/index.html\">English</a> | <a href=\"../zh/index.html\">简体中文</a></nav>")
endif()

string(REPLACE "<body>" "<body>\n${LANGUAGE_SELECTOR}" HTML_CONTENT "${HTML_CONTENT}")
file(WRITE "${HTML_INDEX}" "${HTML_CONTENT}")
