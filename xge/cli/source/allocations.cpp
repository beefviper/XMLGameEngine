// allocations.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// The program's operator new and delete, as the standard ones but counting:
// the array and nothrow ones go through these.

#include "allocations.h"

#include <cstddef>
#include <cstdlib>
#include <memory>
#include <new>

namespace
{
	thread_local unsigned long long made = 0;

	// Visual C++'s Debug library gives every vector, string, map and set, an
	// empty one too, a small record to check its iterators with. That is the
	// library's own, not the program's, and a Release build has none.
	constexpr bool isLibraryCheck([[maybe_unused]] std::size_t size)
	{
#if defined(_ITERATOR_DEBUG_LEVEL) && _ITERATOR_DEBUG_LEVEL > 0
		return size == sizeof(std::_Container_proxy);
#else
		return false;
#endif
	}
}

unsigned long long xge::allocationsMade() noexcept
{
	return made;
}

void* operator new(std::size_t size)
{
	if (!isLibraryCheck(size)) { ++made; }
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
