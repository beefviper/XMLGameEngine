// object.cpp
// XML Game Engine
// author: beefviper
// date: Sept 18, 2020

#include "game/object.h"
#include "game/parts.h"
#include "game/states.h"
#include "play/sums.h"
#include "verbs/verb.h"

#include "picture/color.h"
#include "picture/font.h"
#include "picture/image.h"
#include "picture/shapes.h"

#include "game/random.h"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <functional>
#include <memory>
#include <set>
#include <stdexcept>
#include <string>
#include <string_view>
#include <unordered_map>

namespace xge
{
	std::string Object::tagOfAction(const std::string& name)
	{
		if (name == entryDone.str()) { return "<entry> > <done>"; }
		if (name == choiceChosen.str()) { return "<chosen>"; }
		if (!name.starts_with("@told")) { return "<action name=\"" + name + "\">"; }
		return name == toldOf({}) ? "<told>" : "<told deed=\"" + name.substr(toldOf({}).size() + 1) + "\">";
	}

	std::string showPiece(TextPieceKind kind, float value, const std::vector<std::string>& choices)
	{
		if (kind == WrittenTextPiece::Kind::Choice)
		{
			if (choices.empty()) { return {}; }
			const long last = static_cast<long>(choices.size()) - 1;
			return choices[static_cast<std::size_t>(std::clamp(std::lround(std::floor(value)), 0L, last))];
		}
		return formatDisplayNumber(value);
	}

	std::string Object::Word::rest() const
	{
		const auto keep = static_cast<std::size_t>(std::clamp(std::lround(left), 0L, static_cast<long>(word.size())));
		return word.substr(word.size() - keep);
	}

	void Object::Word::draw()
	{
		if (!list) { hold({}); return; }
		const auto pick = static_cast<std::size_t>(std::floor(randomBetween(0.0f, static_cast<float>(list->size()))));
		hold((*list)[std::min(pick, list->size() - 1)]);
	}

	void Object::Word::hold(const std::string& next)
	{
		word = next;
		length = static_cast<float>(word.size());
		left = length;
	}

	std::string joinText(const std::vector<TextPiece>& pieces)
	{
		std::string text;
		for (std::size_t i = 0; i < pieces.size(); ++i)
		{
			if (i > 0) { text += ' '; }
			text += pieces[i].shown;
		}
		return text;
	}

	std::string joinPage(const std::vector<TextPiece>& pieces)
	{
		std::string text;
		std::size_t ink = 0;
		for (std::size_t i = 0; i < pieces.size(); ++i)
		{
			const TextPiece& piece = pieces[i];
			const bool closes = !piece.shown.empty() && std::string_view(".,;:!?)").find(piece.shown.front()) != std::string_view::npos;
			if (i > 0 && piece.opens) { text += kParagraphMark; }
			else if (i > 0 && !closes) { text += ' '; }
			if (piece.ink != ink) { text += inkMark(piece.ink); }
			ink = piece.ink;
			for (const char each : piece.shown) { text += std::isspace(static_cast<unsigned char>(each)) ? ' ' : each; }
		}
		return text;
	}

	std::vector<std::string> Object::hitboxNames() const
	{
		std::vector<std::string> names;
		const auto add = [&](const std::vector<Hitbox>& boxes)
		{
			for (const Hitbox& hitbox : boxes)
			{
				if (!hitbox.name.empty() && std::find(names.begin(), names.end(), hitbox.name) == names.end()) { names.push_back(hitbox.name); }
			}
		};
		add(hitboxes());
		for (const std::vector<Hitbox>& frame : animation.frames.shows().hitboxes) { add(frame); }
		for (const Look& each : looks.all())
		{
			for (const std::vector<Hitbox>& frame : each.frames.shows().hitboxes) { add(frame); }
		}
		return names;
	}

	Name Object::lookName() const
	{
		return looks.all().empty() ? Name{} : looks.all()[looks.shown].name;
	}

	void Object::showLook(std::size_t index)
	{
		if (index >= looks.all().size())
		{
			return;
		}

		// The looks.shown to go back to when a looks.shown that plays once ends.
		if (index != looks.shown && looks.shown < looks.all().size() && !looks.all()[looks.shown].frames.shows().once) { animation.lookBefore = looks.shown; }
		looks.shown = index;
		drawn.picture = looks.all()[index].picture;
		drawn.bitmap = looks.all()[index].bitmap;
		drawn.outline = looks.all()[index].outline;
		animation.frames = looks.all()[index].frames;
		animation.done = false;
		animation.elapsed = 0.0;
		animation.index = 0;
		// Turned to the way it faces: its own pictures to turn from now on.
		if (!looks.all()[index].turnables.empty())
		{
			drawn.turnables = looks.all()[index].turnables;
			drawn.turnedDegrees = -1;
			showHeading();
		}
		drawn.visualDirty = true;
		// The new look is the size it is now, not at the next draw: what the
		// edges, touches and card layout of this frame look at.
		size = pictureSize();
	}

	void Object::wearPalette(std::size_t index)
	{
		if (index >= looks.set->palettes.size() || index == looks.worn)
		{
			return;
		}

		looks.worn = index;
		const Palette& worn = looks.set->palettes[index];
		const double elapsed = animation.elapsed;
		const std::size_t at = animation.index;
		if (looks.all().empty())
		{
			animation.frames.edit().bitmaps = worn.animation;
			drawn.bitmap = worn.bitmap;
		}
		else
		{
			showLook(looks.shown);
		}
		if (!animation.frames.shows().bitmaps.empty())
		{
			animation.elapsed = elapsed;
			animation.index = at % animation.frames.shows().bitmaps.size();
			showAnimationFrame();
		}
		drawn.visualDirty = true;
	}

	bool Object::pictureTouchesAt(int x, int y) const noexcept
	{
		if (!drawn.turnables.empty()) { return drawn.turned.touchesAt(x, y); }
		return drawn.bitmap && drawn.bitmap->touchesAt(mirror.flipped ? drawn.bitmap->width - 1 - x : x, y);
	}

	const Turnable* Object::turningDrawing() const noexcept
	{
		return drawn.turnables.empty() ? nullptr : drawn.turnables[drawn.turnedFrame].get();
	}

	void Object::faceMirror()
	{
		if (!mirror.on) { return; }
		mirror.flipped = mirror.goingLeft == (mirror.way == Direction::Left);
	}

	bool addEdgeRule(WrittenCollisionData& collisions, const std::string& edges, const std::vector<WrittenCommand>& commands,
		const std::string& sprite, const std::string& unlessClass, const WrittenCondition& check, int line)
	{
		const bool all = edges == "all";
		const bool vertical = all || edges == "vertical";
		const bool horizontal = all || edges == "horizontal";
		bool any = false;
		for (const auto& [edge, named] : { std::pair{ Edge::Top, vertical || edges == "top" }, std::pair{ Edge::Bottom, vertical || edges == "bottom" },
			std::pair{ Edge::Left, horizontal || edges == "left" }, std::pair{ Edge::Right, horizontal || edges == "right" } })
		{
			if (!named) { continue; }
			any = true;
			EdgeRules<WrittenCommand>& rules = collisions.edges[edgeIndex(edge)];
			if (!commands.empty())
			{
				rules.guards.push_back(EdgeGuard{ rules.commands.size(), commands.size(), sprite, unlessClass, check, std::nullopt, line });
			}
			rules.commands.insert(rules.commands.end(), commands.begin(), commands.end());
		}
		return any;
	}

	namespace
	{
		WrittenValue operationOf(const char* op, std::vector<WrittenValue> values);

		// The value that many times over (itself, once).
		WrittenValue timesWhole(const WrittenValue& value, int times)
		{
			return times == 1 ? value : operationOf("multiply", { value, WrittenValue::expression(std::to_string(times)) });
		}
	}

	std::vector<std::pair<std::size_t, std::size_t>> tilesOf(const WrittenMap& map, char character)
	{
		std::vector<std::pair<std::size_t, std::size_t>> tiles;
		for (std::size_t row = 0; row < map.rows.size(); ++row)
		{
			for (std::size_t column = 0; column < map.rows[row].size(); ++column)
			{
				if (map.rows[row][column] == character) { tiles.emplace_back(column, row); }
			}
		}
		return tiles;
	}

