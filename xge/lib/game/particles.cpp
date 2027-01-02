// particles.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// Sparks, smoke and rain in a game: where they come from and how long they stay.

#include "game/game.h"

#include "engine/resources.h"
#include "engine/work.h"
#include "picture/font.h"
#include "picture/shapes.h"
#include "play/geometry.h"

#include <algorithm>
#include <cmath>
#include <string>

namespace xge
{
	namespace
	{
		// What it looks like now, at the game's own size.
		PictureId pictureOf(const Object& object, Resources& resources)
		{
			if (const Turnable* drawing = object.turningDrawing()) { return drawing->turned(std::max(object.drawn.turnedDegrees, 0)); }
			const Picture& picture = object.drawn.picture;
			const Color color = colorFromName(picture.color);
			const std::string size = std::to_string(picture.size.x) + "," + std::to_string(picture.size.y) + "," + std::to_string(picture.radius) + "," + std::to_string(picture.textSize);
			const std::string key = "in pieces|" + std::to_string(static_cast<int>(picture.kind)) + "|" + size + "|" + picture.color.str() + "|" + picture.font.str() + "|" + picture.text;
			PictureId shown;
			switch (picture.kind)
			{
			case ShapeKind::Line: shown = object.drawn.bitmap; break;
			case ShapeKind::Image: shown = picture.image; break;
			case ShapeKind::Circle: shown = resources.picture(key, [&] { return drawCircle(picture.radius, color); }); break;
			case ShapeKind::Rectangle: shown = resources.picture(key, [&] { return drawRectangle(picture.size.x, picture.size.y, color); }); break;
			case ShapeKind::Text: shown = resources.picture(key, [&] { return drawText(picture.text, picture.textSize, color, textFont(picture.font)); }); break;
			case ShapeKind::Unknown: break;
			}
			if (!shown || !object.mirror.flipped) { return shown; }
			return resources.picture("mirrored|" + std::to_string(shown.index()), [&] { return flipBitmap(*shown, true, false); });
		}
	}

	ParticleSource Game::sourceFrom(const Object& object, bool inPieces)
	{
		ParticleSource source;
		source.thing = object.id;
		source.piece = object.copyOf;
		source.size = object.pictureSize();
		source.corner = object.position - Vector2f{ 0.0f, object.altitude };
		source.heading = object.turning.hasHeading ? object.heading : object.hasFacing ? headingOf(stepToward(object.facing, 1.0f)) : 0.0f;
		if (inPieces) { source.picture = pictureOf(object, expr.resources).get(); }
		return source;
	}

	void Game::burst(const Object& object, Name particle, ParticlePlace place)
	{
		const ParticleKind* kind = particlesInPlay.kindNamed(particle);
		if (kind) { particlesInPlay.burst(*kind, sourceFrom(object, kind->pieces > 0), place); }
	}

	const Object* Game::particleSource(ObjectId thing, Name piece) noexcept
	{
		if (const Object* object = find(thing)) { return object; }
		return piece.empty() ? nullptr : find(piece);
	}

	bool Game::belongs(const Object& object, bool still) const
	{
		if (currentState.empty()) { return false; }
		const State& top = currentState.top();
		if (!still) { return runsIn(object, top); }
		if (runsIn(object, top)) { return false; }
		return std::any_of(top.showStates.begin(), top.showStates.end(), [&](Name name)
		{
			const auto state = std::find_if(states.begin(), states.end(), [&](const State& each) { return each.name == name; });
			return state != states.end() && runsIn(object, *state);
		});
	}

	void Game::ageParticles(float seconds)
	{
		if (particlesInPlay.empty()) { return; }
		const Timed timed(Stage::Particles);
		particlesInPlay.step(seconds, [&](ObjectId thing, Name piece)
		{
			const Object* source = particleSource(thing, piece);
			if (!source) { return Particles::Fate::Goes; }
			if (belongs(*source, false)) { return Particles::Fate::Moves; }
			// Under a pause they wait; where the game has left, they are gone.
			const auto& under = currentState.all();
			const bool waits = std::any_of(under.begin(), under.end(), [&](const State& state) { return runsIn(*source, state); });
			return waits ? Particles::Fate::Waits : Particles::Fate::Goes;
		});
	}

	void Game::runStreams(float seconds)
	{
		if (particlesInPlay.kinds().empty()) { return; }
		const Timed timed(Stage::Particles);
		objectParts.streams.each([&](ObjectId id, Object::Stream& stream)
		{
			const Object* object = find(id);
			const ParticleKind* kind = particlesInPlay.kindNamed(stream.particle);
			if (!object || !kind || !isShown(*object))
			{
				stream.goingOn = false;
				return;
			}
			ParticleSource source = sourceFrom(*object, false);
			const Vector2f corner = source.corner;
			const Vector2f went = stream.goingOn ? corner - stream.corner : Vector2f{};
			const float before = stream.owed;
			const float coming = std::max(0.0f, stream.rate) * seconds;
			stream.owed += std::min(coming, static_cast<float>(kind->most));
			// Each where the thing was when it was due.
			for (int each = 1; stream.owed >= 1.0f; ++each)
			{
				const float share = coming > 0.0f ? std::clamp((static_cast<float>(each) - before) / coming, 0.0f, 1.0f) : 1.0f;
				source.corner = corner - went * (1.0f - share);
				particlesInPlay.give(*kind, source, { stream.across, stream.under });
				stream.owed -= 1.0f;
			}
			stream.corner = corner;
			stream.goingOn = true;
		});
	}
}
