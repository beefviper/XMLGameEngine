// memory.h
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#pragma once

#include <cstddef>

namespace xge
{
	// The bytes of memory the program holds now, every library's included;
	// 0 where the system is not one it can ask (Windows and Linux).
	std::size_t memoryInUse() noexcept;
}
