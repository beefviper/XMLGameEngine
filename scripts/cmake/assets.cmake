# assets.cmake
# XML Game Engine
# author: beefviper
# date: Feb 6, 2026

add_dependencies(xgelib xgedata)

# The games are copied into output/<config> (output.cmake), next to the
# programs, in the same folders as in the repository: games/descriptions/ and
# games/assets/, and the schema, games/xgedef.xsd, which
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
	"games/descriptions/crosswise.xml"
	"games/descriptions/starleap.xml"
	"games/descriptions/cornerhop.xml"
	"games/descriptions/foxfold.xml"
	"games/descriptions/millward.xml"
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
	"games/descriptions/minefield.xml"
	"games/descriptions/tinrow.xml"
	"games/descriptions/belfry.xml"
	"games/descriptions/tumblers.xml"
	"games/descriptions/crownfall.xml"
	"games/descriptions/sunwell.xml"
	"games/descriptions/homefold.xml"
	"games/descriptions/mowline.xml"
	"games/descriptions/fenceline.xml"
	"games/descriptions/burrow.xml"
	"games/descriptions/sapper.xml"
	"games/descriptions/shortorder.xml"
	"games/descriptions/wicket.xml"
	"games/descriptions/ravine.xml"
	"games/descriptions/hailword.xml")

set(data_assets
	"games/assets/fonts/tuffy.ttf"
	"games/assets/fonts/pressstart2p.ttf"
	"games/assets/fonts/pressstart2p-ofl.txt"
	"games/assets/images/paddle.jpg"
	"games/assets/images/cards.png"
	"games/assets/images/prismsheet.svg"
	"games/assets/sounds/beam.mp3"
	"games/assets/sounds/shatter.ogg"
	"games/assets/sounds/crack.wav"
	"games/assets/images/gallery.png"
	"games/assets/images/gallerytargets.png")

