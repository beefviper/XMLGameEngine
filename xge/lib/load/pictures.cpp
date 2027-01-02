// pictures.cpp
// XML Game Engine
// author: beefviper
// date: Nov 15, 2026
//
// Pictures made when the game loads: a sprite's Picture and Bitmap
// (Evaluator::buildPicture), a text's pieces, animation frames and their
// times, flipped copies, palettes in other styles, and where the cells of
// a group laid out in columns and rows go.

#include "load/expr.h"
#include "load/calc.h"
#include "load/check.h"
#include "load/reading.h"
#include "picture/color.h"
#include "engine/keys.h"
#include "load/spelling.h"
#include "picture/outline.h"
#include "picture/font.h"
#include "picture/shapes.h"
#include "picture/svg.h"
#include "play/numbers.h"
#include "audio/wave.h"
#include <algorithm>
#include <array>
#include <cctype>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <functional>
#include <initializer_list>
#include <iterator>
#include <memory>
#include <optional>
#include <set>
#include <sstream>
#include <stdexcept>

namespace xge
{
	namespace
	{
		// A sprite as it is with another style's colors in place of the
		// ones it took from its own (see WrittenSprite::styleChars); its own stay.
		void restyle(WrittenSprite& sprite, const WrittenStyle& style)
		{
			if (sprite.kind == "bitmap" && !sprite.style.empty())
			{
				if (sprite.styleColor && !style.color.empty()) { sprite.color = style.color; }
				for (auto& [character, color] : sprite.bitmapColors)
				{
					if (sprite.styleChars.find(character) == std::string::npos) { continue; }
					const auto drawnWith = character;
					const auto given = std::find_if(style.bitmapColors.begin(), style.bitmapColors.end(), [&](const auto& each) { return each.first == drawnWith; });
					if (given != style.bitmapColors.end()) { color = given->second; }
				}
			}
			for (WrittenSprite& frame : sprite.frames) { restyle(frame, style); }
		}

		// A number in a picture's key, exactly: two keys are the same only
		// when every number in them is.
		std::string keyNumber(float value)
		{
			char text[32];
			const int written = std::snprintf(text, sizeof text, "%.9g", static_cast<double>(value));
			return std::string(text, static_cast<std::size_t>(written));
		}

		std::string colorKey(const Color& color)
		{
			return std::to_string(color.r) + "." + std::to_string(color.g) + "." + std::to_string(color.b) + "." + std::to_string(color.a);
		}

		bool takesStyle(const WrittenSprite& sprite)
		{
			return (sprite.kind == "bitmap" && !sprite.style.empty()) || std::any_of(sprite.frames.begin(), sprite.frames.end(), takesStyle);
		}
	}

	void Evaluator::makePalettes(const std::vector<WrittenObject>& writtenObjects, std::vector<Object>& objects, const std::map<std::string, std::vector<std::string>>& wanted)
	{
		for (Object& object : objects)
		{
			const auto asked = wanted.find(object.name);
			if (asked == wanted.end()) { continue; }
			const auto written = std::find_if(writtenObjects.begin(), writtenObjects.end(), [&](const WrittenObject& each) { return each.name == object.name; });
			if (written == writtenObjects.end()) { continue; }

			const std::string where = "object '" + object.name + "'";
			if (!object.drawn.turnables.empty())
			{
				throw std::runtime_error(where + ": <become style=\"" + asked->second.front() + "\" />: a palette is for a picture that does not turn; it has a <heading>");
			}
			if (!takesStyle(written->sprite) && std::none_of(written->looks.begin(), written->looks.end(), takesStyle)
				&& std::none_of(written->animation.frames.begin(), written->animation.frames.end(), takesStyle))
			{
				throw std::runtime_error(where + ": <become style=\"" + asked->second.front() + "\" />: it has no <bitmap style=\"...\"> whose colors another style could change");
			}
			if (object.looks.all().size() != written->looks.size()) { continue; }

			// As loaded: the colors it starts in, and a reset puts back.
			Object::Palette loaded;
			loaded.looks = object.looks.all();
			loaded.bitmap = object.looks.all().empty() ? object.drawn.bitmap : object.looks.all().front().bitmap;
			if (object.looks.all().empty()) { loaded.animation = object.animation.frames.shows().bitmaps; }
			object.looks.set->palettes.push_back(std::move(loaded));

			for (const std::string& name : asked->second)
			{
				const WrittenStyle& style = *std::find_if(styles.begin(), styles.end(), [&](const WrittenStyle& each) { return each.name == name; });
				const auto restyled = [&](WrittenSprite sprite) { restyle(sprite, style); return sprite; };
				const std::string here = where + " in style '" + name + "'";

				Object::Palette palette;
				palette.name = name;
				if (!object.looks.all().empty())
				{
					palette.looks = object.looks.all();
					for (std::size_t i = 0; i < palette.looks.size(); ++i)
					{
						const WrittenSprite look = restyled(written->looks[i]);
						buildPicture(look, here, &palette.looks[i].bitmap);
						if (!look.frames.empty()) { palette.looks[i].frames.edit().bitmaps = buildAnimationBitmaps(look.frames, here); }
					}
					palette.bitmap = palette.looks.front().bitmap;
				}
				else
				{
					buildPicture(restyled(written->sprite), here, &palette.bitmap);
					if (!object.animation.frames.shows().bitmaps.empty())
					{
						std::vector<WrittenSprite> frames;
						for (const WrittenSprite& frame : written->animation.frames) { frames.push_back(restyled(frame)); }
						palette.animation = buildAnimationBitmaps(frames, here);
					}
				}
				object.looks.set->palettes.push_back(std::move(palette));
			}
		}
	}

