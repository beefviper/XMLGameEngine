// test_sound.cpp
// XML Game Engine
// author: beefviper
// date: Oct 3, 2026
//
// Catch2 tests for the sound system: pitch names, the synthesizer
// (audio/sound.h), reading <sounds> and <play> from a game file, the checks made
// when it loads, Volley asking for its sounds when the ball bounces and
// scores, the eight games that were silent now having sounds, and Engine
// handing what was asked for to its Audio (audio/audio.h), and a WAV file
// read into the same samples (audio/wave.h), and an MP3 and an Ogg Vorbis
// file as well (audio/file.h). No test opens a sound device:
// Engine is given a recording Audio instead.

#include "scratch.h"
#include "file_text.h"
#include "engine/engine.h"
#include "game/game.h"
#include "load/xml.h"
#include "audio/sound.h"
#include "audio/wave.h"
#include "audio/file.h"
#include "window/null.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <memory>
#include <set>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

using namespace xge;
using Catch::Approx;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// What an Audio was asked to do, kept outside it so a test can read it
	// after Engine has destroyed the Audio.
	struct AudioLog
	{
		std::vector<std::string> loaded;
		std::vector<std::string> played;
		std::vector<std::string> looped;
		std::vector<std::pair<std::string, float>> panned;
		std::vector<std::string> stopped;
		int stops{ 0 };
	};

	class RecordingAudio : public Audio
	{
	public:
		explicit RecordingAudio(AudioLog& audioLog) : log(audioLog) {}

		void load(const std::vector<SoundDesc>& sounds, Resources& resources) override
		{
			(void)resources;
			log.loaded.clear();
			for (const auto& sound : sounds) { log.loaded.push_back(sound.name); }
		}
		void play(const std::string& name) override { log.played.push_back(name); }
		void loop(const std::string& name) override { log.looped.push_back(name); }
		void stop(const std::string& name) override { log.stopped.push_back(name); }
		void stopAll() override { ++log.stops; }
		void pan(const std::string& name, float where) override { log.panned.emplace_back(name, where); }

	private:
		AudioLog& log;
	};

	// Removes a scratch game file when it goes out of scope, pass or fail.
	struct ScratchFile
	{
		std::filesystem::path path;

		explicit ScratchFile(std::filesystem::path where) : path(std::move(where)) {}
		ScratchFile(const ScratchFile&) = delete;
		ScratchFile& operator=(const ScratchFile&) = delete;
		~ScratchFile()
		{
			std::error_code ignored;
			std::filesystem::remove(path, ignored);
		}
	};

	// A one-object game with the given <sounds> and the given commands on
	// Space; no schema is named, so only what load/xml and load/expr check
	// is checked.
	std::string gameWithSounds(const std::string& sounds, const std::string& onSpace = "<pop />")
	{
		return "<game>"
			"<window name=\"test\"><width>800</width><height>600</height><background>black</background>"
			"<framerate>60</framerate></window>"
			"<variables><variable name=\"beat\">0.25</variable></variables>"
			"<states><objects><object name=\"o\"><sprite><circle><radius>5</radius></circle></sprite>"
			"<position><x>0</x><y>0</y></position><velocity><x>0</x><y>0</y></velocity>"
			"<collisions><off /></collisions></object></objects>"
			"<state name=\"playing\"><shows><show object=\"o\" /></shows>"
			"<inputs><input button=\"space\">" + onSpace + "</input></inputs></state></states>"
			+ sounds + "</game>";
	}

	// Loads the game, or rethrows what loading it threw.
	std::vector<SoundDesc> loadSounds(const std::string& xml)
	{
		ScratchFile scratch{ std::filesystem::temp_directory_path() / scratchName("xge_test_sound.xml") };
		{
			std::ofstream out(scratch.path);
			out << xml;
		}
		Game game{ scratch.path.string() };
		return game.getSounds();
	}

	// How many times the samples cross zero going up, a second: the pitch of a
	// plain wave.
	double risingCrossingsPerSecond(const std::vector<std::int16_t>& samples, std::size_t from, std::size_t to)
	{
		int crossings = 0;
		for (std::size_t i = from + 1; i < to; ++i)
		{
			if (samples[i - 1] < 0 && samples[i] >= 0) { ++crossings; }
		}
		return crossings * static_cast<double>(kSoundSampleRate) / static_cast<double>(to - from);
	}

	SoundDesc oneNote(Waveform wave, float startHz, float endHz, float seconds, float volume = 0.5f)
	{
		SoundDesc sound;
		sound.name = "test";
		sound.volume = volume;
		sound.notes.push_back(SoundNote{ false, wave, startHz, endHz, seconds });
		return sound;
	}

	// Volley, in play, with nothing moving but what the test moves.
	struct VolleyInPlay
	{
		Game game{ "descriptions/volley.xml" };
		Object& ball;
		Object& paddle1;

		VolleyInPlay() :
			ball(game.object("ball")),
			paddle1(game.object("paddle1"))
		{
			game.setCurrentState("playing");
			for (Object& object : game.getCurrentObjects())
			{
				object.size = measureShapeSize(object.drawn.picture);
			}

			ball.velocity = { 0, 0 };
		}

		// Every sound asked for over that many frames, in order.
		std::vector<std::string> run(int frames)
		{
			std::vector<std::string> asked;
			for (int i = 0; i < frames; ++i)
			{
				game.updateObjects(xge::kSixtieth);
				for (auto& name : game.sounds().takeRequests()) { asked.push_back(name); }
			}
			return asked;
		}
	};
}

TEST_CASE("pitches: note names with octaves, sharps and flats, or hertz", "[sound]")
{
	CHECK(*pitchFromName("A4") == Approx(440.0f));
	CHECK(*pitchFromName("A5") == Approx(880.0f));
	CHECK(*pitchFromName("C4") == Approx(261.6256f).epsilon(0.0001));
	CHECK(*pitchFromName("C#4") == Approx(*pitchFromName("Db4")));
	CHECK(*pitchFromName("Eb3") == Approx(*pitchFromName("D#3")));
	CHECK(*pitchFromName("B3") == Approx(*pitchFromName("Cb4")));
	CHECK(*pitchFromName("C-1") == Approx(8.1758f).epsilon(0.001));
	CHECK(*pitchFromName("a4") == Approx(440.0f));
	CHECK(*pitchFromName("440") == Approx(440.0f));
	CHECK(*pitchFromName("97.5") == Approx(97.5f));

	CHECK_FALSE(pitchFromName(""));
	CHECK_FALSE(pitchFromName("H4"));
	CHECK_FALSE(pitchFromName("C"));
	CHECK_FALSE(pitchFromName("C#"));
	CHECK_FALSE(pitchFromName("C4x"));
	CHECK_FALSE(pitchFromName("0"));
	CHECK_FALSE(pitchFromName("440Hz"));
	CHECK_FALSE(pitchFromName("-5"));
}

TEST_CASE("waves are named the way a game file names them", "[sound]")
{
	for (const Waveform wave : { Waveform::Square, Waveform::Triangle, Waveform::Sawtooth, Waveform::Sine, Waveform::Noise })
	{
		CHECK(waveformFromName(waveformName(wave)) == wave);
	}
	CHECK_FALSE(waveformFromName("pulse"));
	CHECK_FALSE(waveformFromName("Square"));
}

TEST_CASE("a note lasts as long as it says, at its pitch and volume", "[sound]")
{
	const auto samples = synthesize(oneNote(Waveform::Square, 440.0f, 440.0f, 0.5f));

	REQUIRE(samples.size() == kSoundSampleRate / 2);
	CHECK(risingCrossingsPerSecond(samples, 0, samples.size()) == Approx(440.0).margin(4.0));

	// Square: full volume (0.5 of the loudest) in the middle, faded at both ends
	// so it neither starts nor stops with a click.
	const auto loudest = *std::max_element(samples.begin(), samples.end());
	CHECK(loudest == Approx(0.5 * 32767).margin(2));
	CHECK(samples.front() == 0);
	CHECK(std::abs(samples.back()) < 200);
}

