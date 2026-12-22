// sound.cpp
// XML Game Engine
// author: beefviper
// date: Oct 3, 2026

#include "audio/sound.h"

#include "audio/file.h"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <iterator>

namespace xge
{
	std::optional<Waveform> waveformFromName(const std::string& name) noexcept
	{
		if (name == "square")   { return Waveform::Square; }
		if (name == "triangle") { return Waveform::Triangle; }
		if (name == "sawtooth") { return Waveform::Sawtooth; }
		if (name == "sine")     { return Waveform::Sine; }
		if (name == "noise")    { return Waveform::Noise; }
		return std::nullopt;
	}

	std::string waveformName(Waveform wave)
	{
		switch (wave)
		{
		case Waveform::Square:   return "square";
		case Waveform::Triangle: return "triangle";
		case Waveform::Sawtooth: return "sawtooth";
		case Waveform::Sine:     return "sine";
		case Waveform::Noise:    return "noise";
		}
		return "square";
	}

	std::optional<float> pitchFromName(const std::string& name) noexcept
	{
		if (name.empty())
		{
			return std::nullopt;
		}

		// A plain number of hertz.
		if (std::isdigit(static_cast<unsigned char>(name[0])) || name[0] == '.')
		{
			char* end = nullptr;
			const float hz = std::strtof(name.c_str(), &end);
			if (end != name.c_str() + name.size() || !(hz > 0.0f) || !std::isfinite(hz))
			{
				return std::nullopt;
			}
			return hz;
		}

		// A note: a letter, an optional sharp or flat, and an octave. C4 is
		// middle C (MIDI note 60) and A4 is 440 Hz, as on a piano.
		static constexpr int semitoneOf[] = { 9, 11, 0, 2, 4, 5, 7 }; // A B C D E F G
		const char letter = static_cast<char>(std::toupper(static_cast<unsigned char>(name[0])));
		if (letter < 'A' || letter > 'G')
		{
			return std::nullopt;
		}

		int semitone = semitoneOf[letter - 'A'];
		std::size_t at = 1;
		if (at < name.size() && name[at] == '#') { ++semitone; ++at; }
		else if (at < name.size() && name[at] == 'b') { --semitone; ++at; }

		// The octave: a whole number, which may be negative (C-1 is MIDI 0).
		const std::string octaveText = name.substr(at);
		if (octaveText.empty() || octaveText.size() > 3)
		{
			return std::nullopt;
		}
		for (std::size_t i = 0; i < octaveText.size(); ++i)
		{
			const bool sign = (i == 0 && octaveText[i] == '-' && octaveText.size() > 1);
			if (!sign && !std::isdigit(static_cast<unsigned char>(octaveText[i])))
			{
				return std::nullopt;
			}
		}

		const int octave = std::atoi(octaveText.c_str());
		const int midi = (octave + 1) * 12 + semitone;
		return static_cast<float>(440.0 * std::pow(2.0, (midi - 69) / 12.0));
	}

	namespace
	{
		// The wave's value, -1 to 1, at `phase` (0 to 1) through one cycle.
		double tone(Waveform wave, double phase)
		{
			constexpr double pi = 3.14159265358979323846;

			switch (wave)
			{
			case Waveform::Square:   return phase < 0.5 ? 1.0 : -1.0;
			case Waveform::Sawtooth: return 2.0 * phase - 1.0;
			case Waveform::Sine:     return std::sin(2.0 * pi * phase);
			case Waveform::Triangle:
				// 0 up to 1, down to -1, back up to 0.
				if (phase < 0.25) { return 4.0 * phase; }
				if (phase < 0.75) { return 2.0 - 4.0 * phase; }
				return 4.0 * phase - 4.0;
			case Waveform::Noise:
				break;
			}
			return 0.0;
		}

		// A small, fixed random number generator (xorshift), so that a noise
		// note sounds the same every time and in every backend.
		class NoiseSource
		{
		public:
			explicit NoiseSource(std::uint32_t seed) : state(seed ? seed : 0x9e3779b9u) {}

			double next()
			{
				state ^= state << 13;
				state ^= state >> 17;
				state ^= state << 5;
				return static_cast<double>(state) / 2147483648.0 - 1.0;
			}

