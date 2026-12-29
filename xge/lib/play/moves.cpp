// moves.cpp
// XML Game Engine
// author: beefviper
// date: Dec 29, 2026

#include "play/moves.h"

#include "engine/work.h"
#include "play/verbs.h"

#include <cmath>
#include <cstddef>
#include <vector>

namespace xge
{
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
		return a.kind->collisionData.lockstep == 0 || a.kind->collisionData.lockstep != b.kind->collisionData.lockstep;
	}

	bool sweptAtEdges(const Object& object) noexcept
	{
		return !object.animation.frames.shows().stepped && !object.onCells;
	}

	FrameMoves::FrameMoves(std::vector<Object>& objects, const WindowDesc& windowDesc, FrameRules& frameRules, float seconds)
		: all(objects), window(windowDesc), rules(frameRules), t(seconds), lists(frameRules.moveLists())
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

	const std::vector<MovePair>& FrameMoves::pairs()
	{
		const std::vector<std::vector<std::size_t>>& partners = rules.partners(all);
		const std::vector<std::vector<char>>& byPicture = rules.partnersByPicture();
		std::vector<MovePair>& found = lists.pairs;
		found.clear();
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
					found.push_back({ &all[i], &all[j], i, j, byPicture[i][k] != 0 });
				}
			}
		}
		for (std::size_t i = 0; i < all.size(); ++i)
		{
			if (!playing[i] || !sweptAtEdges(all[i])) { continue; }
			for (const Edge edge : { Edge::Top, Edge::Bottom, Edge::Left, Edge::Right })
			{
				if (!all[i].kind->collisionData.edges[edgeIndex(edge)].commands.empty())
				{
					found.push_back({ &all[i], nullptr, i, all.size() + edgeIndex(edge), false, edge });
				}
			}
		}
		countWork(Deed::Pairs, found.size());
		return found;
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
		return sweptMotion(all[i], t);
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
			fresh[i] = 1;
		}
		return reach[i];
	}
}
