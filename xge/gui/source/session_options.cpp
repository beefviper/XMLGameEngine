// session_options.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#include "session_options.h"

#include <QCoreApplication>

namespace xge
{
	// Only what the program was built with is offered (options.cmake): in a
	// default build each dropdown has the one library, and the Qt renderer for
	// video, which is part of the application and needs none.
	const std::vector<VideoBackend>& allVideoBackends()
	{
		static const std::vector<VideoBackend> all = []
		{
			std::vector<VideoBackend> built{ VideoBackend::Qt };
			for (const VideoBackend backend : { VideoBackend::SFML3, VideoBackend::SDL2, VideoBackend::Raylib, VideoBackend::OpenGL, VideoBackend::Vulkan, VideoBackend::Direct3D9, VideoBackend::Direct3D10, VideoBackend::Direct3D11, VideoBackend::Direct3D12 })
			{
				if (WindowFactory::available(libraryBackend(backend))) { built.push_back(backend); }
			}
			return built;
		}();
		return all;
	}

	const std::vector<XmlBackend>& allXmlBackends()
	{
		static const std::vector<XmlBackend> all = XmlDocumentFactory::availableBackends();
		return all;
	}

	const std::vector<AudioBackend>& allAudioBackends()
	{
		static const std::vector<AudioBackend> all = AudioFactory::availableBackends();
		return all;
	}

	QString videoBackendTitle(VideoBackend backend)
	{
		switch (backend)
		{
		case VideoBackend::SFML3:  return QCoreApplication::translate("xge", "SFML 3");
		case VideoBackend::SDL2:   return QCoreApplication::translate("xge", "SDL2");
		case VideoBackend::Raylib: return QCoreApplication::translate("xge", "raylib");
		case VideoBackend::OpenGL: return QCoreApplication::translate("xge", "OpenGL (GLFW)");
		case VideoBackend::Vulkan: return QCoreApplication::translate("xge", "Vulkan (GLFW)");
		case VideoBackend::Direct3D9: return QCoreApplication::translate("xge", "Direct3D 9");
		case VideoBackend::Direct3D10: return QCoreApplication::translate("xge", "Direct3D 10");
		case VideoBackend::Direct3D11: return QCoreApplication::translate("xge", "Direct3D 11");
		case VideoBackend::Direct3D12: return QCoreApplication::translate("xge", "Direct3D 12");
		case VideoBackend::Qt:     return QCoreApplication::translate("xge", "Qt (built in)");
		}

		return QString();
	}

	QString xmlBackendTitle(XmlBackend backend)
	{
		switch (backend)
		{
		case XmlBackend::Xerces:   return QCoreApplication::translate("xge", "Xerces");
		case XmlBackend::TinyXml2: return QCoreApplication::translate("xge", "TinyXML2");
		case XmlBackend::PugiXml:  return QCoreApplication::translate("xge", "PugiXML");
		case XmlBackend::RapidXml: return QCoreApplication::translate("xge", "RapidXML");
		}

		return QString();
	}

	QString audioBackendTitle(AudioBackend backend)
	{
		switch (backend)
		{
		case AudioBackend::SFML3:  return QCoreApplication::translate("xge", "SFML 3");
		case AudioBackend::Raylib: return QCoreApplication::translate("xge", "raylib");
		case AudioBackend::SDL2:   return QCoreApplication::translate("xge", "SDL2");
		case AudioBackend::None:   return QCoreApplication::translate("xge", "None (silent)");
		}

		return QString();
	}

	QString physicsTitle(Physics::Method method)
	{
		switch (method)
		{
		case Physics::Method::Swept:   return QCoreApplication::translate("xge", "Swept: each touch at its moment");
		case Physics::Method::Stepped: return QCoreApplication::translate("xge", "Stepped: many small steps");
		case Physics::Method::Whole:   return QCoreApplication::translate("xge", "Whole: small steps in whole numbers");
		}

		return QString();
	}

