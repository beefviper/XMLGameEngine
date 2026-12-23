// allocations.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// The program's operator new and delete, as the standard ones but counting:
// the array and nothrow ones go through these.

#include "allocations.h"

#include <algorithm>
#include <array>
#include <cstddef>
#include <cstdlib>
#include <memory>
#include <new>
#include <string>
#include <utility>
#include <vector>

namespace
{
	thread_local unsigned long long made = 0;

	// How many of each size, those past the last counted in it.
	constexpr std::size_t kSizes = 4096;
	thread_local std::array<unsigned long long, kSizes + 1> ofSize{};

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

std::string xge::allocationsBySize()
{
	const std::array<unsigned long long, kSizes + 1> asked = std::exchange(ofSize, {});
	std::vector<std::size_t> sizes;
	for (std::size_t size = 0; size < asked.size(); ++size)
	{
		if (asked[size] > 0) { sizes.push_back(size); }
	}
	std::sort(sizes.begin(), sizes.end(), [&](std::size_t a, std::size_t b) { return asked[a] > asked[b]; });
	std::string text;
	for (const std::size_t size : sizes)
	{
		text += (text.empty() ? "" : ", ") + std::to_string(asked[size]) + " of " + std::to_string(size) + (size == kSizes ? " bytes or more" : " bytes");
	}
	return text;
}

void* operator new(std::size_t size)
{
	if (!isLibraryCheck(size))
	{
		++made;
		++ofSize[std::min(size, kSizes)];
	}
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
