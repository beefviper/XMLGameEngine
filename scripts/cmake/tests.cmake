# tests.cmake
# XML Game Engine
# author: beefviper
# date: Sept 28, 2026
#
# Only included (from the top-level CMakeLists.txt) when BUILD_TESTING is ON
# - an ordinary build of the game doesn't need Catch2 or a second executable.

if (NOT FORCE_LOCAL_CATCH2)
	find_package(Catch2 3 QUIET)
endif()

if (Catch2_FOUND)
	message(STATUS "Catch2 found: ${Catch2_DIR}")
else()
	message(STATUS "Catch2 not found, using FetchContent to download and build it locally.")

	FetchContent_Declare(Catch2
		GIT_REPOSITORY https://github.com/catchorg/Catch2.git
		GIT_TAG v3.7.1
		EXCLUDE_FROM_ALL
		SYSTEM)

	FetchContent_MakeAvailable(Catch2)

	# Only shipped alongside an installed/vcpkg Catch2's own CMake package;
	# fetching it from source doesn't add this to CMAKE_MODULE_PATH for us,
	# and catch_discover_tests() below lives in it (Catch.cmake).
	list(APPEND CMAKE_MODULE_PATH "${catch2_SOURCE_DIR}/extras")
endif()

# The tests play the same games through every backend and compare them, so they
# need every backend built: options.cmake turns them all on for BUILD_TESTING.
if (NOT XGE_ALL_BACKENDS)
	message(FATAL_ERROR "The test suite needs every backend: leave XGE_ALL_BACKENDS on (BUILD_TESTING turns it on).")
endif()

# The tests are in folders: helpers/ (what the others share), engine/ (the
# language and the engine, a file per area), games/ (a file per game, played
# frame by frame) and long/ (hidden: [.long]).
#
# The slowest tests' files come first (the XML libraries loading every game,
# then Crumbs, sound, Scaffold and Robot Halls), so a ctest run with no timings
# from before starts them first.
#
# A second executable: the test files plus the engine library itself (the
# xgelib target), so tests call into the real game/command.cpp/game.cpp
# etc., not a hand-copied reimplementation of them. The library brings the
# include directory and every third-party library it needs along with it.
add_executable(xgetest
	"xge/tests/helpers/test_main.cpp"
	"xge/tests/engine/test_xml_libraries.cpp"
	"xge/tests/engine/test_names.cpp"
	"xge/tests/engine/test_vocabulary.cpp"
	"xge/tests/engine/test_guide.cpp"
	"xge/tests/engine/test_schema_checker.cpp"
	"xge/tests/engine/test_schema_guide.cpp"
	"xge/tests/engine/test_xml_text.cpp"
	"xge/tests/engine/test_command_values.cpp"
	"xge/tests/engine/test_sound.cpp"
	"xge/tests/engine/test_command_parsing.cpp"
	"xge/tests/engine/test_object_variables.cpp"
	"xge/tests/engine/test_conditions.cpp"
	"xge/tests/engine/test_win_condition.cpp"
	"xge/tests/engine/test_collision_geometry.cpp"
	"xge/tests/engine/test_swept_collision.cpp"
	"xge/tests/engine/test_input_resolution.cpp"
	"xge/tests/engine/test_stick.cpp"
	"xge/tests/engine/test_collision_rules.cpp"
	"xge/tests/engine/test_lockstep_bounce.cpp"
	"xge/tests/engine/test_size_expressions.cpp"
	"xge/tests/engine/test_engine_input.cpp"
	"xge/tests/engine/test_controls.cpp"
	"xge/tests/engine/test_new_verbs.cpp"
	"xge/tests/engine/test_deflect.cpp"
	"xge/tests/engine/test_xml_format.cpp"
	"xge/tests/engine/test_step_lengths.cpp"
	"xge/tests/engine/test_formulas.cpp"
	"xge/tests/engine/test_calc.cpp"
	"xge/tests/engine/test_backends.cpp"
	"xge/tests/engine/test_group.cpp"
	"xge/tests/games/test_tumblers.cpp"
	"xge/tests/engine/test_cells.cpp"
	"xge/tests/engine/test_puzzles.cpp"
	"xge/tests/engine/test_lines_and_pixels.cpp"
	"xge/tests/engine/test_bitmap_sprites.cpp"
	"xge/tests/engine/test_svg_sprites.cpp"
	"xge/tests/engine/test_headings.cpp"
	"xge/tests/engine/test_builtin_font.cpp"
	"xge/tests/engine/test_drawn_text.cpp"
	"xge/tests/engine/test_picture_scale.cpp"
	"xge/tests/engine/test_gameplay_verbs.cpp"
	"xge/tests/engine/test_pieces.cpp"
	"xge/tests/engine/test_scenes.cpp"
	"xge/tests/engine/test_text.cpp"
	"xge/tests/engine/test_pictures.cpp"
	"xge/tests/engine/test_resources.cpp"
	"xge/tests/engine/test_store.cpp"
	"xge/tests/engine/test_cli.cpp"
	"xge/tests/engine/test_game_tests.cpp"
	"xge/tests/engine/test_report.cpp"
	"xge/tests/engine/test_data_folder.cpp"
	"xge/tests/engine/test_packages.cpp"
	"xge/tests/engine/test_generate.cpp"
	"xge/tests/engine/test_web_js.cpp"
	"xge/tests/engine/test_windows_cpp.cpp"
	"xge/tests/engine/test_paths.cpp"
	"xge/tests/engine/test_demos.cpp"
	"xge/tests/engine/test_places.cpp"
	"xge/tests/engine/test_verbs.cpp"
	"xge/tests/engine/test_knock.cpp"
	"xge/tests/engine/test_slopes_and_keys.cpp"
	"xge/tests/engine/test_flippers.cpp"
	"xge/tests/games/test_foxfold.cpp"
	"xge/tests/games/test_computers.cpp"
	"xge/tests/games/test_ahead.cpp"
	"xge/tests/engine/test_cards.cpp"
	"xge/tests/engine/test_live.cpp"
	"xge/tests/engine/test_steering.cpp"
	"xge/tests/engine/test_hitbox.cpp"
	"xge/tests/engine/test_maps.cpp"
	"xge/tests/engine/test_thinking.cpp"
	"xge/tests/engine/test_refused.cpp"
	"xge/tests/engine/test_holes.cpp"
	"xge/tests/engine/test_altitude.cpp"
	"xge/tests/engine/test_dark.cpp"
	"xge/tests/engine/test_computer.cpp"
	"xge/tests/engine/test_spawn.cpp"
	"xge/tests/engine/test_poses.cpp"
	"xge/cli/source/cli.cpp"
	"xge/cli/source/generate.cpp"
	"xge/cli/source/demos.cpp"
	"xge/cli/source/report.cpp"
	"xge/cli/source/allocations.cpp"
	"xge/tests/long/test_random_keys.cpp"
	"xge/tests/long/test_demo_drift.cpp"
	"xge/tests/long/test_damaged.cpp"
	"xge/tests/long/test_speed.cpp"
	"xge/tests/long/test_allocations.cpp"
	"xge/tests/long/test_size.cpp"
	"xge/tests/long/test_pace.cpp"
	"xge/tests/long/test_whole_games.cpp"
)