	QString nearbyTitle(NearWay::Method method)
	{
		switch (method)
		{
		case NearWay::Method::Pairs:  return QCoreApplication::translate("xge", "Pairs: each with every other");
		case NearWay::Method::Grid:   return QCoreApplication::translate("xge", "Grid: those that share a cell");
		case NearWay::Method::Sorted: return QCoreApplication::translate("xge", "Sorted: a list from left to right");
		case NearWay::Method::Tiles:  return QCoreApplication::translate("xge", "Tiles: what stands under what moves");
		case NearWay::Method::Rows:   return QCoreApplication::translate("xge", "Rows: those that share a row");
		}

		return QString();
	}

	QString searchTitle(WaySearch search)
	{
		switch (search)
		{
		case WaySearch::Breadth:  return QCoreApplication::translate("xge", "Breadth first");
		case WaySearch::Dijkstra: return QCoreApplication::translate("xge", "Dijkstra");
		case WaySearch::AStar:    return QCoreApplication::translate("xge", "A*");
		case WaySearch::Shared:   return QCoreApplication::translate("xge", "Shared: one map for all hunters");
		}

		return QString();
	}

	QString videoBackendKey(VideoBackend backend)
	{
		switch (backend)
		{
		case VideoBackend::Qt:     return QStringLiteral("qt");
		case VideoBackend::SFML3:  return QStringLiteral("sfml3");
		case VideoBackend::SDL2:   return QStringLiteral("sdl2");
		case VideoBackend::Raylib: return QStringLiteral("raylib");
		case VideoBackend::OpenGL: return QStringLiteral("opengl");
		case VideoBackend::Vulkan: return QStringLiteral("vulkan");
		case VideoBackend::Direct3D9: return QStringLiteral("direct3d9");
		case VideoBackend::Direct3D10: return QStringLiteral("direct3d10");
		case VideoBackend::Direct3D11: return QStringLiteral("direct3d11");
		case VideoBackend::Direct3D12: return QStringLiteral("direct3d12");
		}

		return QString();
	}

	QString xmlBackendKey(XmlBackend backend)
	{
		switch (backend)
		{
		case XmlBackend::Xerces:   return QStringLiteral("xerces");
		case XmlBackend::TinyXml2: return QStringLiteral("tinyxml2");
		case XmlBackend::PugiXml:  return QStringLiteral("pugixml");
		case XmlBackend::RapidXml: return QStringLiteral("rapidxml");
		}

		return QString();
	}

	QString audioBackendKey(AudioBackend backend)
	{
		switch (backend)
		{
		case AudioBackend::SFML3:  return QStringLiteral("sfml3");
		case AudioBackend::Raylib: return QStringLiteral("raylib");
		case AudioBackend::SDL2:   return QStringLiteral("sdl2");
		case AudioBackend::None:   return QStringLiteral("none");
		}

		return QString();
	}

	std::optional<VideoBackend> videoBackendFromKey(const QString& key)
	{
		for (const VideoBackend backend : allVideoBackends())
		{
			if (videoBackendKey(backend) == key)
			{
				return backend;
			}
		}

		return std::nullopt;
	}

	std::optional<XmlBackend> xmlBackendFromKey(const QString& key)
	{
		for (const XmlBackend backend : allXmlBackends())
		{
			if (xmlBackendKey(backend) == key)
			{
				return backend;
			}
		}

		return std::nullopt;
	}

	std::optional<AudioBackend> audioBackendFromKey(const QString& key)
	{
		for (const AudioBackend backend : allAudioBackends())
		{
			if (audioBackendKey(backend) == key)
			{
				return backend;
			}
		}

		return std::nullopt;
	}

	WindowBackend libraryBackend(VideoBackend backend)
	{
		switch (backend)
		{
		case VideoBackend::SFML3:  return WindowBackend::SFML3;
		case VideoBackend::SDL2:   return WindowBackend::SDL2;
		case VideoBackend::Raylib: return WindowBackend::Raylib;
		case VideoBackend::OpenGL: return WindowBackend::OpenGL;
		case VideoBackend::Vulkan: return WindowBackend::Vulkan;
		case VideoBackend::Direct3D9: return WindowBackend::Direct3D9;
		case VideoBackend::Direct3D10: return WindowBackend::Direct3D10;
		case VideoBackend::Direct3D11: return WindowBackend::Direct3D11;
		case VideoBackend::Direct3D12: return WindowBackend::Direct3D12;
		case VideoBackend::Qt:     break;
		}

		return WindowBackend::SFML3;
	}
}
