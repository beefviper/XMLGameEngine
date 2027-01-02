# CMakeLists.txt 
# XML Game Engine
# author: beefviper
# date: Sept 18, 2020

cmake_minimum_required(VERSION 3.28)

project("XMLGameEngine")

# Visual Studio compiles a project's files one at a time unless told /MP. Set
# before the dependencies are fetched, so they build that way too.
add_compile_options($<$<COMPILE_LANG_AND_ID:CXX,MSVC>:/MP> $<$<COMPILE_LANG_AND_ID:C,MSVC>:/MP>)

include(scripts/cmake/options.cmake)
include(scripts/cmake/output.cmake)

# The engine is a library (the xgelib target, xge/lib/);
# the programs that use it are separate targets - xgecli (the command line,
# xge/cli/) and xgegui (the Qt application, xge/gui/, built when Qt 6 is found), each
# with its own source/ and include/ - see scripts/cmake/executables.cmake. The
# engine's files are in a folder for each part of it (game/, play/, load/, xml/,
# window/, audio/, picture/, engine/), a header beside its source, and are
# included by that path ("game/game.h"). Static by default; -DXGE_BUILD_SHARED=ON
# builds it as a shared library (a DLL on Windows) instead.
if (XGE_BUILD_SHARED)
	add_library(xgelib SHARED)
else()
	add_library(xgelib STATIC)
endif()

include(scripts/cmake/dependencies.cmake)
include(scripts/cmake/targets.cmake)
include(scripts/cmake/platform.cmake)
include(scripts/cmake/assets.cmake)

