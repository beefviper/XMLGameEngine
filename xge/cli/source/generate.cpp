// generate.cpp
// XML Game Engine
// author: beefviper
// date: Oct 5, 2026

#include "generate.h"

#include "game/game.h"
#include "game/wordlist.h"
#include "load/xml.h"
#include "picture/font.h"

#include <cctype>
#include <cmath>
#include <cstddef>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>
#include <system_error>

#if XGE_WITH_XSLT
#include <libexslt/exslt.h>
#include <libxml/parser.h>
#include <libxml/tree.h>
#include <libxml/xpath.h>
#include <libxml/xpathInternals.h>
#include <libxslt/extensions.h>
#include <libxslt/transform.h>
#include <libxslt/variables.h>
#include <libxslt/xslt.h>
#include <libxslt/xsltInternals.h>
#include <libxslt/xsltutils.h>

#include <algorithm>
#include <cstdarg>
#include <cstdio>
#include <iterator>
#include <memory>
#include <optional>
#include <set>
#include <string_view>
#include <utility>
#include <vector>
#endif

namespace xge
{
	std::vector<std::string> generateTargets()
	{
		return { "windows-cpp", "web-js" };
	}

	std::string gameFunctionName(const std::filesystem::path& gameFile)
	{
		// Words split at anything that is not a letter or digit, run together
		// in camel case, never starting with a digit.
		std::string text;
		bool upper = false;
		for (const char each : gameFile.stem().string())
		{
			if (std::isalnum(static_cast<unsigned char>(each)) == 0)
			{
				upper = !text.empty();
				continue;
			}
			text += upper ? static_cast<char>(std::toupper(static_cast<unsigned char>(each))) : each;
			upper = false;
		}
		if (text.empty() || std::isdigit(static_cast<unsigned char>(text.front())) != 0)
		{
			text = "n" + text;
		}
		return text + "Game";
	}

#if XGE_WITH_XSLT
	namespace
	{
		// libxml2 and libxslt report errors (and an <xsl:message>) through a
		// printf-style function; this one keeps the text, so it can go in the
		// exception rather than straight to the console.
#if defined(__GNUC__)
		__attribute__((format(printf, 2, 3)))
#endif
		void collectMessage(void* context, const char* format, ...)
		{
			auto* messages = static_cast<std::string*>(context);

			// Measured first, then written whole: a stylesheet's list of what
			// it cannot write runs to many lines.
			va_list arguments;
			va_start(arguments, format);
			va_list again;
			va_copy(again, arguments);
			const int length = std::vsnprintf(nullptr, 0, format, arguments);
			va_end(arguments);

			if (length > 0)
			{
				std::string text(static_cast<std::size_t>(length) + 1, '\0');
				std::vsnprintf(text.data(), text.size(), format, again);
				text.resize(static_cast<std::size_t>(length));
				messages->append(text);
			}
			va_end(again);
		}

		// Sends the libraries' messages to `messages` for as long as it lives.
		class MessageCollector
		{
		public:
			explicit MessageCollector(std::string& messages)
			{
				xmlSetGenericErrorFunc(&messages, collectMessage);
				xsltSetGenericErrorFunc(&messages, collectMessage);
			}

			~MessageCollector()
			{
				xmlSetGenericErrorFunc(nullptr, nullptr);
				xsltSetGenericErrorFunc(nullptr, nullptr);
			}

			MessageCollector(const MessageCollector&) = delete;
			MessageCollector& operator=(const MessageCollector&) = delete;
		};

		// The stylesheet writes its files relative to the name given for its
		// own output, and libxslt resolves that as a URI, which a Windows path
		// is not. So the output folder is made the working directory while it
		// runs, and the names are plain relative ones.
		class WorkingDirectory
		{
		public:
			explicit WorkingDirectory(const std::filesystem::path& folder) :
				previous(std::filesystem::current_path())
			{
				std::filesystem::current_path(folder);
			}

			~WorkingDirectory()
			{
				std::error_code ignored;
				std::filesystem::current_path(previous, ignored);
			}

			WorkingDirectory(const WorkingDirectory&) = delete;
			WorkingDirectory& operator=(const WorkingDirectory&) = delete;

