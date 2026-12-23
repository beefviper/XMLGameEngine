// steps.h
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#pragma once

#include <chrono>
#include <string>
#include <vector>

namespace xge
{
	// One step of getting a game ready to play, and how long it took.
	struct LoadStep
	{
		std::string name;
		double milliseconds{};
	};

	// Times steps that follow one another: each `done` is the time since the
	// one before it, or since the clock was made.
	class StepClock
	{
	public:
		explicit StepClock(std::vector<LoadStep>& timed) : steps(timed) {}

		void done(const char* step)
		{
			const auto now = std::chrono::steady_clock::now();
			steps.push_back({ step, std::chrono::duration<double, std::milli>(now - last).count() });
			last = now;
		}

	private:
		std::vector<LoadStep>& steps;
		std::chrono::steady_clock::time_point last{ std::chrono::steady_clock::now() };
	};
}
