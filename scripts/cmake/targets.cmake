# targets.cmake
# XML Game Engine
# author: beefviper
# date: Feb 6, 2026

# xgelib is the engine library. The third-party libraries below are
# PUBLIC because the engine's own headers include theirs (xml/xerces.h
# includes Xerces, window/sfml.h includes SFML, and so on), so anything that includes the engine's headers needs them too.
target_compile_features(xgelib PUBLIC cxx_std_20)

target_include_directories(xgelib PUBLIC xge/lib)

# A computer player's search runs on a thread of its own (game/think.cpp).
find_package(Threads REQUIRED)
target_link_libraries(xgelib PUBLIC Threads::Threads)
# Windows: winmm, so the frame wait can sleep to the millisecond
# (timeBeginPeriod in engine/engine.cpp).
if (WIN32)
	target_link_libraries(xgelib PUBLIC winmm)
endif()

# Only the backends that are built (options.cmake) are linked, and each one
# defines XGE_WITH_<NAME> for the engine and its users: the factories (window/window.cpp,
# audio/audio.cpp, xml/document.cpp) use it to know what they can make, and so does
# anything that asks WindowFactory::available() and its two siblings.
function(xge_backend name)
	target_compile_definitions(xgelib PUBLIC XGE_WITH_${name})
endfunction()

# Xerces: the XML backend with full schema validation (xml/xerces.h).
if (XGE_WITH_XERCES)
	xge_backend(XERCES)
	target_link_libraries(xgelib PUBLIC XercesC::XercesC)
endif()

# SFML 3's window and sound (window/sfml.h, audio/sfml.h). Nothing in the engine
# uses SFML's network module, so it is neither found nor linked. Every game
# draws with one Window backend and plays its sounds with one Audio backend at
# run time (chosen by whichever WindowBackend and AudioBackend Engine is
# constructed with - see window/window.h and audio/audio.h), out of the ones built.
if (XGE_WITH_SFML3)
	xge_backend(SFML3)
	target_link_libraries(xgelib PUBLIC SFML::System
		SFML::Window SFML::Graphics SFML::Audio)
endif()

# Raylib's window and sound - see window/raylib.h and audio/raylib.h.
if (XGE_WITH_RAYLIB)
	xge_backend(RAYLIB)
	target_link_libraries(xgelib PUBLIC raylib)

	# raylib (miniaudio 0.11.21, built with its own MA_NO_* settings) and
	# SFML (0.11.25) each compile miniaudio in. Linked statically, the two
	# copies clash: GCC refuses, and MSVC may keep one for both, laid out for
	# the other. Built here, raylib keeps its miniaudio to itself.
	get_target_property(raylib_imported raylib IMPORTED)
	if (NOT raylib_imported)
		target_compile_definitions(raylib PRIVATE MA_API=static)
	endif()
endif()

# The OpenGL backend (window/opengl.h) is built on GLFW, which raylib is built
# on too: one `glfw` target either way (found, fetched, or raylib's own). It
# calls OpenGL itself (window/opengl.cpp), so it links the system's OpenGL
# library: opengl32 on Windows, libGL on Linux.
if (XGE_WITH_OPENGL)
	xge_backend(OPENGL)
	target_link_libraries(xgelib PUBLIC glfw OpenGL::GL)
endif()

# The Vulkan window (window/vulkan.h): GLFW for the window, volk to reach the
# driver's Vulkan, Khronos's headers. volk is built without looking for Vulkan
# itself, and given the same headers as the engine here.
if (XGE_WITH_VULKAN)
	xge_backend(VULKAN)
	if ("volk" IN_LIST FETCHED_LIBRARIES)
		target_link_libraries(volk PUBLIC Vulkan::Headers)
	endif()
	target_link_libraries(xgelib PUBLIC glfw volk::volk Vulkan::Headers)
endif()

# The Direct3D 11 window (window/direct3d11.h), on Windows only: its libraries
# come with the Windows SDK. d3dcompiler compiles its two small shaders when
# the window opens; xinput reads the pads.
if (XGE_WITH_DIRECT3D11)
	xge_backend(DIRECT3D11)
	target_link_libraries(xgelib PUBLIC d3d11 dxgi d3dcompiler xinput)
endif()

