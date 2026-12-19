// test_guide.cpp
// XML Game Engine
// author: beefviper
// date: Dec 19, 2026
//
// Catch2 tests for docs/guide.md, the first-game guide: every whole game the
// page writes out (an xml block that starts with <game) loads and plays, and
// the last one goes from its title to play and to game over.

#include "engine/folder.h"
#include "played.h"
#include "scratch.h"

#include <catch2/catch_test_macros.hpp>

#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

using namespace xge;
using played::Played;

namespace
{
	// The games written out whole in the guide, in order.
	std::vector<std::string> guideGames()
	{
		const std::filesystem::path page = std::filesystem::path(XGE_ENGINE_FOLDER) / ".." / "docs" / "guide.md";
		std::ifstream in(page, std::ios::binary);
		std::ostringstream read;
		read << in.rdbuf();
		// Checked out on Windows the page may have \r\n line ends.
		std::string text = read.str();
		std::erase(text, '\r');

		std::vector<std::string> games;
		const std::string open = "```xml\n<game ";
		for (std::size_t at = text.find(open); at != std::string::npos; at = text.find(open, at + 1))
		{
			const std::size_t start = at + open.size() - std::string("<game ").size();
			const std::size_t end = text.find("\n```", start);
			games.push_back(text.substr(start, end - start));
		}
		return games;
	}

	// A guide game written where the programs look for games, and taken away again.
	struct Written
	{
		explicit Written(const std::string& game)
		{
			std::ofstream out(path, std::ios::binary);
			out << game;
		}
		~Written()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
		Written(const Written&) = delete;
		Written& operator=(const Written&) = delete;

		const std::string path = scratchName("descriptions/guide_scratch.xml");
	};
}

TEST_CASE("guide: every step of the first-game guide is a game that loads and plays", "[guide]")
{
	const std::vector<std::string> games = guideGames();
	INFO("docs/guide.md beside " << XGE_ENGINE_FOLDER);
	REQUIRE(games.size() == 6);
	for (std::size_t step = 0; step < games.size(); ++step)
	{
		INFO("step " << step + 1);
		const Written file(games[step]);
		Played play(file.path);
		play.tap(KeyCode::Num1);
		play.frames(120);
		CHECK(play.state() == "playing");
	}
}

TEST_CASE("guide: the finished game starts on its title, plays, and ends when the balls are gone", "[guide]")
{
	const std::vector<std::string> games = guideGames();
	REQUIRE_FALSE(games.empty());
	const Written file(games.back());
	Played play(file.path);
	CHECK(play.state() == "title");
	play.tap(KeyCode::Num1);
	play.frames(2);
	CHECK(play.state() == "playing");
	CHECK(play.get("playing.status").variable.at("balls") == 3);

	// No one at the paddle: the balls go by, one by one.
	for (int frame = 0; frame < 60 * 60 && play.state() == "playing"; ++frame) { play.frames(1); }
	CHECK(play.state() == "over");
	play.tap(KeyCode::Space);
	play.frames(2);
	CHECK(play.state() == "title");
}