	Ink Evaluator::inkFrom(const WrittenSprite::Ink& written, const Ink& own, const std::string& where)
	{
		Ink ink = own;
		if (!(written.size.kind == WrittenValue::Kind::Expression && written.size.text.empty())) { ink.size = static_cast<int>(evaluate(written.size, where)); }
		if (ink.size < 1) { throw std::runtime_error(where + ": the <size> of <style name=\"" + written.style + "\"> is below 1 pixel"); }
		if (!written.color.empty()) { ink.color = colorFromName(written.color); }
		if (!written.font.empty()) { ink.font = written.font; }
		return ink;
	}

	Ink Evaluator::inkOf(const std::string& style, const Ink& own, const std::string& where)
	{
		const auto named = std::find_if(styles.begin(), styles.end(), [&](const WrittenStyle& each) { return each.name == style; });
		return named == styles.end() ? own : inkFrom({ style, named->size, named->color, named->font }, own, where);
	}

	std::shared_ptr<const PageLook> Evaluator::makePage(const WrittenSprite& sprite, const Picture& picture, const std::string& where)
	{
		const std::string here = where + " > <text>";
		auto look = std::make_shared<PageLook>();
		look->inks.push_back({ picture.textSize, colorFromName(sprite.color.empty() ? "white" : sprite.color), textFont(sprite.font) });
		look->apart = static_cast<float>(picture.textSize) * 0.5f;
		for (const WrittenSprite::Ink& written : sprite.inks)
		{
			look->inks.push_back(inkFrom(written, look->inks.front(), here));
		}
		if (sprite.page)
		{
			const auto number = [&](const std::optional<WrittenValue>& value, const char* tag, float otherwise)
			{
				if (!value) { return otherwise; }
				const std::string at = here + " > <page> > <" + tag + ">";
				const float worth = evaluate(*value, at);
				if (!(worth >= 0.0f)) { throw std::runtime_error(at + " is " + formatDisplayNumber(worth) + "; expected 0 or more"); }
				return worth;
			};
			look->align = sprite.page->align;
			look->method = sprite.page->method;
			look->width = number(sprite.page->width, "width", 0.0f);
			look->height = number(sprite.page->height, "height", 0.0f);
			look->gap = number(sprite.page->gap, "gap", 0.0f);
			look->apart = number(sprite.page->apart, "apart", look->apart);
			look->rate = number(sprite.page->rate, "rate", 0.0f);
			look->sound = sprite.page->sound;
			if (look->align == PageAlign::Both && !(look->width > 0.0f)) { throw std::runtime_error(here + " > <page align=\"both\">: has no <width> for its lines to fill"); }
		}
		look->nameIt();
		return look;
	}

