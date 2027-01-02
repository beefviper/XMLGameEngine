<?xml version="1.0" encoding="UTF-8"?>
<!-- page.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <page>, <paragraph> and <content style>: a text set in lines, its lines in
     pages, some of its words in a style of their own; its letters come one by one
     (<rate>), and <read> goes on. What each says is in Game::turnPages; how it is
     set, in pages.cpp. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:files="urn:xge:files"
    exclude-result-prefixes="files">

  <xsl:variable name="paged" select="//objects//sprite/text[page or paragraph or content/@style]" />
  <xsl:variable name="readers" select="$paged/ancestor::*[self::object or self::member or self::group][1]" />
  <xsl:variable name="let-out" select="$paged/page/rate" />

  <xsl:template match="text/page | text/page/@align | text/page/@method | text/page/* | page/rate/@sound | text/paragraph | paragraph/content | paragraph/number | text/content/@style | paragraph/content/@style" mode="knows" priority="1" />
  <xsl:template match="text[page or paragraph or content/@style]" mode="knows" priority="5">
    <xsl:choose>
      <xsl:when test="ancestor::map or ancestor::group">as a page, for one of a group</xsl:when>
      <xsl:when test="../../sprite[2]">as a page, of a thing with several looks</xsl:when>
      <xsl:when test="not(@style) and not(size)">words with no size</xsl:when>
      <xsl:when test="ancestor::object[1][collisions or velocity]">as a page, that moves or that something can touch</xsl:when>
      <xsl:when test="page/rate/@sound = $followed/@name">as a page, with a sound that follows it</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="text[page or content/@style]/*[self::letter or self::choose or self::word] | paragraph/*[self::letter or self::choose or self::word]" mode="knows" priority="5">in a page</xsl:template>
  <xsl:template match="paragraph/number[*] | text[page or content/@style]/number[*]" mode="knows" priority="5">worked out in a page</xsl:template>
  <xsl:template match="object[sprite/text[page or paragraph or content/@style]]/variables/variable[contains(' page pages unread reading talking ', concat(' ', @name, ' '))]" mode="knows" priority="5">named as a field of its own</xsl:template>

  <!-- its words are written by turnPages -->
  <xsl:template match="sprite[text[page or paragraph or content/@style]]" mode="look" priority="5" />

  <xsl:template name="page-types">
    <xsl:if test="$paged">
      <xsl:text>
// Some words of a page where they are drawn: in one style, on one line.
struct Placed
{
	std::string text;
	unsigned size = 0;
	sf::Color color;
</xsl:text>
      <xsl:if test="$fonts[2]"><xsl:text>	Font font = {};&#10;</xsl:text></xsl:if>
      <xsl:text>	sf::Vector2f position; // on the line they stand on, from the top left of the page
	std::size_t page = 1;
	bool goesOn = false; // the word before them, in another style
};

// A text set on its pages, and how far it has been read.
struct Reading
{
	std::string text;
	std::vector&lt;Placed&gt; words;
	std::vector&lt;std::size_t&gt; letters{ 0 }; // on each page, without the spaces
	std::size_t at = 1; // the page that is read
	float shown = 0; // so many letters of it
</xsl:text>
      <xsl:if test="$said-on"><xsl:text>	std::size_t gone = 0; // the paragraphs there was no room for&#10;</xsl:text></xsl:if>
      <xsl:text></xsl:text>
      <xsl:if test="$let-out"><xsl:text>	float rate = 0; // of them come in a second; 0: all at once&#10;</xsl:text></xsl:if>
      <xsl:text>};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="page-fields">
    <xsl:if test="$paged">
      <xsl:text>	std::optional&lt;Reading&gt; reading; // drawn as its words when it has any
	float page = 1;
	float pages = 1;
	float unread = 0; // letters of its page still to come