		private:
			std::filesystem::path previous;
		};

		struct FreeDocument { void operator()(xmlDoc* document) const { xmlFreeDoc(document); } };
		struct FreeStylesheet { void operator()(xsltStylesheet* style) const { xsltFreeStylesheet(style); } };
		struct FreeContext { void operator()(xsltTransformContext* context) const { xsltFreeTransformContext(context); } };

		using Document = std::unique_ptr<xmlDoc, FreeDocument>;
		using Stylesheet = std::unique_ptr<xsltStylesheet, FreeStylesheet>;
		using Context = std::unique_ptr<xsltTransformContext, FreeContext>;

		const xmlChar* xml(const char* text)
		{
			return reinterpret_cast<const xmlChar*>(text);
		}

		const xmlChar* xml(const std::string& text)
		{
			return xml(text.c_str());
		}

		std::string attribute(xmlNode* node, const char* name)
		{
			xmlChar* value = xmlGetProp(node, reinterpret_cast<const xmlChar*>(name));
			if (!value)
			{
				return {};
			}
			std::string text(reinterpret_cast<const char*>(value));
			xmlFree(value);
			return text;
		}

		std::string withMessages(const std::string& what, const std::string& messages)
		{
			if (messages.empty())
			{
				return what;
			}
			std::string text = what + ":\n" + messages;
			while (!text.empty() && (text.back() == '\n' || text.back() == ' '))
			{
				text.pop_back();
			}
			return text;
		}

		// The day the program is written, as the header block says it.
		std::string today()
		{
			const std::time_t now = std::time(nullptr);
			std::tm local{};
#if defined(_WIN32)
			localtime_s(&local, &now);
#else
			localtime_r(&now, &local);
#endif
			static const char* months[] = { "Jan", "Feb", "Mar", "Apr", "May", "June", "July", "Aug", "Sept", "Oct", "Nov", "Dec" };
			return std::string(months[local.tm_mon]) + " " + std::to_string(local.tm_mday) + ", " + std::to_string(local.tm_year + 1900);
		}

		void copyFile(const std::filesystem::path& from, const std::filesystem::path& to)
		{
			std::error_code failed;
			std::filesystem::create_directories(to.parent_path(), failed);
			std::filesystem::copy_file(from, to, std::filesystem::copy_options::overwrite_existing, failed);
			if (failed)
			{
				throw GenerateError("could not copy " + from.string() + " to " + to.string() + ": " + failed.message());
			}
		}

		void writeFile(const std::filesystem::path& to, std::string_view bytes)
		{
			std::error_code failed;
			std::filesystem::create_directories(to.parent_path(), failed);
			std::ofstream file(to, std::ios::binary);
			file.write(bytes.data(), static_cast<std::streamsize>(bytes.size()));
			file.close();
			if (!file) { throw GenerateError("could not write " + to.string()); }
		}

		// What is written has the engine's fonts as files, assets/fonts/tuffy.ttf,
		// which prepare.xsl names: the engine's font a path is, or none when the
		// games have a file there.
		const EngineFont* engineFontAt(const std::filesystem::path& dataFolder, const std::filesystem::path& path)
		{
			if (std::filesystem::exists(dataFolder / path)) { return nullptr; }
			for (const EngineFont& font : engineFonts())
			{
				if (path == std::filesystem::path("assets/fonts") / font.file) { return &font; }
			}
			return nullptr;
		}

		std::string base64(std::string_view bytes)
		{
			static const char* digits = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
			std::string text;
			text.reserve((bytes.size() + 2) / 3 * 4);
			for (std::size_t at = 0; at < bytes.size(); at += 3)
			{
				const std::size_t here = std::min<std::size_t>(3, bytes.size() - at);
				unsigned int three = 0;
				for (std::size_t i = 0; i < 3; ++i)
				{
					three = three << 8 | (i < here ? static_cast<unsigned char>(bytes[at + i]) : 0u);
				}
				for (std::size_t i = 0; i < 4; ++i)
				{
					text += i <= here ? digits[three >> (18 - 6 * i) & 63u] : '=';
				}
			}
			return text;
		}

