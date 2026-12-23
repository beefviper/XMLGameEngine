// allocations.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// The program's operator new and delete, as the standard ones but counting:
// the array and nothrow ones go through these.

#include "allocations.h"

#include <cstddef>
#include <cstdlib>
#include <new>

namespace
{
	thread_local unsigned long long made = 0;
}

unsigned long long xge::allocationsMade() noexcept
{
	return made;
}

void* operator new(std::size_t size)
{
	++made;
	for (;;)
	{
		if (void* const memory = std::malloc(size > 0 ? size : 1)) { return memory; }
		const std::new_handler handler = std::get_new_handler();
		if (!handler) { throw std::bad_alloc(); }
		handler();
	}
}

void operator delete(void* memory) noexcept
{
	std::free(memory);
}

void operator delete(void* memory, std::size_t) noexcept
{
	std::free(memory);
}
