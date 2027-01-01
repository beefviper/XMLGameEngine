// moves.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/moves.h"

#include "engine/work.h"
#include "play/verbs.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <vector>

namespace xge
{
	namespace
	{
		constexpr std::size_t kNoPair = static_cast<std::size_t>(-1);
		constexpr std::size_t kNoBlock = static_cast<std::size_t>(-1);

		Box bothOf(const Box& one, const Box& other)
		{
			const Vector2f from{ std::min(one.left(), other.left()), std::min(one.top(), other.top()) };
			return { from, Vector2f{ std::max(one.right(), other.right()), std::max(one.bottom(), other.bottom()) } - from };
		}
	}

	bool isMoving(const Object& object) noexcept
	{
		const Vector2f motion = motionOf(object, 1.0f);
		return motion.x != 0 || motion.y != 0 || object.turning.spin != 0 || object.position != object.before.position
			|| object.animation.shareBefore > 0.0f || object.rodeBefore || object.ground.flows
			|| !(object.shown() == object.shownBefore)
			|| (object.collisionsOn && !object.before.collisionsOn) || (object.isVisible && !object.before.isVisible);
	}

	bool canTouch(const Object& a, const Object& b) noexcept
	{
		if (!a.collisionsOn || !b.collisionsOn) { return false; }
		if (a.isAirborne() || b.isAirborne()) { return false; }
		if ((a.isBody && b.isBody) || a.isTie || b.isTie) { return false; }
		return a.kind->collisionData.lockstep == 0 || a.kind->collisionData.lockstep != b.kind->collisionData.lockstep;
	}

	bool sweptAtEdges(const Object& object) noexcept
	{
		return !object.animation.frames.shows().stepped && !object.onCells && !ripples(object);
	}

	FrameMoves::FrameMoves(std::vector<Object>& objects, const WindowDesc& windowDesc, FrameRules& frameRules, float seconds)
		: all(objects), window(windowDesc), rules(frameRules), t(seconds), lists(frameRules.moveLists()), finds(frameRules.nearWay().method != NearWay::Method::Pairs)
	{
		const std::size_t count = objects.size();
		playing.assign(count, 0);
		origin.resize(count);
		since.assign(count, 0.0f);
		turnFrom.assign(count, 0.0f);
		originDegrees.resize(count);
		reach.resize(count);
		fresh.assign(count, 0);
		before.resize(count);

		// Whether each is in play, asked once and again only after a
		// reaction (which may hide something, or change the state): asking
		// for every pair, every time the frame is swept on, was most of a
		// busy frame.
		for (std::size_t i = 0; i < all.size(); ++i)
		{
			playing[i] = rules.inPlay(all[i]) ? 1 : 0;
		}
		findBlocks();

		// Where each object is worked out from where it last was set (the start
		// of the frame, or the moment a reaction changed it) and how much of the
		// frame it has been going since, not by adding up the pieces: so an
		// object no reaction touched ends the frame exactly one whole step on,
		// however many reactions the others had.
		// One that turns this frame (a swing: its spin) goes back to the
		// way it faced at the start, and turns through the frame as it
		// moves: at any moment of it, it faces turnFrom plus that share of
		// its spin, about its pivot, which stays put (or goes with it).
		for (std::size_t i = 0; i < all.size(); ++i)
		{
			if (spinning(i))
			{
				turnFrom[i] = std::fmod(all[i].heading - all[i].turning.spin + 720.0f, 360.0f);
				all[i].heading = turnFrom[i];
				all[i].showHeading();
			}
			origin[i] = all[i].position;
			originDegrees[i] = all[i].pivotDegrees;
		}
	}

	void FrameMoves::findBlocks()
	{
		lists.blockOf.assign(all.size(), kNoBlock);
		for (MoveLists::Block& block : lists.blocks)
		{
			block.members.clear();
			block.known = false;
		}
		for (std::size_t i = 0; i < all.size(); ++i)
		{
			const CollisionData& collisions = all[i].kind->collisionData;
			if (collisions.march != March::Block) { continue; }
			auto block = std::find_if(lists.blocks.begin(), lists.blocks.end(), [&](const MoveLists::Block& each) { return each.lockstep == collisions.lockstep; });
			if (block == lists.blocks.end())
			{
				block = lists.blocks.emplace(block);
				block->lockstep = collisions.lockstep;
			}
			block->members.push_back(i);
			lists.blockOf[i] = static_cast<std::size_t>(block - lists.blocks.begin());
		}
	}

	const std::vector<MovePair>& FrameMoves::pairs(SweepLists& sweep)
	{
		lists.pairs.clear();
		if (finds) { addNearPairs(); }
		else { addEveryPair(); }
		addEdgePairs();
		countWork(Deed::Pairs, lists.pairs.size());
		if (finds) { sweep.beginLinked(lists.pairs.size()); }
		else { sweep.begin(lists.pairs, things()); }
		return lists.pairs;
	}

