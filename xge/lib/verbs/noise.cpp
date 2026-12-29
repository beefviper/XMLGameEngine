// noise.cpp
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026

#include "verbs/verb.h"
#include "game/game.h"
#include "load/check.h"
#include "load/reading.h"
#include "load/spelling.h"
#include "play/numbers.h"

#include <algorithm>
#include <ostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace xge
{
	// <noise>: Heard by those near enough, past nothing of some classes.
	static void readNoise(const XmlNode& node, const std::string& where, WrittenCommand& command)
	{
		WrittenNoise& noise = command.own.emplace<WrittenNoise>();
		noise.reach = readLeadValue(node, { "past" }, "how far it carries, then a <past class=\"...\" /> for each class it does not carry through", where);
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			if (child->getName() == "past") { noise.past.push_back(requireAttribute(*child, "class", where + " > <noise> > <past>")); }
		}
	}

	static Command makeNoise(const WrittenCommand& written, const ValueEvaluator& evaluate)
	{
		const WrittenNoise& own = ownOf<WrittenNoise>(written);
		const float reach = evaluate(own.reach);
		if (!(reach >= 0.0f)) { throw std::runtime_error("<noise> carries " + formatDisplayNumber(reach) + " pixels; expected 0 or more"); }
		return CmdNoise{ reach, NameStore::program().of(own.past) };
	}

	static void checkNoise(const CmdNoise& noise, const Checking& checking)
	{
		for (const Name& past : noise.past)
		{
			if (std::any_of(checking.objects.begin(), checking.objects.end(), [&](const Object& object) { return object.objClass == past; })) { continue; }
			std::vector<std::string> classes;
			for (const Object& object : checking.objects)
			{
				if (!object.objClass.empty() && std::find(classes.begin(), classes.end(), object.objClass.str()) == classes.end()) { classes.push_back(object.objClass); }
			}
			throw std::runtime_error(checking.where + ": <noise> > <past class=\"" + past.str() + "\">: no object has that class" + didYouMean(past, classes));
		}
	}

	static bool runNoise(const CmdNoise& noise, const Doer& doer)
	{
		if (doer.self) { doer.game().makeNoise(*doer.self, noise.reach, noise.past); }
		return true;
	}

	static void printNoise(std::ostream& o, const CmdNoise& noise)
	{
		o << "noise(" << noise.reach;
		for (const Name& past : noise.past) { o << ", past " << past; }
		o << ")";
	}

	extern const Verb noiseVerb;
	const Verb noiseVerb{
		.name = "noise",
		.forms = { { "<noise>", places::self, kindOf<CmdNoise>() } },
		.read = readNoise,
		.make = makeNoise,
		.check = checkAs<checkNoise>,
		.run = runAs<runNoise>,
		.print = printAs<printNoise>,
	};
}
