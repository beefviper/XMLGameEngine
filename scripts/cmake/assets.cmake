# assets.cmake
# XML Game Engine
# author: beefviper
# date: Feb 6, 2026

add_dependencies(xgelib xgedata)

# The games are copied into output/<config> (output.cmake), next to the
# programs, in the same folders as in the repository: games/descriptions/ and
# games/assets/, and the schema, games/xgedef.xsd, which
# a game names as ../xgedef.xsd (the engine also looks for it by its file name
# in the folders above a game when it is not there: findSchema, engine/folder.h).
# Each file is its own copy step, so a build copies only the files that
# changed. The engine's own files are not copied: --generate takes them from
# xge/lib/ in the repository (xge_link_xslt, targets.cmake).
set(data_xsd
	"games/xgedef.xsd"
	"games/xgedump.xsd"
	"games/xgetests.xsd")

# Whatever is in these folders: a new game is its file, its tests and what it
# shows and plays, and nothing more has to name it.
file(GLOB data_xml RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}" CONFIGURE_DEPENDS "games/descriptions/*.xml")
file(GLOB data_tests RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}" CONFIGURE_DEPENDS "games/tests/*.xml")
file(GLOB_RECURSE data_assets RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}" CONFIGURE_DEPENDS "games/assets/*")
file(GLOB_RECURSE data_generators RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}" CONFIGURE_DEPENDS "games/generators/*.xsl")

set(data_outputs "")
foreach(item IN LISTS data_xsd data_xml data_tests data_assets data_generators)
	message(STATUS ${item})
	add_custom_command(
		OUTPUT "${XGE_OUTPUT_DIR}/${item}"
		COMMAND ${CMAKE_COMMAND} -E copy "${CMAKE_CURRENT_SOURCE_DIR}/${item}" "${XGE_OUTPUT_DIR}/${item}"
		DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/${item}")
	list(APPEND data_outputs "${XGE_OUTPUT_DIR}/${item}")
endforeach()

add_custom_target(xgedata ALL
	DEPENDS ${data_outputs}
	SOURCES	${data_xsd} ${data_xml} ${data_tests} ${data_assets} ${data_generators})

function(add_data_source_group group_name)
	source_group("${group_name}" FILES ${ARGN})
endfunction()

add_data_source_group("XSD Files" ${data_xsd})
add_data_source_group("XML Files" ${data_xml})
add_data_source_group("Test Files" ${data_tests})
add_data_source_group("Asset Files" ${data_assets})
add_data_source_group("Generator Files" ${data_generators})