TEST_CASE("every wave makes sound, and each is a different shape", "[sound]")
{
	std::vector<std::vector<std::int16_t>> made;
	for (const Waveform wave : { Waveform::Square, Waveform::Triangle, Waveform::Sawtooth, Waveform::Sine, Waveform::Noise })
	{
		made.push_back(synthesize(oneNote(wave, 220.0f, 220.0f, 0.1f)));
		const auto& samples = made.back();
		CHECK(*std::max_element(samples.begin(), samples.end()) > 10000);
		CHECK(*std::min_element(samples.begin(), samples.end()) < -10000);
	}

	for (std::size_t a = 0; a < made.size(); ++a)
	{
		for (std::size_t b = a + 1; b < made.size(); ++b)
		{
			CHECK(made[a] != made[b]);
		}
	}
}

TEST_CASE("a slide moves from one pitch to the other", "[sound]")
{
	const auto samples = synthesize(oneNote(Waveform::Square, 220.0f, 880.0f, 1.0f));
	const std::size_t tenth = kSoundSampleRate / 10;

	CHECK(risingCrossingsPerSecond(samples, 0, tenth) < 300.0);
	CHECK(risingCrossingsPerSecond(samples, samples.size() - tenth, samples.size()) > 750.0);
}

TEST_CASE("notes and rests play one after the other", "[sound]")
{
	SoundDesc sound;
	sound.volume = 1.0f;
	sound.notes.push_back(SoundNote{ false, Waveform::Square, 440.0f, 440.0f, 0.1f });
	sound.notes.push_back(SoundNote{ true, Waveform::Square, 0.0f, 0.0f, 0.2f });
	sound.notes.push_back(SoundNote{ false, Waveform::Triangle, 880.0f, 880.0f, 0.1f });

	const auto samples = synthesize(sound);
	const std::size_t tenth = kSoundSampleRate / 10;

	REQUIRE(samples.size() == 4 * tenth);
	CHECK(std::all_of(samples.begin() + tenth, samples.begin() + 3 * tenth, [](std::int16_t s) { return s == 0; }));
	CHECK(risingCrossingsPerSecond(samples, 0, tenth) == Approx(440.0).margin(20.0));
	CHECK(risingCrossingsPerSecond(samples, 3 * tenth, 4 * tenth) == Approx(880.0).margin(20.0));
}

TEST_CASE("noise is the same every time it is made", "[sound]")
{
	const SoundDesc hiss = oneNote(Waveform::Noise, 4000.0f, 4000.0f, 0.2f);
	CHECK(synthesize(hiss) == synthesize(hiss));
}

TEST_CASE("a game file's sounds: volume, wave, notes, rests and slides", "[sound][xml]")
{
	const auto sounds = loadSounds(gameWithSounds(
		"<sounds>"
		"<sound name=\"blip\"><note pitch=\"A4\">0.05</note></sound>"
		"<sound name=\"tune\" wave=\"triangle\"><volume>0.6</volume>"
		"<note pitch=\"C5\">beat</note><rest><divide><value>beat</value><value>2</value></divide></rest><note pitch=\"C4\" to=\"C6\" wave=\"noise\">0.1</note></sound>"
		"</sounds>",
		"<play sound=\"blip\" />"));

	REQUIRE(sounds.size() == 2);

	CHECK(sounds[0].name == "blip");
	CHECK(sounds[0].volume == Approx(0.3f));
	REQUIRE(sounds[0].notes.size() == 1);
	CHECK(sounds[0].notes[0].wave == Waveform::Square);
	CHECK(sounds[0].notes[0].startHz == Approx(440.0f));
	CHECK(sounds[0].notes[0].endHz == Approx(440.0f));
	CHECK(sounds[0].notes[0].seconds == Approx(0.05f));

	CHECK(sounds[1].volume == Approx(0.6f));
	REQUIRE(sounds[1].notes.size() == 3);
	CHECK(sounds[1].notes[0].wave == Waveform::Triangle);
	CHECK(sounds[1].notes[0].seconds == Approx(0.25f));
	CHECK(sounds[1].notes[1].rest);
	CHECK(sounds[1].notes[1].seconds == Approx(0.125f));
	CHECK(sounds[1].notes[2].wave == Waveform::Noise);
	CHECK(sounds[1].notes[2].startHz == Approx(*pitchFromName("C4")));
	CHECK(sounds[1].notes[2].endHz == Approx(*pitchFromName("C6")));
}

TEST_CASE("a game needs no sounds", "[sound][xml]")
{
	CHECK(loadSounds(gameWithSounds("")).empty());
}

TEST_CASE("a sound the game cannot use is turned away when it loads, saying where", "[sound][xml][errors]")
{
	const auto fails = [](const std::string& sounds, const std::string& onSpace, const std::string& expected)
	{
		INFO(sounds << onSpace);
		CHECK_THROWS_WITH(loadSounds(gameWithSounds(sounds, onSpace)), ContainsSubstring(expected));
	};

	const std::string blip = "<sounds><sound name=\"blip\"><note pitch=\"A4\">0.05</note></sound></sounds>";

	fails(blip, "<play sound=\"bleep\" />", "<play sound=\"bleep\" /> names no sound of the game");
	fails(blip, "<play />", "input[1]/play: missing required attribute 'sound'");
	fails(blip, "<silence sound=\"bleep\" />", "<silence sound=\"bleep\" /> names no sound of the game");
	fails(blip, "<silence />", "input[1]/silence: missing required attribute 'sound'");
	fails("<sounds><sound name=\"s\"><volume>0.5</volume><loop /><note pitch=\"A4\">0.1</note></sound></sounds>", "<pop />", "sound[1]: unexpected element <loop>");
	fails("<sounds><sound name=\"s\" wave=\"organ\"><note pitch=\"A4\">0.1</note></sound></sounds>", "<pop />", "sound[1]: attribute 'wave' = \"organ\" is not a valid waveType");
	fails("<sounds><sound name=\"s\"><note pitch=\"A4\" wave=\"pulse\">0.1</note></sound></sounds>", "<pop />", "sound[1]/note: attribute 'wave' = \"pulse\" is not a valid waveType");
	fails("<sounds><sound name=\"s\"><note pitch=\"H2\">0.1</note></sound></sounds>", "<pop />", "pitch=\"H2\" is not a pitch");
	fails("<sounds><sound name=\"s\"><note pitch=\"A4\" to=\"up\">0.1</note></sound></sounds>", "<pop />", "to=\"up\" is not a pitch");
	fails("<sounds><sound name=\"s\"><note pitch=\"A4\">0</note></sound></sounds>", "<pop />", "sound 's' > <note> 1: lasts 0");
	fails("<sounds><sound name=\"s\"><note pitch=\"A4\">0.1</note><rest>60</rest></sound></sounds>", "<pop />", "<rest> 2: lasts 60");
	fails("<sounds><sound name=\"s\"><note>0.1</note></sound></sounds>", "<pop />", "sound[1]/note: missing required attribute 'pitch'");
	fails("<sounds><sound name=\"s\"><volume>2</volume><note pitch=\"A4\">0.1</note></sound></sounds>", "<pop />", "<volume> is 2");
	fails("<sounds><sound name=\"s\"><note pitch=\"A4\">0.1</note><volume>1</volume></sound></sounds>", "<pop />", "sound[1]: unexpected element <volume>");
	fails("<sounds><sound name=\"s\"></sound></sounds>", "<pop />", "sound[1]: expected one of <note>, <rest>, <part>, <path> but the element ends");
	fails("<sounds><sound name=\"s\"><beep /></sound></sounds>", "<pop />", "sound[1]: unexpected element <beep>");
	fails("<sounds><sound name=\"s\"><note pitch=\"A4\">0.1</note></sound><sound name=\"s\"><note pitch=\"A5\">0.1</note></sound></sounds>",
		"<pop />", "already a sound of that name");
}

TEST_CASE("Volley's sounds load with every XML library, checked against the schema", "[sound][volley]")
{
	for (const XmlBackend backend : { XmlBackend::Xerces, XmlBackend::TinyXml2, XmlBackend::PugiXml, XmlBackend::RapidXml })
	{
		Game game{ readGame("descriptions/volley.xml", backend) };

		std::vector<std::string> names;
		for (const auto& sound : game.getSounds()) { names.push_back(sound.name); }
		CHECK(names == std::vector<std::string>{ "paddle", "wall", "outleft", "outright" });
	}
}

