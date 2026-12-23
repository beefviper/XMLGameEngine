// file.cpp
// XML Game Engine
// author: beefviper
// date: Nov 19, 2026

#include "load/xml.h"

#include "engine/folder.h"
#include "game/game.h"
#include "load/reading.h"
#include "load/xsd.h"

#include <cstdio>
#include <filesystem>
#include <memory>
#include <sstream>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

// A game read from its file: the file loaded with one of the XML libraries
// and checked against its schema, then read by load/xml.cpp. A generated
// program reads its game from a tree built into it instead, so it has
// neither the libraries nor this file.

namespace xge
{
	namespace
	{
		constexpr const char* engineSchema = "xgedef.xsd";

		// A demo's time to the millisecond, with no zeros on the end: 0.5, 12.034.
		std::string demoSeconds(double seconds)
		{
			char text[32];
			std::snprintf(text, sizeof text, "%.3f", seconds);
			std::string written = text;
			written.erase(written.find_last_not_of('0') + 1);
			if (written.back() == '.') { written.pop_back(); }
			return written;
		}

		// The game file loaded and checked against its schema.
		std::unique_ptr<XmlDocument> loadGameFile(const std::string& filename, XmlBackend backend, StepClock& clock)
		{
			std::unique_ptr<XmlDocument> document = XmlDocumentFactory::create(backend);

			if (!document->load(filename))
			{
				// Thrown, not exit(): a front end that loads games one after another
				// (xgegui) tells the user and carries on.
				throw std::runtime_error("XML file failed to load: " + document->getErrorMessage());
			}

			const std::unique_ptr<XmlNode> root = document->getRootElement();
			if (!root) { throw std::runtime_error("XML file failed to load: it has no element in it"); }

			// Xerces checked the schema the file names as it loaded; every other
			// library is checked here by the engine's own checker (load/xsd.h),
			// against the same file. A game that names none is checked against
			// the xgedef.xsd beside it or above it, else the games folder's.
			const std::string schemaLocation = root->getAttribute("xsi:noNamespaceSchemaLocation");

			if (!schemaLocation.empty() && backend == XmlBackend::Xerces)
			{
				clock.done("parse the XML and check it against the schema");
			}
			else
			{
				clock.done("parse the XML");
				std::filesystem::path found = findSchema(filename, schemaLocation.empty() ? std::string(engineSchema) : schemaLocation);
				if (schemaLocation.empty() && !std::filesystem::exists(found)) { found = engineSchema; }
				if (!std::filesystem::exists(found))
				{
					throw std::runtime_error("XML file names no schema, and there is no " + std::string(engineSchema) + " beside it, above it or in the working folder to check it against");
				}
				const std::string schemaPath = found.string();

				std::string why;
				if (!validateWithKeptSchema(*root, schemaPath, backend, why))
				{
					throw std::runtime_error("XML file failed to validate against the schema: " + why);
				}

				clock.done("check it against the schema");
			}

			return document;
		}
	}

	GameData readGame(const std::string& filename, XmlBackend backend)
	{
		std::vector<LoadStep> steps;
		StepClock clock(steps);
		const std::unique_ptr<XmlDocument> document = loadGameFile(filename, backend, clock);
		GameData data = readGame(*document->getRootElement());
		clock.done("read the game from it");
		data.loading = std::move(steps);
		return data;
	}

	Game::Game(const std::string& file) :
		Game(readGame(file))
	{
		copyFrom(copiesOf(file));
	}

	std::function<std::unique_ptr<Game>()> copiesOf(const std::string& filename, XmlBackend backend)
	{
		// The file read again once, when the first copy is wanted, then
		// each copy made from what it says.
		return [filename, backend, data = std::shared_ptr<const GameData>()]() mutable
		{
			if (!data) { data = std::make_shared<const GameData>(readGame(filename, backend)); }
			return std::make_unique<Game>(GameData(*data));
		};
	}

	WrittenDemo readDemo(const std::string& filename, XmlBackend backend)
	{
		std::unique_ptr<XmlDocument> document = XmlDocumentFactory::create(backend);
		if (!document->load(filename))
		{
			throw std::runtime_error("the keys file failed to load: " + document->getErrorMessage());
		}
		std::unique_ptr<XmlNode> root = document->getRootElement();
		if (root && root->getName() == "demo")
		{
			return readDemo(*root);
		}
		if (std::unique_ptr<XmlNode> demoNode = root ? findChild(root.get(), "demo") : nullptr)
		{
			return readDemo(*demoNode);
		}
		throw std::runtime_error(filename + " has no <demo>: a keys file is a <demo> as --record writes one, or a game file holding one");
	}

	std::string withDemo(const std::string& gameText, const WrittenDemo& demo)
	{
		std::ostringstream element;
		element << "  <demo>\n"
			<< "    <seed>" << demo.seed << "</seed>\n"
			<< "    <seconds>" << demoSeconds(demo.seconds) << "</seconds>\n";
		for (const DemoKey& key : demo.keys)
		{
			const char* tag = key.pressed ? "press" : "release";
			element << "    <" << tag << " button=\"" << key.button << "\">" << demoSeconds(key.seconds) << "</" << tag << ">\n";
		}
		element << "  </demo>\n";

		// The one it had goes, from the start of its line to the end of it.
		std::string text = gameText;
		const auto open = text.find("<demo>", text.rfind("</states>") == std::string::npos ? 0 : text.rfind("</states>"));
		if (open != std::string::npos)
		{
			const auto close = text.find("</demo>", open);
			if (close != std::string::npos)
			{
				const auto lineStart = text.rfind('\n', open);
				auto end = text.find('\n', close);
				end = end == std::string::npos ? text.size() : end + 1;
				text.erase(lineStart == std::string::npos ? 0 : lineStart + 1, end - (lineStart == std::string::npos ? 0 : lineStart + 1));
			}
		}

		const auto gameEnd = text.rfind("</game>");
		if (gameEnd == std::string::npos)
		{
			throw std::runtime_error("the game file has no </game> to write the demo before");
		}

		// Lines end as the file's do (a Windows checkout's end in \r\n).
		std::string lines = element.str();
		if (text.find("\r\n") != std::string::npos)
		{
			std::string crlf;
			for (const char c : lines)
			{
				if (c == '\n') { crlf += '\r'; }
				crlf += c;
			}
			lines = std::move(crlf);
		}

		const auto lineStart = text.rfind('\n', gameEnd);
		text.insert(lineStart == std::string::npos ? gameEnd : lineStart + 1, lines);
		return text;
	}
}