	std::vector<TextPiece> Evaluator::textPieces(const WrittenSprite& sprite, const std::string& where, const WrittenObject* self)
	{
		std::vector<TextPiece> pieces;
		for (const WrittenTextPiece& written : sprite.text)
		{
			TextPiece piece;
			piece.kind = written.kind;
			piece.opens = written.opens;
			if (!written.style.empty())
			{
				const auto ink = std::find_if(sprite.inks.begin(), sprite.inks.end(), [&](const WrittenSprite::Ink& each) { return each.style == written.style; });
				piece.ink = static_cast<std::size_t>(ink - sprite.inks.begin()) + 1;
			}
			if (written.kind == WrittenTextPiece::Kind::Words)
			{
				piece.shown = written.words;
				pieces.push_back(std::move(piece));
				continue;
			}
			if (written.kind == WrittenTextPiece::Kind::Place)
			{
				const std::string name = self ? self->name : std::string{};
				const std::size_t point = name.rfind('.');
				if (point == std::string::npos || point + 1 == name.size() || !std::all_of(name.begin() + static_cast<std::ptrdiff_t>(point) + 1, name.end(), [](unsigned char c) { return std::isdigit(c) != 0; }))
				{
					throw std::runtime_error(where + " > <place />: shows which of its group it is, but it is in no <group>");
				}
				piece.shown = name.substr(point + 1);
				pieces.push_back(std::move(piece));
				continue;
			}
			// What is where, by name: known once all of it is made.
			// Nobody, until a talk is on (Talks).
			if (written.kind == WrittenTextPiece::Kind::Speaker)
			{
				pieces.push_back(std::move(piece));
				continue;
			}
			if (written.kind == WrittenTextPiece::Kind::Names)
			{
				piece.names = { Name::of(written.objClass), Name::of(written.object), written.words };
				piece.shown = written.words;
				pieces.push_back(std::move(piece));
				continue;
			}
			// Its own word, as typed so far: shown once the object is made
			// (Game::relabel).
			if (written.kind == WrittenTextPiece::Kind::Word)
			{
				if (!self || (!self->words && !self->entry)) { throw std::runtime_error(where + " > <word />: shows the object's word, but it has no <words> or <entry>"); }
				piece.owner = self->name;
				pieces.push_back(std::move(piece));
				continue;
			}

			if (written.value.kind == WrittenValue::Kind::Expression)
			{
				if (const auto number = engineNumber(written.value.text))
				{
					if (written.value.text == "@scene") { needScenes(where); }
					piece.owner = Name::of(written.value.text);
					piece.choices = written.choices;
					piece.shown = showPiece(written.kind, *number, piece.choices);
					pieces.push_back(std::move(piece));
					continue;
				}
				if (const auto reference = parseVariableReference(written.value.text))
				{
					std::string owner = reference->first;
					if (self && owner == "@self") { owner = self->name; }
					if (self && self->inGroup(owner) && objectVariables.count(self->name + "." + reference->second))
					{
						owner = self->name;
					}
					if (const auto found = objectVariables.find(owner + "." + reference->second); found != objectVariables.end())
					{
						piece.owner = owner;
						piece.variable = reference->second;
						piece.choices = written.choices;
						piece.shown = showPiece(written.kind, found->second, piece.choices);
						pieces.push_back(std::move(piece));
						continue;
					}
					// A live number some objects have (a holder's, a field's) follows
					// it too (a holder's shown 0 until dealt).
					const LivePart* part = livePartNamed(reference->second);
					if (reference->second == "cards" || reference->second == "held" || reference->second == "points" || reference->second == "called" || reference->second == "calling"
						|| reference->second == "pattern" || reference->second == "strength" || reference->second == "odds"
						|| reference->second == "lead" || reference->second == "winner" || reference->second == "tricks" || reference->second == "deadwood"
						|| (part && part->has))
					{
						piece.owner = owner;
						piece.variable = reference->second;
						piece.choices = written.choices;
						piece.shown = showPiece(written.kind, 0.0f, piece.choices);
						pieces.push_back(std::move(piece));
						continue;
					}
				}
			}

			piece.choices = written.choices;
			piece.shown = showPiece(written.kind, evaluate(written.value, where), piece.choices);
			pieces.push_back(std::move(piece));
		}
		return pieces;
	}

	namespace
	{
		// A size that cannot be negative (0 is an object that only holds numbers).
		float atLeastZero(float value, const std::string& where)
		{
			if (value < 0.0f) { throw std::runtime_error(where + " is " + formatDisplayNumber(value) + "; expected a number of pixels, 0 or more"); }
			return value;
		}
	}

	Vector2f drawnUpright(const Picture& picture, const Turnable* turns)
	{
		if (!turns || !turns->picture) { return measureShapeSize(picture); }
		return { static_cast<float>(turns->picture->width), static_cast<float>(turns->picture->height) };
	}

	void makeBodyTurn(WrittenObject& written)
	{
		if (!written.hasBody) { return; }
		if (written.writtenMass && !written.upright && !written.writtenHeading) { written.writtenHeading = WrittenValue::expression("0"); }
		if (!written.writtenHeading) { return; }
		const auto turnRectangle = [](WrittenSprite& sprite)
		{
			if (sprite.kind != "rectangle") { return; }
			const WrittenValue none = WrittenValue::expression("0");
			sprite.polygons = { { { { none, none }, { sprite.width, none }, { sprite.width, sprite.height }, { none, sprite.height } }, sprite.color } };
			sprite.kind = "polygon";
		};
		turnRectangle(written.sprite);
		for (WrittenSprite& look : written.looks) { turnRectangle(look); }
	}

