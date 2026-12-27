// addresses.h
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026
//
// What comes and goes in a played program is known by its address, so no address
// may be another thing's before its names are looked over: all that is deleted
// is kept until giveBack(), which frees it. Taken in once, beside main().

#pragma once

#include <algorithm>
#include <cstddef>
#include <cstdlib>
#include <new>

namespace addresses
{
	struct Deleted { Deleted* next; };
	inline Deleted* deleted = nullptr;

	inline void giveBack() noexcept
	{
		while (deleted)
		{
			Deleted* const next = deleted->next;
			std::free(deleted);
			deleted = next;
		}
	}
}

void* operator new(std::size_t size)
{
	if (void* const memory = std::malloc(std::max(size, sizeof(addresses::Deleted)))) { return memory; }
	throw std::bad_alloc();
}

void operator delete(void* memory) noexcept
{
	if (memory) { addresses::deleted = ::new (memory) addresses::Deleted{ addresses::deleted }; }
}

void operator delete(void* memory, std::size_t) noexcept { ::operator delete(memory); }