		private:
			std::uint32_t state;
		};

		// How loud a pan leaves each side: the middle full on both, a side
		// fading the other out.
		double panLeft(float pan) { return std::min(1.0, 1.0 - static_cast<double>(pan)); }
		double panRight(float pan) { return std::min(1.0, 1.0 + static_cast<double>(pan)); }
	}

	double envelopeAt(const SoundNote& note, double at) noexcept
	{
		// A fall from `from` to `to` over a share 0 to 1 of the way: even, or
		// curved (quick at first, slow at the end).
		const auto fall = [&](double from, double to, double share)
		{
			const double left = 1.0 - std::clamp(share, 0.0, 1.0);
			return to + (from - to) * (note.curved ? left * left * left : left);
		};
		const double attack = note.attack;
		const double decay = note.decay;
		double level = 1.0;
		if (attack > 0.0 && at < attack) { level = at / attack; }
		else if (decay > 0.0) { level = fall(1.0, note.sustain, (at - attack) / decay); }
		const double release = note.release;
		const double releaseFrom = static_cast<double>(note.seconds) - release;
		if (release > 0.0 && at > releaseFrom)
		{
			// From the level it had when the release began.
			SoundNote held = note;
			held.release = 0.0f;
			level = fall(envelopeAt(held, std::max(0.0, releaseFrom)), 0.0, (at - releaseFrom) / release);
		}
		return level;
	}

	namespace
	{
		// The parts laid down from the start, each added to what the parts
		// before it put there: one channel, or two (left, right) by each
		// note's pan.
		std::vector<double> mixOf(const SoundDesc& sound, unsigned sampleRate, std::size_t channels)
		{
		const double volume = std::clamp(static_cast<double>(sound.volume), 0.0, 1.0);
		std::vector<double> mix;
		std::vector<std::size_t> partAt;

		std::uint32_t noteNumber = 0;
		for (const SoundNote& note : sound.notes)
		{
			++noteNumber;

			if (partAt.size() <= note.part) { partAt.resize(note.part + 1, 0); }
			std::size_t& at = partAt[note.part];

			const std::size_t count = static_cast<std::size_t>(std::max(0.0, static_cast<double>(note.seconds)) * sampleRate);

			if (mix.size() < (at + count) * channels) { mix.resize((at + count) * channels, 0.0); }

			if (note.rest || count == 0)
			{
				at += count;
				continue;
			}

			// A couple of milliseconds in and out, so the wave does not start or
			// stop part way up a cycle (a click), but not so long that a short
			// blip loses its edge.
			const std::size_t fade = std::min<std::size_t>(count / 4, static_cast<std::size_t>(sampleRate * 0.002));

			// A slide goes up or down evenly in pitch (by the same number of
			// semitones every moment), which is how a pitch bend sounds right,
			// rather than evenly in hertz.
			const double startHz = static_cast<double>(note.startHz);
			const double ratio = (note.startHz > 0.0f && note.endHz > 0.0f) ? static_cast<double>(note.endHz) / static_cast<double>(note.startHz) : 1.0;

			NoiseSource noise(0x2545f491u * noteNumber);
			double held = noise.next();

			// The phase is added up a sample at a time rather than worked out
			// from the time, so a slide stays smooth as the pitch changes.
			double phase = 0.0;
			for (std::size_t i = 0; i < count; ++i)
			{
				const double through = static_cast<double>(i) / static_cast<double>(count);
				const double hz = (ratio == 1.0) ? startHz : startHz * std::pow(ratio, through);

				double value = 0.0;
				if (note.wave == Waveform::Noise)
				{
					// A new random level every half cycle, held in between: the
					// pitch sets how coarse the hiss is, as on a sound chip's noise
					// channel (a high pitch is a hiss, a low one a rumble).
					value = held;
				}
				else
				{
					value = tone(note.wave, phase);
				}

				phase += hz / sampleRate;
				if (note.wave == Waveform::Noise && phase >= 0.5)
				{
					held = noise.next();
					phase -= 0.5;
				}
				phase -= std::floor(phase);

				double envelope = envelopeAt(note, static_cast<double>(i) / sampleRate);
				if (fade > 0 && i < fade) { envelope *= static_cast<double>(i) / static_cast<double>(fade); }
				else if (fade > 0 && i >= count - fade) { envelope *= static_cast<double>(count - 1 - i) / static_cast<double>(fade); }

				const double sample = value * envelope * volume;
				if (channels == 1) { mix[at + i] += sample; }
				else
				{
					mix[(at + i) * 2] += sample * panLeft(note.pan);
					mix[(at + i) * 2 + 1] += sample * panRight(note.pan);
				}
			}
			at += count;
		}
		return mix;
		}

