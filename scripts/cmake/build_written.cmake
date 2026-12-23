# build_written.cmake
# XML Game Engine
# author: beefviper
# date: Dec 23, 2026
#
# Writes games out with xgecli --generate windows-cpp and builds them, with
# their checks (xge/tests/written/): run by ctest --test-dir build/written
# (tests.cmake), never included. A game that will not write, a program that will
# not build and any warning fail it, with the lines that say so.
#
#     cmake -DGAMES=<files, | between> -DXGECLI=<xgecli> -DOUTPUT=<folder>
#           -DCHECKS=<xge/tests/written> -DBUILD=<folder> -DCONFIG=<config>
#           -DGENERATOR=<generator> [-DPLATFORM=<platform>] [-DTOOLCHAIN=<file>]
#           [-DDEPS=<build/_deps>] -P build_written.cmake

foreach(required GAMES XGECLI OUTPUT CHECKS BUILD CONFIG GENERATOR)
	if (NOT ${required})
		message(FATAL_ERROR "build_written.cmake needs -D${required}=")
	endif()
endforeach()

string(REPLACE "|" ";" game_files "${GAMES}")
get_filename_component(xgecli_dir "${XGECLI}" DIRECTORY)
set(names "")
foreach(file IN LISTS game_files)
	get_filename_component(name "${file}" NAME_WE)
	list(APPEND names "${name}")
	file(REMOVE_RECURSE "${OUTPUT}/${name}")
	execute_process(
		COMMAND "${XGECLI}" "${file}" --generate windows-cpp -o "${OUTPUT}/${name}"
		WORKING_DIRECTORY "${xgecli_dir}"
		RESULT_VARIABLE result OUTPUT_VARIABLE said ERROR_VARIABLE said)
	if (NOT result EQUAL 0)
		message(FATAL_ERROR "${name} was not written:\n${said}")
	endif()
endforeach()

string(REPLACE ";" "|" joined "${names}")
set(configure "${CMAKE_COMMAND}" -S "${CHECKS}" -B "${BUILD}" -G "${GENERATOR}"
	"-DCMAKE_BUILD_TYPE=${CONFIG}" "-DWRITTEN=${OUTPUT}" "-DGAMES=${joined}")
if (PLATFORM)
	list(APPEND configure -A "${PLATFORM}")
endif()
if (TOOLCHAIN)
	list(APPEND configure "-DCMAKE_TOOLCHAIN_FILE=${TOOLCHAIN}")
endif()
# A library the main build fetched is taken from its copy, not fetched again.
foreach(library SFML Catch2 ogg vorbis flac freetype harfbuzz sheenbidi)
	string(TOLOWER "${library}" folder)
	string(TOUPPER "${library}" upper)
	if (DEPS AND EXISTS "${DEPS}/${folder}-src")
		list(APPEND configure "-DFETCHCONTENT_SOURCE_DIR_${upper}=${DEPS}/${folder}-src")
	endif()
endforeach()
execute_process(COMMAND ${configure} RESULT_VARIABLE result OUTPUT_VARIABLE said ERROR_VARIABLE said)
if (NOT result EQUAL 0)
	message(FATAL_ERROR "the written games did not configure:\n${said}")
endif()

execute_process(
	COMMAND "${CMAKE_COMMAND}" --build "${BUILD}" --config "${CONFIG}" --parallel 4
	RESULT_VARIABLE result OUTPUT_VARIABLE said ERROR_VARIABLE said)
file(WRITE "${OUTPUT}/build.log" "${said}")
if (NOT result EQUAL 0)
	message(FATAL_ERROR "the written games did not build (${OUTPUT}/build.log):\n${said}")
endif()

string(REGEX MATCHALL "[^\n]*(warning C[0-9]+|warning:)[^\n]*" warnings "${said}")
if (warnings)
	list(REMOVE_DUPLICATES warnings)
	list(JOIN warnings "\n" lines)
	message(FATAL_ERROR "the written games built with warnings:\n${lines}")
endif()
message(STATUS "written and built without a warning: ${names}")