TEST_CASE("Volley: the ball off the top wall asks for the wall sound, once", "[sound][volley]")
{
	VolleyInPlay volley;
	volley.ball.position = { 600, 4 };
	volley.ball.velocity = { 0, -180 };

	CHECK(volley.run(10) == std::vector<std::string>{ "wall" });
	CHECK(volley.ball.velocity.y > 0);
}

TEST_CASE("Volley: the ball off the bottom wall asks for the wall sound too", "[sound][volley]")
{
	VolleyInPlay volley;
	volley.ball.position = { 600, 720 - 16 - 2 };
	volley.ball.velocity = { 0, 180 };

	CHECK(volley.run(10) == std::vector<std::string>{ "wall" });
	CHECK(volley.ball.velocity.y < 0);
}

TEST_CASE("Volley: the ball off a paddle asks for the paddle sound", "[sound][volley]")
{
	VolleyInPlay volley;
	volley.ball.position = { volley.paddle1.position.x + 20 + 10, volley.paddle1.position.y + 50 };
	volley.ball.velocity = { -240, 0 };

	CHECK(volley.run(10) == std::vector<std::string>{ "paddle" });
	CHECK(volley.ball.velocity.x > 0);
}

TEST_CASE("Volley: a point scored asks for the sound on the side the ball went out", "[sound][volley]")
{
	VolleyInPlay volley;
	volley.ball.position = { 600, 300 };
	volley.ball.velocity = { 420, 0 };

	// Clear of both paddles, out through the right: a point to player one.
	volley.ball.position.y = 30;
	const auto asked = volley.run(120);

	CHECK(asked == std::vector<std::string>{ "outright" });
	CHECK(volley.game.object("paddle1").variable.at("score") == 1);
}

TEST_CASE("a sound asked for twice in a frame is played once", "[sound]")
{
	Game game{ "descriptions/volley.xml" };
	game.sounds().request("wall");
	game.sounds().request("paddle");
	game.sounds().request("wall");

	CHECK(game.sounds().takeRequests() == std::vector<std::string>{ "wall", "paddle" });
	CHECK(game.sounds().takeRequests().empty());
}

TEST_CASE("Engine loads the game's sounds into its Audio and plays what each frame asks for", "[sound][engine]")
{
	Game game{ "descriptions/volley.xml" };
	AudioLog log;
	Engine engine(game, std::make_unique<NullWindow>(), std::make_unique<RecordingAudio>(log));

	CHECK(log.loaded == std::vector<std::string>{ "paddle", "wall", "outleft", "outright" });

	// 1 on the main menu starts the game; the ball off the top wall asks for its blip.
	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	engine.input(); engine.update(xge::kSixtieth);
	Object& ball = game.object("ball");
	ball.position = { 600, -1 };
	ball.velocity = { 0, -3 };
	CHECK(log.played.empty()); // asked for, played on the frame
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.played == std::vector<std::string>{ "wall" });

	engine.silence();
	CHECK(log.stops == 1);
}

TEST_CASE("a sound with <pan><follow /></pan> sits where the object that played it is, as it moves", "[sound][engine][pan]")
{
	Game game{ "descriptions/volley.xml" };
	AudioLog log;
	Engine engine(game, std::make_unique<NullWindow>(), std::make_unique<RecordingAudio>(log));
	const float width = game.getWindowDesc().width;
	const auto expected = [&](const Object& by) { return (by.position.x + by.size.x / 2.0f) / width * 2.0f - 1.0f; };

	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	engine.input(); engine.update(xge::kSixtieth);
	Object& ball = game.object("ball");
	ball.position = { width * 0.75f, -1 };
	ball.velocity = { 0, -3 };
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(log.played == std::vector<std::string>{ "wall" });
	REQUIRE_FALSE(log.panned.empty());
	CHECK(log.panned.back().first == "wall");
	CHECK(log.panned.back().second == Approx(expected(ball)).margin(0.01));
	CHECK(log.panned.back().second > 0.4f);

	// It is placed again each frame, where the ball has gone.
	ball.position.x = width * 0.1f;
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.panned.back().second == Approx(expected(ball)).margin(0.01));
	CHECK(log.panned.back().second < -0.7f);

	// A sound with a set pan, or none, is never placed.
	for (const auto& [name, where] : log.panned) { CHECK(name == "wall"); }
}

TEST_CASE("<pan><follow /></pan> is a whole sound's: a part's is turned away", "[sound][pan][errors]")
{
	CHECK(loadSounds(gameWithSounds("<sounds><sound name=\"hum\"><pan><follow /></pan><note pitch=\"A4\">0.1</note></sound></sounds>")).front().follow);
	CHECK_FALSE(loadSounds(gameWithSounds("<sounds><sound name=\"hum\"><note pitch=\"A4\">0.1</note></sound></sounds>")).front().follow);
	CHECK_THROWS_WITH(loadSounds(gameWithSounds("<sounds><sound name=\"hum\"><part><pan><follow /></pan><note pitch=\"A4\">0.1</note></part></sound></sounds>")),
		ContainsSubstring("goes on the <sound>, not a <part>"));
}

TEST_CASE("Engine without an Audio is silent, and replaceAudio hands the sounds over", "[sound][engine]")
{
	Game game{ "descriptions/volley.xml" };
	Engine engine(game, std::make_unique<NullWindow>());

	REQUIRE(engine.currentAudio() != nullptr);
	CHECK(dynamic_cast<NullAudio*>(engine.currentAudio()) != nullptr);

	AudioLog log;
	engine.replaceAudio([&] { return std::make_unique<RecordingAudio>(log); });
	CHECK(log.loaded.size() == 4);

	game.sounds().request("outleft");
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.played == std::vector<std::string>{ "outleft" });

	// A library that will not start leaves the game silent, and says why.
	CHECK_THROWS_WITH(engine.replaceAudio([]() -> std::unique_ptr<Audio> { throw std::runtime_error("no sound card"); }),
		ContainsSubstring("no sound card"));
	CHECK(dynamic_cast<NullAudio*>(engine.currentAudio()) != nullptr);
	engine.input(); engine.update(xge::kSixtieth);
}

TEST_CASE("the silent backend needs no sound device", "[sound][engine]")
{
	auto audio = AudioFactory::create(AudioBackend::None);
	Game volley{ "descriptions/volley.xml" };
	audio->load(volley.getSounds(), volley.resources());
	audio->play("wall");
	audio->stopAll();
	CHECK(dynamic_cast<NullAudio*>(audio.get()) != nullptr);
}

namespace
{
	// The game's sounds, the same through every XML library, and each one
	// played somewhere: a sound nothing plays is a sound that was forgotten.
	void hasItsSounds(const std::string& name, const std::vector<std::string>& expected)
	{
		INFO(name);
		const std::string path = "descriptions/" + name + ".xml";

		for (const XmlBackend backend : { XmlBackend::Xerces, XmlBackend::TinyXml2, XmlBackend::PugiXml, XmlBackend::RapidXml })
		{
			Game game{ readGame(path, backend) };
			std::vector<std::string> names;
			for (const auto& sound : game.getSounds()) { names.push_back(sound.name); }
			CHECK(names == expected);
		}

		std::ifstream file(path);
		const std::string text = fileText(file);
		for (const std::string& sound : expected)
		{
			INFO(sound);
			CHECK((text.find("<play sound=\"" + sound + "\" />") != std::string::npos || text.find("<music sound=\"" + sound + "\" />") != std::string::npos));
		}
	}
}

TEST_CASE("Brickbat and Lily Run have their sounds, and each is played somewhere", "[sound][games]")
{
	hasItsSounds("brickbat", { "wall", "bat", "magenta", "gold", "cyan", "peach", "lost" });
	hasItsSounds("lilyrun", { "hop", "squash", "splash", "home", "start", "win", "gameover" });
}

TEST_CASE("Comet Run and Hedgehop have their sounds, and each is played somewhere", "[sound][games]")
{
	hasItsSounds("cometrun", { "score", "smash", "end" });
	hasItsSounds("hedgehop", { "hop", "hit", "cross", "start", "end" });
}

