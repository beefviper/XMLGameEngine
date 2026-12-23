# run_cmake.cmake
# XML Game Engine
# author: beefviper
# date: Dec 23, 2026
#
# For the scripts that configure and build another project as the main build is:
# with its generator, platform, toolchain and configuration (GENERATOR, PLATFORM,
# TOOLCHAIN, CONFIG). What the main build fetched (DEPS) is not fetched again.

function(run_configure source build)
	set(configure "${CMAKE_COMMAND}" -S "${source}" -B "${build}" -G "${GENERATOR}" "-DCMAKE_BUILD_TYPE=${CONFIG}" ${ARGN})
	if (PLATFORM)
		list(APPEND configure -A "${PLATFORM}")
	endif()
	if (TOOLCHAIN)
		list(APPEND configure "-DCMAKE_TOOLCHAIN_FILE=${TOOLCHAIN}")
	endif()
	foreach(library SFML Catch2 ogg vorbis flac freetype harfbuzz sheenbidi)
		string(TOLOWER "${library}" folder)
		string(TOUPPER "${library}" upper)
		if (DEPS AND EXISTS "${DEPS}/${folder}-src")
			list(APPEND configure "-DFETCHCONTENT_SOURCE_DIR_${upper}=${DEPS}/${folder}-src")
		endif()
	endforeach()
	execute_process(COMMAND ${configure} RESULT_VARIABLE result OUTPUT_VARIABLE said ERROR_VARIABLE said)
	if (NOT result EQUAL 0)
		message(FATAL_ERROR "${source} did not configure:\n${said}")
	endif()
endfunction()

# What the build said is left in build_said.
function(run_build build)
	execute_process(
		COMMAND "${CMAKE_COMMAND}" --build "${build}" --config "${CONFIG}" --parallel 4 ${ARGN}
		RESULT_VARIABLE result OUTPUT_VARIABLE said ERROR_VARIABLE said)
	if (NOT result EQUAL 0)
		message(FATAL_ERROR "${build} did not build:\n${said}")
	endif()
	set(build_said "${said}" PARENT_SCOPE)
endfunction()