# The whole engine: game loading and evaluation, collisions, and the XML, Window
# and Audio backends that are built (below). Nothing here reads the command line or has a main();
# that is xge/cli/ (xgecli). The test suite links this same library
# (scripts/cmake/tests.cmake), so there is one list of files to keep.
set(ENGINE_SOURCES
	"xge/lib/game/game.cpp"
	"xge/lib/game/goals.cpp"
	"xge/lib/game/cells.cpp"
	"xge/lib/game/outlines.cpp"
	"xge/lib/game/senses.cpp"
	"xge/lib/game/routes.cpp"
	"xge/lib/game/think.cpp"
	"xge/lib/game/holders.cpp"
	"xge/lib/game/undo.cpp"
	"xge/lib/game/views.cpp"
	"xge/lib/game/players.cpp"
	"xge/lib/game/sounds.cpp"
	"xge/lib/game/parts.cpp"
	"xge/lib/engine/folder.cpp"
	"xge/lib/engine/package.cpp"
	"xge/lib/engine/partnames.cpp"
	"xge/lib/engine/playedby.cpp"
	"xge/lib/engine/playedhere.cpp"
	"xge/lib/engine/talk.cpp"
	"xge/lib/engine/testplay.cpp"
	"xge/lib/engine/tests.cpp"
	"xge/lib/engine/ahead.cpp"
	"xge/lib/engine/workers.cpp"
	"xge/lib/engine/engine.cpp"
	"xge/lib/engine/coverage.cpp"
	"xge/lib/engine/log.cpp"
	"xge/lib/engine/playtest.cpp"
	"xge/lib/engine/unseen.cpp"
	"xge/lib/engine/work.cpp"
	"xge/lib/engine/backends.cpp"
	"xge/lib/engine/libraries.cpp"
	"xge/lib/engine/memory.cpp"
	"xge/lib/engine/resources.cpp"
	"xge/lib/game/object.cpp"
	"xge/lib/game/states.cpp"
	"xge/lib/picture/color.cpp"
	"xge/lib/picture/bitmap.cpp"
	"xge/lib/picture/svg.cpp"
	"xge/lib/picture/image.cpp"
	"xge/lib/picture/font.cpp"
	"xge/lib/picture/page.cpp"
	"xge/lib/game/asking.cpp"
	"xge/lib/game/menus.cpp"
	"xge/lib/game/talks.cpp"
	"xge/lib/game/things.cpp"
	"xge/lib/game/wordlist.cpp"
	"xge/lib/game/orders.cpp"
	"xge/lib/picture/shapes.cpp"
	"xge/lib/picture/outline.cpp"
	"xge/lib/engine/keys.cpp"
	"xge/lib/load/spelling.cpp"
	"xge/lib/load/tests.cpp"
	"xge/lib/load/merge.cpp"
	"xge/lib/load/xml.cpp"
	"xge/lib/load/file.cpp"
	"xge/lib/load/pack.cpp"
	"xge/lib/load/reading.cpp"
	"xge/lib/xml/document.cpp"
	"xge/lib/xml/text.cpp"
	"xge/lib/load/xsd.cpp"
	"xge/lib/load/build.cpp"
	"xge/lib/load/conditions.cpp"
	"xge/lib/load/places.cpp"
	"xge/lib/load/pictures.cpp"
	"xge/lib/load/expr.cpp"
	"xge/lib/load/check.cpp"
	"xge/lib/load/calc.cpp"
	"xge/lib/game/scenes.cpp"
	"xge/lib/game/command.cpp"
	"xge/lib/play/geometry.cpp"
	"xge/lib/play/verbs.cpp"
	"xge/lib/play/frame.cpp"
	"xge/lib/play/moves.cpp"
	"xge/lib/play/nearby.cpp"
	"xge/lib/play/swept.cpp"
	"xge/lib/play/stepped.cpp"
	"xge/lib/play/ripple.cpp"
	"xge/lib/play/search.cpp"
	"xge/lib/play/solver.cpp"
	"xge/lib/play/solvers/own.cpp"
	"xge/lib/play/bodies.cpp"
	"xge/lib/play/chasing.cpp"
	"xge/lib/play/round.cpp"
	"xge/lib/play/light.cpp"
	"xge/lib/play/particles.cpp"
	"xge/lib/game/particles.cpp"
	"xge/lib/load/particles.cpp"
	"xge/lib/play/seeing.cpp"
	"xge/lib/play/steps.cpp"
	"xge/lib/play/whole.cpp"
	"xge/lib/play/physics.cpp"
	"xge/lib/play/sums.cpp"
	"xge/lib/play/ticks.cpp"
	"xge/lib/play/maze.cpp"
	"xge/lib/play/fields.cpp"
	"xge/lib/game/random.cpp"
	"xge/lib/game/warning.cpp"
	"xge/lib/play/collision.cpp"
	"xge/lib/play/executor.cpp"
	"xge/lib/window/window.cpp"
	"xge/lib/window/factory.cpp"
	"xge/lib/window/null.cpp"
	"xge/lib/window/painter.cpp"
	"xge/lib/window/picture.cpp"
	"xge/lib/window/view.cpp"
	"xge/lib/audio/sound.cpp"
	"xge/lib/audio/voice.cpp"
	"xge/lib/audio/wave.cpp"
	"xge/lib/audio/file.cpp"
	"xge/lib/audio/decoders.cpp"
	"xge/lib/audio/audio.cpp"
)

