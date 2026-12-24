// test_new_verbs.cpp
// XML Game Engine
// author: beefviper
// date: Sept 30, 2026
//
// Catch2 tests for the verbs the road-and-river crossing added, on their
// own: how dec, hop, wrap and ride parse and print, what a collision rule
// about another object can do now (reset, inc, dec, move, ride), and the new
// named colors. The verbs at work in a whole game are in games/tests/lilyrun.xml.
// Also here: an amount on inc and dec.

#include "picture/color.h"
#include "game/command.h"
#include "play/executor.h"
#include "game/game.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <sstream>
#include <variant>

using namespace xge;

namespace
{
	// A rule of `self`'s about touching `other` on that edge of its own.
	bool runTouching(CommandExecutor& executor, const Command& command, Object& self, Object& other, Edge edge)
	{
		const Touch touch = touchAcross(edge);
		return executor.run(command, Doer::meeting(self, other, touch));
	}

	float evaluatePlainNumber(const WrittenValue& value)
	{
		return std::stof(value.text);
	}

	WrittenCommand tag(const std::string& verb)
	{
		WrittenCommand command;
		command.verb = verb;
		return command;
	}

	WrittenCommand step(const std::string& verb, const std::string& direction, const std::string& amount)
	{
		WrittenCommand command = tag(verb);
		command.direction = direction;
		if (verb == "hop") { command.own.emplace<WrittenHop>().distance = WrittenValue::expression(amount); }
		else { command.own.emplace<WrittenMove>().step = WrittenValue::expression(amount); }
		return command;
	}
}

TEST_CASE("<dec variable=\"owner.variable\" /> makes a CmdDecrement", "[new_verbs][command_parsing]")
{
	WrittenCommand dec = tag("dec");
	dec.variable = "duckling.lives";

	const auto commands = makeCommands({ dec, tag("reset") }, evaluatePlainNumber);

	REQUIRE(commands.size() == 2);
	REQUIRE(std::holds_alternative<CmdDecrement>(commands[0]));
	CHECK(std::get<CmdDecrement>(commands[0]).target.written() == "duckling.lives");
	CHECK(std::holds_alternative<CmdReset>(commands[1]));
}

TEST_CASE("<hop direction=\"...\">distance</hop> makes a CmdHop in that direction", "[new_verbs][command_parsing]")
{
	const auto commands = makeCommands({
		step("hop", "up", "48"), step("hop", "down", "48"), step("hop", "left", "24"), step("hop", "right", "12") },
		evaluatePlainNumber);

	REQUIRE(commands.size() == 4);
	const Direction expected[] = { Direction::Up, Direction::Down, Direction::Left, Direction::Right };
	const float distance[] = { 48.0f, 48.0f, 24.0f, 12.0f };
	for (std::size_t i = 0; i < 4; ++i)
	{
		REQUIRE(std::holds_alternative<CmdHop>(commands[i]));
		CHECK(std::get<CmdHop>(commands[i]).direction == expected[i]);
		CHECK(std::get<CmdHop>(commands[i]).distance == distance[i]);
	}
}

TEST_CASE("<move> and <hop> need a direction they know", "[new_verbs][command_parsing]")
{
	REQUIRE_THROWS_WITH(makeCommands({ step("move", "sideways", "2") }, evaluatePlainNumber),
		"<move> has direction=\"sideways\"; expected up, down, left or right");
}

TEST_CASE("<wrap /> and <ride /> are collision verbs", "[new_verbs][command_parsing]")
{
	const auto commands = makeCommands({ tag("wrap"), tag("ride") }, evaluatePlainNumber);

	REQUIRE(commands.size() == 2);
	CHECK(std::holds_alternative<CmdWrap>(commands[0]));
	CHECK(std::holds_alternative<CmdRide>(commands[1]));
}

TEST_CASE("the new commands print the way they are written", "[new_verbs][command_parsing]")
{
	std::ostringstream out;
	out << Command{ CmdDecrement{ { "duckling", "lives" } } } << ' '
		<< Command{ CmdHop{ Direction::Left, 48.0f, {}, 0.0f, 0.0f, {} } } << ' '
		<< Command{ CmdWrap{} } << ' '
		<< Command{ CmdRide{} };

	CHECK(out.str() == "dec(duckling.lives) hop.left(48) wrap ride");
}

TEST_CASE("the new colors are named, opaque, and different from each other", "[new_verbs][colors]")
{
	const char* names[] = {
		"grey", "darkgrey", "lightgrey", "brown", "orange",
		"purple", "darkblue", "darkgreen", "forestgreen",
	};

	for (const char* name : names)
	{
		INFO(name);
		CHECK(colorFromName(name).a == 255);
	}

	const Color darkgreen = colorFromName("darkgreen");
	const Color forestgreen = colorFromName("forestgreen");
	const Color green = colorFromName("green");
	CHECK((darkgreen.r != forestgreen.r || darkgreen.g != forestgreen.g || darkgreen.b != forestgreen.b));
	CHECK(forestgreen.g < green.g); // the lily pads are the brightest green there is

	// A name nobody knows is still see-through, as before.
	CHECK(colorFromName("chartreuse").a == 0);
}

