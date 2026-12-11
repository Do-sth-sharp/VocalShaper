set (ENGINES_DIR "${OUTPUT_DIR}/synth-engines")

find_package (SynthEngineDemo CONFIG REQUIRED)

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
