// painter.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "window/painter.h"

#include "picture/color.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <iterator>

namespace xge
{
	namespace
	{
		std::optional<DrawWay>& given() noexcept
		{
			static std::optional<DrawWay> way;
			return way;
		}

		// More changes than this in one frame, and it is drawn whole.
		constexpr std::size_t kMostPatches = 256;
		// Copies that came and went are forgotten, a turn lost, past this many.
		constexpr std::size_t kMostRemembered = 4096;

		std::size_t at(int whole) noexcept { return static_cast<std::size_t>(whole); }

		// The picture's pixel under the middle of the frame's, where it is
		// stretched over `length` of them from `start`.
		int under(int place, float start, float length, int across) noexcept
		{
			return std::clamp(static_cast<int>((static_cast<float>(place) + 0.5f - start) / length * static_cast<float>(across)), 0, across - 1);
		}

		void multiply(const std::uint8_t* from, std::uint8_t* to) noexcept
		{
			for (int channel = 0; channel < 3; ++channel) { to[channel] = static_cast<std::uint8_t>((from[channel] * to[channel] + 127u) / 255u); }
		}

		void lay(const std::uint8_t* from, std::uint8_t* to, unsigned opacity) noexcept
		{
			const unsigned alpha = opacity == 255 ? from[3] : (from[3] * opacity + 127u) / 255u;
			if (alpha == 0) { return; }
			if (alpha == 255)
			{
				std::memcpy(to, from, 3);
				return;
			}
			for (int channel = 0; channel < 3; ++channel)
			{
				to[channel] = static_cast<std::uint8_t>((from[channel] * alpha + to[channel] * (255u - alpha) + 127u) / 255u);
			}
		}
	}

	std::optional<DrawWay> givenDrawWay() noexcept { return given(); }
	void giveDrawWay(std::optional<DrawWay> way) noexcept { given() = way; }

	Painter::Painter(int width, int height, DrawWay way) :
		drawnBy(way)
	{
		frame.width = std::max(1, width);
		frame.height = std::max(1, height);
		frame.rgba.assign(at(frame.width) * at(frame.height) * 4, 0);
	}

	void Painter::limitTo(const std::vector<int>& mostOnLine, bool turns)
	{
		most = mostOnLine;
		takingTurns = turns;
	}

	void Painter::begin(const std::string& backgroundColor)
	{
		const Color color = colorFromName(backgroundColor);
		std::copy(std::begin(ground), std::end(ground), std::begin(groundBefore));
		ground[0] = color.r;
		ground[1] = color.g;
		ground[2] = color.b;
		items.swap(itemsBefore);
		allowed.swap(allowedBefore);
		items.clear();
		allowed.clear();
		drawn = 0;
	}

	void Painter::show(const Shown& shown)
	{
		if (!shown.picture || shown.picture->rgba.empty() || shown.wide <= 0.0f || shown.high <= 0.0f) { return; }
		Item item{ shown, shown.picture.version(), {}, 0 };
		item.place.left = std::max(0, static_cast<int>(std::lround(shown.left)));
		item.place.top = std::max(0, static_cast<int>(std::lround(shown.top)));
		item.place.right = std::min(frame.width, static_cast<int>(std::lround(shown.left + shown.wide)));
		item.place.bottom = std::min(frame.height, static_cast<int>(std::lround(shown.top + shown.high)));
		if (!item.place.empty()) { items.push_back(item); }
	}

	std::size_t Painter::pixelsKept() const noexcept
	{
		return drawnBy == DrawWay::Lines ? at(frame.width) : at(frame.width) * at(frame.height);
	}

	const Bitmap& Painter::paint()
	{
		leaveOut();
		switch (drawnBy)
		{
		case DrawWay::Lines:
			paintLines();
			break;
		case DrawWay::Changed:
			if (keptWhole && std::equal(std::begin(ground), std::end(ground), std::begin(groundBefore)))
			{
				paintChanged();
				break;
			}
			[[fallthrough]];
		case DrawWay::Hardware:
		case DrawWay::Whole:
			paintPatch({ 0, 0, frame.width, frame.height });
			break;
		}
		keptWhole = true;
		return frame;
	}

