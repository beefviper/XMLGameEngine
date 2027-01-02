<?xml version="1.0" encoding="UTF-8"?>
<!-- answers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- What a game's own tests ask of the program generate.xsl writes: tests/answers.cpp,
     which says what the game's file calls each screen, thing, number, look and sound of
     the program (xgecli generate with answers). It is no part of the program, which
     stands without it; xge/tests/written/answers.h does the talking. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:import href="generate.xsl" />

  <xsl:template match="/">
    <xsl:for-each select="game">
      <exsl:document href="tests/answers.cpp" method="text" encoding="UTF-8"><xsl:call-template name="answers-file" /></exsl:document>
    </xsl:for-each>
    <generated target="windows-cpp" name="{$name}"><file path="tests/answers.cpp" /></generated>
  </xsl:template>

  <xsl:template name="answers-file">
    <xsl:variable name="space"><xsl:call-template name="namespace" /></xsl:variable>
    <xsl:text>// answers.cpp
// </xsl:text><xsl:value-of select="$title" /><xsl:text>
//
// What </xsl:text><xsl:value-of select="$source" /><xsl:text> calls the parts of the program, for its tests to ask about them.

#include "opened.h"

#include "</xsl:text><xsl:value-of select="$name" /><xsl:text>.cpp"

#include "answers.h"

using namespace </xsl:text><xsl:value-of select="$space" /><xsl:text>;

sf::Vector2f measured(const std::string&amp; text, unsigned size</xsl:text><xsl:if test="$fonts[2]">, Font</xsl:if><xsl:text>) { return lettersOf(text, size); }
</xsl:text><xsl:call-template name="pages-answers" /><xsl:text>
// The game, which can be told what a rule would do from outside.
struct Opened : Game
{
	using Game::Game;

	bool pushes(const std::string&amp; state)
	{
</xsl:text>
    <xsl:for-each select="$states">
      <xsl:for-each select="(//push[@state = current()/@name])[1]">
        <xsl:value-of select="concat('&#9;&#9;if (state == &quot;', @state, '&quot;) { ')" /><xsl:apply-templates select="." mode="statement" /><xsl:text> return true; }&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:text>		static_cast&lt;void&gt;(state);
		return false;
	}
};