	void FrameMoves::addEveryPair()
	{
		const std::vector<std::vector<std::size_t>>& partners = rules.partners(all);
		const std::vector<std::vector<char>>& byPicture = rules.partnersByPicture();
		for (std::size_t i = 0; i < all.size(); ++i)
		{
			if (!playing[i])
			{
				continue;
			}

			for (std::size_t k = 0; k < partners[i].size(); ++k)
			{
				const std::size_t j = partners[i][k];
				if (playing[j] && canTouch(all[i], all[j]))
				{
					lists.pairs.push_back({ &all[i], &all[j], i, j, byPicture[i][k] != 0 });
				}
			}
		}
	}

	void FrameMoves::addNearPairs()
	{
		lists.touchable.resize(all.size());
		lists.stirs.assign(all.size() + lists.blocks.size(), Nearby::kNot);
		lists.covers.resize(lists.stirs.size());
		lists.lastPair.assign(all.size(), kNoPair);
		lists.earlier.clear();
		lists.paired.resize(all.size(), 0);
		const bool tiled = rules.nearWay().method == NearWay::Method::Tiles;
		for (std::size_t i = 0; i < all.size(); ++i)
		{
			lists.touchable[i] = playing[i] && all[i].collisionsOn && !all[i].isAirborne() ? 1 : 0;
			if (lists.touchable[i]) { cover(i, reachOf(i, motion(i)), !tiled || isMoving(all[i]) ? Nearby::kMoves : Nearby::kStands); }
		}
		lists.nearby.begin(rules.nearWay(), lists.covers, lists.stirs, windowSize());
		std::size_t looks = 0;
		lists.nearby.everyPair([&](std::size_t i, std::size_t j)
		{
			++looks;
			if (i < all.size() && j < all.size())
			{
				if (boxesMeet(reach[i], reach[j])) { addNear(std::min(i, j), std::max(i, j)); }
				return;
			}
			if (!boxesMeet(lists.covers[i], lists.covers[j])) { return; }
			eachIn(i, [&](std::size_t one)
			{
				if (!boxesMeet(reach[one], lists.covers[j])) { return; }
				eachIn(j, [&](std::size_t other)
				{
					++looks;
					if (boxesMeet(reach[one], reach[other])) { addNear(std::min(one, other), std::max(one, other)); }
				});
			});
		});
		countWork(Deed::Looks, looks);
		std::sort(lists.pairs.begin(), lists.pairs.end(), [](const MovePair& one, const MovePair& other) { return one.i != other.i ? one.i < other.i : one.j < other.j; });
		for (std::size_t p = 0; p < lists.pairs.size(); ++p) { link(p); }
	}

	void FrameMoves::addEdgePairs()
	{
		for (std::size_t i = 0; i < all.size(); ++i)
		{
			if (!playing[i] || !sweptAtEdges(all[i])) { continue; }
			for (const Edge edge : { Edge::Top, Edge::Bottom, Edge::Left, Edge::Right })
			{
				if (!all[i].kind->collisionData.edges[edgeIndex(edge)].commands.empty())
				{
					lists.pairs.push_back({ &all[i], nullptr, i, all.size() + edgeIndex(edge), false, edge });
					if (finds) { link(lists.pairs.size() - 1); }
				}
			}
		}
	}

	void FrameMoves::addNear(std::size_t i, std::size_t j)
	{
		if (!canTouch(all[i], all[j])) { return; }
		const FrameRules::Answer answer = rules.answerFor(all, i, j);
		if (answer == FrameRules::Answer::None) { return; }
		lists.pairs.push_back({ &all[i], &all[j], i, j, answer == FrameRules::Answer::ByPicture });
	}

	void FrameMoves::link(std::size_t p)
	{
		const MovePair& pair = lists.pairs[p];
		lists.earlier.push_back({ lists.lastPair[pair.i], pair.second ? lists.lastPair[pair.j] : kNoPair });
		lists.lastPair[pair.i] = p;
		if (pair.second) { lists.lastPair[pair.j] = p; }
	}

	void FrameMoves::wake(SweepLists& sweep, float left)
	{
		if (!finds)
		{
			sweep.wake();
			return;
		}
		sweep.woken.clear();
		for (const std::size_t i : sweep.changed)
		{
			if (!lists.touchable[i] || !playing[i]) { continue; }
			lists.nearby.moved(cover(i, reachOf(i, motion(i) * left), Nearby::kMoves));
		}
		std::size_t looks = 0;
		for (const std::size_t i : sweep.changed)
		{
			++lists.lookups;
			for (std::size_t p = lists.lastPair[i]; p != kNoPair; p = lists.pairs[p].i == i ? lists.earlier[p].ofFirst : lists.earlier[p].ofSecond)
			{
				const MovePair& pair = lists.pairs[p];
				if (pair.second) { lists.paired[pair.i == i ? pair.j : pair.i] = lists.lookups; }
				if (sweep.asleep[p])
				{
					sweep.asleep[p] = 0;
					sweep.woken.push_back(p);
				}
			}
			if (!lists.touchable[i] || !playing[i]) { continue; }
			const auto lookAt = [&](std::size_t j)
			{
				++looks;
				if (lists.paired[j] == lists.lookups || !boxesMeet(reach[i], reach[j])) { return; }
				const std::size_t had = lists.pairs.size();
				addNear(std::min(i, j), std::max(i, j));
				if (lists.pairs.size() == had) { return; }
				link(had);
				sweep.asleep.push_back(0);
				sweep.woken.push_back(had);
			};
			const std::size_t inBlock = lists.blockOf[i];
			lists.nearby.around(inBlock == kNoBlock ? i : all.size() + inBlock, [&](std::size_t near) { eachIn(near, lookAt); });
		}
		countWork(Deed::Looks, looks);
		sweep.rouse([&](std::size_t one, std::size_t other) { return comesBefore(one, other); });
	}