# cli.cpp, generate.cpp, demos.cpp, report.cpp and allocations.cpp are xgecli's own code, compiled in again here so
# test_cli.cpp and test_generate.cpp can call it; the library does not contain
# it (see executables.cmake).
target_include_directories(xgetest PRIVATE xge/cli/include xge/tests xge/tests/helpers)

target_compile_features(xgetest PRIVATE cxx_std_20)

# The same warnings as the library (platform.cmake), /bigobj included.
xge_warnings(xgetest)

target_link_libraries(xgetest PRIVATE xgelib Catch2::Catch2WithMain)

# test_generate.cpp runs --generate, which needs libxslt.
xge_link_xslt(xgetest)

# games/ (the games, their assets and the generators) and the schema end up
# next to the test binary, in output/<config> (same as they do for the
# programs - see output.cmake and assets.cmake), because several tests load
# the shipped games; the tests run
# in games/ there, as xgecli and xgegui do (test_main.cpp makes sure of it when
# xgetest is started from anywhere else).
add_dependencies(xgetest xgedata)

# In output/<config>, with its DLLs in libraries/ (output.cmake). Before
# catch_discover_tests(), which runs the program after it is built.
xge_place_program(xgetest)

include(CTest)
include(Catch)
catch_discover_tests(xgetest
	TEST_SPEC "~[own]"
	WORKING_DIRECTORY "$<TARGET_FILE_DIR:xgetest>/games")

