// test_schema_guide.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026
//
// Catch2 tests for SchemaGuide (load/xsd.h): xgedef.xsd read as answers for
// an editor - what each element may hold, its attributes and the kind of
// each value.

#include "load/xsd.h"
#include "xml/document.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <initializer_list>
#include <string>
#include <vector>

using namespace xge;

namespace
{
	SchemaGuide& guide()
	{
		static SchemaGuide loaded;
		static const bool ok = loaded.load("xgedef.xsd", XmlDocumentFactory::defaultBackend());
		REQUIRE(ok);
		return loaded;
	}

	std::vector<std::string> childNames(SchemaPlace place)
	{
		std::vector<std::string> names;
		for (const SchemaGuide::Child& each : guide().children(place)) { names.push_back(guide().name(each.place)); }
		return names;
	}

	const SchemaGuide::Child* childNamed(SchemaPlace place, const std::string& name)
	{
		static std::vector<SchemaGuide::Child> kept;
		kept = guide().children(place);
		const auto found = std::find_if(kept.begin(), kept.end(), [&](const SchemaGuide::Child& each) { return guide().name(each.place) == name; });
		return found == kept.end() ? nullptr : &*found;
	}

	// The place at the end of a path of element names from the root.
	SchemaPlace at(std::initializer_list<const char*> path)
	{
		SchemaPlace place = guide().root();
		for (const char* name : path) { place = guide().child(place, name); }
		return place;
	}
}

TEST_CASE("the schema guide names the root and what it holds, in order", "[schema][guide]")
{
	REQUIRE(guide().name(guide().root()) == "game");
	const std::vector<std::string> names = childNames(guide().root());
	REQUIRE(names.size() >= 6);
	CHECK(names.front() == "window");
	CHECK(names[1] == "time");
	CHECK(names[2] == "screen");
	CHECK(names[3] == "physics");
	CHECK(names[4] == "sums");
	CHECK(names[5] == "random");
	CHECK(std::find(names.begin(), names.end(), "states") != names.end());

	const SchemaGuide::Child* window = childNamed(guide().root(), "window");
	REQUIRE(window);
	CHECK(window->fewest == 1);
	CHECK(window->most == 1);
	const SchemaGuide::Child* paths = childNamed(guide().root(), "paths");
	REQUIRE(paths);
	CHECK(paths->fewest == 0);
}

TEST_CASE("the schema guide gives each value its kind", "[schema][guide]")
{
	// <window name=>: required text; <scale> a whole number; <fullscreen /> holds nothing.
	const SchemaPlace window = at({ "window" });
	REQUIRE(window);
	const std::vector<SchemaGuide::Attribute> attributes = guide().attributes(window);
	REQUIRE(attributes.size() == 1);
	CHECK(attributes[0].name == "name");
	CHECK(attributes[0].required);
	CHECK(attributes[0].value.kind == SchemaValue::Kind::Text);

	CHECK(guide().text(at({ "window", "scale" })).kind == SchemaValue::Kind::Whole);
	CHECK(guide().text(at({ "window", "fullscreen" })).kind == SchemaValue::Kind::None);
	CHECK(guide().documentation(at({ "window", "scale" })).find("scale") == 0);
}

TEST_CASE("the schema guide lists the words of a list, and finds repeated children", "[schema][guide]")
{
	// Somewhere under the states, an object: its facing is one of four ways,
	// and it may have any number of sprites.
	const SchemaPlace object = at({ "states", "objects", "object" });
	REQUIRE(object);
	const SchemaValue facing = guide().text(guide().child(object, "facing"));
	CHECK(facing.kind == SchemaValue::Kind::Words);
	CHECK(std::find(facing.words.begin(), facing.words.end(), "left") != facing.words.end());

	const SchemaGuide::Child* sprite = childNamed(object, "sprite");
	REQUIRE(sprite);
	CHECK(sprite->most == -1);
	CHECK_FALSE(guide().child(object, "nothing"));
}
