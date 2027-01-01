// voice.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "audio/voice.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <numeric>

namespace xge
{
	namespace
	{
		constexpr double kTurn = 2.0 * 3.14159265358979323846;

		// The register moved on by one: the taps make the bit that goes in at
		// the top as the lowest falls out.
		std::uint32_t movedOn(std::uint32_t bits, int width, const std::vector<int>& taps) noexcept
		{
			std::uint32_t in = 0;
			for (const int tap : taps) { in ^= (bits >> (tap - 1)) & 1u; }
			return (bits >> 1) | (in << (width - 1));
		}
	}

	std::string madeWaveKey(const MadeWave& wave)
	{
		std::string key = "made " + std::to_string(static_cast<int>(wave.method));
		const auto add = [&key](float value)
		{
			char text[32];
			const int written = std::snprintf(text, sizeof text, " %.9g", static_cast<double>(value));
			key.append(text, static_cast<std::size_t>(written));
		};
		for (const float number : { wave.by, wave.depth, wave.fade, wave.ring, static_cast<float>(wave.bits) }) { add(number); }
		for (const float level : wave.levels) { add(level); }
		for (const int tap : wave.taps) { key += " tap " + std::to_string(tap); }
		return key;
	}

	MadeVoice::MadeVoice(const MadeWave& made, double hz, unsigned sampleRate) : wave(made), rate(sampleRate)
	{
		if (wave.method != MadeWave::Method::Plucked) { return; }

		// Averaging two samples holds them back by half of one, so the loop is
		// that much short of a turn; the rest of the turn is between two samples.
		const double length = std::max(1.0, rate / hz - 0.5);
		const auto whole = static_cast<std::size_t>(length);
		between = length - static_cast<double>(whole);
		keeps = std::pow(0.001, 1.0 / (hz * static_cast<double>(wave.ring)));

		// The burst: a register's hiss, moved so that its middle is at rest.
		const std::vector<int> hiss{ 1, 2 };
		std::uint32_t noise = 0x4d2b;
		for (std::size_t i = 0; i <= whole; ++i)
		{
			loop.push_back((noise & 1u) != 0 ? 1.0 : -1.0);
			noise = movedOn(noise, 15, hiss);
		}
		const double middle = std::accumulate(loop.begin(), loop.end(), 0.0) / static_cast<double>(loop.size());
		for (double& sample : loop) { sample -= middle; }
	}

	double MadeVoice::next(double hz)
	{
		switch (wave.method)
		{
		case MadeWave::Method::Bent: return bent(hz);
		case MadeWave::Method::Drawn: return drawn(hz);
		case MadeWave::Method::Register: return heardBit(hz);
		case MadeWave::Method::Plucked: break;
		}
		return plucked();
	}

	double MadeVoice::bent(double hz)
	{
		const double left = wave.fade > 0.0f ? std::max(0.0, 1.0 - seconds / static_cast<double>(wave.fade)) : 1.0;
		const double value = std::sin(kTurn * turn + static_cast<double>(wave.depth) * left * left * std::sin(kTurn * otherTurn));
		turn += hz / rate;
		turn -= std::floor(turn);
		otherTurn += hz * static_cast<double>(wave.by) / rate;
		otherTurn -= std::floor(otherTurn);
		seconds += 1.0 / rate;
		return value;
	}

	double MadeVoice::drawn(double hz)
	{
		const auto column = static_cast<std::size_t>(turn * static_cast<double>(wave.levels.size()));
		const double value = static_cast<double>(wave.levels[std::min(column, wave.levels.size() - 1)]);
		turn += hz / rate;
		turn -= std::floor(turn);
		return value;
	}

	double MadeVoice::heardBit(double hz)
	{
		const double value = (bits & 1u) != 0 ? 1.0 : -1.0;
		// It moves on twice a turn, so a high pitch may be many at once.
		for (turn += 2.0 * hz / rate; turn >= 1.0; turn -= 1.0) { bits = movedOn(bits, wave.bits, wave.taps); }
		return value;
	}

	double MadeVoice::plucked()
	{
		double& oldest = loop[at];
		at = (at + 1) % loop.size();
		const double value = oldest * between + loop[at] * (1.0 - between);
		oldest = (value + before) / 2.0 * keeps;
		before = value;
		return value;
	}

	std::size_t MadeVoice::kept() const noexcept
	{
		switch (wave.method)
		{
		case MadeWave::Method::Bent: return 3;
		case MadeWave::Method::Drawn: return 1;
		case MadeWave::Method::Register: return 2;
		case MadeWave::Method::Plucked: break;
		}
		return loop.size() + 2;
	}
}
