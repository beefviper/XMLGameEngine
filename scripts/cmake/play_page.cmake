# play_page.cmake
# XML Game Engine
# author: beefviper
# date: Dec 23, 2026

# Writes a game out as a page and plays it: one "web-js play" test (tests.cmake).
#   cmake -DXGECLI= -DNODE= -DGAME=<game.xml> -DCHECK=<game.js> -DOUTPUT=<folder> -P play_page.cmake

file(REMOVE_RECURSE "${OUTPUT}")
execute_process(COMMAND "${XGECLI}" "${GAME}" --generate web-js -o "${OUTPUT}" RESULT_VARIABLE failed)
if (failed)
	message(FATAL_ERROR "${GAME} was not written out")
endif()

get_filename_component(name "${GAME}" NAME_WE)
execute_process(COMMAND "${NODE}" "${CHECK}" "${OUTPUT}/${name}.html" RESULT_VARIABLE failed)
if (failed)
	message(FATAL_ERROR "the page does not play as ${GAME} says")
endif()
