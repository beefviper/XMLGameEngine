// libraries.cpp
// XML Game Engine
// author: beefviper
// date: Dec 22, 2026

#include "engine/libraries.h"

#include <dr_mp3.h>
#include <lunasvg.h>
#include <miniz.h>
#include <plutovg.h>

#ifdef XGE_WITH_XERCES
#include <xercesc/util/XercesVersion.hpp>
#endif
#ifdef XGE_WITH_SFML3
#include <SFML/Config.hpp>
#endif
#ifdef XGE_WITH_SDL2
#include <SDL_version.h>
#endif
#if defined(XGE_WITH_OPENGL) || defined(XGE_WITH_VULKAN)
#define GLFW_INCLUDE_NONE
#include <GLFW/glfw3.h>
#endif
#ifdef XGE_WITH_VULKAN
#include <volk.h>
#endif
#ifdef XGE_WITH_TINYXML2
#include <tinyxml2.h>
#endif
#ifdef XGE_WITH_PUGIXML
#include <pugixml.hpp>
#endif
// Last: raylib.h names many things without a namespace of its own.
#ifdef XGE_WITH_RAYLIB
#include <raylib.h>
#endif

namespace xge
{
	namespace
	{
		std::string dotted(int major, int minor, int patch)
		{
			return std::to_string(major) + "." + std::to_string(minor) + "." + std::to_string(patch);
		}
	}

	std::vector<Library> libraries()
	{
		std::vector<Library> all;
#ifdef XGE_WITH_SFML3
		all.push_back({ "SFML", dotted(SFML_VERSION_MAJOR, SFML_VERSION_MINOR, SFML_VERSION_PATCH), "https://github.com/SFML/SFML", "window, drawing, keys and sound" });
#endif
#ifdef XGE_WITH_RAYLIB
		all.push_back({ "raylib", RAYLIB_VERSION, "https://github.com/raysan5/raylib", "window, drawing, keys and sound" });
#endif
#ifdef XGE_WITH_SDL2
		all.push_back({ "SDL", dotted(SDL_MAJOR_VERSION, SDL_MINOR_VERSION, SDL_PATCHLEVEL), "https://github.com/libsdl-org/SDL", "window, drawing, keys and sound" });
#endif
#if defined(XGE_WITH_OPENGL) || defined(XGE_WITH_VULKAN)
		all.push_back({ "GLFW", dotted(GLFW_VERSION_MAJOR, GLFW_VERSION_MINOR, GLFW_VERSION_REVISION), "https://github.com/glfw/glfw", "the OpenGL and Vulkan windows, keys and pads" });
#endif
#ifdef XGE_WITH_OPENGL
		all.push_back({ "OpenGL", "", "https://www.khronos.org/opengl/", "drawing" });
#endif
#ifdef XGE_WITH_VULKAN
		all.push_back({ "Vulkan-Headers", dotted(static_cast<int>(VK_API_VERSION_MAJOR(VK_HEADER_VERSION_COMPLETE)), static_cast<int>(VK_API_VERSION_MINOR(VK_HEADER_VERSION_COMPLETE)), VK_HEADER_VERSION), "https://github.com/KhronosGroup/Vulkan-Headers", "drawing with Vulkan" });
		all.push_back({ "volk", std::to_string(VOLK_HEADER_VERSION), "https://github.com/zeux/volk", "reaching the driver's Vulkan" });
#endif
#if defined(XGE_WITH_DIRECT3D9) || defined(XGE_WITH_DIRECT3D10) || defined(XGE_WITH_DIRECT3D11) || defined(XGE_WITH_DIRECT3D12)
		all.push_back({ "Direct3D and XInput", "", "https://learn.microsoft.com/windows/win32/direct3d", "drawing and pads on Windows" });
#endif
#ifdef XGE_WITH_XERCES
		all.push_back({ "Xerces-C++", XERCES_FULLVERSIONDOT, "https://github.com/apache/xerces-c", "reading XML, checked against the schema" });
#endif
#ifdef XGE_WITH_TINYXML2
		all.push_back({ "TinyXML-2", dotted(TINYXML2_MAJOR_VERSION, TINYXML2_MINOR_VERSION, TINYXML2_PATCH_VERSION), "https://github.com/leethomason/tinyxml2", "reading XML" });
#endif
#ifdef XGE_WITH_PUGIXML
		all.push_back({ "pugixml", std::to_string(PUGIXML_VERSION / 1000) + "." + std::to_string(PUGIXML_VERSION % 1000 / 10), "https://github.com/zeux/pugixml", "reading XML" });
#endif
#ifdef XGE_WITH_RAPIDXML
		all.push_back({ "RapidXML", "1.13", "https://github.com/discord/rapidxml", "reading XML" });
#endif
		all.push_back({ "lunasvg", LUNASVG_VERSION_STRING, "https://github.com/sammycage/lunasvg", "drawing SVG pictures" });
		all.push_back({ "plutovg", PLUTOVG_VERSION_STRING, "https://github.com/sammycage/plutovg", "reading picture files, drawing text" });
		all.push_back({ "dr_mp3", DRMP3_VERSION_STRING, "https://github.com/mackron/dr_libs", "reading MP3 sounds" });
		all.push_back({ "miniz", MZ_VERSION, "https://github.com/richgel999/miniz", "reading and writing .xge packages" });
		all.push_back({ "stb_vorbis", "1.25", "https://github.com/nothings/stb", "reading Ogg sounds" });
		return all;
	}
}