TEST_CASE("Sub Hunt and Rockfall have their sounds, and each is played somewhere", "[sound][games]")
{
	hasItsSounds("subhunt", { "sonar", "drop", "sink", "boom", "start", "gameover" });
	hasItsSounds("rockfall", { "pop", "thud", "boom", "shoot", "start", "spare", "gameover" });
}

TEST_CASE("Touchdown and Void Drift have their sounds, and each is played somewhere", "[sound][games]")
{
	hasItsSounds("touchdown", { "thrust", "land", "crash", "start" });
	hasItsSounds("voiddrift", { "pulse", "thrust", "shoot", "bangbig", "bangmedium", "bangsmall", "boom", "hunter", "extra", "gameover" });
}

TEST_CASE("a sound that loops is read from the file, and a silence beside it", "[sound][xml]")
{
	const std::vector<SoundDesc> sounds = loadSounds(gameWithSounds(
		"<sounds><sound name=\"hum\" wave=\"noise\"><loop /><volume>0.2</volume><note pitch=\"150\">1</note></sound>"
		"<sound name=\"blip\"><note pitch=\"A4\">0.05</note></sound></sounds>",
		"<silence sound=\"hum\" />"));

	REQUIRE(sounds.size() == 2);
	CHECK(sounds[0].loop);
	CHECK(sounds[0].volume == Approx(0.2f));
	CHECK_FALSE(sounds[1].loop);
}

TEST_CASE("a sound that loops stays on until it is silenced, and is asked for once", "[sound]")
{
	Game game{ "descriptions/touchdown.xml" };

	CHECK(game.sounds().loops("thrust"));
	CHECK_FALSE(game.sounds().loops("land"));
	CHECK_FALSE(game.sounds().loops("nothing"));

	game.sounds().request("thrust");
	game.sounds().request("thrust");
	game.sounds().request("land");
	CHECK(game.sounds().looping() == std::set<std::string>{ "thrust" });
	CHECK(game.sounds().takeRequests() == std::vector<std::string>{ "land" });
	CHECK(game.sounds().looping() == std::set<std::string>{ "thrust" }); // still on next frame

	game.sounds().silence("thrust");
	CHECK(game.sounds().looping().empty());
	CHECK(game.sounds().takeSilenced() == std::vector<std::string>{ "thrust" });
	CHECK(game.sounds().takeSilenced().empty());

	// A new game starts quiet.
	game.sounds().request("thrust");
	game.resetAll();
	CHECK(game.sounds().looping().empty());
}

TEST_CASE("Touchdown: the engine hums while thrust is held, and stops when let go, paused or out of fuel", "[sound][engine][touchdown]")
{
	Game game{ "descriptions/touchdown.xml" };
	AudioLog log;
	Engine engine(game, std::make_unique<NullWindow>(), std::make_unique<RecordingAudio>(log));

	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "playing");

	// Held: started once, and left playing frame after frame.
	engine.handleKeyPressed(KeyCode::Up);
	engine.input(); engine.update(xge::kSixtieth);
	engine.input(); engine.update(xge::kSixtieth);
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.looped == std::vector<std::string>{ "thrust" });
	CHECK(log.stopped.empty());

	// Up and W both thrust: letting go of one while the other is down keeps it going.
	engine.handleKeyPressed(KeyCode::W);
	engine.handleKeyReleased(KeyCode::Up);
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.stopped.empty());
	engine.handleKeyReleased(KeyCode::W);
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.stopped == std::vector<std::string>{ "thrust" });

	// Paused, a held key drives nothing, so it is quiet; back in play it hums again.
	log.looped.clear();
	log.stopped.clear();
	engine.handleKeyPressed(KeyCode::Up);
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.looped == std::vector<std::string>{ "thrust" });
	log.looped.clear();
	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "paused");
	CHECK(game.sounds().looping().empty());
	CHECK(log.stopped == std::vector<std::string>{ "thrust" });
	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "playing");
	CHECK(log.looped == std::vector<std::string>{ "thrust" });

	// Out of fuel, nothing pushes, and nothing hums.
	log.stopped.clear();
	game.object("pod").variable.at("fuel") = 0.0f;
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(game.sounds().looping().empty());
	CHECK(log.stopped == std::vector<std::string>{ "thrust" });

	// A front end pausing silences everything; the next frame plays again what is still on.
	log.looped.clear();
	game.object("pod").variable.at("fuel") = 100.0f;
	game.sounds().request("thrust");
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.looped == std::vector<std::string>{ "thrust" });
	engine.silence();
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.looped == std::vector<std::string>{ "thrust", "thrust" });
}

TEST_CASE("Void Drift: the pulse plays in play, and the ship's engine hums while thrust is held", "[sound][engine][voiddrift]")
{
	Game game{ "descriptions/voiddrift.xml" };
	AudioLog log;
	Engine engine(game, std::make_unique<NullWindow>(), std::make_unique<RecordingAudio>(log));

	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "playing");
	CHECK(log.looped == std::vector<std::string>{ "pulse" });
	log.looped.clear();

	engine.handleKeyPressed(KeyCode::Up);
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.looped == std::vector<std::string>{ "thrust" });
	engine.handleKeyReleased(KeyCode::Up);
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.stopped == std::vector<std::string>{ "thrust" });
}

TEST_CASE("a sound's parts are read in order, each note with its part's wave unless it gives its own", "[sound][xml][music]")
{
	const std::vector<SoundDesc> sounds = loadSounds(gameWithSounds(
		"<sounds><sound name=\"tune\" wave=\"sine\">"
		"<part wave=\"square\"><note pitch=\"C5\">0.1</note><note pitch=\"E5\" wave=\"sawtooth\">0.1</note></part>"
		"<part><rest>0.05</rest><note pitch=\"C3\">beat</note></part>"
		"</sound></sounds>"));

	REQUIRE(sounds.size() == 1);
	const std::vector<SoundNote>& notes = sounds[0].notes;
	REQUIRE(notes.size() == 4);
	CHECK(notes[0].part == 0);
	CHECK(notes[0].wave == Waveform::Square);
	CHECK(notes[1].wave == Waveform::Sawtooth);
	CHECK(notes[2].part == 1);
	CHECK(notes[2].rest);
	CHECK(notes[3].part == 1);
	CHECK(notes[3].wave == Waveform::Sine); // the part gives none: the sound's
	CHECK(notes[3].seconds == Approx(0.25f));
}

TEST_CASE("a sound's parts play at the same time, added together, as long as the longest", "[sound][music]")
{
	SoundDesc tune;
	tune.volume = 0.4f;
	tune.notes = { SoundNote{ false, Waveform::Square, 440.0f, 440.0f, 0.1f, 0 },
		SoundNote{ false, Waveform::Triangle, 110.0f, 110.0f, 0.2f, 1 } };

	SoundDesc melody = tune;
	melody.notes = { tune.notes[0] };
	SoundDesc bass = tune;
	bass.notes = { tune.notes[1] };
	bass.notes[0].part = 0;

	const std::vector<std::int16_t> both = synthesize(tune);
	const std::vector<std::int16_t> high = synthesize(melody);
	const std::vector<std::int16_t> low = synthesize(bass);
	REQUIRE(both.size() == low.size()); // the longer part
	REQUIRE(high.size() < low.size());

	bool same = true;
	for (std::size_t i = 0; i < both.size(); ++i)
	{
		const int sum = (i < high.size() ? high[i] : 0) + low[i];
		if (std::abs(both[i] - sum) > 1) { same = false; }
	}
	CHECK(same);

	// Loud parts are cut off at the loudest a sample can be, not wrapped.
	tune.volume = 1.0f;
	tune.notes[1].wave = Waveform::Square;
	tune.notes[1].startHz = tune.notes[1].endHz = 440.0f;
	const std::vector<std::int16_t> loud = synthesize(tune);
	CHECK(*std::max_element(loud.begin(), loud.end()) == 32767);
	CHECK(*std::min_element(loud.begin(), loud.end()) == -32767);
}

