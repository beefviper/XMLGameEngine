// page.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "picture/page.h"

#include "picture/font.h"

#include <algorithm>
#include <cmath>
#include <limits>
#include <sstream>
#include <unordered_map>

namespace xge
{
	namespace
	{
		// A word, or a part of one drawn with an ink of its own.
		struct Part
		{
			std::string text;
			std::size_t ink{};
			float wide{};
		};

		struct Word
		{
			std::vector<Part> parts;
			float wide{};
			float space{};   // the room before the next on its line
		};

		using Paragraph = std::vector<Word>;

		struct Line
		{
			std::size_t from{};
			std::size_t to{};
		};

		bool beginsLetter(char byte) noexcept { return (static_cast<unsigned char>(byte) & 0xc0) != 0x80; }

		std::size_t inkAfter(std::string_view text, std::size_t mark) noexcept
		{
			return mark + 1 < text.size() ? static_cast<std::size_t>(static_cast<unsigned char>(text[mark + 1]) - 1) : 0;
		}

		class Setter
		{
		public:
			explicit Setter(const PageLook& itsLook) : look(itsLook)
			{
				for (const Ink& ink : look.inks) { heights.push_back(measureLine(ink.size, ink.font)); }
			}

			std::vector<Paragraph> wordsOf(const std::string& text) const
			{
				std::vector<Paragraph> paragraphs(1);
				std::vector<std::pair<std::string, std::size_t>> letters;   // of the word being read
				std::size_t ink = 0;
				const auto end = [&]
				{
					if (!letters.empty()) { addWord(paragraphs.back(), letters); }
					letters.clear();
				};
				for (std::size_t at = 0; at < text.size(); ++at)
				{
					if (text[at] == kInkMark) { ink = std::min(inkAfter(text, at++), look.inks.size() - 1); }
					else if (text[at] == kParagraphMark) { end(); paragraphs.emplace_back(); }
					else if (text[at] == ' ') { end(); }
					else if (beginsLetter(text[at]) || letters.empty()) { letters.emplace_back(std::string(1, text[at]), ink); }
					else { letters.back().first += text[at]; }
				}
				end();
				return paragraphs;
			}

			std::vector<Line> linesOf(const Paragraph& words) const
			{
				if (words.empty()) { return { Line{} }; }
				return look.method == PageMethod::Best && look.width > 0.0f ? bestLines(words) : firstLines(words);
			}

			// Words `from` up to `to` with a space between.
			static float widthOf(const Paragraph& words, Line line)
			{
				float wide = 0.0f;
				for (std::size_t at = line.from; at < line.to; ++at) { wide += words[at].wide + (at + 1 < line.to ? words[at].space : 0.0f); }
				return wide;
			}

			// The tallest of the line's inks.
			LineMeasure heightOf(const Paragraph& words, Line line) const
			{
				if (line.from == line.to) { return heights.front(); }
				LineMeasure tallest{};
				for (std::size_t at = line.from; at < line.to; ++at)
				{
					for (const Part& part : words[at].parts)
					{
						tallest.ascent = std::max(tallest.ascent, heights[part.ink].ascent);
						tallest.height = std::max(tallest.height, heights[part.ink].height);
					}
				}
				return tallest;
			}

		private:
			bool fits(float wide) const noexcept { return look.width <= 0.0f || wide <= look.width + 0.01f; }

			float wideOf(const std::string& text, std::size_t ink) const { return measureAcross(text, look.inks[ink].size, look.inks[ink].font); }

			// One too wide for a line of its own is cut where it has to be.
			void addWord(Paragraph& words, const std::vector<std::pair<std::string, std::size_t>>& letters) const
			{
				Word word;
				const auto end = [&]
				{
					words.push_back(std::move(word));
					word = {};
				};
				for (const auto& [letter, ink] : letters)
				{
					const float wide = wideOf(letter, ink);
					if (!word.parts.empty() && !fits(word.wide + wide)) { end(); }
					if (word.parts.empty() || word.parts.back().ink != ink) { word.parts.push_back({ {}, ink, 0.0f }); }
					word.parts.back().text += letter;
					word.parts.back().wide += wide;
					word.wide += wide;
					word.space = wideOf(" ", ink);
				}
				end();
			}