namespace
{
	// lilyrun.xml's duckling and its reeds, sized as a backend would.
	struct Pair
	{
		Game game{ "descriptions/lilyrun.xml" };
		CommandExecutor executor{ game };
		Object& duckling;
		Object& reeds;

		Pair() : duckling(game.object("duckling")), reeds(game.object("reeds"))
		{
			duckling.size = { 40.0f, 32.0f };
			reeds.size = { 624.0f, 48.0f };
			game.setCurrentState("playing");
		}
	};
}

TEST_CASE("a rule about another object can reset, move, count and ride", "[new_verbs][collision_rules]")
{
	Pair pair;

	pair.duckling.position = { 100.0f, 100.0f };
	runTouching(pair.executor, Command{ CmdMove{ Direction::Up, 10.0f } }, pair.duckling, pair.reeds, Edge::Top);
	CHECK(pair.duckling.position.x == 100.0f);
	CHECK(pair.duckling.position.y == 90.0f);

	runTouching(pair.executor, Command{ CmdReset{} }, pair.duckling, pair.reeds, Edge::Top);
	CHECK(pair.duckling.position.x == pair.game.startOf(pair.duckling).position.x);
	CHECK(pair.duckling.position.y == pair.game.startOf(pair.duckling).position.y);

	runTouching(pair.executor, Command{ CmdIncrement{ { "duckling", "score" } } }, pair.duckling, pair.reeds, Edge::Top);
	runTouching(pair.executor, Command{ CmdDecrement{ { "duckling", "lives" } } }, pair.duckling, pair.reeds, Edge::Top);
	CHECK(pair.duckling.variable.at("score") == 1.0f);
	CHECK(pair.duckling.variable.at("lives") == 2.0f);

	pair.reeds.velocity = { 2.5f, 0.0f };
	runTouching(pair.executor, Command{ CmdRide{} }, pair.duckling, pair.reeds, Edge::Top);
	CHECK(pair.duckling.riding.x == 2.5f);
	CHECK(pair.duckling.velocity.x == 0.0f); // its own velocity is not touched
}

TEST_CASE("a hop and a ride are only for the frame they were asked for", "[new_verbs][ride][hop]")
{
	Pair pair;

	pair.duckling.position = { 300.0f, 630.0f };
	pair.executor.executeInput(Command{ CmdTriggerAction{ "duckling", "up" } }, true);
	CHECK(pair.duckling.hopPending.y == -48.0f);

	// Letting go of the key asks for nothing, and takes nothing back.
	pair.executor.executeInput(Command{ CmdTriggerAction{ "duckling", "up" } }, false);
	CHECK(pair.duckling.hopPending.y == -48.0f);

	pair.game.updateObjects(xge::kSixtieth);
	CHECK(pair.duckling.position.y == 630.0f - 48.0f);
	CHECK(pair.duckling.hopPending.y == 0.0f);
}

// ------------------------------------------------------------ inc and dec with an amount

TEST_CASE("<inc> and <dec> change by 1 unless they are given an amount", "[new_verbs][command_parsing]")
{
	WrittenCommand bare = tag("inc");
	bare.variable = "duckling.score";

	WrittenCommand five = tag("inc");
	five.variable = "duckling.score";
	five.own = WrittenInc{ WrittenValue::expression("5") };

	WrittenCommand three = tag("dec");
	three.variable = "duckling.lives";
	three.own = WrittenDec{ WrittenValue::expression("3") };

	const auto commands = makeCommands({ bare, five, three }, evaluatePlainNumber);

	REQUIRE(commands.size() == 3);
	CHECK(std::get<CmdIncrement>(commands[0]).amount == 1.0f);
	CHECK(std::get<CmdIncrement>(commands[1]).amount == 5.0f);
	CHECK(std::get<CmdDecrement>(commands[2]).amount == 3.0f);
}

TEST_CASE("an <inc> or <dec> amount is added to or taken off the variable", "[new_verbs][collision_rules]")
{
	Pair pair;

	runTouching(pair.executor, Command{ CmdIncrement{ { "duckling", "score" }, 5.0f } }, pair.duckling, pair.reeds, Edge::Top);
	runTouching(pair.executor, Command{ CmdIncrement{ { "duckling", "score" }, 2.5f } }, pair.duckling, pair.reeds, Edge::Top);
	CHECK(pair.duckling.variable.at("score") == 7.5f);

	runTouching(pair.executor, Command{ CmdDecrement{ { "duckling", "lives" }, 2.0f } }, pair.duckling, pair.reeds, Edge::Top);
	CHECK(pair.duckling.variable.at("lives") == 1.0f);
}

TEST_CASE("an amount shows in how <inc> and <dec> print, and a plain one does not", "[new_verbs][command_parsing]")
{
	std::ostringstream out;
	out << Command{ CmdIncrement{ { "duckling", "score" } } } << ' ' << Command{ CmdIncrement{ { "duckling", "score" }, 10.0f } } << ' '
		<< Command{ CmdDecrement{ { "duckling", "lives" }, 2.0f } };

	CHECK(out.str() == "inc(duckling.score) inc(duckling.score, 10) dec(duckling.lives, 2)");
}