TEST_CASE("parts the game cannot use are turned away when it loads, saying where", "[sound][xml][music][errors]")
{
	const auto fails = [](const std::string& sounds, const std::string& expected)
	{
		INFO(sounds);
		CHECK_THROWS_WITH(loadSounds(gameWithSounds(sounds)), ContainsSubstring(expected));
	};
	fails("<sounds><sound name=\"s\"><note pitch=\"A4\">0.1</note><part><note pitch=\"A4\">0.1</note></part></sound></sounds>", "sound[1]: unexpected element <part>");
	fails("<sounds><sound name=\"s\"><part><note pitch=\"A4\">0.1</note></part><note pitch=\"A4\">0.1</note></sound></sounds>", "sound[1]: unexpected element <note>");
	fails("<sounds><sound name=\"s\"><part></part></sound></sounds>", "sound[1]/part[1]: expected one of <note>, <rest> but the element ends");
	fails("<sounds><sound name=\"s\"><part><note pitch=\"A4\">0.1</note></part><part><loop /></part></sound></sounds>", "sound[1]/part[2]: unexpected element <loop>");
	fails("<sounds><sound name=\"s\"><part wave=\"organ\"><note pitch=\"A4\">0.1</note></part></sound></sounds>", "sound[1]/part[1]: attribute 'wave' = \"organ\" is not a valid waveType");
	fails("<sounds><sound name=\"s\"><part><note pitch=\"A4\">0.1</note></part><volume>1</volume></sound></sounds>", "sound[1]: unexpected element <volume>");
}

TEST_CASE("a note with a decay dies away evenly from its start, and is silent once it has", "[sound][decay]")
{
	// The loudest sample in a stretch of 1/50 of a second around a time.
	const auto loudestNear = [](const std::vector<std::int16_t>& samples, double seconds)
	{
		const std::size_t from = static_cast<std::size_t>(seconds * kSoundSampleRate);
		const std::size_t to = std::min(samples.size(), from + kSoundSampleRate / 50);
		int loudest = 0;
		for (std::size_t i = from; i < to; ++i) { loudest = std::max(loudest, std::abs(static_cast<int>(samples[i]))); }
		return loudest;
	};

	SoundDesc pluck = oneNote(Waveform::Square, 440.0f, 440.0f, 1.0f);
	const std::vector<std::int16_t> steady = synthesize(pluck);
	pluck.notes[0].decay = 0.8f;
	const std::vector<std::int16_t> dying = synthesize(pluck);

	REQUIRE(dying.size() == steady.size()); // the note lasts as long; only its volume falls
	CHECK(loudestNear(steady, 0.6) == Approx(0.5 * 32767).margin(2));
	CHECK(loudestNear(dying, 0.1) == Approx(0.5 * 32767 * (1.0 - 0.1 / 0.8)).margin(200));
	CHECK(loudestNear(dying, 0.4) == Approx(0.5 * 32767 * 0.5).margin(200));
	CHECK(loudestNear(dying, 0.1) > loudestNear(dying, 0.4));
	CHECK(loudestNear(dying, 0.85) == 0); // past the decay: silence for the rest of the note
}

TEST_CASE("an envelope: an attack rises, a decay falls to the sustain, a release ends the note; curved falls fast first", "[sound][decay]")
{
	SoundNote note;
	note.seconds = 2.0f;
	note.attack = 0.2f;
	note.decay = 0.4f;
	note.sustain = 0.5f;
	note.release = 0.5f;
	CHECK(envelopeAt(note, 0.0) == Approx(0.0));
	CHECK(envelopeAt(note, 0.1) == Approx(0.5));
	CHECK(envelopeAt(note, 0.2) == Approx(1.0));
	CHECK(envelopeAt(note, 0.4) == Approx(0.75));
	CHECK(envelopeAt(note, 0.6) == Approx(0.5));
	CHECK(envelopeAt(note, 1.4) == Approx(0.5));
	CHECK(envelopeAt(note, 1.75) == Approx(0.25));
	CHECK(envelopeAt(note, 2.0) == Approx(0.0));
	note.curved = true;
	CHECK(envelopeAt(note, 0.4) == Approx(0.5 + 0.5 * 0.125));
	CHECK(envelopeAt(note, 1.75) == Approx(0.5 * 0.125));
	// No decay: full once risen.
	SoundNote plain;
	plain.seconds = 1.0f;
	plain.attack = 0.5f;
	CHECK(envelopeAt(plain, 0.25) == Approx(0.5));
	CHECK(envelopeAt(plain, 0.9) == Approx(1.0));
}

TEST_CASE("a pan puts a part to one side; the middle is the same on both", "[sound][pan]")
{
	const std::vector<SoundDesc> sounds = loadSounds(gameWithSounds(
		"<sounds><sound name=\"duet\"><part><pan>-1</pan><note pitch=\"A4\">0.1</note></part><part><note pitch=\"A4\">0.1</note></part></sound>"
		"<sound name=\"right\"><pan>1</pan><note pitch=\"A4\">0.1</note></sound></sounds>", "<play sound=\"duet\" /><play sound=\"right\" />"));
	REQUIRE(sounds.size() == 2);
	CHECK(sounds[0].notes[0].pan == -1.0f);
	CHECK(sounds[0].notes[1].pan == 0.0f);
	const std::vector<std::int16_t> mono = synthesize(sounds[1]);
	const std::vector<std::int16_t> stereo = samplesOf(sounds[1]);
	REQUIRE(stereo.size() == mono.size() * 2);
	for (std::size_t i = 0; i < mono.size(); ++i)
	{
		if (stereo[i * 2] != 0 || stereo[i * 2 + 1] != mono[i]) { FAIL("sample " << i); }
	}
	const std::vector<std::int16_t> duet = samplesOf(sounds[0]);
	int left = 0;
	int right = 0;
	for (std::size_t i = 0; i < duet.size(); i += 2) { left = std::max(left, std::abs(static_cast<int>(duet[i]))); right = std::max(right, std::abs(static_cast<int>(duet[i + 1]))); }
	CHECK(left > right); // the left part on the left alone, the middle one on both
}

TEST_CASE("an envelope or pan the game cannot use is turned away when it loads", "[sound][xml][decay][errors]")
{
	const auto fails = [](const std::string& sounds, const std::string& expected)
	{
		INFO(sounds);
		CHECK_THROWS_WITH(loadSounds(gameWithSounds(sounds)), ContainsSubstring(expected));
	};
	fails("<sounds><sound name=\"s\"><sustain>0.5</sustain><note pitch=\"A4\">0.1</note></sound></sounds>", "give the <decay>");
	fails("<sounds><sound name=\"s\"><decay>0.2</decay><sustain>2</sustain><note pitch=\"A4\">0.1</note></sound></sounds>", "<sustain> is 2; expected 0 to 1");
	fails("<sounds><sound name=\"s\"><curved /><note pitch=\"A4\">0.1</note></sound></sounds>", "<curved /> bends");
	fails("<sounds><sound name=\"s\"><pan>3</pan><note pitch=\"A4\">0.1</note></sound></sounds>", "<pan> is 3");
	fails("<sounds><sound name=\"s\"><attack>0</attack><note pitch=\"A4\">0.1</note></sound></sounds>", "<attack> is 0 seconds");
	fails("<sounds><sound name=\"s\"><release>0.1</release><decay>0.1</decay><note pitch=\"A4\">0.1</note></sound></sounds>", "unexpected element <decay>");
}

