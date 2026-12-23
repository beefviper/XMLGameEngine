// resources.cpp
// XML Game Engine
// author: beefviper
// date: Nov 17, 2026

#include "engine/resources.h"
#include "audio/sound.h"
#include "picture/image.h"

#include <mutex>
#include <string>

namespace xge
{
	PictureId Resources::pictureFile(const std::string& path)
	{
		return picture("file|" + path, [&] { return readPictureFile(path); });
	}

	PictureId Turnable::turned(int degrees) const
	{
		// A turnable is shared by copies of the game a computer tries moves
		// on, each on its own thread.
		static std::mutex turning;
		const std::lock_guard<std::mutex> hold(turning);
		PictureId& known = asked[degrees];
		if (!known) { known = resources->picture(key + "|turned " + std::to_string(degrees), [&] { return at(static_cast<float>(degrees)); }); }
		return known;
	}

	PictureId Resources::flippedLeftRight(PictureId picture)
	{
		const std::string key = "flipped|" + std::to_string(picture.index());
		const bool fresh = byKey.find(key) == byKey.end();
		const PictureId made = this->picture(key, [&] { return flipBitmap(*picture, true, false); });
		if (fresh) { byKey.emplace("flipped|" + std::to_string(made.index()), picture); }
		return made;
	}

	PictureId Resources::own(Bitmap made)
	{
		const PictureId kept = keep(std::make_shared<Bitmap>(std::move(made)));
		if (trying) { madeInTry.push_back(kept.index()); }
		return kept;
	}

	void Resources::showSpare(PictureId& owned)
	{
		// None yet, or another game's (the one this copy tries moves for):
		// its own, new.
		if (!owned || !holds(owned))
		{
			owned = own(std::move(spare));
			spare = {};
			return;
		}
		noteChange(owned);
		PictureId::Held& shown = held(owned);
		// Kept by a try too, or let go: a new one. Otherwise the two change
		// places (own made it, so it is not a const Bitmap).
		if (shown.bitmap.use_count() != 1) { shown.bitmap = std::make_shared<Bitmap>(std::move(spare)); spare = {}; }
		else { std::swap(const_cast<Bitmap&>(*shown.bitmap), spare); }
		++shown.version;
	}

	void Resources::release(PictureId owned)
	{
		if (!owned || !holds(owned)) { return; }
		noteChange(owned);
		held(owned).bitmap.reset();
	}

	void Resources::noteChange(PictureId id)
	{
		if (trying) { changedInTry.emplace_back(id.index(), held(id)); }
	}

	void Resources::endTrying()
	{
		trying = false;
		for (auto each = changedInTry.rbegin(); each != changedInTry.rend(); ++each)
		{
			pictures[each->first - 1] = each->second;
		}
		for (const std::uint32_t index : madeInTry) { pictures[index - 1].bitmap.reset(); }
		changedInTry.clear();
		madeInTry.clear();
	}

	std::size_t Resources::pictureCount() const noexcept
	{
		std::size_t count = 0;
		for (const PictureId::Held& each : pictures)
		{
			if (each.bitmap) { ++count; }
		}
		return count;
	}

	std::size_t Resources::pictureBytes() const noexcept
	{
		std::size_t bytes = 0;
		for (const PictureId::Held& each : pictures)
		{
			if (each.bitmap) { bytes += each.bitmap->rgba.size() + each.bitmap->touching.size(); }
		}
		return bytes;
	}

	bool Resources::holds(PictureId id) const noexcept
	{
		const std::uint32_t index = id.index();
		return index >= 1 && index <= pictures.size() && &pictures[index - 1] == id.held;
	}

	PictureId Resources::keep(std::shared_ptr<const Bitmap> made)
	{
		pictures.push_back({ std::move(made), static_cast<std::uint32_t>(pictures.size() + 1) });
		return PictureId(&pictures.back());
	}

	std::shared_ptr<const std::vector<std::int16_t>> Resources::samples(const SoundDesc& sound)
	{
		const std::string key = soundKey(sound);
		if (const auto found = samplesByKey.find(key); found != samplesByKey.end()) { return found->second; }
		auto made = std::make_shared<const std::vector<std::int16_t>>(samplesOf(sound));
		samplesByKey.emplace(key, made);
		return made;
	}

	const SheetPicture& Resources::sheet(const Sheet& sheet)
	{
		std::shared_ptr<const SheetPicture>& opened = sheets[sheet.name];
		if (!opened) { opened = std::make_shared<const SheetPicture>(sheet); }
		return *opened;
	}
}
