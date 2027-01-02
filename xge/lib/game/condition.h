// condition.h
// XML Game Engine
// author: beefviper
// date: Oct 16, 2026

#pragma once

#include "game/command.h"
#include "game/wordlist.h"

#include <optional>
#include <string>
#include <vector>

namespace xge
{
	// A <condition> checked every frame its state is current, told apart by
	// which test tag it holds. <atleast>: if any object matching
	// filterClass/filterObject (same optional-either-or-both filtering as a
	// collision rule) has a variable named `variableName` that has reached
	// that value, the commands fire. <atmost>: the same, when the variable has
	// fallen to that or below - lives 0 is a game over. <above>, <below> and
	// <equal>: more than, less than, the same as. Each of those five compares
	// with a number (the tag's content), or, with variable= on the tag, with
	// another variable, read every frame: object= on the tag names whose, and
	// without it it is the tested object's own (<above object="gun2"
	// variable="score" />). <remaining>: if no more than that many of the
	// matching objects are still in play (<die /> takes one out),
	// the commands fire; remaining 0 is "they are all gone". Leaving both
	// filters empty matches any object, same as an unfiltered collision rule.
	//
	// What is tested can also be a total over the matching objects in play
	// (total="count", "sum", "highest", "lowest"). Which objects those are,
	// `places` says further: each keeps only the ones that are so (near
	// something, in sight of it, in the cells round it). And a
	// condition can be <all> or <any> of several <condition>s (each a test of
	// its own, with no commands), which can hold <all>s and <any>s in turn:
	// then `join` says which, the checks are `parts`, and the condition's own
	// test is not used.
	//
	// sprite= looks only at the objects showing that look; with no test tag,
	// showing it is the test (Test::Shows). A state's condition can hold
	// conditions (`inner`), checked in order only while it holds: `first`
	// (<first>) runs as soon as it holds, before them, and its `commands`
	// (<otherwise>) when none of them does. flattened() turns those into the
	// plain list the engine checks.
	enum class TalkPart { None, Answers, Answer };
	struct WrittenCondition
	{
		enum class Test { AtLeast, AtMost, Remaining, Above, Below, Equal, Shows, Lowest, Highest, Unequal };
		// Where a thing is, measured from what the place's own class= and
		// object= name, or from the object asking when it names neither:
		// <distance>, <touching>, <sees> (it sees that), <seen> (that sees
		// it), <here />, <around> or <beside> (its cells), <nearest>.
		enum class Where { None, Distance, Touching, Sees, Seen, Cells, Nearest };
		enum class Join { None, All, Any };
		// on="start": only the frame it starts holding; on="end": only the
		// frame it stops; left out, every frame it holds.
		enum class Moment { Every, Start, End };

		int line{ 0 }; // of its tag in the game file; 0 when not known
		std::string filterClass;
		std::string filterObject;
		std::string variableName;
		std::string total;    // total="...": "" (each object), count, sum, highest, lowest
		std::string sprite;   // sprite="...": only those showing this look
		// word="you": what its word has to be, one of the three: this text,
		// the word of that object, or one of that <list>.
		struct Word
		{
			std::string text;
			std::string object;
			std::string list;
		};
		std::optional<Word> word;
		// The places its things have to be in, all of them: each is a
		// condition that says `where`, and whose test is of the distance, of
		// how many are touched, or of how many of the nearest are kept.
		std::vector<WrittenCondition> places;
		Where where{ Where::None };
		std::vector<std::string> past; // <sees>, <seen>: classes the line must not cross
		CellPlace cells;               // Where::Cells
		Test test{ Test::AtLeast };
		WrittenValue threshold;      // the test tag's number
		Join join{ Join::None };
		std::vector<WrittenCondition> parts; // <all> or <any>: its <condition>s, <all>s and <any>s
		std::vector<WrittenCondition> inner; // the conditions it holds, checked while it holds
		std::vector<WrittenCommand> first;   // <first>: holding conditions, run before they are checked
		std::vector<WrittenCommand> commands; // holding conditions: its <otherwise>
		std::string name; // name="...": a scene from= this one's can put another in its place
		Moment on{ Moment::Every };
		// In an action or a timer: what runs when it does not hold, the next
		// case of a condition holding conditions (readActionCommands).
		std::vector<WrittenCommand> unheld;
		// <enter> with an <otherwise>: no test; its commands are tried, and
		// `unheld` runs when one of them is refused.
		bool tries{ false };
		// <answers> and each <answer> in it, in a <talk>: no test; its
		// `commands` are the answers, or what an answer says and then does.
		TalkPart talk{ TalkPart::None };
		bool once{ false }; // <once />: an answer given is not offered again
		// A command that holds places (<count>, <trigger class>, <chase>):
		// its things are looked for once and it is run about them, with no
		// condition written, so none is told of.
		bool ofCommand{ false };
		// In an action, a timer or a rule, when its commands name other: the
		// names of what it can find.
		std::vector<std::string> finds;
	};

