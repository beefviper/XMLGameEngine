// decoders.h
// XML Game Engine
// author: beefviper
// date: Dec 21, 2026

#pragma once

#include <cstddef>
#include <cstdint>
#include <vector>

namespace xge
{
	// A recording decoded from its bytes: interleaved samples, how many
	// channels they are in, and their rate. Empty samples: not decoded.
	struct Decoded
	{
		std::vector<std::int16_t> samples;
		unsigned channels{};
		unsigned rate{};
	};

	Decoded decodeMp3(const std::vector<unsigned char>& bytes);
	Decoded decodeOgg(const std::vector<unsigned char>& bytes);
}