	// The lines each counted thing is drawn on: those first in turn have
	// theirs, until a line is full.
	void Painter::leaveOut()
	{
		inTurn.clear();
		for (std::size_t index = 0; index < items.size(); ++index)
		{
			Item& item = items[index];
			if (item.shown.counted >= most.size())
			{
				item.shown.counted = Shown::kUncounted;
				continue;
			}
			item.rows = allowed.size();
			allowed.resize(allowed.size() + at(item.place.bottom - item.place.top), 1);
			inTurn.push_back(index);
		}
		if (inTurn.empty()) { return; }

		if (shownLast.size() > kMostRemembered) { shownLast.clear(); }
		const auto lastOf = [&](std::size_t index)
		{
			const auto found = shownLast.find(items[index].shown.by);
			return found != shownLast.end() ? found->second : 0;
		};
		if (takingTurns) { std::stable_sort(inTurn.begin(), inTurn.end(), [&](std::size_t a, std::size_t b) { return lastOf(a) < lastOf(b); }); }

		onLine.assign(most.size() * at(frame.height), 0);
		for (const std::size_t index : inTurn)
		{
			const Item& item = items[index];
			bool whole = true;
			for (int y = item.place.top; y < item.place.bottom; ++y)
			{
				int& here = onLine[item.shown.counted * at(frame.height) + at(y)];
				const bool room = here < most[item.shown.counted];
				if (room) { ++here; }
				else { whole = false; }
				allowed[item.rows + at(y - item.place.top)] = room ? 1 : 0;
			}
			if (takingTurns && whole) { shownLast[item.shown.by] = ++showings; }
		}
	}

	// Part of a line of one thing: the picture's pixels under it.
	void Painter::layOn(const Item& item, int y, int left, int right)
	{
		const Shown& shown = item.shown;
		const Bitmap& picture = *shown.picture;
		const std::uint8_t* row = picture.rgba.data() + at(under(y, shown.top, shown.high, picture.height)) * at(picture.width) * 4;
		std::uint8_t* to = frame.rgba.data() + (at(y) * at(frame.width) + at(left)) * 4;
		const auto from = [&](int x) { return row + at(under(x, shown.left, shown.wide, picture.width)) * 4; };
		if (shown.multiplies) { for (int x = left; x < right; ++x, to += 4) { multiply(from(x), to); } }
		else { for (int x = left; x < right; ++x, to += 4) { lay(from(x), to, shown.opacity); } }
		drawn += at(right - left);
	}

	bool Painter::showsOn(const Item& item, int y) const noexcept
	{
		return item.shown.counted == Shown::kUncounted || allowed[item.rows + at(y - item.place.top)] != 0;
	}

	bool Painter::overlap(const Patch& a, const Patch& b) noexcept
	{
		return a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom;
	}

	void Painter::paintPatch(const Patch& patch)
	{
		if (patch.empty()) { return; }
		for (int y = patch.top; y < patch.bottom; ++y) { paintLine(y, patch.left, patch.right); }
		for (const Item& item : items)
		{
			if (!overlap(item.place, patch)) { continue; }
			const int left = std::max(item.place.left, patch.left);
			const int right = std::min(item.place.right, patch.right);
			for (int y = std::max(item.place.top, patch.top); y < std::min(item.place.bottom, patch.bottom); ++y)
			{
				if (showsOn(item, y)) { layOn(item, y, left, right); }
			}
		}
	}

	// The background, along part of a line.
	void Painter::paintLine(int y, int left, int right)
	{
		std::uint8_t* to = frame.rgba.data() + (at(y) * at(frame.width) + at(left)) * 4;
		for (int x = left; x < right; ++x, to += 4)
		{
			to[0] = ground[0];
			to[1] = ground[1];
			to[2] = ground[2];
			to[3] = 255;
		}
		drawn += at(right - left);
	}

