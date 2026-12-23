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
	"xge/tests/games/test_crumbs.cpp"
	"xge/tests/engine/test_sound.cpp"
	"xge/tests/games/test_scaffold.cpp"
	"xge/tests/games/test_robothalls.cpp"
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
	"xge/tests/games/test_volley.cpp"
	"xge/tests/games/test_brickbat.cpp"
	"xge/tests/games/test_lilyrun.cpp"
	"xge/tests/games/test_prismfall.cpp"
	"xge/tests/games/test_cometrun.cpp"
	"xge/tests/games/test_sparring.cpp"
	"xge/tests/games/test_embers.cpp"
	"xge/tests/games/test_tinrow.cpp"
	"xge/tests/games/test_belfry.cpp"
	"xge/tests/games/test_tumblers.cpp"
	"xge/tests/games/test_crownfall.cpp"
	"xge/tests/games/test_sunwell.cpp"
	"xge/tests/games/test_homefold.cpp"
	"xge/tests/games/test_mowline.cpp"
	"xge/tests/games/test_fenceline.cpp"
	"xge/tests/games/test_burrow.cpp"
	"xge/tests/games/test_sapper.cpp"
	"xge/tests/games/test_shortorder.cpp"
	"xge/tests/games/test_wicket.cpp"
	"xge/tests/games/test_ravine.cpp"
	"xge/tests/games/test_hailword.cpp"
	"xge/tests/engine/test_cells.cpp"
	"xge/tests/engine/test_puzzles.cpp"
	"xge/tests/games/test_hedgehop.cpp"
	"xge/tests/games/test_subhunt.cpp"
	"xge/tests/games/test_rockfall.cpp"
	"xge/tests/games/test_coralkeep.cpp"
	"xge/tests/engine/test_lines_and_pixels.cpp"
	"xge/tests/engine/test_bitmap_sprites.cpp"
	"xge/tests/engine/test_svg_sprites.cpp"
	"xge/tests/games/test_touchdown.cpp"
	"xge/tests/games/test_voiddrift.cpp"
	"xge/tests/games/test_nightwings.cpp"
	"xge/tests/engine/test_builtin_font.cpp"
	"xge/tests/engine/test_drawn_text.cpp"
	"xge/tests/engine/test_picture_scale.cpp"
	"xge/tests/engine/test_gameplay_verbs.cpp"
	"xge/tests/engine/test_pieces.cpp"
	"xge/tests/engine/test_scenes.cpp"
	"xge/tests/engine/test_text.cpp"
	"xge/tests/games/test_snowhouse.cpp"
	"xge/tests/engine/test_pictures.cpp"
	"xge/tests/engine/test_resources.cpp"
	"xge/tests/engine/test_store.cpp"
	"xge/tests/engine/test_cli.cpp"
	"xge/tests/engine/test_report.cpp"
	"xge/tests/engine/test_data_folder.cpp"
	"xge/tests/engine/test_generate.cpp"
	"xge/tests/engine/test_web_js.cpp"
	"xge/tests/engine/test_windows_cpp.cpp"
	"xge/tests/games/test_swarmdive.cpp"
	"xge/tests/games/test_vinerun.cpp"
	"xge/tests/engine/test_places.cpp"
	"xge/tests/engine/test_verbs.cpp"
	"xge/tests/games/test_skyshield.cpp"
	"xge/tests/games/test_tankduel.cpp"
	"xge/tests/games/test_flaklanes.cpp"
	"xge/tests/games/test_junkstorm.cpp"
	"xge/tests/games/test_threekeys.cpp"
	"xge/tests/engine/test_knock.cpp"
	"xge/tests/engine/test_slopes_and_keys.cpp"
	"xge/tests/games/test_puttpark.cpp"
	"xge/tests/engine/test_flippers.cpp"
	"xge/tests/games/test_pinball.cpp"
	"xge/tests/games/test_cannonhill.cpp"
	"xge/tests/games/test_speedway.cpp"
	"xge/tests/games/test_checkers.cpp"
	"xge/tests/games/test_reversi.cpp"
	"xge/tests/games/test_fivedice.cpp"
	"xge/tests/games/test_backgammon.cpp"
	"xge/tests/games/test_inarow.cpp"
	"xge/tests/games/test_crosswise.cpp"
	"xge/tests/games/test_starleap.cpp"
	"xge/tests/games/test_cornerhop.cpp"
	"xge/tests/games/test_foxfold.cpp"
	"xge/tests/games/test_computers.cpp"
	"xge/tests/games/test_ahead.cpp"
	"xge/tests/games/test_millward.cpp"
	"xge/tests/games/test_dotsandboxes.cpp"
	"xge/tests/engine/test_cards.cpp"
	"xge/tests/engine/test_live.cpp"
	"xge/tests/engine/test_steering.cpp"
	"xge/tests/engine/test_hitbox.cpp"
	"xge/tests/engine/test_refused.cpp"
	"xge/tests/engine/test_holes.cpp"
	"xge/tests/engine/test_altitude.cpp"
	"xge/tests/engine/test_dark.cpp"
	"xge/tests/engine/test_computer.cpp"
	"xge/tests/engine/test_spawn.cpp"
	"xge/tests/engine/test_poses.cpp"
	"xge/tests/games/test_cubehop.cpp"
	"xge/tests/games/test_cellarpests.cpp"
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
	WORKING_DIRECTORY "$<TARGET_FILE_DIR:xgetest>/games")