# The games' own tests (games/tests/), a test per game: once as xgecli
# --test plays them, and in the long tests on other steps and seeds.
set(own_tests_long "")
foreach(tests_file IN LISTS data_tests)
	get_filename_component(game "${tests_file}" NAME_WE)
	add_test(NAME "${game}.xml: the game's own tests"
		COMMAND xgetest "[own]" -c "${game}"
		WORKING_DIRECTORY "$<TARGET_FILE_DIR:xgetest>/games")
	string(APPEND own_tests_long
		"  add_test(\"own tests: ${game}\" \"$<TARGET_FILE:xgetest>\" \"[long][ownsteps]\" -c \"${game}\")\n"
		"  set_tests_properties(\"own tests: ${game}\" PROPERTIES WORKING_DIRECTORY \"$<TARGET_FILE_DIR:xgetest>/games\")\n")
endforeach()

# A test program kept out of the ordinary ctest, given to ctest in a folder
# of its own, build/<folder>, so its cases are counted and timed as
# xgetest's are and run side by side:
#
#     ctest --test-dir build/<folder> -C Debug -j 16 --output-on-failure
#
# Every case is a test (catch_discover_tests, after the program is built;
# with SPEC, only the cases it picks, as "[long]" picks the hidden long ones;
# the per-game and serial tests are picked within it too, since xgetest has
# other cases tagged [keys] or [speed]),
# but those tagged in EACH_GAME, which take a section per game: each game is
# a test of its own, "<tag>: <game>", over the games in GAMES. Those tagged
# in SERIAL are a test per tag, run with nothing beside them (they time the
# engine against the clock). Those tagged in WHOLE are a test per tag.
#
# With BUILD_FIRST, a first test builds the program (and xgecli), and every
# other test waits for it, so the folder needs no build beforehand. Catch
# cannot find cases in a program not built yet when ctest starts, so every
# case is named in EACH_GAME, SERIAL or WHOLE. LINES are more
# tests, written as they are into the folder's test file (with BUILD_FIRST,
# each says FIXTURES_REQUIRED <target> itself). NAMED gives a tag's tests
# another name than the tag's, as tag/name pairs.
# The name a tag's tests go by in ctest: its NAMED name, or the tag.
macro(xge_ctest_name tag out)
	list(FIND arg_NAMED "${tag}" named_at)
	if (named_at EQUAL -1)
		set(${out} "${tag}")
	else()
		math(EXPR named_at "${named_at} + 1")
		list(GET arg_NAMED ${named_at} ${out})
	endif()
endmacro()

