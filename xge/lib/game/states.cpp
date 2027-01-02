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

	Compare compareOf(WrittenCondition::Test test) noexcept
	{
		switch (test)
		{
		case WrittenCondition::Test::AtLeast: return Compare::AtLeast;
		case WrittenCondition::Test::AtMost:  return Compare::AtMost;
		case WrittenCondition::Test::Above:   return Compare::Above;
		case WrittenCondition::Test::Below:   return Compare::Below;
		case WrittenCondition::Test::Equal:   return Compare::Equal;
		case WrittenCondition::Test::Unequal: return Compare::Unequal;
		case WrittenCondition::Test::Shows:   return Compare::Shows;
		case WrittenCondition::Test::Lowest:  return Compare::Lowest;
		case WrittenCondition::Test::Highest: return Compare::Highest;
		case WrittenCondition::Test::Remaining: break; // Condition::remaining
		}
		return Compare::AtLeast;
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

	namespace
	{
		// " within a distance of hero < 80, nearest 2": each of its places.
		std::string placesText(const Condition& condition)
		{
			using Where = WrittenCondition::Where;
			static const char* const signs[] = { " >= ", " <= ", " > ", " < ", " = ", "", "", "", " != " };
			std::ostringstream text;
			for (const Condition& place : condition.places)
			{
				text << (&place == &condition.places.front() ? " " : ", ");
				const std::string from = !place.filterObject.empty() ? place.filterObject.str() : place.filterClass.str();
				switch (place.place)
				{
				case Where::Distance: text << "at a distance from " << from; break;
				case Where::Touching: text << "touching " << from; break;
				case Where::Sees: text << "that sees " << from; break;
				case Where::Seen: text << "seen by " << from; break;
				case Where::Nearest: text << "nearest " << from; break;
				case Where::Cells:
					if (place.cells.where == CellPlace::Where::Beside)
					{
						text << "in the cell " << (place.cells.down < 0 ? "up" : place.cells.down > 0 ? "down" : "") << (place.cells.down != 0 && place.cells.across != 0 ? "-" : "")
							<< (place.cells.across < 0 ? "left" : place.cells.across > 0 ? "right" : "") << " of ";
					}
					else { text << (place.cells.where == CellPlace::Where::Here ? "in the cell of " : place.cells.straight ? "straight around " : "around "); }
					text << from;
					break;
				case Where::None: break;
				}
				for (const Name past : place.past) { text << " past " << past; }
				if (place.compare == Compare::Shows) { continue; }
				text << (place.place == Where::Nearest ? ", " : signs[static_cast<std::size_t>(place.compare)]);
				if (place.live) { text << valueText(*place.live); }
				else { text << place.value; }
			}
			return text.str();
		}
	}

	std::string insideOf(const WrittenCondition& condition, const std::string& where)
	{
		if (condition.tries || condition.ofCommand) { return where; }
		return where + (condition.talk == TalkPart::Answers ? " > <answers>" : condition.talk == TalkPart::Answer ? " > <answer>" : " > <condition>");
	}

	std::string tagOfTalk(const std::string& name) { return "<talk name=\"" + name + "\">"; }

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
		if (condition.word)
		{
			const Condition::Word& word = *condition.word;
			return "the word of " + what + (word.among ? " is among " + word.list : " is " + (word.object.empty() ? word.text : "that of " + word.object));
		}
		if (condition.compare == Compare::Shows)
		{
			text << (what.empty() ? "anything" : what) << (condition.sprite.empty() ? std::string() : " shows " + condition.sprite) << placesText(condition);
			return text.str();
		}
		if (!condition.sprite.empty()) { what += " showing " + condition.sprite; }
		if (!condition.places.empty()) { what = (what.empty() ? "anything" : what) + placesText(condition); }
		if (condition.remaining)
		{
			text << "remaining of " << (what.empty() ? "anything" : what) << " <= " << *condition.remaining;
			return text.str();
		}

		static const char* const signs[] = { " >= ", " <= ", " > ", " < ", " = ", "", " lowest", " highest", " != " };
		static const char* const totals[] = { "", "count of ", "sum of ", "highest of ", "lowest of " };
		text << totals[static_cast<std::size_t>(condition.total)];
		if (condition.total == Total::Count)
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
