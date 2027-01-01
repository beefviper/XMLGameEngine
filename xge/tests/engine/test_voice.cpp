// test_voice.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027
//
// Catch2 tests for the waves a game makes for itself (audio/voice.h): a
// <wave> of its <sounds>, bent, drawn, a register's or plucked.

#include "scratch.h"
#include "audio/sound.h"
#include "audio/voice.h"
#include "game/game.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <memory>
#include <string>
#include <vector>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	std::vector<double> samplesIn(const MadeWave& wave, double hz, std::size_t count)
	{
		MadeVoice voice(wave, hz, kSoundSampleRate);
		std::vector<double> samples;
		for (std::size_t i = 0; i < count; ++i) { samples.push_back(voice.next(hz)); }
		return samples;
	}

	// How much of one pitch is in the samples from `from` on.
	double strengthAt(const std::vector<double>& samples, std::size_t from, double hz)
	{
		double across = 0.0;
		double up = 0.0;
		for (std::size_t i = from; i < samples.size(); ++i)
		{
			const double turn = 6.283185307179586 * hz * static_cast<double>(i) / kSoundSampleRate;
			across += samples[i] * std::cos(turn);
			up += samples[i] * std::sin(turn);
		}
		return std::hypot(across, up) / static_cast<double>(samples.size() - from);
	}

	double loudest(const std::vector<double>& samples, std::size_t from, std::size_t to)
	{
		double most = 0.0;
		for (std::size_t i = from; i < to; ++i) { most = std::max(most, std::abs(samples[i])); }
		return most;
	}

	// After how many steps the bits it makes come round again.
	std::size_t roundOf(int bits, std::vector<int> taps)
	{
		MadeWave wave;
		wave.method = MadeWave::Method::Register;
		wave.bits = bits;
		wave.taps = std::move(taps);
		// At half the rate it is made at, it moves on once a sample.
		const std::vector<double> heard = samplesIn(wave, kSoundSampleRate / 2.0, 70000);
		for (std::size_t round = 1; round < 33000; ++round)
		{
			if (std::equal(heard.begin(), heard.begin() + 35000, heard.begin() + static_cast<std::ptrdiff_t>(round))) { return round; }
		}
		return 0;
	}

	std::vector<SoundDesc> loadWaves(const std::string& sounds)
	{
		const std::filesystem::path path = std::filesystem::temp_directory_path() / scratchName("xge_test_voice.xml");
		{
			std::ofstream out(path);
			out << "<game><window name=\"test\"><width>80</width><height>60</height><background>black</background><framerate>60</framerate></window>"
				"<variables><variable name=\"rate\">3.5</variable></variables><states><state name=\"playing\"><inputs /></state></states>"
				"<sounds>" << sounds << "</sounds></game>";
		}
		struct Removed
		{
			const std::filesystem::path& path;
			~Removed() { std::error_code ignored; std::filesystem::remove(path, ignored); }
		} const removed{ path };
		return Game{ path.string() }.getSounds();
	}

	const std::string kBell = "<wave name=\"bell\" method=\"bent\"><by>rate</by><depth>3</depth><fade>0.5</fade></wave>";
	const std::string kHarp = "<wave name=\"harp\" method=\"plucked\"><ring>2.5</ring></wave>";
	const std::string kReed = "<wave name=\"reed\" method=\"drawn\"><row>..*.</row><row>.*..</row><row>*..*</row></wave>";
	const std::string kTin = "<wave name=\"tin\" method=\"register\"><bits>15</bits><tap>1</tap><tap>7</tap></wave>";
	std::string heardIn(const std::string& wave, const std::string& more = "")
	{
		return "<sound name=\"s\" wave=\"" + wave + "\"><note pitch=\"A4\"" + more + ">0.1</note></sound>";
	}
}

TEST_CASE("a game's own waves are read from its <sounds>, and a sound, a part or a note takes one by its name", "[sound][voice][xml]")
{
	const std::vector<SoundDesc> sounds = loadWaves(kBell + kReed + kTin + kHarp + heardIn("bell")
		+ "<sound name=\"tune\" wave=\"reed\"><part wave=\"tin\"><note pitch=\"A4\">0.1</note><note pitch=\"A4\" wave=\"sine\">0.1</note></part><part><note pitch=\"A3\">0.1</note><note pitch=\"A3\" wave=\"harp\">0.1</note></part></sound>");
	REQUIRE(sounds.size() == 2);
	const auto& bell = sounds[0].notes[0].made;
	REQUIRE(bell);
	CHECK(bell->method == MadeWave::Method::Bent);
	CHECK(bell->by == Approx(3.5f));
	CHECK(bell->depth == Approx(3.0f));
	CHECK(bell->fade == Approx(0.5f));

	const std::vector<SoundNote>& notes = sounds[1].notes;
	REQUIRE(notes.size() == 4);
	REQUIRE(notes[0].made);
	CHECK(notes[0].made->bits == 15);
	CHECK(notes[0].made->taps == std::vector<int>{ 1, 7 });
	CHECK_FALSE(notes[1].made);
	CHECK(notes[1].wave == Waveform::Sine);
	REQUIRE(notes[2].made);
	CHECK(notes[2].made->levels == std::vector<float>{ -1.0f, 0.0f, 1.0f, -1.0f });
	REQUIRE(notes[3].made);
	CHECK(notes[3].made->ring == Approx(2.5f));
}