</xsl:text>
      <xsl:if test="$talks">&#9;float talking = 0; // whether somebody does, on it&#10;</xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="page-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:if test="count(. | $readers) = count($readers)"><xsl:value-of select="concat($indent, 'readAgain(', $thing, ');&#10;')" /></xsl:if>
    <xsl:if test="count(. | $said-on) = count($said-on)"><xsl:value-of select="$indent" /><xsl:call-template name="said-name" /><xsl:text>.clear();&#10;</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="page-names">
    <xsl:if test="$paged"><xsl:value-of select="concat('&#9;&#9;void turnPages(', substring('float elapsed', 1, 13 * boolean($let-out)), ');&#10;')" /></xsl:if>
  </xsl:template>
  <!-- each frame, or as the game starts -->
  <xsl:template name="pages-turned">
    <xsl:param name="elapsed" select="'elapsed'" />
    <xsl:if test="$paged"><xsl:value-of select="concat('&#9;&#9;turnPages(', substring($elapsed, 1, 9 * boolean($let-out)), ');&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template name="page-functions">
    <xsl:if test="$paged">
      <xsl:text>
	// What each page says now</xsl:text><xsl:if test="$let-out">; its letters come while it is shown</xsl:if><xsl:text>.
	void Game::turnPages(</xsl:text><xsl:if test="$let-out">float elapsed</xsl:if><xsl:text>)
	{
</xsl:text>
      <xsl:if test="$let-out">
        <xsl:text>		const auto passing = [&amp;](const Thing&amp; page)
		{
			const auto isIt = [&amp;](const Thing* thing) { return thing == &amp;page; };
			return page.visible &amp;&amp; std::ranges::any_of(things</xsl:text><xsl:if test="$screens">()</xsl:if><xsl:text>, isIt) ? elapsed : 0;
		};
</xsl:text>
      </xsl:if>
      <xsl:for-each select="$paged">
        <xsl:variable name="thing" select="ancestor::object[1]" />
        <xsl:variable name="field"><xsl:apply-templates select="$thing" mode="field" /></xsl:variable>
        <xsl:variable name="call">
          <xsl:variable name="rolls" select="count($thing | $said-on) = count($said-on)" />
          <xsl:if test="$rolls"><xsl:value-of select="concat('rollPage(', $field, ', ')" /><xsl:for-each select="$thing"><xsl:call-template name="said-name" /></xsl:for-each></xsl:if>
          <xsl:if test="not($rolls)">
          <xsl:variable name="talked-on" select="$thing/@name = $talks/spoken/@object" />
          <xsl:value-of select="concat('turnPage(', $field, ', ', substring(concat('wordsOn(', $field, ', '), 1, 99 * $talked-on), '{&#10;')" />
          <xsl:if test="not(paragraph)"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:call-template name="paragraph-said"><xsl:with-param name="text" select="." /><xsl:with-param name="thing" select="$field" /></xsl:call-template><xsl:text>,&#10;</xsl:text></xsl:if>
          <xsl:for-each select="paragraph"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:call-template name="paragraph-said"><xsl:with-param name="text" select=".." /><xsl:with-param name="thing" select="$field" /></xsl:call-template><xsl:text>,&#10;</xsl:text></xsl:for-each>
          <xsl:text>&#9;&#9;}</xsl:text><xsl:if test="$talked-on">)</xsl:if>
          </xsl:if>
          <xsl:text>, </xsl:text><xsl:call-template name="text-style" /><xsl:text>, { </xsl:text>
          <xsl:variable name="paper">
            <xsl:for-each select="page/width | page/height | page/gap"><xsl:sort select="string-length(substring-before(' width height gap ', name()))" data-type="number" /><xsl:value-of select="concat(', .', name(), ' = ')" /><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$field" /></xsl:apply-templates></xsl:for-each>
            <xsl:text>, .apart = </xsl:text>
            <xsl:apply-templates select="page/apart" mode="value"><xsl:with-param name="self" select="$field" /></xsl:apply-templates>
            <xsl:if test="not(page/apart)"><xsl:value-of select="(size | /game/styles/style[@name = current()/@style][not(current()/size)]/size)[1] div 2" /><xsl:if test="((size | /game/styles/style[@name = current()/@style][not(current()/size)]/size)[1]) mod 2 = 1">f</xsl:if></xsl:if>
            <xsl:for-each select="page/@align[not(. = 'left')]"><xsl:text>, .align = Align::</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="string(.)" /></xsl:call-template></xsl:for-each>
            <xsl:if test="page/@method = 'best' and page/width">, .best = true</xsl:if>
            <xsl:for-each select="page/rate"><xsl:text>, .rate = </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$field" /></xsl:apply-templates></xsl:for-each>
          </xsl:variable>
          <xsl:value-of select="concat(substring($paper, 3), ' }')" />
          <xsl:if test="$let-out and not($rolls)"><xsl:value-of select="concat(', passing(', $field, ')')" /></xsl:if>
          <xsl:text>)</xsl:text>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="page/rate/@sound"><xsl:value-of select="concat('&#9;&#9;if (', $call, ') { play(')" /><xsl:call-template name="sound-name"><xsl:with-param name="name" select="page/rate/@sound" /></xsl:call-template><xsl:text>); }&#10;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $call, ';&#10;')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:for-each select="$thing">
          <xsl:variable name="hangs"><xsl:apply-templates select="." mode="hangs-on-size" /></xsl:variable>
          <xsl:if test="$hangs != ''"><xsl:apply-templates select="." mode="put-in-place" /></xsl:if>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text>	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- { { "On day " + shown(day.count), plain }, { " lamp", square } }: pieces in one
       style together -->
  <xsl:template name="paragraph-said">
    <xsl:param name="text" />
    <xsl:param name="thing" />
    <xsl:variable name="pieces" select="content | number | word | names" />
    <xsl:text>{</xsl:text>
    <xsl:for-each select="$pieces">
      <xsl:variable name="at" select="position()" />
      <xsl:variable name="begins" select="$at = 1 or not(string($pieces[$at - 1]/@style) = string(@style))" />
      <xsl:variable name="ends" select="$at = last() or not(string($pieces[$at + 1]/@style) = string(@style))" />
      <!-- a comma and its like stand against the word before -->
      <xsl:variable name="space" select="substring(' ', 1, number($at &gt; 1 and not(self::content and contains('.,;:!?)', substring(normalize-space(.), 1, 1)))))" />
      <xsl:if test="$begins"><xsl:if test="$at &gt; 1">,</xsl:if><xsl:text> { </xsl:text></xsl:if>
      <xsl:if test="not($begins)"> + </xsl:if>
      <xsl:choose>
        <xsl:when test="self::content">
          <!-- a number's space is in the words before it -->
          <xsl:variable name="before-number" select="not($ends) and boolean($pieces[$at + 1][not(self::content)])" />
          <xsl:variable name="before-words" select="$begins and not($ends) and not($before-number)" />
          <xsl:if test="$before-words">std::string(</xsl:if>
          <xsl:call-template name="cpp-string"><xsl:with-param name="text"><xsl:value-of select="$space" /><xsl:apply-templates select="." mode="words" /><xsl:if test="$before-number"><xsl:text> </xsl:text></xsl:if></xsl:with-param></xsl:call-template>
          <xsl:if test="$before-words">)</xsl:if>
        </xsl:when>
        <xsl:when test="self::word or self::names">
          <xsl:if test="$space != '' and ($begins or $pieces[$at - 1][not(self::content)])">" " + </xsl:if>
          <xsl:choose>
            <xsl:when test="self::word"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" />.word</xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="written" /></xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:otherwise>
          <xsl:if test="$space != '' and ($begins or $pieces[$at - 1][not(self::content)])">" " + </xsl:if>
          <xsl:variable name="count"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template></xsl:variable>
          <xsl:choose><xsl:when test="$count != ''">std::to_string(</xsl:when><xsl:otherwise>shown(</xsl:otherwise></xsl:choose>
          <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>)</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$ends">
        <xsl:text>, </xsl:text>
        <xsl:choose>
          <xsl:when test="@style"><xsl:call-template name="style-name"><xsl:with-param name="name" select="@style" /></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:for-each select="$text"><xsl:call-template name="text-style" /></xsl:for-each></xsl:otherwise>
        </xsl:choose>
        <xsl:text> }</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:if test="$pieces"><xsl:text> </xsl:text></xsl:if>
    <xsl:text>}</xsl:text>
  </xsl:template>

  <!-- <read>: the rest of the page's letters, else its next page. -->
  <xsl:template match="read" mode="knows">
    <xsl:choose>
      <xsl:when test="not(@object) and not(ancestor::objects)">of itself, outside its own rules</xsl:when>
      <xsl:when test="@object and count($readers[ancestor-or-self::*/@name = current()/@object]) != 1">of none or several with a page</xsl:when>
      <xsl:when test="not(otherwise) and not(parent::input) and following-sibling::*[not(self::otherwise)]">that may be at the last page, with more after it</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="read/@object | read/otherwise" mode="knows" />
  <xsl:template match="read" mode="asked">
    <xsl:param name="thing" />
    <xsl:text>readOn(</xsl:text>
    <xsl:if test="@object"><xsl:apply-templates select="$readers[ancestor-or-self::*/@name = current()/@object]" mode="field" /></xsl:if><xsl:if test="not(@object)"><xsl:value-of select="$thing" /></xsl:if><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="read" mode="statement">
    <xsl:param name="thing" />
    <xsl:if test="otherwise/*">if (!</xsl:if>
    <xsl:apply-templates select="." mode="asked"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>
    <xsl:choose>
      <xsl:when test="otherwise/*"><xsl:text>) {</xsl:text><xsl:for-each select="otherwise/*"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="statement"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:for-each><xsl:text> }</xsl:text></xsl:when>
      <xsl:otherwise>;</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="pages-header">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'pages.h'" /></xsl:call-template>
    <xsl:text>//
// Words set on pages: in lines no wider than the page, with no more lines than it
// is high, and read one page after another.

#pragma once

#include "verbs.h"

#include &lt;...&gt;

// Words in one style, and a paragraph of them.
struct Said
{
	std::string text;
	Style style;
};
using Paragraph = std::vector&lt;Said&gt;;

enum class Align { Left, Right, Center, Both };

struct Paper
{
	float width = 0; // 0: as wide as the longest line
	float height = 0; // 0: as high as all of them
	float gap = 0; // more room between two lines
	float apart = 0; // and between two paragraphs
	Align align = Align::Left;
	bool best = false; // the lines end where the least room is left in all of them
</xsl:text>
    <xsl:if test="$said-on">&#9;bool rolls = false; // its first lines go when there is no room for all&#10;</xsl:if>
    <xsl:if test="$let-out">&#9;float rate = 0; // the letters that come in a second; 0: all at once&#10;</xsl:if>
    <xsl:text>};

</xsl:text>
    <xsl:choose>
      <xsl:when test="$let-out">// Whether a letter came.
bool turnPage(Thing&amp; thing, const std::vector&lt;Paragraph&gt;&amp; paragraphs, const Style&amp; style, const Paper&amp; paper, float elapsed);
</xsl:when>
      <xsl:otherwise>void turnPage(Thing&amp; thing, const std::vector&lt;Paragraph&gt;&amp; paragraphs, const Style&amp; style, const Paper&amp; paper);
</xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$said-on"><xsl:text>// A page with no more paragraphs than it has room for: the first ones go.
void rollPage(Thing&amp; thing, std::vector&lt;Paragraph&gt;&amp; paragraphs, const Style&amp; style, Paper paper);
</xsl:text></xsl:if>
    <xsl:text>void readAgain(Thing&amp; thing);
</xsl:text>
    <xsl:if test="//read or $talks"><xsl:text>
// The rest of the page's letters, else the next page. No, at the end of the last.
bool readOn(Thing&amp; thing);
</xsl:text></xsl:if>
    <xsl:text>
// How far a letter reaches (main.cpp, which has the font).
float wide(char letter, const Style&amp; style);
</xsl:text>
  </xsl:template>

  <xsl:template name="pages-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'pages.cpp'" /></xsl:call-template>
    <xsl:text>
#include "pages.h"

#include &lt;...&gt;

namespace
{
	// A word, in a part for each style it is in.
	struct Part
	{
		std::string text;
		Style style;
		float width = 0;
	};
	struct Word
	{
		std::vector&lt;Part&gt; parts;
		float width = 0;
		float space = 0; // before the next on its line
	};
	using Line = std::span&lt;const Word&gt;;

	// How high a line is, and how far down in it its letters stand.
	struct Tall
	{
		float line = 0;
		float ascent = 0;
	};
	Tall tallness(const Style&amp; style)
	{
		// of its font, one pixel high
		constexpr Tall </xsl:text><xsl:for-each select="$fonts"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="tall-name" /><xsl:variable name="high" select="files:line(string(.))" /><xsl:variable name="down" select="files:ascent(string(.))" /><xsl:value-of select="concat('{ ', $high, substring('f', 1, number(contains($high, '.'))), ', ', $down, substring('f', 1, number(contains($down, '.'))), ' }')" /></xsl:for-each><xsl:text>;
		const Tall tall = </xsl:text><xsl:for-each select="$fonts"><xsl:if test="position() != last()"><xsl:text>style.font == Font::</xsl:text><xsl:call-template name="font-name"><xsl:with-param name="path" select="string(.)" /></xsl:call-template> ? </xsl:if><xsl:apply-templates select="." mode="tall-name" /><xsl:if test="position() != last()"> : </xsl:if></xsl:for-each><xsl:text>;
		const auto size = static_cast&lt;float&gt;(style.size);
		return { tall.line * size, tall.ascent * size };
	}

	// One too wide for a line of its own is cut where it has to be.
	std::vector&lt;Word&gt; wordsOf(const Paragraph&amp; paragraph, float widest)
	{
		std::vector&lt;Word&gt; words;
		Word* word = nullptr; // the one that is being read
		for (const auto&amp; [text, style] : paragraph)
		{
			bool sameStyle = false;
			for (const char letter : text)
			{
				if (letter == ' ')
				{
					word = nullptr;
					continue;
				}
				const float width = wide(letter, style);
				if (!word || (widest &gt; 0 &amp;&amp; word->width + width &gt; widest))
				{
					word = &amp;words.emplace_back();
					sameStyle = false;
				}
				if (!sameStyle) { word->parts.push_back({ {}, style }); }
				sameStyle = true;
				word->parts.back().text += letter;
				word->parts.back().width += width;
				word->width += width;
				word->space = wide(' ', style);
			}
		}
		return words;
	}

	float across(Line line)
	{
		float width = 0;
		for (const Word&amp; word : line) { width += word.width + (&amp;word == &amp;line.back() ? 0 : word.space); }
		return width;
	}

	// Each line takes the words it has room for.
	std::vector&lt;Line&gt; firstLines(Line words, float width)
	{
		std::vector&lt;Line&gt; lines;
		std::size_t from = 0;
		for (std::size_t to = 1; to &lt;= words.size(); ++to)
		{
			const bool full = to &lt; words.size() &amp;&amp; width &gt; 0 &amp;&amp; across(words.subspan(from, to + 1 - from)) &gt; width;
			if (!full &amp;&amp; to &lt; words.size()) { continue; }
			lines.push_back(words.subspan(from, to - from));
			from = to;
		}
		return lines;
	}
</xsl:text>
    <xsl:if test="$paged/page[@method = 'best'][width]"><xsl:text>
	// Knuth and Plass: the cheapest lines that end with each word, where a line costs
	// the square of the room it leaves, and the last is free.
	std::vector&lt;Line&gt; bestLines(Line words, float width)
	{
		struct Way
		{
			float cost = std::numeric_limits&lt;float&gt;::max();
			std::size_t from = 0;
		};
		std::vector&lt;Way&gt; ways{ Way{ .cost = 0 } }; // to no word at all
		ways.resize(words.size() + 1);
		for (std::size_t to = 1; to &lt;= words.size(); ++to)
		{
			for (std::size_t from = to; from-- &gt; 0;)
			{
				const float over = width - across(words.subspan(from, to - from));
				if (over &lt; 0 &amp;&amp; to - from &gt; 1) { break; }
				const float left = to == words.size() ? 0 : std::max(over, 0.0f);
				const float cost = ways[from].cost + left * left;
				if (cost &lt; ways[to].cost) { ways[to] = { cost, from }; }
			}
		}
		std::vector&lt;Line&gt; lines;
		for (std::size_t to = words.size(); to &gt; 0; to = ways[to].from) { lines.push_back(words.subspan(ways[to].from, to - ways[to].from)); }
		std::ranges::reverse(lines);
		return lines;
	}
</xsl:text></xsl:if>
    <xsl:text>
	std::vector&lt;Line&gt; linesOf(const std::vector&lt;Word&gt;&amp; words, const Paper&amp; paper)
	{
		if (words.empty()) { return { Line{} }; }
</xsl:text>
    <xsl:if test="$paged/page[@method = 'best'][width]">&#9;&#9;if (paper.best) { return bestLines(words, paper.width); }&#10;</xsl:if>
    <xsl:text>		return firstLines(words, paper.width);
	}

	// As high as the tallest of its styles.
	Tall tallnessOf(Line line, const Style&amp; style)
	{
		if (line.empty()) { return tallness(style); }
		Tall tallest;
		for (const Word&amp; word : line)
		{
			for (const Part&amp; part : word.parts)
			{
				const Tall tall = tallness(part.style);
				tallest = { std::max(tallest.line, tall.line), std::max(tallest.ascent, tall.ascent) };
			}
		}
		return tallest;
	}

</xsl:text>
    <xsl:if test="$said-on"><xsl:text>	// How many of the first lines there is no room for.
	std::size_t linesOver(const std::vector&lt;std::vector&lt;Line&gt;&gt;&amp; paragraphs, const Style&amp; style, const Paper&amp; paper)
	{
		std::size_t over = 0;
		for (const std::vector&lt;Line&gt;&amp; lines : paragraphs) { over += lines.size(); }
		float high = 0;
		for (const std::vector&lt;Line&gt;&amp; lines : paragraphs | std::views::reverse)
		{
			for (const Line line : lines | std::views::reverse)
			{
				const float its = tallnessOf(line, style).line;
				if (high > 0 &amp;&amp; high + its > paper.height) { return over; }
				high += its + paper.gap;
				--over;
			}
			high += paper.apart;
		}
		return over;
	}

</xsl:text></xsl:if>
    <xsl:text>	// Puts a text on its pages; how big they are.
	sf::Vector2f setPages(Reading&amp; reading, const std::vector&lt;Paragraph&gt;&amp; paragraphs, const Style&amp; style, const Paper&amp; paper)
	{
		reading.words.clear();
		reading.letters = { 0 };
		std::vector&lt;std::vector&lt;Word&gt;&gt; words;
		std::vector&lt;std::vector&lt;Line&gt;&gt; lines;
		words.reserve(paragraphs.size());
		sf::Vector2f size{ paper.width, paper.height };
		for (const Paragraph&amp; paragraph : paragraphs)
		{
			words.push_back(wordsOf(paragraph, paper.width));
			lines.push_back(linesOf(words.back(), paper));
			if (paper.width &gt; 0) { continue; }
			for (const Line line : lines.back()) { size.x = std::max(size.x, std::ceil(across(line))); }
		}

</xsl:text>
    <xsl:if test="$said-on"><xsl:text>		std::size_t toPass = paper.rolls ? linesOver(lines, style, paper) : 0;
		reading.gone = 0;
</xsl:text></xsl:if>
    <xsl:text>		float top = 0;
		for (const auto&amp; paragraph : lines)
		{
</xsl:text>
    <xsl:if test="$said-on"><xsl:text>			if (toPass >= paragraph.size())
			{
				toPass -= paragraph.size();
				++reading.gone;
				continue;
			}
</xsl:text></xsl:if>
    <xsl:text>			if (top &gt; 0) { top += paper.apart; }
			for (const Line&amp; line : paragraph)
			{
</xsl:text>
    <xsl:if test="$said-on"><xsl:text>				if (toPass > 0)
				{
					--toPass;
					continue;
				}
</xsl:text></xsl:if>
    <xsl:text>				const Tall tall = tallnessOf(line, style);
				if (paper.height &gt; 0 &amp;&amp; top &gt; 0 &amp;&amp; top + tall.line &gt; paper.height)
				{
					reading.letters.push_back(0);
					top = 0;
				}
				const float over = size.x - across(line);
				const bool stretched = paper.align == Align::Both &amp;&amp; &amp;line != &amp;paragraph.back() &amp;&amp; line.size() &gt; 1;
				const float wider = stretched ? over / static_cast&lt;float&gt;(line.size() - 1) : 0;
				float x = paper.align == Align::Right ? over : paper.align == Align::Center ? over / 2 : 0;
				for (const Word&amp; word : line)
				{
					// each word on a whole pixel, as square letters need
					sf::Vector2f position{ std::round(x), std::round(top + tall.ascent) };
					for (const Part&amp; part : word.parts)
					{
						reading.words.push_back({ .text = part.text, .size = part.style.size, .color = part.style.color, </xsl:text><xsl:if test="$fonts[2]">.font = part.style.font, </xsl:if><xsl:text>.position = position, .page = reading.letters.size(), .goesOn = &amp;part != &amp;word.parts.front() });
						reading.letters.back() += part.text.size();
						position.x += part.width;
					}
					x += word.width + word.space + wider;
				}
				top += tall.line + paper.gap;
				if (paper.height &lt;= 0) { size.y = std::max(size.y, std::ceil(top - paper.gap)); }
			}
		}
		return size;
	}
</xsl:text>
    <xsl:if test="$let-out"><xsl:text>
	// How many letters two texts begin with alike, and so have been read already.
	std::size_t lettersAlike(const std::string&amp; one, const std::string&amp; other)
	{
		const auto differs = std::ranges::mismatch(one, other).in1;
		return static_cast&lt;std::size_t&gt;(std::count_if(one.begin(), differs, [](char letter) { return letter != ' ' &amp;&amp; letter != '\n'; }));
	}
</xsl:text></xsl:if>
    <xsl:text>}

</xsl:text>
    <xsl:value-of select="concat(substring('boolvoid', 1 + 4 * not($let-out), 4), ' turnPage(Thing&amp; thing, const std::vector&lt;Paragraph&gt;&amp; paragraphs, const Style&amp; style, const Paper&amp; paper', substring(', float elapsed', 1, 15 * boolean($let-out)), ')&#10;')" />
    <xsl:text>{
	if (!thing.reading) { thing.reading.emplace(); }
	Reading&amp; reading = *thing.reading;
	std::string text;
	for (const Paragraph&amp; paragraph : paragraphs)
	{
		for (const Said&amp; said : paragraph) { text += said.text; }
		text += '\n';
	}
	if (reading.text != text)
	{
		thing.size = setPages(reading, paragraphs, style, paper);
</xsl:text>
    <xsl:if test="$let-out"><xsl:text>		const std::size_t alike = lettersAlike(reading.text, text);
		const std::size_t last = std::min(reading.at, reading.letters.size()) - 1;
		const std::size_t before = std::accumulate(reading.letters.begin(), reading.letters.begin() + static_cast&lt;std::ptrdiff_t&gt;(last), std::size_t{ 0 });
		reading.shown = std::min(reading.shown, static_cast&lt;float&gt;(alike &gt; before ? alike - before : 0));
		reading.rate = paper.rate;
</xsl:text></xsl:if>
    <xsl:text>		reading.text = std::move(text);
	}

	thing.pages = static_cast&lt;float&gt;(reading.letters.size());
	thing.page = std::clamp(std::round(thing.page), 1.0f, thing.pages);
	const auto page = static_cast&lt;std::size_t&gt;(thing.page);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$let-out"><xsl:text>	if (page != reading.at) { reading.shown = 0; }
	reading.at = page;
	const auto letters = static_cast&lt;float&gt;(reading.letters[page - 1]);
	const float before = std::floor(reading.shown);
	reading.shown = paper.rate &gt; 0 ? std::min(reading.shown + paper.rate * elapsed, letters) : letters;
	thing.unread = letters - std::floor(reading.shown);
	return paper.rate &gt; 0 &amp;&amp; std::floor(reading.shown) &gt; before;
}
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>	reading.at = page;
	reading.shown = static_cast&lt;float&gt;(reading.letters[page - 1]);
}
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$said-on"><xsl:text>
void rollPage(Thing&amp; thing, std::vector&lt;Paragraph&gt;&amp; paragraphs, const Style&amp; style, Paper paper)
{
	paper.rolls = true;
	turnPage(thing, paragraphs, style, paper</xsl:text><xsl:if test="$let-out">, 0</xsl:if><xsl:text>);
	paragraphs.erase(paragraphs.begin(), paragraphs.begin() + static_cast&lt;std::ptrdiff_t&gt;(std::exchange(thing.reading->gone, 0)));
}
</xsl:text></xsl:if>
    <xsl:text>
void readAgain(Thing&amp; thing)
{
	thing.page = 1;
	if (!thing.reading) { return; }
	Reading&amp; reading = *thing.reading;
	reading.at = 1;
	const auto letters = static_cast&lt;float&gt;(reading.letters.front());
	reading.shown = </xsl:text><xsl:if test="$let-out">reading.rate &gt; 0 ? 0 : </xsl:if><xsl:text>letters;
	thing.unread = letters - reading.shown;
}
</xsl:text>
    <xsl:if test="//read or $talks"><xsl:text>
bool readOn(Thing&amp; thing)
{
	if (!thing.visible || !thing.reading) { return false; }
</xsl:text>
      <xsl:if test="$let-out"><xsl:text>	if (thing.unread &gt; 0)
	{
		thing.reading->shown += thing.unread;
		thing.unread = 0;
		return true;
	}
</xsl:text></xsl:if>
      <xsl:text>	if (thing.page &gt;= thing.pages) { return false; }
	++thing.page;
	return true;
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template match="file" mode="tall-name">
    <xsl:variable name="its"><xsl:call-template name="font-name"><xsl:with-param name="path" select="string(.)" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat(translate(substring($its, 1, 1), $upper, $lower), substring($its, 2))" />
  </xsl:template>

  <!-- in the window: its letters measured, and its words drawn -->
  <xsl:template name="pages-window">
    <xsl:if test="$paged or $entries">
      <xsl:variable name="its-font"><xsl:text>font(</xsl:text><xsl:if test="$fonts[2]">style.font</xsl:if><xsl:text>)</xsl:text></xsl:variable>
      <xsl:text>
float wide(char letter, const Style&amp; style)
{
	return </xsl:text><xsl:value-of select="$its-font" /><xsl:text>.getGlyph(static_cast&lt;unsigned char&gt;(letter), style.size, false).advance;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="draw-page">
    <xsl:if test="$paged">
      <xsl:text>	if (thing.reading)
	{
		auto left = static_cast&lt;std::size_t&gt;(thing.reading->shown);
		for (const Placed&amp; part : thing.reading->words)
		{
			if (part.page != thing.reading->at) { continue; }
			sf::Text words(font(</xsl:text><xsl:if test="$fonts[2]">part.font</xsl:if><xsl:text>), part.text.substr(0, left), part.size</xsl:text><xsl:value-of select="$larger" /><xsl:text>);
			left -= std::min(left, part.text.size());
			words.setFillColor(</xsl:text><xsl:if test="$faint">faded(</xsl:if><xsl:text>part.color</xsl:text><xsl:if test="$faint">, thing)</xsl:if><xsl:text>);
</xsl:text>
      <xsl:if test="$larger != ''"><xsl:value-of select="concat('&#9;&#9;&#9;words.setScale({ 1.0f /', substring-after($larger, '*'), ', 1.0f /', substring-after($larger, '*'), ' }); // as sharp as the window is&#10;')" /></xsl:if>
      <xsl:text>			// SFML has its letters stand as far down as they are big
			words.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text> + part.position - sf::Vector2f{ 0, static_cast&lt;float&gt;(part.size) });
			</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(words);
		}
		return;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- for its tests, which have no font -->
  <xsl:template name="pages-answers">
    <xsl:if test="$paged or $entries">
      <xsl:variable name="square"><xsl:for-each select="$fonts"><xsl:if test="contains(., 'pressstart2p')"><xsl:choose><xsl:when test="$fonts[2]">style.font == Font::<xsl:call-template name="font-name"><xsl:with-param name="path" select="string(.)" /></xsl:call-template></xsl:when></xsl:choose></xsl:if></xsl:for-each></xsl:variable>
      <xsl:text>
float wide(char, const Style&amp; style) { return static_cast&lt;float&gt;(style.size)</xsl:text><xsl:choose><xsl:when test="$square != ''"><xsl:value-of select="concat(' * (', $square, ' ? 1.0f : 0.5f)')" /></xsl:when><xsl:otherwise> / 2</xsl:otherwise></xsl:choose><xsl:text>; }
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
