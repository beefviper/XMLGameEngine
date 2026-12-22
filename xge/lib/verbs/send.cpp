// send.cpp
// XML Game Engine
// author: beefviper
// date: Nov 10, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "load/spelling.h"

#include <algorithm>
#include <cmath>
#include <memory>
#include <optional>
#include <string>

namespace xge
{
	// <send>: A piece from one map to another, or what one holder holds to
	// another.
	static void readSend(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		// With no object=, members of a held class, holder to holder.
		if (node.getAttribute("object").empty())
		{
			readSendHeld(node, where, command, true);
			return;
		}
		command.from = requireAttribute(node, "from", where);
		command.into = requireAttribute(node, "into", where);
		const std::string here = where + " > <send>";
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			if (child->getName() != "column" && child->getName() != "row") { fail(here, "unknown <" + child->getName() + ">; expected a <column> and a <row>, if wanted"); }
		}
		const auto column = findChild(&node, "column");
		const auto row = findChild(&node, "row");
		if (!column != !row) { fail(here, "has a <column> or a <row> and not the other; give both, or neither to keep its cell"); }
		WrittenSend& send = command.own.emplace<WrittenSend>();
		if (column) { send.column = readValue(*column, here); }
		if (row) { send.row = readValue(*row, here); }
	}

	static Command makeSend(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		// With no object=, members of a held class go holder to holder, as a
		// <distribute> sends them.
		if (written.object.empty()) { return makeSendHeld(written, evaluate); }
		CmdSend send{ written.object, written.from, written.into, std::nullopt, std::nullopt, false, 0, false, {}, false };
		const WrittenSend& own = ownOf<WrittenSend>(written);
		if (own.column) { send.column = evaluate(*own.column); }
		if (own.row) { send.row = evaluate(*own.row); }
		return send;
	}

	void checkHeldSend(const CmdSend& send, const Checking& checking)
	{
		// from= and into= each name a holder, or a group of holders, of
		// held items, or of hands with holders of their own. Written in a
		// state, an object is called by its name there (stock, for
		// playing.stock).
		const auto calls = [](const std::string& name, const std::string& wanted)
		{
			return name == wanted || (name.size() > wanted.size() && name.ends_with(wanted) && name[name.size() - wanted.size() - 1] == '.');
		};
		const auto names = [&](const Object& object, const std::string& wanted)
		{
			if (calls(object.name, wanted) || calls(object.groupName, wanted)) { return true; }
			return std::any_of(object.outerGroups.begin(), object.outerGroups.end(), [&](const std::string& group) { return calls(group, wanted); });
		};
		const auto holds = [&](const Object& object) { return checking.parts.holders.has(object.id) || checking.parts.items.has(object.id) || checking.parts.hands.has(object.id); };
		for (const auto& [part, name] : { std::pair{ "from", &send.from }, std::pair{ "into", &send.into } })
		{
			if (std::any_of(checking.objects.begin(), checking.objects.end(), [&](const Object& object) { return holds(object) && names(object, *name); })) { continue; }
			std::vector<std::string> known;
			for (const Object& object : checking.objects)
			{
				if (!checking.parts.holders.has(object.id)) { continue; }
				const std::string& full = object.name;
				known.push_back(full.substr(full.rfind('.') + 1));
			}
			throw std::runtime_error(checking.where + ": " + part + "=\"" + *name + "\" names no holder, nor a group of holders, items or hands" + didYouMean(*name, known));
		}
	}

	static void checkSend(const CmdSend& send, const Checking& checking)
	{
		if (send.held) { checkHeldSend(send, checking); return; }
		checkObject(checking, send.target, "<send>", "object or group");
		checkCellMap(checking, send.from, "<send from=\"" + send.from + "\">");
		checkCellMap(checking, send.into, "<send into=\"" + send.into + "\">");
	}

	static bool runSend(const CmdSend& send, const Doer& doer)
	{
		Game& game = doer.game();
		// Members of a held class, holder to holder; else a piece, map to map.
		if (send.held && send.fits) { return game.holders().sendFitting(send.from, send.into); }
		if (send.held) { return game.holders().sendHeld(send.from, send.into, send.count, send.all, send.sprite, send.selected); }
		const auto cell = [](const std::optional<float>& given) { return given ? std::optional<int>(static_cast<int>(std::lround(*given))) : std::nullopt; };
		return game.cellMaps().sendCells(send.target, send.from, send.into, cell(send.column), cell(send.row));
	}

	static void printSend(std::ostream& o, const CmdSend& send)
	{
		o << "send(" << send.target << ", " << send.from << " into " << send.into;
		if (send.column && send.row) { o << ", " << *send.column << " " << *send.row; }
		o << ")";
	}

	extern const Verb sendVerb;
	const Verb sendVerb{
		.name = "send",
		.forms = { { "<send>", places::changes, kindOf<CmdSend>() } },
		.names = { .into = Naming::Object, .from = Naming::Object },
		.read = readSend,
		.make = makeSend,
		.check = checkAs<checkSend>,
		.run = runAs<runSend>,
		.print = printAs<printSend>,
	};
}
