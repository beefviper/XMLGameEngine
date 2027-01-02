// check.h
// XML Game Engine
// author: beefviper
// date: Oct 29, 2026

#pragma once

#include "game/parts.h"

#include "audio/sound.h"
#include "game/command.h"
#include "game/object.h"
#include "game/random.h"
#include "game/states.h"
#include "play/particles.h"

#include <map>
#include <set>
#include <string>
#include <vector>

namespace xge
{
	// The load-time checks of every name a game file uses, once its objects,
	// states, sounds and paths are built: what the schema cannot see. Each
	// stops the load with what to write instead (see load/spelling.h).

	// The object a command names: its exact name (aliens.3.2), the name
	// from the file (aliens), or the name of its <group> - the same lookup
	// Game::find does while the game runs.
	const Object* findObject(const std::vector<Object>& objects, const std::string& name);

	// Every name an object can be called by (its own and its group's),
	// for a message about one the game does not have.
	std::vector<std::string> objectNames(const std::vector<Object>& objects);

	// A color is one of the engine's color names; anything else would draw nothing.
	void checkColor(const std::string& name, const std::string& where);

	// Which objects can fly each path: those a <follow> anywhere sends
	// (itself, in an object's own commands, or every one of the name or
	// group it names), and those of a path whose step sends its flier on
	// along another.
	std::map<std::string, std::set<std::string>> followersOf(const std::vector<State>& states, const std::vector<Object>& objects,
		const std::map<std::string, Path>& paths);

	// The palettes the <become style>s can give each object, by its name,
	// each style once (see Evaluator::makePalettes).
	using WantedPalettes = std::map<std::string, std::vector<std::string>>;

	// What a verb's check is given (Verb::check, verbs/verb.h): the game as
	// it was built, and where the command is, for a message.
	struct Checking
	{
		const std::vector<State>& states;
		const std::vector<Object>& objects;
		const std::vector<SoundDesc>& sounds;
		const std::map<std::string, Path>& paths;
		const std::vector<WrittenStyle>& styles;
		WantedPalettes& wanted;
		const std::string& where;
		const Parts& parts;
		const std::vector<RandomWay>& randoms;
		const std::vector<ParticleKind>& particles;
		const Deeds& deeds;
	};

	// What the verbs' checks share. Each throws std::runtime_error saying
	// where, what was written and what there is instead.
	// `what` (a tag, as "<chase>") names an object, or an object or group.
	void checkObject(const Checking& checking, const std::string& name, const std::string& what, const char* kind = "object");
	// `what` (as "<push state=\"menu\" />") names a state.
	void checkState(const Checking& checking, const std::string& name, const std::string& what);
	// <play> or <silence> names a sound.
	void checkSound(const Checking& checking, const char* verb, const std::string& name);
	// <enter> or <reset> names a scene, or a way some scene has.
	void checkScene(const Checking& checking, const char* verb, const WhichScene& which);
	// A <particle> of the game's.
	void checkParticle(const std::vector<ParticleKind>& particles, const std::string& name, const std::string& what);
	// A text a <say> adds to: a page of some height, with no <rate>.
	void checkSaidOn(const Checking& checking, Name target, const std::string& tag);
	// A <deed> of the game's.
	void checkDeed(const Deeds& deeds, const std::string& name, const std::string& what);
	// A map of cells a command names (a spawn's or a send's into=).
	void checkCellMap(const Checking& checking, const std::string& map, const std::string& tag);
	// The variable a command names: owner.variable, the variable after the
	// last dot (the owner may be a path).
	void checkVariable(const Checking& checking, const VariableName& target, const std::string& tag);
	// Whether an object of that name has a word (<words>, <entry>).
	bool holdsWord(const Checking& checking, Name name);
	// A command's group of letters: its members hold words, and are in rows
	// when one of them is asked for.
	void checkLetters(const Checking& checking, Name group, bool inRows, const std::string& tag);
	// That every member of a group a command changes has a look.
	void checkMembersLook(const Checking& checking, Name group, Name sprite, const std::string& tag);
	// Whether a name is a group's and no object's.
	bool isGroup(const std::vector<Object>& objects, const std::string& name);
	// A variable's owner that is a group, not one object: refused, since
	// which member is meant cannot be told.
	void refuseGroupOwner(const Checking& checking, const std::string& owner, const std::string& tag);
	// For players.current, a member of players (which must take turns);
	// null for any other name.
	const Object* currentMember(const Checking& checking, const std::string& owner, const std::string& tag);
	// A command writing what its object follows (update="live"): it would
	// be undone at the end of the frame, so it is a mistake.
	void refuseFollowed(const Checking& checking, const VariableName& target, const std::string& tag);
	// A <become style>: the style exists, and the object is to be given its
	// palette.
	void wantPalette(const Checking& checking, const Object& object, const std::string& style);

	// Every command of every state, scene, object and path checked for the
	// names it uses and for being in a place where it does something
	// (the places of its verb, verbs/verb.h); hands back the palettes the <become style>s ask for.
	WantedPalettes checkReferences(const Parts& parts, const std::vector<State>& states, const std::vector<Object>& objects, const std::vector<SoundDesc>& sounds,
		const std::map<std::string, Path>& paths, const std::vector<WrittenStyle>& styles, const std::vector<RandomWay>& randoms, const std::vector<ParticleKind>& particles, const Deeds& deeds);
}
