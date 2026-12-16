// test_places.cpp
// XML Game Engine
// author: beefviper
// date: Oct 27, 2026
//
// Catch2 tests for where each command goes: the groups the schema sorts the
// commands into and the places that take them (a rule, an action, a timer, a
// state's keys), the commands an action, a rule and a timer now all run, an
// action that runs itself again turned away, and both schema checkers on a
// command out of its place.

#include "played.h"
#include "file_text.h"
#include "engine/folder.h"
#include "load/xml.h"
#include "load/xsd.h"
#include "xml/document.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <fstream>
#include <iterator>
#include <string>

using namespace xge;
using played::box;
using played::Played;
using played::Scratch;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// What the loader alone says, with no schema to turn it away first: the
	// game written without naming one.
	std::string looseError(const std::string& objects, const std::string& onSpace)
	{
		const Scratch file(objects, onSpace);
		std::string text;
		{
			std::ifstream in(file.path);
			text = fileText(in);
		}
		const std::string named = " xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\"";
		text.erase(text.find(named), named.size());
		{
			std::ofstream out(file.path);
			out << text;
		}
		try
		{
			Game game(file.path);
		}
		catch (const std::exception& thrown)
		{
			return thrown.what();
		}
		return {};
	}

	// Whether this project's own schema checker takes the scratch game.
	bool weakAccepts(const std::string& objects, const std::string& onSpace)
	{
		const Scratch file(objects, onSpace);
		auto document = XmlDocumentFactory::create(XmlBackend::TinyXml2);
		REQUIRE(document->load(file.path));
		XsdLiteValidator validator;
		REQUIRE(validator.loadSchema(findSchema("descriptions/volley.xml", "../xgedef.xsd").string(), XmlBackend::TinyXml2));
		return validator.validate(*document->getRootElement());
	}
}

TEST_CASE("an action stops, turns back, lets out and runs another action", "[places][action]")
{
	const std::string ship = box("ship", 400, 300, "<velocity><x>120</x><y>0</y></velocity>"
		"<actions><action name=\"back\"><reverse /></action>"
		"<action name=\"turn\"><trigger object=\"ship\" action=\"back\" /><inc variable=\"ship.turns\" /></action>"
		"<action name=\"halt\"><stop /></action></actions>"
		"<variables><variable name=\"turns\">0</variable></variables>");
	const Scratch file(ship, "<trigger object=\"ship\" action=\"turn\" />");
	Played play(file.path);

	play.tap(KeyCode::Space);
	CHECK(play.get("ship").velocity.x == Approx(-120));
	CHECK(play.get("ship").variable.at("turns") == Approx(1));

	play.engine.handleKeyPressed(KeyCode::Space);
	play.engine.handleKeyReleased(KeyCode::Space);
	CHECK(play.get("ship").velocity.x == Approx(120));
}

TEST_CASE("a collision rule can fire", "[places][fire]")
{
	const std::string shot = "<object name=\"shot\"><sprite><rectangle><width>2</width><height>2</height></rectangle></sprite>"
		"<velocity><x>0</x><y>-240</y></velocity><most>1</most></object>";
	const std::string bumper = box("bumper", 400, 100, "<velocity><x>0</x><y>-300</y></velocity>"
		"<collisions><collision edge=\"top\"><fire object=\"shot\" /><stop /></collision></collisions>");
	const Scratch file(bumper, "<pop />", {}, shot);
	Played play(file.path);

	CHECK(play.count("shot") == 0);
	play.frames(30);
	CHECK(play.count("shot") == 1);
}

TEST_CASE("an action that runs itself again, round a circle of <trigger>s, is turned away", "[places][errors]")
{
	const Scratch file(box("ship", 0, 0, "<actions><action name=\"a\"><trigger object=\"ship\" action=\"b\" /></action>"
		"<action name=\"b\"><trigger object=\"ship\" action=\"a\" /></action></actions>"), "<trigger object=\"ship\" action=\"a\" />");
	REQUIRE_THROWS_WITH(Game(file.path), ContainsSubstring("run actions in a circle"));
}