	Picture Evaluator::buildPicture(const WrittenSprite& sprite, const std::string& where,
		PictureId* bitmap, std::shared_ptr<const Turnable>* turnable, const WrittenObject* self)
	{
		const std::string color = sprite.color.empty() ? "white" : sprite.color;
		checkColor(color, where);
		Picture picture;
		picture.color = Name::of(color);

		// Lines, rows of text and SVG drawings are all pictures the engine draws
		// itself, and all go the same way, here, once, when the game loads:
		//   1. read what the file describes (line ends, rows, a part of a drawing);
		//   2. draw it into a Bitmap, the pixels every window backend shows and a
		//      pixel collision tests, so no backend ever draws one itself;
		//   3. flip it, if the sprite says so (a <bitmap> or an <svg>), the two
		//      steps done once for all the sprites that are the same picture;
		//   4. for an object with a <heading>, keep it (a Turnable) to be turned
		//      to whatever heading it faces, and start it at heading 0.
		// The Picture carries only the drawing's size. The one difference is in the
		// turning: lines are kept as lines and drawn again at each heading, which
		// keeps their edges sharp, where a finished picture's pixels are turned.
		if (sprite.kind == "line" || sprite.kind == "polygon" || sprite.kind == "bitmap" || sprite.kind == "svg" || sprite.kind == "cell")
		{
			auto kept = std::make_shared<Turnable>();
			kept->resources = &resources;
			PictureId drawn;

			try
			{
				drawn = drawPicture(sprite, where, color, kept);


				// 4. Kept to be turned, for an object that faces somewhere; heading 0
				// is what it starts as, and the square it turns in is its size.
				if (turnable)
				{
					if (kept->lines.empty()) { kept->picture = drawn; }
					if (!kept->lines.empty() || drawn->width > 0)
					{
						drawn = kept->turned(0);
					}
					*turnable = std::move(kept);
				}
			}
			catch (const std::exception& error)
			{
				// std::invalid_argument is a mistake in the numbers, rows or
				// lines, std::runtime_error an svg file that cannot be read;
				// either way it is the game file that is at fault, so say where.
				throw std::runtime_error(where + ": " + error.what());
			}

			picture.kind = ShapeKind::Line;
			picture.size = { static_cast<float>(drawn->width), static_cast<float>(drawn->height) };
			if (bitmap) { *bitmap = std::move(drawn); }
		}
		else if (sprite.kind == "outline")
		{
			if (turnable) { throw std::runtime_error(where + " > <outline>: does not turn, and its object has a <heading>"); }
			const PictureId alone = drawOutlineOf(sprite, where + " > <outline>");
			picture.kind = ShapeKind::Line;
			picture.size = { static_cast<float>(alone->width), static_cast<float>(alone->height) };
			if (bitmap) { *bitmap = alone; }
		}
		else if (sprite.kind == "circle")
		{
			picture.kind = ShapeKind::Circle;
			picture.radius = atLeastZero(evaluate(sprite.radius, where), where + " > <circle> > <radius>");
		}
		else if (sprite.kind == "rectangle")
		{
			picture.kind = ShapeKind::Rectangle;
			picture.size.x = atLeastZero(evaluate(sprite.width, where), where + " > <rectangle> > <width>");
			picture.size.y = atLeastZero(evaluate(sprite.height, where), where + " > <rectangle> > <height>");
		}
		else if (sprite.kind == "text")
		{
			// Its pieces: fixed labels, numbers shown as the whole numbers they
			// are, with no decimal point, the way someone typing the label
			// would, and letters.
			if (sprite.text.empty() && !sprite.page)
			{
				throw std::runtime_error(where + " > <text>: needs a <content> (a label), a <number>, a <word /> or a <choose>; only a <page> can start with nothing on it, and only a group's text can leave them to its members, rows or cells");
			}
			picture.kind = ShapeKind::Text;
			const float size = evaluate(sprite.size, where);
			if (!(size > 0.0f)) { throw std::runtime_error(where + " > <text> > <size> is " + formatDisplayNumber(size) + "; expected a number of pixels above 0"); }
			picture.textSize = static_cast<int>(size);
			picture.font = Name::of(sprite.font);
			const std::vector<TextPiece> pieces = textPieces(sprite, where, self);
			if (isPage(sprite))
			{
				picture.page = makePage(sprite, picture, where);
				picture.text = joinPage(pieces);
				if (picture.page->rate > 0.0f) { picture.lettersShown = 0; }
			}
			else { picture.text = joinText(pieces); }
		}
		else if (sprite.kind == "image")
		{
			picture.kind = ShapeKind::Image;
			picture.file = Name::of(sprite.path);
			picture.flipHorizontal = sprite.flip == "horizontal";
			picture.flipVertical = sprite.flip == "vertical";
			try
			{
				PictureId file = resources.pictureFile(sprite.path);
				if (picture.flipHorizontal || picture.flipVertical)
				{
					file = resources.picture("file|" + sprite.path + "|" + sprite.flip,
						[&] { return flipBitmap(resources.bitmap(file), picture.flipHorizontal, picture.flipVertical); });
				}
				picture.image = file;
			}
			catch (const std::exception& error) { throw std::runtime_error(where + ": " + error.what()); }
		}
		else if (sprite.kind == "tether")
		{
			// Drawn every frame where its two ends are (drawTethers); until
			// then, one clear pixel.
			const PictureId clear = resources.picture("clear pixel", []
			{
				Bitmap pixel;
				pixel.width = 1;
				pixel.height = 1;
				pixel.rgba.assign(4, 0);
				return pixel;
			});
			picture.kind = ShapeKind::Line;
			picture.size = { 1.0f, 1.0f };
			if (bitmap) { *bitmap = clear; }
		}
		else
		{
			throw std::runtime_error(where + ": unknown shape '" + sprite.kind + "'");
		}

		return picture;
	}