TEST_CASE("a sound's <decay> is every note's, and a part's own is its notes'", "[sound][xml][decay]")
{
	const std::vector<SoundDesc> sounds = loadSounds(gameWithSounds(
		"<sounds>"
		"<sound name=\"bell\"><volume>0.5</volume><decay>0.6</decay><note pitch=\"C5\">1</note><rest>0.1</rest><note pitch=\"E5\">1</note></sound>"
		"<sound name=\"tune\"><decay>0.3</decay>"
		"<part><note pitch=\"C5\">0.5</note></part>"
		"<part><decay>0.9</decay><note pitch=\"C3\">1</note></part>"
		"<part wave=\"noise\"><note pitch=\"A4\">0.2</note></part>"
		"</sound>"
		"<sound name=\"blip\"><note pitch=\"A4\">0.1</note></sound>"
		"</sounds>"));

	REQUIRE(sounds.size() == 3);
	REQUIRE(sounds[0].notes.size() == 3);
	CHECK(sounds[0].notes[0].decay == Approx(0.6f));
	CHECK(sounds[0].notes[1].decay == 0.0f); // a rest has nothing to die away
	CHECK(sounds[0].notes[2].decay == Approx(0.6f));
	REQUIRE(sounds[1].notes.size() == 3);
	CHECK(sounds[1].notes[0].decay == Approx(0.3f));
	CHECK(sounds[1].notes[1].decay == Approx(0.9f));
	CHECK(sounds[1].notes[2].decay == Approx(0.3f));
	CHECK(sounds[2].notes[0].decay == 0.0f);
}

TEST_CASE("a decay the game cannot use is turned away when it loads, saying where", "[sound][xml][decay][errors]")
{
	const auto fails = [](const std::string& sounds, const std::string& expected)
	{
		INFO(sounds);
		CHECK_THROWS_WITH(loadSounds(gameWithSounds(sounds)), ContainsSubstring(expected));
	};
	fails("<sounds><sound name=\"s\"><decay>0</decay><note pitch=\"A4\">0.1</note></sound></sounds>", "<decay> is 0 seconds; expected more than 0");
	fails("<sounds><sound name=\"s\"><decay>11</decay><note pitch=\"A4\">0.1</note></sound></sounds>", "<decay> is 11 seconds");
	fails("<sounds><sound name=\"s\"><note pitch=\"A4\">0.1</note><decay>0.5</decay></sound></sounds>", "sound[1]: unexpected element <decay>");
	fails("<sounds><sound name=\"s\"><part><note pitch=\"A4\">0.1</note><decay>0.5</decay></part></sound></sounds>", "sound[1]/part[1]: unexpected element <decay>");
	fails("<sounds><sound name=\"s\"><decay>0.5</decay><path>assets/sounds/none.wav</path></sound></sounds>", "has no envelope");
}

TEST_CASE("Pinball: a bumper rings like a bell, loud when struck and dying away", "[sound][decay][pinball]")
{
	Game game{ "descriptions/pinball.xml" };
	const std::vector<SoundDesc>& sounds = game.getSounds();
	const auto bumper = std::find_if(sounds.begin(), sounds.end(), [](const SoundDesc& sound) { return sound.name == "bumper"; });
	REQUIRE(bumper != sounds.end());
	REQUIRE(bumper->notes.size() == 1);
	CHECK(bumper->notes[0].decay == Approx(bumper->notes[0].seconds));

	const std::vector<std::int16_t> samples = synthesize(*bumper);
	const auto loudestIn = [&](double from, double to)
	{
		int loudest = 0;
		for (std::size_t i = static_cast<std::size_t>(from * kSoundSampleRate); i < static_cast<std::size_t>(to * kSoundSampleRate) && i < samples.size(); ++i)
		{
			loudest = std::max(loudest, std::abs(static_cast<int>(samples[i])));
		}
		return loudest;
	};
	CHECK(loudestIn(0.3, 0.35) < loudestIn(0.0, 0.05) / 3);
}

namespace
{
	// A game whose one object shows two pictures by this animation, with a
	// tick and a tock to play.
	std::string marcher(const std::string& animation)
	{
		return "<game>"
			"<window name=\"test\"><width>800</width><height>600</height><background>black</background>"
			"<framerate>60</framerate></window>"
			"<variables><variable name=\"unused\">0</variable></variables>"
			"<states><state name=\"playing\"><objects><object name=\"marcher\">"
			"<sprite name=\"a\"><bitmap><row>**</row><row>**</row></bitmap></sprite>"
			"<sprite name=\"b\"><bitmap><row>*.</row><row>.*</row></bitmap></sprite>"
			+ animation + "<position><x>10</x><y>10</y></position><variables><variable name=\"steps\">0</variable></variables></object></objects>"
			"<inputs><input button=\"space\"><pop /></input></inputs></state></states>"
			"<sounds><sound name=\"tick\"><note pitch=\"F2\">0.1</note></sound><sound name=\"tock\"><note pitch=\"E2\">0.1</note></sound></sounds></game>";
	}

	// What it asks to play over `frames` frames.
	std::vector<std::string> marched(const std::string& animation, int frames)
	{
		ScratchFile scratch{ std::filesystem::temp_directory_path() / scratchName("xge_test_march.xml") };
		{
			std::ofstream out(scratch.path);
			out << marcher(animation);
		}
		Game game{ scratch.path.string() };
		AudioLog log;
		Engine engine(game, std::make_unique<NullWindow>(), std::make_unique<RecordingAudio>(log));
		for (int i = 0; i < frames; ++i) { engine.input(); engine.update(xge::kSixtieth); }
		CHECK(game.object("marcher").variable.at("steps") == Approx(static_cast<double>(log.played.size())));
		return log.played;
	}
}

TEST_CASE("a frame's commands run each time the animation moves on to it: a tick and a tock", "[sound][animation][frame]")
{
	const std::vector<std::string> expected{ "tock", "tick", "tock", "tick" };
	// Six frames a picture: over 25 the pictures change four times (b, a, b, a).
	CHECK(marched("<animation><seconds>0.1</seconds>"
		"<frame sprite=\"a\"><play sound=\"tick\" /><inc who=\"self\" variable=\"steps\" /></frame>"
		"<frame sprite=\"b\"><play sound=\"tock\" /><inc who=\"self\" variable=\"steps\" /></frame></animation>", 25) == expected);
	CHECK(marched("<animation name=\"march\"><seconds>0.1</seconds>"
		"<frame sprite=\"a\"><play sound=\"tick\" /><inc who=\"self\" variable=\"steps\" /></frame>"
		"<frame sprite=\"b\"><seconds>0.1</seconds><play sound=\"tock\" /><inc who=\"self\" variable=\"steps\" /></frame></animation>", 25) == expected);
	// A frame with none is quiet.
	CHECK(marched("<animation><seconds>0.1</seconds><frame sprite=\"a\" />"
		"<frame sprite=\"b\"><play sound=\"tock\" /><inc who=\"self\" variable=\"steps\" /></frame></animation>", 25) == std::vector<std::string>{ "tock", "tock" });
}

TEST_CASE("a state's music names a sound of the game", "[sound][xml][music][errors]")
{
	const std::string blip = "<sounds><sound name=\"blip\"><note pitch=\"A4\">0.05</note></sound></sounds>";
	std::string game = gameWithSounds(blip);
	game.replace(game.find("<inputs>"), 0, "<music sound=\"blip\" />");
	CHECK(loadSounds(game).size() == 1);
	game.replace(game.find("blip\" />"), 4, "bleep");
	CHECK_THROWS_WITH(loadSounds(game), ContainsSubstring("state 'playing': <music sound=\"bleep\" /> names no sound of the game"));
}

TEST_CASE("Crumbs' music: the opening tune plays over GET READY, the patter loops while play is current, and the loss plays once", "[sound][engine][music][crumbs]")
{
	Game game{ "descriptions/crumbs.xml" };
	AudioLog log;
	Engine engine(game, std::make_unique<NullWindow>(), std::make_unique<RecordingAudio>(log));

	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.looped.empty()); // the title is quiet

	// 1: play, with GET READY over it and the opening tune; no patter yet.
	engine.handleKeyPressed(KeyCode::Num1);
	engine.handleKeyReleased(KeyCode::Num1);
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "ready");
	CHECK(log.played == std::vector<std::string>{ "start" });
	CHECK(log.looped.empty());

	// GET READY goes, and the patter starts, once.
	for (int i = 0; i < 300 && game.getCurrentState().name == "ready"; ++i) { engine.input(); engine.update(xge::kSixtieth); }
	REQUIRE(game.getCurrentState().name == "playing");
	CHECK(log.looped == std::vector<std::string>{ "patter" });
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.looped.size() == 1);

	// Paused: quiet; back: it starts again.
	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "paused");
	CHECK(log.stopped == std::vector<std::string>{ "patter" });
	engine.handleKeyPressed(KeyCode::Pause);
	engine.handleKeyReleased(KeyCode::Pause);
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "playing");
	CHECK(log.looped == std::vector<std::string>{ "patter", "patter" });
	CHECK(log.played.size() == 1); // coming back to play is not beginning it

	// The last life lost: the patter stops and the loss plays, once.
	game.object("status").variable.at("lives") = 0.0f;
	engine.input(); engine.update(xge::kSixtieth);
	REQUIRE(game.getCurrentState().name == "over");
	CHECK(log.stopped == std::vector<std::string>{ "patter", "patter" });
	CHECK(log.played == std::vector<std::string>{ "start", "lose" });
	engine.input(); engine.update(xge::kSixtieth);
	CHECK(log.played.size() == 2);
}