TEST_CASE("a command out of its place: the schema turns it away, and so does the loader without one", "[places][schema]")
{
	struct Misplaced
	{
		const char* what;
		std::string objects;
		std::string onSpace;
		const char* loaderSays;
		bool schemaSays; // a rule's kind is in its attributes, which the schema cannot tell apart
	};
	const Misplaced cases[] = {
		{ "a <wrap /> in a rule about another object", box("a", 0, 0, "<collisions><collision object=\"b\"><wrap /></collision></collisions>") + box("b", 50, 0), "<pop />",
			"<wrap /> does nothing in a <collision> with another object", false },
		{ "a <move> on a key", box("a", 0, 0), "<move direction=\"left\">2</move>", "<move> does nothing in an <input>", true },
		{ "a <push> in an object's timer", box("a", 0, 0, "<timers><timer><every>1</every><push state=\"playing\" /></timer></timers>"), "<pop />",
			"<push> does nothing in an object's <timer>", true },
		{ "a <hold> in an action", box("a", 0, 0, "<actions><action name=\"x\"><hold button=\"left\" /></action></actions>"), "<pop />", "<hold> does nothing in an <action>", true },
	};

	for (const Misplaced& misplaced : cases)
	{
		DYNAMIC_SECTION(misplaced.what)
		{
			CHECK(weakAccepts(misplaced.objects, misplaced.onSpace) != misplaced.schemaSays);
			const Scratch file(misplaced.objects, misplaced.onSpace);
			CHECK_THROWS(Game(file.path));
			// One naming no schema is checked against the engine's own too.
			CHECK_THAT(looseError(misplaced.objects, misplaced.onSpace), ContainsSubstring(misplaced.schemaSays ? "failed to validate against the schema" : misplaced.loaderSays));
		}
	}
}

TEST_CASE("object= on <centered>, <left>, <right>, <top> and <bottom> measures from that object as it starts", "[places][anchors]")
{
	const auto board = std::string("<object name=\"board\"><sprite><rectangle><width>200</width><height>100</height></rectangle></sprite>"
		"<position><x>100</x><y>50</y></position></object>");
	const auto piece = [](const std::string& name, const std::string& x, const std::string& y)
	{
		return "<object name=\"" + name + "\"><sprite><rectangle><width>20</width><height>10</height></rectangle></sprite>"
			"<position><x>" + x + "</x><y>" + y + "</y></position></object>";
	};
	const played::Scratch file(board
		+ piece("middle", "<centered object=\"board\" />", "<centered object=\"board\"><offset>5</offset></centered>")
		+ piece("corner", "<right object=\"board\"><offset>8</offset></right>", "<bottom object=\"board\" />")
		+ piece("near", "<left object=\"board\"><offset>4</offset></left>", "<top object=\"board\"><offset>2</offset></top>"),
		"<pop />");
	played::Played play(file.path);
	CHECK(play.get("middle").position.x == 190.0f); // 100 + 100 - 10
	CHECK(play.get("middle").position.y == 100.0f); // 50 + 50 + 5 - 5
	CHECK(play.get("corner").position.x == 272.0f); // 300 - 20 - 8
	CHECK(play.get("corner").position.y == 140.0f); // 150 - 10
	CHECK(play.get("near").position.x == 104.0f);
	CHECK(play.get("near").position.y == 52.0f);

	const played::Scratch after(piece("early", "<centered object=\"board\" />", "0") + board, "<pop />");
	CHECK_THROWS_WITH(xge::Game(after.path), Catch::Matchers::ContainsSubstring("comes after it in the file"));
	const played::Scratch text(board + piece("odd", "<centered object=\"board\">5</centered>", "0"), "<pop />");
	CHECK_THROWS_WITH(xge::Game(text.path), Catch::Matchers::ContainsSubstring("holds at most an <offset>"));
}
