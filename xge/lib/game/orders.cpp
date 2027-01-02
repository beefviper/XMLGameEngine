// orders.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "game/game.h"
#include "game/warning.h"

#include <algorithm>
#include <iterator>
#include <memory>
#include <optional>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

// Orders of two words: what is said on a page, where a thing lies or who
// holds it, and who answers a line that was typed.

namespace xge
{
	std::vector<TextPiece> Game::piecesNow(const CmdSay& say)
	{
		std::vector<TextPiece> pieces = say.pieces;
		for (TextPiece& piece : pieces)
		{
			if (piece.kind == TextPieceKind::Names) { piece.shown = namesOf(piece.names); }
			if (piece.kind != TextPieceKind::Word) { continue; }
			const Object* const owner = find(piece.owner);
			const Object::Word* const word = owner ? objectParts.words.find(owner->id) : nullptr;
			piece.shown = word ? word->rest() : std::string{};
		}
		return pieces;
	}

	bool Game::say(const CmdSay& say)
	{
		bool any = false;
		for (Object& object : objects)
		{
			if (!object.named(say.target) || !objectParts.readings.has(object.id) || !object.drawn.picture->page) { continue; }
			any = true;
			sayOn(object, say, false);
		}
		return any;
	}

	void Game::sayOn(Object& object, const CmdSay& say, bool inPlace)
	{
		Object::Reading* const reading = objectParts.readings.find(object.id);
		if (!reading) { return; }
		if (!reading->written) { reading->written = object.drawn.picture; }

		// The styles it is said in, among the page's own inks.
		auto look = std::make_shared<PageLook>(*object.drawn.picture->page);
		look->rolls = !inPlace;
		std::vector<std::size_t> inks{ 0 };
		for (const Name style : say.styles)
		{
			const Ink ink = expr.inkOf(style.str(), look->inks.front(), "<say>");
			const auto known = std::find(look->inks.begin(), look->inks.end(), ink);
			inks.push_back(static_cast<std::size_t>(known - look->inks.begin()));
			if (known == look->inks.end()) { look->inks.push_back(ink); }
		}
		look->nameIt();

		std::vector<TextPiece> here = piecesNow(say);
		for (TextPiece& piece : here) { piece.ink = inks[piece.ink]; }
		Picture& picture = object.drawn.picture.edit();
		if (picture.page->key != look->key) { picture.page = std::move(look); }
		if (inPlace)
		{
			picture.text = joinPage(here);
			// Read from its first letter.
			Object::Reading afresh;
			afresh.written = std::move(reading->written);
			afresh.talking = reading->talking;
			*reading = std::move(afresh);
		}
		else
		{
			if (!picture.text.empty()) { picture.text += std::string(1, kParagraphMark) + inkMark(0); }
			picture.text += joinPage(here);
			picture.text = withoutFirst(picture.text, layOutPage(picture.text, *picture.page)->gone);
		}
		sizeText(object);
	}

	bool Game::clearPage(Name target)
	{
		if (!say({ target, {}, {} })) { return false; }
		for (Object& object : objects)
		{
			if (!object.named(target) || !isSaidOn(object)) { continue; }
			object.drawn.picture.edit().text.clear();
			sizeText(object);
		}
		return true;
	}

	std::string Game::namesOf(const NamesListed& names)
	{
		std::string all;
		for (const Object& object : objects)
		{
			if (object.kind->answersTo.empty() || !object.exists || !object.isVisible || (!names.objClass.empty() && object.objClass != names.objClass)) { continue; }
			if (names.holder.empty() ? !isShown(object) : object.ownerScene != names.holder) { continue; }
			all += (all.empty() ? "" : ", ") + object.kind->listed;
		}
		return all.empty() ? names.none : all;
	}

	void Game::relabelWith(TextPieceKind kind)
	{
		objectParts.boundTexts.each([&](ObjectId id, const Object::BoundText& bound)
		{
			if (std::none_of(bound.pieces.begin(), bound.pieces.end(), [&](const TextPiece& piece) { return piece.kind == kind; })) { return; }
			if (Object* const object = find(id)) { relabel(*object); }
		});
	}

	void Game::listNames(void) { relabelWith(TextPieceKind::Names); }
	void Game::relabelSpeaker() { relabelWith(TextPieceKind::Speaker); }

	bool Game::place(Object& thing, const CmdPlace& where)
	{
		const Name to = where.here ? currentScene(thing.ownerState) : !where.scene.empty() ? where.scene : where.into;
		if (thing.ownerState.empty())
		{
			warn("<place>: '", thing.name, "' is the whole game's, not a state's, so it stays where it is");
			return false;
		}
		if (thing.ownerScene == to || (!where.into.empty() && things().isFull(where.into))) { return false; }
		thing.ownerScene = to;
		static const Name carried{ "carried" };
		if (thing.variable.count(carried)) { setVariable(thing.name, carried, isHeld(thing) ? 1.0f : 0.0f); }
		stageChanged();
		return true;
	}

	std::vector<Game::Answer> Game::answersTo(const CmdObey& obey)
	{
		// The first word that is a deed's, then the first other that is a
		// thing's, here or held.
		Name deed = obey.deed;
		Object* thing = obey.word.empty() ? things().chosen() : nullptr;
		if (const Object* const typed = obey.word.empty() ? nullptr : find(obey.word))
		{
			const Object::Word* const line = objectParts.words.find(typed->id);
			std::istringstream words(line ? line->word : std::string{});
			std::vector<std::string> said{ std::istream_iterator<std::string>(words), {} };
			const auto deedOf = [&](const std::string& word) { return std::find_if(expr.deeds.all.begin(), expr.deeds.all.end(), [&](const Deeds::Deed& each) { return expr.deeds.isMeant(each.words, word); }); };
			const auto asks = std::find_if(said.begin(), said.end(), [&](const std::string& word) { return deedOf(word) != expr.deeds.all.end(); });
			if (asks != said.end())
			{
				deed = Name::of(deedOf(*asks)->name);
				said.erase(asks);
			}
			for (const std::string& word : said)
			{
				const auto meant = std::find_if(objects.begin(), objects.end(), [&](const Object& object)
				{
					return object.exists && object.isVisible && expr.deeds.isMeant(object.kind->answersTo, word) && (isShown(object) || (!obey.with.empty() && object.ownerScene == obey.with));
				});
				if (meant == objects.end()) { continue; }
				thing = &*meant;
				break;
			}
		}

		const State& state = getCurrentState();
		const auto scene = std::find_if(state.scenes.begin(), state.scenes.end(), [&](const Scene& each) { return each.name == currentScene(state.name); });
		std::vector<Answer> answers;
		const auto ask = [&](Name what)
		{
			const Name own = Name::of(Object::toldOf(what.str()));
			if (thing && thing->kind->action.count(own) != 0) { answers.push_back({ thing, thing->name, &thing->kind->action.find(own)->second, own, true, thing->line }); }
			const auto among = [&](const std::vector<Told>& all, Name from)
			{
				for (const Told& told : all)
				{
					if (told.deed != what || (!told.objClass.empty() && !(thing && thing->objClass == told.objClass))) { continue; }
					answers.push_back({ thing, from, &told.commands, Name::of(told.tag), false, told.line });
				}
			};
			if (scene != state.scenes.end()) { among(scene->told, scene->name); }
			among(state.told, state.name);
		};
		if (!deed.empty()) { ask(deed); }
		ask(Name{});
		return answers;
	}
}
