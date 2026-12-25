// partnames.h
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

#pragma once

#include "game/object.h"

#include <map>
#include <set>
#include <string>
#include <vector>

namespace xge
{
	class Game;

	// What another program calls the things of a game: as the engine does, but
	// it may leave out the scene or the map a thing is in, and count the members
	// of a group where the file names them. Those that come and go it has in
	// lists, each called after its list and a number.
	class PartNames
	{
	public:
		PartNames(const Game& game, std::set<std::string> parts, std::set<std::string> lists);

		const std::string& of(const Object& object);
		// Of a group too, all of it.
		std::string of(const std::string& name);
		// The list a part of the program is in, "" when it is always there.
		std::string listOf(const std::string& part) const;
		// What the engine calls that list, of the scene that is played.
		std::string inGame(const std::string& list, const std::string& scene) const;

		// Whether the program calls it as it does another, of another scene.
		bool isShared(const Object& object);

	private:
		struct OfGame
		{
			std::string name;
			std::string scene;
		};

		bool isKnown(const std::string& name) const { return parts.contains(name) || !listOf(name).empty(); }
		std::string found(const Object& object) const;
		std::string firstKnown(const std::string& name) const;

		const Game& plan;
		std::set<std::string> parts;
		std::set<std::string> lists;
		std::map<std::string, std::vector<OfGame>> named; // by the list
		std::map<std::string, int> times; // that a part is one of the game's
		std::map<std::string, std::string> known; // by the engine's name
	};
}
