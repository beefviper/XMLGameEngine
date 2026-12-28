// outlines.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026

#include "game/game.h"
#include "picture/outline.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <tuple>
#include <vector>

namespace xge
{
	namespace
	{
		// A piece of a map that is there, and the tile it is on now.
		struct Piece
		{
			Object* object;
			Name map;
			int column;
			int row;

			friend bool operator<(const Piece& a, const Piece& b) { return std::tie(a.map, a.row, a.column) < std::tie(b.map, b.row, b.column); }
		};

		struct Beside
		{
			JoinedTo bit;
			int across;
			int down;
		};
		constexpr Beside kBeside[] = {
			{ JoinedUp, 0, -1 }, { JoinedRight, 1, 0 }, { JoinedDown, 0, 1 }, { JoinedLeft, -1, 0 },
			{ JoinedUpRight, 1, -1 }, { JoinedDownRight, 1, 1 }, { JoinedDownLeft, -1, 1 }, { JoinedUpLeft, -1, -1 },
		};
	}

	void Game::joinOutlines()
	{
		if (expr.outlines.empty()) { return; }

		const auto eachPiece = [this](const auto& visit) { objectParts.mapPlaces.each([&](ObjectId id, const Object::MapPlace& place)
		{
			const std::size_t at = objectParts.at(id);
			if (at >= objects.size()) { return; }
			Object& object = objects[at];
			if (!object.exists || !object.isVisible) { return; }

			Piece piece{ &object, place.name, place.column, place.row };
			if (object.onCells)
			{
				piece.column = static_cast<int>(std::lround(this->place(object).column)) - 1;
				piece.row = static_cast<int>(std::lround(this->place(object).row)) - 1;
			}
			visit(piece, at);
		}); };

		// Told first whether anything changed, as most frames nothing has.
		std::uint64_t told = 14695981039346656037ull;
		const auto tell = [&told](std::uint64_t number) { told = (told ^ number) * 1099511628211ull; };
		eachPiece([&tell](const Piece& piece, std::size_t at)
		{
			const Object& object = *piece.object;
			tell(at);
			tell(static_cast<std::uint64_t>(piece.column));
			tell(static_cast<std::uint64_t>(piece.row));
			tell(object.looks.shown);
			// A look put on again shows its wall on its own until joined.
			if (object.drawn.outline && !object.looks.all().empty()) { tell(object.drawn.bitmap == object.looks.all()[object.looks.shown].bitmap ? 1 : 2); }
		});
		if (told == outlinesJoined) { return; }
		outlinesJoined = told;

		std::vector<Piece> pieces;
		eachPiece([&pieces](const Piece& piece, std::size_t) { pieces.push_back(piece); });
		std::sort(pieces.begin(), pieces.end());

		for (const Piece& piece : pieces)
		{
			Object& object = *piece.object;
			if (!object.drawn.outline) { continue; }
			const Outline& outline = *object.drawn.outline;
			const Name wanted = Name::of(outline.objClass);
			const auto sameWall = [&](const Piece& found)
			{
				const Object& other = *found.object;
				return wanted.empty() ? other.groupName == object.groupName && !object.groupName.empty() : other.objClass == wanted;
			};

			std::uint8_t joined = 0;
			for (const Beside& beside : kBeside)
			{
				const auto there = std::equal_range(pieces.begin(), pieces.end(), Piece{ nullptr, piece.map, piece.column + beside.across, piece.row + beside.down });
				if (std::any_of(there.first, there.second, sameWall)) { joined = static_cast<std::uint8_t>(joined | beside.bit); }
			}
			const PictureId picture = outline.joined(expr.resources, joined);
			if (object.drawn.bitmap == picture) { continue; }
			object.drawn.bitmap = picture;
			object.drawn.visualDirty = true;
		}
	}
}
