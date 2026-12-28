// file.cpp
// XML Game Engine
// author: beefviper
// date: Nov 19, 2026

#include "load/xml.h"

#include "engine/folder.h"
#include "engine/package.h"
#include "game/game.h"
#include "load/reading.h"
#include "load/xsd.h"

#include <algorithm>
#include <cstdio>
#include <filesystem>
#include <map>
#include <memory>
#include <set>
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

		// The game's elements with each file they name (a <font>, a <path>
		// that is text) given as where it is found (assetFor), so nothing past
		// this has to know whether the game is packed or in a folder of its own.
		class FoundAssets : public XmlNode
		{
		public:
			FoundAssets(std::unique_ptr<XmlNode> element, const std::string& gameFileRead) : node(std::move(element)), gameFile(gameFileRead) {}

			std::string getName() const override { return node->getName(); }
			std::string getAttribute(const std::string& name) const override { return node->getAttribute(name); }
			std::vector<std::pair<std::string, std::string>> getAttributes() const override { return node->getAttributes(); }
			std::string getText() const override
			{
				std::string text = node->getText();
				const std::string name = node->getName();
				if (name != "font" && name != "path") { return text; }
				const auto first = text.find_first_not_of(" \t\r\n");
				if (first == std::string::npos) { return text; }
				return assetFor(gameFile, text.substr(first, text.find_last_not_of(" \t\r\n") - first + 1));
			}
			std::unique_ptr<XmlNode> getFirstChild() const override { return found(node->getFirstChild()); }
			std::unique_ptr<XmlNode> getNextSibling() const override { return found(node->getNextSibling()); }
			int line() const override { return node->line(); }

		private:
			std::unique_ptr<XmlNode> node;
			const std::string& gameFile;

			std::unique_ptr<XmlNode> found(std::unique_ptr<XmlNode> element) const
			{
				return element ? std::make_unique<FoundAssets>(std::move(element), gameFile) : nullptr;
			}
		};

		// The game's elements with the rows of some maps other than written. A
		// map that only counts its <columns> and <rows> has them drawn instead.
		class WithRows : public XmlNode
		{
		public:
			WithRows(std::unique_ptr<XmlNode> element, const MapRows& all) : WithRows(std::move(element), all, nullptr, 0) {}

			std::string getName() const override { return isRow() ? "row" : node->getName(); }
			std::string getAttribute(const std::string& name) const override { return node->getAttribute(name); }
			std::vector<std::pair<std::string, std::string>> getAttributes() const override { return node->getAttributes(); }
			std::string getText() const override { return isRow() ? (*rows)[row] : node->getText(); }
			std::unique_ptr<XmlNode> getFirstChild() const override
			{
				const auto found = node->getName() == "map" ? maps.find(node->getAttribute("name")) : maps.end();
				return with(node->getFirstChild(), found == maps.end() ? nullptr : &found->second, 0);
			}
			std::unique_ptr<XmlNode> getNextSibling() const override
			{
				if (isRowCount() && row + 1 < rows->size()) { return with(node, rows, row + 1); }
				return with(node->getNextSibling(), rows, isRow() ? row + 1 : row);
			}
			int line() const override { return node->line(); }

		private:
			std::shared_ptr<XmlNode> node;
			const MapRows& maps;
			// In a map with other rows: those, and which of them is next.
			const std::vector<std::string>* rows;
			std::size_t row;

			WithRows(std::shared_ptr<XmlNode> element, const MapRows& all, const std::vector<std::string>* mapRows, std::size_t nextRow) :
				node(std::move(element)), maps(all), rows(mapRows), row(nextRow) {}

			bool isRowCount() const { return rows && node->getName() == "rows"; }
			bool isRow() const { return isRowCount() || (rows && node->getName() == "row"); }

			std::unique_ptr<XmlNode> with(std::shared_ptr<XmlNode> element, const std::vector<std::string>* mapRows, std::size_t nextRow) const
			{
				if (mapRows && element && element->getName() == "columns") { element = element->getNextSibling(); }
				return element ? std::unique_ptr<XmlNode>(new WithRows(std::move(element), maps, mapRows, nextRow)) : nullptr;
			}
		};

		// Every character a map's groups and objects pick.
		void addPicked(const XmlNode& node, std::string& characters)
		{
			for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child; child = child->getNextSibling())
			{
				if (child->getName() == "group" || child->getName() == "object") { characters += child->getAttribute("char"); }
				addPicked(*child, characters);
			}
		}

		// Other rows fit the map: as many, as wide, of characters it knows,
		// or one written as its piece does.
		void checkRows(const XmlNode& map, const std::vector<std::string>& rows, std::string characters)
		{
			const std::string where = "map '" + map.getAttribute("name") + "'";
			std::size_t count = 0;
			std::size_t width = 0;
			for (std::unique_ptr<XmlNode> child = map.getFirstChild(); child; child = child->getNextSibling())
			{
				const std::string written = trim(child->getText());
				if (child->getName() == "columns") { width = std::stoul(written); }
				if (child->getName() == "rows") { count = std::stoul(written); }
				if (child->getName() != "row") { continue; }
				characters += written;
				width = written.size();
				++count;
			}
			const bool fits = rows.size() == count && std::all_of(rows.begin(), rows.end(), [&](const std::string& each) { return each.size() == width; });
			if (!fits) { fail(where, "has " + std::to_string(count) + " rows of " + std::to_string(width) + "; the rows to begin from are not that size"); }
			for (const std::string& each : rows)
			{
				const std::size_t unknown = each.find_first_not_of(characters);
				if (unknown != std::string::npos) { fail(where, "nothing on it is picked by '" + each.substr(unknown, 1) + "'"); }
			}
		}

		// Whether a map says how it lies: a piece the scenes' maps are taken
		// from may only say what can be on it.
		bool isLaidOut(const XmlNode& map)
		{
			for (std::unique_ptr<XmlNode> child = map.getFirstChild(); child; child = child->getNextSibling())
			{
				if (child->getName() == "row" || child->getName() == "rows") { return true; }
			}
			return false;
		}

		template <typename Seen>
		void forEachMap(const XmlNode& node, const MapRows& begin, const Seen& seen)
		{
			for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child; child = child->getNextSibling())
			{
				const auto rows = child->getName() == "map" ? begin.find(child->getAttribute("name")) : begin.end();
				if (rows != begin.end()) { seen(*child, rows->second); }
				forEachMap(*child, begin, seen);
			}
		}

		void checkMaps(const XmlNode& root, const MapRows& begin)
		{
			std::map<std::string, std::string> characters;
			forEachMap(root, begin, [&](const XmlNode& map, const std::vector<std::string>&)
			{
				addPicked(map, characters.try_emplace(map.getAttribute("name"), ".").first->second);
			});
			std::set<std::string> found;
			forEachMap(root, begin, [&](const XmlNode& map, const std::vector<std::string>& rows)
			{
				if (!isLaidOut(map)) { return; }
				const std::string name = map.getAttribute("name");
				checkRows(map, rows, characters[name]);
				found.insert(name);
			});
			for (const auto& [name, rows] : begin)
			{
				if (found.count(name) == 0) { throw std::runtime_error("the game has no map named '" + name + "'"); }
			}
		}

		// The game's root element, its maps beginning from the rows given.
		std::unique_ptr<XmlNode> beginningFrom(std::unique_ptr<XmlNode> root, const MapRows& begin)
		{
			if (begin.empty()) { return root; }
			checkMaps(*root, begin);
			return std::make_unique<WithRows>(std::move(root), begin);
		}

		// A DOCTYPE is how an XML file reads others in, or grows as it is
		// read. No game needs one, and a packed one comes from anybody.
		void refuseDoctype(const std::string& gameFile)
		{
			const std::string text = wholeFile(gameFile).value_or(std::string{});
			if (text.find("<!DOCTYPE") != std::string::npos) { throw std::runtime_error(gameFile + " has a <!DOCTYPE>, which a packed game may not"); }
		}
	}

	std::unique_ptr<XmlDocument> loadChecked(const std::string& filename, const std::string& schema, XmlBackend backend, StepClock& clock)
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
		// against the same file. A file that names none is checked against
		// the `schema` beside it or above it, else the games folder's.
		const std::string schemaLocation = root->getAttribute("xsi:noNamespaceSchemaLocation");

		if (!schemaLocation.empty() && backend == XmlBackend::Xerces)
		{
			clock.done("parse the XML and check it against the schema");
		}
		else
		{
			clock.done("parse the XML");
			std::filesystem::path found = findSchema(filename, schemaLocation.empty() ? schema : schemaLocation);
			if (schemaLocation.empty() && !fileExists(found)) { found = schema; }
			if (!fileExists(found))
			{
				throw std::runtime_error("XML file names no schema, and there is no " + schema + " beside it, above it or in the working folder to check it against");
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

	GameData readGame(const std::string& filename, XmlBackend backend, const MapRows& begin)
	{
		std::vector<LoadStep> steps;
		StepClock clock(steps);
		const std::string gameFile = gameFileIn(filename);
		if (isInPackage(gameFile)) { refuseDoctype(gameFile); }
		const std::unique_ptr<XmlDocument> document = loadChecked(gameFile, engineSchema, backend, clock);
		GameData data = readGame(FoundAssets(beginningFrom(document->getRootElement(), begin), gameFile));
		clock.done("read the game from it");
		data.loading = std::move(steps);
		data.file = gameFile;
		return data;
	}

	Game::Game(const std::string& file) :
		Game(readGame(file))
	{
		copyFrom(copiesOf(file));
	}

	std::function<std::unique_ptr<Game>()> copiesOf(const std::string& filename, XmlBackend backend, const MapRows& begin)
	{
		// The file read again once, when the first copy is wanted, then
		// each copy made from what it says.
		return [filename, backend, begin, data = std::shared_ptr<const GameData>()]() mutable
		{
			if (!data) { data = std::make_shared<const GameData>(readGame(filename, backend, begin)); }
			return std::make_unique<Game>(GameData(*data));
		};
	}

	WrittenDemo readDemo(const std::string& filename, XmlBackend backend)
	{
		std::unique_ptr<XmlDocument> document = XmlDocumentFactory::create(backend);
		if (!document->load(gameFileIn(filename)))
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
