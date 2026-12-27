// states.cpp
// XML Game Engine
// author: beefviper
// date: Sept 18, 2020

#include "game/states.h"

#include <sstream>

namespace xge
{
	bool passes(Compare compare, float variable, float against) noexcept
	{
		switch (compare)
		{
		case Compare::AtLeast: return variable >= against;
		case Compare::AtMost:  return variable <= against;
		case Compare::Above:   return variable > against;
		case Compare::Below:   return variable < against;
		case Compare::Equal:   return variable == against;
		case Compare::Unequal: return variable != against;
		case Compare::Shows:   return true;
		case Compare::Lowest:  return false; // one of many: Game::holds
		case Compare::Highest: return false;
		}
		return false;
	}

	std::vector<WrittenCondition> flattened(const std::vector<WrittenCondition>& conditions)
	{
		std::vector<WrittenCondition> out;
		for (const WrittenCondition& condition : conditions)
		{
			if (condition.inner.empty())
			{
				out.push_back(condition);
				continue;
			}
			WrittenCondition test = condition;
			test.inner.clear();
			test.first.clear();
			test.commands.clear();
			test.name.clear();
			test.on = WrittenCondition::Moment::Every;
			for (WrittenCondition& each : flattened(condition.inner))
			{
				WrittenCondition both;
				both.line = each.line;
				both.join = WrittenCondition::Join::All;
				// on= is the whole one's: its own, else its holder's.
				both.on = each.on != WrittenCondition::Moment::Every ? each.on : condition.on;
				each.on = WrittenCondition::Moment::Every;
				both.commands = condition.first;
				both.commands.insert(both.commands.end(), each.commands.begin(), each.commands.end());
				each.commands.clear();
				each.name.clear();
				both.parts = { test, std::move(each) };
				out.push_back(std::move(both));
			}
			if (!condition.first.empty() || !condition.commands.empty())
			{
				WrittenCondition own = condition;
				own.inner.clear();
				own.first.clear();
				own.commands = condition.first;
				own.commands.insert(own.commands.end(), condition.commands.begin(), condition.commands.end());
				out.push_back(std::move(own));
			}
		}
		return out;
	}

	std::string describe(const Condition& condition)
	{
		if (condition.on != WrittenCondition::Moment::Every)
		{
			Condition whenever = condition;
			whenever.on = WrittenCondition::Moment::Every;
			return describe(whenever) + (condition.on == WrittenCondition::Moment::Start ? " (as it starts)" : " (as it ends)");
		}
		std::ostringstream text;
		if (condition.join == WrittenCondition::Join::All && condition.parts.empty()) { return "always"; }
		if (condition.join != WrittenCondition::Join::None)
		{
			text << (condition.join == WrittenCondition::Join::All ? "all of (" : "any of (");
			for (std::size_t i = 0; i < condition.parts.size(); ++i)
			{
				text << (i ? "; " : "") << describe(condition.parts[i]);
			}
			text << ")";
			return text.str();
		}

		std::string what = condition.filterObject.empty() ? condition.filterClass : condition.filterObject;
		if (condition.compare == Compare::Shows)
		{
			text << (what.empty() ? "anything" : what) << " shows " << condition.sprite;
			return text.str();
		}
		if (!condition.sprite.empty()) { what += " showing " + condition.sprite; }
		if (!condition.sees.empty())
		{
			text << (what.empty() ? "anything" : what) << " sees " << condition.sees << " past";
			for (const std::string& past : condition.past) { text << " " << past; }
			return text.str();
		}
		if (condition.remaining)
		{
			text << "remaining of " << (what.empty() ? "anything" : what) << " <= " << *condition.remaining;
			return text.str();
		}

		static const char* const signs[] = { " >= ", " <= ", " > ", " < ", " = ", "", " lowest", " highest", " != " };
		static const char* const totals[] = { "", "count of ", "sum of ", "highest of ", "lowest of " };
		text << totals[static_cast<std::size_t>(condition.total)];
		if (!condition.distanceTo.empty())
		{
			text << "distance from " << (what.empty() ? "anything" : what) << " to " << condition.distanceTo;
		}
		else if (condition.total == Total::Count)
		{
			text << (what.empty() ? "anything" : what);
		}
		else
		{
			text << (what.empty() ? "" : what + ".") << condition.variableName;
		}
		text << signs[static_cast<std::size_t>(condition.compare)];
		if (condition.compare == Compare::Lowest || condition.compare == Compare::Highest) { return text.str(); }
		if (condition.live) { text << valueText(*condition.live); }
		else { text << condition.value; }
		if (!condition.filterClass.empty() && !condition.filterObject.empty()) { text << " (class " << condition.filterClass << ")"; }
		return text.str();
	}
}
