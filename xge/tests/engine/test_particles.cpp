// test_particles.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// Catch2 tests for <particles>: what a <burst> and a <stream> make, by each
// way to fly, and that the game goes the same with them or without.

#include "played.h"
#include "play/particles.h"
#include "window/picture.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <cmath>
#include <cstddef>
#include <fstream>
#include <optional>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using namespace played;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	constexpr float kTick = 1.0f / 64.0f;

	std::string kindOf(const std::string& numbers, const std::string& name = "spark") { return "<particle name=\"" + name + "\">" + numbers + "</particle>"; }

	// A scratch game with <particles>, which go after its <states>.
	struct Sparks
	{
		Scratch file;
		std::optional<Played> played;

		Sparks(const std::string& objects, const std::string& onSpace, const std::string& kinds, const std::string& method = "free", const std::string& afterObjects = "") :
			file(objects, onSpace, "", "", afterObjects)
		{
			std::ifstream in(file.path);
			std::ostringstream read;
			read << in.rdbuf();
			in.close();
			std::string text = read.str();
			const std::string end = "</game>";
			text.replace(text.rfind(end), end.size(), "<particles method=\"" + method + "\">" + kinds + "</particles></game>");
			std::ofstream(file.path) << text;
			played.emplace(file.path);
		}

		Game& game() { return played->game; }
		void tap() { played->tap(KeyCode::Space); }
		void pass(float seconds, float step = kTick) { for (float gone = 0.0f; gone < seconds - step * 0.5f; gone += step) { game().updateObjects(step); } }
		std::size_t count(const std::string& kind = "spark") { return game().particles().countOf(Name::of(kind)); }

		std::vector<ParticleDot> dots()
		{
			std::vector<ParticleDot> all;
			for (const Particles::Cloud& cloud : game().particles().shown()) { Particles::eachOf(cloud, [&](const ParticleDot& dot) { all.push_back(dot); }); }
			return all;
		}
	};

	const std::string kUp = kindOf("<life>2</life><speed>40</speed><spread>0</spread><acceleration><x>0</x><y>20</y></acceleration><size>2</size><size>6</size><opacity>1</opacity><opacity>0</opacity>");
}

TEST_CASE("a <burst> throws a particle from the middle of a thing, which moves, grows and fades", "[particles]")
{
	Sparks sparks(box("lamp", 100, 200), "<burst object=\"lamp\" particle=\"spark\" />", kUp);
	sparks.tap();
	REQUIRE(sparks.dots().size() == 1);
	CHECK(sparks.dots()[0].middle.x == Approx(105));
	CHECK(sparks.dots()[0].middle.y == Approx(205));
	sparks.pass(1.0f);
	REQUIRE(sparks.dots().size() == 1);
	const ParticleDot now = sparks.dots()[0];
	CHECK(now.middle.x == Approx(105));
	CHECK(now.middle.y == Approx(205 - 40 + 10));
	CHECK(now.size == Approx(4));
	CHECK(now.opacity == Approx(0.5));
	sparks.pass(1.1f);
	CHECK(sparks.dots().empty());
}

TEST_CASE("where a particle is does not hang on how long the steps are", "[particles]")
{
	const std::string dragged = kindOf("<count>20</count><life>5</life><speed><random><min>10</min><max>90</max></random></speed><acceleration><x>5</x><y>20</y></acceleration><drag>0.5</drag>");
	Sparks fine(box("lamp", 100, 200), "<burst object=\"lamp\" particle=\"spark\" />", dragged);
	Sparks coarse(box("lamp", 100, 200), "<burst object=\"lamp\" particle=\"spark\" />", dragged);
	for (Sparks* each : { &fine, &coarse }) { each->tap(); }
	fine.pass(2.0f, 1.0f / 128.0f);
	coarse.pass(2.0f, 1.0f / 16.0f);
	const auto one = fine.dots();
	const auto other = coarse.dots();
	REQUIRE(one.size() == 20);
	REQUIRE(other.size() == 20);
	for (std::size_t i = 0; i < one.size(); ++i)
	{
		CHECK(one[i].middle.x == Approx(other[i].middle.x).margin(0.01));
		CHECK(one[i].middle.y == Approx(other[i].middle.y).margin(0.01));
	}
}

