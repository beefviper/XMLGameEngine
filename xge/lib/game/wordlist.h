// wordlist.h
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#pragma once

#include <memory>
#include <string>
#include <string_view>
#include <vector>

namespace xge
{
	// The words of a <list>, in capitals, in order and each of them once.
	// The list and the objects that draw from it share the one copy.
	using SharedWords = std::shared_ptr<const std::vector<std::string>>;

	// <list name="english"><path>assets/words/five.txt</path></list>: words
	// objects are drawn from and a condition looks for one among. A file's
	// are parted by spaces and line ends.
	struct WordList
	{
		std::string name;
		std::string path; // of its file; empty when written in the game
		SharedWords words;
	};

	// Words compare without regard to capitals.
	std::string inCapitals(std::string_view word);
	bool isSameWord(std::string_view one, std::string_view other);

	// Ready to draw from and look in; each has to be of the letters A to Z,
	// or std::runtime_error names the one that is not.
	SharedWords wordsOf(std::vector<std::string> words);
	bool isAmong(const SharedWords& words, std::string_view word);

	// <deeds>: what an order can ask for, and the words for each.
	struct Deeds
	{
		struct Deed
		{
			std::string name;
			std::vector<std::string> words; // in capitals
		};
		std::vector<Deed> all;
		// method="start": only so many letters of a word are looked at; 0: all.
		std::size_t letters{ 0 };

		bool isMeant(const std::vector<std::string>& words, std::string_view typed) const;
	};
}