# The Direct3D 9 window (window/direct3d9.h), on Windows only: it draws with
# the fixed pipeline, so it needs no shader compiler; xinput reads the pads.
if (XGE_WITH_DIRECT3D9)
	xge_backend(DIRECT3D9)
	target_link_libraries(xgelib PUBLIC d3d9 xinput)
endif()

# The Direct3D 10 window (window/direct3d10.h), on Windows only: Direct3D 11's
# shape on the older library, with the same two shaders compiled as it opens.
if (XGE_WITH_DIRECT3D10)
	xge_backend(DIRECT3D10)
	target_link_libraries(xgelib PUBLIC d3d10 dxgi d3dcompiler xinput)
endif()

# The Direct3D 12 window (window/direct3d12.h), on Windows only: like Direct3D
# 11 it compiles its shaders when it opens.
if (XGE_WITH_DIRECT3D12)
	xge_backend(DIRECT3D12)
	target_link_libraries(xgelib PUBLIC d3d12 dxgi d3dcompiler xinput)
endif()

# SDL2's window and sound - see window/sdl2.h and audio/sdl2.h.
if (XGE_WITH_SDL2)
	xge_backend(SDL2)
	target_link_libraries(xgelib PUBLIC SDL2::SDL2)
	if (TARGET SDL2::SDL2main)
		target_link_libraries(xgelib PUBLIC SDL2::SDL2main)
	endif()
endif()

# lunasvg is PRIVATE: only picture/svg.cpp uses it, and picture/svg.h speaks in the engine's
# own Bitmap, so nothing that includes the engine's headers needs it. The drawing library
# inside it, plutovg, also reads picture files (picture/image.cpp) and draws text
# (picture/font.cpp) for every window.
target_link_libraries(xgelib PRIVATE lunasvg::lunasvg plutovg::plutovg)
# miniz, the zip library, PRIVATE as well: only engine/package.cpp uses it.
target_link_libraries(xgelib PRIVATE miniz::miniz)
# The MP3 and Ogg decoders, PRIVATE too: only audio/file.cpp and decoders.cpp see them.
target_link_libraries(xgelib PRIVATE xge_dr_libs xge_stb)

# TinyXML2, PugiXML and RapidXML XML backends - see xml/tinyxml2.h/
# xml/pugixml.h/xml/rapidxml.h. Every game parses with one (chosen by whichever
# XmlBackend Game is constructed with - see xml/document.h), out of the ones
# built.
if (XGE_WITH_BOX2D)
	xge_backend(BOX2D)
	target_link_libraries(xgelib PRIVATE box2d::box2d)
endif()

if (XGE_WITH_CHIPMUNK)
	xge_backend(CHIPMUNK)
	target_link_libraries(xgelib PRIVATE unofficial::chipmunk::chipmunk)
endif()

if (XGE_WITH_TINYXML2)
	xge_backend(TINYXML2)
	target_link_libraries(xgelib PUBLIC tinyxml2::tinyxml2)
endif()

if (XGE_WITH_PUGIXML)
	xge_backend(PUGIXML)
	target_link_libraries(xgelib PUBLIC pugixml::pugixml)
endif()

if (XGE_WITH_RAPIDXML)
	xge_backend(RAPIDXML)
	target_link_libraries(xgelib PUBLIC rapidxml::rapidxml)
endif()

# libxslt for xgecli's --generate (xge/cli/source/generate.cpp), and for the tests
# that compile that file in again. XGE_WITH_XSLT is 1 when it was found, so the
# file can say, when it was not, that this program cannot generate.
# XGE_ENGINE_FOLDER is xge/ in the repository: a generated program's engine
# files are copied from xge/lib/ there, not from a copy beside the programs.
function(xge_link_xslt target)
	target_compile_definitions(${target} PRIVATE XGE_ENGINE_FOLDER="${PROJECT_SOURCE_DIR}/xge")
	if (LibXslt_FOUND AND LibXml2_FOUND)
		target_compile_definitions(${target} PRIVATE XGE_WITH_XSLT=1)
		target_link_libraries(${target} PRIVATE LibXslt::LibXslt LibXslt::LibExslt LibXml2::LibXml2)
	else()
		target_compile_definitions(${target} PRIVATE XGE_WITH_XSLT=0)
	endif()
endfunction()
