// work.h
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#pragma once

#include <array>
#include <cstddef>
#include <functional>
#include <ostream>

namespace xge
{
	// The stages of a frame that are timed, in the order a frame comes to
	// them, and what is left between them.
	enum class Stage
	{
		Keys, Computer, Animations, Timers, Paths, Mazes, Ground, Pulls, Moves, Touches, Carried, Particles, Pictures, Conditions, Drawing, Rest
	};
	inline constexpr std::size_t kStages = 16;

	// What a frame does that is counted.
	enum class Deed
	{
		Pairs,       // two that could touch, one of them moving or not
		Looks,       // two compared for being near, with a grid or a sorted list
		Tests,       // looks at whether, or when, two touch
		Pixels,      // pixels compared
		Steps,       // small steps, in stepped physics
		Touches,     // two that met, or one and an edge, and their rules asked
		Sights,      // looks at what is in the way of a sight or a light
		Tiles,       // tiles of a maze looked at to find a way
		Boards,      // boards looked at by a computer looking ahead at a board game
		Commands,    // verbs run
		Conditions,  // conditions looked at
		Drawn        // pixels drawn by the engine itself (<screen>)
	};
	inline constexpr std::size_t kDeeds = 12;

	// As a person reads them.
	const char* nameOf(Stage stage) noexcept;
	const char* nameOf(Deed deed) noexcept;

	// What the frames of a game took and did (Engine::measure): each stage's
	// time and how often it asked for memory, and how many of each deed. A
	// stage begun inside another is its own, not the other's, so together
	// they are the whole frame; but a computer player's stage keeps all that
	// it tries out, and the deeds of its tries are not counted.
	class Work
	{
	public:
		using Asked = unsigned long long (*)() noexcept;

		// `asked` counts the times this thread has asked for memory, for a
		// program that knows.
		explicit Work(Asked asked = nullptr) noexcept : askedSoFar(asked) {}

		struct Frame
		{
			std::array<double, kStages> milliseconds{};
			std::array<unsigned long long, kStages> asks{};
			std::array<unsigned long long, kDeeds> deeds{};
		};

		// Told of each frame as it ends, when set.
		std::function<void(const Frame&)> each;

		// The first frame, which makes what the others use again, is left out.
		void endFrame();
		void add(const Work& other);

		unsigned long frames() const noexcept { return counted; }
		// A table for a person, of a frame's mean and of the most in one.
		void write(std::ostream& out) const;

		// The names of a Frame's numbers with a comma between, and its numbers.
		static void writeNames(std::ostream& out);
		static void writeNumbers(std::ostream& out, const Frame& frame);

	private:
		friend class Measuring;
		friend class Timed;
		friend void countWork(Deed, std::size_t) noexcept;

		// The stage goes from what it was to `next`.
		void look(Stage next) noexcept;

		Asked askedSoFar;
		Frame now;
		Frame total;
		Frame most;
		double longestMilliseconds{ 0.0 };
		unsigned long longest{ 0 };     // the frame that took them
		unsigned long long mostAsks{ 0 };
		unsigned long played{ 0 };
		unsigned long counted{ 0 };
	};

	// While it lives, what this thread does is `work`'s (nothing is measured
	// when there is none), from the stage `first`.
	class Measuring
	{
	public:
		Measuring(Work* work, Stage first) noexcept;
		~Measuring();
		Measuring(const Measuring&) = delete;
		Measuring& operator=(const Measuring&) = delete;

	private:
		Work* before;
		Stage stageBefore;
	};

	// While it lives, the time is this stage's.
	class Timed
	{
	public:
		explicit Timed(Stage stage) noexcept;
		~Timed();
		Timed(const Timed&) = delete;
		Timed& operator=(const Timed&) = delete;

	private:
		bool switched;
		Stage before{ Stage::Rest };
	};

	// Counted, when this thread is being measured.
	void countWork(Deed deed, std::size_t times = 1) noexcept;
}
