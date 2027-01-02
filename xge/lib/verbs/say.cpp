// say.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "load/spelling.h"

#include <algorithm>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace xge
{
	// <say object="story">You take it.</say>: one more paragraph at the foot
	// of a page.
	static void readSay(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		const std::string here = where + " > <say>";
		requireAttribute(node, "object", where);
		WrittenSay& own = command.own.emplace<WrittenSay>();
		own.pieces = readTextPieces(node, here);
		if (const std::string words = trim(readText(node)); !words.empty())
		{
			if (!own.pieces.empty()) { fail(here, "has words beside its tags; put them in a <content>"); }
			own.pieces.emplace_back().words = words;
		}
		if (own.pieces.empty()) { fail(here, "says nothing; <clear object=\"...\" /> empties a page"); }
		for (WrittenTextPiece& piece : own.pieces)
		{
			if (piece.kind == TextPieceKind::Word && piece.object.empty()) { fail(here + " > <word>", "needs object=\"...\", whose word it is"); }
			if (piece.style.empty()) { piece.style = command.style; }
		}
	}

	static Command makeSay(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		CmdSay say{ Name::of(written.object), {}, {} };
		for (const WrittenTextPiece& each : ownOf<WrittenSay>(written).pieces)
		{
			TextPiece piece;
			piece.kind = each.kind;
			piece.opens = each.opens;
			piece.shown = each.hasNumber() ? showPiece(each.kind, evaluate(each.value), each.choices) : each.words;
			if (each.kind == TextPieceKind::Word) { piece.owner = Name::of(each.object); }
			if (each.kind == TextPieceKind::Names) { piece.names = { Name::of(each.objClass), Name::of(each.object), each.words }; }
			if (!each.style.empty())
			{
				const Name style = Name::of(each.style);
				const auto known = std::find(say.styles.begin(), say.styles.end(), style);
				piece.ink = static_cast<std::size_t>(known - say.styles.begin()) + 1;
				if (known == say.styles.end()) { say.styles.push_back(style); }
			}
			say.pieces.push_back(std::move(piece));
		}
		return say;
	}

	static void checkSay(const CmdSay& say, const Checking& checking)
	{
		const std::string tag = "<say object=\"" + say.target + "\">";
		checkSaidOn(checking, say.target, tag);
		for (const TextPiece& piece : say.pieces)
		{
			if (piece.kind == TextPieceKind::Word && !holdsWord(checking, piece.owner)) { throw std::runtime_error(checking.where + ": " + tag + " > <word object=\"" + piece.owner + "\" />: names no object with <words> or an <entry>"); }
			if (!piece.names.holder.empty()) { checkObject(checking, piece.names.holder, tag + " > <names holder>"); }
		}
		for (const Name style : say.styles)
		{
			if (std::any_of(checking.styles.begin(), checking.styles.end(), [&](const WrittenStyle& each) { return each.name == style; })) { continue; }
			std::vector<std::string> names;
			for (const WrittenStyle& each : checking.styles) { names.push_back(each.name); }
			throw std::runtime_error(checking.where + ": " + tag + ": there is no <style name=\"" + style + "\">" + didYouMean(style.str(), names));
		}
	}

	static bool runSay(const CmdSay& say, const Doer& doer)
	{
		return doer.game().say(say);
	}

	static void printSay(std::ostream& o, const CmdSay& say)
	{
		o << "say(" << say.target << ", \"" << joinText(say.pieces) << "\")";
	}

	extern const Verb sayVerb;
	const Verb sayVerb{
		.name = "say",
		.forms = { { "<say>", places::changes, kindOf<CmdSay>() } },
		.read = readSay,
		.make = makeSay,
		.check = checkAs<checkSay>,
		.run = runAs<runSay>,
		.print = printAs<printSay>,
	};
}
