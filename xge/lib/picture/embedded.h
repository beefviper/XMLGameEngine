// embedded.h
// XML Game Engine
// author: beefviper
// date: Dec 26, 2026

#pragma once

#include <cstddef>

// The files in picture/fonts/ as bytes in the program. The arrays are written
// by the build (scripts/cmake/embed.cmake); picture/font.h gives them out.
namespace xge::embedded
{
	extern const unsigned char smooth[];
	extern const std::size_t smoothSize;
	extern const unsigned char pixel[];
	extern const std::size_t pixelSize;
	extern const unsigned char pixelLicence[];
	extern const std::size_t pixelLicenceSize;
}