		std::vector<std::int16_t> samplesFrom(const std::vector<double>& mix)
		{
			std::vector<std::int16_t> samples;
			samples.reserve(mix.size());
			for (const double value : mix)
			{
				samples.push_back(static_cast<std::int16_t>(std::lround(std::clamp(value, -1.0, 1.0) * 32767.0)));
			}
			return samples;
		}
	}

	std::vector<std::int16_t> synthesize(const SoundDesc& sound, unsigned sampleRate)
	{
		return samplesFrom(mixOf(sound, sampleRate, 1));
	}

	std::vector<std::int16_t> synthesizeStereo(const SoundDesc& sound, unsigned sampleRate)
	{
		return samplesFrom(mixOf(sound, sampleRate, 2));
	}

	std::vector<std::int16_t> samplesOf(const SoundDesc& sound)
	{
		if (sound.path.empty()) { return synthesizeStereo(sound); }

		// Two channels, as recorded (one recorded is on both), each where the pan puts it.
		std::vector<std::int16_t> samples = readSoundFile(sound.path, true);
		const double volume = std::clamp(static_cast<double>(sound.volume), 0.0, 1.0);
		for (std::size_t i = 0; i < samples.size(); ++i)
		{
			const double side = i % 2 == 0 ? panLeft(sound.pan) : panRight(sound.pan);
			samples[i] = static_cast<std::int16_t>(std::lround(samples[i] * volume * side));
		}
		return samples;
	}

	namespace
	{
		std::string exactly(float value)
		{
			char text[32];
			const int written = std::snprintf(text, sizeof text, "%.9g", static_cast<double>(value));
			return std::string(text, static_cast<std::size_t>(written));
		}
	}

	std::string soundKey(const SoundDesc& sound)
	{
		std::string key = exactly(sound.volume);
		if (!sound.path.empty()) { return key + "|file|" + exactly(sound.pan) + "|" + sound.path; }
		for (const SoundNote& note : sound.notes)
		{
			key += note.rest ? "|rest " : "|" + waveformName(note.wave) + " " + exactly(note.startHz) + " " + exactly(note.endHz) + " " + exactly(note.attack) + " " + exactly(note.decay) + " " + exactly(note.sustain) + " " + exactly(note.release) + (note.curved ? " curved " : " ") + exactly(note.pan) + " ";
			key += exactly(note.seconds) + " part " + std::to_string(note.part);
		}
		return key;
	}

	std::ostream& operator<<(std::ostream& o, const SoundDesc& sound)
	{
		o << "sound: name=" << sound.name << (sound.loop ? ", loop" : "") << ", volume=" << sound.volume;
		if (!sound.path.empty()) { return o << ", path=" << sound.path; }
		o << ", notes=";

		for (std::size_t i = 0; i < sound.notes.size(); ++i)
		{
			const SoundNote& note = sound.notes[i];
			o << (i ? ";" : "");
			if (note.part > 0) { o << "part" << note.part << ":"; }

			if (note.rest)
			{
				o << "rest(" << note.seconds << ")";
				continue;
			}

			o << waveformName(note.wave) << "(" << note.startHz;
			if (note.endHz != note.startHz) { o << "->" << note.endHz; }
			o << "Hz, " << note.seconds;
			if (note.attack > 0.0f) { o << ", attack " << note.attack; }
			if (note.decay > 0.0f) { o << ", decay " << note.decay << (note.sustain > 0.0f ? " to " + exactly(note.sustain) : std::string()); }
			if (note.release > 0.0f) { o << ", release " << note.release; }
			if (note.curved) { o << ", curved"; }
			if (note.pan != 0.0f) { o << ", pan " << note.pan; }
			o << ")";
		}

		return o;
	}
}