TEST_CASE("a wave the game cannot use is turned away when it loads, saying where", "[sound][voice][xml][errors]")
{
	const auto fails = [](const std::string& sounds, const std::string& expected)
	{
		INFO(sounds);
		CHECK_THROWS_WITH(loadWaves(sounds), ContainsSubstring(expected));
	};
	fails(heardIn("organ"), "wave=\"organ\"; expected square, triangle, sawtooth, sine, noise or the name of a <wave>");
	fails("<wave name=\"square\" method=\"plucked\"><ring>1</ring></wave>" + heardIn("square"), "the engine has a wave of that name already");
	fails(kHarp + kHarp + heardIn("harp"), "there is already a wave of that name");
	fails("<wave name=\"w\" method=\"bent\"><by>0</by><depth>1</depth></wave>" + heardIn("w"), "wave 'w': <by> is 0");
	fails("<wave name=\"w\" method=\"plucked\"><ring>11</ring></wave>" + heardIn("w"), "wave 'w': <ring> is 11");
	fails("<wave name=\"w\" method=\"plucked\"><by>1</by><depth>1</depth></wave>" + heardIn("w"), "<by>, which method=\"plucked\" does not use");
	fails("<wave name=\"w\" method=\"drawn\"><row>*.*</row><row>...</row></wave>" + heardIn("w"), "has 0 * in column 2");
	fails("<wave name=\"w\" method=\"drawn\"><row>**</row><row>.*</row></wave>" + heardIn("w"), "has 2 * in column 2");
	fails("<wave name=\"w\" method=\"drawn\"><row>**</row><row>...</row></wave>" + heardIn("w"), "<row>s of different lengths");
	fails("<wave name=\"w\" method=\"drawn\"><row>*x</row><row>.*</row></wave>" + heardIn("w"), "drawn with *");
	fails("<wave name=\"w\" method=\"register\"><bits>4</bits><tap>2</tap></wave>" + heardIn("w"), "needs a <tap>1</tap>");
	fails("<wave name=\"w\" method=\"register\"><bits>4</bits><tap>1</tap><tap>5</tap></wave>" + heardIn("w"), "one of its 4 bits");
	fails("<wave name=\"w\" method=\"register\"><bits>25</bits><tap>1</tap></wave>" + heardIn("w"), "from 2 to 24");
	fails(kHarp + heardIn("harp", " to=\"A5\""), "keeps the pitch it began with");
}

TEST_CASE("a bent wave is rich as it is struck and a plain sine once its other sine has faded", "[sound][voice]")
{
	MadeWave wave;
	wave.method = MadeWave::Method::Bent;
	wave.by = 3.0f;
	wave.depth = 3.0f;
	wave.fade = 0.5f;
	const std::vector<double> samples = samplesIn(wave, 440.0, kSoundSampleRate);
	const std::vector<double> struck(samples.begin(), samples.begin() + 4410);
	CHECK(strengthAt(struck, 0, 1760.0) > 0.1);
	CHECK(strengthAt(samples, kSoundSampleRate / 2, 1760.0) < 0.001);
	CHECK(strengthAt(samples, kSoundSampleRate / 2, 440.0) == Approx(0.5).margin(0.001));
}

TEST_CASE("a drawn wave is its picture, once each turn", "[sound][voice]")
{
	MadeWave wave;
	wave.method = MadeWave::Method::Drawn;
	wave.levels = { 1.0f, 0.5f, -0.5f, -1.0f };
	// A turn of 8 samples: each column is heard for two.
	const std::vector<double> samples = samplesIn(wave, kSoundSampleRate / 8.0, 16);
	CHECK(samples == std::vector<double>{ 1, 1, 0.5, 0.5, -0.5, -0.5, -1, -1, 1, 1, 0.5, 0.5, -0.5, -0.5, -1, -1 });
}

TEST_CASE("a register's taps say how soon its bits come round", "[sound][voice]")
{
	CHECK(roundOf(15, { 1, 2 }) == 32767);
	CHECK(roundOf(15, { 1, 7 }) == 93);
	CHECK(roundOf(4, { 1, 2 }) == 15);
}

TEST_CASE("a plucked string is in tune, and has died away when its ring is over", "[sound][voice]")
{
	MadeWave wave;
	wave.method = MadeWave::Method::Plucked;
	wave.ring = 0.5f;
	for (const double hz : { 110.0, 440.0, 880.0 })
	{
		INFO(hz);
		const std::vector<double> samples = samplesIn(wave, hz, kSoundSampleRate);
		const std::vector<double> early(samples.begin(), samples.begin() + 11025);
		CHECK(strengthAt(early, 2000, hz) > strengthAt(early, 2000, hz * 1.02));
		CHECK(strengthAt(early, 2000, hz) > strengthAt(early, 2000, hz * 0.98));
		CHECK(loudest(samples, 0, 2000) > 0.5);
		CHECK(loudest(samples, 22050, 22050 + 2000) < 0.01);
	}
}

TEST_CASE("made waves are the same each time, and two that differ only in a number do not share samples", "[sound][voice]")
{
	const auto sounds = loadWaves(kTin + kHarp + "<wave name=\"lyre\" method=\"plucked\"><ring>2</ring></wave>" + "<wave name=\"twin\" method=\"plucked\"><ring>2</ring></wave>"
		"<sound name=\"a\" wave=\"harp\"><note pitch=\"A4\">0.1</note></sound><sound name=\"b\" wave=\"lyre\"><note pitch=\"A4\">0.1</note></sound>"
		"<sound name=\"c\" wave=\"twin\"><note pitch=\"A4\">0.1</note></sound>");
	CHECK(samplesOf(sounds[0]) == samplesOf(sounds[0]));
	CHECK(soundKey(sounds[0]) != soundKey(sounds[1]));
	CHECK(soundKey(sounds[1]) == soundKey(sounds[2]));
	CHECK(samplesOf(sounds[0]) != samplesOf(sounds[1]));
}
