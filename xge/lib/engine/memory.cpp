// memory.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#include "engine/memory.h"

#if defined(_WIN32)
#ifndef NOMINMAX
#define NOMINMAX
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <psapi.h>
#elif defined(__linux__)
#include <cstdio>
#include <unistd.h>
#endif

namespace xge
{
	std::size_t memoryInUse() noexcept
	{
#if defined(_WIN32)
		PROCESS_MEMORY_COUNTERS counters{};
		// The name kernel32 has it by, so psapi.lib is not needed.
		if (!K32GetProcessMemoryInfo(GetCurrentProcess(), &counters, sizeof counters)) { return 0; }
		return counters.WorkingSetSize;
#elif defined(__linux__)
		std::FILE* const file = std::fopen("/proc/self/statm", "r");
		if (!file) { return 0; }
		unsigned long all = 0;
		unsigned long resident = 0;
		const int read = std::fscanf(file, "%lu %lu", &all, &resident);
		std::fclose(file);
		const long page = sysconf(_SC_PAGESIZE);
		return read == 2 && page > 0 ? static_cast<std::size_t>(resident) * static_cast<std::size_t>(page) : 0;
#else
		return 0;
#endif
	}
}