		// files:base64('assets/fonts/tuffy.ttf') in a stylesheet: one of the
		// game's files as text, for a target that writes a single file.
		constexpr const char* filesNamespace = "urn:xge:files";

		std::optional<std::string> onePath(xmlXPathParserContext* parser, int arguments)
		{
			if (arguments != 1)
			{
				xmlXPathSetArityError(parser);
				return std::nullopt;
			}
			xmlChar* name = xmlXPathPopString(parser);
			if (!name) { return std::nullopt; }
			std::string path(reinterpret_cast<const char*>(name));
			xmlFree(name);
			return path;
		}

		void fileAsBase64(xmlXPathParserContext* parser, int arguments)
		{
			const auto asked = onePath(parser, arguments);
			if (!asked) { return; }
			const std::string& path = *asked;

			xsltTransformContext* context = xsltXPathGetTransformContext(parser);
			const auto& dataFolder = *static_cast<const std::filesystem::path*>(context->_private);
			if (const EngineFont* font = engineFontAt(dataFolder, path))
			{
				xmlXPathReturnString(parser, xmlStrdup(xml(base64(font->bytes))));
				return;
			}
			std::ifstream file(dataFolder / path, std::ios::binary);
			if (!file)
			{
				xsltTransformError(context, nullptr, nullptr, "could not read %s\n", path.c_str());
				context->state = XSLT_STATE_STOPPED;
			}
			std::ostringstream bytes;
			bytes << file.rdbuf();
			xmlXPathReturnString(parser, xmlStrdup(xml(base64(bytes.str()))));
		}

		// files:line('assets/fonts/tuffy.ttf') and files:ascent: how high a line of
		// a font is, and how far down in it its letters stand, one pixel high.
		constexpr int manyPixels = 1000;
		LineMeasure lineOf(xmlXPathParserContext* parser, const std::string& path)
		{
			const auto& dataFolder = *static_cast<const std::filesystem::path*>(xsltXPathGetTransformContext(parser)->_private);
			const EngineFont* font = engineFontAt(dataFolder, path);
			return measureLine(manyPixels, font ? std::string(font->name) : (dataFolder / path).string());
		}
		double ofOnePixel(float measured) { return std::round(static_cast<double>(measured)) / manyPixels; }

		void fontLine(xmlXPathParserContext* parser, int arguments)
		{
			if (const auto path = onePath(parser, arguments)) { xmlXPathReturnNumber(parser, ofOnePixel(lineOf(parser, *path).height)); }
		}

		void fontAscent(xmlXPathParserContext* parser, int arguments)
		{
			if (const auto path = onePath(parser, arguments)) { xmlXPathReturnNumber(parser, ofOnePixel(lineOf(parser, *path).ascent)); }
		}

		// files:words('assets/words/five.txt'): the words of a list as the
		// engine holds them, a row at a time
		void listedWords(xmlXPathParserContext* parser, int arguments)
		{
			const auto path = onePath(parser, arguments);
			if (!path) { return; }
			xsltTransformContext* context = xsltXPathGetTransformContext(parser);
			std::ifstream file(*static_cast<const std::filesystem::path*>(context->_private) / *path);
			const SharedWords words = wordsOf({ std::istream_iterator<std::string>(file), {} });
			constexpr std::size_t across = 100;
			std::string rows;
			std::size_t rowStart = 0;
			for (const std::string& word : *words)
			{
				const bool isFull = rows.size() - rowStart + word.size() > across;
				if (!rows.empty()) { rows += isFull ? '\n' : ' '; }
				if (isFull) { rowStart = rows.size(); }
				rows += word;
			}
			xmlXPathReturnString(parser, xmlStrdup(xml(rows + '\n')));
		}

		void registerFiles(xsltTransformContext* context)
		{
			xsltRegisterExtFunction(context, xml("base64"), xml(filesNamespace), fileAsBase64);
			xsltRegisterExtFunction(context, xml("line"), xml(filesNamespace), fontLine);
			xsltRegisterExtFunction(context, xml("ascent"), xml(filesNamespace), fontAscent);
			xsltRegisterExtFunction(context, xml("words"), xml(filesNamespace), listedWords);
		}

