// resources.h
// XML Game Engine
// author: beefviper
// date: Nov 17, 2026

#pragma once

#include "picture/bitmap.h"

#include <cstddef>
#include <cstdint>
#include <deque>
#include <map>
#include <memory>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	struct SoundDesc;
	struct Sheet;
	class SheetPicture;

	// Everything a game loads or makes once and shares, each held here once
	// however many objects show it, and named by its PictureId. One a Game:
	// two games open side by side hold their own.
	class Resources
	{
	public:
		Resources() = default;
		Resources(const Resources&) = delete;
		Resources& operator=(const Resources&) = delete;
		// Moved whole, each picture stays where it is, so its ids stay good.
		Resources(Resources&&) = default;
		Resources& operator=(Resources&&) = default;

		// The picture file at `path`, read the first time it is asked for
		// (readPictureFile), the same id after that.
		PictureId pictureFile(const std::string& path);

		// The picture described by `key` (everything that decides its pixels,
		// as text), drawn by `draw` the first time and the same id after.
		template <typename Draw>
		PictureId picture(const std::string& key, Draw&& draw)
		{
			if (const auto found = byKey.find(key); found != byKey.end()) { return found->second; }
			const PictureId made = keep(std::make_shared<const Bitmap>(draw()));
			byKey.emplace(key, made);
			return made;
		}

		// How many pictures have been let go of so far, and whether the one
		// of this number is: a window then lets go of its texture.
		std::size_t letGo() const noexcept { return released; }
		bool isLetGo(std::uint32_t index) const noexcept { return index >= 1 && index <= pictures.size() && !pictures[index - 1].bitmap; }

		// One object's own picture, which nothing else shows (a picture with
		// holes cut in it, a tether's line): drawn again in place by
		// `redraw`, and let go by `release` when the object is done with it
		// (it then reads as empty). Only for what own() gave. In a copy of
		// a game that a computer tries moves on, a picture of the game it
		// copies is never changed: redraw gives `owned` a new one of its
		// own, and release leaves it.
		PictureId own(Bitmap made);

		// `draw` draws the whole picture into the Bitmap it is given, which
		// holds an earlier drawing: one drawn again every frame keeps going
		// through the same two, rather than making one a frame.
		template <typename Draw>
		void redraw(PictureId& owned, Draw&& draw)
		{
			draw(spare);
			showSpare(owned);
		}
		void release(PictureId owned);

		// While a computer tries a move on the game (Game::Snapshot), what
		// it changes here is noted, and put back when it is done: pictures
		// cut or let go are as they were, and those made only for it go.
		void beginTrying() noexcept { trying = true; }
		void endTrying();

		const Bitmap& bitmap(PictureId id) const { return *id; }

		// How many pictures are held, and the bytes of their pixels.
		std::size_t pictureCount() const noexcept;
		std::size_t pictureBytes() const noexcept;

		// The picture of a <sheet>, opened the first time a cell of it is
		// cut and held, to cut the rest from, until letGoOfSheets() (once
		// the game has loaded: what is cut is kept, the whole sheet is not).
		const SheetPicture& sheet(const Sheet& sheet);
		void letGoOfSheets() noexcept { sheets.clear(); }
		std::size_t sheetsOpen() const noexcept { return sheets.size(); }

		// A sound's samples (samplesOf, audio/sound.h), made the first time
		// they are asked for and shared by every sound that sounds the same.
		std::shared_ptr<const std::vector<std::int16_t>> samples(const SoundDesc& sound);
		std::size_t sampleSets() const noexcept { return samplesByKey.size(); }

	private:
		PictureId keep(std::shared_ptr<const Bitmap> made);
		void showSpare(PictureId& owned);
		bool holds(PictureId id) const noexcept;
		PictureId::Held& held(PictureId id) { return pictures[id.index() - 1]; }
		const PictureId::Held& held(PictureId id) const { return pictures[id.index() - 1]; }

		std::deque<PictureId::Held> pictures;   // [0] is id 1
		Bitmap spare;                           // what redraw draws in
		std::size_t released{};
		bool trying{ false };
		std::vector<std::pair<std::uint32_t, PictureId::Held>> changedInTry;   // each picture as it was, by index
		std::vector<std::uint32_t> madeInTry;
		void noteChange(PictureId id);
		std::map<std::string, PictureId> byKey;
		std::map<std::string, std::shared_ptr<const std::vector<std::int16_t>>> samplesByKey;
		std::map<std::string, std::shared_ptr<const SheetPicture>> sheets;   // by the sheet's name
	};
}
