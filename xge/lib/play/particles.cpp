// particles.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "play/particles.h"

#include <algorithm>
#include <cmath>

namespace xge
{
	namespace
	{
		std::optional<ParticleWay> given;

		constexpr std::size_t kTableWays = 16;
		constexpr float kAllRound = 360.0f;
		// Steps over a box that come back to no place soon, one across and one down.
		constexpr float kStepAcross = 0.618034f;
		constexpr float kStepDown = 0.754878f;

		Vector2f wayOf(float degrees) noexcept
		{
			const float radians = degrees * 3.14159265f / 180.0f;
			return { std::sin(radians), -std::cos(radians) };
		}

		float partOf(float value) noexcept { return value - std::floor(value); }

		// Where one is that left `from` at that velocity, so long ago. Worked
		// out from its start each time, so the length of a step changes nothing.
		Vector2f placeAfter(const ParticleKind& kind, Vector2f from, Vector2f velocity, float age) noexcept
		{
			if (!(kind.drag > 0.0f)) { return from + velocity * age + kind.acceleration * (age * age * 0.5f); }
			const float loss = 0.69314718f / kind.drag;
			const float gone = (1.0f - std::exp(-loss * age)) / loss;
			return from + velocity * gone + kind.acceleration * ((age - gone) / loss);
		}

		// The number a list goes through evenly, a `share` of the way.
		float along(const std::vector<float>& values, float share, float otherwise) noexcept
		{
			if (values.empty()) { return otherwise; }
			const float place = share * static_cast<float>(values.size() - 1);
			const std::size_t at = std::min(static_cast<std::size_t>(place), values.size() - 1);
			const std::size_t next = std::min(at + 1, values.size() - 1);
			return values[at] + (values[next] - values[at]) * (place - static_cast<float>(at));
		}

		ParticleDot looksAt(const ParticleKind& kind, Vector2f middle, float share, Color own) noexcept
		{
			const float usual = kind.pieces > 0 ? static_cast<float>(kind.pieces) : kind.picture ? static_cast<float>(kind.picture->width) : ParticleKind::kUsualSize;
			const std::size_t step = std::min(static_cast<std::size_t>(share * static_cast<float>(kind.colors.size())), kind.colors.empty() ? 0 : kind.colors.size() - 1);
			return { middle, along(kind.sizes, share, usual), kind.colors.empty() ? own : kind.colors[step], std::clamp(along(kind.opacities, share, 1.0f), 0.0f, 1.0f) };
		}

		// The way by the table of number `at`, and its speed: the first
		// sixteen the slowest of `rings`.
		Vector2f tableVelocity(const ParticleKind& kind, float heading, std::size_t at, std::size_t rings) noexcept
		{
			const float turn = static_cast<float>(at % kTableWays);
			const float degrees = kind.spread >= kAllRound ? turn * kAllRound / static_cast<float>(kTableWays)
				: heading - kind.spread * 0.5f + kind.spread * turn / static_cast<float>(kTableWays - 1);
			const float share = static_cast<float>(at / kTableWays % rings + 1) / static_cast<float>(rings);
			return wayOf(degrees) * (kind.speed.low + (kind.speed.high - kind.speed.low) * share);
		}

		Vector2f onWholePixels(Vector2f place) noexcept { return { std::floor(place.x + 0.5f), std::floor(place.y + 0.5f) }; }
	}

	std::optional<ParticleWay> givenParticleWay() noexcept { return given; }
	void giveParticleWay(std::optional<ParticleWay> way) noexcept { given = way; }

	std::size_t Particles::Cloud::count() const noexcept
	{
		std::size_t many = flying.size();
		for (const Ring& ring : rings) { many += ring.count; }
		return many;
	}

	void Particles::begin(std::vector<ParticleKind> itsKinds, ParticleWay way)
	{
		all = std::move(itsKinds);
		by = way;
		startAgain();
	}

	void Particles::startAgain()
	{
		clouds.clear();
		drawn = kSeed;
		given = 0;
	}

	const ParticleKind* Particles::kindNamed(Name name) const noexcept
	{
		const auto found = std::find_if(all.begin(), all.end(), [&](const ParticleKind& kind) { return kind.name == name; });
		return found == all.end() ? nullptr : &*found;
	}

	// A small generator of its own (xorshift).
	std::uint32_t Particles::draw() noexcept
	{
		drawn ^= drawn << 13;
		drawn ^= drawn >> 17;
		drawn ^= drawn << 5;
		return drawn;
	}