TEST_CASE("a game goes the same with its particles and without", "[particles]")
{
	const auto endOf = [](std::optional<ParticleWay> way)
	{
		giveParticleWay(way);
		const std::optional<unsigned int> seed = fixedRandomSeed();
		fixRandomSeed(5);
		Sparks sparks(box("lamp", 100, 200, "<velocity><x><random><min>10</min><max>300</max></random></x><y>90</y></velocity><stream particle=\"spark\">300</stream><collisions><collision edge=\"all\"><bounce /><set who=\"self\" variable=\"velocity.y\"><random><min>-200</min><max>200</max></random></set><burst particle=\"spark\" /></collision></collisions>"),
			"<reset object=\"lamp\" />", kUp);
		giveParticleWay(std::nullopt);
		fixRandomSeed(seed);
		sparks.pass(20.0f);
		return std::pair{ sparks.played->get("lamp").position, sparks.count() > 0 };
	};
	const auto [usual, hadSome] = endOf(std::nullopt);
	CHECK(hadSome);
	for (const ParticleWay way : { ParticleWay::Table, ParticleWay::Off })
	{
		const auto [now, has] = endOf(way);
		CHECK(now == usual);
		CHECK(has == (way == ParticleWay::Table));
	}
}

TEST_CASE("by the table, a burst is one ring of sixteen ways", "[particles]")
{
	Sparks sparks(box("lamp", 100, 200), "<burst object=\"lamp\" particle=\"spark\" />", kindOf("<count>16</count><life>1</life><speed>100</speed>"), "table");
	sparks.tap();
	sparks.pass(0.5f);
	const auto dots = sparks.dots();
	REQUIRE(dots.size() == 16);
	for (const ParticleDot& dot : dots)
	{
		const Vector2f away = dot.middle - Vector2f{ 105, 205 };
		CHECK(std::sqrt(away.x * away.x + away.y * away.y) == Approx(50).margin(1.0));
	}
	REQUIRE(sparks.game().particles().shown().size() == 1);
	CHECK(sparks.game().particles().shown()[0].flying.empty());
	CHECK(sparks.game().particles().shown()[0].rings.size() == 1);
}

TEST_CASE("a <stream> gives its number a second from where the thing was, and none past the most", "[particles]")
{
	Sparks sparks(box("lamp", 100, 200, "<velocity><x>64</x><y>0</y></velocity><stream particle=\"spark\">64</stream>"), "<set variable=\"lamp.stream\">0</set>", kindOf("<life>9</life><most>100</most>"));
	sparks.pass(1.0f, 1.0f / 4.0f);
	REQUIRE(sparks.count() == 64);
	// A step of a quarter of a second leaves no gaps.
	const auto dots = sparks.dots();
	for (std::size_t i = 17; i < dots.size(); ++i) { CHECK(dots[i].middle.x - dots[i - 1].middle.x == Approx(1).margin(0.01)); }
	sparks.pass(3.0f);
	CHECK(sparks.count() == 100);
	sparks.tap();
	sparks.pass(8.5f);
	CHECK(sparks.count() < 100);
}

TEST_CASE("what flies apart is in the colors of the thing", "[particles]")
{
	const std::string flag = "<object name=\"flag\"><sprite><bitmap><row>11..</row><row>22..</row><scale>10</scale><color char=\"1\">red</color><color char=\"2\">green</color></bitmap></sprite><position><x>100</x><y>100</y></position></object>";
	Sparks sparks(flag, "<burst object=\"flag\" particle=\"spark\" /><despawn object=\"flag\" />", kindOf("<life>1</life><speed>10</speed><pieces>10</pieces>"));
	sparks.tap();
	sparks.pass(0.1f);
	const auto dots = sparks.dots();
	REQUIRE(dots.size() == 4);
	CHECK(dots[0].color == colorFromName("red"));
	CHECK(dots[3].color == colorFromName("green"));
	CHECK(dots[0].size == Approx(10));
}

