// workers.h
// XML Game Engine
// author: beefviper
// date: Dec 18, 2026

#pragma once

#include <atomic>
#include <condition_variable>
#include <cstddef>
#include <exception>
#include <functional>
#include <mutex>
#include <thread>
#include <vector>

namespace xge
{
	// Threads kept for as long as they are wanted, each given work in
	// batches: a computer's tries of a round (engine/ahead.cpp), each on its
	// own copy of the game. Made once; each batch only wakes them.
	class Workers
	{
	public:
		// The worker numbered `worker` (from 0, so it can use its own copy
		// of anything) doing item `item` of a batch.
		using Job = std::function<void(std::size_t worker, std::size_t item)>;

		explicit Workers(std::size_t count);
		~Workers();
		Workers(const Workers&) = delete;
		Workers& operator=(const Workers&) = delete;

		std::size_t size() const noexcept { return threads.size(); }

		// Does job for each item below `items`, each worker taking the next
		// item left as it finishes one; returns once all are done, giving
		// back the first thing a job threw.
		void run(std::size_t items, const Job& job);

		// One fewer than this machine's cores, leaving one for everything
		// else, and at least one.
		static std::size_t forThisMachine() noexcept;

	private:
		void work(std::size_t worker);

		std::mutex lock;
		std::condition_variable wake;
		std::condition_variable finished;
		const Job* job{ nullptr };
		std::size_t items{ 0 };
		std::atomic<std::size_t> next{ 0 };
		std::size_t busy{ 0 };
		unsigned long batch{ 0 };
		bool stopping{ false };
		std::exception_ptr failed;
		std::vector<std::thread> threads;
	};
}