# The stylesheets xgecli --generate runs, a folder per target (generate.cpp).
# words/ is what the targets share.
set(data_generators
	"games/generators/web-js/cells.xsl"
	"games/generators/web-js/collisions.xsl"
	"games/generators/web-js/commands.xsl"
	"games/generators/web-js/conditions.xsl"
	"games/generators/web-js/copies.xsl"
	"games/generators/web-js/demo.xsl"
	"games/generators/web-js/drag.xsl"
	"games/generators/web-js/generate.xsl"
	"games/generators/web-js/inputs.xsl"
	"games/generators/web-js/names.xsl"
	"games/generators/web-js/objects.xsl"
	"games/generators/web-js/page.xsl"
	"games/generators/web-js/pictures.xsl"
	"games/generators/web-js/prepare.xsl"
	"games/generators/web-js/scenes.xsl"
	"games/generators/web-js/seats.xsl"
	"games/generators/web-js/sounds.xsl"
	"games/generators/web-js/states.xsl"
	"games/generators/web-js/tethers.xsl"
	"games/generators/web-js/text.xsl"
	"games/generators/web-js/timers.xsl"
	"games/generators/web-js/values.xsl"
	"games/generators/web-js/verbs/aim.xsl"
	"games/generators/web-js/verbs/become.xsl"
	"games/generators/web-js/verbs/bounce.xsl"
	"games/generators/web-js/verbs/chase.xsl"
	"games/generators/web-js/verbs/count.xsl"
	"games/generators/web-js/verbs/deflect.xsl"
	"games/generators/web-js/verbs/despawn.xsl"
	"games/generators/web-js/verbs/die.xsl"
	"games/generators/web-js/verbs/enter.xsl"
	"games/generators/web-js/verbs/fire.xsl"
	"games/generators/web-js/verbs/fullscreen.xsl"
	"games/generators/web-js/verbs/go.xsl"
	"games/generators/web-js/verbs/grow.xsl"
	"games/generators/web-js/verbs/hop.xsl"
	"games/generators/web-js/verbs/knock.xsl"
	"games/generators/web-js/verbs/move.xsl"
	"games/generators/web-js/verbs/push.xsl"
	"games/generators/web-js/verbs/reset.xsl"
	"games/generators/web-js/verbs/reveal.xsl"
	"games/generators/web-js/verbs/reverse.xsl"
	"games/generators/web-js/verbs/set.xsl"
	"games/generators/web-js/verbs/shove.xsl"
	"games/generators/web-js/verbs/spawn.xsl"
	"games/generators/web-js/verbs/stick.xsl"
	"games/generators/web-js/verbs/track.xsl"
	"games/generators/web-js/verbs/undo.xsl"
	"games/generators/web-js/verbs/wrap.xsl"
	"games/generators/windows-cpp/generate.xsl"
	"games/generators/windows-cpp/names.xsl"
	"games/generators/windows-cpp/prepare.xsl"
	"games/generators/windows-cpp/program.xsl"
	"games/generators/windows-cpp/project.xsl"
	"games/generators/windows-cpp/things.xsl"
	"games/generators/windows-cpp/values.xsl"
	"games/generators/windows-cpp/words/animation.xsl"
	"games/generators/windows-cpp/words/become.xsl"
	"games/generators/windows-cpp/words/bitmap.xsl"
	"games/generators/windows-cpp/words/bounce.xsl"
	"games/generators/windows-cpp/words/cells.xsl"
	"games/generators/windows-cpp/words/chase.xsl"
	"games/generators/windows-cpp/words/circle.xsl"
	"games/generators/windows-cpp/words/collision.xsl"
	"games/generators/windows-cpp/words/color.xsl"
	"games/generators/windows-cpp/words/computer.xsl"
	"games/generators/windows-cpp/words/condition.xsl"
	"games/generators/windows-cpp/words/copies.xsl"
	"games/generators/windows-cpp/words/deflect.xsl"
	"games/generators/windows-cpp/words/demo.xsl"
	"games/generators/windows-cpp/words/despawn.xsl"
	"games/generators/windows-cpp/words/die.xsl"
	"games/generators/windows-cpp/words/drag.xsl"
	"games/generators/windows-cpp/words/fire.xsl"
	"games/generators/windows-cpp/words/fullscreen.xsl"
	"games/generators/windows-cpp/words/go.xsl"
	"games/generators/windows-cpp/words/grow.xsl"
	"games/generators/windows-cpp/words/hop.xsl"
	"games/generators/windows-cpp/words/inc.xsl"
	"games/generators/windows-cpp/words/keep.xsl"
	"games/generators/windows-cpp/words/knock.xsl"
	"games/generators/windows-cpp/words/move.xsl"
	"games/generators/windows-cpp/words/pad.xsl"
	"games/generators/windows-cpp/words/play.xsl"
	"games/generators/windows-cpp/words/rectangle.xsl"
	"games/generators/windows-cpp/words/reset.xsl"
	"games/generators/windows-cpp/words/reverse.xsl"
	"games/generators/windows-cpp/words/rows.xsl"
	"games/generators/windows-cpp/words/scenes.xsl"
	"games/generators/windows-cpp/words/screens.xsl"
	"games/generators/windows-cpp/words/seat.xsl"
	"games/generators/windows-cpp/words/spawn.xsl"
	"games/generators/windows-cpp/words/stick.xsl"
	"games/generators/windows-cpp/words/text.xsl"
	"games/generators/windows-cpp/words/timer.xsl"
	"games/generators/windows-cpp/words/touchable.xsl"
	"games/generators/windows-cpp/words/track.xsl"
	"games/generators/windows-cpp/words/trigger.xsl"
	"games/generators/windows-cpp/words/wrap.xsl"
	"games/generators/words/animations.xsl"
	"games/generators/words/colors.xsl"
	"games/generators/words/copies.xsl"
	"games/generators/words/gaps.xsl"
	"games/generators/words/names.xsl"
	"games/generators/words/pieces.xsl"
	"games/generators/words/pitches.xsl"
	"games/generators/words/prepare.xsl"
	"games/generators/words/scenes.xsl"
	"games/generators/words/values.xsl")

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