set(ENGINE_HEADERS
	"xge/lib/game/game.h"
	"xge/lib/engine/folder.h"
	"xge/lib/engine/package.h"
	"xge/lib/engine/played.h"
	"xge/lib/engine/talk.h"
	"xge/lib/engine/testplay.h"
	"xge/lib/engine/tests.h"
	"xge/lib/load/pack.h"
	"xge/lib/engine/engine.h"
	"xge/lib/engine/coverage.h"
	"xge/lib/engine/log.h"
	"xge/lib/engine/playtest.h"
	"xge/lib/engine/unseen.h"
	"xge/lib/engine/work.h"
	"xge/lib/game/event.h"
	"xge/lib/game/warning.h"
	"xge/lib/engine/libraries.h"
	"xge/lib/engine/memory.h"
	"xge/lib/game/object.h"
	"xge/lib/game/states.h"
	"xge/lib/game/condition.h"
	"xge/lib/game/scenes.h"
	"xge/lib/game/name.h"
	"xge/lib/game/words.h"
	"xge/lib/game/think.h"
	"xge/lib/game/cells.h"
	"xge/lib/game/few.h"
	"xge/lib/game/holders.h"
	"xge/lib/game/undo.h"
	"xge/lib/game/views.h"
	"xge/lib/game/players.h"
	"xge/lib/game/sounds.h"
	"xge/lib/game/variables.h"
	"xge/lib/game/store.h"
	"xge/lib/game/parts.h"
	"xge/lib/game/types.h"
	"xge/lib/picture/color.h"
	"xge/lib/picture/bitmap.h"
	"xge/lib/picture/svg.h"
	"xge/lib/picture/font.h"
	"xge/lib/picture/page.h"
	"xge/lib/picture/embedded.h"
	"xge/lib/picture/shapes.h"
	"xge/lib/picture/outline.h"
	"xge/lib/engine/keys.h"
	"xge/lib/engine/resources.h"
	"xge/lib/load/spelling.h"
	"xge/lib/load/tests.h"
	"xge/lib/load/merge.h"
	"xge/lib/load/steps.h"
	"xge/lib/load/xml.h"
	"xge/lib/load/reading.h"
	"xge/lib/load/places.h"
	"xge/lib/xml/document.h"
	"xge/lib/load/xsd.h"
	"xge/lib/game/computer.h"
	"xge/lib/game/data.h"
	"xge/lib/load/expr.h"
	"xge/lib/load/check.h"
	"xge/lib/load/calc.h"
	"xge/lib/game/command.h"
	"xge/lib/play/geometry.h"
	"xge/lib/play/numbers.h"
	"xge/lib/play/verbs.h"
	"xge/lib/play/frame.h"
	"xge/lib/play/moves.h"
	"xge/lib/play/nearby.h"
	"xge/lib/play/search.h"
	"xge/lib/play/solver.h"
	"xge/lib/play/solvers/own.h"
	"xge/lib/play/bodies.h"
	"xge/lib/play/steps.h"
	"xge/lib/play/physics.h"
	"xge/lib/play/maze.h"
	"xge/lib/game/random.h"
	"xge/lib/play/collision.h"
	"xge/lib/play/executor.h"
	"xge/lib/window/window.h"
	"xge/lib/window/null.h"
	"xge/lib/window/painter.h"
	"xge/lib/window/picture.h"
	"xge/lib/window/view.h"
	"xge/lib/audio/sound.h"
	"xge/lib/audio/voice.h"
	"xge/lib/audio/wave.h"
	"xge/lib/audio/file.h"
	"xge/lib/audio/decoders.h"
	"xge/lib/audio/audio.h"
)

# The backends that are built (options.cmake), each a pair of files named after
# it in the folder of its kind (window/sfml.cpp). SFML 3, raylib and SDL2 give a window and a sound backend; OpenGL and
# Vulkan and Direct3D a window only. The Direct3D windows share one Win32 window (window/win32.cpp), and
# OpenGL and Vulkan their GLFW keys and pads (window/glfw.cpp).
foreach(backend IN ITEMS xerces tinyxml2 pugixml rapidxml)
	string(TOUPPER ${backend} upper)
	if (XGE_WITH_${upper})
		list(APPEND ENGINE_SOURCES "xge/lib/xml/${backend}.cpp")
		list(APPEND ENGINE_HEADERS "xge/lib/xml/${backend}.h")
	endif()
endforeach()

foreach(library IN ITEMS box2d chipmunk)
	string(TOUPPER ${library} upper)
	if (XGE_WITH_${upper})
		list(APPEND ENGINE_SOURCES "xge/lib/play/solvers/${library}.cpp")
		list(APPEND ENGINE_HEADERS "xge/lib/play/solvers/${library}.h")
	endif()
endforeach()