	PictureId Evaluator::drawOutlineOf(const WrittenSprite& sprite, const std::string& where)
	{
		const WrittenOutline& written = sprite.outline.front();
		if (sprite.width.kind == WrittenValue::Kind::Expression && sprite.width.text.empty())
		{
			throw std::runtime_error(where + ": is for a piece of a <map>, whose tile it fills; this is on none");
		}

		// A picture given for a shape, or a pattern: any the engine draws.
		const auto pictureIn = [&](const WrittenSprite& given, const std::string& here)
		{
			PictureId bitmap;
			const Picture picture = buildPicture(given, here, &bitmap);
			if (picture.kind == ShapeKind::Image) { return picture.image; }
			const Color color = colorFromName(picture.color);
			const std::string shape = keyNumber(picture.size.x) + "," + keyNumber(picture.size.y) + "," + keyNumber(picture.radius) + "|" + colorKey(color);
			if (picture.kind == ShapeKind::Circle) { return resources.picture("round|" + shape, [&] { return drawCircle(picture.radius, color); }); }
			if (picture.kind == ShapeKind::Rectangle) { return resources.picture("square|" + shape, [&] { return drawRectangle(picture.size.x, picture.size.y, color); }); }
			if (!bitmap || given.kind == "tether") { throw std::runtime_error(here + ": a <" + given.kind + "> cannot be part of a wall"); }
			return bitmap;
		};

		auto outline = std::make_shared<Outline>();
		outline->objClass = written.objClass;
		OutlineDrawing& drawing = outline->drawing;
		drawing.width = static_cast<int>(std::lround(evaluate(sprite.width, where)));
		drawing.height = static_cast<int>(std::lround(evaluate(sprite.height, where)));
		if (written.margin) { drawing.margin = evaluate(*written.margin, where + " > <margin>"); }
		if (written.radius) { drawing.radius = evaluate(*written.radius, where + " > <radius>"); }
		std::string key = "outline|" + written.objClass + "|" + std::to_string(drawing.width) + "x" + std::to_string(drawing.height)
			+ "|" + keyNumber(drawing.margin) + "|" + keyNumber(drawing.radius);

		for (const WrittenOutline::Band& each : written.bands)
		{
			OutlineBand band;
			band.clear = each.clear;
			if (!each.pattern.empty())
			{
				const PictureId pattern = pictureIn(each.pattern.front(), where);
				band.pattern = *pattern;
				band.thickness = static_cast<float>(pattern->height);
				key += "|pattern " + std::to_string(pattern.index());
			}
			else
			{
				const std::string here = where + (each.clear ? " > <gap>" : " > <band>");
				if (each.thickness)
				{
					band.thickness = evaluate(*each.thickness, here);
					if (!(band.thickness > 0.0f)) { throw std::runtime_error(here + ": is " + formatDisplayNumber(band.thickness) + " thick; expected a number of pixels above 0"); }
				}
				const std::string color = each.color.empty() ? "white" : each.color;
				checkColor(color, here);
				band.color = colorFromName(color);
				key += (each.clear ? "|gap " : "|band ") + keyNumber(band.thickness) + "," + colorKey(band.color);
			}
			drawing.bands.push_back(std::move(band));
		}

		static const std::array<const char*, kOutlineShapes> names{ "alone", "end", "straight", "bend", "tee", "cross", "corner", "side", "middle" };
		for (const auto& [tag, given] : written.shapes)
		{
			const auto shape = std::find(names.begin(), names.end(), tag);
			const PictureId picture = pictureIn(given, where + " > <" + tag + ">");
			outline->shapes[static_cast<std::size_t>(shape - names.begin())] = picture;
			key += "|" + tag + " " + std::to_string(picture.index());
		}
		outline->key = key;

		// Drawn even where the shapes given cover every wall, so that a
		// mistake in it stops the load and not the game.
		try { static_cast<void>(drawOutline(drawing, 0)); }
		catch (const std::exception& error) { throw std::runtime_error(where + ": " + error.what()); }
		const PictureId alone = outline->joined(resources, 0);
		outlines.try_emplace(alone, std::move(outline));
		return alone;
	}