		// The licences beside a font or a list of words, named after it
		// (pressstart2p.ttf, pressstart2p-ofl.txt). None for any other file.
		std::vector<std::filesystem::path> licencesBeside(const std::filesystem::path& font)
		{
			std::vector<std::filesystem::path> licences;
			const std::string extension = font.extension().string();
			if ((extension != ".ttf" && extension != ".otf" && extension != ".txt") || !std::filesystem::is_directory(font.parent_path()))
			{
				return licences;
			}
			const std::string prefix = font.stem().string() + "-";
			for (const auto& entry : std::filesystem::directory_iterator(font.parent_path()))
			{
				if (entry.is_regular_file() && entry.path().extension() == ".txt" && entry.path().filename().string().rfind(prefix, 0) == 0)
				{
					licences.push_back(entry.path());
				}
			}
			return licences;
		}

		// Writes the font's licences into the folder, giving the name of each.
		std::vector<std::filesystem::path> writeLicences(const std::filesystem::path& dataFolder, const std::filesystem::path& font, const std::filesystem::path& folder)
		{
			std::vector<std::filesystem::path> names;
			if (const EngineFont* own = engineFontAt(dataFolder, font))
			{
				if (!own->licence.empty())
				{
					names.emplace_back(own->licenceFile);
					writeFile(folder / names.back(), own->licence);
				}
				return names;
			}
			for (const std::filesystem::path& licence : licencesBeside(dataFolder / font))
			{
				names.push_back(licence.filename());
				copyFile(licence, folder / names.back());
			}
			return names;
		}

		template <typename Table, typename Method>
		std::string nameIn(const Table& table, Method method)
		{
			for (const auto& [name, meaning] : table)
			{
				if (meaning == method) { return std::string(name); }
			}
			return {};
		}

		xmlNode* childNamed(xmlNode* parent, const char* name)
		{
			for (xmlNode* node = parent->children; node; node = node->next)
			{
				if (node->type == XML_ELEMENT_NODE && xmlStrEqual(node->name, xml(name))) { return node; }
			}
			return nullptr;
		}

		void dropChild(xmlNode* parent, const char* name)
		{
			if (xmlNode* child = childNamed(parent, name))
			{
				xmlUnlinkNode(child);
				xmlFreeNode(child);
			}
		}

		void sayMethod(xmlNode* node, const std::string& method) { xmlSetProp(node, xml("method"), xml(method)); }

		void saySearches(xmlNode* from, const std::string& method)
		{
			for (xmlNode* node = from->children; node; node = node->next)
			{
				if (node->type != XML_ELEMENT_NODE) { continue; }
				if (xmlStrEqual(node->name, xml("search")) && xmlStrEqual(from->name, xml("hunt"))) { sayMethod(node, method); }
				saySearches(node, method);
			}
		}

		void sayChases(xmlNode* from, const std::string& method)
		{
			for (xmlNode* node = from->children; node; node = node->next)
			{
				if (node->type != XML_ELEMENT_NODE) { continue; }
				if (xmlStrEqual(node->name, xml("chase"))) { sayMethod(node, method); }
				sayChases(node, method);
			}
		}

		// What one way is told of has no meaning to another.
		void sayAvoids(xmlNode* from, AvoidWay way)
		{
			for (xmlNode* node = from->children; node; node = node->next)
			{
				if (node->type != XML_ELEMENT_NODE) { continue; }
				if (xmlStrEqual(node->name, xml("avoid")))
				{
					sayMethod(node, nameIn(kAvoidNames, way));
					dropChild(node, way == AvoidWay::Field ? "bend" : "tile");
				}
				sayAvoids(node, way);
			}
		}

		// Each sight, and each light with something in its way; a line has no
		// use for tiles.
		void saySights(xmlNode* from, SightWay way)
		{
			for (xmlNode* node = from->children; node; node = node->next)
			{
				if (node->type != XML_ELEMENT_NODE) { continue; }
				if (xmlStrEqual(node->name, xml("sight")) || (xmlStrEqual(node->name, xml("light")) && childNamed(node, "past")))
				{
					sayMethod(node, nameIn(kSightNames, way));
					if (way == SightWay::Line) { dropChild(node, "tile"); }
				}
				saySights(node, way);
			}
		}