foreach(backend IN ITEMS sfml raylib sdl2 opengl vulkan direct3d9 direct3d10 direct3d11 direct3d12)
	string(TOUPPER ${backend} upper)
	if (backend STREQUAL "sfml")
		set(upper SFML3)
	endif()

	if (XGE_WITH_${upper})
		list(APPEND ENGINE_SOURCES "xge/lib/window/${backend}.cpp")
		list(APPEND ENGINE_HEADERS "xge/lib/window/${backend}.h")

		if (NOT backend MATCHES "^(opengl|vulkan|direct3d)")
			list(APPEND ENGINE_SOURCES "xge/lib/audio/${backend}.cpp")
			list(APPEND ENGINE_HEADERS "xge/lib/audio/${backend}.h")
		endif()
	endif()
endforeach()

if (XGE_WITH_OPENGL OR XGE_WITH_VULKAN)
	list(APPEND ENGINE_SOURCES "xge/lib/window/glfw.cpp")
	list(APPEND ENGINE_HEADERS "xge/lib/window/glfw.h")
endif()

if (XGE_WITH_DIRECT3D9 OR XGE_WITH_DIRECT3D10 OR XGE_WITH_DIRECT3D11 OR XGE_WITH_DIRECT3D12)
	list(APPEND ENGINE_SOURCES "xge/lib/window/win32.cpp")
	list(APPEND ENGINE_HEADERS "xge/lib/window/win32.h")
endif()

# The verbs: a file each in xge/lib/verbs/, listed in its all.cpp. They are
# small, so they are compiled as one.
file(GLOB ENGINE_VERBS CONFIGURE_DEPENDS "xge/lib/verbs/*.cpp")
list(APPEND ENGINE_SOURCES ${ENGINE_VERBS})
list(APPEND ENGINE_HEADERS "xge/lib/verbs/verb.h")
set_source_files_properties(${ENGINE_VERBS} PROPERTIES UNITY_GROUP verbs)

# The engine's two fonts, in the programs as bytes (picture/embedded.h).
set(XGE_FONTS "${CMAKE_CURRENT_SOURCE_DIR}/xge/lib/picture/fonts")
set(XGE_EMBEDDED "${CMAKE_CURRENT_BINARY_DIR}/embedded/fonts.cpp")
add_custom_command(
	OUTPUT "${XGE_EMBEDDED}"
	COMMAND ${CMAKE_COMMAND} "-DFONTS=${XGE_FONTS}" "-DOUTPUT=${XGE_EMBEDDED}" -P "${CMAKE_CURRENT_SOURCE_DIR}/scripts/cmake/embed.cmake"
	DEPENDS
		"${XGE_FONTS}/tuffy.ttf"
		"${XGE_FONTS}/pressstart2p.ttf"
		"${XGE_FONTS}/pressstart2p-ofl.txt"
		"${CMAKE_CURRENT_SOURCE_DIR}/scripts/cmake/embed.cmake"
	COMMENT "Writing the fonts into the engine"
	VERBATIM)
list(APPEND ENGINE_SOURCES "${XGE_EMBEDDED}")

# The MP3 and Ogg decoders' own code (audio/decoders.cpp): not this project's
# to fix, so compiled with no warnings, as a fetched library's sources are.
if (MSVC)
	set_source_files_properties("xge/lib/audio/decoders.cpp" PROPERTIES COMPILE_OPTIONS "/W0")
else()
	set_source_files_properties("xge/lib/audio/decoders.cpp" PROPERTIES COMPILE_OPTIONS "-w")
endif()

target_sources(xgelib PRIVATE
	${ENGINE_SOURCES}
	${ENGINE_HEADERS}
)
set_target_properties(xgelib PROPERTIES UNITY_BUILD ON UNITY_BUILD_MODE GROUP)

include(scripts/cmake/executables.cmake)

if (XGE_COUNT)
	include(scripts/cmake/count.cmake)
endif()

if (BUILD_TESTING)
	include(scripts/cmake/tests.cmake)
endif()

# The fetched libraries out of the way in an IDE (dependencies.cmake).
xge_fold_fetched_targets("${CMAKE_SOURCE_DIR}")