	void placeOnMap(WrittenObject& object, const WrittenMap& map, std::size_t column, std::size_t row, char character)
	{
		object.cell.character = character;
		object.writtenPosition = map.position;
		object.cell.map = map.name;
		// A cell of several tiles is the tile the object knows.
		object.cell.mapColumn = static_cast<int>(column) / map.cellWidth + 1;
		object.cell.mapRow = static_cast<int>(row) / map.cellHeight + 1;
		object.cell.mapColumns = map.across() / map.cellWidth;
		object.cell.mapRows = map.down() / map.cellHeight;
		object.cell.cells = map.cells;
		object.cell.checks = map.checks;
		object.cell.tileWidth = timesWhole(map.tileWidth, map.cellWidth);
		object.cell.tileHeight = timesWhole(map.tileHeight, map.cellHeight);
		object.cell.stack = std::max(map.cellWidth, map.cellHeight);
		object.cell.stackAcross = map.cellWidth > 1;
		object.cell.hex = map.hex;
		object.cell.gaps = map.gaps;
		object.cell.edges = map.edges;
		object.cell.views = map.views;
		// An outline fills the tile it is on.
		const auto fillTile = [&](WrittenSprite& sprite)
		{
			if (sprite.outline.empty()) { return; }
			if (map.hex || map.cellWidth > 1 || map.cellHeight > 1)
			{
				throw std::runtime_error("object '" + object.name + "': an <outline> is for a map of single square tiles, and map '" + map.name + "' has " + (map.hex ? "hexagons" : "cells of several tiles"));
			}
			sprite.width = object.cell.tileWidth;
			sprite.height = object.cell.tileHeight;
		};
		fillTile(object.sprite);
		for (WrittenSprite& look : object.looks) { fillTile(look); }
		if (std::find(object.outerGroups.begin(), object.outerGroups.end(), map.name) == object.outerGroups.end())
		{
			object.outerGroups.insert(object.outerGroups.begin(), map.name);
		}
	}

	bool startOnMap(WrittenObject& object, const WrittenMap& map, char character)
	{
		const auto tiles = tilesOf(map, character);
		if (tiles.size() == 1)
		{
			placeOnMap(object, map, tiles.front().first, tiles.front().second, character);
			return true;
		}
		return false;
	}

	void waitOnMap(WrittenObject& object, const WrittenMap& map, char character)
	{
		placeOnMap(object, map, 0, 0, character);
		object.exists = false;
	}

	WrittenObject mapHolder(const WrittenMap& map)
	{
		WrittenObject holder;
		holder.name = map.name + ".cells";
		holder.sprite = nothingSprite();
		holder.isDrawn = false;
		holder.writtenVelocity = { WrittenValue::expression("0"), WrittenValue::expression("0") };
		waitOnMap(holder, map);
		return holder;
	}

	void pickShapePieces(std::vector<WrittenObject>& objects, std::size_t first)
	{
		for (std::size_t i = first; i < objects.size(); ++i)
		{
			WrittenObject& shape = objects[i];
			for (const std::string& row : shape.shapeRows)
			{
				for (const char character : row)
				{
					if (shape.shapePieces.count(character)) { continue; }
					std::vector<const WrittenObject*> found;
					for (std::size_t j = first; j < objects.size(); ++j)
					{
						const WrittenObject& piece = objects[j];
						if (piece.cell.character == character && piece.cell.map == shape.cell.map) { found.push_back(&piece); }
					}
					if (found.empty()) { continue; }
					const WrittenObject& piece = *found.front();
					if (found.size() == 1 || piece.exists)
					{
						shape.shapePieces[character] = !piece.exists || piece.groupName.empty() ? piece.name : piece.groupName;
						continue;
					}
					// Several waiting pieces (a group's inner groups, each a
					// jewel): the innermost group around them all, which a
					// spawn takes one member of at random.
					std::vector<std::string> shared = piece.outerGroups;
					for (const WrittenObject* other : found)
					{
						std::size_t same = 0;
						while (same < shared.size() && same < other->outerGroups.size() && shared[same] == other->outerGroups[same]) { ++same; }
						shared.resize(same);
					}
					if (!shared.empty()) { shape.shapePieces[character] = shared.back(); }
				}
			}
		}
	}

	void applyStyles(std::vector<WrittenObject>& objects, const std::vector<WrittenStyle>& styles)
	{
		for (WrittenObject& object : objects)
		{
			const auto apply = [&](const auto& self, WrittenSprite& sprite) -> void
			{
				for (WrittenOutline& outline : sprite.outline)
				{
					for (WrittenOutline::Band& band : outline.bands)
					{
						for (WrittenSprite& pattern : band.pattern) { self(self, pattern); }
					}
					for (auto& shape : outline.shapes) { self(self, shape.sprite); }
				}
				if (sprite.kind == "bitmap")
				{
					if (sprite.style.empty()) { return; }
					const auto style = std::find_if(styles.begin(), styles.end(), [&](const WrittenStyle& each) { return each.name == sprite.style; });
					if (style == styles.end())
					{
						throw std::runtime_error("object '" + object.name + "': style=\"" + sprite.style + "\" names no <style> of the game's <styles>");
					}
					// Its own scale and colors first; the style's for the rest.
					if (!sprite.scale && style->scale) { sprite.scale = style->scale; }
					if (sprite.color.empty() && !style->color.empty())
					{
						sprite.color = style->color;
						sprite.styleColor = true;
					}
					for (const auto& [character, color] : style->bitmapColors)
					{
						const auto drawnWith = character;
						const bool own = std::any_of(sprite.bitmapColors.begin(), sprite.bitmapColors.end(), [&](const auto& each) { return each.first == drawnWith; });
						if (!own)
						{
							sprite.bitmapColors.emplace_back(character, color);
							sprite.styleChars += character;
						}
					}
					return;
				}
				if (sprite.kind != "text") { return; }
				const bool noSize = sprite.size.kind == WrittenValue::Kind::Expression && sprite.size.text.empty();
				if (!sprite.style.empty())
				{
					const auto style = std::find_if(styles.begin(), styles.end(), [&](const WrittenStyle& each) { return each.name == sprite.style; });
					if (style == styles.end())
					{
						throw std::runtime_error("object '" + object.name + "': style=\"" + sprite.style + "\" names no <style> of the game's <styles>");
					}
					if (noSize) { sprite.size = style->size; }
					if (sprite.color.empty()) { sprite.color = style->color; }
					if (sprite.font.empty()) { sprite.font = style->font; }
				}
				for (const WrittenTextPiece& piece : sprite.text)
				{
					if (piece.style.empty() || std::any_of(sprite.inks.begin(), sprite.inks.end(), [&](const WrittenSprite::Ink& each) { return each.style == piece.style; })) { continue; }
					const auto style = std::find_if(styles.begin(), styles.end(), [&](const WrittenStyle& each) { return each.name == piece.style; });
					if (style == styles.end())
					{
						throw std::runtime_error("object '" + object.name + "': <content style=\"" + piece.style + "\"> names no <style> of the game's <styles>");
					}
					sprite.inks.push_back({ piece.style, style->size, style->color, style->font });
				}
				if (sprite.size.kind == WrittenValue::Kind::Expression && sprite.size.text.empty())
				{
					throw std::runtime_error("object '" + object.name + "': a <text> needs a <size>, or a style= whose <style> has one");
				}
			};
			apply(apply, object.sprite);
			for (WrittenSprite& look : object.looks)
			{
				apply(apply, look);
				for (WrittenSprite& frame : look.frames) { apply(apply, frame); }
			}
			for (WrittenSprite& frame : object.animation.frames) { apply(apply, frame); }
			for (WrittenObject::SpriteByView& other : object.spritesByView) { apply(apply, other.sprite); }
			if (object.filled)
			{
				for (WrittenObject::WrittenFilled::Paint& each : object.filled->whens) { if (each.picture) { apply(apply, *each.picture); } }
				if (object.filled->rest && object.filled->rest->picture) { apply(apply, *object.filled->rest->picture); }
			}
			apply(apply, object.cell.slot);
		}
	}

	void markSolid(std::vector<WrittenObject>& objects)
	{
		for (WrittenObject& object : objects)
		{
			const std::string& solid = object.writtenCollisionData.solid;
			if (solid.empty()) { continue; }
			object.sprite.solid = solid;
			for (WrittenObject::SpriteByView& other : object.spritesByView) { other.sprite.solid = solid; }
			for (WrittenSprite& look : object.looks)
			{
				look.solid = solid;
				for (WrittenSprite& frame : look.frames) { frame.solid = solid; }
			}
			for (WrittenSprite& frame : object.animation.frames) { frame.solid = solid; }
		}
	}

	void lookWithAnimations(WrittenObject& object, const std::vector<WrittenSprite>& sprites, const std::vector<WrittenFrames>& animations, const std::string& where)
	{
		// The animations that go round first, then the sprites, then those
		// played once: an object starts as the first, and never as a look
		// that plays once.
		std::vector<WrittenSprite> looks;
		std::vector<WrittenSprite> played;
		for (const WrittenFrames& animation : animations)
		{
			if (animation.frames.size() < (animation.once ? 1u : 2u)) { throw std::runtime_error(where + ": <animation name=\"" + animation.name + "\"> needs at least two <frame>s (one, with <once />)"); }

			WrittenSprite look;
			for (const std::string& name : animation.frames)
			{
				const auto found = std::find_if(sprites.begin(), sprites.end(), [&](const WrittenSprite& sprite) { return sprite.name == name; });
				if (found == sprites.end())
				{
					throw std::runtime_error(where + ": <animation name=\"" + animation.name + "\"> > <frame sprite=\"" + name + "\">: no <sprite name=\"" + name + "\"> to show");
				}
				look.frames.push_back(*found);
			}
			// Its first picture, in the look's own name.
			std::vector<WrittenSprite> frames = std::move(look.frames);
			look = frames.front();
			look.name = animation.name;
			look.frames = std::move(frames);
			look.interval = animation.interval;
			look.times = animation.times;
			look.frameHitboxes = animation.frameHitboxes;
			look.frameCommands = animation.frameCommands;
			look.once = animation.once;
			look.stepped = animation.stepped;
			look.thenSprite = animation.thenSprite;
			look.thenCommands = animation.thenCommands;
			(animation.once ? played : looks).push_back(std::move(look));
		}
		for (const WrittenSprite& sprite : sprites)
		{
			if (sprite.name.empty()) { throw std::runtime_error(where + ": has <animation name=\"...\">s, so its sprites are looks too, and every one needs a name"); }
			looks.push_back(sprite);
		}
		for (WrittenSprite& look : played) { looks.push_back(std::move(look)); }
		for (std::size_t i = 0; i < looks.size(); ++i)
		{
			for (std::size_t j = i + 1; j < looks.size(); ++j)
			{
				if (looks[i].name == looks[j].name) { throw std::runtime_error(where + ": two looks are called \"" + looks[i].name + "\" (a <sprite> and an <animation>, or two of one)"); }
			}
		}

		object.hasAnimation = false;
		object.animation = {};
		object.sprite = looks.front();
		object.looks = std::move(looks);
	}

