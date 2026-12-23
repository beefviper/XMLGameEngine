// allocations.h
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#pragma once

namespace xge
{
	// How many times this thread has asked for memory (operator new, which
	// allocations.cpp counts for the program it is part of).
	unsigned long long allocationsMade() noexcept;
}
