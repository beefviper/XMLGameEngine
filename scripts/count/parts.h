// parts.h
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#pragma once

// The sums that are counted, of numbers with a fraction. Whole ones are left
// out: nearly all are a container's own, finding a place in memory.
enum class Sum { Add, Multiply, Divide, Root, Curve, Compare };
constexpr unsigned kSums = 6;
constexpr const char* kSumNames[kSums] = { "adds", "multiplies", "divides", "roots", "curves", "comparisons" };

// The parts of a frame they are counted by, and the functions that begin
// each: the innermost one running is asked for a sum, but all a computer
// player tries out is its own.
enum class Part { Other, Moves, Touches, Maze, Rules, Computer };
constexpr unsigned kParts = 6;
constexpr const char* kPartNames[kParts] = { "other", "moves", "touches", "maze", "rules", "computer" };

struct Begins
{
	const char* function;
	Part part;
};

constexpr Begins kBegins[] = {
	{ "applyClimbing", Part::Moves }, { "applyGrip", Part::Moves }, { "applyAcceleration", Part::Moves },
	{ "applyHops", Part::Moves }, { "pullAndSeek", Part::Moves }, { "riseAndFall", Part::Moves }, { "Game::applyPaths", Part::Moves },
	{ "findGround", Part::Touches }, { "findSurroundings", Part::Touches }, { "meetEdgesWithoutSweep", Part::Touches },
	{ "moveObjects", Part::Touches }, { "stickAtEdges", Part::Touches }, { "meetFieldLines", Part::Touches },
	{ "walkMazes", Part::Maze },
	{ "Game::touched", Part::Rules }, { "Game::atEdge", Part::Rules }, { "Game::conditions", Part::Rules },
	{ "Game::updateTimers", Part::Rules }, { "Game::follow", Part::Rules }, { "Game::animationEnded", Part::Rules }, { "Game::frameCameUp", Part::Rules },
	{ "Engine::lookAhead", Part::Computer }, { "Thinker::think", Part::Computer }, { "Thinker::run", Part::Computer }, { "Thinker::start", Part::Computer },
};