	// buildPicture's steps 1 to 3 for a line, polygon, cell, svg or bitmap:
	// read, drawn into a Bitmap and flipped; a line's segments kept to turn.
	PictureId Evaluator::drawPicture(const WrittenSprite& sprite, const std::string& where, const std::string& color, const std::shared_ptr<Turnable>& kept)
	{
		PictureId drawn;
		// 3. Flipped.
		const auto flipped = [&](Bitmap unflipped)
		{
			return sprite.flip.empty() ? unflipped : flipBitmap(unflipped, sprite.flip == "horizontal", sprite.flip == "vertical");
		};
		if (sprite.kind == "line")
		{
			// 1. The line ends, colours and thicknesses.
			for (const WrittenLine& writtenLine : sprite.lines)
			{
				LineSegment segment;
				segment.x1 = evaluate(writtenLine.from.x, where);
				segment.y1 = evaluate(writtenLine.from.y, where);
				segment.x2 = evaluate(writtenLine.to.x, where);
				segment.y2 = evaluate(writtenLine.to.y, where);
				checkColor(writtenLine.color.empty() ? "white" : writtenLine.color, where + " > <line>");
				segment.color = colorFromName(writtenLine.color.empty() ? "white" : writtenLine.color);
				if (writtenLine.thickness) { segment.thickness = static_cast<int>(std::lround(evaluate(*writtenLine.thickness, where))); }
				if (segment.thickness < 1) { throw std::invalid_argument("a <line> has a <thickness> under 1"); }
				kept->lines.push_back(segment);
			}

			// 2. Drawn, once for every sprite of the same lines. (Kept as
			// lines for turning: see step 4.)
			std::string key = "lines";
			for (const LineSegment& line : kept->lines)
			{
				key += "|" + keyNumber(line.x1) + "," + keyNumber(line.y1) + "," + keyNumber(line.x2) + "," + keyNumber(line.y2)
					+ "," + std::to_string(line.thickness) + "," + colorKey(line.color);
			}
			drawn = drawOnce(key, [&] { return rasterizeLines(kept->lines); });
			kept->key = key;
		}
		else if (sprite.kind == "polygon")
		{
			// 1. The corners and colours; 2. drawn, filled. Turned as a
			// finished picture, pixel by pixel, and holed as one.
			std::vector<FilledPolygon> polygons;
			for (const WrittenPolygon& writtenPolygon : sprite.polygons)
			{
				FilledPolygon polygon;
				for (const WrittenVector2& point : writtenPolygon.points)
				{
					polygon.points.emplace_back(evaluate(point.x, where), evaluate(point.y, where));
				}
				checkColor(writtenPolygon.color.empty() ? "white" : writtenPolygon.color, where + " > <polygon>");
				polygon.color = colorFromName(writtenPolygon.color.empty() ? "white" : writtenPolygon.color);
				polygons.push_back(std::move(polygon));
			}
			std::string key = "polygons";
			for (const FilledPolygon& polygon : polygons)
			{
				key += "|" + colorKey(polygon.color);
				for (const auto& [x, y] : polygon.points) { key += ";" + keyNumber(x) + "," + keyNumber(y); }
			}
			drawn = drawOnce(key, [&] { return rasterizePolygons(polygons); });
			kept->key = key;
		}
		else if (sprite.kind == "cell")
		{
			// 1. Which sheet, which cell or part of it, at what size.
			const auto sheet = std::find_if(sheets.begin(), sheets.end(), [&](const Sheet& each) { return each.name == sprite.sheet; });
			if (sheet == sheets.end()) { throw std::invalid_argument("<cell sheet=\"" + sprite.sheet + "\">: the game has no <sheet name=\"" + sprite.sheet + "\">"); }
			const auto given = [](const WrittenValue& value) { return !(value.kind == WrittenValue::Kind::Expression && value.text.empty()); };
			SheetCell cell;
			std::string key = "cell|" + sheet->name + "|";
			if (sprite.svgRegion)
			{
				cell.free = true;
				cell.x = evaluate(sprite.svgRegion->x, where);
				cell.y = evaluate(sprite.svgRegion->y, where);
				cell.width = evaluate(sprite.svgRegion->width, where);
				cell.height = evaluate(sprite.svgRegion->height, where);
				key += keyNumber(cell.x) + "," + keyNumber(cell.y) + "," + keyNumber(cell.width) + "," + keyNumber(cell.height);
			}
			else
			{
				cell.column = given(sprite.column) ? static_cast<int>(std::lround(evaluate(sprite.column, where))) : 1;
				cell.row = given(sprite.row) ? static_cast<int>(std::lround(evaluate(sprite.row, where))) : 1;
				key += std::to_string(cell.column) + "/" + std::to_string(cell.row);
			}
			const bool sized = given(sprite.width) && given(sprite.height);
			const int toWidth = sized ? static_cast<int>(std::lround(evaluate(sprite.width, where))) : 0;
			const int toHeight = sized ? static_cast<int>(std::lround(evaluate(sprite.height, where))) : 0;
			const float cellScale = sprite.scale ? evaluate(*sprite.scale, where) : 1.0f;
			key += sized ? "|" + std::to_string(toWidth) + "x" + std::to_string(toHeight) : "|*" + keyNumber(cellScale);
			key += "|" + sprite.flip;

			// 2. Cut, once for every sprite of the same cell and size (a
			// a pack's items, a group's members), from the sheet's picture,
			// opened once while the game loads.
			drawn = drawOnce(key, [&]
			{
				const SheetPicture& opened = resources.sheet(*sheet);
				const SheetPart part = opened.partOf(cell);
				return flipped(sized ? opened.cut(part, toWidth, toHeight) : opened.cut(part, cellScale));
			});
			kept->key = key;
		}
		else if (sprite.kind == "svg")
		{
			// 1. The part of the drawing, and how many pixels to a unit.
			SvgRegion region;
			float svgScale = 1.0f;
			if (sprite.svgRegion)
			{
				region = { evaluate(sprite.svgRegion->x, where), evaluate(sprite.svgRegion->y, where),
					evaluate(sprite.svgRegion->width, where), evaluate(sprite.svgRegion->height, where) };
				if (region.isWhole()) { throw std::invalid_argument("an svg's <width> and <height> must both be above 0"); }
			}
			if (sprite.scale) { svgScale = evaluate(*sprite.scale, where); }

			// 2. Drawn by lunasvg (picture/svg.cpp), once for every sprite that
			// takes the same part at the same scale (a group's cells).
			std::string key = "svg|" + sprite.path + "|" + keyNumber(region.x) + "," + keyNumber(region.y) + ","
				+ keyNumber(region.width) + "," + keyNumber(region.height) + "|" + keyNumber(svgScale) + "|" + sprite.flip;
			for (const std::string& hide : sprite.svgHide) { key += "|" + hide; }
			drawn = drawOnce(key, [&] { return flipped(rasterizeSvg(sprite.path, region, svgScale, sprite.svgHide)); });
			kept->key = key;
		}
		else
		{
			// 1. The rows, and how many pixels to a character.
			const int rowsScale = sprite.scale ? static_cast<int>(std::lround(evaluate(*sprite.scale, where))) : 1;

			// 2. Drawn, once for every sprite of the same rows, scale and
			// colors (a group's cells).
			std::map<char, Color> inks;
			std::string key = "rows|" + std::to_string(rowsScale) + "|" + color + "|" + sprite.flip;
			for (const auto& [character, ink] : sprite.bitmapColors)
			{
				checkColor(ink, where + " > <color char=\"" + std::string(1, character) + "\">");
				inks[character] = colorFromName(ink);
				key += std::string("|") + character + "=" + ink;
			}
			for (const std::string& row : sprite.bitmapRows) { key += "|" + row; }
			if (!sprite.solid.empty()) { key += "|solid=" + sprite.solid; }
			drawn = drawOnce(key, [&] { return flipped(rasterizeRows(sprite.bitmapRows, rowsScale, colorFromName(color), inks, sprite.solid)); });
			kept->key = key;
		}
		return drawn;
	}
	std::vector<PictureId> Evaluator::buildAnimationBitmaps(const std::vector<WrittenSprite>& frames, const std::string& where,
		std::vector<std::shared_ptr<const Turnable>>* turnables)
	{
		std::vector<PictureId> pictures;

		for (std::size_t i = 0; i < frames.size(); ++i)
		{
			const WrittenSprite& frame = frames[i];
			const std::string here = where + " > frame " + std::to_string(i + 1)
				+ (frame.name.empty() ? std::string{} : " (\"" + frame.name + "\")");

			if (frame.kind != "bitmap" && frame.kind != "svg" && frame.kind != "line" && frame.kind != "cell")
			{
				throw std::runtime_error(here + ": a frame must be a <bitmap>, an <svg>, a sheet's <cell> or a drawing of <line>s, not a <" + frame.kind + ">");
			}

			PictureId picture;
			std::shared_ptr<const Turnable> turnable;
			buildPicture(frame, here, &picture, turnables ? &turnable : nullptr);

			if (i > 0)
			{
				if (picture->width != pictures.front()->width || picture->height != pictures.front()->height)
				{
					throw std::runtime_error(here + ": is " + std::to_string(picture->width) + " by " + std::to_string(picture->height)
						+ " pixels, but frame 1 is " + std::to_string(pictures.front()->width) + " by " + std::to_string(pictures.front()->height)
						+ "; the frames of an animation must all be the same size");
				}
			}

			pictures.push_back(std::move(picture));
			if (turnables) { turnables->push_back(std::move(turnable)); }
		}

		return pictures;
	}

