// font.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#include "picture/font.h"

#include "engine/package.h"
#include "picture/embedded.h"
#include "game/warning.h"

#include <plutovg.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <limits>
#include <map>
#include <memory>
#include <mutex>
#include <optional>
#include <stdexcept>
#include <utility>
#include <vector>

namespace xge
{
	namespace
	{
		std::string_view asText(const unsigned char* bytes, std::size_t size)
		{
			return { reinterpret_cast<const char*>(bytes), size };
		}
	}

	const std::array<EngineFont, 2>& engineFonts()
	{
		static const std::array<EngineFont, 2> fonts{ {
			{ "@smooth", "tuffy.ttf", asText(embedded::smooth, embedded::smoothSize), {}, {} },
			{ "@pixel", "pressstart2p.ttf", asText(embedded::pixel, embedded::pixelSize),
				"pressstart2p-ofl.txt", asText(embedded::pixelLicence, embedded::pixelLicenceSize) },
		} };
		return fonts;
	}

	const std::string& textFont(const std::string& font)
	{
		static const std::string standard{ engineFonts().front().name };
		return font.empty() ? standard : font;
	}

	namespace
	{
		struct FaceCloser
		{
			void operator()(plutovg_font_face_t* face) const noexcept { plutovg_font_face_destroy(face); }
		};

		using Face = std::unique_ptr<plutovg_font_face_t, FaceCloser>;

		// Every font opened, by its name, kept for the life of the program;
		// null for a file that could not be opened (said once). The lock
		// covers the faces too: plutovg fills a face's glyph cache as it reads.
		std::mutex facesLock;
		std::map<std::string, Face> faces;

		// The face reads its glyphs from the font's bytes as it needs them: the
		// engine's own are always there, and a file's are kept with the face.
		Face openFace(const std::string& font)
		{
			for (const EngineFont& own : engineFonts())
			{
				if (own.name == font)
				{
					return Face(plutovg_font_face_load_from_data(own.bytes.data(), static_cast<unsigned int>(own.bytes.size()), 0, nullptr, nullptr));
				}
			}
			std::optional<std::string> read = wholeFile(font);
			if (!read) { return nullptr; }
			auto* bytes = new std::string(std::move(*read));
			return Face(plutovg_font_face_load_from_data(bytes->data(), static_cast<unsigned int>(bytes->size()), 0,
				[](void* kept) { delete static_cast<std::string*>(kept); }, bytes));
		}

		plutovg_font_face_t* faceFor(const std::string& font)
		{
			auto found = faces.find(font);
			if (found == faces.end())
			{
				found = faces.emplace(font, openFace(font)).first;
				if (!found->second) { warn("failed to load font: ", font, " - drawing its text with the engine's smooth font instead"); }
			}
			if (found->second) { return found->second.get(); }
			if (font == textFont({})) { throw std::logic_error("the engine's own font does not open"); }
			return faceFor(textFont({}));
		}

		// The text's lines, each its characters as Unicode code points: '\n'
		// starts a line, '\r' is dropped and a tab is a space.
		std::vector<std::vector<plutovg_codepoint_t>> codepointLines(const std::string& text)
		{
			std::vector<std::vector<plutovg_codepoint_t>> lines(1);
			plutovg_text_iterator_t it;
			plutovg_text_iterator_init(&it, text.data(), static_cast<int>(text.size()), PLUTOVG_TEXT_ENCODING_UTF8);
			while (plutovg_text_iterator_has_next(&it))
			{
				const plutovg_codepoint_t codepoint = plutovg_text_iterator_next(&it);
				if (codepoint == '\n') { lines.emplace_back(); }
				else if (codepoint == '\t') { lines.back().push_back(' '); }
				else if (codepoint != '\r') { lines.back().push_back(codepoint); }
			}
			return lines;
		}
	}

	namespace
	{
		// The surface's pixels, and the surface gone.
		void takePixels(plutovg_surface_t* surface, Bitmap& bitmap)
		{
			bitmap.rgba.resize(static_cast<std::size_t>(bitmap.width) * static_cast<std::size_t>(bitmap.height) * 4);
			plutovg_convert_argb_to_rgba(bitmap.rgba.data(), plutovg_surface_get_data(surface), bitmap.width, bitmap.height, plutovg_surface_get_stride(surface));
			plutovg_surface_destroy(surface);
		}
	}

