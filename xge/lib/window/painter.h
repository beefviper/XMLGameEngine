// painter.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "picture/bitmap.h"

#include <cstddef>
#include <cstdint>
#include <optional>
#include <string>
#include <string_view>
#include <unordered_map>
#include <utility>
#include <vector>

namespace xge
{
	// How a frame is drawn (<screen method="...">). All show the same picture.
	enum class DrawWay
	{
		Hardware,  // the window's library draws each thing
		Whole,     // the engine draws everything into a picture of its own
		Changed,   // the same picture, kept: only what changed is drawn again
		Lines      // a line of the screen at a time, each from the start
	};

	inline constexpr std::pair<std::string_view, DrawWay> kDrawNames[]{
		{ "hardware", DrawWay::Hardware }, { "whole", DrawWay::Whole }, { "changed", DrawWay::Changed }, { "lines", DrawWay::Lines } };

	// How every game loaded from now on is drawn, whatever its file says
	// (xgecli --screen); none: as its <screen> says.
	std::optional<DrawWay> givenDrawWay() noexcept;
	void giveDrawWay(std::optional<DrawWay> way) noexcept;

	// <screen>: how a game is drawn, and how many things a line of it shows.
	struct WrittenScreen
	{
		// A <most>: of the things of this class ("": all but texts and what
		// stands on a map), so many on any line: a number, or a number's name.
		struct Most
		{
			std::string ofClass;
			std::string number;
		};

		DrawWay way{ DrawWay::Hardware };
		std::vector<Most> mosts;
		bool flicker{ false };
	};

	// Draws a game's frames itself, one after another, each from a list of
	// pictures and where they go.
	class Painter
	{
	public:
		// One picture over so much of the frame, in the frame's own pixels.
		// `by` is who shows it, so that it is known again in the next frame;
		// `counted` is which of the limits counts it.
		struct Shown
		{
			static constexpr std::size_t kUncounted = static_cast<std::size_t>(-1);

			PictureId picture;
			float left{};
			float top{};
			float wide{};
			float high{};
			std::uint64_t by{};
			std::size_t counted{ kUncounted };
			std::uint8_t opacity{ 255 };   // how much of it is seen
			bool multiplies{ false };      // what is there is multiplied by it
		};

		Painter(int width, int height, DrawWay way);

		DrawWay way() const noexcept { return drawnBy; }
		void drawBy(DrawWay way) noexcept { drawnBy = way; }

		// How many of each limit's things a line shows; with `turns`, those
		// left out of one frame come first in the next.
		void limitTo(const std::vector<int>& mostOnLine, bool turns);

		// The next frame: its background, then what it shows, in order.
		void begin(const std::string& backgroundColor);
		void show(const Shown& shown);
		const Bitmap& paint();

		const Bitmap& picture() const noexcept { return frame; }
		// How many pixels the last frame was drawn with, and the most that
		// had to be kept to draw it.
		std::size_t pixelsDrawn() const noexcept { return drawn; }
		std::size_t pixelsKept() const noexcept;

	private:
		// Part of the frame: from `left` and `top` up to `right` and `bottom`.
		struct Patch
		{
			int left{};
			int top{};
			int right{};
			int bottom{};
			bool empty() const noexcept { return left >= right || top >= bottom; }
			std::size_t pixels() const noexcept { return empty() ? 0 : static_cast<std::size_t>(right - left) * static_cast<std::size_t>(bottom - top); }
		};
		struct Item
		{
			Shown shown;
			std::uint32_t version{};
			Patch place;
			std::size_t rows{};   // where its own begin in `allowed`, when it is counted
		};

		void leaveOut();
		void paintPatch(const Patch& patch);
		void paintLine(int y, int left, int right);
		void layOn(const Item& item, int y, int left, int right);
		void paintChanged();
		void paintLines();
		void noteChanges();
		bool showsOn(const Item& item, int y) const noexcept;
		static bool overlap(const Patch& a, const Patch& b) noexcept;

		DrawWay drawnBy;
		Bitmap frame;
		std::uint8_t ground[3]{};
		std::uint8_t groundBefore[3]{};
		bool keptWhole{ false };    // the frame holds the one before, whole

		std::vector<Item> items;
		std::vector<Item> itemsBefore;
		std::vector<std::uint8_t> allowed;         // a row of an item each: whether it is drawn there
		std::vector<std::uint8_t> allowedBefore;
		std::unordered_map<std::uint64_t, std::size_t> placeBefore;
		std::vector<Patch> patches;

		std::vector<int> most;
		bool takingTurns{ false };
		std::unordered_map<std::uint64_t, std::uint64_t> shownLast;   // when each was last drawn whole
		std::uint64_t showings{};
		std::vector<std::size_t> inTurn;
		std::vector<int> onLine;
		std::vector<std::size_t> crossing;
		std::vector<std::vector<std::size_t>> beginning;
		std::size_t drawn{};
	};
}
