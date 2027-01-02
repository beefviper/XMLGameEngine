# CMakeLists.txt
# XML Game Engine
# author: beefviper
# date: Dec 23, 2026
#
# A program windows-cpp wrote, built by its own CMakeLists.txt as a person would
# build it, and what checks it: play_<game>, which the game's own tests play, and
# check_<game>, from <game>.cpp here where there is one, both with the program's own
# <game>.cpp (and board.cpp, bodies.cpp, entry.cpp, pages.cpp, particles.cpp or views.cpp). Configured by scripts/cmake/build_generated.cmake,
# never by the main build.
#
#     GAME      its name
#     WRITTEN   the folder it is in

cmake_minimum_required(VERSION 3.28)

project(check_${GAME} LANGUAGES CXX)

add_subdirectory("${WRITTEN}" "${GAME}")
# imported targets are seen only where they are found
find_package(SFML 3 COMPONENTS Graphics QUIET)

# a board game has its rules in a file of their own
file(GLOB BOARD CONFIGURE_DEPENDS "${WRITTEN}/source/board.cpp" "${WRITTEN}/source/bodies.cpp" "${WRITTEN}/source/entry.cpp" "${WRITTEN}/source/pages.cpp" "${WRITTEN}/source/particles.cpp" "${WRITTEN}/source/views.cpp")
function(xge_check NAME)
	add_executable(${NAME} ${ARGN} ${BOARD})
	target_compile_features(${NAME} PRIVATE cxx_std_20)
	target_include_directories(${NAME} PRIVATE "${WRITTEN}/source" "${CMAKE_CURRENT_SOURCE_DIR}")
	target_link_libraries(${NAME} PRIVATE SFML::Graphics)
	if (WIN32)
		add_custom_command(TARGET ${NAME} POST_BUILD
			COMMAND ${CMAKE_COMMAND} -E copy_if_different "$<TARGET_RUNTIME_DLLS:${NAME}>" "$<TARGET_FILE_DIR:${NAME}>"
			COMMAND_EXPAND_LISTS)
	elseif (NOT APPLE)
		# the graphics library is to find SFML's others where this finds it
		target_link_options(${NAME} PRIVATE -Wl,--disable-new-dtags)
	endif()
	# one place in every configuration, where build_generated.cmake looks for them
	set_target_properties(${NAME} PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/checks$<0:>")
endfunction()

if (EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${GAME}.cpp")
	find_package(Catch2 3 QUIET)
	if (NOT Catch2_FOUND)
		include(FetchContent)
		FetchContent_Declare(Catch2 GIT_REPOSITORY https://github.com/catchorg/Catch2.git GIT_TAG v3.7.1 EXCLUDE_FROM_ALL SYSTEM)
		FetchContent_MakeAvailable(Catch2)
	endif()
	xge_check(check_${GAME} ${GAME}.cpp "${WRITTEN}/source/${GAME}.cpp")
	target_link_libraries(check_${GAME} PRIVATE Catch2::Catch2WithMain)
endif()

# Played by the game's own tests, when build_generated.cmake wrote what they ask;
# answers.cpp takes in ${GAME}.cpp itself.
if (EXISTS "${CMAKE_BINARY_DIR}/played/tests/answers.cpp")
	xge_check(play_${GAME} "${CMAKE_BINARY_DIR}/played/tests/answers.cpp")
	if (TARGET check_${GAME})
		add_dependencies(play_${GAME} check_${GAME}) # not both at the libraries at once
	endif()
endif()
