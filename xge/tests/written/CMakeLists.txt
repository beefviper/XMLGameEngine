# CMakeLists.txt
# XML Game Engine
# author: beefviper
# date: Dec 23, 2026
#
# The programs windows-cpp wrote, each built by its own CMakeLists.txt as a
# person would build it, and a check of what each does: check_<game>, from
# <game>.cpp here and the program's own <game>.cpp. Configured by
# scripts/cmake/build_written.cmake, never by the main build.
#
#     WRITTEN   the folder the programs are in, one each
#     GAMES     their names, | between

cmake_minimum_required(VERSION 3.28)

project(written LANGUAGES CXX)

find_package(Catch2 3 QUIET)
if (NOT Catch2_FOUND)
	include(FetchContent)
	FetchContent_Declare(Catch2 GIT_REPOSITORY https://github.com/catchorg/Catch2.git GIT_TAG v3.7.1 EXCLUDE_FROM_ALL SYSTEM)
	FetchContent_MakeAvailable(Catch2)
endif()

# One SFML for them all, with sound: a game with none asks for SFML without it,
# and the first to ask would settle it for the rest.
find_package(SFML 3 COMPONENTS Graphics Audio QUIET)
if (NOT SFML_FOUND)
	include(FetchContent)
	set(SFML_BUILD_AUDIO ON CACHE BOOL "" FORCE)
	set(SFML_BUILD_NETWORK OFF CACHE BOOL "" FORCE)
	FetchContent_Declare(SFML GIT_REPOSITORY https://github.com/SFML/SFML.git GIT_TAG 3.1.0 EXCLUDE_FROM_ALL SYSTEM)
	FetchContent_MakeAvailable(SFML)
endif()

string(REPLACE "|" ";" games "${GAMES}")
foreach(game IN LISTS games)
	add_subdirectory("${WRITTEN}/${game}" "${game}")

	add_executable(check_${game} ${game}.cpp "${WRITTEN}/${game}/source/${game}.cpp")
	target_compile_features(check_${game} PRIVATE cxx_std_20)
	target_include_directories(check_${game} PRIVATE "${WRITTEN}/${game}/source")
	target_link_libraries(check_${game} PRIVATE SFML::Graphics Catch2::Catch2WithMain)
	if (WIN32)
		add_custom_command(TARGET check_${game} POST_BUILD
			COMMAND ${CMAKE_COMMAND} -E copy_if_different "$<TARGET_RUNTIME_DLLS:check_${game}>" "$<TARGET_FILE_DIR:check_${game}>"
			COMMAND_EXPAND_LISTS)
	endif()
	# one place in every configuration, where ctest looks for it
	set_target_properties(check_${game} PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/checks$<0:>")
endforeach()
