# CMakeLists.txt
# XML Game Engine
# author: beefviper
# date: Dec 23, 2026
#
# A program windows-cpp wrote, built by its own CMakeLists.txt as a person would
# build it, and a check of what it does: check_<game>, from <game>.cpp here and the
# program's own <game>.cpp (and board.cpp). Configured by scripts/cmake/build_generated.cmake,
# never by the main build.
#
#     GAME      its name
#     WRITTEN   the folder it is in

cmake_minimum_required(VERSION 3.28)

project(check_${GAME} LANGUAGES CXX)

find_package(Catch2 3 QUIET)
if (NOT Catch2_FOUND)
	include(FetchContent)
	FetchContent_Declare(Catch2 GIT_REPOSITORY https://github.com/catchorg/Catch2.git GIT_TAG v3.7.1 EXCLUDE_FROM_ALL SYSTEM)
	FetchContent_MakeAvailable(Catch2)
endif()

add_subdirectory("${WRITTEN}" "${GAME}")
# imported targets are seen only where they are found
find_package(SFML 3 COMPONENTS Graphics QUIET)

# a board game has its rules in a file of their own
file(GLOB BOARD CONFIGURE_DEPENDS "${WRITTEN}/source/board.cpp")
add_executable(check_${GAME} ${GAME}.cpp "${WRITTEN}/source/${GAME}.cpp" ${BOARD})
target_compile_features(check_${GAME} PRIVATE cxx_std_20)
target_include_directories(check_${GAME} PRIVATE "${WRITTEN}/source")
target_link_libraries(check_${GAME} PRIVATE SFML::Graphics Catch2::Catch2WithMain)
if (WIN32)
	add_custom_command(TARGET check_${GAME} POST_BUILD
		COMMAND ${CMAKE_COMMAND} -E copy_if_different "$<TARGET_RUNTIME_DLLS:check_${GAME}>" "$<TARGET_FILE_DIR:check_${GAME}>"
		COMMAND_EXPAND_LISTS)
endif()

# played by the game's own tests, when build_generated.cmake wrote what they ask
set(PROGRAMS check_${GAME})
if (EXISTS "${CMAKE_BINARY_DIR}/played/tests/answers.cpp")
	add_executable(play_${GAME} "${CMAKE_BINARY_DIR}/played/tests/answers.cpp" ${BOARD} # which takes in ${GAME}.cpp itself)
	target_compile_features(play_${GAME} PRIVATE cxx_std_20)
	target_include_directories(play_${GAME} PRIVATE "${WRITTEN}/source" "${CMAKE_CURRENT_SOURCE_DIR}")
	target_link_libraries(play_${GAME} PRIVATE SFML::Graphics)
	add_dependencies(play_${GAME} check_${GAME}) # which brings the libraries beside it
	list(APPEND PROGRAMS play_${GAME})
endif()
# one place in every configuration, where build_generated.cmake looks for them
set_target_properties(${PROGRAMS} PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/checks$<0:>")
