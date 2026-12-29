// places.h
// XML Game Engine
// author: beefviper
// date: Dec 28, 2026

#pragma once

#include "game/condition.h"
#include "xml/document.h"

#include <memory>
#include <string>
#include <vector>

namespace xge
{
	// Whether a tag says where a thing is: <distance>, <touching>, <sees>,
	// <seen>, <here />, <around>, <beside> or <nearest>.
	bool isPlace(const std::string& tag);

	// The places at the start of `node`, into `places`, each as a condition
	// (WrittenCondition::places). Gives back what follows them.
	std::unique_ptr<XmlNode> readPlaces(const XmlNode& node, const std::string& here, std::vector<WrittenCondition>& places);

	// <count> or <distance> as a value: a number of the things it finds
	// (WrittenValue::asks).
	bool isAskedNumber(const std::string& tag);
	WrittenValue readAskedNumber(const XmlNode& node, const std::string& where);

	// The number test a tag is (<atleast>, <below>...), or none.
	bool isNumberTest(const std::string& tag, WrittenCondition::Test& test);

	// A command about things found (<count>, <trigger class>, <chase>,
	// <hunt> or <aim> with places or a class=) as what the engine runs: a
	// condition that finds them (WrittenCondition::ofCommand) with the
	// command about each, or about them all, in it.
	bool isAboutFound(const XmlNode& node);

	// Whether a <hunt> or <chase> is for the place kept in mind, its
	// <remembered /> first in it, and the command as read: for the object
	// named "@remembered".
	bool isForRemembered(const XmlNode& node);
	WrittenCommand readForRemembered(const XmlNode& node, const std::string& where);
	WrittenCommand readAboutFound(const XmlNode& node, const std::string& where);
}