		// Each named computer's, whose numbers for another way go.
		void sayLookaheads(xmlNode* game, Lookahead how)
		{
			xmlNode* computers = childNamed(game, "computers");
			for (xmlNode* computer = computers ? computers->children : nullptr; computer; computer = computer->next)
			{
				xmlNode* lookahead = computer->type == XML_ELEMENT_NODE ? childNamed(computer, "lookahead") : nullptr;
				if (!lookahead || childNamed(lookahead, "seconds")) { continue; }
				sayMethod(lookahead, nameIn(kLookaheadNames, how));
				dropChild(lookahead, how == Lookahead::Playouts ? "depth" : "games");
			}
		}

		xmlNode* newChild(xmlNode* parent, const char* name) { return xmlNewChild(parent, nullptr, xml(name), nullptr); }

		// <rate> and <fraction> come before what else the physics has.
		void sayNumberFirst(xmlNode* physics, const char* name, long number)
		{
			xmlNode* node = xmlNewNode(nullptr, xml(name));
			xmlNodeSetContent(node, xml(std::to_string(number)));
			if (physics->children) { xmlAddPrevSibling(physics->children, node); }
			else { xmlAddChild(physics, node); }
		}

		void saySums(const GivenSums& given, xmlNode* game)
		{
			xmlNode* sums = childNamed(game, "sums");
			if (!sums)
			{
				xmlNode* physics = childNamed(game, "physics");
				sums = xmlAddNextSibling(physics ? physics : childNamed(game, "window"), xmlNewNode(nullptr, xml("sums")));
			}
			if (given.directions)
			{
				dropChild(sums, "angles");
				xmlNode* angles = newChild(sums, "angles");
				sayMethod(angles, "table");
				xmlNodeSetContent(newChild(angles, "directions"), xml(std::to_string(*given.directions)));
			}
			if (given.distances)
			{
				dropChild(sums, "distances");
				sayMethod(newChild(sums, "distances"), nameIn(kDistanceNames, *given.distances));
			}
			if (given.pulls)
			{
				while (childNamed(sums, "pulls")) { dropChild(sums, "pulls"); }
				sayMethod(newChild(sums, "pulls"), nameIn(kPullNames, *given.pulls));
			}
			if (given.wholeSpeeds)
			{
				dropChild(sums, "speeds");
				sayMethod(newChild(sums, "speeds"), nameIn(kSpeedNames, *given.wholeSpeeds));
			}
		}

		bool movesInTicks(xmlNode* game)
		{
			xmlNode* time = childNamed(game, "time");
			if (!time) { return false; }
			xmlChar* method = xmlGetProp(time, xml("method"));
			const bool ticks = method && xmlStrcmp(method, xml("passed")) != 0;
			xmlFree(method);
			return ticks;
		}

		void sayTime(xmlNode* game, const GivenTime& given)
		{
			xmlNode* time = childNamed(game, "time");
			if (!time) { time = xmlAddNextSibling(childNamed(game, "window"), xmlNewNode(nullptr, xml("time"))); }
			if (!given.method && !movesInTicks(game)) { sayMethod(time, "ticks"); }
			if (given.method) { sayMethod(time, nameIn(kTimeNames, *given.method)); }
			if (given.method == TimeWay::Method::Passed)
			{
				dropChild(time, "rate");
				dropChild(time, "between");
			}
			else if (given.rate)
			{
				dropChild(time, "rate");
				sayNumberFirst(time, "rate", *given.rate);
			}
		}

		// Each darkness, whose grain for another way goes.
		void sayDarknesses(xmlNode* from, DarkWay way)
		{
			constexpr std::pair<const char*, DarkWay> kGrains[]{ { "bands", DarkWay::Bands }, { "dot", DarkWay::Dither }, { "tile", DarkWay::Tiles } };
			for (xmlNode* node = from->children; node; node = node->next)
			{
				if (node->type != XML_ELEMENT_NODE) { continue; }
				if (xmlStrEqual(node->name, xml("darkness")))
				{
					sayMethod(node, nameIn(kDarkNames, way));
					for (const auto& [grain, its] : kGrains) { if (its != way) { dropChild(node, grain); } }
				}
				sayDarknesses(node, way);
			}
		}

