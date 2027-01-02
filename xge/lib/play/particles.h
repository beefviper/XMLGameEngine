// particles.h
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#pragma once

#include "game/name.h"
#include "game/store.h"
#include "game/types.h"
#include "picture/bitmap.h"
#include "picture/color.h"

#include <cmath>
#include <cstddef>
#include <cstdint>
#include <functional>
#include <optional>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	// Sparks, smoke and rain: what touches nothing and means nothing to the
	// rules, by the hundred. No objects, and nothing of the game reads them;
	// their random numbers are their own, so a game goes the same without.

	// How a game's <particles> fly.
	enum class ParticleWay
	{
		Free,    // each its own way, speed and life
		Table,   // by turns in the ways of a small table, a burst of one age
		Off      // none are made (only asked for, never written in a game)
	};

	inline constexpr std::pair<std::string_view, ParticleWay> kParticleNames[]{ { "free", ParticleWay::Free }, { "table", ParticleWay::Table } };
	inline constexpr std::pair<std::string_view, ParticleWay> kParticleChoices[]{ { "free", ParticleWay::Free }, { "table", ParticleWay::Table }, { "off", ParticleWay::Off } };

	// The way every game goes from now on, in place of what it says.
	std::optional<ParticleWay> givenParticleWay() noexcept;
	void giveParticleWay(std::optional<ParticleWay> way) noexcept;

	// A <particle>, its numbers worked out.
	struct ParticleKind
	{
		// Each particle's own number between the two.
		struct Range
		{
			float low{};
			float high{};
		};

		static constexpr float kUsualSize = 3.0f;
		static constexpr int kUsualMost = 500;

		Name name;
		Name objClass;
		Range count{ 1.0f, 1.0f };
		Range life{ 1.0f, 1.0f };
		Range speed;
		float spread{ 360.0f };
		Vector2f acceleration;
		float drag{};                     // its half-life in seconds; 0: none
		std::vector<Color> colors;        // in turn, each as long as the others
		std::vector<float> sizes;         // gone through evenly, as is opacity
		std::vector<float> opacities;
		PictureId picture;                // none: a square
		int pieces{ 0 };                  // above 0: squares so large cut from what bursts
		std::size_t most{ kUsualMost };
	};

	// What particles come from: a thing's box, the way it faces, and its
	// picture where they are pieces of it.
	struct ParticleSource
	{
		ObjectId thing;
		Name piece;                       // what it is a copy of; none when it is none
		Vector2f corner;
		Vector2f size;
		float heading{};                  // degrees clockwise from up
		const Bitmap* picture{ nullptr };
	};

	// Where they start, and whether they are drawn under what they came from.
	struct ParticlePlace
	{
		bool across{ false };
		bool under{ false };
	};

	// One as it is now.
	struct ParticleDot
	{
		Vector2f middle;
		float size{};
		Color color;
		float opacity{ 1.0f };
	};

	class Particles
	{
	public:
		void begin(std::vector<ParticleKind> itsKinds, ParticleWay way);
		// A new game: none, and the same random numbers again.
		void startAgain();
		// A change of scene: none of those there were.
		void clear() noexcept { clouds.clear(); }

		const ParticleKind* kindNamed(Name name) const noexcept;
		const std::vector<ParticleKind>& kinds() const noexcept { return all; }

		void burst(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place);
		// One of a <stream>.
		void give(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place);

		// What is to become of those of a thing (or of its piece, once it is gone).
		enum class Fate { Moves, Waits, Goes };
		void step(float seconds, const std::function<Fate(ObjectId thing, Name piece)>& fateOf);

		// Nothing is made while a computer tries out a move.
		void pretend(bool trying) noexcept { pretending = trying; }

		bool empty() const noexcept { return clouds.empty(); }
		std::size_t countOf(Name kind) const noexcept;

		// Those of one kind from one thing.
		struct Cloud
		{
			const ParticleKind* kind;
			ObjectId thing;
			Name piece;
			bool under{ false };

			struct Flying
			{
				Vector2f from;
				Vector2f velocity;
				float life{};
				float age{};
				Color own;                // of a piece
			};
			std::vector<Flying> flying;

			// A burst by the table: where each is follows from its number.
			struct Ring
			{
				Vector2f corner;          // of where they start, and how large that is
				Vector2f size;
				float heading{};
				float age{};
				std::size_t first{};
				std::size_t count{};
			};
			std::vector<Ring> rings;

			std::size_t count() const noexcept;
		};
		const std::vector<Cloud>& shown() const noexcept { return clouds; }

		template <typename Use>
		static void eachOf(const Cloud& cloud, Use use)
		{
			for (const Cloud::Flying& each : cloud.flying) { use(dotOf(*cloud.kind, each)); }
			for (const Cloud::Ring& ring : cloud.rings)
			{
				for (std::size_t at = 0; at < ring.count; ++at) { use(dotOf(*cloud.kind, ring, at)); }
			}
		}

	private:
		static ParticleDot dotOf(const ParticleKind& kind, const Cloud::Flying& each) noexcept;
		static ParticleDot dotOf(const ParticleKind& kind, const Cloud::Ring& ring, std::size_t at) noexcept;
		Cloud& cloudOf(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place);
		// The oldest of the kind go, so that `coming` more are no more than its most.
		void makeRoom(const ParticleKind& kind, std::size_t coming);
		void throwSome(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place, std::size_t count);
		void breakUp(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place);
		float between(ParticleKind::Range range) noexcept;
		std::uint32_t draw() noexcept;

		static constexpr std::uint32_t kSeed = 2463534242u;

		std::vector<ParticleKind> all;
		std::vector<Cloud> clouds;
		ParticleWay by{ ParticleWay::Free };
		std::uint32_t drawn{ kSeed };
		std::size_t given{ 0 };           // by the table, so far
		bool pretending{ false };
	};
}