	Bitmap drawText(const std::string& text, int size, const Color& color, const std::string& font)
	{
		std::lock_guard<std::mutex> hold(facesLock);
		plutovg_font_face_t* face = faceFor(font);

		const float em = static_cast<float>(size);
		float ascent = 0.0f;
		float descent = 0.0f;
		float gap = 0.0f;
		plutovg_font_face_get_metrics(face, em, &ascent, &descent, &gap, nullptr);
		const float lineHeight = ascent - descent + gap;

		// The box the ink covers, with each line's baseline at y = line *
		// lineHeight; a space or other glyph with no ink still counts across.
		const auto lines = codepointLines(text);
		float left = std::numeric_limits<float>::max();
		float top = left;
		float right = std::numeric_limits<float>::lowest();
		float bottom = right;
		for (std::size_t line = 0; line < lines.size(); ++line)
		{
			const float baseline = static_cast<float>(line) * lineHeight;
			float pen = 0.0f;
			for (const plutovg_codepoint_t codepoint : lines[line])
			{
				float advance = 0.0f;
				plutovg_rect_t ink{};
				plutovg_font_face_get_glyph_metrics(face, em, codepoint, &advance, nullptr, &ink);
				if (ink.w > 0.0f && ink.h > 0.0f)
				{
					left = std::min(left, pen + ink.x);
					right = std::max(right, pen + ink.x + ink.w);
					top = std::min(top, baseline + ink.y);
					bottom = std::max(bottom, baseline + ink.y + ink.h);
				}
				else
				{
					left = std::min(left, pen);
					right = std::max(right, pen + advance);
				}
				pen += advance;
			}
		}

		Bitmap bitmap;
		if (right <= left) { return bitmap; }
		if (bottom <= top) { top = 0.0f; bottom = 1.0f; }   // spaces alone: one clear row
		// An edge within a 64th of a pixel of a whole one is on it: a font's
		// units seldom divide into pixels exactly.
		constexpr float slack = 1.0f / 64.0f;
		const float x0 = std::floor(left + slack);
		const float y0 = std::floor(top + slack);
		const double wide = static_cast<double>(std::max(1.0f, std::ceil(right - slack) - x0));
		const double high = static_cast<double>(std::max(1.0f, std::ceil(bottom - slack) - y0));
		refusePictureSize(wide, high, "a text");
		bitmap.width = static_cast<int>(wide);
		bitmap.height = static_cast<int>(high);

		plutovg_surface_t* surface = plutovg_surface_create(bitmap.width, bitmap.height);
		plutovg_canvas_t* canvas = plutovg_canvas_create(surface);
		plutovg_canvas_set_font(canvas, face, em);
		plutovg_canvas_set_rgba(canvas, color.r / 255.0f, color.g / 255.0f, color.b / 255.0f, color.a / 255.0f);
		for (std::size_t line = 0; line < lines.size(); ++line)
		{
			float pen = -x0;
			const float baseline = static_cast<float>(line) * lineHeight - y0;
			for (const plutovg_codepoint_t codepoint : lines[line])
			{
				pen += plutovg_canvas_add_glyph(canvas, codepoint, pen, baseline);
			}
		}
		plutovg_canvas_fill(canvas);
		plutovg_canvas_destroy(canvas);

		takePixels(surface, bitmap);
		return bitmap;
	}

	LineMeasure measureLine(int size, const std::string& font)
	{
		std::lock_guard<std::mutex> hold(facesLock);
		float ascent = 0.0f;
		float descent = 0.0f;
		float gap = 0.0f;
		plutovg_font_face_get_metrics(faceFor(font), static_cast<float>(size), &ascent, &descent, &gap, nullptr);
		return { ascent, ascent - descent + gap };
	}

	float measureAcross(const std::string& text, int size, const std::string& font)
	{
		std::lock_guard<std::mutex> hold(facesLock);
		plutovg_font_face_t* face = faceFor(font);
		float across = 0.0f;
		const auto lines = codepointLines(text);
		for (const plutovg_codepoint_t codepoint : lines.front())
		{
			float advance = 0.0f;
			plutovg_rect_t ink{};
			plutovg_font_face_get_glyph_metrics(face, static_cast<float>(size), codepoint, &advance, nullptr, &ink);
			across += advance;
		}
		return across;
	}

	Bitmap drawPlaced(const std::vector<PlacedText>& texts, float width, float height)
	{
		Bitmap bitmap;
		const double wide = static_cast<double>(std::max(1.0f, std::ceil(width)));
		const double high = static_cast<double>(std::max(1.0f, std::ceil(height)));
		refusePictureSize(wide, high, "a text");
		bitmap.width = static_cast<int>(wide);
		bitmap.height = static_cast<int>(high);

		std::lock_guard<std::mutex> hold(facesLock);
		plutovg_surface_t* surface = plutovg_surface_create(bitmap.width, bitmap.height);
		plutovg_canvas_t* canvas = plutovg_canvas_create(surface);
		for (const PlacedText& each : texts)
		{
			plutovg_canvas_set_font(canvas, faceFor(each.font), each.size);
			plutovg_canvas_set_rgba(canvas, each.color.r / 255.0f, each.color.g / 255.0f, each.color.b / 255.0f, each.color.a / 255.0f);
			float pen = each.x;
			const auto lines = codepointLines(each.text);
			for (const plutovg_codepoint_t codepoint : lines.front()) { pen += plutovg_canvas_add_glyph(canvas, codepoint, pen, each.baseline); }
			plutovg_canvas_fill(canvas);
		}
		plutovg_canvas_destroy(canvas);
		takePixels(surface, bitmap);
		return bitmap;
	}
}
