// few.h
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#pragma once

#include <array>
#include <cstddef>
#include <vector>

namespace xge
{
	// A list that is nearly always short: the first `Room` are held in it, so
	// making or copying one asks for no memory. A longer one moves to a vector.
	template <typename T, std::size_t Room>
	class Few
	{
	public:
		void push_back(const T& item)
		{
			if (count < Room) { few[count] = item; }
			else
			{
				if (count == Room) { many.assign(few.begin(), few.end()); }
				many.push_back(item);
			}
			++count;
		}

		std::size_t size() const noexcept { return count; }
		bool empty() const noexcept { return count == 0; }

		const T* begin() const noexcept { return count > Room ? many.data() : few.data(); }
		const T* end() const noexcept { return begin() + count; }
		const T& operator[](std::size_t index) const noexcept { return begin()[index]; }
		const T& front() const noexcept { return *begin(); }
		const T& back() const noexcept { return begin()[count - 1]; }

	private:
		std::array<T, Room> few{};
		std::vector<T> many;
		std::size_t count{};
	};
}
