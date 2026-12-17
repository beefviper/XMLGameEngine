// generate.cpp
// XML Game Engine
// author: beefviper
// date: Oct 5, 2026

#include "generate.h"

#include "game/game.h"
#include "load/xml.h"

#include <cctype>
#include <ctime>
#include <system_error>

#if XGE_WITH_XSLT
#include <libexslt/exslt.h>
#include <libxml/parser.h>
#include <libxml/tree.h>
#include <libxslt/transform.h>
#include <libxslt/variables.h>
#include <libxslt/xslt.h>
#include <libxslt/xsltInternals.h>
#include <libxslt/xsltutils.h>

#include <algorithm>
#include <cstdarg>
#include <cstdio>
#include <fstream>
#include <iterator>
#include <memory>
#include <set>
#include <string_view>
#include <utility>
#endif

namespace xge
{
	std::string gameFunctionName(const std::filesystem::path& gameFile)
	{
		// Words split at anything that is not a letter or digit, run together
		// in camel case, never starting with a digit; as camel in text.xsl.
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

		const xmlChar* xml(const std::string& text)
		{
			return reinterpret_cast<const xmlChar*>(text.c_str());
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

			// A target may first put the game in the shape it writes from
			// (prepare.xsl): the same game, said more plainly.
			const std::filesystem::path prepareFile = std::filesystem::absolute(targetFolder / "prepare.xsl");
			if (std::filesystem::exists(prepareFile))
			{
				const Stylesheet prepare(xsltParseStylesheetFile(xml(prepareFile.string())));
				if (!prepare)
				{
					throw GenerateError(withMessages("could not read the stylesheet " + prepareFile.string(), messages));
				}
				Document prepared(xsltApplyStylesheet(prepare.get(), game.get(), nullptr));
				if (!prepared)
				{
					throw GenerateError(withMessages("could not prepare " + gameFile.filename().string() + " for " + request.target, messages));
				}
				game = std::move(prepared);
			}

			const std::filesystem::path stylesheetFile = std::filesystem::absolute(targetFolder / "generate.xsl");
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

			// A program is laid out in source/ and engine/, which exsl:document
			// does not make for the files it writes there.
			std::filesystem::create_directories(output / "source");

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
					copyFile(request.dataFolder / path, output / path);
					program.assets.push_back(path);

					// A font's licence beside it, named after it
					// (pressstart2p.ttf, pressstart2p-ofl.txt), goes with it.
					const std::string extension = path.extension().string();
					const std::filesystem::path folder = (request.dataFolder / path).parent_path();
					if ((extension == ".ttf" || extension == ".otf") && std::filesystem::is_directory(folder))
					{
						const std::string prefix = path.stem().string() + "-";
						for (const auto& entry : std::filesystem::directory_iterator(folder))
						{
							const std::string file = entry.path().filename().string();
							const std::filesystem::path licence = path.parent_path() / file;
							if (entry.is_regular_file() && file.rfind(prefix, 0) == 0 && entry.path().extension() == ".txt" && copied.insert(licence).second)
							{
								copyFile(entry.path(), output / licence);
								program.assets.push_back(licence);
							}
						}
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

	namespace
	{
		// The upgraded file laid out as its writer laid it out where libxml2
		// does not keep that: what comes before <game> (the comments heading
		// the file, the blank lines between them) as written, and an empty
		// tag closed " />" as the games write it, not "/>".
		std::string asWritten(const std::string& original, const std::string& upgraded)
		{
			const std::size_t rootWas = original.find("<game");
			const std::size_t rootIs = upgraded.find("<game");
			std::string text = rootWas == std::string::npos || rootIs == std::string::npos
				? upgraded
				: original.substr(0, rootWas) + upgraded.substr(rootIs);
			std::erase(text, '\r');

			std::string laidOut;
			laidOut.reserve(text.size() + text.size() / 32);
			std::size_t at = 0;
			while (at < text.size())
			{
				// comments and CDATA as they are
				std::size_t past = at;
				for (const auto& [open, close] : { std::pair<std::string_view, std::string_view>{ "<!--", "-->" }, { "<![CDATA[", "]]>" } })
				{
					if (text.compare(at, open.size(), open) == 0)
					{
						const std::size_t end = text.find(close, at);
						past = end == std::string::npos ? text.size() : end + close.size();
					}
				}
				if (past > at)
				{
					laidOut.append(text, at, past - at);
					at = past;
					continue;
				}
				if (text.compare(at, 2, "/>") == 0 && !laidOut.empty() && laidOut.back() != ' ') { laidOut += ' '; }
				laidOut += text[at++];
			}
			return laidOut;
		}
	}

	int upgradeGame(const std::filesystem::path& gameFile, const std::filesystem::path& upgrades)
	{
		std::string messages;
		const MessageCollector collector(messages);

		std::ifstream in(gameFile, std::ios::binary);
		const std::string text((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
		if (!in && !in.eof())
		{
			throw GenerateError("could not read " + gameFile.string());
		}

		Document game(xmlReadMemory(text.data(), static_cast<int>(text.size()), gameFile.string().c_str(), nullptr, XML_PARSE_NONET));
		if (!game)
		{
			throw GenerateError(withMessages("could not read " + gameFile.string(), messages));
		}

		const std::string written = attribute(xmlDocGetRootElement(game.get()), "version");
		int version = 0;
		try
		{
			version = written.empty() ? 0 : std::stoi(written);
		}
		catch (const std::exception&)
		{
			throw GenerateError(gameFile.filename().string() + ": <game version=\"" + written + "\"> is not a whole number");
		}
		if (version > languageVersion)
		{
			throw GenerateError(gameFile.filename().string() + " is written for version " + written
				+ " of the language; this engine reads up to version " + std::to_string(languageVersion));
		}
		if (version == languageVersion)
		{
			return version;
		}

		for (int step = version + 1; step <= languageVersion; ++step)
		{
			const std::filesystem::path stylesheetFile = std::filesystem::absolute(upgrades / (std::to_string(step) + ".xsl"));
			const Stylesheet style(xsltParseStylesheetFile(xml(stylesheetFile.string())));
			if (!style)
			{
				throw GenerateError(withMessages("could not read the stylesheet " + stylesheetFile.string(), messages));
			}
			Document upgraded(xsltApplyStylesheet(style.get(), game.get(), nullptr));
			if (!upgraded)
			{
				throw GenerateError(withMessages("could not upgrade " + gameFile.filename().string() + " to version " + std::to_string(step), messages));
			}
			game = std::move(upgraded);
		}

		// The last stylesheet's own <xsl:output> says how it is written.
		const std::filesystem::path lastFile = std::filesystem::absolute(upgrades / (std::to_string(languageVersion) + ".xsl"));
		const Stylesheet last(xsltParseStylesheetFile(xml(lastFile.string())));
		xmlChar* result = nullptr;
		int length = 0;
		if (!last || xsltSaveResultToString(&result, &length, game.get(), last.get()) != 0)
		{
			throw GenerateError(withMessages("could not write the upgraded " + gameFile.filename().string(), messages));
		}
		std::string upgradedText = asWritten(text, std::string(reinterpret_cast<const char*>(result), static_cast<std::size_t>(length)));
		xmlFree(result);

		// libxml2 reads a CR LF as LF: a file written with CR LF keeps them.
		if (text.find("\r\n") != std::string::npos)
		{
			std::string crlf;
			crlf.reserve(upgradedText.size() + upgradedText.size() / 16);
			for (const char each : upgradedText)
			{
				if (each == '\n') { crlf += '\r'; }
				crlf += each;
			}
			upgradedText = std::move(crlf);
		}

		std::ofstream out(gameFile, std::ios::binary | std::ios::trunc);
		out << upgradedText;
		if (!out)
		{
			throw GenerateError("could not write " + gameFile.string());
		}
		return version;
	}
#else
	bool canGenerate() noexcept
	{
		return false;
	}

	int upgradeGame(const std::filesystem::path&, const std::filesystem::path&)
	{
		throw GenerateError("this xgecli was built without libxslt, which --upgrade needs (vcpkg install libxslt, or libxslt1-dev on Linux, then configure again)");
	}

	GeneratedProgram generateGame(const GenerateRequest&)
	{
		throw GenerateError("this xgecli was built without libxslt, which --generate needs (vcpkg install libxslt, or libxslt1-dev on Linux, then configure again)");
	}
#endif
}