			std::vector<Line> firstLines(const Paragraph& words) const
			{
				std::vector<Line> lines{ Line{} };
				for (std::size_t at = 0; at < words.size(); ++at)
				{
					Line& line = lines.back();
					if (line.to > line.from && !fits(widthOf(words, { line.from, at + 1 }))) { lines.push_back({ at, at + 1 }); }
					else { line.to = at + 1; }
				}
				return lines;
			}

			// Knuth and Plass's way: for each word, the cheapest lines that end
			// with it, where a line costs the square of the room it leaves. The
			// last may be as short as it likes.
			std::vector<Line> bestLines(const Paragraph& words) const
			{
				std::vector<float> cost(words.size() + 1, std::numeric_limits<float>::max());
				std::vector<std::size_t> begins(words.size() + 1, 0);
				cost[0] = 0.0f;
				for (std::size_t to = 1; to <= words.size(); ++to)
				{
					for (std::size_t from = to; from-- > 0;)
					{
						const float wide = widthOf(words, { from, to });
						if (!fits(wide) && from + 1 < to) { break; }
						const float left = to == words.size() ? 0.0f : std::max(look.width - wide, 0.0f);
						const float all = cost[from] + left * left;
						if (all < cost[to])
						{
							cost[to] = all;
							begins[to] = from;
						}
					}
				}
				std::vector<Line> lines;
				for (std::size_t to = words.size(); to > 0; to = begins[to]) { lines.push_back({ begins[to], to }); }
				std::reverse(lines.begin(), lines.end());
				return lines;
			}

			const PageLook& look;
			std::vector<LineMeasure> heights;
		};

		// How many of the first lines there is no room for.
		std::size_t linesOver(const Setter& setter, const std::vector<Paragraph>& paragraphs, const std::vector<std::vector<Line>>& lines, const PageLook& look)
		{
			std::size_t over = 0;
			for (const std::vector<Line>& each : lines) { over += each.size(); }
			float tall = 0.0f;
			for (std::size_t each = paragraphs.size(); each-- > 0;)
			{
				for (std::size_t line = lines[each].size(); line-- > 0;)
				{
					const float height = setter.heightOf(paragraphs[each], lines[each][line]).height;
					if (tall > 0.0f && tall + height > look.height + 0.01f) { return over; }
					tall += height + look.gap;
					--over;
				}
				tall += look.apart;
			}
			return over;
		}

		PageLaid layOut(const std::string& text, const PageLook& look)
		{
			const Setter setter(look);
			const std::vector<Paragraph> paragraphs = setter.wordsOf(text);
			std::vector<std::vector<Line>> lines;
			PageLaid laid;
			laid.width = look.width;
			for (const Paragraph& words : paragraphs)
			{
				lines.push_back(setter.linesOf(words));
				if (look.width > 0.0f) { continue; }
				for (const Line& line : lines.back()) { laid.width = std::max(laid.width, std::ceil(Setter::widthOf(words, line))); }
			}

			// One that rolls begins at the first line with room for all after it.
			std::size_t passed = look.rolls && look.height > 0.0f ? linesOver(setter, paragraphs, lines, look) : 0;
			laid.letters.push_back(0);
			float top = 0.0f;       // of the next line, on its page
			for (std::size_t each = 0; each < paragraphs.size(); ++each)
			{
				const Paragraph& words = paragraphs[each];
				if (passed >= lines[each].size())
				{
					passed -= lines[each].size();
					++laid.gone;
					continue;
				}
				if (each > 0 && top > 0.0f) { top += look.apart; }
				for (const Line& line : lines[each])
				{
					if (passed > 0) { --passed; continue; }
					const LineMeasure tall = setter.heightOf(words, line);
					if (look.height > 0.0f && top > 0.0f && top + tall.height > look.height + 0.01f)
					{
						laid.letters.push_back(0);
						top = 0.0f;
					}
					const float left = laid.width - Setter::widthOf(words, line);
					const bool stretched = look.align == PageAlign::Both && line.to < words.size() && line.to - line.from > 1;
					const float wider = stretched ? left / static_cast<float>(line.to - line.from - 1) : 0.0f;
					float x = look.align == PageAlign::Right ? left : look.align == PageAlign::Center ? left * 0.5f : 0.0f;
					for (std::size_t at = line.from; at < line.to; ++at)
					{
						// Each word on a whole pixel, which square letters need.
						float along = std::round(x);
						for (const Part& part : words[at].parts)
						{
							laid.bits.push_back({ part.text, part.ink, along, std::round(top + tall.ascent), laid.letters.size() - 1, &part != &words[at].parts.front() });
							laid.letters.back() += lettersIn(part.text);
							along += part.wide;
						}
						x += words[at].wide + words[at].space + wider;
					}
					top += tall.height + look.gap;
					laid.height = std::max(laid.height, std::ceil(top - look.gap));
				}
			}
			if (look.height > 0.0f) { laid.height = look.height; }
			return laid;
		}