function(xge_ctest_folder target folder)
	cmake_parse_arguments(arg "BUILD_FIRST" "SPEC" "EACH_GAME;GAMES;SERIAL;WHOLE;LINES;NAMED" ${ARGN})
	set(folder_dir "${CMAKE_BINARY_DIR}/${folder}")
	set(program "$<TARGET_FILE:${target}>")
	set(games_dir "${XGE_OUTPUT_DIR}/games")

	if (arg_BUILD_FIRST)
		string(CONCAT lines
			"add_test(\"build ${target}\" \"${CMAKE_COMMAND}\" --build \"${CMAKE_BINARY_DIR}\" --config \"$<CONFIG>\" --target xgecli ${target})\n"
			"set_tests_properties(\"build ${target}\" PROPERTIES FIXTURES_SETUP ${target})\n")
		set(after_build " FIXTURES_REQUIRED ${target}")
		set(end "")
	else()
		set(lines "if(EXISTS \"${program}\")\n")
		set(after_build "")
		set(end "endif()\n")
	endif()
	foreach(tag IN LISTS arg_EACH_GAME)
		xge_ctest_name(${tag} name)
		foreach(game IN LISTS arg_GAMES)
			string(APPEND lines
				"  add_test(\"${name}: ${game}\" \"${program}\" \"${arg_SPEC}[${tag}]\" -c \"${game}\")\n"
				"  set_tests_properties(\"${name}: ${game}\" PROPERTIES WORKING_DIRECTORY \"${games_dir}\"${after_build})\n")
		endforeach()
	endforeach()
	foreach(tag IN LISTS arg_SERIAL)
		string(APPEND lines
			"  add_test(\"${tag}\" \"${program}\" \"${arg_SPEC}[${tag}]\")\n"
			"  set_tests_properties(\"${tag}\" PROPERTIES WORKING_DIRECTORY \"${games_dir}\" RUN_SERIAL ON${after_build})\n")
	endforeach()
	foreach(tag IN LISTS arg_WHOLE)
		xge_ctest_name(${tag} name)
		string(APPEND lines
			"  add_test(\"${name}\" \"${program}\" \"${arg_SPEC}[${tag}]\")\n"
			"  set_tests_properties(\"${name}\" PROPERTIES WORKING_DIRECTORY \"${games_dir}\"${after_build})\n")
	endforeach()
	string(APPEND lines ${arg_LINES} "${end}")

	get_property(multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
	if (multi_config)
		file(GENERATE OUTPUT "${folder_dir}/each-$<CONFIG>.cmake" CONTENT "${lines}")
		set(each_file "${folder_dir}/each-\${CTEST_CONFIGURATION_TYPE}.cmake")
	else()
		file(GENERATE OUTPUT "${folder_dir}/each.cmake" CONTENT "${lines}")
		set(each_file "${folder_dir}/each.cmake")
	endif()

	set(testfile "include(\"${each_file}\" OPTIONAL)\n")
	if (arg_BUILD_FIRST)
		file(WRITE "${folder_dir}/CTestTestfile.cmake" "${testfile}")
		return()
	endif()

	# The cases left, found by Catch; its file is taken back out of this
	# folder's tests, so the ordinary ctest does not run them.
	set(spec "${arg_SPEC}")
	foreach(tag IN LISTS arg_EACH_GAME arg_SERIAL arg_WHOLE)
		string(APPEND spec "~[${tag}]")
	endforeach()
	get_property(before DIRECTORY PROPERTY TEST_INCLUDE_FILES)
	catch_discover_tests(${target}
		TEST_SPEC "${spec}"
		WORKING_DIRECTORY "${games_dir}")
	get_property(after DIRECTORY PROPERTY TEST_INCLUDE_FILES)
	set(discovered "${after}")
	if (before)
		list(REMOVE_ITEM discovered ${before})
	endif()
	set_property(DIRECTORY PROPERTY TEST_INCLUDE_FILES "${before}")

	foreach(file IN LISTS discovered)
		string(APPEND testfile "include(\"${file}\" OPTIONAL)\n")
	endforeach()
	file(WRITE "${folder_dir}/CTestTestfile.cmake" "${testfile}")
endfunction()

# The long tests (xge/tests/long/) are in xgetest, hidden ([.long]), so an
# ordinary run skips them: every game with random keys for a long while,
# every game damaged many ways, load and frame times, pace by the clock.
# ctest --test-dir build/long -C <config> runs them, a test per game for the
# random keys, the damaged files and the games' own tests on other steps.
set(shipped_games "")
foreach(game_file IN LISTS data_xml)
	get_filename_component(game "${game_file}" NAME_WE)
	list(APPEND shipped_games "${game}")
endforeach()
xge_ctest_folder(xgetest long
	SPEC "[long]~[ownsteps]"
	EACH_GAME keys damaged demos
	GAMES ${shipped_games}
	SERIAL speed pace
	LINES ${own_tests_long})

# Games written out by --generate, each a test: written into
# output/<config>/generated/<generator>/<game>/, where it can be opened and
# played, and checked for what it does by the game's file in xge/tests/written/.
# windows-cpp's are built, each as a program of its own (<game>.cpp checks it);
# web-js's pages are played in Node.js where there is one (<game>.js).
#
#     ctest --test-dir build/generated -C <config> -R "^windows-cpp" -j16
#     ctest --test-dir build/generated -C <config> -R "^web-js" -j16
#
# A game that a generator can write gets a line in its list.
set(windows_cpp_games
	games/descriptions/backgammon
	games/descriptions/baseline
	games/descriptions/beaddrop
	games/descriptions/belfry
	games/descriptions/blackjack
	games/descriptions/brickbat
	games/descriptions/burrow
	games/descriptions/cannonhill
	games/descriptions/capsules
	games/descriptions/cellarpests
	games/descriptions/checkers
	games/descriptions/cometrun
	games/descriptions/coralkeep
	games/descriptions/cornerhop
	games/descriptions/crates
	games/descriptions/crazyeights
	games/descriptions/crosswise
	games/descriptions/crownfall
	games/descriptions/crumbs
	games/descriptions/cubehop
	games/descriptions/cueball
	games/descriptions/darkmanor
	games/descriptions/dockside
	games/descriptions/dotsandboxes
	games/descriptions/doubles
	games/descriptions/embers
	games/descriptions/fenceline
	games/descriptions/fivedice
	games/descriptions/flaklanes
	games/descriptions/fourinarow
	games/descriptions/foxfold
	games/descriptions/gin
	games/descriptions/hailword
	games/descriptions/hearts
	games/descriptions/hedgehop
	games/descriptions/hivebreaker
	games/descriptions/holdem
	games/descriptions/homefold
	games/descriptions/junkstorm
	games/descriptions/klondike
	games/descriptions/lilyrun
	games/descriptions/millward
	games/descriptions/minefield
	games/descriptions/mossworm
	games/descriptions/mowline
	games/descriptions/nightwings
	games/descriptions/pinball
	games/descriptions/prismfall
	games/descriptions/prismfall2
	games/descriptions/puttpark
	games/descriptions/pyramid
	games/descriptions/quadfall
	games/descriptions/ravine
	games/descriptions/reversi
	games/descriptions/robothalls
	games/descriptions/rockfall
	games/descriptions/sapper
	games/descriptions/scaffold
	games/descriptions/shortorder
	games/descriptions/skyshield
	games/descriptions/snake
	games/descriptions/snowhouse
	games/descriptions/spades
	games/descriptions/sparring
	games/descriptions/speedway
	games/descriptions/starleap
	games/descriptions/subhunt
	games/descriptions/sunwell
	games/descriptions/swarmdive
	games/descriptions/tankduel
	games/descriptions/threekeys
	games/descriptions/tictactoe
	games/descriptions/tinrow
	games/descriptions/touchdown
	games/descriptions/tumblers
	games/descriptions/vinerun
	games/descriptions/voiddrift
	games/descriptions/volley
	games/descriptions/volley_min
	games/descriptions/wicket
	xge/tests/written/bubbles
	xge/tests/written/cells
	xge/tests/written/crossways
	xge/tests/written/drift
	xge/tests/written/geese
	xge/tests/written/hose
	xge/tests/written/hounds
	xge/tests/written/jingles
	xge/tests/written/kettles
	xge/tests/written/marbles
	xge/tests/written/marmots
	xge/tests/written/owls
	xge/tests/written/parcels
	xge/tests/written/rearranged
	xge/tests/written/screens
	xge/tests/written/skiff
	xge/tests/written/tiers)

set(web_js_games
	games/descriptions/backgammon
	games/descriptions/baseline
	games/descriptions/beaddrop
	games/descriptions/belfry
	games/descriptions/blackjack
	games/descriptions/brickbat
	games/descriptions/burrow
	games/descriptions/cannonhill
	games/descriptions/capsules
	games/descriptions/cellarpests
	games/descriptions/checkers
	games/descriptions/cometrun
	games/descriptions/coralkeep
	games/descriptions/cornerhop
	games/descriptions/crates
	games/descriptions/crazyeights
	games/descriptions/crosswise
	games/descriptions/crownfall
	games/descriptions/crumbs
	games/descriptions/cubehop
	games/descriptions/cueball
	games/descriptions/darkmanor
	games/descriptions/dockside
	games/descriptions/dotsandboxes
	games/descriptions/doubles
	games/descriptions/embers
	games/descriptions/fenceline
	games/descriptions/fivedice
	games/descriptions/flaklanes
	games/descriptions/fourinarow
	games/descriptions/foxfold
	games/descriptions/gin
	games/descriptions/hailword
	games/descriptions/hearts
	games/descriptions/hedgehop
	games/descriptions/hivebreaker
	games/descriptions/holdem
	games/descriptions/homefold
	games/descriptions/junkstorm
	games/descriptions/klondike
	games/descriptions/lilyrun
	games/descriptions/millward
	games/descriptions/minefield
	games/descriptions/mossworm
	games/descriptions/mowline
	games/descriptions/nightwings
	games/descriptions/pinball
	games/descriptions/prismfall
	games/descriptions/prismfall2
	games/descriptions/puttpark
	games/descriptions/pyramid
	games/descriptions/quadfall
	games/descriptions/ravine
	games/descriptions/reversi
	games/descriptions/robothalls
	games/descriptions/rockfall
	games/descriptions/sapper
	games/descriptions/scaffold
	games/descriptions/shortorder
	games/descriptions/skyshield
	games/descriptions/snake
	games/descriptions/snowhouse
	games/descriptions/spades
	games/descriptions/sparring
	games/descriptions/speedway
	games/descriptions/starleap
	games/descriptions/subhunt
	games/descriptions/sunwell
	games/descriptions/swarmdive
	games/descriptions/tankduel
	games/descriptions/threekeys
	games/descriptions/tictactoe
	games/descriptions/tinrow
	games/descriptions/touchdown
	games/descriptions/tumblers
	games/descriptions/vinerun
	games/descriptions/voiddrift
	games/descriptions/volley
	games/descriptions/volley_min
	games/descriptions/wicket
	xge/tests/written/bubbles
	xge/tests/written/cells
	xge/tests/written/crossways
	xge/tests/written/drift
	xge/tests/written/geese
	xge/tests/written/hose
	xge/tests/written/hounds
	xge/tests/written/jingles
	xge/tests/written/kettles
	xge/tests/written/marbles
	xge/tests/written/marmots
	xge/tests/written/owls
	xge/tests/written/parcels
	xge/tests/written/rearranged
	xge/tests/written/screens
	xge/tests/written/skiff
	xge/tests/written/tiers)

# Those of windows-cpp's that hold every one of the game's own tests (games/tests/),
# played in them too: docs/reference/tests.md, "Played by another program".
set(played_by_tests
	cometrun
	dockside
	lilyrun
	sparring
	sunwell
	volley)

find_program(XGE_NODE node DOC "Node.js, which plays the pages web-js writes in the tests")
if (NOT XGE_NODE)
	message(STATUS "no Node.js: the pages web-js writes are written in the tests, not played")
endif()

function(xge_generated_folder)
	set(folder "${CMAKE_BINARY_DIR}/generated")
	set(script "${CMAKE_CURRENT_SOURCE_DIR}/scripts/cmake/build_generated.cmake")
	string(CONCAT builds
		" \"-DCONFIG=$<CONFIG>\" \"-DGENERATOR=${CMAKE_GENERATOR}\" \"-DPLATFORM=${CMAKE_GENERATOR_PLATFORM}\" \"-DTOOLCHAIN=${CMAKE_TOOLCHAIN_FILE}\""
		" \"-DDEPS=${CMAKE_BINARY_DIR}/_deps\" \"-DLIBRARIES=${folder}/libraries/$<CONFIG>\"")
	string(CONCAT lines
		"add_test(\"build xgecli\" \"${CMAKE_COMMAND}\" --build \"${CMAKE_BINARY_DIR}\" --config \"$<CONFIG>\" --target xgecli)\n"
		"set_tests_properties(\"build xgecli\" PROPERTIES FIXTURES_SETUP xgecli)\n"
		"add_test(\"build libraries\" \"${CMAKE_COMMAND}\"${builds} -P \"${CMAKE_CURRENT_SOURCE_DIR}/scripts/cmake/build_libraries.cmake\")\n"
		"set_tests_properties(\"build libraries\" PROPERTIES FIXTURES_SETUP libraries PROCESSORS 4)\n")
	foreach(generator windows-cpp web-js)
		string(REPLACE "-" "_" list "${generator}_games")
		set(needs "xgecli PROCESSORS 1")
		set(how " \"-DNODE=$<$<BOOL:${XGE_NODE}>:${XGE_NODE}>\"")
		if (generator STREQUAL "windows-cpp")
			set(needs "\"xgecli;libraries\" PROCESSORS 2")
			set(how "${builds}")
		endif()
		foreach(file IN LISTS ${list})
			get_filename_component(game "${file}" NAME)
			set(played "")
			if (generator STREQUAL "windows-cpp" AND game IN_LIST played_by_tests)
				set(played " \"-DPLAYED=ON\"")
			endif()
			string(APPEND lines
				"add_test(\"${generator}: ${game}\" \"${CMAKE_COMMAND}\" \"-DGENERATE=${generator}\" \"-DGAME=${CMAKE_CURRENT_SOURCE_DIR}/${file}.xml\""
				" \"-DXGECLI=$<TARGET_FILE:xgecli>\" \"-DOUTPUT=${XGE_OUTPUT_DIR}/generated/${generator}/${game}\""
				" \"-DCHECKS=${CMAKE_CURRENT_SOURCE_DIR}/xge/tests/written\"${how}${played} -P \"${script}\")\n"
				"set_tests_properties(\"${generator}: ${game}\" PROPERTIES FIXTURES_REQUIRED ${needs})\n")
		endforeach()
	endforeach()

	get_property(multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
	if (multi_config)
		file(GENERATE OUTPUT "${folder}/generated-$<CONFIG>.cmake" CONTENT "${lines}")
		file(WRITE "${folder}/CTestTestfile.cmake" "include(\"${folder}/generated-\${CTEST_CONFIGURATION_TYPE}.cmake\" OPTIONAL)\n")
	else()
		file(GENERATE OUTPUT "${folder}/generated.cmake" CONTENT "${lines}")
		file(WRITE "${folder}/CTestTestfile.cmake" "include(\"${folder}/generated.cmake\")\n")
	endif()
endfunction()
xge_generated_folder()