	namespace
	{
		// A holder's live number; for an object that is no holder, 0 (and
		// what is set on it is let go).
		float& holderNumber(Parts& parts, Object& object, float Holder::* number)
		{
			if (Holder* holder = parts.holders.find(object.id)) { return holder->*number; }
			thread_local float none;
			none = 0.0f;
			return none;
		}

		// Its cell on a map of cells; for an object with no cell part, 0
		// (and what is set on it is let go, as it is on no map of cells).
		float& placeNumber(Parts& parts, Object& object, float Object::Cells::Place::* number)
		{
			if (Object::Cells* cells = parts.cells.find(object.id)) { return cells->place.*number; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
		bool hasPlace(const Parts& parts, const Object& object) { return parts.cells.has(object.id); }
		bool isHolder(const Parts& parts, const Object& object) { return parts.holders.has(object.id); }
		bool hasMoves(const Parts& parts, const Object& object) { return parts.moves.has(object.id); }
		bool takesTurns(const Parts& parts, const Object& object) { return parts.turns.has(object.id); }
		float& personNumber(Parts& parts, Object& object)
		{
			if (Object::Turns* turns = parts.turns.find(object.id)) { return turns->person; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
		float& alongNumber(Parts& parts, Object& object)
		{
			if (Object::Moves* moves = parts.moves.find(object.id)) { return moves->along; }
			thread_local float none;
			none = -1.0f;
			return none;
		}
		bool hasField(const Parts& parts, const Object& object) { return parts.fields.has(object.id); }
		bool hasWord(const Parts& parts, const Object& object) { return parts.words.has(object.id); }
		float& lengthNumber(Parts& parts, Object& object)
		{
			if (Object::Word* word = parts.words.find(object.id)) { return word->length; }
			static float none = 0.0f;
			return none;
		}

		float& untypedNumber(Parts& parts, Object& object)
		{
			if (Object::Word* word = parts.words.find(object.id)) { return word->left; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
		float& claimedNumber(Parts& parts, Object& object)
		{
			if (Object::Field* field = parts.fields.find(object.id)) { return field->claimed; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
		bool isRider(const Parts& parts, const Object& object) { return parts.riders.has(object.id); }
		// 1 while a rider is out drawing a line, 0 on its lines.
		float& drawingNumber(Parts& parts, Object& object)
		{
			thread_local float out;
			const Object::Rider* rider = parts.riders.find(object.id);
			out = rider && !rider->drawing.empty() ? 1.0f : 0.0f;
			return out;
		}
		// 1 once its fuse has burnt along the line to it.
		float& fusedNumber(Parts& parts, Object& object)
		{
			thread_local float out;
			const Object::Rider* rider = parts.riders.find(object.id);
			out = rider && rider->fused ? 1.0f : 0.0f;
			return out;
		}
		float& supplyNumber(Parts& parts, Object& object)
		{
			if (Object::Turns* turns = parts.turns.find(object.id)) { return turns->supply; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
		float& pipsNumber(Parts& parts, Object& object)
		{
			if (Object::Turns* turns = parts.turns.find(object.id)) { return turns->pips; }
			thread_local float none;
			none = 0.0f;
			return none;
		}

		float& repeatsNumber(Parts& parts, Object& object)
		{
			if (Object::Turns* turns = parts.turns.find(object.id)) { return turns->repeats; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
		float& quietNumber(Parts& parts, Object& object)
		{
			if (Object::Turns* turns = parts.turns.find(object.id)) { return turns->quiet; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
		bool isPicker(const Parts& parts, const Object& object) { return parts.pickers.has(object.id); }
		// 1 while a line made owes a <take />.
		float& takingNumber(Parts& parts, Object& object)
		{
			thread_local float out;
			const Object::Picker* picker = parts.pickers.find(object.id);
			out = picker && picker->taking ? 1.0f : 0.0f;
			return out;
		}
		float& arrivedNumber(Parts& parts, Object& object)
		{
			if (Object::Moves* moves = parts.moves.find(object.id)) { return moves->arrived; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
		float& movesNumber(Parts& parts, Object& object)
		{
			if (Object::Moves* moves = parts.moves.find(object.id)) { return moves->count; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
	}

	namespace
	{
		bool hasStream(const Parts& parts, const Object& object) { return parts.streams.has(object.id); }
		float& streamNumber(Parts& parts, Object& object)
		{
			if (Object::Stream* stream = parts.streams.find(object.id)) { return stream->rate; }
			thread_local float none;
			none = 0.0f;
			return none;
		}

		bool hasSight(const Parts& parts, const Object& object) { return parts.sights.has(object.id); }
		float& sightNumber(Parts& parts, Object& object, float Object::Sight::* number)
		{
			if (Object::Sight* sight = parts.sights.find(object.id)) { return sight->*number; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
	}

	namespace
	{
		bool isPage(const Parts& parts, const Object& object) { return parts.readings.has(object.id); }
		float& readingNumber(Parts& parts, Object& object, float Object::Reading::* number)
		{
			if (Object::Reading* reading = parts.readings.find(object.id)) { return reading->*number; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
	}

	namespace
	{
		bool hasFlow(const Parts& parts, const Object& object) { return parts.flows.has(object.id); }
		float& flowNumber(Parts& parts, Object& object, float Vector2f::* half)
		{
			if (Object::Flow* flow = parts.flows.find(object.id)) { return flow->speed.*half; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
	}

	namespace
	{
		bool hasBody(const Parts& parts, const Object& object) { return parts.bodies.has(object.id); }
		float& bodyNumber(Parts& parts, Object& object, float Object::Body::* number)
		{
			if (Object::Body* body = parts.bodies.find(object.id)) { return body->*number; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
	}

	float Filling::ownShare(float share) const noexcept
	{
		// The least there is shows, so the first of them goes last.
		constexpr float settled = 0.0001f;
		float of = std::clamp(share, 0.0f, 1.0f);
		if (steps > 0) { of = std::ceil(of * static_cast<float>(steps) - settled) / static_cast<float>(steps); }
		const bool backward = from == FillFrom::Right || from == FillFrom::Bottom;
		const auto before = static_cast<float>(backward ? members - 1 - member : member);
		return std::clamp(of * static_cast<float>(members) - before, 0.0f, 1.0f);
	}

	namespace
	{
		bool isMenu(const Parts& parts, const Object& object) { return parts.menus.has(object.id); }
		float& menuNumber(Parts& parts, Object& object)
		{
			if (Object::Menu* menu = parts.menus.find(object.id)) { return menu->marked; }
			thread_local float none;
			none = 1.0f;
			return none;
		}
		bool isThingPlace(const Parts& parts, const Object& object) { return parts.thingPlaces.has(object.id); }
		float& thingsNumber(Parts& parts, Object& object)
		{
			if (Object::ThingPlace* place = parts.thingPlaces.find(object.id)) { return place->count; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
		bool isBar(const Parts&, const Object& object) { return object.drawn.filling != nullptr; }
		bool hasTie(const Parts& parts, const Object& object) { return parts.ties.has(object.id); }
		float& tieNumber(Parts& parts, Object& object, float Object::Tie::* number)
		{
			if (Object::Tie* tie = parts.ties.find(object.id)) { return tie->*number; }
			thread_local float none;
			none = 0.0f;
			return none;
		}
	}

	const std::vector<LivePart>& liveParts()
	{
		static const std::vector<LivePart> parts{
			{ "x", [](Parts&, Object& o) -> float& { return o.position.x; }, false, nullptr },
			{ "y", [](Parts&, Object& o) -> float& { return o.position.y; }, false, nullptr },
			{ "velocity.x", [](Parts&, Object& o) -> float& { return o.velocity.x; }, false, nullptr },
			{ "velocity.y", [](Parts&, Object& o) -> float& { return o.velocity.y; }, false, nullptr },
			{ "heading", [](Parts&, Object& o) -> float& { return o.heading; }, false, nullptr },
			{ "altitude", [](Parts&, Object& o) -> float& { return o.altitude; }, true, nullptr },
			{ "rise", [](Parts&, Object& o) -> float& { return o.rise; }, false, nullptr },
			{ "light", [](Parts&, Object& o) -> float& { return o.light; }, true, nullptr },
			{ "opacity", [](Parts&, Object& o) -> float& { return o.opacity; }, true, nullptr },
			{ "filled", [](Parts&, Object& o) -> float& { return o.drawn.filled; }, true, isBar },
			{ "marked", menuNumber, true, isMenu },
			{ "count", thingsNumber, true, isThingPlace },
			{ "stream", [](Parts& p, Object& o) -> float& { return streamNumber(p, o); }, true, hasStream },
			{ "page", [](Parts& p, Object& o) -> float& { return readingNumber(p, o, &Object::Reading::page); }, true, isPage },
			{ "pages", [](Parts& p, Object& o) -> float& { return readingNumber(p, o, &Object::Reading::pages); }, true, isPage },
			{ "unread", [](Parts& p, Object& o) -> float& { return readingNumber(p, o, &Object::Reading::unread); }, true, isPage },
			{ "talking", [](Parts& p, Object& o) -> float& { return readingNumber(p, o, &Object::Reading::talking); }, true, isPage },
			{ "angle", [](Parts& p, Object& o) -> float& { return sightNumber(p, o, &Object::Sight::angle); }, true, hasSight },
			{ "reach", [](Parts& p, Object& o) -> float& { return sightNumber(p, o, &Object::Sight::reach); }, true, hasSight },
			{ "flow.x", [](Parts& p, Object& o) -> float& { return flowNumber(p, o, &Vector2f::x); }, false, hasFlow },
			{ "flow.y", [](Parts& p, Object& o) -> float& { return flowNumber(p, o, &Vector2f::y); }, false, hasFlow },
			{ "blink", [](Parts&, Object& o) -> float& { return o.blink; }, true, nullptr },
			{ "speed", [](Parts&, Object& o) -> float& { if (!o.motion.speedHeld) { o.motion.speed = lengthOf(o.velocity); } return o.motion.speed; }, false, nullptr },
			{ "column", [](Parts& p, Object& o) -> float& { return placeNumber(p, o, &Object::Cells::Place::column); }, false, hasPlace },
			{ "row", [](Parts& p, Object& o) -> float& { return placeNumber(p, o, &Object::Cells::Place::row); }, false, hasPlace },
			{ "covered", [](Parts& p, Object& o) -> float& { return placeNumber(p, o, &Object::Cells::Place::covered); }, true, hasPlace },
			{ "moves", [](Parts& p, Object& o) -> float& { return movesNumber(p, o); }, true, hasMoves },
			{ "along", [](Parts& p, Object& o) -> float& { return alongNumber(p, o); }, true, hasMoves },
			{ "arrived", [](Parts& p, Object& o) -> float& { return arrivedNumber(p, o); }, true, hasMoves },
			{ "struck", [](Parts& p, Object& o) -> float& { return bodyNumber(p, o, &Object::Body::struck); }, true, hasBody },
			{ "resting", [](Parts& p, Object& o) -> float& { return bodyNumber(p, o, &Object::Body::resting); }, true, hasBody },
			{ "pull", [](Parts& p, Object& o) -> float& { return tieNumber(p, o, &Object::Tie::pulling); }, true, hasTie },
			{ "tied", [](Parts& p, Object& o) -> float& { return tieNumber(p, o, &Object::Tie::tied); }, true, hasTie },
			{ "claimed", [](Parts& p, Object& o) -> float& { return claimedNumber(p, o); }, true, hasField },
			{ "length", [](Parts& p, Object& o) -> float& { return lengthNumber(p, o); }, true, hasWord },
			{ "untyped", [](Parts& p, Object& o) -> float& { return untypedNumber(p, o); }, true, hasWord },
			{ "drawing", [](Parts& p, Object& o) -> float& { return drawingNumber(p, o); }, false, isRider },
			{ "fused", [](Parts& p, Object& o) -> float& { return fusedNumber(p, o); }, false, isRider },
			{ "person", [](Parts& p, Object& o) -> float& { return personNumber(p, o); }, true, takesTurns },
			{ "supply", [](Parts& p, Object& o) -> float& { return supplyNumber(p, o); }, true, takesTurns },
			{ "repeats", [](Parts& p, Object& o) -> float& { return repeatsNumber(p, o); }, true, takesTurns },
			{ "quiet", [](Parts& p, Object& o) -> float& { return quietNumber(p, o); }, true, takesTurns },
			{ "pips", [](Parts& p, Object& o) -> float& { return pipsNumber(p, o); }, true, takesTurns },
			{ "taking", [](Parts& p, Object& o) -> float& { return takingNumber(p, o); }, false, isPicker },
			{ "cards", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::itemCount); }, true, isHolder },
			{ "held", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::itemCount); }, true, isHolder },
			{ "hidden", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::hidden); }, true, isHolder },
			{ "calling", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::calling); }, true, isHolder },
			{ "called", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::called); }, true, isHolder },
			{ "points", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::points); }, true, isHolder },
			{ "pattern", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::pattern); }, true, isHolder },
			{ "strength", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::strength); }, true, isHolder },
			{ "odds", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::odds); }, true, isHolder },
			{ "lead", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::lead); }, true, isHolder },
			{ "winner", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::winner); }, true, isHolder },
			{ "opener", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::opener); }, true, isHolder },
			{ "selected", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::selected); }, true, isHolder },
			{ "tricks", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::tricks); }, true, isHolder },
			{ "deadwood", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::deadwood); }, true, isHolder },
			{ "laidoff", [](Parts& p, Object& o) -> float& { return holderNumber(p, o, &Holder::laidoff); }, true, isHolder },
		};
		return parts;
	}

	const LivePart* livePartNamed(const std::string& part)
	{
		for (const LivePart& each : liveParts())
		{
			if (part == each.name) { return &each; }
		}
		return nullptr;
	}

	const std::vector<std::string>& livePartNames()
	{
		static const std::vector<std::string> names = []
		{
			std::vector<std::string> all;
			for (const LivePart& part : liveParts()) { all.push_back(part.name); }
			return all;
		}();
		return names;
	}

	std::string liveNumberPart(const std::string& name)
	{
		// The longest that fits: ball.velocity.x is velocity.x, not x.
		std::string longest;
		for (const LivePart& part : liveParts())
		{
			const std::string tail = std::string(".") + part.name;
			if (name.size() > tail.size() && name.compare(name.size() - tail.size(), tail.size(), tail) == 0 && tail.size() > longest.size() + 1)
			{
				longest = part.name;
			}
		}
		return longest;
	}

	std::optional<float> numberOf(const Parts& parts, const Object& object, const std::string& name)
	{
		if (const auto own = object.variable.findText(name); own != object.variable.end()) { return own->second; }
		const LivePart* part = livePartNamed(name);
		if (!part || (name == "heading" && !object.turning.hasHeading)) { return std::nullopt; }
		return part->of(const_cast<Parts&>(parts), const_cast<Object&>(object)); // only read
	}

	bool Object::Follows::has(const std::string& part) const
	{
		return std::any_of(each.begin(), each.end(), [&](const Follow& one)
		{
			switch (one.part)
			{
			case Follow::Part::X: return part == "x";
			case Follow::Part::Y: return part == "y";
			case Follow::Part::Heading: return part == "heading";
			case Follow::Part::Variable: return part == one.variable;
			case Follow::Part::Seconds: return false;
			}
			return false;
		});
	}

	namespace
	{
		bool inWord(char c) { return std::isalnum(static_cast<unsigned char>(c)) != 0 || c == '_' || c == '.' || c == '@'; }

		// Whether `from` and a dot stand at `i`.
		bool startsAt(const std::string& text, std::size_t i, std::string_view from)
		{
			return text.compare(i, from.size(), from) == 0 && i + from.size() < text.size() && text[i + from.size()] == '.';
		}
	}

	bool saysOwner(const std::string& text, std::string_view owner)
	{
		for (std::size_t found = text.find(owner); found != std::string::npos; found = text.find(owner, found + 1))
		{
			if (startsAt(text, found, owner) && (found == 0 || !inWord(text[found - 1]))) { return true; }
		}
		return false;
	}

	bool saysOwner(const WrittenValue& value, std::string_view owner)
	{
		for (const std::string* text : { &value.text, &value.min, &value.max, &value.offset })
		{
			if (saysOwner(*text, owner)) { return true; }
		}
		if (value.asks)
		{
			const std::function<bool(const WrittenCondition&)> about = [&](const WrittenCondition& asked)
			{
				return asked.filterObject == owner || saysOwner(asked.threshold, owner) || std::any_of(asked.places.begin(), asked.places.end(), about);
			};
			if (about(*value.asks)) { return true; }
		}
		if (!value.operations) { return false; }
		return std::any_of(value.operations->begin(), value.operations->end(), [&](const WrittenOperation& operation)
		{
			return std::any_of(operation.operands.begin(), operation.operands.end(), [&](const WrittenOperand& operand) { return saysOwner(operand.value, owner); });
		});
	}

	bool renameStart(std::string& text, const std::string& from, const std::string& to)
	{
		if (!saysOwner(text, from)) { return false; }

		std::string out;
		out.reserve(text.size() + to.size());
		std::size_t i = 0;
		while (i < text.size())
		{
			if (!inWord(text[i])) { out += text[i++]; continue; }
			std::size_t end = i;
			while (end < text.size() && inWord(text[end])) { ++end; }
			if (end - i > from.size() && startsAt(text, i, from)) { out.append(to).append(text, i + from.size(), end - i - from.size()); }
			else { out.append(text, i, end - i); }
			i = end;
		}
		if (out == text) { return false; }
		text = std::move(out);
		return true;
	}

	namespace
	{
		// self. at the start of a name in a value, made `name`; whether any was.
		bool nameSelfInValue(WrittenValue& each, const std::string& name);

		// A rule's or an action's test: self, as a name or in front of a
		// variable (self.worth), is the object running it, as it is in its
		// commands; a test naming nothing is about that object, and a place
		// naming nothing measured from it.
		void nameSelfInCheck(WrittenCondition& condition, const std::string& name)
		{
			for (WrittenCondition& part : condition.parts) { nameSelfInCheck(part, name); }
			for (WrittenCondition& place : condition.places) { nameSelfInCheck(place, name); }
			if (condition.join != WrittenCondition::Join::None) { return; }

			const std::string own = "@self.";
			if (condition.filterObject == "@self") { condition.filterObject = name; }
			if (condition.variableName.compare(0, own.size(), own) == 0 && condition.filterClass.empty()
				&& (condition.filterObject.empty() || condition.filterObject == name))
			{
				condition.variableName.erase(0, own.size());
			}
			nameSelfInValue(condition.threshold, name);
			if (condition.filterClass.empty() && condition.filterObject.empty() && !condition.ofCommand)
			{
				condition.filterObject = name;
			}
		}

		bool nameSelfInValue(WrittenValue& each, const std::string& name)
		{
			return renameInValue(each, "@self", name);
		}
	}

	// `from` made `to` in a test: the object it is about or measured from,
	// its variable, its number and what it holds.
	static bool nameOwnerInTest(WrittenCondition& condition, const std::string& from, const std::string& to);

	bool renameInValue(WrittenValue& each, const std::string& from, const std::string& to)
	{
		if (!saysOwner(each, from)) { return false; }

		bool changed = false;
		for (std::string* text : { &each.text, &each.min, &each.max, &each.offset })
		{
			changed = renameStart(*text, from, to) || changed;
		}
		if (each.asks)
		{
			auto asks = std::make_shared<WrittenCondition>(*each.asks);
			nameOwnerInTest(*asks, from, to);
			each.asks = std::move(asks);
			changed = true;
		}
		if (each.operations)
		{
			auto operations = std::make_shared<std::vector<WrittenOperation>>(*each.operations);
			for (WrittenOperation& operation : *operations)
			{
				for (WrittenOperand& operand : operation.operands) { changed = renameInValue(operand.value, from, to) || changed; }
			}
			each.operations = std::move(operations);
		}
		return changed;
	}

	namespace
	{
		// Whether a command's variables or numbers name one of `owner`'s.
		bool saysOwnerIn(const WrittenCommand& command, std::string_view owner)
		{
			bool says = saysOwner(command.variable, owner) || saysOwner(command.into, owner);
			command.forEachValue([&](const WrittenValue& each) { says = says || saysOwner(each, owner); });
			return says;
		}
	}

	bool nameSelfIn(std::vector<WrittenCommand>& list, const std::string& name)
	{
		bool changed = false;
		for (WrittenCommand& command : list) { changed = nameSelfIn(command, name) || changed; }
		return changed;
	}

	void nameSelfInTests(std::vector<WrittenCommand>& list)
	{
		for (WrittenCommand& command : list)
		{
			if (command.test)
			{
				auto test = std::make_shared<WrittenCondition>(*command.test);
				nameSelfInCheck(*test, "@self");
				nameSelfInTests(test->commands);
				nameSelfInTests(test->unheld);
				command.test = std::move(test);
			}
		}
	}

	bool nameSelfIn(WrittenCommand& command, const std::string& name)
	{
		bool changed = false;
		{
			if (namesOf(command).object == Naming::OneObject && command.object.empty()) { command.object = name; changed = true; }
			for (std::string* text : { &command.variable, &command.into })
			{
				changed = renameStart(*text, "@self", name) || changed;
			}
			command.forEachValue([&](WrittenValue& each) { changed = nameSelfInValue(each, name) || changed; });
			// A condition in an action: its test and its commands.
			if (command.test)
			{
				command.test = std::make_shared<WrittenCondition>(*command.test);
				nameSelfInCheck(*command.test, name);
				nameSelfIn(command.test->commands, name);
				nameSelfIn(command.test->unheld, name);
				changed = true;
			}
		}
		return changed;
	}

	void nameSelfInTest(WrittenCondition& condition, const std::string& name)
	{
		nameSelfInCheck(condition, name);
	}

	bool namesSelf(const WrittenCommand& command)
	{
		if (command.test || (namesOf(command).object == Naming::OneObject && command.object.empty())) { return true; }
		return saysOwnerIn(command, "@self");
	}

	namespace
	{
		bool renameObjectInCheck(WrittenCondition& condition, const std::string& from, const std::string& to)
		{
			bool changed = false;
			if (condition.filterObject == from) { condition.filterObject = to; changed = true; }
			changed = renameStart(condition.variableName, from, to) || changed;
			changed = renameInValue(condition.threshold, from, to) || changed;
			if (condition.word && condition.word->object == from) { condition.word->object = to; changed = true; }
			for (std::vector<WrittenCondition>* list : { &condition.places, &condition.parts, &condition.inner })
			{
				for (WrittenCondition& part : *list) { changed = renameObjectInCheck(part, from, to) || changed; }
			}
			changed = renameObjectIn(condition.first, from, to) || changed;
			changed = renameObjectIn(condition.commands, from, to) || changed;
			changed = renameObjectIn(condition.unheld, from, to) || changed;
			return changed;
		}
	}

	static bool nameOwnerInTest(WrittenCondition& condition, const std::string& from, const std::string& to) { return renameObjectInCheck(condition, from, to); }

	bool renameObjectIn(std::vector<WrittenCommand>& list, const std::string& from, const std::string& to)
	{
		bool changed = false;
		for (WrittenCommand& command : list)
		{
			WrittenHunt* hunt = std::get_if<WrittenHunt>(&command.own);
			for (std::string* each : { &command.object, hunt ? &hunt->partner : nullptr, hunt ? &hunt->retreat : nullptr })
			{
				if (each && *each == from) { *each = to; changed = true; }
			}
			for (std::string* text : { &command.variable, &command.into })
			{
				changed = renameStart(*text, from, to) || changed;
			}
			command.forEachValue([&](WrittenValue& each) { changed = renameInValue(each, from, to) || changed; });
			if (command.test)
			{
				auto test = std::make_shared<WrittenCondition>(*command.test);
				if (renameObjectInCheck(*test, from, to)) { command.test = std::move(test); changed = true; }
			}
		}
		return changed;
	}

	const WrittenCondition* finderOf(const WrittenCondition& condition)
	{
		if (condition.join == WrittenCondition::Join::Any) { return nullptr; }
		for (auto part = condition.parts.rbegin(); part != condition.parts.rend(); ++part)
		{
			if (const WrittenCondition* found = finderOf(*part)) { return found; }
		}
		const bool named = !condition.filterClass.empty() || (!condition.filterObject.empty() && condition.filterObject.front() != '@');
		const bool total = !condition.total.empty() || condition.test == WrittenCondition::Test::Remaining;
		return condition.join == WrittenCondition::Join::None && named && !total ? &condition : nullptr;
	}

	namespace
	{
		// Whether a condition in a list names other before it has found
		// anything itself: what it finds is then what other means in it.
		// `found` becomes true once it has.
		bool namesOtherBefore(const WrittenCondition& condition, bool& found)
		{
			for (const WrittenCondition& part : condition.parts)
			{
				if (namesOtherBefore(part, found)) { return true; }
				if (found) { return false; }
			}
			WrittenCondition test = condition;
			test.commands.clear();
			test.unheld.clear();
			test.parts.clear();
			if (namesOther(test)) { return true; }
			found = condition.join == WrittenCondition::Join::None && finderOf(condition);
			return false;
		}

		bool namesOtherInWhen(const WrittenCondition& condition)
		{
			const auto command = [](const WrittenCommand& each) { return namesOther(each); };
			bool found = false;
			return namesOtherBefore(condition, found) || std::any_of(condition.unheld.begin(), condition.unheld.end(), command)
				|| (!found && std::any_of(condition.commands.begin(), condition.commands.end(), command));
		}
	}

	bool namesOther(const WrittenCommand& command)
	{
		const WrittenHunt* hunt = std::get_if<WrittenHunt>(&command.own);
		return command.object == "@other" || (hunt && (hunt->partner == "@other" || hunt->retreat == "@other"))
			|| saysOwnerIn(command, "@other") || (command.test && namesOtherInWhen(*command.test));
	}

	bool namesOther(const WrittenCondition& condition)
	{
		const auto test = [](const WrittenCondition& part) { return namesOther(part); };
		const auto command = [](const WrittenCommand& each) { return namesOther(each); };
		return condition.filterObject == "@other"
			|| saysOwner(condition.variableName, "@other") || saysOwner(condition.threshold, "@other")
			|| std::any_of(condition.places.begin(), condition.places.end(), test) || std::any_of(condition.parts.begin(), condition.parts.end(), test) || std::any_of(condition.inner.begin(), condition.inner.end(), test)
			|| std::any_of(condition.first.begin(), condition.first.end(), command) || std::any_of(condition.commands.begin(), condition.commands.end(), command);
	}

	void nameOtherInTest(WrittenCondition& condition, const std::string& name)
	{
		renameObjectInCheck(condition, "@other", name);
	}

	namespace
	{
		// WrittenCondition::finds, for each condition among an object's
		// commands: what of the game matches the test that finds, in the
		// object's state or in none.
		void nameFoundIn(std::vector<WrittenCommand>& list, const std::string& state, const std::vector<WrittenObject>& objects, const std::string& where)
		{
			for (WrittenCommand& command : list)
			{
				if (!command.test) { continue; }
				auto test = std::make_shared<WrittenCondition>(*command.test);
				const WrittenCondition* finder = finderOf(*test);
				const bool said = std::any_of(test->commands.begin(), test->commands.end(), [](const WrittenCommand& each) { return namesOther(each); })
					|| std::any_of(test->parts.begin(), test->parts.end(), [](const WrittenCondition& part) { return namesOther(part); });
				if (finder && said)
				{
					for (const WrittenObject& each : objects)
					{
						if (!finder->filterClass.empty() && each.objClass != finder->filterClass) { continue; }
						if (!finder->filterObject.empty() && !each.named(finder->filterObject)) { continue; }
						if (!each.ownerState.empty() && !state.empty() && each.ownerState != state) { continue; }
						test->finds.push_back(each.name);
					}
					if (test->finds.empty())
					{
						throw std::runtime_error(where + ": " + (test->ofCommand ? "a <" + test->commands.front().verb + "> looks" : std::string("a condition's commands name other, and it looks")) + " for what is not there: nothing "
							+ (finder->filterClass.empty() ? "named \"" + finder->filterObject : "of class \"" + finder->filterClass) + "\"");
					}
				}
				nameFoundIn(test->commands, state, objects, where);
				nameFoundIn(test->unheld, state, objects, where);
				command.test = std::move(test);
			}
		}

		void nameFound(std::vector<WrittenObject>& objects)
		{
			for (WrittenObject& object : objects)
			{
				const std::string where = "object '" + object.name + "'";
				const auto in = [&](std::vector<WrittenCommand>& list) { nameFoundIn(list, object.ownerState, objects, where); };
				for (auto& edge : object.writtenCollisionData.edges) { in(edge.commands); }
				for (WrittenCollisionRule& rule : object.writtenCollisionData.others) { in(rule.commands); }
				for (WrittenTimer& timer : object.timers) { in(timer.commands); }
				for (auto& [name, list] : object.action) { in(list); }
			}
		}
	}

	void nameFound(std::vector<WrittenState>& states, const std::vector<WrittenObject>& objects)
	{
		for (WrittenState& state : states)
		{
			for (WrittenTalks::Talk& talk : state.talks.all) { nameFoundIn(talk.commands, state.name, objects, "state '" + state.name + "' > " + tagOfTalk(talk.name)); }
			for (WrittenTold& told : state.told) { nameFoundIn(told.commands, state.name, objects, "state '" + state.name + "' > " + told.tag()); }
			for (WrittenTimer& timer : state.timers) { nameFoundIn(timer.commands, state.name, objects, "state '" + state.name + "' > <timer>"); }
			for (WrittenScene& scene : state.scenes)
			{
				for (WrittenTold& told : scene.told) { nameFoundIn(told.commands, state.name, objects, "scene '" + state.name + "." + scene.name + "' > " + told.tag()); }
				for (WrittenTimer& timer : scene.timers) { nameFoundIn(timer.commands, state.name, objects, "scene '" + state.name + "." + scene.name + "' > <timer>"); }
			}
		}
	}

	void nameOther(std::vector<WrittenObject>& objects)
	{
		for (WrittenObject& object : objects)
		{
			std::vector<WrittenCollisionRule> rules;
			for (WrittenCollisionRule& rule : object.writtenCollisionData.others)
			{
				const bool saysOther = namesOther(rule.check)
					|| std::any_of(rule.commands.begin(), rule.commands.end(), [](const WrittenCommand& command) { return namesOther(command); });
				if (!saysOther)
				{
					rules.push_back(std::move(rule));
					continue;
				}

				// What it can touch: of its class=, named by its object=, in
				// the same state (or one of them in none).
				for (const WrittenObject& touched : objects)
				{
					if (&touched == &object) { continue; }
					if (!rule.filterClass.empty() && touched.objClass != rule.filterClass) { continue; }
					if (!rule.filterObject.empty() && !touched.named(rule.filterObject)) { continue; }
					if (!touched.ownerState.empty() && !object.ownerState.empty() && touched.ownerState != object.ownerState) { continue; }
					rule.touchable.push_back(touched.name);
				}
				if (rule.touchable.empty())
				{
					const std::string about = !rule.filterObject.empty() ? " named \"" + rule.filterObject + "\"" : !rule.filterClass.empty() ? " of class \"" + rule.filterClass + "\"" : std::string();
					throw std::runtime_error("object '" + object.name + "' > " + (rule.heard ? "<hears>: names other, what made the noise, but there is nothing" + about + " to make one" : "<collision>: names other, the object it touched, but there is nothing" + about + " for it to touch"));
				}
				rules.push_back(std::move(rule));
			}
			object.writtenCollisionData.others = std::move(rules);
		}
		nameFound(objects);
	}

	void nameSelf(std::vector<WrittenObject>& objects)
	{
		for (WrittenObject& object : objects)
		{
			const std::function<void(WrittenValue&)> value = [&](WrittenValue& each) { nameSelfInValue(each, object.name); };
			// The commands of its rules, timers and actions keep self, found
			// as each runs (Game::makeNow); only their tests are made its name.
			const auto own = [&](std::vector<WrittenCommand>& list) { nameSelfInTests(list); };
			const auto commands = [&](std::vector<WrittenCommand>& list) { nameSelfIn(list, object.name); };
			// A rule's test says self too, found as it is tested (Game::holds).
			const auto check = [&](WrittenCondition& condition) { nameSelfInCheck(condition, "@self"); };

			WrittenCollisionData& collisions = object.writtenCollisionData;
			for (auto& edge : collisions.edges)
			{
				own(edge.commands);
				for (EdgeGuard& guard : edge.guards) { if (guard.writtenCheck.join != WrittenCondition::Join::None) { check(guard.writtenCheck); } }
			}
			for (WrittenCollisionRule& rule : collisions.others)
			{
				own(rule.commands);
				if (rule.check.join != WrittenCondition::Join::None) { check(rule.check); }
			}
			for (WrittenTimer& timer : object.timers) { own(timer.commands); }
			for (auto& [name, list] : object.action) { own(list); }
			// Its animations: their live seconds, what a picture does as it
			// comes up and what an animation that ends does then.
			const auto animation = [&](WrittenValue& interval, std::vector<WrittenValue>& times, std::vector<std::vector<WrittenCommand>>& frames, std::vector<WrittenCommand>& then)
			{
				value(interval);
				for (WrittenValue& time : times) { value(time); }
				for (std::vector<WrittenCommand>& frame : frames) { commands(frame); }
				commands(then);
			};
			animation(object.animation.interval, object.animation.times, object.animation.frameCommands, object.animation.thenCommands);
			for (WrittenSprite& look : object.looks) { animation(look.interval, look.times, look.frameCommands, look.thenCommands); }

			// Its own numbers, worked out once or live (update="live"):
			// self in them is this object too.
			for (auto& each : object.variable) { value(each.second); }
			for (WrittenValue* half : { &object.writtenPosition.x, &object.writtenPosition.y }) { value(*half); }
			if (object.writtenHeading) { value(*object.writtenHeading); }
			if (object.filled)
			{
				value(object.filled->value);
				value(object.filled->most);
				for (WrittenObject::WrittenFilled::Paint& each : object.filled->whens) { value(each.against); }
			}
			// The numbers its texts show (<number>self.value</number>).
			for (WrittenTextPiece& piece : object.sprite.text) { value(piece.value); }
			for (WrittenSprite& look : object.looks)
			{
				for (WrittenTextPiece& piece : look.text) { value(piece.value); }
			}
		}
	}

	// renameOwn's work but for its name: `from` made `to` in everything it
	// says; with anyNaming, as any command's object=, not only one object's.
	static Renamed renameWithin(WrittenObject& object, const std::string& from, const std::string& to, bool anyNaming);

	Renamed renameOwn(WrittenObject& object, const std::string& from, const std::string& to)
	{
		object.name = to;
		return renameWithin(object, from, to, false);
	}

	void nameGroup(std::vector<WrittenObject>& objects)
	{
		for (WrittenObject& object : objects)
		{
			const Renamed said = renameWithin(object, "@group", object.groupName.empty() ? std::string("@group") : object.groupName, true);
			if (object.groupName.empty() && (said.kind || said.looks))
			{
				throw std::runtime_error("object '" + object.name + "': who=\"group\" names the group it is a member of, and it is in none");
			}
		}
	}

	static Renamed renameWithin(WrittenObject& object, const std::string& from, const std::string& to, bool anyNaming)
	{
		bool said = false;
		const auto value = [&](WrittenValue& each) { said = renameInValue(each, from, to) || said; };
		const auto exact = [&](std::string& each) { if (each == from) { each = to; said = true; } };
		const auto start = [&](std::string& each)
		{
			said = renameStart(each, from, to) || said;
		};
		const std::function<void(WrittenCondition&)> check = [&](WrittenCondition& condition)
		{
			for (WrittenCondition& part : condition.parts) { check(part); }
			for (WrittenCondition& place : condition.places) { check(place); }
			exact(condition.filterObject);
			value(condition.threshold);
		};
		std::function<void(std::vector<WrittenCommand>&)> commands = [&](std::vector<WrittenCommand>& list)
		{
			for (WrittenCommand& command : list)
			{
				if (command.test)
				{
					command.test = std::make_shared<WrittenCondition>(*command.test);
					check(*command.test);
					commands(command.test->commands);
					commands(command.test->unheld);
				}
				if (anyNaming || namesOf(command).object == Naming::OneObject) { exact(command.object); }
				start(command.variable);
				start(command.into);
				command.forEachValue(value);
			}
		};

		object.forEachValue(value);
		for (auto& [name, each] : object.writtenPulls) { value(each); }
		for (auto& [name, each] : object.variable) { value(each); }
		for (WrittenTextPiece& piece : object.sprite.text) { value(piece.value); }

		// Whether what its kind holds (its rules and actions) named it.
		said = false;
		WrittenCollisionData& collisions = object.writtenCollisionData;
		for (auto& edge : collisions.edges)
		{
			commands(edge.commands);
			for (EdgeGuard& guard : edge.guards) { if (guard.writtenCheck.join != WrittenCondition::Join::None) { check(guard.writtenCheck); } }
		}
		for (WrittenCollisionRule& rule : collisions.others)
		{
			commands(rule.commands);
			if (rule.check.join != WrittenCondition::Join::None) { check(rule.check); }
		}
		for (auto& [actionName, list] : object.action) { commands(list); }
		for (WrittenTimer& timer : object.timers)
		{
			value(timer.interval);
			commands(timer.commands);
		}
		const bool kindNamedIt = said;
		said = false;
		const auto animation = [&](WrittenValue& interval, std::vector<WrittenValue>& times, std::vector<std::vector<WrittenCommand>>& frames, std::vector<WrittenCommand>& then)
		{
			value(interval);
			for (WrittenValue& time : times) { value(time); }
			for (std::vector<WrittenCommand>& frame : frames) { commands(frame); }
			commands(then);
		};
		animation(object.animation.interval, object.animation.times, object.animation.frameCommands, object.animation.thenCommands);
		for (WrittenSprite& look : object.looks) { animation(look.interval, look.times, look.frameCommands, look.thenCommands); }
		return { kindNamedIt, said };
	}

	namespace
	{
		// An operation of the values given, in that order.
		WrittenValue operationOf(const char* op, std::vector<WrittenValue> values)
		{
			WrittenOperation operation;
			operation.op = op;
			for (WrittenValue& value : values) { operation.operands.push_back(WrittenOperand{ "value", std::move(value) }); }
			WrittenValue made;
			made.kind = WrittenValue::Kind::Formula;
			made.operations = std::make_shared<std::vector<WrittenOperation>>(1, std::move(operation));
			return made;
		}
	}

	WrittenValue centeredMiddle(const WrittenValue& value, const std::string& windowMiddle)
	{
		if (value.operations)
		{
			WrittenValue middle;
			middle.kind = WrittenValue::Kind::Formula;
			middle.operations = value.operations;
			return middle;
		}
		if (!value.offset.empty()) { return operationOf("add", { WrittenValue::expression(windowMiddle), WrittenValue::expression(value.offset) }); }
		return WrittenValue::expression(value.text.empty() ? windowMiddle : value.text);
	}

	void centerOnOwnSize(std::vector<WrittenObject>& objects)
	{
		std::set<std::string> before;
		for (WrittenObject& object : objects)
		{
			const auto center = [&](WrittenValue& value, const std::string& window, const std::string& middle, const char* size, const char* axis)
			{
				if (value.kind != WrittenValue::Kind::Centered) { return; }
				const WrittenValue own = WrittenValue::expression(object.name + "." + size);
				const bool live = value.live;
				if (!value.against.empty())
				{
					// Measured from another object as it starts: one placed before
					// it, named as from where this one is (board in playing is
					// playing.board).
					for (std::string scope = object.name; !scope.empty();)
					{
						const std::size_t dot = scope.rfind('.');
						scope = dot == std::string::npos ? std::string() : scope.substr(0, dot);
						const std::string full = scope.empty() ? value.against : scope + "." + value.against;
						if (std::any_of(objects.begin(), objects.end(), [&](const WrittenObject& each) { return each.name == full; }))
						{
							value.against = full;
							break;
						}
					}
					if (!before.count(value.against))
					{
						const bool exists = std::any_of(objects.begin(), objects.end(), [&](const WrittenObject& each) { return each.name == value.against; });
						throw std::runtime_error("object '" + object.name + "' > <position>: object=\"" + value.against + "\" "
							+ (exists ? std::string("comes after it in the file; an object is placed from one placed before it") : std::string("names no object (a group has no one side to measure from)")));
					}
					const WrittenValue from = WrittenValue::expression("@start." + value.against + "." + axis);
					const WrittenValue across = WrittenValue::expression(value.against + "." + size);
					const WrittenValue offset = WrittenValue::expression(value.offset.empty() ? std::string("0") : value.offset);
					if (value.edge == WrittenValue::Edge::Start) { value = operationOf("add", { from, offset }); }
					else if (value.edge == WrittenValue::Edge::End) { value = operationOf("subtract", { operationOf("add", { from, across }), own, offset }); }
					else
					{
						value = operationOf("subtract", { operationOf("add", { from, operationOf("divide", { across, WrittenValue::expression("2") }), offset }),
							operationOf("divide", { own, WrittenValue::expression("2") }) });
					}
					value.live = live;
					return;
				}
				if (value.edge == WrittenValue::Edge::Start)
				{
					// Its left or top on the window's, the offset in from it.
					value = WrittenValue::expression(value.offset.empty() ? std::string("0") : value.offset);
				}
				else if (value.edge == WrittenValue::Edge::End)
				{
					// Its right or bottom on the window's: the window's size less
					// its own, and the offset in from it.
					std::vector<WrittenValue> parts{ WrittenValue::expression(window), own };
					if (!value.offset.empty()) { parts.push_back(WrittenValue::expression(value.offset)); }
					value = operationOf("subtract", std::move(parts));
				}
				else
				{
					// Its middle where the middle goes: that less half its size.
					value = operationOf("subtract", { centeredMiddle(value, middle), operationOf("divide", { own, WrittenValue::expression("2") }) });
				}
				value.live = live;
			};
			center(object.writtenPosition.x, "@window.width", "@window.centerx", "width", "x");
			center(object.writtenPosition.y, "@window.height", "@window.centery", "height", "y");
			before.insert(object.name);
		}
	}

	WrittenSprite nothingSprite()
	{
		WrittenSprite sprite;
		sprite.kind = "rectangle";
		sprite.width = WrittenValue::expression("0");
		sprite.height = WrittenValue::expression("0");
		sprite.color = "black";
		return sprite;
	}

	bool wearPaletteNamed(Object& object, const std::string& name)
	{
		for (std::size_t i = 0; i < object.looks.set->palettes.size(); ++i)
		{
			if (object.looks.set->palettes[i].name == name)
			{
				object.wearPalette(i);
				return true;
			}
		}
		return false;
	}

	bool showLookNamed(Parts& parts, Object& object, const std::string& name)
	{
		for (std::size_t i = 0; i < object.looks.all().size(); ++i)
		{
			if (object.looks.all()[i].name == name)
			{
				// A look that plays once starts again from its first frame,
				// even when it is showing already: a second blast is a whole one.
				if (object.looks.shown != i || object.looks.all()[i].frames.shows().once) { object.showLook(i); }
				// A timer that follows this look starts over, even when the
				// object showed it already: blue again is six seconds again.
				if (std::vector<Timer::Clock>* clocks = parts.clocks.find(object.id))
				{
					for (std::size_t t = 0; t < clocks->size() && t < object.kind->timers.size(); ++t)
					{
						if (object.kind->timers[t].sprite == name) { (*clocks)[t] = {}; }
					}
				}
				return true;
			}
		}
		return false;
	}

	Vector2f turnedBy(const Vector2f& way, float degrees) noexcept
	{
		const float angle = degrees * 3.14159265358979323846f / 180.0f;
		const float c = std::cos(angle);
		const float s = std::sin(angle);
		return { way.x * c - way.y * s, way.x * s + way.y * c };
	}

	Vector2f Object::pivotOnScreen() const
	{
		// The picture as it shows now, turned: the square every heading
		// comes out as.
		const Vector2f shown = drawn.bitmap ? Vector2f{ static_cast<float>(drawn.bitmap->width), static_cast<float>(drawn.bitmap->height) } : size;
		const Vector2f middle = position + shown * 0.5f;
		return turning.hasPivot ? middle + turnedBy(turning.pivotFromMiddle, static_cast<float>(pivotDegrees)) : middle;
	}

	Vector2f Object::velocityAt(const Vector2f& at) const
	{
		if (turning.spin == 0.0f) { return velocity; }
		const Vector2f arm = at - pivotOnScreen();
		// Its turn over the step, as a speed of turning, degrees a second.
		const float radians = (turning.spinOver > 0.0f ? turning.spin / turning.spinOver : 0.0f) * 3.14159265358979323846f / 180.0f;
		return velocity + Vector2f{ -arm.y * radians, arm.x * radians };
	}

	void Object::showHeading()
	{
		if (drawn.turnables.empty()) { return; }

		// An animated object that turns has a turnable for each of its
		// pictures; the one that is showing is the one to turn.
		const std::size_t frame = drawn.turnables.size() > 1 && animation.index < drawn.turnables.size() ? animation.index : 0;

		const int degrees = wholeDegrees(facingFor(heading));

		// Turning about a pivot: the picture is turned about its middle, so the
		// middle goes round the pivot, which stays where it is.
		if (turning.hasPivot && degrees != pivotDegrees)
		{
			position += turnedBy(turning.pivotFromMiddle, static_cast<float>(pivotDegrees)) - turnedBy(turning.pivotFromMiddle, static_cast<float>(degrees));
			pivotDegrees = degrees;
		}

		if (drawn.bitmap && drawn.turnedDegrees == degrees && drawn.turnedFrame == frame) { return; }

		drawn.turned = drawn.turnables[frame]->lookedUp(degrees);
		const PictureId square = drawn.turnables[frame]->turned(0);
		if (drawn.bitmap != square) { drawn.visualDirty = true; }
		drawn.bitmap = square;
		drawn.turnedDegrees = degrees;
		drawn.turnedFrame = frame;
		// It is the size it is now, not at the next draw: what the edges and
		// the touches of this frame look at.
		size = pictureSize();
	}

	Object::AnimationStep Object::advanceAnimation(float& owed)
	{
		// One picture moves on only to end, when it plays once.
		if (animation.frames.shows().bitmaps.size() < (animation.frames.shows().once ? 1u : 2u) || animation.done)
		{
			owed = 0.0f;
			return AnimationStep::Stayed;
		}

		const double due = static_cast<double>(animation.frames.shows().times.empty() ? animation.frames.shows().seconds : animation.frames.shows().times[animation.index]);
		animation.elapsed += static_cast<double>(owed);
		if (animation.elapsed < due - static_cast<double>(kTimeSlack))
		{
			owed = 0.0f;
			return AnimationStep::Stayed;
		}

		// Its time is up: what the step had beyond it goes to the next. A
		// time of 0 or less (a live one reading 0) is a picture a step.
		owed = due > 0.0 ? static_cast<float>(std::max(0.0, animation.elapsed - due)) : 0.0f;
		animation.elapsed = 0.0;
		if (animation.frames.shows().once && animation.index + 1 == animation.frames.shows().bitmaps.size())
		{
			// Played through: a look goes back to the one before, an
			// object's one animation stays on its last picture.
			const std::size_t next = looks.all().empty() ? 0 : looks.all()[looks.shown].thenLook.value_or(animation.lookBefore);
			if (!looks.all().empty() && next != looks.shown && next < looks.all().size()) { showLook(next); }
			else { animation.done = true; }
			return AnimationStep::Ended;
		}
		animation.index = (animation.index + 1) % animation.frames.shows().bitmaps.size();
		showAnimationFrame();
		return AnimationStep::Moved;
	}

	void Object::timeAnimation(std::size_t look, std::size_t frame, float seconds)
	{
		const auto time = [&](float& every, std::vector<float>& times)
		{
			if (frame == std::string::npos) { every = seconds; }
			else if (frame < times.size()) { times[frame] = seconds; }
		};
		if (look == std::string::npos)
		{
			Frames& own = animation.frames.edit();
			time(own.seconds, own.times);
			return;
		}
		if (look >= looks.all().size()) { return; }
		Look& changed = looks.change()[look];
		// Showing it, the animation holds the same frames: let go of them
		// first, so they are changed in place, not copied each time.
		if (looks.shown == look) { animation.frames = {}; }
		Frames& timed = changed.frames.edit();
		time(timed.seconds, timed.times);
		if (looks.shown == look) { animation.frames = changed.frames; }
	}

	void Object::restartAnimation()
	{
		animation.elapsed = 0.0;
		animation.since = 0.0f;
		animation.share = 0.0f;
		animation.shareBefore = 0.0f;
		animation.done = false;

		if (animation.index == 0 || animation.frames.shows().bitmaps.empty()) { return; }

		animation.index = 0;
		showAnimationFrame();
	}

	void Object::showAnimationFrame()
	{
		if (!drawn.turnables.empty()) { showHeading(); }
		else { drawn.bitmap = animation.frames.shows().bitmaps[animation.index]; }
		drawn.visualDirty = true;
		size = pictureSize();
	}

	const Command& shapeOf(const Command& command) noexcept
	{
		if (const auto* live = std::get_if<CmdLive>(&command))
		{
			return live->loaded->command;
		}
		return command;
	}

	Vector2f Object::pictureSize() const
	{
		if (drawn.bitmap) { return { static_cast<float>(std::max(drawn.bitmap->width, 1)), static_cast<float>(std::max(drawn.bitmap->height, 1)) }; }
		// A circle or a rectangle is drawn on whole pixels, rounded up.
		const Vector2f exact = measureShapeSize(drawn.picture);
		if (drawn.picture->kind == ShapeKind::Circle || drawn.picture->kind == ShapeKind::Rectangle) { return { std::ceil(exact.x), std::ceil(exact.y) }; }
		return exact;
	}

	bool Object::drawnAtScale() const noexcept
	{
		return drawn.picture->kind == ShapeKind::Text || drawn.picture->kind == ShapeKind::Circle || drawn.picture->kind == ShapeKind::Rectangle;
	}

	Vector2f measureShapeSize(const Picture& picture)
	{
		switch (picture.kind)
		{
		case ShapeKind::Circle:
			return { picture.radius * 2.0f, picture.radius * 2.0f };
		case ShapeKind::Rectangle:
		case ShapeKind::Line:
			return picture.size;
		case ShapeKind::Text:
		{
			if (picture.page)
			{
				const auto laid = layOutPage(picture.text, *picture.page);
				return { laid->width, laid->height };
			}
			// Measured by drawing it, so kept: a window asks every frame. One
			// cache a thread (a computer thinks on its own), emptied when full.
			thread_local std::unordered_map<std::string, Vector2f> measured;
			const std::string key = picture.text + '\n' + picture.font + '\n' + std::to_string(picture.textSize);
			if (const auto found = measured.find(key); found != measured.end()) { return found->second; }
			const Bitmap drawn = drawText(picture.text, picture.textSize, colorFromName(picture.color), textFont(picture.font));
			if (measured.size() >= 512) { measured.clear(); }
			return measured.emplace(key, Vector2f{ static_cast<float>(drawn.width), static_cast<float>(drawn.height) }).first->second;
		}
		case ShapeKind::Image:
			if (!picture.image) { return {}; }
			return { static_cast<float>(picture.image->width), static_cast<float>(picture.image->height) };
		case ShapeKind::Unknown:
		default:
			return {};
		}
	}

	std::string wordsShown(const Picture& picture)
	{
		return picture.page ? wordsOnPage(*layOutPage(picture.text, *picture.page), picture.pageShown, picture.lettersShown) : picture.text;
	}

	Bitmap drawWords(const Picture& picture, float scale)
	{
		if (picture.page) { return drawPage(*layOutPage(picture.text, *picture.page), *picture.page, picture.pageShown, picture.lettersShown, scale); }
		const int size = scale == 1.0f ? picture.textSize : std::max(1, static_cast<int>(std::lround(static_cast<float>(picture.textSize) * scale)));
		return drawText(picture.text, size, colorFromName(picture.color), textFont(picture.font));
	}

	std::string formatDisplayNumber(float value)
	{
		if (value == std::floor(value))
		{
			return std::to_string(static_cast<long long>(value));
		}
		return std::to_string(value);
	}
}
