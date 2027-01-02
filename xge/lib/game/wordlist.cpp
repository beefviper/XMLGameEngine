// wordlist.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027

#include "game/wordlist.h"

#include <algorithm>
#include <memory>
#include <stdexcept>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace xge
{
	namespace
	{
		char capital(char letter) { return letter >= 'a' && letter <= 'z' ? static_cast<char>(letter - 'a' + 'A') : letter; }
	}

	std::string inCapitals(std::string_view word)
	{
		std::string capitals(word);
		std::transform(capitals.begin(), capitals.end(), capitals.begin(), capital);
		return capitals;
	}

	bool isSameWord(std::string_view one, std::string_view other)
	{
		return std::equal(one.begin(), one.end(), other.begin(), other.end(), [](char a, char b) { return capital(a) == capital(b); });
	}

	SharedWords wordsOf(std::vector<std::string> words)
	{
		for (std::string& word : words)
		{
			const std::string capitals = inCapitals(word);
			if (capitals.empty() || !std::all_of(capitals.begin(), capitals.end(), [](char c) { return c >= 'A' && c <= 'Z'; }))
			{
				throw std::runtime_error("'" + word + "' is not a word of the letters A to Z");
			}
			word = capitals;
		}
		std::sort(words.begin(), words.end());
		words.erase(std::unique(words.begin(), words.end()), words.end());
		return std::make_shared<const std::vector<std::string>>(std::move(words));
	}

	bool Deeds::isMeant(const std::vector<std::string>& words, std::string_view typed) const
	{
		const std::size_t most = letters == 0 ? std::string_view::npos : letters;
		return std::any_of(words.begin(), words.end(), [&](std::string_view word) { return isSameWord(word.substr(0, most), typed.substr(0, most)); });
	}

	bool isAmong(const SharedWords& words, std::string_view word)
	{
		return words && std::binary_search(words->begin(), words->end(), inCapitals(word));
	}
}
