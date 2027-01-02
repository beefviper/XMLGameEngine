// test_orders.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "played.h"
#include "game/wordlist.h"
#include "picture/page.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <filesystem>
#include <fstream>
#include <string>
#include <system_error>

using namespace xge;
using namespace played;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// Two rooms with a lantern in the first, a page that is told things, and a
	// line that Space obeys.
	struct Tale
	{
		std::string deeds = "<deeds><deed name=\"take\"><word>take</word><word>get</word></deed><deed name=\"drop\"><word>drop</word></deed>"
			"<deed name=\"east\"><word>east</word><word>e</word></deed><deed name=\"look\"><word>look</word></deed></deeds>";
		std::string lantern = "<told deed=\"take\"><place into=\"bag\" /><say object=\"story\">You take it.</say></told><told deed=\"drop\"><place><here /></place><say object=\"story\">Down it goes.</say></told>";
		std::string dock = "<told deed=\"east\"><enter scene=\"hall\" /></told><told deed=\"look\"><say object=\"story\">A dock.</say></told>";
		std::string hall = "<told deed=\"look\"><say object=\"story\">A hall.</say></told>";
		std::string any = "<told deed=\"take\" class=\"small\"><say object=\"story\">Too small to hold.</say></told><told deed=\"take\"><say object=\"story\">Take what?</say></told><told><say object=\"story\">Nothing happens.</say></told>";
		std::string obey = "<clear object=\"story\" /><obey word=\"you\" with=\"bag\" />";
		std::string page = "<page><width>600</width><height>200</height></page>";
		std::string more;

		std::string write() const
		{
			std::ofstream out(path);
			out << "<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">"
				"<window name=\"scratch\"><width>800</width><height>600</height><background>black</background><framerate>60</framerate></window>"
				"<variables><variable name=\"unused\">0</variable></variables>" << deeds <<
				"<styles><style name=\"loud\"><color>red</color></style></styles>"
				"<states><state name=\"playing\"><objects>"
				"<object name=\"you\"><sprite><text><word /><size>16</size></text></sprite><position><x>0</x><y>500</y></position>"
				"<entry><most>40</most><letters /><spaces /></entry></object>"
				"<object name=\"bag\"><sprite><text><names class=\"small\" holder=\"bag\"><none>nothing</none></names><size>16</size></text></sprite><position><x>0</x><y>550</y></position></object>"
				"<object name=\"story\"><sprite><text>" << page << "<content>Once.</content><size>16</size></text></sprite><position><x>0</x><y>0</y></position></object>"
				"</objects><scenes><scene name=\"dock\"><objects>"
				"<object name=\"lantern\" class=\"small\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite><position><x>0</x><y>400</y></position>"
				"<called><word>lantern</word><word>lamp</word><content>a brass lantern</content></called>" << lantern << "</object>"
				"<object name=\"crumb\" class=\"small\"><sprite><rectangle><width>10</width><height>10</height></rectangle></sprite><position><x>50</x><y>400</y></position><called><word>crumb</word></called></object>"
				"</objects>" << dock << "</scene><scene name=\"hall\">" << hall << "</scene></scenes>"
				"<inputs><input button=\"space\">" << obey << "</input><input button=\"r\"><reset /></input></inputs>" << more << any << "</state></states></game>";
			return path;
		}

		~Tale()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}

		const std::string path = scratchName("descriptions/told_scratch.xml");
	};

	std::string said(Played& played)
	{
		const Picture& picture = played.get("story").drawn.picture;
		return wordsOnPage(*layOutPage(picture.text, *picture.page), 0, Picture::kAllLetters);
	}

	// What the page says once that is typed.
	std::string told(Played& played, const std::string& line)
	{
		played.game.giveWord(played.get("you"), line);
		played.tap(KeyCode::Space);
		played.frames(1);
		return said(played);
	}
}

TEST_CASE("an order finds its deed and its thing in a line, in any order", "[orders]")
{
	const Tale tale;
	Played played(tale.write());
	CHECK(said(played) == "Once.");
	CHECK(told(played, "please LAMP the get") == "You take it.");
	CHECK(played.get("lantern").variable.at("carried") == 1.0f);
	CHECK_FALSE(played.game.isShown(played.get("lantern")));
}

TEST_CASE("the thing answers first, then the scene, then the state", "[orders]")
{
	const Tale tale;
	Played played(tale.write());
	CHECK(told(played, "look lamp") == "A dock.");
	CHECK(told(played, "take crumb") == "Too small to hold.");
	CHECK(told(played, "take") == "Take what?");
	CHECK(told(played, "drop crumb") == "Nothing happens.");
	CHECK(told(played, "sing") == "Nothing happens.");
	CHECK(told(played, "") == "Nothing happens.");
}

