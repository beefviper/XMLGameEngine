# build_libraries.cmake
# XML Game Engine
# author: beefviper
# date: Dec 23, 2026
#
# Builds what the games windows-cpp writes and their checks are linked to, once
# for all of them: SFML, LunaSVG and Catch2, those of them that the main build fetched,
# installed into LIBRARIES. One that is on the machine is found there by each
# game. The first test of ctest --test-dir build/generated (tests.cmake).
#
#     cmake -DLIBRARIES=<folder> -DCONFIG=<config> -DGENERATOR=<generator>
#           [-DPLATFORM=<platform>] [-DTOOLCHAIN=<file>] [-DDEPS=<build/_deps>]
#           -P build_libraries.cmake

include("${CMAKE_CURRENT_LIST_DIR}/run_cmake.cmake")

foreach(library SFML lunasvg Catch2)
	string(TOLOWER "${library}" folder)
	if (NOT EXISTS "${DEPS}/${folder}-src/CMakeLists.txt")
		continue()
	endif()
	set(build "${LIBRARIES}/build/${folder}")
	# SFML as DLLs, which carry what it is built on; the others have none on Windows
	string(COMPARE EQUAL "${library}" SFML shared)
	run_configure("${DEPS}/${folder}-src" "${build}"
		"-DCMAKE_INSTALL_PREFIX=${LIBRARIES}" "-DBUILD_SHARED_LIBS=${shared}"
		-DSFML_BUILD_NETWORK=OFF -DCATCH_INSTALL_DOCS=OFF -DCATCH_INSTALL_EXTRAS=OFF
		-DLUNASVG_BUILD_EXAMPLES=OFF -DPLUTOVG_BUILD_EXAMPLES=OFF)
	run_build("${build}" --target install)
endforeach()