	float Particles::between(ParticleKind::Range range) noexcept
	{
		if (!(range.high > range.low)) { return range.low; }
		return range.low + (range.high - range.low) * (static_cast<float>(draw() >> 8) / 16777216.0f);
	}

	Particles::Cloud& Particles::cloudOf(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place)
	{
		const auto found = std::find_if(clouds.begin(), clouds.end(), [&](const Cloud& cloud) { return cloud.kind == &kind && cloud.thing == source.thing && cloud.under == place.under; });
		if (found != clouds.end()) { return *found; }
		Cloud& made = clouds.emplace_back();
		made.kind = &kind;
		made.thing = source.thing;
		made.piece = source.piece;
		made.under = place.under;
		return made;
	}

	std::size_t Particles::countOf(Name kind) const noexcept
	{
		std::size_t many = 0;
		for (const Cloud& cloud : clouds)
		{
			if (cloud.kind->name == kind) { many += cloud.count(); }
		}
		return many;
	}

	void Particles::makeRoom(const ParticleKind& kind, std::size_t coming)
	{
		const std::size_t there = countOf(kind.name);
		if (there + coming <= kind.most) { return; }
		std::size_t over = there + coming - kind.most;
		while (over > 0)
		{
			// Each cloud's first is its oldest.
			Cloud* oldest = nullptr;
			float age = -1.0f;
			for (Cloud& cloud : clouds)
			{
				if (cloud.kind != &kind) { continue; }
				const float first = std::max(cloud.flying.empty() ? -1.0f : cloud.flying.front().age, cloud.rings.empty() ? -1.0f : cloud.rings.front().age);
				if (first > age)
				{
					age = first;
					oldest = &cloud;
				}
			}
			if (!oldest) { return; }
			if (!oldest->rings.empty() && !(oldest->rings.front().age < age))
			{
				Cloud::Ring& ring = oldest->rings.front();
				const std::size_t gone = std::min(over, ring.count);
				ring.count -= gone;
				over -= gone;
				if (ring.count == 0) { oldest->rings.erase(oldest->rings.begin()); }
				continue;
			}
			const auto alike = std::find_if(oldest->flying.begin(), oldest->flying.end(), [&](const Cloud::Flying& each) { return each.age < age; });
			const auto gone = std::min(static_cast<std::ptrdiff_t>(over), alike - oldest->flying.begin());
			oldest->flying.erase(oldest->flying.begin(), oldest->flying.begin() + gone);
			over -= static_cast<std::size_t>(gone);
		}
	}

	void Particles::burst(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place)
	{
		if (pretending || by == ParticleWay::Off) { return; }
		if (kind.pieces > 0) { breakUp(kind, source, place); }
		else if (by == ParticleWay::Table) { throwSome(kind, source, place, static_cast<std::size_t>(kind.count.high + 0.5f)); }
		else { throwSome(kind, source, place, static_cast<std::size_t>(between(kind.count) + 0.5f)); }
	}

	void Particles::give(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place)
	{
		if (pretending || by == ParticleWay::Off) { return; }
		throwSome(kind, source, place, 1);
	}

	void Particles::throwSome(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place, std::size_t count)
	{
		const std::size_t many = std::min(count, kind.most);
		if (many == 0) { return; }
		makeRoom(kind, many);
		Cloud& cloud = cloudOf(kind, source, place);
		const Vector2f middle = source.corner + source.size * 0.5f;
		if (by == ParticleWay::Table)
		{
			cloud.rings.push_back({ place.across ? source.corner : middle, place.across ? source.size : Vector2f{}, source.heading, 0.0f, many == 1 ? given : 0, many });
			given += many;
			return;
		}
		cloud.flying.reserve(cloud.flying.size() + many);
		for (std::size_t each = 0; each < many; ++each)
		{
			const float across = place.across ? between({ 0.0f, 1.0f }) : 0.5f;
			const float down = place.across ? between({ 0.0f, 1.0f }) : 0.5f;
			const float degrees = source.heading + kind.spread * between({ -0.5f, 0.5f });
			const Vector2f velocity = wayOf(degrees) * between(kind.speed);
			cloud.flying.push_back({ source.corner + Vector2f{ source.size.x * across, source.size.y * down }, velocity, between(kind.life), 0.0f, { 255, 255, 255, 255 } });
		}
	}