TEST_CASE("a thing kept goes along, is found and listed, and is put down where you are", "[orders]")
{
	const Tale tale;
	Played played(tale.write());
	CHECK(played.get("bag").drawn.picture->text == "nothing");
	told(played, "take lantern");
	CHECK(played.get("bag").drawn.picture->text == "a brass lantern");
	told(played, "e");
	CHECK(told(played, "look") == "A hall.");
	CHECK(told(played, "take crumb") == "Take what?");   // not here
	CHECK(told(played, "drop lamp") == "Down it goes.");
	CHECK(played.game.isShown(played.get("lantern")));
	CHECK(played.get("lantern").variable.at("carried") == 0.0f);
	CHECK(played.get("bag").drawn.picture->text == "nothing");

	// A second time it is there already: refused, so the next one answers.
	CHECK(told(played, "drop lamp") == "Nothing happens.");

	// A new game has it on the dock again, and the page as it was.
	played.tap(KeyCode::R);
	played.frames(1);
	CHECK(said(played) == "Once.");
	CHECK(played.game.isShown(played.get("lantern")));
}

TEST_CASE("the start of a word is enough when the deeds say how much", "[orders]")
{
	Tale tale;
	tale.deeds.replace(0, 7, "<deeds method=\"start\"><letters>4</letters>");
	Played played(tale.write());
	CHECK(told(played, "take lant") == "You take it.");
	CHECK(told(played, "drop lan") == "Nothing happens.");
}

TEST_CASE("what is said goes at the foot of the page, and the oldest lines go when it is full", "[orders]")
{
	Tale tale;
	tale.page = "<page><width>600</width><height>60</height><apart>0</apart></page>";
	tale.obey = "<say object=\"story\" style=\"loud\"><content>You say</content><word object=\"you\" /><content>.</content></say>";
	Played played(tale.write());
	CHECK(told(played, "one") == "Once. You say one.");
	told(played, "two");
	told(played, "three");
	CHECK(told(played, "four") == "You say two. You say three. You say four.");
	const Picture& picture = played.get("story").drawn.picture;
	CHECK(picture.text.find("one") == std::string::npos);
	CHECK(picture.page->inks.size() == 2);
}

TEST_CASE("names are listed in a say too, and a deed can be obeyed with no line", "[orders]")
{
	Tale tale;
	tale.obey = "<clear object=\"story\" /><obey deed=\"look\" />";
	tale.dock = "<told deed=\"look\"><say object=\"story\"><content>You see</content><names class=\"small\"><here /></names><content>.</content></say></told>";
	Played played(tale.write());
	CHECK(told(played, "") == "You see a brass lantern, crumb.");
}

TEST_CASE("a told may ask about what is carried", "[orders]")
{
	Tale tale;
	tale.dock = "<told deed=\"east\"><condition object=\"lantern\" variable=\"carried\"><atleast>1</atleast><enter scene=\"hall\" /></condition><condition object=\"lantern\" variable=\"carried\"><atmost>0</atmost><say object=\"story\">Too dark.</say></condition></told>";
	Played played(tale.write());
	CHECK(told(played, "e") == "Too dark.");
	told(played, "get lamp");
	told(played, "e");
	CHECK(told(played, "look") == "A hall.");
}

TEST_CASE("an order nobody answers is refused", "[orders]")
{
	Tale tale;
	tale.any.clear();
	tale.obey = "<obey word=\"you\"><otherwise><say object=\"story\">What?</say></otherwise></obey>";
	Played played(tale.write());
	CHECK(told(played, "sing") == "Once. What?");
}

TEST_CASE("mistakes in orders are named as the game loads", "[orders]")
{
	const auto refuses = [](const Tale& tale, const std::string& message) { CHECK_THROWS_WITH(Game(tale.write()), ContainsSubstring(message)); };
	{ Tale tale; tale.dock = "<told deed=\"est\"><enter scene=\"hall\" /></told>"; refuses(tale, "no <deed> of that name (did you mean 'east'"); }
	{ Tale tale; tale.page = "<page><width>600</width></page>"; refuses(tale, "has no <height>"); }
	{ Tale tale; tale.hall = "<told deed=\"look\"><place into=\"bag\" /></told>"; refuses(tale, "a <told> with no class="); }
	{ Tale tale; tale.hall = "<told deed=\"look\"><obey deed=\"look\" /></told>"; refuses(tale, "<obey>"); }
	{ Tale tale; tale.lantern += "<told deed=\"east\"><say object=\"bag\">No.</say></told>"; refuses(tale, "is no text with a <page>"); }
	{ Tale tale; tale.deeds = "<deeds><deed name=\"a\"><word>go</word></deed><deed name=\"b\"><word>GO</word></deed></deeds>"; refuses(tale, "is a's too"); }
}
