// allocations.h
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#pragma once

#include <string>

namespace xge
{
	// How many times this thread has asked for memory (operator new, which
	// allocations.cpp counts for the program it is part of).
	unsigned long long allocationsMade() noexcept;

	// What sizes this thread has asked for since the last call, the most asked
	// first: "300 of 48 bytes, 20 of 64 bytes".
	std::string allocationsBySize();
}
