function (copy_files_target target_name source_dir target_dir message)
	foreach (GLOB_ITEM IN LISTS ARGN)
		file (GLOB_RECURSE SRC_LIST CONFIGURE_DEPENDS APPEND "${source_dir}/${GLOB_ITEM}")
	endforeach (GLOB_ITEM IN LISTS ARGN)

	set (OUTPUT_LIST "")
	foreach (ITEM ${SRC_LIST})
		string (REPLACE "${source_dir}" "${target_dir}" ITEM_TARGET ${ITEM})
		list (APPEND OUTPUT_LIST ${ITEM_TARGET})
	
		cmake_path (CONVERT ${ITEM} TO_NATIVE_PATH_LIST ITEM_INPUT)
		cmake_path (CONVERT ${ITEM_TARGET} TO_NATIVE_PATH_LIST ITEM_OUTPUT)
	
		add_custom_command (
			OUTPUT ${ITEM_TARGET}
			COMMAND ${COPY_COMMAND} ${ITEM_INPUT} ${ITEM_OUTPUT}
			DEPENDS ${ITEM}
			COMMENT "${message}: ${ITEM}"
			VERBATIM)
	endforeach (ITEM ${SRC_LIST})

	add_custom_target (${target_name}
		DEPENDS ${OUTPUT_LIST}
		COMMENT "${message}"
		VERBATIM)
endfunction ()
