find_package (cmake-lame CONFIG REQUIRED)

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
