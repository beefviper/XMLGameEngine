# assets.cmake
# XML Game Engine
# author: beefviper
# date: Feb 6, 2026

add_dependencies(xgelib xgedata)

# The games are copied into output/<config> (output.cmake), next to the
# programs, in the same folders as in the repository: games/descriptions/,
# games/assets/ and games/generators/, and the schema, games/xgedef.xsd, which
# a game names as ../xgedef.xsd (the engine also looks for it by its file name
# in the folders above a game when it is not there: findSchema, engine/folder.h).
# Each file is its own copy step, so a build copies only the files that
# changed. The engine's own files are not copied: --generate takes them from
# xge/lib/ in the repository (xge_link_xslt, targets.cmake).
set(data_xsd
	"games/xgedef.xsd"
	"games/xgedump.xsd")

set(data_xml
	"games/descriptions/volley.xml"
	"games/descriptions/brickbat.xml"
	"games/descriptions/prismfall.xml"
	"games/descriptions/prismfall2.xml"
	"games/descriptions/lilyrun.xml"
	"games/descriptions/cometrun.xml"
	"games/descriptions/sparring.xml"
	"games/descriptions/embers.xml"
	"games/descriptions/hedgehop.xml"
	"games/descriptions/subhunt.xml"
	"games/descriptions/rockfall.xml"
	"games/descriptions/touchdown.xml"
	"games/descriptions/voiddrift.xml"
	"games/descriptions/robothalls.xml"
	"games/descriptions/nightwings.xml"
	"games/descriptions/snowhouse.xml"
	"games/descriptions/scaffold.xml"
	"games/descriptions/swarmdive.xml"
	"games/descriptions/volley_min.xml"
	"games/descriptions/vinerun.xml"
	"games/descriptions/skyshield.xml"
	"games/descriptions/tankduel.xml"
	"games/descriptions/flaklanes.xml"
	"games/descriptions/coralkeep.xml"
	"games/descriptions/crumbs.xml"
	"games/descriptions/junkstorm.xml"
	"games/descriptions/threekeys.xml"
	"games/descriptions/cueball.xml"
	"games/descriptions/cellarpests.xml"
	"games/descriptions/dockside.xml"
	"games/descriptions/cubehop.xml"
	"games/descriptions/hivebreaker.xml"
	"games/descriptions/baseline.xml"
	"games/descriptions/darkmanor.xml"
	"games/descriptions/quadfall.xml"
	"games/descriptions/beaddrop.xml"
	"games/descriptions/capsules.xml"
	"games/descriptions/puttpark.xml"
	"games/descriptions/pinball.xml"
	"games/descriptions/cannonhill.xml"
	"games/descriptions/speedway.xml"
	"games/descriptions/checkers.xml"
	"games/descriptions/reversi.xml"
	"games/descriptions/fivedice.xml"
	"games/descriptions/backgammon.xml"
	"games/descriptions/fourinarow.xml"
	"games/descriptions/tictactoe.xml"
	"games/descriptions/dotsandboxes.xml"
	"games/descriptions/klondike.xml"
	"games/descriptions/crazyeights.xml"
	"games/descriptions/blackjack.xml"
	"games/descriptions/holdem.xml"
	"games/descriptions/hearts.xml"
	"games/descriptions/spades.xml"
	"games/descriptions/gin.xml"
	"games/descriptions/pyramid.xml"
	"games/descriptions/snake.xml"
	"games/descriptions/mossworm.xml"
	"games/descriptions/crates.xml"
	"games/descriptions/doubles.xml"
	"games/descriptions/minefield.xml")

set(data_assets
	"games/assets/tuffy.ttf"
	"games/assets/pressstart2p.ttf"
	"games/assets/pressstart2p-ofl.txt"
	"games/assets/paddle.jpg"
	"games/assets/cards.png"
	"games/assets/prismsheet.svg")