		// As much of it as has so many letters.
		std::string_view firstLetters(std::string_view text, std::size_t letters)
		{
			std::size_t at = 0;
			for (; at < text.size(); ++at)
			{
				if (beginsLetter(text[at]) && letters-- == 0) { break; }
			}
			return text.substr(0, at);
		}
	}

	void PageLook::nameIt()
	{
		std::ostringstream all;
		all << static_cast<int>(align) << static_cast<int>(method) << (rolls ? "r" : "") << '|' << width << '|' << height << '|' << gap << '|' << apart;
		for (const Ink& ink : inks) { all << '|' << ink.size << ',' << int{ ink.color.r } << ',' << int{ ink.color.g } << ',' << int{ ink.color.b } << ',' << ink.font; }
		key = all.str();
	}

	std::string withoutFirst(const std::string& text, std::size_t paragraphs)
	{
		std::size_t ink = 0;
		std::size_t at = 0;
		for (; at < text.size() && paragraphs > 0; ++at)
		{
			if (text[at] == kInkMark) { ink = inkAfter(text, at++); }
			else if (text[at] == kParagraphMark) { --paragraphs; }
		}
		return (ink > 0 ? inkMark(ink) : std::string{}) + text.substr(std::min(at, text.size()));
	}

	std::string inkMark(std::size_t ink) { return { kInkMark, static_cast<char>(ink + 1) }; }

	std::size_t lettersIn(std::string_view text)
	{
		std::size_t letters = 0;
		for (std::size_t at = 0; at < text.size(); ++at)
		{
			if (text[at] == kInkMark) { ++at; }
			else if (text[at] != ' ' && text[at] != kParagraphMark && beginsLetter(text[at])) { ++letters; }
		}
		return letters;
	}

	std::size_t lettersAlike(std::string_view one, std::string_view other)
	{
		const auto differs = std::mismatch(one.begin(), one.end(), other.begin(), other.end()).first;
		return lettersIn(one.substr(0, static_cast<std::size_t>(differs - one.begin())));
	}

	std::shared_ptr<const PageLaid> layOutPage(const std::string& text, const PageLook& look)
	{
		// One store a thread (a computer thinks on its own), emptied when full.
		thread_local std::unordered_map<std::string, std::shared_ptr<const PageLaid>> kept;
		const std::string key = look.key + '|' + text;
		if (const auto found = kept.find(key); found != kept.end()) { return found->second; }
		if (kept.size() >= 128) { kept.clear(); }
		return kept.emplace(key, std::make_shared<const PageLaid>(layOut(text, look))).first->second;
	}

	Bitmap drawPage(const PageLaid& laid, const PageLook& look, std::size_t page, std::size_t letters, float scale)
	{
		std::vector<PlacedText> placed;
		for (const PageLaid::Bit& bit : laid.bits)
		{
			if (bit.page != page) { continue; }
			const std::string_view shown = firstLetters(bit.text, letters);
			if (shown.empty()) { break; }
			letters -= lettersIn(shown);
			const Ink& ink = look.inks[bit.ink];
			placed.push_back({ std::string(shown), bit.x * scale, bit.baseline * scale, static_cast<float>(ink.size) * scale, ink.color, ink.font });
		}
		return drawPlaced(placed, laid.width * scale, laid.height * scale);
	}

	std::string wordsOnPage(const PageLaid& laid, std::size_t page, std::size_t letters)
	{
		std::string words;
		for (const PageLaid::Bit& bit : laid.bits)
		{
			if (bit.page != page) { continue; }
			const std::string_view shown = firstLetters(bit.text, letters);
			if (shown.empty()) { break; }
			letters -= lettersIn(shown);
			if (!words.empty() && !bit.goesOn) { words += ' '; }
			words += shown;
		}
		return words;
	}
}