namespace
{
	// A WAV file's bytes, written by hand: a header, a format chunk, then the
	// samples as given (already laid out frame by frame, channel by channel).
	struct WaveFile
	{
		std::uint16_t format{ 1 };
		std::uint16_t channels{ 1 };
		std::uint32_t rate{ kSoundSampleRate };
		std::uint16_t bits{ 16 };
		std::vector<int> samples;
		bool extra{ false }; // a "LIST" chunk of odd size before the data, to be passed over

		void write(const std::filesystem::path& path) const
		{
			std::vector<unsigned char> data;
			for (const int sample : samples)
			{
				if (bits == 8) { data.push_back(static_cast<unsigned char>(sample)); }
				else
				{
					const auto value = static_cast<std::uint16_t>(static_cast<std::int16_t>(sample));
					data.push_back(static_cast<unsigned char>(value & 0xFF));
					data.push_back(static_cast<unsigned char>(value >> 8));
				}
			}

			std::vector<unsigned char> out;
			const auto tag = [&](const char* text) { out.insert(out.end(), text, text + 4); };
			const auto number = [&](std::uint32_t value, int count)
			{
				for (int i = 0; i < count; ++i) { out.push_back(static_cast<unsigned char>((value >> (8 * i)) & 0xFF)); }
			};
			tag("RIFF");
			number(0, 4); // the whole size, filled in below
			tag("WAVE");
			tag("fmt ");
			number(16, 4);
			number(format, 2);
			number(channels, 2);
			number(rate, 4);
			number(rate * channels * bits / 8, 4);
			number(static_cast<std::uint32_t>(channels * bits / 8), 2);
			number(bits, 2);
			if (extra)
			{
				tag("LIST");
				number(3, 4);
				out.insert(out.end(), { 'a', 'b', 'c', 0 }); // three bytes and a pad
			}
			tag("data");
			number(static_cast<std::uint32_t>(data.size()), 4);
			out.insert(out.end(), data.begin(), data.end());
			const auto size = static_cast<std::uint32_t>(out.size() - 8);
			for (int i = 0; i < 4; ++i) { out[4 + static_cast<std::size_t>(i)] = static_cast<unsigned char>((size >> (8 * i)) & 0xFF); }

			std::ofstream file(path, std::ios::binary);
			file.write(reinterpret_cast<const char*>(out.data()), static_cast<std::streamsize>(out.size()));
		}
	};

	std::vector<std::int16_t> readBack(const WaveFile& wave)
	{
		const ScratchFile file{ scratchName("descriptions/wave.wav") };
		wave.write(file.path);
		return readWave(file.path);
	}

	std::string refusal(const WaveFile& wave)
	{
		const ScratchFile file{ scratchName("descriptions/wave.wav") };
		wave.write(file.path);
		try
		{
			(void)readWave(file.path);
		}
		catch (const std::runtime_error& error)
		{
			return error.what();
		}
		return "";
	}
}

TEST_CASE("a 16-bit one-channel WAV at the engine's rate reads back as its own samples", "[sound][wave]")
{
	WaveFile wave;
	wave.samples = { 0, 1000, -1000, 32767, -32768, 7 };
	wave.extra = true;
	CHECK(readBack(wave) == std::vector<std::int16_t>{ 0, 1000, -1000, 32767, -32768, 7 });
}

TEST_CASE("an 8-bit WAV's samples are unsigned, 128 the middle", "[sound][wave]")
{
	WaveFile wave;
	wave.bits = 8;
	wave.samples = { 128, 255, 0, 192 };
	CHECK(readBack(wave) == std::vector<std::int16_t>{ 0, 127 * 256, -32768, 64 * 256 });
}

TEST_CASE("a two-channel WAV is averaged into one", "[sound][wave]")
{
	WaveFile wave;
	wave.channels = 2;
	wave.samples = { 1000, 3000, -500, 500, 32767, 32767 };
	CHECK(readBack(wave) == std::vector<std::int16_t>{ 2000, 0, 32767 });
}

TEST_CASE("a WAV at another rate is resampled along straight lines to the engine's", "[sound][wave]")
{
	// Half the rate: twice as many samples, each new one half way between.
	WaveFile wave;
	wave.rate = kSoundSampleRate / 2;
	wave.samples = { 0, 1000, 3000 };
	const std::vector<std::int16_t> doubled = readBack(wave);
	REQUIRE(doubled.size() == 6);
	CHECK(doubled[0] == 0);
	CHECK(doubled[1] == 500);
	CHECK(doubled[2] == 1000);
	CHECK(doubled[3] == 2000);
	CHECK(doubled[4] == 3000);

	// A common other rate keeps the sound's length.
	WaveFile slow;
	slow.rate = 22050;
	slow.samples.assign(22050, 100);
	const std::vector<std::int16_t> second = readBack(slow);
	CHECK(second.size() == kSoundSampleRate);
	CHECK(std::all_of(second.begin(), second.end(), [](std::int16_t sample) { return sample == 100; }));
}

TEST_CASE("a WAV file that cannot be read is refused, naming the file and why", "[sound][wave]")
{
	SECTION("missing")
	{
		const std::string missing = scratchName("descriptions/missing.wav");
		CHECK_THROWS_WITH(readWave(missing), ContainsSubstring("missing_scratch") && ContainsSubstring("cannot be opened"));
	}
	SECTION("not a WAV")
	{
		const ScratchFile file{ scratchName("descriptions/notwave.wav") };
		std::ofstream(file.path) << "<game />";
		CHECK_THROWS_WITH(readWave(file.path), ContainsSubstring("notwave_scratch") && ContainsSubstring("is not a WAV file"));
	}
	SECTION("compressed")
	{
		WaveFile wave;
		wave.format = 2; // ADPCM
		wave.samples = { 0, 0 };
		CHECK_THAT(refusal(wave), ContainsSubstring("wave_scratch") && ContainsSubstring("is compressed"));
	}
	SECTION("another size of sample")
	{
		WaveFile wave;
		wave.bits = 24;
		CHECK_THAT(refusal(wave), ContainsSubstring("24-bit samples"));
	}
	SECTION("more channels")
	{
		WaveFile wave;
		wave.channels = 6;
		CHECK_THAT(refusal(wave), ContainsSubstring("6 channels"));
	}
	SECTION("too long")
	{
		WaveFile wave;
		wave.rate = 8000;
		wave.bits = 8;
		wave.samples.assign(static_cast<std::size_t>(8000 * (kMaxSoundFileSeconds + 1)), 128);
		CHECK_THAT(refusal(wave), ContainsSubstring("longer than 60 seconds"));
	}
}

