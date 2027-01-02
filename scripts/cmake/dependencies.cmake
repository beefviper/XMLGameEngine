# dependencies.cmake
# XML Game Engine
# author: beefviper
# date: Feb 6, 2026

include(FetchContent)

# Every third-party library follows the same shape: look for it already
# installed (vcpkg or the system) and, if it is not there, FetchContent_Declare
# it from its upstream git repo so FetchContent_MakeAvailable() (below)
# downloads and builds it as part of this build. One macro does it for all of
# them:
#
#   xge_dependency(<name>
#       [WHEN <variable>]               only when it is true (default: always); a
#                                       backend that is not built needs nothing
#       PACKAGE <find_package args>     look for it with find_package(<args> QUIET),
#                                       or
#       HEADER <file>                   with find_path(), for a header-only library
#                                       that has no CMake package (also in a
#                                       folder of its lowercase name)
#       REPO <git url> TAG <tag or commit>
#       [SETTINGS <VARIABLE=VALUE>...]  ON/OFF cache settings for the fetched copy
#       [BROUGHT_BY <library>]          the fetched copy of that library builds this
#                                       one too, so it is not fetched on its own
#       [SOURCES_ONLY]                  do not run the fetched copy's CMakeLists.txt
#       [REQUIRED] [MISSING <text>])
#
# With no REPO it is a system library (OpenGL, Qt): found or not, never fetched.
# Not found, MISSING says what follows from that, and with REQUIRED the configure
# stops there.
#
# <name> is what the messages call it ("Found <name> <version>", the way CMake
# itself says it, with the version when the package reports one; where it was
# found is not said, as that is a different variable for each library) and what
# is passed to FetchContent. It is
# also how the FORCE_LOCAL_<NAME> option (options.cmake) is found: its upper
# case. A library found with PACKAGE leaves <package>_FOUND for the rest of the
# project to check; one found with HEADER leaves <NAME>_INCLUDE_DIRS and
# <NAME>_PACKAGE_FOUND. A macro, not a function, so that those stay set.
macro(xge_dependency name)
	cmake_parse_arguments(XD "REQUIRED;SOURCES_ONLY" "WHEN;HEADER;REPO;TAG;BROUGHT_BY;MISSING" "PACKAGE;SETTINGS" ${ARGN})
	string(TOUPPER "${name}" XD_UPPER)
	unset(XD_PACKAGE_NAME) # a macro's variables outlive the call: not the last library's

	set(XD_ENABLED TRUE)
	if (DEFINED XD_WHEN)
		if (NOT ${XD_WHEN})
			set(XD_ENABLED FALSE)
		endif()
	endif()

	if (XD_ENABLED)
		# Look for it.
		set(XD_FOUND FALSE)

		if (XD_HEADER)
			set(XD_VARIABLE ${XD_UPPER}_INCLUDE_DIRS)

			if (FORCE_LOCAL_${XD_UPPER})
				unset(${XD_VARIABLE} CACHE)
			else()
				# vcpkg puts a header-only library's header in a folder named
				# for it (include/rapidxml/rapidxml.hpp), so that is looked in too.
				string(TOLOWER "${name}" XD_LOWER)
				find_path(${XD_VARIABLE} "${XD_HEADER}" PATH_SUFFIXES "${XD_LOWER}")
			endif()

			if (${XD_VARIABLE})
				set(XD_FOUND TRUE)
				set(${XD_UPPER}_PACKAGE_FOUND TRUE)
				# A header has no package to give its version, but may say it
				# near the top ("// Version 1.13", as RapidXML's does).
				unset(XD_HEADER_VERSION)
				file(STRINGS "${${XD_VARIABLE}}/${XD_HEADER}" XD_VERSION_LINE REGEX "Version [0-9]+(\\.[0-9]+)*" LIMIT_COUNT 1)
				if (XD_VERSION_LINE MATCHES "Version ([0-9]+(\\.[0-9]+)*)")
					set(XD_HEADER_VERSION "${CMAKE_MATCH_1}")
				endif()
			endif()

			set(XD_VERB "download it locally")
		else()
			list(GET XD_PACKAGE 0 XD_PACKAGE_NAME)

			if (NOT FORCE_LOCAL_${XD_UPPER})
				find_package(${XD_PACKAGE} QUIET)
			endif()

			if (${XD_PACKAGE_NAME}_FOUND)
				set(XD_FOUND TRUE)
			endif()

			set(XD_VERB "download and build it locally")
		endif()

		# Say what was found, or fetch it.
		if (XD_FOUND)
			# The version, as the sanity check it is: the copy found can be older
			# than the tag pinned below. Not every library says (OpenGL's version
			# is the driver's, known only when a window opens), and then there
			# is just the name.
			if (XD_PACKAGE_NAME AND ${XD_PACKAGE_NAME}_VERSION)
				message(STATUS "Found ${name} ${${XD_PACKAGE_NAME}_VERSION}")
			elseif (XD_HEADER AND XD_HEADER_VERSION)
				message(STATUS "Found ${name} ${XD_HEADER_VERSION}")
			else()
				message(STATUS "Found ${name}")
			endif()
		elseif (NOT XD_REPO)
			if (XD_REQUIRED)
				message(FATAL_ERROR "${name} not found: ${XD_MISSING}")
			else()
				message(STATUS "${name} not found, ${XD_MISSING}")
			endif()
		elseif (XD_BROUGHT_BY AND "${XD_BROUGHT_BY}" IN_LIST FETCHED_LIBRARIES)
			message(STATUS "${name} not found, and neither is ${XD_BROUGHT_BY}: the ${XD_BROUGHT_BY} built here brings its own.")
		else()
			message(STATUS "${name} not found, using FetchContent to ${XD_VERB}.")

			# SYSTEM: what the library's targets say about their include
			# directories are system include directories to everything that links
			# them, so no warning is ever reported from its headers.
			# A folder that is not there has no CMakeLists.txt to run.
			set(XD_SUBDIRECTORY)
			if (XD_SOURCES_ONLY)
				set(XD_SUBDIRECTORY SOURCE_SUBDIR sources-only)
			endif()
			FetchContent_Declare(${name}
				GIT_REPOSITORY ${XD_REPO}
				GIT_TAG ${XD_TAG}
				${XD_SUBDIRECTORY}
				EXCLUDE_FROM_ALL
				SYSTEM)

			list(APPEND FETCHED_LIBRARIES ${name})

			foreach(XD_SETTING IN LISTS XD_SETTINGS)
				string(REPLACE "=" ";" XD_PAIR "${XD_SETTING}")
				list(GET XD_PAIR 0 XD_SETTING_NAME)
				list(GET XD_PAIR 1 XD_SETTING_VALUE)
				set(${XD_SETTING_NAME} ${XD_SETTING_VALUE} CACHE BOOL "Set for the ${name} fetched by xge_dependency" FORCE)
			endforeach()
		endif()
	endif()