	void FrameMoves::advance(std::size_t i, float total)
	{
		if (!playing[i]) { return; }
		const Vector2f whole = motion(i);
		all[i].position = whole == Vector2f{} ? origin[i] : origin[i] + whole * (total - since[i]);
		if (spinning(i))
		{
			all[i].pivotDegrees = originDegrees[i];
			all[i].heading = facingAt(i, total);
			all[i].showHeading();
		}
	}

	void FrameMoves::advanceTo(float total)
	{
		played = total;
		for (std::size_t i = 0; i < all.size(); ++i) { advance(i, total); }
	}

	bool FrameMoves::canMeet(const MovePair& pair) const
	{
		if (!playing[pair.i]) { return false; }
		if (!pair.second) { return pair.first->collisionsOn && isMoving(*pair.first); }
		return playing[pair.j] && canTouch(*pair.first, *pair.second) && (isMoving(*pair.first) || isMoving(*pair.second));
	}

	Vector2f FrameMoves::motion(std::size_t i) const
	{
		const Object& object = all[i];
		if (lists.blockOf[i] == kNoBlock) { return sweptMotion(object, t); }
		MoveLists::Block& block = lists.blocks[lists.blockOf[i]];
		const float share = object.animation.frames.shows().stepped ? object.animation.share : -1.0f;
		if (!block.known || block.velocity != object.velocity || block.riding != object.riding || block.gained != object.motion.gained || block.share != share)
		{
			block.known = true;
			block.velocity = object.velocity;
			block.riding = object.riding;
			block.gained = object.motion.gained;
			block.share = share;
			block.motion = sweptMotion(object, t);
		}
		return block.motion;
	}

	std::size_t FrameMoves::cover(std::size_t i, const Box& box, char stirring)
	{
		if (lists.blockOf[i] == kNoBlock)
		{
			lists.covers[i] = box;
			lists.stirs[i] = stirring;
			return i;
		}
		const std::size_t block = all.size() + lists.blockOf[i];
		lists.covers[block] = lists.stirs[block] == Nearby::kNot ? box : bothOf(lists.covers[block], box);
		lists.stirs[block] = std::max(lists.stirs[block], stirring);
		return block;
	}

	float FrameMoves::facingAt(std::size_t i, float total) const
	{
		return std::fmod(turnFrom[i] + all[i].turning.spin * total + 720.0f, 360.0f);
	}

	void FrameMoves::react(const MovePair& pair, const Contact& contact, std::vector<std::size_t>& changed)
	{
		for (std::size_t i = 0; i < all.size(); ++i)
		{
			before[i] = { all[i].position, sweptMotion(all[i], t), all[i].size, all[i].heading };
		}

		if (pair.second)
		{
			rules.touched(*pair.first, *pair.second, contact);
		}
		else
		{
			rules.atEdge(*pair.first, pair.screenEdge);
		}

		for (std::size_t i = 0; i < all.size(); ++i)
		{
			// Turned some other way by a reaction: it stops turning there.
			const bool turned = spinning(i) && all[i].heading != before[i].heading;
			if (turned) { all[i].turning.spin = 0.0f; }

			const char nowPlaying = rules.inPlay(all[i]) ? 1 : 0;
			if (turned || all[i].position != before[i].position || sweptMotion(all[i], t) != before[i].motion || nowPlaying != playing[i])
			{
				// Moving some other way now: at its velocity, its pull's
				// share of the step spent.
				all[i].motion.gained = {};
				origin[i] = all[i].position;
				originDegrees[i] = all[i].pivotDegrees;
				since[i] = played;
				fresh[i] = 0;
				changed.push_back(i);
			}
			else if (all[i].size != before[i].size)
			{
				fresh[i] = 0;
				changed.push_back(i);
			}
			playing[i] = nowPlaying;
		}
	}

	const Box& FrameMoves::reachOf(std::size_t i, const Vector2f& move)
	{
		if (!fresh[i])
		{
			reach[i] = reachOver(all[i], move);
			if (slack > 0.0f) { reach[i] = { reach[i].position - Vector2f{ slack, slack }, reach[i].size + Vector2f{ slack, slack } * 2.0f }; }
			fresh[i] = 1;
		}
		return reach[i];
	}
}
