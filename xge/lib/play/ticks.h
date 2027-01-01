// ticks.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include <algorithm>
#include <optional>
#include <string>
#include <string_view>
#include <utility>

namespace xge
{
	// When a game moves: its <time>.
	struct TimeWay
	{
		enum class Method
		{
			Passed,   // each frame plays the time that passed
			Ticks,    // in ticks of one length, as many as the time that passed holds
			Frames    // the same, but one a frame at most: a slow machine slows the game
		};
		Method method{ Method::Passed };
		// So many ticks a second: a number, or a number's name.
		std::string rate{ "60" };
		// Drawn part way from where the last tick left things to where they are.
		bool between{ false };

		static constexpr int kFewestTicks = 4;     // one no longer than the longest step there is
		static constexpr int kMostTicks = 1000;
	};

	inline constexpr std::pair<std::string_view, TimeWay::Method> kTimeNames[]{
		{ "passed", TimeWay::Method::Passed }, { "ticks", TimeWay::Method::Ticks }, { "frames", TimeWay::Method::Frames } };

	// What every game made from now on moves by, whatever its file says
	// (xgecli --time, --time-rate); none: as each file says.
	struct GivenTime
	{
		std::optional<TimeWay::Method> method;
		std::optional<int> rate;
	};
	void giveTime(const GivenTime& given) noexcept;
	TimeWay timeFor(const TimeWay& own);

	// The time that has passed and is not played yet, handed out in ticks. A
	// frame seldom lasts exactly a tick, so one is played up to a quarter
	// early; over the seconds they come out right.
	class TickClock
	{
	public:
		void pass(double seconds) noexcept { owed += seconds; }
		// Whether a tick of this length is due, which is then played.
		// `exactly`: not before its time, for one drawn on the way to it.
		bool take(double tick, bool exactly) noexcept
		{
			if (owed < tick * (exactly ? 1.0 - 1e-6 : 0.75)) { return false; }
			owed -= tick;
			return true;
		}
		// What a slow frame could not play is let go.
		void forgive(double tick) noexcept { owed = std::min(owed, tick * 0.25); }
		// How far on to the next tick it is, 0 to 1.
		float shareOf(double tick) const noexcept { return static_cast<float>(std::clamp(owed / tick, 0.0, 1.0)); }

	private:
		double owed{ 0.0 };
	};
}
