// test_xml_text.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for XmlText (xml/text.h): a game file kept exactly as written,
// and edits that change only their own few characters.

#include "xml/text.h"

#include <catch2/catch_test_macros.hpp>


#include <filesystem>
#include <fstream>
#include <sstream>
#include <optional>
#include <string>

using namespace xge;

namespace
{
	std::size_t child(const XmlText& text, std::size_t element, const std::string& name)
	{
		std::optional<std::size_t> found;
		for (const auto index : text.elements(element))
		{
			if (text.node(index).name == name) { found = index; break; }
		}
		INFO("no child " << name);
		REQUIRE(found.has_value());
		return *found;
	}
}

TEST_CASE("every shipped game reads, with game at the root", "[xmltext]")
{
	for (const auto& entry : std::filesystem::directory_iterator("descriptions"))
	{
		const bool scratch = entry.path().generic_string().find("_scratch") != std::string::npos;
		if (entry.path().extension() != ".xml" || scratch) { continue; }
		std::ifstream file(entry.path(), std::ios::binary);
		std::stringstream whole;
		whole << file.rdbuf();
		XmlText text;
		INFO(entry.path().string());
		REQUIRE(text.read(whole.str()));
		CHECK(text.node(text.root()).name == "game");
		CHECK(text.text() == whole.str());
		CHECK(text.written(text.root()).rfind("<game", 0) == 0);
	}
}

TEST_CASE("XmlText reads elements, attributes, text and comments", "[xmltext]")
{
	XmlText text("<?xml version=\"1.0\"?>\n<!-- top -->\n<game a=\"1 &amp; 2\" b='x'>\n  <name>Tom &lt;3&#65;</name>\n  <!-- note -->\n  <empty />\n</game>\n");
	REQUIRE(text.error().empty());
	const auto game = text.root();
	CHECK(text.node(game).attributes.size() == 2);
	CHECK(text.node(game).attributes[0].value == "1 & 2");
	CHECK(text.node(game).attributes[1].value == "x");
	CHECK(text.elements(game).size() == 2);
	CHECK(text.textOf(child(text, game, "name")) == "Tom <3A");
	CHECK(text.node(child(text, game, "empty")).closesItself);
	CHECK(text.holdsElements(game));
	CHECK_FALSE(text.holdsElements(child(text, game, "name")));
	CHECK(text.node(child(text, game, "name")).line == 4);
	const auto path = text.pathOf(child(text, game, "empty"));
	CHECK(text.at(path) == child(text, game, "empty"));
}

TEST_CASE("XmlText refuses what is not well formed and keeps the old text", "[xmltext]")
{
	XmlText text("<game/>");
	CHECK_FALSE(text.read("<game><a></b></game>"));
	CHECK_FALSE(text.error().empty());
	CHECK(text.text() == "<game/>");
	CHECK_FALSE(text.read("<a/><b/>"));
	CHECK_FALSE(text.read("<a x=\"1/>"));
}

TEST_CASE("XmlText attribute edits touch only the attribute", "[xmltext]")
{
	XmlText text("<game>\n  <window name=\"Pong\"  scale=\"2\" />\n</game>\n");
	auto window = child(text, text.root(), "window");
	REQUIRE(text.setAttribute(window, "name", "A & \"B\""));
	CHECK(text.text() == "<game>\n  <window name=\"A &amp; &quot;B&quot;\"  scale=\"2\" />\n</game>\n");
	window = child(text, text.root(), "window");
	REQUIRE(text.setAttribute(window, "fullscreen", "true"));
	CHECK(text.text() == "<game>\n  <window name=\"A &amp; &quot;B&quot;\"  scale=\"2\" fullscreen=\"true\" />\n</game>\n");
	window = child(text, text.root(), "window");
	REQUIRE(text.removeAttribute(window, "scale"));
	CHECK(text.text() == "<game>\n  <window name=\"A &amp; &quot;B&quot;\" fullscreen=\"true\" />\n</game>\n");
	window = child(text, text.root(), "window");
	CHECK_FALSE(text.removeAttribute(window, "nothing"));
}