# The stylesheets xgecli --generate runs, a folder per target (generate.cpp).
set(data_generators
	"games/generators/engine-cpp/generate.xsl"
	"games/generators/engine-cpp/text.xsl"
	"games/generators/engine-cpp/program.xsl"
	"games/generators/engine-cpp/tree.xsl"
	"games/generators/engine-cpp/engine.xml"
	"games/generators/web-asm/generate.xsl"
	"games/generators/web-asm/program.xsl"
	"games/generators/web-asm/engine.xml"
	"games/generators/web-js/generate.xsl"
	"games/generators/web-js/prepare.xsl"
	"games/generators/web-js/names.xsl"
	"games/generators/web-js/values.xsl"
	"games/generators/web-js/game.xsl"
	"games/generators/web-js/grids.xsl"
	"games/generators/web-js/cells.xsl"
	"games/generators/web-js/chains.xsl"
	"games/generators/web-js/scenes.xsl"
	"games/generators/web-js/squads.xsl"
	"games/generators/web-js/bouts.xsl"
	"games/generators/web-js/tables.xsl"
	"games/generators/web-js/tracks.xsl"
	"games/generators/web-js/courses.xsl"
	"games/generators/web-js/shapes.xsl"
	"games/generators/web-js/verbs/aim.xsl"
	"games/generators/web-js/verbs/become.xsl"
	"games/generators/web-js/verbs/bounce.xsl"
	"games/generators/web-js/verbs/chase.xsl"
	"games/generators/web-js/verbs/copy.xsl"
	"games/generators/web-js/verbs/count.xsl"
	"games/generators/web-js/verbs/dec.xsl"
	"games/generators/web-js/verbs/deflect.xsl"
	"games/generators/web-js/verbs/despawn.xsl"
	"games/generators/web-js/verbs/die.xsl"
	"games/generators/web-js/verbs/enter.xsl"
	"games/generators/web-js/verbs/fire.xsl"
	"games/generators/web-js/verbs/go.xsl"
	"games/generators/web-js/verbs/grow.xsl"
	"games/generators/web-js/verbs/hold.xsl"
	"games/generators/web-js/verbs/hole.xsl"
	"games/generators/web-js/verbs/inc.xsl"
	"games/generators/web-js/verbs/knock.xsl"
	"games/generators/web-js/verbs/merge.xsl"
	"games/generators/web-js/verbs/hop.xsl"
	"games/generators/web-js/verbs/move.xsl"
	"games/generators/web-js/verbs/people.xsl"
	"games/generators/web-js/verbs/play.xsl"
	"games/generators/web-js/verbs/pop.xsl"
	"games/generators/web-js/verbs/push.xsl"
	"games/generators/web-js/verbs/reset.xsl"
	"games/generators/web-js/verbs/reveal.xsl"
	"games/generators/web-js/verbs/reverse.xsl"
	"games/generators/web-js/verbs/ride.xsl"
	"games/generators/web-js/verbs/set.xsl"
	"games/generators/web-js/verbs/shove.xsl"
	"games/generators/web-js/verbs/slide.xsl"
	"games/generators/web-js/verbs/spawn.xsl"
	"games/generators/web-js/verbs/stick.xsl"
	"games/generators/web-js/verbs/silence.xsl"
	"games/generators/web-js/verbs/stop.xsl"
	"games/generators/web-js/verbs/thrust.xsl"
	"games/generators/web-js/verbs/track.xsl"
	"games/generators/web-js/verbs/trigger.xsl"
	"games/generators/web-js/verbs/turn.xsl"
	"games/generators/web-js/verbs/undo.xsl"
	"games/generators/web-js/verbs/wrap.xsl"
	"games/generators/windows-cpp/generate.xsl"
	"games/generators/windows-cpp/prepare.xsl"
	"games/generators/windows-cpp/kinds.xsl"
	"games/generators/windows-cpp/names.xsl"
	"games/generators/windows-cpp/values.xsl"
	"games/generators/windows-cpp/covers.xsl"
	"games/generators/windows-cpp/game.xsl"
	"games/generators/windows-cpp/program.xsl"
	"games/generators/windows-cpp/grids.xsl"
	"games/generators/windows-cpp/cells.xsl"
	"games/generators/windows-cpp/chains.xsl"
	"games/generators/windows-cpp/squads.xsl"
	"games/generators/windows-cpp/bouts.xsl"
	"games/generators/windows-cpp/tables.xsl"
	"games/generators/windows-cpp/tracks.xsl"
	"games/generators/windows-cpp/courses.xsl"
	"games/generators/windows-cpp/lines.xsl"
	"games/generators/windows-cpp/shapes.xsl"
	"games/generators/windows-cpp/scenes.xsl"
	"games/generators/windows-cpp/verbs/aim.xsl"
	"games/generators/windows-cpp/verbs/become.xsl"
	"games/generators/windows-cpp/verbs/bounce.xsl"
	"games/generators/windows-cpp/verbs/chase.xsl"
	"games/generators/windows-cpp/verbs/copy.xsl"
	"games/generators/windows-cpp/verbs/count.xsl"
	"games/generators/windows-cpp/verbs/dec.xsl"
	"games/generators/windows-cpp/verbs/deflect.xsl"
	"games/generators/windows-cpp/verbs/despawn.xsl"
	"games/generators/windows-cpp/verbs/die.xsl"
	"games/generators/windows-cpp/verbs/enter.xsl"
	"games/generators/windows-cpp/verbs/fire.xsl"
	"games/generators/windows-cpp/verbs/go.xsl"
	"games/generators/windows-cpp/verbs/grow.xsl"
	"games/generators/windows-cpp/verbs/hole.xsl"
	"games/generators/windows-cpp/verbs/hold.xsl"
	"games/generators/windows-cpp/verbs/hop.xsl"
	"games/generators/windows-cpp/verbs/inc.xsl"
	"games/generators/windows-cpp/verbs/knock.xsl"
	"games/generators/windows-cpp/verbs/merge.xsl"
	"games/generators/windows-cpp/verbs/move.xsl"
	"games/generators/windows-cpp/verbs/people.xsl"
	"games/generators/windows-cpp/verbs/play.xsl"
	"games/generators/windows-cpp/verbs/pop.xsl"
	"games/generators/windows-cpp/verbs/push.xsl"
	"games/generators/windows-cpp/verbs/reset.xsl"
	"games/generators/windows-cpp/verbs/reveal.xsl"
	"games/generators/windows-cpp/verbs/reverse.xsl"
	"games/generators/windows-cpp/verbs/ride.xsl"
	"games/generators/windows-cpp/verbs/set.xsl"
	"games/generators/windows-cpp/verbs/shove.xsl"
	"games/generators/windows-cpp/verbs/slide.xsl"
	"games/generators/windows-cpp/verbs/spawn.xsl"
	"games/generators/windows-cpp/verbs/silence.xsl"
	"games/generators/windows-cpp/verbs/stick.xsl"
	"games/generators/windows-cpp/verbs/stop.xsl"
	"games/generators/windows-cpp/verbs/thrust.xsl"
	"games/generators/windows-cpp/verbs/track.xsl"
	"games/generators/windows-cpp/verbs/trigger.xsl"
	"games/generators/windows-cpp/verbs/turn.xsl"
	"games/generators/windows-cpp/verbs/undo.xsl"
	"games/generators/windows-cpp/verbs/wrap.xsl")

set(data_outputs "")
foreach(item IN LISTS data_xsd data_xml data_assets data_generators)
	message(STATUS ${item})
	add_custom_command(
		OUTPUT "${XGE_OUTPUT_DIR}/${item}"
		COMMAND ${CMAKE_COMMAND} -E copy "${CMAKE_CURRENT_SOURCE_DIR}/${item}" "${XGE_OUTPUT_DIR}/${item}"
		DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/${item}")
	list(APPEND data_outputs "${XGE_OUTPUT_DIR}/${item}")
endforeach()

add_custom_target(xgedata ALL
	DEPENDS ${data_outputs}
	SOURCES	${data_xsd} ${data_xml} ${data_assets} ${data_generators})

function(add_data_source_group group_name)
	source_group("${group_name}" FILES ${ARGN})
endfunction()

add_data_source_group("XSD Files" ${data_xsd})
add_data_source_group("XML Files" ${data_xml})
add_data_source_group("Asset Files" ${data_assets})
add_data_source_group("Generator Files" ${data_generators})