	float Evaluator::animationSecondsOf(const WrittenValue& interval, const std::string& where)
	{
		// A live one may read its own object's numbers, not made yet: it is
		// timed as the game starts, before anything is drawn (Game::follow).
		if (interval.live) { return 0.0f; }

		const float seconds = evaluate(interval, where + " > <seconds>");
		if (!(seconds > 0.0f))
		{
			throw std::runtime_error(where + " > <seconds> is " + std::to_string(seconds) + "; expected a number of seconds above 0");
		}
		return seconds;
	}

	std::vector<float> Evaluator::animationTimesOf(const std::vector<WrittenValue>& times, float fallback, const std::string& where)
	{
		std::vector<float> frames;
		for (std::size_t i = 0; i < times.size(); ++i)
		{
			frames.push_back(frameTimeGiven(times[i])
				? animationSecondsOf(times[i], where + " > <frame> " + std::to_string(i + 1))
				: fallback);
		}
		return frames;
	}

	std::vector<std::vector<Command>> Evaluator::frameCommandsOf(const std::vector<std::vector<WrittenCommand>>& frames, const std::string& where)
	{
		std::vector<std::vector<Command>> made;
		for (std::size_t i = 0; i < frames.size(); ++i)
		{
			made.push_back(processCommands(frames[i], where + " > <frame> " + std::to_string(i + 1)));
		}
		return made;
	}

