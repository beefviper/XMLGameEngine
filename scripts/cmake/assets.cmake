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
	"games/xgedump.xsd"
	"games/xgetests.xsd")

# What each game should do (xgecli --test).
set(data_tests
	"games/tests/backgammon.xml"
	"games/tests/baseline.xml"
	"games/tests/beaddrop.xml"
	"games/tests/belfry.xml"
	"games/tests/blackjack.xml"
	"games/tests/brickbat.xml"
	"games/tests/burrow.xml"
	"games/tests/cannonhill.xml"
	"games/tests/capsules.xml"
	"games/tests/cellarpests.xml"
	"games/tests/checkers.xml"
	"games/tests/cometrun.xml"
	"games/tests/coralkeep.xml"
	"games/tests/cornerhop.xml"
	"games/tests/crates.xml"
	"games/tests/crazyeights.xml"
	"games/tests/crosswise.xml"
	"games/tests/crownfall.xml"
	"games/tests/crumbs.xml"
	"games/tests/cubehop.xml"
	"games/tests/cueball.xml"
	"games/tests/darkmanor.xml"
	"games/tests/dockside.xml"
	"games/tests/dotsandboxes.xml"
	"games/tests/doubles.xml"
	"games/tests/embers.xml"
	"games/tests/fenceline.xml"
	"games/tests/fivedice.xml"
	"games/tests/flaklanes.xml"
	"games/tests/fourinarow.xml"
	"games/tests/foxfold.xml"
	"games/tests/gin.xml"
	"games/tests/hailword.xml"
	"games/tests/hearts.xml"
	"games/tests/hedgehop.xml"
	"games/tests/hivebreaker.xml"
	"games/tests/holdem.xml"
	"games/tests/homefold.xml"
	"games/tests/junkstorm.xml"
	"games/tests/klondike.xml"
	"games/tests/lilyrun.xml"
	"games/tests/millward.xml"
	"games/tests/minefield.xml"
	"games/tests/mossworm.xml"
	"games/tests/mowline.xml"
	"games/tests/nightwings.xml"
	"games/tests/pinball.xml"
	"games/tests/prismfall.xml"
	"games/tests/prismfall2.xml"
	"games/tests/puttpark.xml"
	"games/tests/pyramid.xml"
	"games/tests/quadfall.xml"
	"games/tests/ravine.xml"
	"games/tests/reversi.xml"
	"games/tests/robothalls.xml"
	"games/tests/rockfall.xml"
	"games/tests/sapper.xml"
	"games/tests/scaffold.xml"
	"games/tests/shortorder.xml"
	"games/tests/skyshield.xml"
	"games/tests/snake.xml"
	"games/tests/snowhouse.xml"
	"games/tests/spades.xml"
	"games/tests/sparring.xml"
	"games/tests/speedway.xml"
	"games/tests/starleap.xml"
	"games/tests/subhunt.xml"
	"games/tests/sunwell.xml"
	"games/tests/swarmdive.xml"
	"games/tests/tankduel.xml"
	"games/tests/threekeys.xml"
	"games/tests/tictactoe.xml"
	"games/tests/tinrow.xml"
	"games/tests/touchdown.xml"
	"games/tests/tumblers.xml"
	"games/tests/vinerun.xml"
	"games/tests/voiddrift.xml"
	"games/tests/volley.xml"
	"games/tests/volley_min.xml"
	"games/tests/wicket.xml")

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
# None yet: the earlier four were retired (docs/plan.md, "Retired").
set(data_generators)

set(data_outputs "")
foreach(item IN LISTS data_xsd data_xml data_tests data_assets data_generators)
	message(STATUS ${item})
	add_custom_command(
		OUTPUT "${XGE_OUTPUT_DIR}/${item}"
		COMMAND ${CMAKE_COMMAND} -E copy "${CMAKE_CURRENT_SOURCE_DIR}/${item}" "${XGE_OUTPUT_DIR}/${item}"
		DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/${item}")
	list(APPEND data_outputs "${XGE_OUTPUT_DIR}/${item}")
endforeach()

add_custom_target(xgedata ALL
	DEPENDS ${data_outputs}
	SOURCES	${data_xsd} ${data_xml} ${data_tests} ${data_assets} ${data_generators})

function(add_data_source_group group_name)
	source_group("${group_name}" FILES ${ARGN})
endfunction()

add_data_source_group("XSD Files" ${data_xsd})
add_data_source_group("XML Files" ${data_xml})
add_data_source_group("Test Files" ${data_tests})
add_data_source_group("Asset Files" ${data_assets})
add_data_source_group("Generator Files" ${data_generators})