TEST_CASE("a sound with a <path> plays its recording, as loud as made unless given a volume", "[sound][wave]")
{
	const ScratchFile recording{ scratchName("descriptions/roar.wav") };
	WaveFile wave;
	wave.samples = { 0, 10000, -10000, 20000 };
	wave.write(recording.path);
	const std::string path = recording.path.generic_string();

	const std::vector<SoundDesc> sounds = loadSounds(gameWithSounds(
		"<sounds><sound name=\"roar\"><path>" + path + "</path></sound>"
		"<sound name=\"hum\"><loop /><volume>0.5</volume><path>" + path + "</path></sound></sounds>",
		"<play sound=\"roar\" />"));
	REQUIRE(sounds.size() == 2);

	CHECK(sounds[0].path == path);
	CHECK(sounds[0].notes.empty());
	CHECK(sounds[0].volume == 1.0f);
	// Two channels, left then right, a one-channel recording on both.
	CHECK(samplesOf(sounds[0]) == std::vector<std::int16_t>{ 0, 0, 10000, 10000, -10000, -10000, 20000, 20000 });

	CHECK(sounds[1].loop);
	CHECK(sounds[1].volume == 0.5f);
	CHECK(samplesOf(sounds[1]) == std::vector<std::int16_t>{ 0, 0, 5000, 5000, -5000, -5000, 10000, 10000 });

	// A pan puts it to one side: fully right, nothing on the left.
	const std::vector<SoundDesc> panned = loadSounds(gameWithSounds("<sounds><sound name=\"roar\"><pan>1</pan><path>" + path + "</path></sound></sounds>", "<play sound=\"roar\" />"));
	CHECK(samplesOf(panned[0]) == std::vector<std::int16_t>{ 0, 0, 0, 10000, 0, -10000, 0, 20000 });
}

namespace
{
	double secondsOf(const std::vector<std::int16_t>& samples) { return static_cast<double>(samples.size()) / kSoundSampleRate; }
	int loudest(const std::vector<std::int16_t>& samples)
	{
		int most = 0;
		for (const std::int16_t sample : samples) { most = std::max(most, std::abs(static_cast<int>(sample))); }
		return most;
	}
}

TEST_CASE("an MP3 and an Ogg Vorbis file are read like a WAV, picked by the file's ending", "[sound][wave]")
{
	// Prism Fall 2's three recordings: the lens blown up (1.1 s), the beam
	// (0.14 s, an MP3 adding a little silence), a shard shattering (0.45 s).
	const std::vector<std::int16_t> crack = readSoundFile("assets/sounds/crack.wav");
	const std::vector<std::int16_t> beam = readSoundFile("assets/sounds/beam.mp3");
	const std::vector<std::int16_t> shatter = readSoundFile("assets/sounds/shatter.ogg");
	CHECK(crack == readWave("assets/sounds/crack.wav"));
	CHECK(secondsOf(crack) == Catch::Approx(1.1).margin(0.01));
	CHECK(secondsOf(beam) == Catch::Approx(0.14).margin(0.06));
	CHECK(secondsOf(shatter) == Catch::Approx(0.45).margin(0.02));
	// Each made loud (0.9 of full) before it was encoded.
	for (const auto* samples : { &crack, &beam, &shatter }) { CHECK(loudest(*samples) > 20000); }

	SECTION("the ending in any case")
	{
		const ScratchFile upper{ scratchName("descriptions/shout.OGG") };
		std::filesystem::copy_file("assets/sounds/shatter.ogg", upper.path, std::filesystem::copy_options::overwrite_existing);
		CHECK(readSoundFile(upper.path) == shatter);
	}
	SECTION("refused, naming the file and why")
	{
		const ScratchFile notMp3{ scratchName("descriptions/notmp3.mp3") };
		std::ofstream(notMp3.path) << "<game />";
		CHECK_THROWS_WITH(readSoundFile(notMp3.path), ContainsSubstring("notmp3_scratch") && ContainsSubstring("is not an MP3 file"));
		const ScratchFile notOgg{ scratchName("descriptions/notogg.ogg") };
		std::ofstream(notOgg.path) << "<game />";
		CHECK_THROWS_WITH(readSoundFile(notOgg.path), ContainsSubstring("notogg_scratch") && ContainsSubstring("is not an Ogg Vorbis file"));
		CHECK_THROWS_WITH(readSoundFile("assets/images/cards.png"), ContainsSubstring("cards.png") && ContainsSubstring("is not a .wav, .mp3 or .ogg file"));
		CHECK_THROWS_WITH(readSoundFile("assets/sounds/none.mp3"), ContainsSubstring("cannot be opened"));
	}
}

TEST_CASE("prismfall2.xml's beam, shatter and crack are recordings, one of each kind; its comet and march are notes", "[sound][prismfall2]")
{
	const Game game{ "descriptions/prismfall2.xml" };
	const std::vector<SoundDesc> sounds = game.getSounds();
	const auto named = [&](const std::string& name) -> const SoundDesc&
	{
		const auto found = std::find_if(sounds.begin(), sounds.end(), [&](const SoundDesc& sound) { return sound.name == name; });
		REQUIRE(found != sounds.end());
		return *found;
	};
	CHECK(named("beam").path == "assets/sounds/beam.mp3");
	CHECK(named("shatter").path == "assets/sounds/shatter.ogg");
	CHECK(named("crack").path == "assets/sounds/crack.wav");
	for (const char* name : { "beam", "shatter", "crack" }) { CHECK_FALSE(samplesOf(named(name)).empty()); }
	CHECK(named("comet").path.empty());
	CHECK_FALSE(named("comet").notes.empty());
	CHECK(named("march").loop);
	CHECK_FALSE(named("march").notes.empty());
}

TEST_CASE("sounds that sound the same share one set of samples, and a recording is read as the game loads", "[sound][resources]")
{
	const ScratchFile recording{ scratchName("descriptions/roar.wav") };
	WaveFile wave;
	wave.samples = { 0, 10000, -10000, 20000 };
	wave.write(recording.path);
	const std::string path = recording.path.generic_string();

	ScratchFile scratch{ std::filesystem::temp_directory_path() / scratchName("xge_test_sound.xml") };
	{
		std::ofstream out(scratch.path);
		out << gameWithSounds(
			"<sounds><sound name=\"roar\"><path>" + path + "</path></sound>"
			"<sound name=\"again\"><path>" + path + "</path></sound>"
			"<sound name=\"beep\"><note pitch=\"A4\">0.05</note></sound>"
			"<sound name=\"bleep\"><note pitch=\"A4\">0.05</note></sound>"
			"<sound name=\"boop\"><note pitch=\"A5\">0.05</note></sound></sounds>",
			"<play sound=\"roar\" />");
	}
	Game game{ scratch.path.string() };
	Resources& resources = game.resources();
	CHECK(resources.sampleSets() == 1);   // the recording, read once for both its sounds; notes wait for an audio library

	const std::vector<SoundDesc>& sounds = game.getSounds();
	REQUIRE(sounds.size() == 5);
	CHECK(resources.samples(sounds[0]) == resources.samples(sounds[1]));
	CHECK(resources.samples(sounds[2]) == resources.samples(sounds[3]));
	CHECK(resources.samples(sounds[2]) != resources.samples(sounds[4]));
	CHECK(*resources.samples(sounds[2]) == samplesOf(sounds[2]));
	CHECK(resources.sampleSets() == 3);
}

TEST_CASE("a recording that is missing or unreadable, or a <path> with notes, stops the load", "[sound][wave]")
{
	const auto refused = [](const std::string& sound)
	{
		try
		{
			(void)loadSounds(gameWithSounds("<sounds>" + sound + "</sounds>"));
		}
		catch (const std::exception& error)
		{
			return std::string(error.what());
		}
		return std::string();
	};

	const std::string missing = scratchName("descriptions/gone.wav");
	CHECK_THAT(refused("<sound name=\"roar\"><path>" + missing + "</path></sound>"),
		ContainsSubstring("sound 'roar'") && ContainsSubstring("gone_scratch") && ContainsSubstring("cannot be opened"));

	const ScratchFile text{ scratchName("descriptions/text.wav") };
	std::ofstream(text.path) << "not a sound";
	CHECK_THAT(refused("<sound name=\"roar\"><path>" + text.path.generic_string() + "</path></sound>"),
		ContainsSubstring("sound 'roar'") && ContainsSubstring("is not a WAV file"));

	CHECK_THAT(refused("<sound name=\"roar\"><note pitch=\"C4\">0.1</note><path>a.wav</path></sound>"), ContainsSubstring("sound[1]: unexpected element <path>"));
	CHECK_THAT(refused("<sound name=\"roar\"><path>a.wav</path><note pitch=\"C4\">0.1</note></sound>"), ContainsSubstring("sound[1]: unexpected element <note>"));
	CHECK_THAT(refused("<sound name=\"roar\" wave=\"sine\"><path>a.wav</path></sound>"), ContainsSubstring("has no wave="));
}