TEST_CASE("XmlText text edits, on an open and a closed element", "[xmltext]")
{
	XmlText text("<game>\n  <speed>4</speed>\n  <name/>\n</game>\n");
	REQUIRE(text.setText(child(text, text.root(), "speed"), "5 < 6"));
	CHECK(text.text() == "<game>\n  <speed>5 &lt; 6</speed>\n  <name/>\n</game>\n");
	REQUIRE(text.setText(child(text, text.root(), "name"), "Pong"));
	CHECK(text.text() == "<game>\n  <speed>5 &lt; 6</speed>\n  <name>Pong</name>\n</game>\n");
	CHECK(text.textOf(child(text, text.root(), "name")) == "Pong");

	XmlText noted("<game><!-- old --><a/></game>");
	const auto comment = noted.node(noted.root()).children.front();
	CHECK_FALSE(noted.setText(comment, "a -- b"));
	REQUIRE(noted.setText(comment, " new "));
	CHECK(noted.text() == "<game><!-- new --><a/></game>");

	// Lines, however given, end as the file's own do.
	XmlText crlf("<game>\r\n  <!-- old -->\r\n</game>\r\n");
	std::size_t note = 0;
	for (const std::size_t inner : crlf.node(crlf.root()).children)
	{
		if (crlf.node(inner).kind == XmlText::Node::Kind::Comment) { note = inner; }
	}
	REQUIRE(crlf.setText(note, "\n    one\n    two\r\n  "));
	CHECK(crlf.text() == "<game>\r\n  <!--\r\n    one\r\n    two\r\n  -->\r\n</game>\r\n");
}

TEST_CASE("XmlText inserts indented as the neighbours are", "[xmltext]")
{
	XmlText text("<game>\n\t<a/>\n\t<c/>\n</game>\n");
	REQUIRE(text.insert(text.root(), child(text, text.root(), "c"), "<b/>"));
	CHECK(text.text() == "<game>\n\t<a/>\n\t<b/>\n\t<c/>\n</game>\n");
	REQUIRE(text.insert(text.root(), std::nullopt, "<d/>"));
	CHECK(text.text() == "<game>\n\t<a/>\n\t<b/>\n\t<c/>\n\t<d/>\n</game>\n");

	XmlText empty("<game>\n  <objects/>\n</game>\n");
	REQUIRE(empty.insert(child(empty, empty.root(), "objects"), std::nullopt, "<object name=\"x\"/>"));
	CHECK(empty.text() == "<game>\n  <objects>\n    <object name=\"x\"/>\n  </objects>\n</game>\n");
	CHECK_FALSE(empty.insert(empty.root(), std::nullopt, "<broken>"));
	CHECK(empty.error().empty() == false);
}

TEST_CASE("XmlText remove, move and duplicate keep the layout", "[xmltext]")
{
	XmlText text("<game>\n  <a/>\n  <!-- b's -->\n  <b x=\"1\"/>\n  <c/>\n</game>\n");
	REQUIRE(text.move(child(text, text.root(), "a"), 1));
	CHECK(text.text() == "<game>\n  <b x=\"1\"/>\n  <!-- b's -->\n  <a/>\n  <c/>\n</game>\n");
	CHECK_FALSE(text.move(child(text, text.root(), "b"), -1));
	REQUIRE(text.duplicate(child(text, text.root(), "b")));
	CHECK(text.text() == "<game>\n  <b x=\"1\"/>\n  <b x=\"1\"/>\n  <!-- b's -->\n  <a/>\n  <c/>\n</game>\n");
	REQUIRE(text.remove(child(text, text.root(), "c")));
	CHECK(text.text() == "<game>\n  <b x=\"1\"/>\n  <b x=\"1\"/>\n  <!-- b's -->\n  <a/>\n</game>\n");
	CHECK_FALSE(text.remove(text.root()));
}

TEST_CASE("XmlText keeps CRLF line ends in what it puts in", "[xmltext]")
{
	XmlText text("<game>\r\n  <a/>\r\n</game>\r\n");
	REQUIRE(text.insert(text.root(), std::nullopt, "<b/>"));
	CHECK(text.text() == "<game>\r\n  <a/>\r\n  <b/>\r\n</game>\r\n");
	REQUIRE(text.remove(child(text, text.root(), "a")));
	CHECK(text.text() == "<game>\r\n  <b/>\r\n</game>\r\n");
}
