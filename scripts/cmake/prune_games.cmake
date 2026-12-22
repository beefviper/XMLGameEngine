# prune_games.cmake
# XML Game Engine
# author: beefviper
# date: Dec 22, 2026

# Run by the xgedata target (assets.cmake) after the games are copied:
#   cmake -DFOLDER=<output games/descriptions> -DKEEP=<file of names> -P prune_games.cmake
# Deletes every game in FOLDER that the repository no longer has, so a game
# removed or renamed does not linger beside the programs, where xgecli --check
# and the tests that walk every game would still find it.

cmake_minimum_required(VERSION 3.28)

file(STRINGS "${KEEP}" kept)
file(GLOB copied LIST_DIRECTORIES false "${FOLDER}/*.xml")
foreach(path IN LISTS copied)
	get_filename_component(name "${path}" NAME)
	if(NOT name IN_LIST kept)
		message(STATUS "Removing ${name}: not in games/descriptions")
		file(REMOVE "${path}")
	endif()
endforeach()