TEST_CASE("particles are drawn over the thing they came from or under it, and the three ways to draw agree", "[particles]")
{
	const auto red = [](const Bitmap& picture, int x, int y) { return static_cast<int>(picture.rgba[static_cast<std::size_t>(y * picture.width + x) * 4]); };
	const std::string still = kindOf("<life>9</life><color>red</color><size>4</size>");
	const std::string green = "<object name=\"lamp\"><sprite><rectangle><width>10</width><height>10</height><color>green</color></rectangle></sprite><position><x>100</x><y>200</y></position></object>";
	Sparks over(green, "<burst object=\"lamp\" particle=\"spark\" />", still);
	over.tap();
	CHECK(red(pictureNow(over.game()), 105, 205) == 255);
	Sparks under(green, "<burst object=\"lamp\" particle=\"spark\"><under /></burst>", still);
	under.tap();
	CHECK(red(pictureNow(under.game()), 105, 205) == 0);

	std::optional<Bitmap> first;
	for (const DrawWay way : { DrawWay::Whole, DrawWay::Changed, DrawWay::Lines })
	{
		Sparks sparks(green, "<burst object=\"lamp\" particle=\"spark\" />", kindOf("<count>50</count><life>1</life><speed>90</speed><opacity>1</opacity><opacity>0</opacity>"));
		sparks.game().drawBy(way);
		sparks.tap();
		for (int i = 0; i < 20; ++i) { sparks.game().updateObjects(kTick); sparks.played->engine.render(); }
		const Bitmap picture = pictureNow(sparks.game());
		if (!first) { first = picture; }
		CHECK(picture.rgba == first->rgba);
	}
}

TEST_CASE("particles are as dark as the rest unless their class is <bright>", "[particles]")
{
	const auto red = [](const std::string& darkness)
	{
		Sparks sparks(box("lamp", 100, 200), "<burst object=\"lamp\" particle=\"spark\" />",
			"<particle name=\"spark\" class=\"lit\"><life>9</life><color>red</color><size>4</size></particle>", "free", darkness);
		sparks.tap();
		const Bitmap picture = pictureNow(sparks.game());
		return static_cast<int>(picture.rgba[static_cast<std::size_t>(205 * picture.width + 105) * 4]);
	};
	CHECK(red("<darkness>1</darkness>") == 0);
	CHECK(red("<darkness>1<bright class=\"lit\" /></darkness>") == 255);
}

TEST_CASE("<particles> that cannot be say why", "[particles]")
{
	const auto why = [](const std::string& numbers, const std::string& onSpace = "<burst object=\"lamp\" particle=\"spark\" />") -> std::string
	{
		try { Sparks{ box("lamp", 0, 0), onSpace, kindOf(numbers) }; }
		catch (const std::exception& error) { return error.what(); }
		return {};
	};
	CHECK(why("<life>1</life>").empty());
	CHECK_THAT(why("<life>0</life>"), ContainsSubstring("more than 0 seconds"));
	CHECK_THAT(why("<life>1</life><spread>400</spread>"), ContainsSubstring("0 up to 360"));
	CHECK_THAT(why("<life>1</life><color>mauvish</color>"), ContainsSubstring("mauvish"));
	CHECK_THAT(why("<life>1</life><opacity>2</opacity>"), ContainsSubstring("0 up to 1"));
	CHECK_THAT(why("<count>3</count><life>1</life><pieces>4</pieces>"), ContainsSubstring("give one"));
	CHECK_THAT(why("<life>1</life>", "<burst object=\"lamp\" particle=\"sparks\" />"), ContainsSubstring("names no <particle>"));
	CHECK_THAT(why("<life>1</life>", "<burst particle=\"spark\" />"), ContainsSubstring("burst"));
	CHECK_THAT(why("<life><random><min>2</min><max>1</max></random></life>"), ContainsSubstring("below its <min>"));
}