# The pages the web-js generator writes, played (xge/tests/written/<game>.js)
# where there is Node.js to run them.
find_program(XGE_NODE node DOC "Node.js, which plays the pages web-js writes in the tests")
if (XGE_NODE AND LibXslt_FOUND AND LibXml2_FOUND)
	foreach(page games/descriptions/brickbat games/descriptions/cometrun games/descriptions/coralkeep games/descriptions/crates
		games/descriptions/cueball games/descriptions/embers games/descriptions/skyshield games/descriptions/snake
		games/descriptions/volley games/descriptions/volley_min
		xge/tests/written/cells xge/tests/written/crossways xge/tests/written/drift xge/tests/written/hose xge/tests/written/hounds xge/tests/written/marbles
		xge/tests/written/owls xge/tests/written/parcels xge/tests/written/rearranged xge/tests/written/screens xge/tests/written/tiers)
		get_filename_component(game "${page}" NAME)
		add_test(NAME "web-js play: ${game}"
			COMMAND "${CMAKE_COMMAND}" -DXGECLI=$<TARGET_FILE:xgecli> -DNODE=${XGE_NODE}
				-DGAME=${PROJECT_SOURCE_DIR}/${page}.xml
				-DCHECK=${PROJECT_SOURCE_DIR}/xge/tests/written/${game}.js
				-DOUTPUT=${CMAKE_BINARY_DIR}/written/web-js/${game}
				-P ${PROJECT_SOURCE_DIR}/scripts/cmake/play_page.cmake)
	endforeach()
else()
	message(STATUS "no Node.js or libxslt: the pages web-js writes are not played in the tests")
endif()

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
# random keys and the damaged files.
set(shipped_games "")
foreach(game_file IN LISTS data_xml)
	get_filename_component(game "${game_file}" NAME_WE)
	list(APPEND shipped_games "${game}")
endforeach()
xge_ctest_folder(xgetest long
	SPEC "[long]"
	EACH_GAME keys damaged demos
	GAMES ${shipped_games}
	SERIAL speed pace)

# Games written out by --generate windows-cpp: written, built each as a program
# of its own, and checked for what they do (build_written.cmake):
#
#     ctest --test-dir build/written -C <config>
#
# A game that windows-cpp can write gets a line here and a <game>.cpp in
# xge/tests/written/.
set(written_games
	"${CMAKE_CURRENT_SOURCE_DIR}/games/descriptions/brickbat.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/games/descriptions/cometrun.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/games/descriptions/cueball.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/games/descriptions/embers.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/games/descriptions/hedgehop.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/games/descriptions/homefold.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/games/descriptions/snake.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/games/descriptions/volley.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/games/descriptions/volley_min.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/xge/tests/written/cells.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/xge/tests/written/crossways.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/xge/tests/written/drift.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/xge/tests/written/marbles.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/xge/tests/written/rearranged.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/xge/tests/written/screens.xml"
	"${CMAKE_CURRENT_SOURCE_DIR}/xge/tests/written/tiers.xml")

function(xge_written_folder)
	set(folder "${CMAKE_BINARY_DIR}/written")
	string(REPLACE ";" "|" files "${written_games}")
	string(CONCAT lines
		"add_test(\"build xgecli\" \"${CMAKE_COMMAND}\" --build \"${CMAKE_BINARY_DIR}\" --config \"$<CONFIG>\" --target xgecli)\n"
		"set_tests_properties(\"build xgecli\" PROPERTIES FIXTURES_SETUP xgecli)\n"
		"add_test(\"write and build\" \"${CMAKE_COMMAND}\" \"-DGAMES=${files}\" \"-DXGECLI=$<TARGET_FILE:xgecli>\""
		" \"-DOUTPUT=${XGE_OUTPUT_DIR}/written/windows-cpp\" \"-DCHECKS=${CMAKE_CURRENT_SOURCE_DIR}/xge/tests/written\""
		" \"-DBUILD=${folder}/$<CONFIG>\" \"-DCONFIG=$<CONFIG>\" \"-DGENERATOR=${CMAKE_GENERATOR}\" \"-DPLATFORM=${CMAKE_GENERATOR_PLATFORM}\""
		" \"-DTOOLCHAIN=${CMAKE_TOOLCHAIN_FILE}\" \"-DDEPS=${CMAKE_BINARY_DIR}/_deps\" -P \"${CMAKE_CURRENT_SOURCE_DIR}/scripts/cmake/build_written.cmake\")\n"
		"set_tests_properties(\"write and build\" PROPERTIES FIXTURES_REQUIRED xgecli FIXTURES_SETUP written)\n")
	foreach(file IN LISTS written_games)
		get_filename_component(game "${file}" NAME_WE)
		string(APPEND lines
			"add_test(\"windows-cpp: ${game}\" \"${folder}/$<CONFIG>/checks/check_${game}${CMAKE_EXECUTABLE_SUFFIX}\")\n"
			"set_tests_properties(\"windows-cpp: ${game}\" PROPERTIES FIXTURES_REQUIRED written)\n")
	endforeach()

	get_property(multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
	if (multi_config)
		file(GENERATE OUTPUT "${folder}/written-$<CONFIG>.cmake" CONTENT "${lines}")
		file(WRITE "${folder}/CTestTestfile.cmake" "include(\"${folder}/written-\${CTEST_CONFIGURATION_TYPE}.cmake\" OPTIONAL)\n")
	else()
		file(GENERATE OUTPUT "${folder}/written.cmake" CONTENT "${lines}")
		file(WRITE "${folder}/CTestTestfile.cmake" "include(\"${folder}/written.cmake\")\n")
	endif()
endfunction()
xge_written_folder()