	namespace
	{
		// A picture's size where cells are laid out: a text counts as no size,
		// so rows of text are spaced by their <padding> alone, top to top (lines
		// of words), and each sits at its place's top left; a shape is as
		// written, not rounded.
		Vector2f layoutSize(const Picture& picture)
		{
			return picture.kind == ShapeKind::Text ? Vector2f{} : measureShapeSize(picture);
		}
	}

	std::map<std::string, Vector2f> Evaluator::layOutCells(const std::vector<WrittenObject>& writtenObjects,
		const std::map<std::string, Picture>& pictures)
	{
		// Each group's cells by row, in the order they were read: a row's
		// columns left to right.
		std::map<std::string, std::map<int, std::vector<const WrittenObject*>>> groups;
		for (const WrittenObject& writtenObject : writtenObjects)
		{
			if (writtenObject.cell.column > 0) { groups[writtenObject.groupName][writtenObject.cell.row].push_back(&writtenObject); }
		}

		std::map<std::string, Vector2f> offsets;

		// What a <map> placed: in the middle of its tile, counted from the
		// map's top left, which is the object's own <position>.
		for (const WrittenObject& writtenObject : writtenObjects)
		{
			if (writtenObject.cell.mapColumn == 0) { continue; }
			const std::string where = "object '" + writtenObject.name + "' (on map '" + writtenObject.cell.map + "')";
			const Vector2f tile{ evaluate(writtenObject.cell.tileWidth, where + " > <tile> > <width>"), evaluate(writtenObject.cell.tileHeight, where + " > <tile> > <height>") };
			if (!(tile.x > 0.0f) || !(tile.y > 0.0f)) { throw std::runtime_error(where + ": a <tile> is " + formatDisplayNumber(tile.x) + " by " + formatDisplayNumber(tile.y) + "; both have to be above 0"); }
			// By its first look; one that starts showing none (a cherry that
			// comes later) by its largest, so it shows in the middle when it comes.
			Vector2f own = layoutSize(pictures.at(writtenObject.name));
			if (own == Vector2f{})
			{
				for (const WrittenSprite& look : writtenObject.looks)
				{
					const Vector2f size = layoutSize(buildPicture(look, where, nullptr, nullptr, &writtenObject));
					own = { std::max(own.x, size.x), std::max(own.y, size.y) };
				}
			}
			using Between = WrittenCell::Between;
			const float across = static_cast<float>(writtenObject.cell.mapColumn - 1) + (writtenObject.cell.between == Between::Right ? 0.5f : 0.0f)
				+ (writtenObject.cell.hex ? 0.5f * static_cast<float>(writtenObject.cell.mapRow - 1) : 0.0f);
			const float down = static_cast<float>(writtenObject.cell.mapRow - 1) + (writtenObject.cell.between == Between::Down ? 0.5f : 0.0f);
			offsets[writtenObject.name] = { across * tile.x + (tile.x - own.x) / 2.0f, down * tile.y + (tile.y - own.y) / 2.0f };
		}

		for (const auto& [group, rows] : groups)
		{
			float top = 0.0f;
			float above = 0.0f; // the height of the row above
			for (const auto& [row, cells] : rows)
			{
				const WrittenObject& first = *cells.front();
				const std::string where = "object '" + first.name + "'";

				// The slot is the row's sprite, so a cell with a sprite of its
				// own of another size sits in the middle of the place its row
				// gives it.
				const Picture slotPicture = buildPicture(first.cell.slot, where, nullptr, nullptr, &first);
				const Vector2f slot = layoutSize(slotPicture);

				if (row > rows.begin()->first) { top += above + evaluate(first.cell.gapAbove, where); }
				above = slot.y;

				float left = 0.0f;
				for (const WrittenObject* cell : cells)
				{
					const std::string here = "object '" + cell->name + "'";
					if (cell->cell.column > 1) { left += slot.x + evaluate(cell->cell.gapBefore, here); }

					const Vector2f own = layoutSize(pictures.at(cell->name));
					// A <slope>: each column that much lower than the one before.
					const float drop = cell->cell.drop.text.empty() && cell->cell.drop.kind == WrittenValue::Kind::Expression ? 0.0f
						: evaluate(cell->cell.drop, here + " > <slope>") * static_cast<float>(cell->cell.column - 1);
					offsets[cell->name] = { left + (slot.x - own.x) / 2.0f, top + drop + (slot.y - own.y) / 2.0f };
				}
			}
		}

		return offsets;
	}
}
