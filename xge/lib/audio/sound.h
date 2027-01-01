// sound.h
// XML Game Engine
// author: beefviper
// date: Oct 3, 2026

#pragma once

#include "audio/voice.h"

#include <cstdint>
#include <memory>
#include <optional>
#include <string>
#include <vector>

namespace xge
{
	// The shapes of wave a note can be played with, the voices of an old 8-bit
	// sound chip: square, triangle and sawtooth are its tone channels, noise is
	// its hiss and crash, and sine is a soft extra no such chip had.
	enum class Waveform
	{
		Square,
		Triangle,
		Sawtooth,
		Sine,
		Noise
	};

	// "square", "triangle", ... - the name a game file uses. nullopt for
	// anything else.
	std::optional<Waveform> waveformFromName(const std::string& name) noexcept;
	std::string waveformName(Waveform wave);

	// A pitch as a game file writes it: a note name with an octave, C4 being
	// middle C and A4 440 Hz ("A4", "C#5", "Eb3"), or a plain number of hertz
	// ("440", "97.5"). nullopt for anything else, or for a pitch that is not
	// above 0 Hz.
	std::optional<float> pitchFromName(const std::string& name) noexcept;

	// One step of a sound: a tone of one wave that slides from startHz to
	// endHz (the same for a steady note) over `seconds`, or, for a rest,
	// silence that long. Its envelope: `attack` seconds rising from nothing
	// to full, then `decay` seconds falling to `sustain` (0 to 1; a decay of
	// 0 stays at full), held there, and the last `release` seconds of the
	// note falling to nothing. `curved` makes the falls quick at first and
	// slow at the end, as a bell rings. `pan` is where it sits, -1 left to
	// 1 right; 0 the same on both sides.
	struct SoundNote
	{
		bool rest{ false };
		Waveform wave{ Waveform::Square };
		float startHz{ 0.0f };
		float endHz{ 0.0f };
		float seconds{ 0.0f };

		// Which part (voice) of the sound it is in, from 0. A sound's parts
		// play at the same time, each its notes one after another.
		unsigned part{ 0 };

		float attack{ 0.0f };
		float decay{ 0.0f };
		float sustain{ 0.0f };
		float release{ 0.0f };
		bool curved{ false };
		float pan{ 0.0f };

		// A wave of the game's own, in place of `wave`.
		std::shared_ptr<const MadeWave> made{};
	};

	// A <sound> worked out: whether it loops, how loud (0 to 1), and its notes
	// in order, each in its part; the parts play together.
	struct SoundDesc
	{
		std::string name;
		bool loop{ false };
		float volume{ 0.3f };
		std::vector<SoundNote> notes;
		std::string path; // a recording (audio/wave.h) played in place of notes
		float pan{ 0.0f }; // a recording's: -1 left to 1 right
		// <pan><follow /></pan>: made in the middle, then placed as it plays
		// where across the window the object that played it is (Audio::pan).
		bool follow{ false };
	};

	// The rate every sound is made at and played back at: CD quality, which
	// every audio library takes.
	constexpr unsigned kSoundSampleRate = 44100;

	// The longest a single note or rest may be, so that a typo in a length
	// (60 for 0.60) is a load error instead of a minute of noise in memory.
	constexpr float kMaxNoteSeconds = 10.0f;

	// A sound's samples: signed 16 bit, one channel, kSoundSampleRate a second.
	// The same for every backend, which only has to hand them to its library.
	// The parts are made one by one and added together, as long as the
	// longest; a sum louder than the loudest a sample can be is cut off there.
	// Each note fades in and out over a couple of milliseconds so that it
	// starts and stops without a click; a noise note is the same hiss every
	// time it plays (its random numbers are seeded per note).
	std::vector<std::int16_t> synthesize(const SoundDesc& sound, unsigned sampleRate = kSoundSampleRate);

	// The same, two channels, left then right, each part (or the recording)
	// where its pan puts it: what every audio library plays.
	std::vector<std::int16_t> synthesizeStereo(const SoundDesc& sound, unsigned sampleRate = kSoundSampleRate);

	// How loud each note is `at` seconds into it, from 0 to 1 (its envelope,
	// not the click-stopping fade).
	double envelopeAt(const SoundNote& note, double at) noexcept;

	// The one place a sound becomes samples: its recording at its volume, or
	// synthesizeStereo(); two channels, left then right.
	std::vector<std::int16_t> samplesOf(const SoundDesc& sound);

	// Everything that decides a sound's samples, as text with its numbers
	// exact: two sounds with the same key sound the same (Resources::samples).
	std::string soundKey(const SoundDesc& sound);
}