		// Each word typed in: typed is what one that names no way is.
		void sayEntries(xmlNode* parent, EntryWay way)
		{
			for (xmlNode* node = parent->children; node; node = node->next)
			{
				if (node->type != XML_ELEMENT_NODE) { continue; }
				if (xmlStrEqual(node->name, xml("entry")))
				{
					if (way == EntryWay::Typed) { xmlUnsetProp(node, xml("method")); }
					else { sayMethod(node, nameIn(kEntryMethods, way)); }
				}
				sayEntries(node, way);
			}
		}

		void sayMenus(xmlNode* parent, MenuWay way)
		{
			for (xmlNode* node = parent->children; node; node = node->next)
			{
				if (node->type != XML_ELEMENT_NODE) { continue; }
				if (xmlStrEqual(node->name, xml("menu"))) { sayMethod(node, nameIn(kMenuNames, way)); }
				sayMenus(node, way);
			}
		}

		// Hardware leaves nothing out of a line.
		void sayScreen(xmlNode* game, DrawWay way)
		{
			xmlNode* screen = childNamed(game, "screen");
			if (!screen) { screen = xmlAddNextSibling(childNamed(game, "window"), xmlNewNode(nullptr, xml("screen"))); }
			sayMethod(screen, nameIn(kDrawNames, way));
			if (way != DrawWay::Hardware) { return; }
			while (childNamed(screen, "most")) { dropChild(screen, "most"); }
			dropChild(screen, "flicker");
		}

		// The methods asked for, written into the game in place of its own.
		void sayMethods(const GenerateRequest& request, xmlNode* game)
		{
			if (request.search) { saySearches(game, nameIn(kSearchNames, *request.search)); }
			if (request.chase) { sayChases(game, nameIn(kChaseNames, *request.chase)); }
			if (request.avoid) { sayAvoids(game, *request.avoid); }
			if (request.sight) { saySights(game, *request.sight); }
			if (request.screen) { sayScreen(game, *request.screen); }
			if (xmlNode* const particles = childNamed(game, "particles"); particles && request.particles) { sayMethod(particles, nameIn(kParticleNames, *request.particles)); }
			if (request.darkness) { sayDarknesses(game, *request.darkness); }
			if (request.entry) { sayEntries(game, *request.entry); }
			if (request.menu) { sayMenus(game, *request.menu); }
			if (request.lookahead) { sayLookaheads(game, *request.lookahead); }
			if (request.sums.directions || request.sums.distances || request.sums.pulls || request.sums.wholeSpeeds) { saySums(request.sums, game); }
			const bool needsTicks = request.sums.wholeSpeeds.value_or(false) && !movesInTicks(game);
			if (request.time.method || request.time.rate || needsTicks) { sayTime(game, request.time); }
			if (!request.physics && !request.nearWay && !request.bodies) { return; }

			xmlNode* physics = childNamed(game, "physics");
			if (!physics) { physics = xmlAddNextSibling(childNamed(game, "window"), xmlNewNode(nullptr, xml("physics"))); }
			if (request.physics)
			{
				sayMethod(physics, nameIn(kPhysicsNames, request.physics->method));
				dropChild(physics, "rate");
				dropChild(physics, "fraction");
				if (request.physics->method == Physics::Method::Whole && request.physics->fraction < Physics::kMostFraction)
				{
					sayNumberFirst(physics, "fraction", request.physics->fraction);
				}
				if (request.physics->method != Physics::Method::Swept) { sayNumberFirst(physics, "rate", std::lround(request.physics->rate)); }
			}
			if (request.nearWay)
			{
				dropChild(physics, "nearby");
				sayMethod(newChild(physics, "nearby"), nameIn(kNearNames, request.nearWay->method));
			}
			if (request.bodies)
			{
				const auto named = std::find_if(std::begin(kBodyNames), std::end(kBodyNames), [&](const auto& each) { return each.second == *request.bodies; });
				if (named == std::end(kBodyNames)) { throw GenerateError("a written-out game plays its bodies by our own ways: steps, rounds or places"); }
				dropChild(physics, "bodies");
				sayMethod(newChild(physics, "bodies"), std::string(named->first));
			}
		}