static void nameLetters([[maybe_unused]] Answers&lt;Opened&gt;&amp; it)
{
</xsl:text>
    <xsl:variable name="letters"><xsl:for-each select="//@char"><xsl:if test=". = '\' or . = '&quot;'">\</xsl:if><xsl:value-of select="." /></xsl:for-each></xsl:variable>
    <xsl:if test="$letters != ''"><xsl:value-of select="concat('&#9;it.letters(&quot;', $letters, '&quot;);&#10;')" /></xsl:if>
    <xsl:for-each select="$states/objects/map[row] | $maps[not(row)][not(@in)]">
      <xsl:value-of select="concat('&#9;it.map(&quot;', @name, '&quot;, ')" /><xsl:apply-templates select="." mode="field" /><xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
    <!-- one of each scene, and the letters of what comes and goes on them -->
    <xsl:for-each select="$maps[@in]">
      <xsl:value-of select="concat('&#9;it.mapOfScenes(&quot;', @name, '&quot;, ')" /><xsl:apply-templates select="." mode="of-rooms" /><xsl:text>, "</xsl:text>
      <xsl:for-each select="group//@char | group/@char"><xsl:if test=". = '\' or . = '&quot;'">\</xsl:if><xsl:value-of select="." /></xsl:for-each>
      <xsl:text>");&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>}

static void nameParts(Answers&lt;Opened&gt;&amp; it, Opened&amp; game)
{
</xsl:text>
    <xsl:if test="$sticks">	it.window(windowWidth, windowHeight);&#10;</xsl:if>
    <xsl:for-each select="$states[$screens]">
      <xsl:value-of select="concat('&#9;it.state(&quot;', @name, '&quot;, ')" /><xsl:apply-templates select="." mode="screen" /><xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
    <!-- one that is never left -->
    <xsl:if test="not($screens)"><xsl:value-of select="concat('&#9;it.state(&quot;', $states/@name, '&quot;);&#10;')" /></xsl:if>
    <xsl:for-each select="$scenes/scene">
      <xsl:variable name="now"><xsl:text>game.</xsl:text><xsl:apply-templates select=".." mode="scene-now" /></xsl:variable>
      <xsl:value-of select="concat('&#9;it.scene(&quot;', ancestor::state/@name, '&quot;, &quot;', @name, '&quot;, [&amp;]')" />
      <xsl:choose>
        <xsl:when test="../scene[2]"><xsl:value-of select="concat(' { return ', $now, ' == ', position(), '; }, [&amp;] { game.')" /><xsl:apply-templates select=".." mode="scene-enter" /><xsl:value-of select="concat('(', position(), '); });&#10;')" /></xsl:when>
        <xsl:otherwise> { return true; });&#10;</xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$sounds">
      <xsl:value-of select="concat('&#9;it.sound(&quot;', @name, '&quot;, ')" />Sound::<xsl:call-template name="look-name"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$particles"><xsl:value-of select="concat('&#9;it.particle(&quot;', @name, '&quot;, ')" /><xsl:apply-templates select="." mode="called" /><xsl:text>);&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="$objects | $kinds[columns or rows]">
      <xsl:variable name="called"><xsl:for-each select="ancestor::state | ancestor::scene"><xsl:value-of select="concat(@name, '.')" /></xsl:for-each><xsl:apply-templates select="." mode="asked-name" /></xsl:variable>
      <xsl:variable name="field"><xsl:text>game.</xsl:text><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="columns or rows">
          <xsl:text>	for (std::size_t i = 0; i &lt; </xsl:text><xsl:value-of select="concat($field, '.size(); ++i)&#10;')" />
          <xsl:text>	{
		const std::string one = "</xsl:text><xsl:value-of select="concat($called, substring('.1', 1, 2 * boolean(rows and columns = 1)))" /><xsl:text>." + </xsl:text>
          <xsl:choose>
            <xsl:when test="not(rows)">std::to_string(i + 1)</xsl:when>
            <xsl:when test="not(columns) or columns = 1">std::to_string(i + 1)</xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('std::to_string(i % ', number(columns), ' + 1) + &quot;.&quot; + std::to_string(i / ', number(columns), ' + 1)')" /></xsl:otherwise>
          </xsl:choose>
          <xsl:value-of select="concat(';&#10;&#9;&#9;auto&amp; its = ', $field, '[i];&#10;')" />
          <xsl:call-template name="answers-of"><xsl:with-param name="called" select="'one'" /><xsl:with-param name="field" select="'its'" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
          <xsl:text>	}&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:call-template name="answers-of"><xsl:with-param name="called" select="concat('&quot;', $called, '&quot;')" /><xsl:with-param name="field" select="$field" /><xsl:with-param name="indent" select="'&#9;'" /></xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="not($dying)">	it.nothingLeaves();&#10;</xsl:if>
    <xsl:for-each select="$revealed[not(@each)]">
      <xsl:text>	it.reveals("</xsl:text><xsl:for-each select="ancestor::state | ancestor::scene"><xsl:value-of select="concat(@name, '.')" /></xsl:for-each><xsl:apply-templates select="." mode="asked-name" />
      <xsl:choose>
        <xsl:when test="self::group[not(count(member) = 1)]">", [&amp;](int many) { game.reveal<xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template>(many); });&#10;</xsl:when>
        <xsl:otherwise>", [&amp;](int) { game.reveal<xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template>(); });&#10;</xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$shaped">	it.shapes(game.<xsl:apply-templates select="." mode="field" />);&#10;</xsl:for-each>
    <xsl:for-each select="$lists">
      <xsl:variable name="group" select="." />
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:variable name="in"><xsl:for-each select="ancestor::state | ancestor::scene"><xsl:value-of select="concat(@name, '.')" /></xsl:for-each></xsl:variable>
      <!-- the first is the look they have when no kind is another -->
      <xsl:variable name="by-look" select="(@number or @told or @any) and sprite[2]" />
      <xsl:variable name="sides" select="concat(@sides, substring('1', 1, not(@sides)))" />
      <xsl:text>&#9;it.list({ </xsl:text>
      <xsl:for-each select="kind | sprite[$by-look][not($group/kind)][position() mod $sides = 1 or $sides = 1] | $group[not(kind or $by-look)]">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:variable name="letter" select="@char[not(parent::sprite)]" />
        <xsl:text>{ "</xsl:text><xsl:value-of select="$in" />
        <xsl:choose>
          <xsl:when test="self::sprite and $group/@sides"><xsl:value-of select="substring-before(@name, '-')" /></xsl:when>
          <xsl:when test="self::group"><xsl:apply-templates select="." mode="asked-name" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="@name" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text>", </xsl:text>
        <xsl:choose>
          <xsl:when test="$letter and $group/parent::map/row">it.startsWith(<xsl:apply-templates select="$group/.." mode="field" />, '<xsl:if test="$letter = '\' or $letter = &quot;'&quot;">\</xsl:if><xsl:value-of select="$letter" />')</xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
        <xsl:choose>
          <xsl:when test="self::kind"><xsl:value-of select="concat(', ', count($group/sprite[@name = current()/@sprite]/preceding-sibling::sprite))" /></xsl:when>
          <xsl:when test="self::sprite"><xsl:value-of select="concat(', ', position() - 1)" /></xsl:when>
        </xsl:choose>
        <xsl:text> }</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat(' }, game.', $field, ', ')" />
      <xsl:choose>
        <xsl:when test="@copies">&amp;game.<xsl:apply-templates select="." mode="coming" /></xsl:when>
        <xsl:otherwise>nullptr</xsl:otherwise>
      </xsl:choose>
      <xsl:text>, [](Answers&lt;Opened&gt;&amp; its, const std::string&amp; one, </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; thing)
	{
</xsl:text>
      <xsl:call-template name="answers-of"><xsl:with-param name="it" select="'its'" /><xsl:with-param name="called" select="'one'" /><xsl:with-param name="field" select="'thing'" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
      <xsl:text>	}, [&amp;]([[maybe_unused]] int kind) { return </xsl:text><xsl:if test="not(@copies)">&amp;</xsl:if><xsl:text>game.make</xsl:text><xsl:apply-templates select="." mode="title" />(<xsl:if test="@number">kind</xsl:if><xsl:text>); }</xsl:text><xsl:if test="@sides"><xsl:value-of select="concat(', ', @sides)" /></xsl:if><xsl:text>);&#10;</xsl:text>
      <xsl:for-each select="sprite[@letter]">
        <xsl:value-of select="concat('&#9;it.lays(&quot;', $group/../@name, '&quot;, ', &quot;'&quot;)" /><xsl:if test="@letter = '\' or @letter = &quot;'&quot;">\</xsl:if><xsl:value-of select="concat(@letter, &quot;', &quot;, '&quot;', $in, @name, '&quot;);&#10;')" />
      </xsl:for-each>
    </xsl:for-each>
    <xsl:text>}

int main()
{
	Answers&lt;Opened&gt;(nameLetters, nameParts).run();
}
</xsl:text>
  </xsl:template>

  <!-- a thing, its numbers and its looks -->
  <xsl:template name="answers-of">
    <xsl:param name="called" />
    <xsl:param name="field" />
    <xsl:param name="indent" />
    <xsl:param name="it" select="'it'" />
      <xsl:value-of select="concat($indent, $it, '.thing(', $called, ', ', $field, ');&#10;')" />
      <xsl:if test="count(. | $players/member) = count($players/member)"><xsl:value-of select="concat($indent, $it, '.player(', $called, ', ', count(preceding-sibling::member) + 1, ');&#10;')" /></xsl:if>
      <xsl:for-each select="ancestor-or-self::*[self::object or self::group][not(group)]/timers/timer[@name]">
        <xsl:value-of select="concat($indent, $it, '.timer(', $called, ', &quot;', @name, '&quot;, ', $field, '.')" /><xsl:apply-templates select="." mode="clock" /><xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="count(. | $readers) = count($readers)"><xsl:value-of select="concat($indent, $it, '.number(', $called, ', &quot;page&quot;, ', $field, '.page);&#10;', $indent, $it, '.number(', $called, ', &quot;pages&quot;, ', $field, '.pages);&#10;', $indent, $it, '.number(', $called, ', &quot;unread&quot;, ', $field, '.unread);&#10;')" /></xsl:if>
      <xsl:if test="@name = $talks/spoken/@object"><xsl:value-of select="concat($indent, $it, '.number(', $called, ', &quot;talking&quot;, ', $field, '.talking);&#10;')" /></xsl:if>
      <xsl:if test="called and $lays"><xsl:value-of select="concat($indent, $it, '.number(', $called, ', &quot;carried&quot;, ', $field, '.carried);&#10;')" /></xsl:if>
      <xsl:if test="$counts-turns and count(. | $players/member) = count($players/member)"><xsl:value-of select="concat($indent, $it, '.number(', $called, ', &quot;quiet&quot;, game.quiet);&#10;')" /></xsl:if>
      <xsl:for-each select="(. | parent::group)[menu]"><xsl:value-of select="concat($indent, $it, '.live(', $called, ', &quot;marked&quot;, [&amp;game] { return static_cast&lt;float&gt;(game.')" /><xsl:apply-templates select="." mode="menu-field" /><xsl:text>.marked); });&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="$packs[@class = current()/holds/@class][1]/variables/variable | $tables[@class = current()/holds/@class][1]/item[1]/variables/variable">
        <xsl:value-of select="concat($indent, $it, '.top(', $called, ', &quot;', @name, '&quot;, ', $field, ', [](const auto&amp; one) { return one.')" /><xsl:call-template name="member-name" /><xsl:text>; });&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="holds/score/onto">
        <xsl:value-of select="concat($indent, $it, '.live(', $called, ', &quot;laidoff&quot;, [&amp;game] { return ', $field, '.laidOff(game.')" /><xsl:apply-templates select="$seen-holders[@name = current()/@object]" mode="field" /><xsl:text>); });&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="ancestor-or-self::*[self::object or self::group]/actions/action[@name]">
          <xsl:value-of select="concat($indent, $it, '.action(', $called, ', &quot;', @name, '&quot;, [&amp;](auto&amp; its_) -&gt; decltype(its_.')" />
          <xsl:variable name="does"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
          <xsl:variable name="call"><xsl:for-each select="../.."><xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template><xsl:value-of select="concat('(', substring($field, 1, 99 * boolean(self::group)), ')')" /></xsl:for-each></xsl:variable>
          <xsl:value-of select="concat($call, ') { return its_.', $call, '; });&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="ancestor-or-self::*[self::object or self::member or self::group]/variables/variable">
        <xsl:value-of select="concat($indent, $it, '.number(', $called, ', &quot;', substring('flow.', 1, 5 * starts-with(@name, 'flow-')), substring(@name, 1 + 5 * starts-with(@name, 'flow-')), '&quot;, ', $field, '.')" /><xsl:call-template name="member-name" /><xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <!-- as the program does it, where it ever does -->
      <xsl:variable name="become">
        <xsl:for-each select="(. | parent::group)[count(. | $with-looks) = count($with-looks)][1]">
          <xsl:variable name="as-another"><xsl:call-template name="looks-as-another" /></xsl:variable>
          <xsl:if test="$as-another = ''"><xsl:value-of select="concat('[&amp;](auto look) { ', $it, '.program().become')" /><xsl:apply-templates select="." mode="become-title" />(<xsl:if test="self::group"><xsl:value-of select="concat($field, ', ')" /></xsl:if>look); }</xsl:if>
        </xsl:for-each>
      </xsl:variable>
      <xsl:for-each select="((. | parent::group)[sprite[@name]])[last()]/sprite[@name]">
        <xsl:choose>
          <xsl:when test="count(../sprite[@name]) = 1"><xsl:value-of select="concat($indent, $it, '.look(', $called, ', &quot;', @name, '&quot;);&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($indent, $it, '.look(', $called, ', &quot;', substring-after(concat(substring('-', 1, not(../@sides)), @name), '-'), '&quot;, ', $field, '.look, decltype(', $field, '.look)::')" /><xsl:call-template name="look-name"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>, </xsl:text><xsl:value-of select="$become" /><xsl:if test="$become = ''">{}</xsl:if><xsl:text>);&#10;</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
  </xsl:template>

  <xsl:template match="object | group | member[@name]" mode="asked-name"><xsl:value-of select="@name" /></xsl:template>
  <!-- of one scene only: floor1.rat -->
  <xsl:template match="*[contains(@name, '-')][substring-before(@name, '-') = //scene/@name]" mode="asked-name" priority="1"><xsl:value-of select="concat(substring-before(@name, '-'), '.', substring-after(@name, '-'))" /></xsl:template>
  <xsl:template match="member" mode="asked-name"><xsl:value-of select="concat(../@name, '.', count(preceding-sibling::member) + 1)" /></xsl:template>
</xsl:stylesheet>
