// workers.cpp
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#include "engine/workers.h"

#include <algorithm>
#include <utility>

namespace xge
{
	Workers::Workers(std::size_t count)
	{
		threads.reserve(std::max<std::size_t>(count, 1));
		for (std::size_t worker = 0; worker < std::max<std::size_t>(count, 1); ++worker)
		{
			threads.emplace_back([this, worker] { work(worker); });
		}
	}

	Workers::~Workers()
	{
		{
			const std::lock_guard<std::mutex> hold(lock);
			stopping = true;
		}
		wake.notify_all();
		for (std::thread& thread : threads) { thread.join(); }
	}

	std::size_t Workers::forThisMachine() noexcept
	{
		const unsigned int cores = std::thread::hardware_concurrency();
		return cores > 2 ? cores - 1 : 1;
	}

	void Workers::run(std::size_t count, const Job& each)
	{
		if (count == 0) { return; }
		std::unique_lock<std::mutex> hold(lock);
		job = &each;
		items = count;
		next = 0;
		busy = threads.size();
		failed = nullptr;
		++batch;
		wake.notify_all();
		finished.wait(hold, [this] { return busy == 0; });
		job = nullptr;
		if (failed) { std::rethrow_exception(std::exchange(failed, nullptr)); }
	}

	void Workers::work(std::size_t worker)
	{
		unsigned long done = 0;
		for (;;)
		{
			const Job* doing = nullptr;
			std::size_t count = 0;
			{
				std::unique_lock<std::mutex> hold(lock);
				wake.wait(hold, [&] { return stopping || batch != done; });
				if (stopping) { return; }
				done = batch;
				doing = job;
				count = items;
			}
			for (std::size_t item = next++; item < count; item = next++)
			{
				try { (*doing)(worker, item); }
				catch (...)
				{
					const std::lock_guard<std::mutex> hold(lock);
					if (!failed) { failed = std::current_exception(); }
				}
			}
			{
				const std::lock_guard<std::mutex> hold(lock);
				if (--busy == 0) { finished.notify_one(); }
			}
		}
	}
}
