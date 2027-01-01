# build_generated.cmake
# XML Game Engine
# author: beefviper
# date: Dec 23, 2026
#
# Writes one game out with xgecli --generate and checks it: a test of
# ctest --test-dir build/generated (tests.cmake), never included. A game that will
# not write, a program that will not build, any warning and any check that does not
# hold fail it, with the lines that say so. A test of the game's own that does not
# hold leaves its logs and picture where xgetest's do, under GENERATE, until the next time.
#
#     cmake -DGENERATE=<windows-cpp | web-js> -DGAME=<game.xml> -DXGECLI=<xgecli>
#           -DOUTPUT=<folder> -DCHECKS=<xge/tests/written>
#           [-DNODE=<node>]                                       for web-js
#           [-DMETHODS=<--search astar>]                          asked for in place of the game's
#           [-DPLAYED=ON]                                         its own tests played in it too
#           -DLIBRARIES=<folder> and as build_libraries.cmake     for windows-cpp
#           -P build_generated.cmake

include("${CMAKE_CURRENT_LIST_DIR}/run_cmake.cmake")

get_filename_component(name "${GAME}" NAME_WE)
separate_arguments(methods UNIX_COMMAND "${METHODS}")
get_filename_component(xgecli_dir "${XGECLI}" DIRECTORY)
file(REMOVE_RECURSE "${OUTPUT}")
execute_process(
	COMMAND "${XGECLI}" "${GAME}" --generate ${GENERATE} ${methods} -o "${OUTPUT}"
	WORKING_DIRECTORY "${xgecli_dir}"
	RESULT_VARIABLE result OUTPUT_VARIABLE said ERROR_VARIABLE said)
if (NOT result EQUAL 0)
	message(FATAL_ERROR "${name} was not written:\n${said}")
endif()

if (GENERATE STREQUAL "web-js")
	if (NOT NODE)
		message(STATUS "${name} is written, and not checked: there is no Node.js here")
		return()
	endif()
	if (PLAYED)
		execute_process(
			COMMAND "${XGECLI}" "${GAME}" --generate ${GENERATE} ${methods} --answers -o "${OUTPUT}"
			WORKING_DIRECTORY "${xgecli_dir}"
			COMMAND_ERROR_IS_FATAL ANY OUTPUT_QUIET)
		set(player "\"${NODE}\" \"${CHECKS}/player.js\" \"${OUTPUT}/${name}.html\" \"${OUTPUT}/tests/answers.js\"")
	endif()
	if (EXISTS "${CHECKS}/${name}.js")
		set(check "${NODE}" "${CHECKS}/${name}.js" "${OUTPUT}/${name}.html")
	endif()
else()
	set(build "${OUTPUT}/build")
	if (PLAYED)
		execute_process(
			COMMAND "${XGECLI}" "${GAME}" --generate ${GENERATE} ${methods} --answers -o "${build}/played"
			WORKING_DIRECTORY "${xgecli_dir}"
			COMMAND_ERROR_IS_FATAL ANY OUTPUT_QUIET)
	endif()
	run_configure("${CHECKS}" "${build}" "-DGAME=${name}" "-DWRITTEN=${OUTPUT}" "-DCMAKE_PREFIX_PATH=${LIBRARIES}")
	run_build("${build}")
	string(REGEX MATCHALL "[^\n]*(warning C[0-9]+|warning:)[^\n]*" warnings "${build_said}")
	if (warnings)
		list(REMOVE_DUPLICATES warnings)
		list(JOIN warnings "\n" lines)
		message(FATAL_ERROR "${name} built with warnings:\n${lines}")
	endif()
	set(player "\"${build}/checks/play_${name}\"")
	if (EXISTS "${CHECKS}/${name}.cpp")
		set(check "${build}/checks/check_${name}")
	endif()
endif()

# A check of its own is something more; most games need none. It is written to the
# frame, so it holds for the methods the game itself names.
if (check AND NOT METHODS)
	execute_process(COMMAND ${check} RESULT_VARIABLE result)
	if (NOT result EQUAL 0)
		message(FATAL_ERROR "${name} does not play as its file says")
	endif()
endif()

if (PLAYED)
	set(evidence "/tmp")
	foreach(temporary TMPDIR TMP TEMP)
		if (NOT "$ENV{${temporary}}" STREQUAL "")
			file(TO_CMAKE_PATH "$ENV{${temporary}}" evidence)
			break()
		endif()
	endforeach()
	string(APPEND evidence "/xge-failed-tests/${GENERATE}")
	execute_process(
		COMMAND "${XGECLI}" "${GAME}" --test --by "${player}" --evidence "${evidence}"
		WORKING_DIRECTORY "${xgecli_dir}"
		RESULT_VARIABLE result OUTPUT_VARIABLE said ERROR_VARIABLE said)
	if (NOT result EQUAL 0)
		message(FATAL_ERROR "${name} does not hold its own tests:\n${said}")
	endif()
endif()

file(REMOVE_RECURSE "${OUTPUT}/tests")
# The program stays, in OUTPUT/output; the folder it was built in is large.
if (build)
	file(REMOVE_RECURSE "${build}")
endif()
message(STATUS "${name} is in ${OUTPUT}")