	// Where the commands of a condition, or of a talk's <answers>, are, for a
	// message: `where` and its tag.
	std::string insideOf(const WrittenCondition& condition, const std::string& where);

	// The test in a condition of an action that finds things for its commands
	// to name as other: the innermost that says class= or names an object
	// other than self and other. Null when it has none.
	const WrittenCondition* finderOf(const WrittenCondition& condition);

	// Conditions holding conditions, as the plain list the engine checks in
	// order: each inner one as an <all> of its holder's test and its own,
	// its holder's <first> before its commands; then the holder alone with
	// its <first> and its <otherwise>, if it has either.
	std::vector<WrittenCondition> flattened(const std::vector<WrittenCondition>& conditions);

	// How a condition's variable is compared, and whether `variable` passes
	// against `against` that way.
	enum class Compare { AtLeast, AtMost, Above, Below, Equal, Shows, Lowest, Highest, Unequal };
	bool passes(Compare compare, float variable, float against) noexcept;
	Compare compareOf(WrittenCondition::Test test) noexcept;

	// What a condition tests: each matching object's variable, a total over
	// the matching objects in play, or nothing but that there are any.
	enum class Total { None, Count, Sum, Highest, Lowest };

	struct Condition
	{
		int line{ 0 }; // WrittenCondition::line
		Name filterClass;
		// "self": the object testing it (a rule's, an action's); `selfReads` are the variables of its own a
		// live number reads (self.worth).
		Name filterObject;
		bool saysSelf{ false };
		Name madeFor;   // the object it was made for at load: self, when none tests it
		Name madeAgainst;   // the same for other, in a rule about touching
		std::vector<Name> otherReads;
		std::vector<Name> selfReads;
		Name variableName;
		Total total{ Total::None };
		Name sprite;     // only those showing this look
		// WrittenCondition::word, its list found.
		struct Word
		{
			std::string text;
			Name object;
			std::string list;
			SharedWords among;
		};
		std::optional<Word> word;
		// WrittenCondition::places, `where` (here `place`), `past` and `cells`.
		std::vector<Condition> places;
		WrittenCondition::Where place{ WrittenCondition::Where::None };
		std::vector<Name> past;
		CellPlace cells;
		// In an action: whether what it matches is what comes after it can
		// call other (finderOf), and whether it says other itself.
		bool finds{ false };
		bool saysOther{ false };
		WrittenCondition::Join join{ WrittenCondition::Join::None };
		std::vector<Condition> parts;
		Compare compare{ Compare::AtLeast };
		float value{};
		// A number that names something that changes as the game runs (an
		// object's variable, where it is: ship.next) is worked out again each
		// time the condition is tested, from this; value is what it was at load.
		std::shared_ptr<const WrittenValue> live;
		std::string where;
		// The objects' variables it names, each with where the expressions
		// read it from: brought up to date from the object before it is
		// worked out, so a variable changed in any way is seen.
		struct Read
		{
			Name owner;
			Name variable;
			float* slot{ nullptr };
		};
		std::vector<Read> reads;
		std::optional<float> remaining;
		std::vector<Command> commands;
		// Commands that name self or others: a list for each object the
		// condition may match, run for each one that holds.
		struct Each
		{
			Name object;
			std::vector<Command> commands;
		};
		std::vector<Each> each;
		// on=: what held last time its state (and scene) was checked, the
		// objects it held for (an empty name for the whole condition), and
		// those whose start or end has not had its commands run yet.
		WrittenCondition::Moment on{ WrittenCondition::Moment::Every };
		struct Edge
		{
			std::vector<Name> held;
			std::vector<Name> due;
		};
		mutable Edge edge;
	};

	// "status.lives <= 0", "count of alien <= 2", "all of (...)": a
	// condition's test in a line, for printing and the inspector.
	std::string describe(const Condition& condition);

	// A <condition> in an action (CmdWhen): what was written, its test once
	// made (none until every object is known), and its commands.
	struct WhenBody
	{
		std::shared_ptr<const WrittenCondition> written;
		std::optional<Condition> test;
		bool tries{ false }; // WrittenCondition::tries
		bool ofCommand{ false }; // WrittenCondition::ofCommand
		TalkPart talk{ TalkPart::None }; // WrittenCondition::talk
		bool once{ false };
		std::vector<bool> aboutFound;   // which commands name other: run for each thing found, the rest once after
		// Its commands made, so checked, for each other thing it can find
		// (WrittenCondition::finds), only until the load's checks.
		std::vector<std::vector<Command>> loadChecks;
		std::vector<Command> commands;
		std::vector<Command> otherwise; // when it does not hold: WrittenCondition::unheld
	};
}