		// Runs the stylesheet on the game and copies in what its list names.
		GeneratedProgram transform(const GenerateRequest& request, const std::filesystem::path& gameFile, const std::filesystem::path& output)
		{
			const std::filesystem::path targetFolder = request.generators / request.target;

			std::string messages;
			const MessageCollector collector(messages);

			exsltRegisterAll();

			Document game(xmlReadFile(gameFile.string().c_str(), nullptr, XML_PARSE_NONET));
			if (!game)
			{
				throw GenerateError(withMessages("could not read " + gameFile.string(), messages));
			}

			sayMethods(request, xmlDocGetRootElement(game.get()));

			// A target may first put the game in the shape it writes from
			// (prepare.xsl): the same game, said more plainly.
			// Stylesheets run in the output folder, so the games' is named whole.
			std::filesystem::path dataFolder = request.dataFolder.empty() ? std::filesystem::current_path() : std::filesystem::absolute(request.dataFolder);
			const std::filesystem::path prepareFile = std::filesystem::absolute(targetFolder / "prepare.xsl");
			Document prepared;
			if (std::filesystem::exists(prepareFile))
			{
				const Stylesheet prepare(xsltParseStylesheetFile(xml(prepareFile.string())));
				if (!prepare)
				{
					throw GenerateError(withMessages("could not read the stylesheet " + prepareFile.string(), messages));
				}
				const Context preparing(xsltNewTransformContext(prepare.get(), game.get()));
				if (!preparing)
				{
					throw GenerateError(withMessages("could not start the stylesheet " + prepareFile.string(), messages));
				}
				preparing->_private = &dataFolder;
				registerFiles(preparing.get());
				prepared.reset(xsltApplyStylesheetUser(prepare.get(), game.get(), nullptr, nullptr, nullptr, preparing.get()));
				if (!prepared || preparing->state == XSLT_STATE_ERROR || preparing->state == XSLT_STATE_STOPPED)
				{
					throw GenerateError(withMessages("could not prepare " + gameFile.filename().string() + " for " + request.target, messages));
				}
			}
			// Only now: the context above holds on to the game it read until it is freed.
			if (prepared) { game = std::move(prepared); }

			const std::filesystem::path stylesheetFile = std::filesystem::absolute(targetFolder / (request.answers ? "answers.xsl" : "generate.xsl"));
			const Stylesheet style(xsltParseStylesheetFile(xml(stylesheetFile.string())));
			if (!style)
			{
				throw GenerateError(withMessages("could not read the stylesheet " + stylesheetFile.string(), messages));
			}

			// The program's name, the game file it comes from, the function
			// its data is and the date, for the stylesheet.
			const std::string name = gameFile.stem().string();
			const std::string source = gameFile.filename().string();
			const std::string function = gameFunctionName(gameFile);
			const std::string date = today();
			const char* parameters[] = { "name", name.c_str(), "source", source.c_str(), "function", function.c_str(), "date", date.c_str(), nullptr };

			const Context context(xsltNewTransformContext(style.get(), game.get()));
			if (!context || xsltQuoteUserParams(context.get(), parameters) != 0)
			{
				throw GenerateError(withMessages("could not start the stylesheet", messages));
			}

			context->_private = &dataFolder;
			registerFiles(context.get());

			// A program is laid out in source/ and engine/, which exsl:document
			// does not make for the files it writes there.
			std::filesystem::create_directories(output / "source");
			if (request.answers) { std::filesystem::create_directories(output / "tests"); }

			Document manifest;
			{
				const WorkingDirectory inOutput(output);
				manifest.reset(xsltApplyStylesheetUser(style.get(), game.get(), nullptr, "manifest.xml", nullptr, context.get()));
			}

			if (!manifest || context->state == XSLT_STATE_ERROR || context->state == XSLT_STATE_STOPPED)
			{
				throw GenerateError(withMessages("could not generate " + source + " for " + request.target, messages));
			}

			// a page has no source/: the folder goes when nothing was written in it
			std::error_code notEmpty;
			std::filesystem::remove(output / "source", notEmpty);

			GeneratedProgram program;
			std::set<std::filesystem::path> copied;
			xmlNode* root = xmlDocGetRootElement(manifest.get());
			for (xmlNode* node = root ? root->children : nullptr; node; node = node->next)
			{
				if (node->type != XML_ELEMENT_NODE)
				{
					continue;
				}

				const std::string element(reinterpret_cast<const char*>(node->name));
				const std::filesystem::path path = attribute(node, "path");
				if (path.empty() || !copied.insert(path).second)
				{
					continue;
				}

				if (element == "file")
				{
					program.files.push_back(path);
				}
				else if (element == "engine")
				{
					// one of the engine's files, from lib/ in the engine folder, unchanged
					copyFile(request.engineFolder / attribute(node, "from"), output / path);
					program.files.push_back(path);
				}
				else if (element == "license")
				{
					// the engine's licence, from the folder above the engine's
					copyFile((request.engineFolder / ".." / attribute(node, "from")).lexically_normal(), output / path);
					program.files.push_back(path);
				}
				else if (element == "asset")
				{
					if (const EngineFont* font = engineFontAt(request.dataFolder, path)) { writeFile(output / path, font->bytes); }
					else { copyFile(request.dataFolder / path, output / path); }
					program.assets.push_back(path);

					for (const std::filesystem::path& licence : writeLicences(request.dataFolder, path, output / path.parent_path()))
					{
						const std::filesystem::path beside = path.parent_path() / licence;
						if (copied.insert(beside).second) { program.assets.push_back(beside); }
					}
				}
				else if (element == "embedded")
				{
					// a font a written file holds as text: only its licence is copied
					for (const std::filesystem::path& licence : writeLicences(request.dataFolder, path, output))
					{
						if (copied.insert(licence).second) { program.files.push_back(licence); }
					}
				}
			}

			return program;
		}
	}