endmacro()

# Only the libraries of the backends that are built (options.cmake) are found
# or fetched: the engine itself needs lunasvg, miniz and the two
# sound decoders, and nothing else.
xge_dependency(XercesC WHEN XGE_WITH_XERCES
	PACKAGE XercesC
	REPO https://github.com/apache/xerces-c.git TAG v3.3.0)

# SFML's network module is not asked for: nothing in the engine uses it, and it
# is the part that needs a TLS library and libssh2 built beside it.
xge_dependency(SFML WHEN XGE_WITH_SFML3
	PACKAGE SFML 3 COMPONENTS System Window Graphics Audio
	REPO https://github.com/SFML/SFML.git TAG 3.1.0
	SETTINGS SFML_BUILD_FROM_SOURCE=ON SFML_USE_SYSTEM_DEPS=OFF SFML_BUILD_NETWORK=OFF)

xge_dependency(raylib WHEN XGE_WITH_RAYLIB
	PACKAGE raylib
	REPO https://github.com/raysan5/raylib.git TAG 5.5)

# The OpenGL backend (window/opengl.cpp) calls OpenGL itself: the system's
# library, part of every platform's SDK, so it is only ever found, never fetched.
# It also uses GLFW for its window and keyboard (window/opengl.h), which raylib is
# built on too: vcpkg installs it for raylib, and a raylib built from source brings
# its own `glfw` target.
xge_dependency(OpenGL WHEN XGE_WITH_OPENGL
	PACKAGE OpenGL
	# (No semicolon in a MISSING text: it would split the argument.)
	REQUIRED MISSING "the OpenGL backend needs the system's OpenGL (opengl32 comes with Windows, and on Linux install libgl-dev), or leave it out with -DXGE_WITH_OPENGL=OFF.")

# Vulkan (window/vulkan.cpp) opens its window with GLFW as well.
set(XGE_NEEDS_GLFW OFF)
if (XGE_WITH_OPENGL OR XGE_WITH_VULKAN)
	set(XGE_NEEDS_GLFW ON)
endif()

xge_dependency(GLFW WHEN XGE_NEEDS_GLFW
	PACKAGE glfw3
	REPO https://github.com/glfw/glfw.git TAG 3.4
	BROUGHT_BY raylib
	SETTINGS GLFW_BUILD_EXAMPLES=OFF GLFW_BUILD_TESTS=OFF GLFW_BUILD_DOCS=OFF GLFW_INSTALL=OFF)

xge_dependency(SDL2 WHEN XGE_WITH_SDL2
	PACKAGE SDL2
	REPO https://github.com/libsdl-org/SDL.git TAG release-2.30.9)

# Any 10 or 11 works: the wrapper uses a handful of calls that did not change, and
# the suite passes against both (11 only changed internal containers). No version
# is asked of find_package on purpose: TinyXML2's package is SameMajorVersion, so
# `10` refuses 11, `11` refuses 10, and a range across the two (10...<12) is
# refused by both, finding nothing at all. The pin is for the copy that is fetched.
# Its own xmltest is registered with ctest whenever BUILD_TESTING is on, but it
# is EXCLUDE_FROM_ALL here, so never built: ctest would list it as a failure.
xge_dependency(TinyXML2 WHEN XGE_WITH_TINYXML2
	PACKAGE tinyxml2
	REPO https://github.com/leethomason/tinyxml2.git TAG 11.0.0
	SETTINGS tinyxml2_BUILD_TESTING=OFF)

xge_dependency(PugiXML WHEN XGE_WITH_PUGIXML
	PACKAGE pugixml
	REPO https://github.com/zeux/pugixml.git TAG v1.16)

# RapidXML has no official CMake package to find, so its header is looked for
# with find_path (HEADER), and it is pinned by commit rather than a tag: upstream (the
# discord/rapidxml mirror of the last released 1.13, the version this project's
# own xml/rapidxml.cpp is written against) has never cut a tagged release. It is
# header-only with no CMakeLists.txt of its own, so unlike this project's other
# fetched libraries it is not add_subdirectory()'d by FetchContent_MakeAvailable
# below: see the rapidxml::rapidxml target synthesized after it instead.
xge_dependency(RapidXML WHEN XGE_WITH_RAPIDXML
	HEADER rapidxml.hpp
	REPO https://github.com/discord/rapidxml.git TAG 2ae4b2888165a393dfb6382168825fddf00c27b9)

# Box2D and Chipmunk2D play a game's bodies in place of our own solver
# (play/solvers/), to see what ours ought to do and to cost. Box2D 3 is another
# library than 2, so the version is asked for. Chipmunk2D has no CMake package of
# its own, but vcpkg adds one and calls it unofficial-chipmunk. Fetched, only its
# sources are wanted: its own CMakeLists.txt builds a file that no longer compiles
# on Linux, so the target is made below. With vcpkg: vcpkg install box2d chipmunk
xge_dependency(box2d WHEN XGE_WITH_BOX2D
	PACKAGE box2d 3.1
	REPO https://github.com/erincatto/box2d.git TAG v3.1.1)

xge_dependency(Chipmunk WHEN XGE_WITH_CHIPMUNK
	PACKAGE unofficial-chipmunk
	REPO https://github.com/slembcke/Chipmunk2D.git TAG Chipmunk-7.0.3
	SOURCES_ONLY)

# lunasvg draws the SVG files an <svg> sprite names (xge/lib/picture/svg.cpp). It is
# the engine's own tool, not a Window backend: only picture/svg.cpp includes it, and
# what it draws goes to every backend as an ordinary picture. The plutovg
# library it draws with comes along inside it. With vcpkg: vcpkg install lunasvg
xge_dependency(lunasvg
	PACKAGE lunasvg
	REPO https://github.com/sammycage/lunasvg.git TAG v3.5.0
	SETTINGS LUNASVG_BUILD_EXAMPLES=OFF PLUTOVG_BUILD_EXAMPLES=OFF)

# The decoders of a recording's MP3 and Ogg files (xge/lib/audio/file.cpp and
# decoders.cpp): dr_mp3 and stb_vorbis, each one public domain file (or MIT-0
# and MIT), with no CMake package of their own. Like RapidXML, a header found
# on the system is used, else the repository is fetched; targets are made for
# them below. With vcpkg: vcpkg install drlibs stb
xge_dependency(dr_libs
	HEADER dr_mp3.h
	REPO https://github.com/mackron/dr_libs.git TAG mp3-0.7.4)
xge_dependency(stb
	HEADER stb_vorbis.c
	REPO https://github.com/nothings/stb.git TAG 21866938dc8288aec83f31bb02e655a0d3847cd7)

# miniz reads and writes the zip a packed game is (xge/lib/engine/package.cpp).
# With vcpkg: vcpkg install miniz
xge_dependency(miniz
	PACKAGE miniz
	REPO https://github.com/richgel999/miniz.git TAG 3.1.2
	SETTINGS BUILD_EXAMPLES=OFF BUILD_TESTS=OFF BUILD_FUZZERS=OFF INSTALL_PROJECT=OFF)
# Its CMakeLists.txt asks for the compiler's whole command line to be printed.
set(CMAKE_PROJECT_miniz_INCLUDE "${CMAKE_CURRENT_LIST_DIR}/quiet.cmake")

# Qt 6 is only for xgegui (xge/gui/); nothing in the engine library uses it. Unlike
# everything above it is found, never fetched: building Qt from source is not
# something a configure step should do. Without it xgegui is left out and the
# rest builds as before. With vcpkg: vcpkg install qtbase[widgets]
xge_dependency(Qt6
	PACKAGE Qt6 COMPONENTS Widgets
	MISSING "xgegui will not be built (install qtbase with the widgets feature).")

# The Vulkan backend needs no Vulkan SDK: Khronos's headers to build with, and
# volk, which finds the graphics driver's own Vulkan library (vulkan-1.dll,
# libvulkan.so.1) when the window opens, so nothing links against Vulkan. Its
# two small shaders are written into window/vulkan.cpp already compiled.
#
# It comes after Qt: Qt (and CMake's own FindVulkan) may already have made
# a Vulkan::Headers target from the headers it found, and then that is used.
set(XGE_NEEDS_VULKAN_HEADERS OFF)
if (XGE_WITH_VULKAN AND NOT TARGET Vulkan::Headers)
	set(XGE_NEEDS_VULKAN_HEADERS ON)
endif()

xge_dependency(VulkanHeaders WHEN XGE_NEEDS_VULKAN_HEADERS
	PACKAGE VulkanHeaders
	REPO https://github.com/KhronosGroup/Vulkan-Headers.git TAG vulkan-sdk-1.4.341.0)

xge_dependency(volk WHEN XGE_WITH_VULKAN
	PACKAGE volk
	REPO https://github.com/zeux/volk.git TAG vulkan-sdk-1.4.341.0
	SETTINGS VOLK_PULL_IN_VULKAN=OFF)

# libxslt runs the stylesheets that turn a game into a program (xgecli
# --generate, xge/cli/source/generate.cpp); it is built on libxml2, and EXSLT (part
# of it) lets one stylesheet write several files. Only xgecli uses it, and it is
# found, never fetched: without it xgecli is built without --generate. With
# vcpkg: vcpkg install libxslt (Linux: libxslt1-dev).
xge_dependency(LibXml2
	PACKAGE LibXml2
	MISSING "xgecli will be built without --generate (install libxml2 and libxslt).")

xge_dependency(LibXslt
	PACKAGE LibXslt
	MISSING "xgecli will be built without --generate (install libxslt).")

# Compiles a fetched library's own sources with no warnings at all (the targets
# of its directory and of every directory below it): they are not this
# project's code to fix, and the warning levels of xge_warnings (platform.cmake)
# are not for them. GCC and Clang take -w after whatever else the library asks
# for; MSVC answers a second /W level with D9025 ("overriding /W4 with /W0"),
# so there only the targets known to set none are given /W0 (xerces-c and
# lunasvg's two), and a library that sets its own level keeps it.
set(XGE_MSVC_SILENCED_TARGETS xerces-c lunasvg plutovg)

function(xge_silence_directory directory)
	get_property(targets DIRECTORY "${directory}" PROPERTY BUILDSYSTEM_TARGETS)

	foreach(target IN LISTS targets)
		get_target_property(type ${target} TYPE)
		if (NOT type MATCHES "^(STATIC_LIBRARY|SHARED_LIBRARY|MODULE_LIBRARY|OBJECT_LIBRARY|EXECUTABLE)$")
			continue()
		endif()

		if (MSVC)
			if (target IN_LIST XGE_MSVC_SILENCED_TARGETS)
				target_compile_options(${target} PRIVATE /W0)
			endif()
		else()
			target_compile_options(${target} PRIVATE -w)
		endif()
	endforeach()

	get_property(subdirectories DIRECTORY "${directory}" PROPERTY SUBDIRECTORIES)
	foreach(subdirectory IN LISTS subdirectories)
		xge_silence_directory("${subdirectory}")
	endforeach()
endfunction()

# A library may still ask for a CMake so old (miniz: 3.5) that a new one warns
# of it. It is read as if it asked for 3.10, which is what stops the warning.
set(CMAKE_POLICY_VERSION_MINIMUM 3.10)

if (FETCHED_LIBRARIES)
	FetchContent_MakeAvailable(${FETCHED_LIBRARIES})

	foreach(library IN LISTS FETCHED_LIBRARIES)
		FetchContent_GetProperties(${library} SOURCE_DIR library_source_dir)

		# RapidXML has no CMakeLists.txt and so no directory of its own to look at,
		# and Chipmunk's is not used.
		if (EXISTS "${library_source_dir}/CMakeLists.txt" AND NOT library STREQUAL "Chipmunk")
			xge_silence_directory("${library_source_dir}")
		endif()
	endforeach()
endif()

# Chipmunk2D fetched, under the name vcpkg's package gives it. Without its solver
# of many threads, which needs headers Linux has dropped.
if (XGE_WITH_CHIPMUNK AND NOT TARGET unofficial::chipmunk::chipmunk)
	file(GLOB chipmunk_sources "${chipmunk_SOURCE_DIR}/src/*.c")
	list(FILTER chipmunk_sources EXCLUDE REGEX "cpHastySpace")
	add_library(chipmunk STATIC EXCLUDE_FROM_ALL ${chipmunk_sources})
	add_library(unofficial::chipmunk::chipmunk ALIAS chipmunk)
	target_include_directories(chipmunk SYSTEM PUBLIC "${chipmunk_SOURCE_DIR}/include")
	set_target_properties(chipmunk PROPERTIES POSITION_INDEPENDENT_CODE ON FOLDER "CMakeFetchedLibraries")
	target_compile_definitions(chipmunk PRIVATE $<$<NOT:$<CONFIG:Debug>>:NDEBUG>)
	target_compile_options(chipmunk PRIVATE $<IF:$<C_COMPILER_ID:MSVC>,/W0,-w>)
endif()

# RapidXML (see above) has no upstream CMakeLists.txt, so nothing above
# already defined a rapidxml::rapidxml target the way FetchContent_MakeAvailable
# did for every other fetched library - synthesize a plain INTERFACE target
# (add_library(rapidxml INTERFACE ...) + an ALIAS), pointed at whichever
# include dir was found above - a system install (RAPIDXML_PACKAGE_FOUND)
# or the FetchContent source dir (rapidxml_SOURCE_DIR).
if (XGE_WITH_RAPIDXML AND NOT TARGET rapidxml::rapidxml)
	add_library(rapidxml INTERFACE)
	add_library(rapidxml::rapidxml ALIAS rapidxml)

	if (RAPIDXML_PACKAGE_FOUND)
		target_include_directories(rapidxml SYSTEM INTERFACE ${RAPIDXML_INCLUDE_DIRS})
	else()
		target_include_directories(rapidxml SYSTEM INTERFACE ${rapidxml_SOURCE_DIR})
	endif()
endif()

# dr_mp3 and stb_vorbis, the same way: an INTERFACE target pointed at where
# the header was found or fetched.
foreach(decoder IN ITEMS dr_libs stb)
	string(TOUPPER "${decoder}" decoder_upper)
	if (NOT TARGET xge_${decoder})
		add_library(xge_${decoder} INTERFACE)
		if (${decoder_upper}_PACKAGE_FOUND)
			target_include_directories(xge_${decoder} SYSTEM INTERFACE ${${decoder_upper}_INCLUDE_DIRS})
		else()
			target_include_directories(xge_${decoder} SYSTEM INTERFACE ${${decoder}_SOURCE_DIR})
		endif()
	endif()
endforeach()

# miniz fetched has no miniz::miniz of its own, and puts its programs' and
# DLL's folder in its sources: with the other libraries instead.
if (NOT TARGET miniz::miniz)
	add_library(miniz::miniz ALIAS miniz)
	set_target_properties(miniz PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${XGE_LIBRARY_DIR}")
endif()

# raylib's own CMake exports a plain `raylib` target (not namespaced) either
# way (found or fetched) - nothing to alias. SDL2 modern
# enough to be pinned above all define their own SDL2::SDL2-style ALIAS
# targets from either path too; the defensive alias below only covers an
# older/nonstandard find_package result that doesn't.
if (XGE_WITH_SDL2 AND SDL2_FOUND AND NOT TARGET SDL2::SDL2 AND TARGET SDL2)
	add_library(SDL2::SDL2 ALIAS SDL2)
endif()

if(XGE_WITH_XERCES AND NOT TARGET XercesC::XercesC)
	add_library(XercesC::XercesC ALIAS xerces-c)
endif()

# Every target of a fetched library, in one folder of the IDE's project list
# (Visual Studio's "solution folder"), CMakeFetchedLibraries, beside CMake's
# own CMakePredefinedTargets. A library that sorts its targets into folders
# of its own keeps them, inside it. Called at the end of the top
# CMakeLists.txt, once every library is fetched: the project adds no
# subdirectory of its own, so every one is a fetched library's.
function(xge_fold_fetched_targets directory)
	get_property(subdirectories DIRECTORY "${directory}" PROPERTY SUBDIRECTORIES)
	foreach(subdirectory IN LISTS subdirectories)
		get_property(targets DIRECTORY "${subdirectory}" PROPERTY BUILDSYSTEM_TARGETS)
		foreach(target IN LISTS targets)
			get_target_property(folder ${target} FOLDER)
			if (folder)
				set_target_properties(${target} PROPERTIES FOLDER "CMakeFetchedLibraries/${folder}")
			else()
				set_target_properties(${target} PROPERTIES FOLDER "CMakeFetchedLibraries")
			endif()
		endforeach()
		xge_fold_fetched_targets("${subdirectory}")
	endforeach()
endfunction()
