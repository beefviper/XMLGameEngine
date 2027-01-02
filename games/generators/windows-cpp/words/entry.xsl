<?xml version="1.0" encoding="UTF-8"?>
<!-- entry.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <entry>: the word of a thing, typed, turned a letter at a time or picked on a
     keyboard on the screen once it is asked for (<ask>). How is in entry.h and
     entry.cpp; the game has the Entry of each, and what is done with its word. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="entries" select="$objects[entry]" />
  <xsl:variable name="keys-sizes"><xsl:apply-templates select="$entries" mode="keys-size" /></xsl:variable>
  <xsl:variable name="typed-entries" select="$entries[not(entry/@method = 'turned')]" />
  <!-- those with one word of their own, that are there from the start -->
  <xsl:variable name="wordy" select="$kinds[entry or words][not(@copies)]" />
  <xsl:variable name="wordy-changing" select="$objects[self::object][entry or words/@list or @name = //copy[@word]/@into]" />

  <xsl:template match="entry | entry/@method | entry/most | entry/letters | entry/capitals | entry/digits | entry/spaces | entry/keyboard | entry/keyboard/@style | entry/keyboard/position | entry/keyboard/position/* | entry/done | entry/done/input" mode="knows" />
  <xsl:template match="entry" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not(parent::object/parent::objects)">of one of a group</xsl:when>
      <xsl:when test="../@copies">of what is made while the game runs</xsl:when>
      <xsl:when test="../words">of a thing that has words</xsl:when>
      <xsl:when test="../sprite[2]">of a thing with several looks</xsl:when>
      <xsl:when test="not($screens)">in a game of one state</xsl:when>
      <xsl:when test="../sprite/text[page or paragraph]">on a page</xsl:when>
      <xsl:when test="../sprite/text/word/preceding-sibling::*[self::number or self::choose or self::place]">after a number in its text</xsl:when>
      <xsl:when test="not(@method = 'turned') and //state//demo">typed, in a game with a demo</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="entry/done//*[@who = 'self']" mode="knows" priority="9">of itself, in what is done with a word</xsl:template>
  <xsl:template match="ask" mode="knows"><xsl:if test="not($entries/@name = @object)">of what has no entry</xsl:if></xsl:template>
  <xsl:template match="ask/@object" mode="knows" />
  <!-- ask(typed, typed.word, typedEntry); -->
  <xsl:template match="ask" mode="statement">
    <!-- what was ordered before it may have left the screen -->
    <xsl:variable name="left" select="$screens and preceding-sibling::obey" />
    <xsl:for-each select="$entries[@name = current()/@object]">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:if test="$left"><xsl:text>if (screen() == </xsl:text><xsl:apply-templates select="ancestor::state" mode="screen" /><xsl:text>) { </xsl:text></xsl:if>
      <xsl:value-of select="concat('ask(', $field, ', ', $field, '.word, ')" /><xsl:call-template name="entry-name" /><xsl:text>);</xsl:text>
      <xsl:if test="$left"> }</xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="entry-name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' entry')" /></xsl:call-template></xsl:template>

  <!-- one thing's word to another -->
  <xsl:template match="copy[@word]" mode="knows" priority="3"><xsl:if test="not($objects[@name = current()/@word][count((. | parent::group[words]) | $wordy) = count($wordy)] and $objects[@name = current()/@into][count((. | parent::group[words]) | $wordy) = count($wordy)])">of the word of what has none</xsl:if></xsl:template>
  <xsl:template match="copy/@word | copy[@word]/@into" mode="knows" />
  <xsl:template match="copy[@word]" mode="statement">
    <xsl:apply-templates select="$objects[@name = current()/@into]" mode="field" /><xsl:text>.word = </xsl:text><xsl:apply-templates select="$objects[@name = current()/@word]" mode="field" /><xsl:text>.word;</xsl:text>
  </xsl:template>

  <!-- a word of a thing that is there from the start -->
  <xsl:template match="*" mode="word-held" />
  <xsl:template match="*[entry or words][not(@copies)]" mode="word-held">
    <xsl:text>&#9;&#9;std::string word</xsl:text><xsl:if test="words/word"><xsl:text> = </xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space(words/word)" /></xsl:call-template></xsl:if><xsl:text>;&#10;</xsl:text>
    <xsl:if test=".//@variable[. = 'length'] or //condition[@object = current()/@name]/@variable[. = 'length'] or //@variable[. = concat(current()/@name, '.length')] or //*[not(*)][normalize-space(.) = concat(current()/@name, '.length')]"><xsl:text>&#9;&#9;float length() const { return static_cast&lt;float&gt;(word.size()); }&#10;</xsl:text></xsl:if>
  </xsl:template>

  <!-- constexpr Entry typedEntry{ EntryWay::Typed, 8, "ABC", "name: ", plain, keys }; -->
  <xsl:template name="entry-constants">
    <xsl:if test="$entries"><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$entries">
      <xsl:text>&#9;constexpr Entry </xsl:text><xsl:call-template name="entry-name" /><xsl:text>{ EntryWay::</xsl:text>
      <xsl:choose><xsl:when test="entry/@method = 'panel'">Panel</xsl:when><xsl:when test="entry/@method = 'turned'">Turned</xsl:when><xsl:otherwise>Typed</xsl:otherwise></xsl:choose>
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="string(number(entry/most)) != 'NaN'"><xsl:value-of select="number(entry/most)" /></xsl:when>
        <xsl:otherwise><xsl:text>static_cast&lt;std::size_t&gt;(</xsl:text><xsl:apply-templates select="entry/most" mode="value" /><xsl:text>)</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>, "</xsl:text>
      <xsl:if test="entry/letters or entry/capitals">ABCDEFGHIJKLMNOPQRSTUVWXYZ</xsl:if>
      <xsl:if test="entry/letters">abcdefghijklmnopqrstuvwxyz</xsl:if>
      <xsl:if test="entry/digits">0123456789</xsl:if>
      <xsl:if test="entry/spaces"><xsl:text> </xsl:text></xsl:if>
      <xsl:text>", "</xsl:text>
      <xsl:for-each select="sprite/text/word[1]/preceding-sibling::content"><xsl:call-template name="escaped"><xsl:with-param name="text"><xsl:apply-templates select="." mode="words" /></xsl:with-param></xsl:call-template><xsl:text> </xsl:text></xsl:for-each>
      <xsl:text>", </xsl:text>
      <xsl:for-each select="sprite/text"><xsl:call-template name="text-style" /></xsl:for-each>
      <xsl:if test="not(sprite/text)">{ 16, sf::Color::White }</xsl:if>
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="entry/keyboard/@style"><xsl:call-template name="style-name"><xsl:with-param name="name" select="entry/keyboard/@style" /></xsl:call-template></xsl:when>
        <xsl:when test="sprite/text">
          <xsl:variable name="size"><xsl:apply-templates select="." mode="keys-size" /></xsl:variable>
          <xsl:if test="$size != ''">inSize(</xsl:if>
          <xsl:for-each select="sprite/text"><xsl:call-template name="text-style" /></xsl:for-each>
          <xsl:if test="$size != ''"><xsl:value-of select="concat(', ', $size, ')')" /></xsl:if>
        </xsl:when>
        <xsl:otherwise>{ 16, sf::Color::White }</xsl:otherwise>
      </xsl:choose>
      <xsl:for-each select="entry"><xsl:text>, </xsl:text><xsl:apply-templates select="keyboard/position/x" mode="value" /><xsl:if test="not(keyboard/position/x)">{}</xsl:if><xsl:text>, </xsl:text><xsl:apply-templates select="keyboard/position/y" mode="value" /><xsl:if test="not(keyboard/position/y)">{}</xsl:if></xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- in the Game -->
  <xsl:template name="entry-members">
    <xsl:if test="$entries">
      <xsl:text>
		void type(char letter); // after the key that types it
		bool clickKey(sf::Vector2f at, bool isLeft); // whether it was on the keyboard on the screen
		bool isEntering(); // whether a word is being entered now
		Entering entering;
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="entry-names">
    <xsl:if test="$entries"><xsl:text>		void ask(Thing&amp; thing, std::string&amp; word, const Entry&amp; entry);
		bool isForWord(EntryKey key, bool isDown, bool byPad);
		bool isTaken(Taken taken);
		void finishWord(const Thing* whose);
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="entry-field"><xsl:if test="$entries">&#9;&#9;std::vector&lt;Screen&gt; enteredOver; // the screens there were as the word was asked for&#10;</xsl:if></xsl:template>

  <xsl:template name="entry-functions">
    <xsl:if test="$entries">
      <xsl:text>
	void Game::ask(Thing&amp; thing, std::string&amp; word, const Entry&amp; entry)
	{
		entering.ask(thing, word, entry);
		enteredOver = screens;
	}

	// Not while another screen is over its own, and never again once that is left.
	bool Game::isEntering()
	{
		const bool isLeft = screens.size() &lt; enteredOver.size() || !std::equal(enteredOver.begin(), enteredOver.end(), screens.begin());
		if (isLeft) { entering.stop(); }
		return entering.isAsked() &amp;&amp; screens.size() == enteredOver.size();
	}

	void Game::type(char letter)
	{
		if (isEntering()) { entering.type(letter); }
	}

	bool Game::clickKey(sf::Vector2f at, bool isLeft)
	{
		if (!isEntering())
		{
			entering.playedBy(true);
			return false;
		}
		return isTaken(entering.click(at, isLeft));
	}

	// A key goes down or up: whether it was the word's.
	bool Game::isForWord(EntryKey key, bool isDown, bool byPad)
	{
		if (!isDown)
		{
			entering.letGo(key);
			return false;
		}
		if (!isEntering())
		{
			entering.playedBy(byPad);
			return false;
		}
		return isTaken(entering.press(key, byPad));
	}

	bool Game::isTaken(Taken taken)
	{
		if (taken == Taken::Done) { finishWord(entering.stop()); }
		return taken != Taken::No;
	}

	// What is done with a word once it is there.
	void Game::finishWord(const Thing* whose)
	{
</xsl:text>
      <xsl:for-each select="$entries[entry/done/input/*]">
        <xsl:text>&#9;&#9;</xsl:text><xsl:if test="position() &gt; 1">else </xsl:if><xsl:text>if (whose == &amp;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
        <xsl:for-each select="entry/done/input/*"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="entry-header">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'entry.h'" /></xsl:call-template>
    <xsl:text>//
// A word a person enters: typed, picked on a keyboard on the screen, or its letters
// turned one by one.

#pragma once

#include "verbs.h"

#include &lt;SFML/Window/Keyboard.hpp&gt;

#include &lt;...&gt;

enum class EntryWay { Typed, Panel, Turned };

struct Entry
{
	EntryWay way;
	std::size_t most; // letters
	std::string_view letters; // those it takes, in the order they are turned
	std::string_view before; // what its text says before the word
	Style style; // of that text
	Style keys; // of the letters on the keyboard
	std::optional&lt;float&gt; x; // where that is, if not along the bottom
	std::optional&lt;float&gt; y;
};

</xsl:text><xsl:if test="$keys-sizes != ''"><xsl:text>constexpr Style inSize(Style style, unsigned size)
{
	style.size = size;
	return style;
}

</xsl:text></xsl:if><xsl:text>// What a key does to a word. Yes, No and Start are a pad's.
enum class EntryKey { Up, Down, Left, Right, Space, Enter, Back, Yes, No, Start, Letter, None };
EntryKey entryKeyOf(sf::Keyboard::Key key, bool isTurned);

template &lt;typename Pad&gt;
EntryKey entryKeyOf(Pad button)
{
	switch (button)
	{
	case Pad::Up: return EntryKey::Up;
	case Pad::Down: return EntryKey::Down;
	case Pad::Left: return EntryKey::Left;
	case Pad::Right: return EntryKey::Right;
	case Pad::A: return EntryKey::Yes;
	case Pad::B: return EntryKey::No;
	case Pad::Start: return EntryKey::Start;
	default: return EntryKey::None;
	}
}

// Whether a key was the word's, and the last of it.
enum class Taken { No, Yes, Done };

class Entering
{
public:
	void ask(const Thing&amp; thing, std::string&amp; word, const Entry&amp; entry);
	const Thing* stop(); // whose it was
	bool isAsked() const { return word != nullptr; }
	bool isTurned() const { return word &amp;&amp; entry.way == EntryWay::Turned; }

	Taken press(EntryKey key, bool byPad);
	void letGo(EntryKey key);
	void type(char letter);
	Taken click(sf::Vector2f at, bool isLeft);
	void playedBy(bool isPadOrMouse) { byButtons = isPadOrMouse; }
	void pass(float seconds);

	// The cursor and the keyboard, to draw over the picture. Letters are where their
	// line begins, not where the first of them has its ink.
	std::vector&lt;Thing&gt; drawn() const;

private:
	struct Keyboard
	{
		std::vector&lt;std::string&gt; keys; // ten in a row
		sf::Vector2f corner;
		sf::Vector2f cell;
		std::size_t rows = 0;
	};
	Keyboard keyboard() const;
	bool takes(char letter) const { return entry.letters.find(letter) != std::string_view::npos; }
	Taken turn(EntryKey key);
	Taken pick(std::size_t which);
	void goOn(EntryKey key);
	void keepGoing(EntryKey key);
	void move(EntryKey way);

	const Thing* whose = nullptr;
	std::string* word = nullptr;
	Entry entry{};
	float blink = 0; // how long the cursor has been there
	std::size_t at = 0; // the letter being turned
	bool isOpen = false; // the keyboard
	std::size_t key = 0; // where its cursor is
	bool isSteered = false; // since a letter was typed
	bool isSmall = false;
	bool isTyping = false; // what the last key types is the word's
	bool byButtons = false; // the last press was a pad's or the mouse's
	EntryKey again = EntryKey::None; // held
	float untilAgain = 0;
};
</xsl:text>
  </xsl:template>

  <xsl:template name="entry-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'entry.cpp'" /></xsl:call-template>
    <xsl:text>
#include "entry.h"

#include &lt;...&gt;

// how wide a letter is, with the space it keeps (main.cpp)
float wide(char letter, const Style&amp; style);

namespace
{
	constexpr std::size_t keysAcross = 10;
	constexpr float firstAgain = 0.4f; // seconds a key is held before it goes on
	constexpr float eachAgain = 0.08f;

	float across(const std::string&amp; text, const Style&amp; style)
	{
		float width = 0;
		for (const char letter : text) { width += wide(letter, style); }
		return width;
	}

	Thing bar(sf::Vector2f position, sf::Vector2f size, sf::Color color)
	{
		Thing thing;
		thing.position = position;
		thing.size = size;
		thing.color = color;
		return thing;
	}
	Thing letters(const std::string&amp; text, sf::Vector2f corner, const Style&amp; style)
	{
		Thing thing;
		write(thing, text, style);
		thing.position = corner;
		return thing;
	}
}

EntryKey entryKeyOf(sf::Keyboard::Key key, bool isTurned)
{
	using Key = sf::Keyboard::Key;
	switch (key)
	{
	case Key::Up: return EntryKey::Up;
	case Key::Down: return EntryKey::Down;
	case Key::Left: return EntryKey::Left;
	case Key::Right: return EntryKey::Right;
	case Key::Space: return EntryKey::Space;
	case Key::Enter: return EntryKey::Enter;
	case Key::Backspace: return EntryKey::Back;
	default: break;
	}
	// where none is typed, W, A, S and D are ways as in any game
	if (isTurned &amp;&amp; key == Key::W) { return EntryKey::Up; }
	if (isTurned &amp;&amp; key == Key::S) { return EntryKey::Down; }
	if (isTurned &amp;&amp; key == Key::A) { return EntryKey::Left; }
	if (isTurned &amp;&amp; key == Key::D) { return EntryKey::Right; }
	const bool isLetter = (key &gt;= Key::A &amp;&amp; key &lt;= Key::Num9) || (key &gt;= Key::LBracket &amp;&amp; key &lt;= Key::Hyphen)
		|| (key &gt;= Key::Add &amp;&amp; key &lt;= Key::Divide) || (key &gt;= Key::Numpad0 &amp;&amp; key &lt;= Key::Numpad9);
	return isLetter ? EntryKey::Letter : EntryKey::None;
}

void Entering::ask(const Thing&amp; thing, std::string&amp; of, const Entry&amp; how)
{
	const bool was = byButtons;
	*this = {};
	byButtons = was;
	whose = &amp;thing;
	word = &amp;of;
	entry = how;
	isOpen = entry.way == EntryWay::Panel || (entry.way == EntryWay::Typed &amp;&amp; byButtons);
	*word = entry.way == EntryWay::Turned ? std::string(entry.most, entry.letters.front()) : std::string();
}

const Thing* Entering::stop()
{
	word = nullptr;
	again = EntryKey::None;
	return std::exchange(whose, nullptr);
}

Taken Entering::press(EntryKey pressed, bool byPad)
{
	again = EntryKey::None;
	isTyping = false;
	if (entry.way == EntryWay::Turned) { return turn(pressed); }
	if (byPad &amp;&amp; !isOpen)
	{
		isOpen = true;
		return Taken::Yes;
	}
	const bool isWay = pressed &lt;= EntryKey::Right;
	const bool takesSpace = takes(' ') &amp;&amp; !isSteered;
	if (pressed == EntryKey::Start || (pressed == EntryKey::Enter &amp;&amp; !(isOpen &amp;&amp; isSteered))) { return Taken::Done; }
	if (pressed == EntryKey::Back || pressed == EntryKey::No || (isWay &amp;&amp; isOpen)) { goOn(pressed); }
	else if (isOpen &amp;&amp; (pressed == EntryKey::Yes || pressed == EntryKey::Enter || (pressed == EntryKey::Space &amp;&amp; !takesSpace))) { return pick(key); }
	else { isTyping = !isWay; }
	return pressed == EntryKey::None ? Taken::No : Taken::Yes;
}

// Up and down turn a letter, right is on to the next, and after the last the word
// is done.
Taken Entering::turn(EntryKey pressed)
{
	if (pressed == EntryKey::None) { return Taken::No; }
	if (pressed == EntryKey::Enter || pressed == EntryKey::Start) { return Taken::Done; }
	if (pressed == EntryKey::Right || pressed == EntryKey::Space || pressed == EntryKey::Yes)
	{
		blink = 0;
		return ++at &lt; entry.most ? Taken::Yes : Taken::Done;
	}
	if (pressed != EntryKey::Letter) { goOn(pressed); }
	return Taken::Yes;
}

// A key that goes on while it is held.
void Entering::goOn(EntryKey pressed)
{
	keepGoing(pressed);
	again = pressed;
	untilAgain = firstAgain;
}

void Entering::letGo(EntryKey let)
{
	if (again == let) { again = EntryKey::None; }
}

void Entering::pass(float seconds)
{
	blink += seconds;
	if (again == EntryKey::None) { return; }
	for (untilAgain -= seconds; untilAgain &lt;= 0; untilAgain += eachAgain) { keepGoing(again); }
}

void Entering::keepGoing(EntryKey pressed)
{
	blink = 0;
	const bool isWay = pressed &lt;= EntryKey::Right;
	if (entry.way == EntryWay::Turned)
	{
		if (pressed == EntryKey::Up || pressed == EntryKey::Down)
		{
			char&amp; letter = word-&gt;at(at);
			const std::size_t count = entry.letters.size();
			letter = entry.letters[(entry.letters.find(letter) + (pressed == EntryKey::Up ? 1 : count - 1)) % count];
		}
		else if (at &gt; 0) { --at; }
	}
	else if (isWay) { move(pressed); }
	else if (!word-&gt;empty()) { word-&gt;pop_back(); }
}

void Entering::type(char letter)
{
	if (!isTyping || word-&gt;size() &gt;= entry.most) { return; }
	if (!takes(letter) &amp;&amp; letter &gt;= 'a' &amp;&amp; letter &lt;= 'z') { letter = static_cast&lt;char&gt;(letter - 'a' + 'A'); }
	if (!takes(letter)) { return; }
	*word += letter;
	isSteered = false;
	blink = 0;
}

Entering::Keyboard Entering::keyboard() const
{
	Keyboard board;
	const auto add = [&amp;board](std::string_view letters)
	{
		for (const char letter : letters) { board.keys.emplace_back(1, letter); }
	};
	const bool hasSmall = takes('a');
	if (takes('0')) { add("1234567890"); }
	if (takes('A')) { add(hasSmall &amp;&amp; isSmall ? "abcdefghijklmnopqrstuvwxyz" : "ABCDEFGHIJKLMNOPQRSTUVWXYZ"); }
	if (hasSmall) { board.keys.emplace_back("aA"); }
	if (takes(' ')) { add(" "); }
	board.keys.emplace_back("&lt;");
	board.keys.emplace_back("OK");

	const auto tall = static_cast&lt;float&gt;(entry.keys.size);
	board.cell = { std::ceil(across("OK", entry.keys) + tall / 2), std::ceil(tall * 1.75f) };
	board.rows = (board.keys.size() + keysAcross - 1) / keysAcross;
	board.corner.x = entry.x.value_or(std::round((windowWidth - board.cell.x * static_cast&lt;float&gt;(std::min(board.keys.size(), keysAcross))) / 2));
	board.corner.y = entry.y.value_or(windowHeight - board.cell.y * static_cast&lt;float&gt;(board.rows) - tall);
	return board;
}

// To the next key that way, round from one side to the other.
void Entering::move(EntryKey way)
{
	const Keyboard board = keyboard();
	std::size_t row = key / keysAcross;
	std::size_t column = key % keysAcross;
	if (way == EntryKey::Up) { row = (row + board.rows - 1) % board.rows; }
	if (way == EntryKey::Down) { row = (row + 1) % board.rows; }
	const std::size_t wide = std::min(keysAcross, board.keys.size() - row * keysAcross);
	if (way == EntryKey::Left) { column = (column + wide - 1) % wide; }
	if (way == EntryKey::Right) { column = (column + 1) % wide; }
	key = row * keysAcross + std::min(column, wide - 1);
	isSteered = true;
}

Taken Entering::pick(std::size_t which)
{
	const std::string picked = keyboard().keys.at(which);
	key = which;
	if (picked == "OK") { return Taken::Done; }
	if (picked == "aA") { isSmall = !isSmall; }
	else if (picked == "&lt;") { keepGoing(EntryKey::Back); }
	else
	{
		isTyping = true;
		type(picked.front());
		isTyping = false;
	}
	isSteered = true;
	return Taken::Yes;
}

// A click opens the keyboard, and picks the key it is on.
Taken Entering::click(sf::Vector2f place, bool isLeft)
{
	if (entry.way == EntryWay::Turned) { return Taken::No; }
	if (!isOpen)
	{
		isOpen = true;
		return Taken::Yes;
	}
	const Keyboard board = keyboard();
	const sf::Vector2f in = (place - board.corner).componentWiseDiv(board.cell);
	if (!isLeft || in.x &lt; 0 || in.y &lt; 0 || in.x &gt;= static_cast&lt;float&gt;(keysAcross)) { return Taken::No; }
	const std::size_t which = static_cast&lt;std::size_t&gt;(in.y) * keysAcross + static_cast&lt;std::size_t&gt;(in.x);
	return which &lt; board.keys.size() ? pick(which) : Taken::No;
}

std::vector&lt;Thing&gt; Entering::drawn() const
{
	std::vector&lt;Thing&gt; all;
	if (!whose-&gt;visible) { return all; }

	// under where the next letter comes, or the one that is turned: half a second
	// there, half a second not
	if (std::fmod(blink, 1.0f) &lt; 0.5f)
	{
		const bool isTurning = entry.way == EntryWay::Turned;
		const std::string before = std::string(entry.before) + (isTurning ? word-&gt;substr(0, at) : *word);
		const std::string over = isTurning &amp;&amp; word-&gt;at(at) != ' ' ? std::string(1, word-&gt;at(at)) : "A";
		const float thick = std::max(1.0f, std::round(static_cast&lt;float&gt;(entry.style.size) / 8));
		const sf::Vector2f under{ whose-&gt;position.x + across(before, entry.style), whose-&gt;position.y + static_cast&lt;float&gt;(entry.style.size) + thick };
		all.push_back(bar({ std::round(under.x), std::round(under.y) }, { std::round(across(over, entry.style)), thick }, entry.style.color));
	}
	if (!isOpen) { return all; }

	const Keyboard board = keyboard();
	const Style shown = entry.keys;
	const sf::Color ground = shown.color == sf::Color::Black ? sf::Color::White : sf::Color::Black;
	const sf::Vector2f size{ board.cell.x * static_cast&lt;float&gt;(std::min(board.keys.size(), keysAcross)), board.cell.y * static_cast&lt;float&gt;(board.rows) };
	for (const float edge : { 4.0f, 2.0f })
	{
		all.push_back(bar(board.corner - sf::Vector2f{ edge, edge }, size + sf::Vector2f{ edge, edge } * 2.0f, edge &gt; 2 ? shown.color : ground));
	}
	for (std::size_t i = 0; i &lt; board.keys.size(); ++i)
	{
		const sf::Vector2f corner = board.corner + board.cell.componentWiseMul({ static_cast&lt;float&gt;(i % keysAcross), static_cast&lt;float&gt;(i / keysAcross) });
		Style its = shown;
		if (i == key)
		{
			all.push_back(bar(corner, board.cell, shown.color));
			its.color = ground;
		}
		const auto tall = static_cast&lt;float&gt;(its.size);
		if (board.keys[i] == " ")
		{
			all.push_back(bar({ corner.x + std::round(board.cell.x / 4), corner.y + std::round(board.cell.y * 0.65f) }, { std::round(board.cell.x / 2), std::max(1.0f, std::round(tall / 8)) }, its.color));
			continue;
		}
		const sf::Vector2f free = board.cell - sf::Vector2f{ across(board.keys[i], its), tall };
		all.push_back(letters(board.keys[i], corner + sf::Vector2f{ std::round(free.x / 2), std::round(free.y / 2) }, its));
	}
	return all;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