	// Its picture cut into squares, each of the color in its middle, which go
	// away from the middle of the thing.
	void Particles::breakUp(const ParticleKind& kind, const ParticleSource& source, ParticlePlace place)
	{
		if (!source.picture || source.picture->width <= 0 || source.picture->height <= 0) { return; }
		const Bitmap& picture = *source.picture;
		const auto cut = static_cast<float>(kind.pieces);
		const Vector2f middle = source.corner + source.size * 0.5f;
		std::vector<Cloud::Flying> made;
		for (float top = 0.0f; top < source.size.y; top += cut)
		{
			for (float left = 0.0f; left < source.size.x; left += cut)
			{
				const Vector2f at{ std::min(left + cut * 0.5f, source.size.x - 0.5f), std::min(top + cut * 0.5f, source.size.y - 0.5f) };
				const int x = std::clamp(static_cast<int>(at.x / source.size.x * static_cast<float>(picture.width)), 0, picture.width - 1);
				const int y = std::clamp(static_cast<int>(at.y / source.size.y * static_cast<float>(picture.height)), 0, picture.height - 1);
				if (!picture.solidAt(x, y)) { continue; }
				const std::uint8_t* color = picture.rgba.data() + (static_cast<std::size_t>(y) * static_cast<std::size_t>(picture.width) + static_cast<std::size_t>(x)) * 4;
				Cloud::Flying piece;
				piece.from = source.corner + Vector2f{ left + cut * 0.5f, top + cut * 0.5f };
				piece.own = { color[0], color[1], color[2], 255 };
				const Vector2f away = piece.from - middle;
				const float length = std::sqrt(away.x * away.x + away.y * away.y);
				const Vector2f way = length > 0.0f ? away * (1.0f / length) : Vector2f{ 0.0f, -1.0f };
				if (by == ParticleWay::Table)
				{
					const float turn = std::atan2(way.x, -way.y) / 6.2831853f * static_cast<float>(kTableWays);
					piece.velocity = wayOf(std::round(turn) * kAllRound / static_cast<float>(kTableWays)) * kind.speed.high;
					piece.life = kind.life.high;
				}
				else
				{
					piece.velocity = way * between(kind.speed);
					piece.life = between(kind.life);
				}
				made.push_back(piece);
			}
		}
		if (made.size() > kind.most) { made.resize(kind.most); }
		if (made.empty()) { return; }
		makeRoom(kind, made.size());
		Cloud& cloud = cloudOf(kind, source, place);
		cloud.flying.insert(cloud.flying.end(), made.begin(), made.end());
	}

	void Particles::step(float seconds, const std::function<Fate(ObjectId thing, Name piece)>& fateOf)
	{
		if (clouds.empty()) { return; }
		for (Cloud& cloud : clouds)
		{
			const Fate fate = fateOf(cloud.thing, cloud.piece);
			if (fate == Fate::Waits) { continue; }
			if (fate == Fate::Goes)
			{
				cloud.flying.clear();
				cloud.rings.clear();
				continue;
			}
			for (Cloud::Flying& each : cloud.flying) { each.age += seconds; }
			for (Cloud::Ring& ring : cloud.rings) { ring.age += seconds; }
			std::erase_if(cloud.flying, [](const Cloud::Flying& each) { return each.age >= each.life; });
			std::erase_if(cloud.rings, [&](const Cloud::Ring& ring) { return ring.age >= cloud.kind->life.high; });
		}
		std::erase_if(clouds, [](const Cloud& cloud) { return cloud.flying.empty() && cloud.rings.empty(); });
	}

	ParticleDot Particles::dotOf(const ParticleKind& kind, const Cloud::Flying& each) noexcept
	{
		return looksAt(kind, placeAfter(kind, each.from, each.velocity, each.age), each.life > 0.0f ? each.age / each.life : 1.0f, each.own);
	}

	ParticleDot Particles::dotOf(const ParticleKind& kind, const Cloud::Ring& ring, std::size_t at) noexcept
	{
		const std::size_t number = ring.first + at;
		const auto steps = static_cast<float>(number);
		const Vector2f from = ring.corner + Vector2f{ ring.size.x * partOf(steps * kStepAcross), ring.size.y * partOf(steps * kStepDown) };
		const std::size_t rings = (static_cast<std::size_t>(kind.count.high + 0.5f) + kTableWays - 1) / kTableWays;
		const Vector2f velocity = tableVelocity(kind, ring.heading, number, std::max<std::size_t>(rings, 1));
		return looksAt(kind, onWholePixels(placeAfter(kind, from, velocity, ring.age)), ring.age / kind.life.high, { 255, 255, 255, 255 });
	}
}