	bool canGenerate() noexcept
	{
		return true;
	}

	GeneratedProgram generateGame(const GenerateRequest& request)
	{
		const std::filesystem::path stylesheetFile = request.generators / request.target / "generate.xsl";
		if (request.target.empty() || !std::filesystem::exists(stylesheetFile))
		{
			throw GenerateError("no generator for " + request.target + " (looked for " + stylesheetFile.string() + ")");
		}

		const std::filesystem::path gameFile = std::filesystem::absolute(request.gameFile);

		// Read as xgecli reads it, and worked out once, so a game the engine
		// would not load is refused here rather than by the program; the
		// stylesheet can then take the file as the engine does. The engine reads
		// the game's assets relative to the working directory, so it is loaded
		// in the data folder, as xgecli and xgegui play it.
		try
		{
			const WorkingDirectory games(request.dataFolder.empty() ? std::filesystem::current_path() : request.dataFolder);
			const Game check{ readGame(gameFile.string()) };
		}
		catch (const std::exception& error)
		{
			throw GenerateError("could not generate " + gameFile.filename().string() + ": " + error.what());
		}

		const std::filesystem::path output = std::filesystem::absolute(request.output);
		const bool outputWasThere = std::filesystem::exists(output);
		try
		{
			std::filesystem::create_directories(output);
			return transform(request, gameFile, output);
		}
		catch (...)
		{
			// Half a program is no use: a folder made for it goes again.
			if (!outputWasThere)
			{
				std::error_code ignored;
				std::filesystem::remove_all(output, ignored);
			}
			throw;
		}
	}
#else
	bool canGenerate() noexcept
	{
		return false;
	}

	GeneratedProgram generateGame(const GenerateRequest&)
	{
		throw GenerateError("this xgecli was built without libxslt, which --generate needs (vcpkg install libxslt, or libxslt1-dev on Linux, then configure again)");
	}
#endif
}
