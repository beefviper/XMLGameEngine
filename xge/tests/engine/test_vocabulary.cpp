// test_vocabulary.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026
//
// Catch2 tests that keep the language honest while it is cut: every word the
// schema has is used by some game (or is listed below with why it stays),
// every word is in the reference docs, and every game lives through a short
// run of random keys. That every command the schema has is a verb, and every
// verb a command, is test_verbs.cpp's.

#include "cli.h"
#include "engine/folder.h"
#include "random_keys.h"
#include "xml/document.h"

#include <catch2/catch_test_macros.hpp>

#include <filesystem>
#include <fstream>
#include <map>
#include <set>
#include <sstream>
#include <string>
#include <vector>

using namespace xge;

namespace
{
	// Every name an element of the tree under `node` has, and, with `named`,
	// the name= of every element called that instead (the schema's
	// xs:element name="...").
	void collect(const XmlNode& node, std::set<std::string>& out, const std::string& named = {})
	{
		if (named.empty()) { out.insert(node.getName()); }
		else if (node.getName() == named && !node.getAttribute("name").empty()) { out.insert(node.getAttribute("name")); }
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			collect(*child, out, named);
		}
	}

	std::set<std::string> schemaWords()
	{
		auto schema = XmlDocumentFactory::create(XmlBackend::TinyXml2);
		REQUIRE(schema->load(findSchema("descriptions/volley.xml", "../xgedef.xsd").string()));
		std::set<std::string> words;
		collect(*schema->getRootElement(), words, "xs:element");
		REQUIRE(words.size() > 100);
		return words;
	}

	// Each word the games use: the games that use it.
	std::map<std::string, std::set<std::string>> gameWords()
	{
		std::map<std::string, std::set<std::string>> used;
		for (const std::string& file : played::shippedGames(gameFilesIn("descriptions")))
		{
			auto document = XmlDocumentFactory::create(XmlBackend::TinyXml2);
			REQUIRE(document->load(file));
			std::set<std::string> words;
			collect(*document->getRootElement(), words);
			const std::string game = std::filesystem::path(file).stem().string();
			for (const std::string& word : words) { used[word].insert(game); }
		}
		return used;
	}

	// Words no game uses, and why each stays for now, until a game takes it up
	// or it goes from the schema.
	const std::map<std::string, std::string> kUnused{
		{ "physics", "each shipped game plays the same by any of them, and is written out as swept" },
		{ "nearby", "physics' own; it matters to a crowd larger than any game has" },
		{ "fraction", "physics' own" },
		{ "bodies", "physics' own; the three games with bodies are tuned to the usual way" },
		{ "read", "a page's own, turning it; the one shipped game with a page rolls it" },
		{ "pointer", "a menu's own; the one shipped game with a menu marks by color" },
		{ "talks", "a talk's own, until a shipped game has one" },
		{ "talk", "a talk's own, until a shipped game has one" },
		{ "answers", "a talk's own, until a shipped game has one" },
		{ "answer", "a talk's own, until a shipped game has one" },
		{ "things", "a bag's own, until a shipped game has one" },
		{ "room", "a bag's own, until a shipped game has one" },
		{ "speaker", "a talk's own, until a shipped game has one" },
		{ "digits", "an entry's own; the shipped games with one take letters alone" },
		{ "angles", "sums' own; how a much weaker machine would do them, which changes where a shot goes" },
		{ "directions", "sums' own" },
		{ "bands", "a darkness' own, for a machine with few colors; the one game with a darkness is smooth" },
		{ "dot", "a darkness' own, for a screen of two colors" },
		{ "distances", "sums' own" },
		{ "speeds", "sums' own; it changes how fast a game goes" },
		{ "modulo", "how a congruential draws; no shipped game is made of one" },
		{ "shifts", "for a machine that cannot look at a whole crowd in a frame" },
		{ "tiles", "for one that cannot search a whole maze in a frame" },
		{ "flat", "what stands on a map that is seen turned, and is a button or a cursor" },
		{ "keys", "a view's own; every shipped game on a turned map walks by its grid" },
	};
}

TEST_CASE("every word of the schema is used by some game, or is listed with why it stays", "[vocabulary]")
{
	const std::set<std::string> words = schemaWords();
	const auto used = gameWords();

	for (const std::string& word : words)
	{
		const auto games = used.find(word);
		if (games != used.end())
		{
			CHECK_FALSE(kUnused.count(word)); // listed, and now a game uses it: take it off the list
			continue;
		}
		INFO("<" << word << "> is used by no game: use it in one, take it out of the schema, or list it in kUnused with why it stays");
		CHECK(kUnused.count(word));
	}
	for (const auto& [word, why] : kUnused)
	{
		INFO("kUnused lists <" << word << ">, which the schema does not have");
		CHECK(words.count(word));
	}

	// The words one game alone uses.
	std::ostringstream alone;
	int count = 0;
	for (const auto& [word, games] : used)
	{
		if (games.size() == 1 && words.count(word)) { alone << " " << word << " (" << *games.begin() << ")"; ++count; }
	}
	WARN(count << " words one game alone uses:" << alone.str());

	// What a game writes is a word of the schema.
	for (const auto& [word, games] : used)
	{
		INFO("<" << word << "> is in " << *games.begin() << " and not in the schema");
		CHECK(words.count(word));
	}
}

TEST_CASE("every word of the schema is in the reference docs", "[vocabulary]")
{
	// The docs are in the repository the program was built from, beside xge/.
	const std::filesystem::path docs = std::filesystem::path(XGE_ENGINE_FOLDER) / ".." / "docs" / "reference";
	if (!std::filesystem::is_directory(docs)) { SKIP("no docs/reference beside " << XGE_ENGINE_FOLDER); }

	std::string text;
	for (const auto& entry : std::filesystem::directory_iterator(docs))
	{
		if (entry.path().extension() != ".md") { continue; }
		std::ifstream in(entry.path(), std::ios::binary);
		std::ostringstream read;
		read << in.rdbuf();
		text += read.str();
	}
	REQUIRE_FALSE(text.empty());

	for (const std::string& word : schemaWords())
	{
		// As a tag (`<word>`, `<word />`, in a table or an example) or as a name in code.
		const bool named = text.find("<" + word + ">") != std::string::npos || text.find("<" + word + " ") != std::string::npos
			|| text.find("<" + word + "/") != std::string::npos || text.find("`" + word + "`") != std::string::npos;
		INFO("<" << word << "> is in no page of docs/reference");
		CHECK(named);
	}
}
