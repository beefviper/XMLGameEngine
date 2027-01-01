// own.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "play/solver.h"

#include <cstddef>
#include <cstdint>
#include <vector>

namespace xge
{
	// Our own solver. All touches and ties of a moment are worked out together:
	// each in turn pushes its two until neither goes into the other. Three ways:
	//   steps   many short steps a second, each gone over twice; what overlaps a
	//           little is pushed out softly, so a pile does not shake
	//   rounds  one step a frame or so, gone over many times, firmly
	//   places  many short steps, each moving the two apart instead of changing
	//           their speeds, which are then how far each went
	class OwnSolver final : public Solver
	{
	public:
		// How many steps a second at least, of one length in a frame.
		static constexpr double kSmallSteps = 480.0;
		static constexpr double kBigSteps = 60.0;
		// How often everything is gone over in one: firmly, and by places.
		static constexpr int kRounds = 20;
		static constexpr int kSweeps = 5;

		explicit OwnSolver(const BodyWay& way = {}) noexcept
			: method(way.method), rate(way.rate > 0.0 ? way.rate : way.method == BodyMethod::Rounds ? kBigSteps : kSmallSteps) {}

		void play(std::vector<Solid>& solids, std::vector<Bond>& bonds, double seconds) override;
		const std::vector<Strike>& strikes() const noexcept override { return struck; }
		bool stands(std::uint64_t id) const noexcept override;
		void forget() noexcept override;

	private:
		struct Point
		{
			int corner{ -1 };      // which corners met, to know it again
			Spot onFirst;          // from each one's centre, unturned
			Spot onSecond;
			double push{};         // given across the touch, and along it
			double rub{};
			double closing{};      // how fast the two closed as the step began
			bool fresh{ false };
		};
		struct Touching
		{
			std::uint64_t firstId{};
			std::uint64_t secondId{};
			std::size_t first{};
			std::size_t second{};
			Spot normal;           // out of the first toward the second
			double friction{};
			double bounce{};
			double settles{};      // closing slower than this it does not bounce
			int points{};
			Point point[2];
			bool touched{ false };
			bool before{ false };  // they touched in the last frame too
		};
		struct Cover
		{
			double left{}, top{}, right{}, bottom{};
		};

		void wakeDisturbed(std::vector<Solid>& solids, const std::vector<Bond>& bonds);
		void wake(std::vector<Solid>& solids, std::uint64_t heap);
		void findTouches(std::vector<Solid>& solids, const std::vector<Bond>& bonds);
		void startAgain(std::vector<Solid>& solids, std::vector<Bond>& bonds);
		enum class Pass
		{
			Soft,      // what is out of its place is brought back softly
			Firm,      // a share of it, at once
			Undo       // the speed that gave is taken off again
		};
		void hold(std::vector<Solid>& solids, std::vector<Bond>& bonds, double step, Pass pass);
		void springs(std::vector<Solid>& solids, std::vector<Bond>& bonds, double step);
		void putRight(std::vector<Solid>& solids, std::vector<Bond>& bonds, double step);
		void face(const std::vector<Solid>& solids);
		void keepTogether(std::vector<Solid>& solids);
		void bounceOff(std::vector<Solid>& solids);
		void sleep(std::vector<Solid>& solids, const std::vector<Bond>& bonds, double seconds);
		std::size_t indexOf(std::uint64_t id) const noexcept;

		static bool touch(const Solid& first, const Solid& second, Touching& into);

		static constexpr std::size_t kNone = static_cast<std::size_t>(-1);

		struct Known
		{
			std::uint64_t id{};
			std::size_t index{};
		};
		struct Stood
		{
			std::uint64_t id{};
			Spot at;
			double angle{};
		};
		BodyMethod method;
		double rate;
		std::vector<Known> known;            // by id
		std::vector<Stood> stood;            // what nothing moves, as the last frame left it
		std::vector<Touching> touches;       // by the two ids
		std::vector<Touching> earlier;
		std::vector<std::size_t> across;     // the solids by their left sides
		std::vector<Cover> covers;
		std::vector<Spot> facing;            // the cosine and the sine of each one's angle
		std::vector<Stood> stepped;          // where each was as the step began
		std::vector<std::size_t> heapOf;
		std::vector<Strike> struck;
		std::vector<std::uint64_t> standing;
		std::uint64_t heaps{ 0 };
		double lastStep{};
		bool backward{ false };
	};
}