	// From the top, each line from the start: the things that cross it, in
	// their order.
	void Painter::paintLines()
	{
		beginning.resize(at(frame.height));
		for (std::vector<std::size_t>& here : beginning) { here.clear(); }
		for (std::size_t index = 0; index < items.size(); ++index) { beginning[at(items[index].place.top)].push_back(index); }

		crossing.clear();
		for (int y = 0; y < frame.height; ++y)
		{
			std::erase_if(crossing, [&](std::size_t index) { return items[index].place.bottom <= y; });
			if (const std::vector<std::size_t>& here = beginning[at(y)]; !here.empty())
			{
				const auto joined = static_cast<std::ptrdiff_t>(crossing.size());
				crossing.insert(crossing.end(), here.begin(), here.end());
				std::inplace_merge(crossing.begin(), crossing.begin() + joined, crossing.end());
			}
			paintLine(y, 0, frame.width);
			for (const std::size_t index : crossing)
			{
				const Item& item = items[index];
				if (showsOn(item, y)) { layOn(item, y, item.place.left, item.place.right); }
			}
		}
	}

	// Where anything differs from the frame before: what came, went, moved or
	// has another picture, both where it was and where it is, what is drawn on
	// other lines than it was, and what is over or under something else now.
	void Painter::noteChanges()
	{
		patches.clear();
		placeBefore.clear();
		for (std::size_t index = 0; index < itemsBefore.size(); ++index)
		{
			if (!placeBefore.emplace(itemsBefore[index].shown.by, index).second) { patches.push_back(itemsBefore[index].place); }
		}

		std::size_t furthest = 0;
		for (const Item& item : items)
		{
			const auto found = placeBefore.find(item.shown.by);
			if (found == placeBefore.end())
			{
				patches.push_back(item.place);
				continue;
			}
			const std::size_t index = found->second;
			placeBefore.erase(found);
			const Item& before = itemsBefore[index];
			const bool same = before.shown.picture == item.shown.picture && before.version == item.version
				&& before.shown.left == item.shown.left && before.shown.top == item.shown.top && before.shown.wide == item.shown.wide && before.shown.high == item.shown.high && before.shown.opacity == item.shown.opacity;
			if (!same || index < furthest)
			{
				patches.push_back(before.place);
				patches.push_back(item.place);
				continue;
			}
			furthest = index;
			const auto shownThen = [&](int row) { return before.shown.counted == Shown::kUncounted || allowedBefore[before.rows + at(row)] != 0; };
			const int rows = item.place.bottom - item.place.top;
			int first = 0;
			int last = rows;
			while (first < last && shownThen(first) == showsOn(item, item.place.top + first)) { ++first; }
			while (last > first && shownThen(last - 1) == showsOn(item, item.place.top + last - 1)) { --last; }
			if (first < last) { patches.push_back({ item.place.left, item.place.top + first, item.place.right, item.place.top + last }); }
		}
		for (const auto& [by, index] : placeBefore)
		{
			(void)by;
			patches.push_back(itemsBefore[index].place);
		}
	}

	void Painter::paintChanged()
	{
		noteChanges();
		std::size_t changed = 0;
		for (const Patch& patch : patches) { changed += patch.pixels(); }
		if (patches.size() > kMostPatches || changed >= frame.rgba.size() / 4)
		{
			paintPatch({ 0, 0, frame.width, frame.height });
			return;
		}
		// Two that share pixels are one, when that is no more to draw.
		for (std::size_t index = 0; index < patches.size(); ++index)
		{
			for (std::size_t other = index + 1; other < patches.size();)
			{
				const Patch& a = patches[index];
				const Patch& b = patches[other];
				const Patch both{ std::min(a.left, b.left), std::min(a.top, b.top), std::max(a.right, b.right), std::max(a.bottom, b.bottom) };
				if (both.pixels() > a.pixels() + b.pixels())
				{
					++other;
					continue;
				}
				patches[index] = both;
				patches[other] = patches.back();
				patches.pop_back();
				other = index + 1;
			}
		}
		for (const Patch& patch : patches) { paintPatch(patch); }
	}
}
