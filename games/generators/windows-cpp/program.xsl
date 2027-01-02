<?xml version="1.0" encoding="UTF-8"?>
<!-- program.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The source files every game has. verbs.h is what the game's things can do, a
     function a verb; <name>.h the numbers, the objects and the game's class;
     <name>.cpp where things start, the keys, the rules and a frame; main.cpp the
     window. Sounds and a demo have files of their own (words/play.xsl, demo.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- Each word of the game once, whichever use of it comes first. -->
  <xsl:key name="word" match="*[not(parent::pan)]" use="name()" />
  <xsl:variable name="words" select="//*[generate-id() = generate-id(key('word', name())[1])]" />
  <xsl:template match="*" mode="verb" />
  <xsl:template match="*" mode="window" />
  <xsl:template match="*" mode="window-prototype" />
  <xsl:template match="*" mode="statement" priority="-10">
    <xsl:message terminate="yes">no template writes &lt;<xsl:value-of select="name()" />&gt; as a statement</xsl:message>
  </xsl:template>

  <xsl:template name="file-header">
    <xsl:param name="file" />
    <xsl:value-of select="concat('// ', $file, '&#10;// ', $title, '&#10;// author: beefviper&#10;// date: ', $date, '&#10;')" />
  </xsl:template>

  <xsl:template name="verbs-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'verbs.h'" /></xsl:call-template>
    <xsl:text>//
// What a thing on the screen is, and what things do.

#pragma once

</xsl:text>
    <xsl:if test="$colored">#include &lt;SFML/Graphics/Color.hpp&gt;&#10;</xsl:if>
    <xsl:if test="//chase/avoid">#include &lt;SFML/Graphics/Rect.hpp&gt;&#10;</xsl:if>
    <xsl:text>#include &lt;SFML/System/Vector2.hpp&gt;

#include &lt;...&gt;

constexpr float windowWidth = </xsl:text><xsl:apply-templates select="window/width" mode="value" /><xsl:text>;
constexpr float windowHeight = </xsl:text><xsl:apply-templates select="window/height" mode="value" /><xsl:text>;
</xsl:text>
    <xsl:call-template name="font-type" />
    <xsl:call-template name="random-types" />
    <xsl:if test="$maps or $walkers">
      <xsl:text>
// A place in a map: its column and its row, counted from </xsl:text><xsl:value-of select="number(boolean($maps))" /><xsl:text>.
struct Cell
{
	int column = 0;
	int row = 0;

	bool operator==(const Cell&amp;) const = default;
};
</xsl:text>
    </xsl:if>
    <xsl:call-template name="box-type" />
    <xsl:call-template name="picture-type" />
    <xsl:call-template name="outline-type" />
    <xsl:call-template name="sheet-type" />
    <xsl:call-template name="path-type" />
    <xsl:call-template name="ground-type" />
    <xsl:call-template name="force-types" />
    <xsl:call-template name="light-types" />
    <xsl:call-template name="stream-types" />
    <xsl:call-template name="page-types" />
    <xsl:call-template name="bar-types" />
    <xsl:call-template name="looking-types" />
    <xsl:call-template name="friction-types" />
    <xsl:call-template name="body-types" />
    <xsl:call-template name="walk-types" />
    <xsl:call-template name="leap-type" />
    <xsl:call-template name="patch-type" />
    <xsl:if test="$placing and $touches and (//touchable or $met-anew)">
      <xsl:text>
// Where a thing was that is to be met anew, though it goes nowhere.
constexpr sf::Vector2f nowhere{ -1000000, -1000000 };
</xsl:text>
    </xsl:if>
    <xsl:call-template name="sums-verbs" />
    <xsl:call-template name="whole-type" />
    <xsl:text>
// Something on the screen: where its top left is, how it moves in pixels a
// second, how big it is, and whether it is drawn.
struct Thing
{
	sf::Vector2f position;
	sf::Vector2f velocity;
	sf::Vector2f size;
	bool visible = true;
</xsl:text>
    <xsl:if test="$rooms">&#9;bool here = true; // in the room that is played&#10;</xsl:if>
    <xsl:if test="$placing and $touches">&#9;sf::Vector2f was; // where the last frame left it&#10;</xsl:if>
    <xsl:if test="$reshaped">&#9;const Picture* showed = nullptr; // and as what&#10;</xsl:if>
    <xsl:if test="$colored">&#9;sf::Color color = sf::Color::White;&#10;</xsl:if>
    <xsl:if test="$rounds">&#9;bool round = false;&#10;</xsl:if>
    <xsl:if test="$shown-pictures">&#9;const Picture* picture = nullptr; // drawn as that when it has one&#10;</xsl:if>
    <xsl:call-template name="outline-field" />
    <xsl:call-template name="palette-field" />
    <xsl:call-template name="blink-field" />
    <xsl:call-template name="sheet-field" />
    <xsl:call-template name="patch-field" />
    <xsl:if test="$moving-looks">&#9;const Animation* animation = nullptr; // going through its pictures when it has one&#10;&#9;std::size_t at = 0; // which of them, and for how long&#10;&#9;float shownFor = 0;&#10;</xsl:if>
    <xsl:if test="$secret">&#9;bool hidden = false; // in the game, though not drawn&#10;</xsl:if>
    <xsl:if test="$blanks">&#9;bool blank = false; // looks like nothing now&#10;</xsl:if>
    <xsl:if test="$headings">&#9;float heading = 0; // turned so many degrees clockwise, and drawn so&#10;</xsl:if>
    <xsl:if test="$boxed">&#9;std::optional&lt;Box&gt; hitbox; // the part of it that touches others, when not all does&#10;</xsl:if>
    <xsl:if test="$parted">&#9;std::vector&lt;Hitbox&gt; hitboxes; // the parts of it that touch others, when not all does&#10;</xsl:if>
    <xsl:if test="$grids-revealed | $grids-placed | $each-starting">&#9;sf::Vector2f start; // <xsl:choose><xsl:when test="$each-starting">where it starts</xsl:when><xsl:otherwise>its place among its rows</xsl:otherwise></xsl:choose><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:if test="$each-starting">&#9;sf::Vector2f startVelocity; // and how fast&#10;</xsl:if>
    <xsl:if test="$aimers">&#9;sf::Vector2f aim; // the way its shots go; none before it aims&#10;</xsl:if>
    <xsl:if test="$lookers">&#9;sf::Vector2f facing; // the way it looks, which its shots go&#10;</xsl:if>
    <xsl:if test="$lines">&#9;float thickness = 0; // a line that wide, from its position as far as its size&#10;</xsl:if>
    <xsl:if test="$numbered">&#9;int number = 0; // among the others made while the game runs&#10;</xsl:if>
    <xsl:if test="$untouched">&#9;bool touchable = true;&#10;</xsl:if>
    <xsl:if test="$gaining">&#9;sf::Vector2f acceleration; // what it gains in speed, a second&#10;</xsl:if>
    <xsl:if test="$riders">&#9;sf::Vector2f riding; // how fast <xsl:choose><xsl:when test="//ride">what it stands on</xsl:when><xsl:otherwise>what carries it</xsl:otherwise></xsl:choose> takes it along&#10;<xsl:if test="$flowing">&#9;float off = 0; // how far its middle is from that&#10;</xsl:if><xsl:if test="//ride">&#9;bool rode = false; // something took it along in the last frame&#10;</xsl:if></xsl:if>
    <xsl:call-template name="stride-fields" />
    <xsl:call-template name="pull-fields" />
    <xsl:if test="$part-way">&#9;sf::Vector2f before; // where the last tick found it&#10;</xsl:if>
    <xsl:if test="$shared-out">&#9;float untold = 0; // the seconds since its timers were last looked at&#10;</xsl:if>
    <xsl:call-template name="carry-fields" />
    <xsl:call-template name="altitude-fields" />
    <xsl:call-template name="view-fields" />
    <xsl:call-template name="light-fields" />
    <xsl:call-template name="stream-fields" />
    <xsl:call-template name="page-fields" />
    <xsl:call-template name="bar-fields" />
    <xsl:if test="$menus-turned or $menu-pointers">&#9;bool aside = false; // not shown, for a menu&#10;</xsl:if>
    <xsl:call-template name="order-thing-fields" />
    <xsl:call-template name="lying-fields" />
    <xsl:call-template name="sight-fields" />
    <xsl:call-template name="limit-field" />
    <xsl:call-template name="foot-fields" />
    <xsl:if test="//drag[not(parent::air or parent::water)]">&#9;float drag = 0; // the seconds it takes to lose half its speed&#10;</xsl:if>
    <xsl:call-template name="ground-fields" />
    <xsl:call-template name="force-fields" />
    <xsl:call-template name="path-fields" />
    <xsl:call-template name="swing-fields" />
    <xsl:call-template name="friction-fields" />
    <xsl:call-template name="body-fields" />
    <xsl:call-template name="walk-fields" />
    <xsl:call-template name="leap-fields" />
    <xsl:if test="$weighed-in">&#9;float mass = 0; // none: as heavy as can be&#10;</xsl:if>
    <xsl:if test="$pixels-or-boxes">&#9;bool byPixels = false; // touched where it is drawn, not by its box&#10;</xsl:if>
    <xsl:if test="$maps">&#9;Cell cell; // in a map&#10;</xsl:if>
    <xsl:if test="$leaving">&#9;bool gone = false; // out of the game, and soon off its list&#10;</xsl:if>
    <xsl:if test="//text">&#9;std::string text; // drawn as words when it has any&#10;&#9;unsigned textSize = 0;&#10;<xsl:if test="$fonts[2]">&#9;Font font = {};&#10;</xsl:if></xsl:if>
    <xsl:call-template name="same-field" />
    <xsl:call-template name="whole-fields" />
    <xsl:text>};&#10;</xsl:text>
    <xsl:call-template name="shift-type" />
    <xsl:call-template name="ripple-verb" />
    <xsl:if test="$grids[@placed = 'rows' or not(@many)]"><xsl:call-template name="arrange" /></xsl:if>
    <xsl:call-template name="fit-verb" />
    <xsl:call-template name="start-verb" />
    <xsl:call-template name="pattern-type" />
    <xsl:if test="$grids or $lists"><xsl:text>
// Puts all of these at the end of a list.
template &lt;typename List, typename... Groups&gt;
void add(List&amp; list, Groups&amp;... groups)
{
	const auto addAll = [&amp;list](auto&amp; things)
	{
		for (auto&amp; thing : things) { list.push_back(&amp;thing); }
	};
	(addAll(groups), ...);
}
</xsl:text></xsl:if>
    <xsl:call-template name="swing-helpers" />
    <xsl:if test="$touches or $steppers"><xsl:call-template name="touching" /></xsl:if>
    <xsl:if test="$whole-speeds and not($touches or $steppers)"><xsl:call-template name="motion-verb" /></xsl:if>
    <xsl:if test="($shaped or $onto-hops or ($hands | $owners)//hop) and not($touches or $steppers)"><xsl:call-template name="side-type" /></xsl:if>
    <xsl:if test="$walkers and not($touches or $steppers)"><xsl:call-template name="opposite-side" /></xsl:if>
    <xsl:call-template name="friction-verbs" />
    <xsl:call-template name="body-verbs" />
    <xsl:call-template name="looking-verbs" />
    <xsl:call-template name="it-itself" />
    <xsl:call-template name="nearness" />
    <xsl:call-template name="speed-of" />
    <xsl:call-template name="map-verbs" />
    <xsl:call-template name="plan-verbs" />
    <xsl:call-template name="mark-verbs" />
    <xsl:call-template name="stack-verbs" />
    <xsl:call-template name="onto-verbs" />
    <xsl:call-template name="shape-verbs" />
    <xsl:call-template name="check-verbs" />
    <xsl:call-template name="tile-verbs" />
    <xsl:call-template name="walk-verbs" />
    <xsl:call-template name="beginning-type" />
    <xsl:call-template name="how-many-verb" />
    <xsl:call-template name="total-verbs" />
    <xsl:call-template name="meld-verbs" />
    <xsl:call-template name="pull-verbs" />
    <xsl:call-template name="turn-verb" />
    <xsl:if test="$timed or $looking-ahead or $card-thinking or $mannered or $goers or $moving-looks">
      <xsl:text>
// A wait this near its end is over: frames do not add up exactly.
constexpr float slack = 0.0001f;
</xsl:text>
    </xsl:if>
    <!-- by name, but ways first: others go along them -->
    <xsl:call-template name="jump-verbs" />
    <xsl:call-template name="mirror-verb" />
    <xsl:call-template name="blink-verb" />
    <xsl:call-template name="through-verb" />
    <xsl:variable name="before-ways" select="$words[self::heading]" />
    <xsl:apply-templates select="$before-ways[$fields]" mode="verb" />
    <xsl:call-template name="field-verbs" />
    <xsl:apply-templates select="$words[not($fields and self::heading)]" mode="verb"><xsl:sort select="number(not(self::heading))" data-type="number" /><xsl:sort select="name()" /></xsl:apply-templates>
  </xsl:template>

  <xsl:template name="header-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="concat($name, '.h')" /></xsl:call-template>
    <xsl:text>//
// </xsl:text><xsl:value-of select="$title" /><xsl:text>: its numbers, its objects and its rules.

#pragma once

</xsl:text><xsl:if test="$pieces">#include "board.h"&#10;</xsl:if><xsl:if test="$bodies">#include "bodies.h"&#10;</xsl:if><xsl:text></xsl:text><xsl:if test="$entries">#include "entry.h"&#10;</xsl:if><xsl:if test="$paged">#include "pages.h"&#10;</xsl:if><xsl:if test="$particles">#include "particles.h"&#10;</xsl:if><xsl:text>#include "verbs.h"
</xsl:text><xsl:if test="$viewed">#include "views.h"&#10;</xsl:if><xsl:text>
#include &lt;SFML/Window/Keyboard.hpp&gt;
</xsl:text><xsl:if test="$clicks">#include &lt;SFML/Window/Mouse.hpp&gt;&#10;</xsl:if><xsl:text>
#include &lt;...&gt;
</xsl:text>
    <xsl:text>&#10;namespace </xsl:text><xsl:call-template name="namespace" /><xsl:text>&#10;{&#10;&#9;using Key = sf::Keyboard::Key;&#10;</xsl:text><xsl:if test="$clicks">&#9;using Button = sf::Mouse::Button;&#10;</xsl:if><xsl:text>&#10;</xsl:text>
    <xsl:apply-templates select="variables/variable" mode="constant" />
    <xsl:if test="$colored or window/background">
      <xsl:text>&#10;</xsl:text>
      <xsl:call-template name="color-constants" />
      <xsl:apply-templates select="styles/style[size]" mode="constant" />
    </xsl:if>
    <xsl:call-template name="word-lists" />
    <xsl:call-template name="entry-constants" />
    <xsl:call-template name="order-constants" />
    <xsl:call-template name="picture-constants" />
    <xsl:call-template name="outline-constants" />
    <xsl:call-template name="palette-constants" />
    <xsl:call-template name="particle-constants" />
    <xsl:call-template name="pattern-constants" />
    <xsl:call-template name="ranking-constant" />
    <xsl:call-template name="sheet-constants" />
    <xsl:call-template name="path-constants" />
    <xsl:call-template name="screen-type" />
    <xsl:call-template name="pad-type" />
    <xsl:call-template name="sound-types" />
    <xsl:call-template name="scene-types" />
    <xsl:apply-templates select="$kinds | $outer-groups" mode="record" />
    <xsl:call-template name="pile-record" />
    <xsl:call-template name="list-records" />
    <xsl:apply-templates select="$maps | $tile-maps" mode="record" />
    <xsl:call-template name="shape-records" />
    <xsl:call-template name="menu-type" />
    <xsl:call-template name="talk-types" />
    <xsl:text>
	class Game
	{
	public:
</xsl:text>
    <xsl:choose>
      <xsl:when test="$chances">&#9;&#9;explicit Game(unsigned seed = std::random_device{}());&#10;</xsl:when>
      <xsl:otherwise>&#9;&#9;Game();&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>		Game(const Game&amp;) = delete; // it points at its own things
		Game&amp; operator=(const Game&amp;) = delete;

		void key(Key key, bool pressed);
</xsl:text>
    <xsl:if test="$mouse">&#9;&#9;void mouse(sf::Vector2f at);&#10;</xsl:if>
    <xsl:if test="$clicks">&#9;&#9;void click(Button button, bool pressed);&#10;</xsl:if>
    <xsl:if test="$has-pads">&#9;&#9;void pad(int number, Pad button, bool pressed);&#10;</xsl:if>
    <xsl:if test="$sticks">&#9;&#9;void padStick(int number, sf::Vector2f at);&#10;</xsl:if>
    <xsl:text>&#9;&#9;void frame(float elapsed);&#10;</xsl:text>
    <xsl:call-template name="entry-members" />
    <xsl:call-template name="menu-members" />
    <xsl:call-template name="talk-members" />
    <xsl:if test="$part-way">&#9;&#9;std::vector&lt;std::pair&lt;Thing*, sf::Vector2f&gt;&gt; goPartWay();&#10;</xsl:if>
    <xsl:if test="$keeping">&#10;&#9;&#9;void keep(std::ostream&amp; out) const;&#10;&#9;&#9;void recall(std::istream&amp; in);&#10;</xsl:if>
    <xsl:if test="$screens">
      <xsl:text>
		Screen screen() const { return screens.back(); }
		const std::vector&lt;Thing*&gt;&amp; things() const;
</xsl:text><xsl:if test="$players">&#9;&#9;int seat() const; // whose turn it is&#10;</xsl:if><xsl:text></xsl:text>
    </xsl:if>
    <xsl:call-template name="layers-member" />
    <xsl:text>&#10;</xsl:text>
    <xsl:for-each select="$kinds">
      <xsl:choose>
        <xsl:when test="columns | rows"><xsl:text>&#9;&#9;std::array&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="how-many" /><xsl:text>&gt; </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>;&#10;</xsl:text></xsl:when>
        <xsl:when test="parent::map and self::group or @copies"><xsl:text>&#9;&#9;std::list&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&gt; </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>;&#10;</xsl:text></xsl:when>
        <xsl:otherwise>
          <xsl:for-each select="self::object | member">
            <xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text> </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>;&#10;</xsl:text>
          </xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$listed"><xsl:text>&#9;&#9;std::vector&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>*&gt; </xsl:text><xsl:apply-templates select="." mode="list" /><xsl:text>; // all of the </xsl:text><xsl:value-of select="@name" /><xsl:text>&#10;</xsl:text></xsl:for-each>
    <xsl:if test="$seats">&#9;&#9;int people = 1;&#10;</xsl:if>
    <xsl:if test="$sounds">
      <xsl:text>&#10;&#9;&#9;std::vector&lt;</xsl:text><xsl:call-template name="heard-type" /><xsl:text>&gt; heard; // since it was last emptied&#10;</xsl:text>
      <xsl:if test="$loops">&#9;&#9;std::set&lt;Sound&gt; goingRound() const;&#10;</xsl:if>
    </xsl:if>
    <xsl:call-template name="view-member" />
    <xsl:call-template name="particles-member" />
    <xsl:call-template name="most-on-line-prototype" />
    <xsl:choose>
      <xsl:when test="$screens" />
      <xsl:when test="$grids or $maps or $copied">&#10;&#9;&#9;// All of them, in the order they are drawn.&#10;&#9;&#9;std::vector&lt;Thing*&gt; things;&#10;</xsl:when>
      <xsl:otherwise>
        <xsl:text>
		// All of them, in the order they are drawn.
		const std::vector&lt;Thing*&gt; things{ </xsl:text>
        <xsl:for-each select="$objects[sprite or parent::group]">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:text>&amp;</xsl:text><xsl:apply-templates select="." mode="field" />
        </xsl:for-each>
        <xsl:text> };&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>&#10;&#9;private:&#10;</xsl:text>
    <xsl:if test="$new-game">&#9;&#9;void newGame();&#10;</xsl:if>
    <xsl:call-template name="deal-name" />
    <xsl:call-template name="undo-names" />
    <xsl:call-template name="alternate-names" />
    <xsl:call-template name="player-names" />
    <xsl:call-template name="board-names" />
    <xsl:call-template name="mark-names" />
    <xsl:call-template name="scene-names" />
    <xsl:call-template name="map-names" />
    <xsl:for-each select="$ones-restarted">
      <xsl:text>&#9;&#9;void start</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$put-back"><xsl:text>&#9;&#9;void putBack</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="$restarted[self::object or @name = //reset/@object] | $groups-restarted">
      <xsl:text>&#9;&#9;void start</xsl:text><xsl:apply-templates select="self::object" mode="title" />
      <xsl:for-each select="self::group | self::member"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:for-each>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="remaining-names" />
    <xsl:call-template name="become-names" />
    <xsl:call-template name="reveal-names" />
    <xsl:call-template name="follow-names" />
    <xsl:call-template name="live-number-names" />
    <xsl:call-template name="particles-names" />
    <xsl:call-template name="page-names" />
    <xsl:call-template name="bar-names" />
    <xsl:call-template name="ending-names" />
    <xsl:call-template name="came-up-names" />
    <xsl:if test="$written or $written-cells or $written-rows">&#9;&#9;void writeNumbers();&#10;</xsl:if>
    <xsl:if test="$lines">&#9;&#9;void tieLines();&#10;</xsl:if>
    <xsl:call-template name="play-name" />
    <xsl:text>&#10;</xsl:text>
    <xsl:if test="$demo">&#9;&#9;void press(Key key, bool pressed);&#10;</xsl:if>
    <xsl:call-template name="held-names" />
    <xsl:if test="$holds">&#9;&#9;void steer();&#10;</xsl:if><xsl:if test="$asking">&#9;&#9;void askAgain();&#10;</xsl:if>
    <xsl:call-template name="action-names" />
    <xsl:call-template name="moment-names" />
    <xsl:call-template name="stand-still-names" />
    <xsl:call-template name="drive-names" />
    <xsl:call-template name="pose-names" />
    <xsl:call-template name="think-names" />
    <xsl:call-template name="plan-names" />
    <xsl:call-template name="tap-names" />
    <xsl:call-template name="holding-names" />
    <xsl:call-template name="manner-names" />
    <xsl:if test="$demo or $screens or //collision or $steppers"><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:if test="$in-ticks and not($screens)">&#9;&#9;void advance(float elapsed);&#10;</xsl:if>
    <xsl:if test="$screens">
      <xsl:if test="$demo or $in-ticks">&#9;&#9;void advance(float elapsed);&#10;</xsl:if>
      <xsl:call-template name="timers-name" />
      <xsl:for-each select="$framed">
        <xsl:text>&#9;&#9;void frame</xsl:text><xsl:apply-templates select="." mode="screen-title" /><xsl:text>(</xsl:text><xsl:if test="count(. | $moving) = count($moving)">float elapsed</xsl:if><xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
    <xsl:if test="not($screens)"><xsl:call-template name="timers-name" /></xsl:if>
    <xsl:apply-templates select="$steppers" mode="step-name" />
    <xsl:call-template name="step-names" />
    <xsl:call-template name="random-names" />
    <xsl:apply-templates select="$kinds | $outer-groups" mode="rule-names" />
    <xsl:call-template name="through-names" />
    <xsl:call-template name="noise-names" />
    <xsl:call-template name="entry-names" />
    <xsl:call-template name="menu-names" />
    <xsl:call-template name="talk-names" />
    <xsl:call-template name="order-names" />
    <xsl:call-template name="lying-names" />
    <xsl:if test="$demo"><xsl:text>&#10;</xsl:text><xsl:call-template name="demo-names" /></xsl:if>
    <xsl:if test="$kept-down">&#10;&#9;&#9;std::set&lt;Key&gt; keys; // down now&#10;</xsl:if>
    <xsl:if test="$has-pads and $kept-down">&#9;&#9;std::array&lt;std::set&lt;Pad&gt;, 2&gt; pads;&#10;</xsl:if>
    <xsl:if test="$stopped-steering">&#9;&#9;std::set&lt;Key&gt; standing; // down, but moving nothing since a stop, until any is let go&#10;</xsl:if>
    <xsl:if test="$stopped-by-pads">&#9;&#9;std::array&lt;std::set&lt;Pad&gt;, 2&gt; standingPads;&#10;</xsl:if>
    <xsl:call-template name="moment-fields" />
    <xsl:if test="$shared-out">&#9;&#9;Shifts shifts;&#10;</xsl:if>
    <xsl:for-each select="$rippling"><xsl:text>&#9;&#9;Round </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>Round;&#10;</xsl:text></xsl:for-each>
    <xsl:call-template name="noise-field" />
    <xsl:call-template name="entry-field" />
    <xsl:call-template name="menu-fields" />
    <xsl:call-template name="talk-fields" />
    <xsl:call-template name="order-fields" />
    <xsl:if test="$mouse"><xsl:if test="not($kept-down)">&#10;</xsl:if>&#9;&#9;sf::Vector2f pointer{ -1, -1 }; // where the mouse was last&#10;</xsl:if>
    <xsl:if test="$sticks">&#9;&#9;std::array&lt;sf::Vector2f, 2&gt; sticks{ sf::Vector2f{ windowWidth, windowHeight } / 2.0f, sf::Vector2f{ windowWidth, windowHeight } / 2.0f }; // where each pad's was&#10;</xsl:if>
    <xsl:if test="$thinking">&#9;&#9;std::set&lt;Key&gt; computerKeys;&#10;</xsl:if>
    <xsl:call-template name="tap-fields" />
    <xsl:if test="$bodies">&#9;&#9;Bodies bodies;&#10;</xsl:if>
    <xsl:call-template name="holding-fields" />
    <xsl:call-template name="manner-fields" />
    <xsl:if test="$loops-played">&#9;&#9;std::set&lt;Sound&gt; looping; // until they are silenced&#10;</xsl:if>
    <xsl:if test="$hushed">&#9;&#9;std::set&lt;Sound&gt; hushed; // until its key is let go&#10;</xsl:if>
    <xsl:if test="$screens">
      <xsl:text>
		// The last is on top; each draws its list, in this order.
		std::vector&lt;Screen&gt; screens{ </xsl:text><xsl:apply-templates select="$states[1]" mode="screen" /><xsl:text> };&#10;</xsl:text>
      <xsl:for-each select="$states">
        <xsl:text>&#9;&#9;std::vector&lt;Thing*&gt; </xsl:text><xsl:apply-templates select="." mode="list" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
    <xsl:for-each select="$states[conditions[count(. | $begun) = count($begun)]] | $scenes[scene/conditions[count(. | $begun) = count($begun)]]"><xsl:text>&#9;&#9;bool </xsl:text><xsl:call-template name="new-name" /><xsl:text> = true; // until its first frame is over&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="$states/timers/timer"><xsl:text>&#9;&#9;float </xsl:text><xsl:apply-templates select="." mode="set-off" /><xsl:text>&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="$copied"><xsl:if test="position() = 1"><xsl:text>&#10;</xsl:text></xsl:if><xsl:text>&#9;&#9;std::list&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&gt; </xsl:text><xsl:apply-templates select="." mode="coming" /><xsl:text>;</xsl:text><xsl:if test="position() = 1"> // in the game from the next frame</xsl:if><xsl:text>&#10;</xsl:text></xsl:for-each>
    <xsl:call-template name="scene-fields" />
    <xsl:call-template name="alternate-fields" />
    <xsl:call-template name="player-fields" />
    <xsl:call-template name="moves-fields" />
    <xsl:call-template name="mark-fields" />
    <xsl:call-template name="onto-fields" />
    <xsl:call-template name="plan-fields" />
    <xsl:call-template name="beginning-fields" />
    <xsl:call-template name="undo-fields" />
    <xsl:call-template name="map-fields" />
    <xsl:call-template name="pile-fields" />
    <xsl:call-template name="turn-fields" />
    <xsl:call-template name="maze-fields" />
    <xsl:call-template name="tick-members" />
    <xsl:call-template name="demo-fields" />
    <xsl:if test="$chances">
      <xsl:text>
		float between(float low, float high);
		</xsl:text><xsl:call-template name="random-type" /><xsl:text> random;
</xsl:text>
    </xsl:if>
    <xsl:call-template name="random-fields" />
    <xsl:text>&#9;};&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- the states with something to do each frame -->
  <xsl:variable name="going-about" select="($kinds | $outer-groups)[not(ancestor::state)][velocity or .//velocity]" />
  <xsl:variable name="framed" select="$states[shows/show/@object = $going-about/ancestor-or-self::*/@name or computer[count(. | $thinking) = count($thinking)] or conditions or scenes/scene/conditions or objects//collision or objects//velocity or objects//acceleration or objects//action or objects//@update[. = 'live']]" />

  <!-- and those of them where something goes on as time does -->
  <xsl:variable name="moving" select="$framed[shows/show/@object = $going-about/ancestor-or-self::*/@name or .//velocity or .//acceleration or .//action[not(ancestor::map or ../action/slide)][count(../.. | $hands | $owners) != count($hands | $owners)] or .//collision[not(ancestor::map)] or .//go or .//hold-step]" />

  <xsl:template name="screen-type">
    <xsl:if test="$screens">
      <xsl:text>&#10;&#9;enum class Screen { </xsl:text>
      <xsl:for-each select="$states"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="screen-name" /></xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="game-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="concat($name, '.cpp')" /></xsl:call-template>
    <xsl:value-of select="concat('&#10;#include &quot;', $name, '.h&quot;&#10;')" />
    <xsl:if test="$demo">&#10;#include "demo.h"&#10;</xsl:if>
    <xsl:if test="$hands or $led-owners or $menus">&#10;#include &lt;SFML/Graphics/Rect.hpp&gt;&#10;</xsl:if>
    <xsl:text>&#10;#include &lt;...&gt;&#10;</xsl:text>
    <xsl:text>&#10;namespace </xsl:text><xsl:call-template name="namespace" />
    <xsl:text>&#10;{&#10;</xsl:text>
    <xsl:choose>
      <xsl:when test="$chances">&#9;Game::Game(unsigned seed) : random(seed)&#10;</xsl:when>
      <xsl:otherwise>&#9;Game::Game()&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>&#9;{&#10;</xsl:text>
    <xsl:call-template name="randoms-from"><xsl:with-param name="seed" select="'seed'" /></xsl:call-template>
    <xsl:if test="not($new-game)"><xsl:call-template name="randoms-again" /></xsl:if>
    <xsl:apply-templates select="$kinds[sprite or tie or (holds and position)][self::object or columns or rows] | $kinds[not(columns or rows)]/member" mode="create" />
    <xsl:apply-templates select="$grids[not(sprite)]" mode="counted" />
    <xsl:if test="not($new-game)"><xsl:for-each select="$objects[waiting or parent::group/waiting]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.visible = false;&#10;</xsl:text></xsl:for-each></xsl:if>
    <xsl:if test="not($new-game)"><xsl:apply-templates select="$groups-restarted[descendant-or-self::group[count(. | $grids-started) = count($grids-started)]]" mode="new-game" /></xsl:if>
    <xsl:call-template name="fill-piles" />
    <xsl:if test="($screens or $grids) and not($maps or $copied or $rooms or $seen-holders)"><xsl:text>&#10;</xsl:text><xsl:call-template name="fill-wholes" /><xsl:call-template name="fill-lists" /></xsl:if>
    <xsl:if test="($maps or $copied or $rooms or $seen-holders) and $listed[not(.//group/@copies)]"><xsl:text>&#10;</xsl:text><xsl:call-template name="fill-wholes" /></xsl:if>
    <xsl:call-template name="fill-mazes" />
    <xsl:if test="($maps or $copied) and not($new-game)">
      <xsl:for-each select="$held-maps"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="start" /></xsl:for-each>
      <xsl:text>&#9;&#9;listThings();&#10;</xsl:text>
    </xsl:if>
    <xsl:choose>
      <xsl:when test="$new-game">&#10;&#9;&#9;newGame();&#10;</xsl:when>
      <xsl:otherwise><xsl:call-template name="things-shown" /><xsl:call-template name="menus-started" /><xsl:call-template name="shown-again" /><xsl:call-template name="pages-turned"><xsl:with-param name="elapsed" select="'0'" /></xsl:call-template><xsl:call-template name="bars-filled" /></xsl:otherwise>
    </xsl:choose>
    <!-- what starts where it touches something has not come to it -->
    <xsl:if test="$placing"><xsl:for-each select="$states[objects//collision]"><xsl:call-template name="rest"><xsl:with-param name="list"><xsl:apply-templates select="." mode="list" /></xsl:with-param></xsl:call-template></xsl:for-each></xsl:if>
    <xsl:text>&#9;}&#10;</xsl:text>
    <xsl:if test="$chances">
      <xsl:text>
	float Game::between(float low, float high)
	{
		return </xsl:text><xsl:choose><xsl:when test="$own-usual">random.between(low, high)</xsl:when><xsl:otherwise>std::uniform_real_distribution&lt;float&gt;(low, high)(random)</xsl:otherwise></xsl:choose><xsl:text>;
	}
</xsl:text>
    </xsl:if>
    <xsl:call-template name="random-functions" />
    <xsl:call-template name="most-on-line" />
    <xsl:if test="$new-game">
      <xsl:text>&#10;&#9;// All that play changes, as it starts</xsl:text>
      <xsl:if test="$keeping">; what is kept stays as it is</xsl:if>
      <xsl:text>.&#10;&#9;void Game::newGame()&#10;&#9;{&#10;</xsl:text>
      <xsl:call-template name="randoms-again" />
      <xsl:call-template name="particles-gone" />
      <xsl:if test="$timed-by-top"><xsl:call-template name="deal" /></xsl:if>
      <xsl:apply-templates select="($again | $groups-again)[$rooms or not(ancestor-or-self::*/@in)]" mode="new-game" />
      <xsl:for-each select="$cleared[not(ancestor-or-self::*/@in)]"><xsl:text>&#9;&#9;despawn</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
      <xsl:call-template name="undo-forgotten" />
      <xsl:call-template name="beginnings-again"><xsl:with-param name="of" select="$beginnings[not(ancestor::scene)]" /></xsl:call-template>
      <xsl:if test="$rooms"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="$rooms" mode="scene-now" /><xsl:text> = 1;&#10;&#9;&#9;fillRooms();&#10;</xsl:text><xsl:for-each select="$tile-maps[@in]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /> = <xsl:apply-templates select="." mode="of-rooms" /><xsl:text>.front();&#10;</xsl:text></xsl:for-each></xsl:if>
      <xsl:for-each select="$scenes[not(@rooms)]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="scene-enter" /><xsl:text>(</xsl:text><xsl:if test="scene[2]">1</xsl:if><xsl:text>);&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="$held-maps[not(@in)]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="start" /></xsl:for-each>
      <xsl:if test="$switches">&#9;&#9;seen.startAgain();&#10;</xsl:if>
      <xsl:call-template name="first-turn" />
      <xsl:call-template name="marks-again" />
      <xsl:call-template name="moves-again" />
      <xsl:if test="not($timed-by-top)"><xsl:call-template name="deal" /></xsl:if>
      <xsl:if test="$maps or $copied or $rooms or $seen-holders">&#9;&#9;listThings();&#10;</xsl:if>
      <xsl:if test="$looking-ahead">&#9;&#9;plan.reset();&#10;</xsl:if>
      <xsl:for-each select="$states/timers/timer"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="set-off" /><xsl:text>&#10;</xsl:text></xsl:for-each>
      <xsl:if test="$screens"><xsl:text>&#9;&#9;screens = { </xsl:text><xsl:apply-templates select="$states[1]" mode="screen" /><xsl:text> };&#10;</xsl:text><xsl:if test="$states[1]/music"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="$states[1]" mode="music-again" /><xsl:text>&#10;</xsl:text></xsl:if></xsl:if>
      <xsl:if test="$loops-played">&#9;&#9;looping.clear();&#10;</xsl:if>
      <xsl:if test="$alternating">&#9;&#9;turns.clear();&#10;</xsl:if>
      <xsl:variable name="elsewhere"><xsl:call-template name="pressed-elsewhere" /></xsl:variable>
      <xsl:if test="$elsewhere != ''"><xsl:value-of select="concat('&#9;&#9;', normalize-space($elsewhere), '&#10;')" /></xsl:if>
      <xsl:call-template name="talks-again" />
      <xsl:call-template name="things-shown" />
      <xsl:call-template name="menus-started" />
      <xsl:call-template name="shown-again" />
      <xsl:call-template name="pages-turned"><xsl:with-param name="elapsed" select="'0'" /></xsl:call-template><xsl:call-template name="bars-filled" />
      <xsl:if test="$holds">&#9;&#9;steer();&#10;</xsl:if><xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="deal-function" />
    <xsl:apply-templates select="$ones-restarted" mode="start-any" />
    <xsl:for-each select="$put-back">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:text>&#10;&#9;// Only back where it starts, going as it started.&#10;&#9;void Game::putBack</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:apply-templates select="." mode="put-in-place" />
      <xsl:call-template name="heading-again"><xsl:with-param name="thing" select="$field" /><xsl:with-param name="bare" select="true()" /></xsl:call-template>
      <xsl:if test="velocity or actions/action/move"><xsl:apply-templates select="." mode="speed-again"><xsl:with-param name="bare" select="true()" /></xsl:apply-templates></xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$restarted[self::object or @name = //reset/@object]">
      <xsl:text>&#10;&#9;void Game::start</xsl:text><xsl:apply-templates select="self::object" mode="title" /><xsl:for-each select="self::member"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:for-each><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:apply-templates select="." mode="start" />
      <xsl:if test="$holds and actions/action[move or count(. | $held-on) = count($held-on)] and not($bare-restarted[generate-id() = generate-id(current())])">&#9;&#9;steer();&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$groups-restarted">
      <xsl:text>&#10;&#9;void Game::start</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:apply-templates select="." mode="start-all" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="undo-functions" />
    <xsl:call-template name="scene-functions" />
    <xsl:call-template name="alternate-functions" />
    <xsl:call-template name="player-functions" />
    <xsl:call-template name="board-functions" />
    <xsl:call-template name="mark-functions" />
    <xsl:call-template name="map-functions" />
    <xsl:call-template name="become-functions" />
    <xsl:call-template name="reveal-functions" />
    <xsl:call-template name="follow-functions" />
    <xsl:call-template name="live-number-functions" />
    <xsl:call-template name="particles-functions" />
    <xsl:call-template name="page-functions" />
    <xsl:call-template name="bar-functions" />
    <xsl:call-template name="ending-functions" />
    <xsl:call-template name="came-up-functions" />
    <xsl:call-template name="write-numbers" />
    <xsl:call-template name="line-functions" />
    <xsl:call-template name="things-function" />
    <xsl:call-template name="play-function" />
    <xsl:call-template name="remaining-functions" />
    <xsl:apply-templates select="$kinds | $outer-groups" mode="steer" />
    <xsl:call-template name="entry-functions" />
    <xsl:call-template name="menu-functions" />
    <xsl:call-template name="talk-functions" />
    <xsl:call-template name="order-functions" />
    <xsl:call-template name="lying-functions" />
    <xsl:call-template name="key-functions" />
    <xsl:call-template name="mouse-function" />
    <xsl:call-template name="click-function" />
    <xsl:call-template name="action-functions" />
    <xsl:call-template name="moment-functions" />
    <xsl:call-template name="stand-still-functions" />
    <xsl:call-template name="drive-functions" />
    <xsl:call-template name="pose-functions" />
    <xsl:call-template name="think-functions" />
    <xsl:call-template name="tap-functions" />
    <xsl:call-template name="holding-functions" />
    <xsl:call-template name="manner-functions" />
    <xsl:call-template name="plan-functions" />
    <xsl:apply-templates select="$kinds | $outer-groups" mode="rules" />
    <xsl:call-template name="through-functions" />
    <xsl:apply-templates select="$steppers" mode="step" />
    <xsl:call-template name="step-functions" />
    <xsl:call-template name="timers-function" />
    <xsl:call-template name="noise-functions" />
    <xsl:call-template name="tick-functions" />
    <xsl:call-template name="frames" />
    <xsl:call-template name="demo-functions" />
    <xsl:call-template name="keep-functions" />
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- a key makes something come or go -->
  <xsl:variable name="keyed-comings" select="$comings and ($seen-holders and //send[not(parent::starts)] or $copied and ($states//input | ($kinds | $outer-groups)/actions)//*[self::fire or self::spawn] or $maps and ($states//input//undo or $maps/@in and $states//input//reset[@*] or //action[slide or spawn or put or pick or place or .//hop]))" />

  <!-- frame(), and with several screens a function for each that does anything -->
  <xsl:template name="frames">
    <xsl:choose>
      <xsl:when test="not($screens)">
        <xsl:apply-templates select="$states" mode="frame"><xsl:with-param name="function" select="concat(substring('advance', 1, 7 * $in-ticks), substring('frame', 1, 5 * not($in-ticks)))" /></xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise>
        <xsl:if test="$demo and not($in-ticks)">
          <xsl:text>
	void Game::frame(float elapsed)
	{
		if (demoPlaying) { playDemo(elapsed); }
		else { advance(elapsed); }
	}
</xsl:text>
        </xsl:if>
        <xsl:text>&#10;&#9;void Game::</xsl:text>
        <xsl:choose><xsl:when test="$demo or $in-ticks">advance</xsl:when><xsl:otherwise>frame</xsl:otherwise></xsl:choose>
        <xsl:variable name="body">
        <xsl:call-template name="particles-age" />
        <xsl:if test="$asking and $screens">&#9;&#9;const Screen before = screen();&#10;</xsl:if>
        <xsl:if test="$card-thinking">&#9;&#9;computerPlays(elapsed);&#10;</xsl:if>
        <!-- it goes by the numbers as they are now -->
        <xsl:for-each select="$tapping/ancestor::state[count(. | $followings) = count($followings)]"><xsl:text>&#9;&#9;if (screen() == </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>) { </xsl:text><xsl:call-template name="follow-name" /><xsl:text>(); }&#10;</xsl:text></xsl:for-each>
        <xsl:if test="$tapping">&#9;&#9;computerTaps();&#10;</xsl:if>
        <xsl:if test="$holding">&#9;&#9;computerHolds(<xsl:if test="$by-time">elapsed</xsl:if>);&#10;</xsl:if>
        <xsl:if test="$mannered">&#9;&#9;computerTaps(elapsed);&#10;</xsl:if>
        <xsl:if test="$looking-ahead">&#9;&#9;computerPlays(elapsed);&#10;</xsl:if>
        <xsl:if test="$keyed-comings">&#9;&#9;if (changed) { listThings(); }&#10;</xsl:if>
        <xsl:if test="$ongoing">&#9;&#9;holdKeys(<xsl:if test="$by-time">elapsed</xsl:if>);&#10;</xsl:if>
        <xsl:if test="$switches/seconds">&#9;&#9;seen.pass(elapsed);&#10;</xsl:if>
        <xsl:call-template name="animate" />
        <!-- a recording that begins now begins with the next frame -->
        <xsl:variable name="shows-off" select="boolean($moving/timers/timer/demo)" />
        <xsl:if test="$shows-off">&#9;&#9;const bool wasDemo = demoPlaying;&#10;</xsl:if>
        <xsl:if test="$timed">&#9;&#9;runTimers(elapsed);&#10;</xsl:if>
        <xsl:if test="$shows-off">&#9;&#9;if (demoPlaying != wasDemo) { return; } // it begins with the next frame&#10;</xsl:if>
        <xsl:if test="$framed"><xsl:text>		switch (screen())
		{
</xsl:text></xsl:if>
        <xsl:for-each select="$framed">
          <xsl:text>&#9;&#9;case </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>: frame</xsl:text><xsl:apply-templates select="." mode="screen-title" /><xsl:text>(</xsl:text><xsl:if test="count(. | $moving) = count($moving)">elapsed</xsl:if><xsl:text>); break;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:if test="$framed and count($framed) &lt; count($states)">&#9;&#9;default: break;&#10;</xsl:if>
        <xsl:if test="$framed"><xsl:text>&#9;&#9;}&#10;</xsl:text></xsl:if>
        <xsl:if test="$hands">&#9;&#9;follow();&#10;</xsl:if>
        <xsl:for-each select="$owners/member"><xsl:text>&#9;&#9;follow(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>);&#10;</xsl:text></xsl:for-each>
        <xsl:if test="$noisy">&#9;&#9;hearNoises();&#10;</xsl:if>
        <xsl:if test="$comings">&#9;&#9;if (changed) { listThings(); }&#10;</xsl:if>
        <xsl:if test="$entries">&#9;&#9;if (isEntering()) { entering.pass(elapsed); }&#10;</xsl:if>
        <xsl:call-template name="streams-go" />
        <xsl:call-template name="pages-turned" />
        <xsl:call-template name="bars-filled" />
        <xsl:if test="$holds and $states/*[self::conditions or self::timers]//*[self::push or self::pop]">&#9;&#9;steer(); // the screen may be another&#10;</xsl:if>
        <xsl:if test="$asking and $screens">&#9;&#9;if (screen() != before) { askAgain(); }&#10;</xsl:if>
        <xsl:call-template name="talk-passes" />
        <xsl:call-template name="things-shown" />
        <xsl:call-template name="menus-pass" />
        <xsl:call-template name="shown-again" />
        </xsl:variable>
        <xsl:value-of select="concat('(float', substring(' elapsed', 1, 8 * contains($body, 'elapsed')), ')&#10;&#9;{&#10;', $body)" />
        <xsl:text>&#9;}&#10;</xsl:text>
        <xsl:for-each select="$framed">
          <xsl:apply-templates select="." mode="frame"><xsl:with-param name="function"><xsl:text>frame</xsl:text><xsl:apply-templates select="." mode="screen-title" /></xsl:with-param></xsl:apply-templates>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="state" mode="frame">
    <xsl:param name="function" />
    <!-- and those beside the states that it shows, and that go by themselves -->
    <xsl:variable name="its" select="$kinds[not(parent::map)][generate-id(ancestor::state) = generate-id(current())] | $outer-groups[generate-id(ancestor::state) = generate-id(current())]
        | $going-about[ancestor-or-self::*/@name = current()/shows/show/@object]" />
    <xsl:variable name="list">
      <xsl:choose>
        <!-- over things that stand still -->
        <xsl:when test="shows/show/@state and $its[self::object][velocity or acceleration]">
          <xsl:text>{ </xsl:text>
          <xsl:for-each select="$its[velocity or acceleration or actions]"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each>
          <xsl:text> }</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="list" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <!-- what is out of the game goes nowhere -->
    <xsl:variable name="if-there"><xsl:if test="$dying[start/velocity or (. | parent::group)/*[self::velocity or self::actions or self::timers]]">if (thing->visible) { </xsl:if></xsl:variable>
    <xsl:variable name="and-there"><xsl:if test="$if-there != ''"> }</xsl:if></xsl:variable>
    <xsl:text>&#10;</xsl:text>
    <xsl:if test="$its//collision">
      <xsl:choose>
        <xsl:when test="$small-steps"><xsl:text>	// Everything moves, a small step at a time; after each, the rules of what
	// touched in it run, the first touch first.
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>	// Everything moves to the first touch and that touch's rules run, until
	// nothing more touches in what is left of the frame.
</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:value-of select="concat('&#9;void Game::', $function, '(', substring('float elapsed', 1, 13 * (not($screens) or count(. | $moving) = count($moving))), ')&#10;&#9;{&#10;')" />
    <xsl:if test="not($screens)">
      <xsl:call-template name="particles-age" />
      <xsl:if test="$keyed-comings">&#9;&#9;if (changed) { listThings(); }&#10;</xsl:if>
      <xsl:if test="$ongoing">&#9;&#9;holdKeys(<xsl:if test="$by-time">elapsed</xsl:if>);&#10;</xsl:if>
      <xsl:call-template name="animate" />
    </xsl:if>
    <xsl:if test="$timed and not($screens)">&#9;&#9;runTimers(elapsed);&#10;&#10;</xsl:if>
    <xsl:if test="$its/descendant-or-self::*[count(. | $blinking) = count($blinking)]"><xsl:value-of select="concat('&#9;&#9;blinkOn(', $list, ', elapsed);&#10;')" /></xsl:if>
    <xsl:if test="computer[count(. | $thinking) = count($thinking)]">&#9;&#9;think();&#10;&#10;</xsl:if>
    <xsl:apply-templates select="$goers[generate-id(ancestor::state) = generate-id(current())]" mode="steps" />
    <xsl:call-template name="held-steps" />
    <xsl:for-each select="$shaped[.//hold-step][generate-id(ancestor::state) = generate-id(current())]"><xsl:text>&#9;&#9;move</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>(elapsed);&#10;</xsl:text></xsl:for-each>
    <xsl:if test="$goers[generate-id(ancestor::state) = generate-id(current())] and ($its//collision or $its//velocity or $its//acceleration or $its[count(. | $hands | $owners) != count($hands | $owners)]//action[not(../action/slide or $shaped)])"><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:variable name="drags" select="$its/drag" />
    <xsl:if test="$its[count(. | $followers) = count($followers)] and not($routes)"><xsl:value-of select="concat('&#9;&#9;goAlongPaths(', $list, ', elapsed);&#10;')" /></xsl:if>
    <xsl:if test="$routes"><xsl:apply-templates select="($kinds | $outer-groups)[not(ancestor::group)][count(descendant-or-self::*[count(. | $followers) = count($followers)][count(. | $its) = count($its)]) != 0]" mode="path-call" /></xsl:if>
    <xsl:apply-templates select="$its[count(. | $walkers) = count($walkers)]" mode="walk-call" />
    <xsl:variable name="field-riders" select="$its[count(. | $line-riders) = count($line-riders)]" />
    <xsl:apply-templates select="$field-riders" mode="ride-call" />
    <xsl:apply-templates select="$fields[@name = $field-riders/rides/@object]" mode="paint-call" />
    <xsl:if test="$its[count(. | $leaping) = count($leaping)]"><xsl:value-of select="concat('&#9;&#9;leapOn(', $list, ', elapsed);&#10;')" /></xsl:if>
    <xsl:apply-templates select="$its[count(. | $climbers) = count($climbers)]" mode="climb-call"><xsl:with-param name="list" select="$list" /></xsl:apply-templates>
    <xsl:apply-templates select="$its[count(. | $with-flow) = count($with-flow)]" mode="flow-call" />
    <xsl:if test="$its[count(. | $gripping) = count($gripping)]">
      <xsl:if test="$surfaces"><xsl:value-of select="concat('&#9;&#9;findGround(', $list, ');&#10;')" /></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;grip(', $list, ', elapsed);&#10;')" />
    </xsl:if>
    <xsl:apply-templates select="$its[count(. | $drivers) = count($drivers)]" mode="drive-call" />
    <xsl:apply-templates select="$its[sway]" mode="sway-call" />
    <xsl:apply-templates select="$its[count(. | $seekers) = count($seekers)]" mode="seek-call" />
    <xsl:variable name="gains" select="$its[count(. | $gaining) = count($gaining)] | $its/member[count(. | $gaining) = count($gaining)] | $its//thrust" />
    <xsl:if test="$its[count(. | $footed) = count($footed)]"><xsl:value-of select="concat('&#9;&#9;for (Thing* thing : ', $list, ') { thing->grounded = false; } // until it lands again&#10;')" /></xsl:if>
    <xsl:variable name="feels" select="$its[count(. | $felt) = count($felt)]" />
    <xsl:if test="$feels"><xsl:value-of select="concat('&#9;&#9;feel(', $list, ', elapsed);&#10;')" /></xsl:if>
    <!-- where anything of the game is in air or water, one sum for them all -->
    <xsl:variable name="as-one" select="$felt and ($feels or $drags or $gains)" />
    <xsl:if test="$as-one">
      <xsl:call-template name="gain-span"><xsl:with-param name="what">change of speed before the move and half after, so that a thing goes
		// as far whatever a frame's length</xsl:with-param></xsl:call-template>
      <xsl:call-template name="gain-call"><xsl:with-param name="verb" select="'changeSpeeds'" /><xsl:with-param name="list" select="$list" /><xsl:with-param name="before" select="true()" /></xsl:call-template>
    </xsl:if>
    <xsl:if test="($drags or $gains) and not($as-one)">
      <xsl:call-template name="gain-span"><xsl:with-param name="what"><xsl:choose><xsl:when test="$gains and $drags">slowing and the push</xsl:when><xsl:when test="$gains">push</xsl:when><xsl:otherwise>slowing</xsl:otherwise></xsl:choose> before the move and half after, so that
		// a thing goes as far whatever a frame's length</xsl:with-param></xsl:call-template>
      <xsl:if test="$drags"><xsl:call-template name="gain-call"><xsl:with-param name="verb" select="'slowDown'" /><xsl:with-param name="list" select="$list" /><xsl:with-param name="before" select="true()" /></xsl:call-template></xsl:if>
      <xsl:if test="$gains"><xsl:call-template name="gain-call"><xsl:with-param name="verb" select="'speedUp'" /><xsl:with-param name="list" select="$list" /><xsl:with-param name="before" select="true()" /></xsl:call-template></xsl:if>
    </xsl:if>
    <xsl:if test="$its/altitude | $its/member/altitude"><xsl:value-of select="concat('&#9;&#9;flyOn(', $list, ', elapsed);&#10;')" /></xsl:if>
    <xsl:call-template name="bodies-go"><xsl:with-param name="list" select="$list" /><xsl:with-param name="its" select="$its" /></xsl:call-template>
    <xsl:variable name="rides" select="$its//ride | $its//collisions//carry" />
    <xsl:for-each select="$its[count(. | $rippling) = count($rippling)]"><xsl:variable name="block"><xsl:apply-templates select="." mode="field" /></xsl:variable><xsl:value-of select="concat('&#9;&#9;rippleOn(', $block, ', ', $block, 'Round, elapsed);&#10;')" /></xsl:for-each>
    <xsl:variable name="going"><xsl:choose><xsl:when test="$rides or $whole-speeds or $its[count(. | $striders) = count($striders)]">motion(*thing)</xsl:when><xsl:otherwise>thing->velocity</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:if test="$rides"><xsl:value-of select="concat('&#9;&#9;for (Thing* thing : ', $list, ') { ', substring('thing->rode = thing->riding != sf::Vector2f{}; ', 1, 47 * boolean(//ride)), 'thing->riding = {}; }', substring(' // until it is touched again', 1, 29 * boolean($its//ride)), '&#10;')" /></xsl:if>
    <xsl:if test="$its//collisions//carry"><xsl:call-template name="take-along"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:if>
    <xsl:choose>
      <xsl:when test="$its//collision">
        <xsl:apply-templates select="$its[count(. | $striders) = count($striders)][collisions/collision/@edge]" mode="past-sides" />
        <xsl:variable name="touched">
  <xsl:call-template name="what-touches"><xsl:with-param name="among" select="$its[not(self::group[group]) and not(ancestor::group[count(. | $wholes) = count($wholes)])] | $wholes[count(. | $its) = count($its)] | $mixed[generate-id(ancestor::state) = generate-id(current())]" /></xsl:call-template>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="$small-steps">
            <xsl:call-template name="stepped-loop"><xsl:with-param name="list" select="$list" /><xsl:with-param name="touched" select="$touched" /></xsl:call-template>
          </xsl:when>
          <xsl:otherwise>
        <xsl:if test="$whole-speeds">&#9;&#9;bool onWay = false;&#10;</xsl:if>
        <xsl:text>		Touches touches;
		do
		{
			touches.within(elapsed);
</xsl:text>
        <xsl:if test="$whole-speeds"><xsl:value-of select="concat('&#9;&#9;&#9;setPaces(', $list, ', elapsed, ticks, onWay);&#10;&#9;&#9;&#9;onWay = true;&#10;')" /></xsl:if>
        <xsl:call-template name="near-loops"><xsl:with-param name="touched" select="$touched" /><xsl:with-param name="seconds" select="'touches.time'" /></xsl:call-template>
        <xsl:value-of select="concat('&#10;&#9;&#9;&#9;for (Thing* thing : ', $list, ') { ', $if-there)" />
        <xsl:choose>
          <xsl:when test="$swinging">moveOn(*thing, touches.time);</xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('thing->position += ', $going, ' * touches.time;')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat($and-there, ' }&#10;')" />
        <xsl:text>			elapsed -= touches.time;
		} while (touches.happen());
</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$its//velocity or $its//acceleration or $its[count(. | $hands | $owners) != count($hands | $owners)]//action[not(../action/slide or $shaped)] or (not($screens) and not($goers))">
        <xsl:if test="$whole-speeds"><xsl:value-of select="concat('&#9;&#9;setPaces(', $list, ', elapsed, ticks);&#10;')" /></xsl:if>
        <xsl:value-of select="concat('&#9;&#9;for (Thing* thing : ', $list, ') { ', $if-there)" />
        <xsl:choose>
          <xsl:when test="$swinging">moveOn(*thing, elapsed);</xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('thing->position += ', $going, ' * elapsed;')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat($and-there, ' }&#10;')" />
      </xsl:when>
    </xsl:choose>
    <xsl:call-template name="bodies-settle"><xsl:with-param name="its" select="$its" /><xsl:with-param name="among" select="$its[not(self::group[group])]" /></xsl:call-template>
    <xsl:if test="$pulled-twice and $its[count(. | $pulled) = count($pulled)]"><xsl:value-of select="concat('&#9;&#9;pullAgain(', $list, ');&#10;')" /></xsl:if>
    <xsl:choose>
      <xsl:when test="$as-one"><xsl:call-template name="gain-call"><xsl:with-param name="verb" select="'changeSpeeds'" /><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:when>
      <xsl:otherwise>
        <xsl:if test="$gains"><xsl:call-template name="gain-call"><xsl:with-param name="verb" select="'speedUp'" /><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:if>
        <xsl:if test="$drags"><xsl:call-template name="gain-call"><xsl:with-param name="verb" select="'slowDown'" /><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="$fields[@name = $field-riders/rides/@object]" mode="keep-in" />
    <xsl:if test="$its//collisions//carry"><xsl:call-template name="hold-carried"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:if>
    <xsl:if test="count(. | $followings) = count($followings)"><xsl:text>&#9;&#9;</xsl:text><xsl:call-template name="follow-name" /><xsl:text>();&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$its[self::object or self::group][.//ride]"><xsl:call-template name="ridden-inside" /></xsl:for-each>
    <xsl:if test="$placing and $its//collision"><xsl:call-template name="rest"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:if>
    <xsl:if test="$its//dark"><xsl:value-of select="concat('&#9;&#9;lightUp(', $list, ');&#10;')" /></xsl:if>
    <xsl:if test="$its/mirror[count(. | $mirrors-going) = count($mirrors-going)]"><xsl:value-of select="concat('&#9;&#9;faceAhead(', $list, ');&#10;')" /></xsl:if>
    <xsl:for-each select="$its[poses]">
      <xsl:variable name="pose"><xsl:text>pose</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text></xsl:variable>
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:for-each select="self::object"><xsl:value-of select="concat($pose, ');')" /></xsl:for-each>
      <xsl:for-each select="self::group/member"><xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if><xsl:value-of select="$pose" /><xsl:apply-templates select="." mode="field" /><xsl:text>);</xsl:text></xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$landings[generate-id(ancestor::state) = generate-id(current())]">&#9;&#9;markLandings();&#10;</xsl:if>
    <xsl:apply-templates select="." mode="conditions"><xsl:with-param name="first" select="not($its//collision or $its//velocity or $its//acceleration or $its[count(. | $hands | $owners) != count($hands | $owners)]//action[not(../action/slide or $shaped)] or computer[count(. | $thinking) = count($thinking)] or ($goers | $landings | $shaped[.//hold-step])[generate-id(ancestor::state) = generate-id(current())] or not($screens))" /></xsl:apply-templates>
    <xsl:call-template name="show-joins" />
    <xsl:if test="$noisy and not($screens)">&#9;&#9;hearNoises();&#10;</xsl:if>
    <xsl:if test="$comings and not($screens)">&#9;&#9;if (changed) { listThings(); }&#10;</xsl:if>
    <xsl:if test="not($screens)"><xsl:call-template name="streams-go" /><xsl:call-template name="pages-turned" /><xsl:call-template name="bars-filled" /></xsl:if>
    <xsl:if test="not($screens)"><xsl:call-template name="shown-again" /></xsl:if>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <xsl:variable name="its-color"><xsl:if test="$faint">faded(</xsl:if><xsl:choose><xsl:when test="$colored">thing.color</xsl:when><xsl:otherwise>sf::Color::White</xsl:otherwise></xsl:choose><xsl:if test="$faint">, thing)</xsl:if></xsl:variable>
  <!-- shown that many times as big -->
  <xsl:variable name="larger"><xsl:if test="/game/window/scale != 1 and not($drawn-by)"><xsl:value-of select="concat(' * ', /game/window/scale)" /></xsl:if></xsl:variable>
  <xsl:template name="main-file">
    <xsl:variable name="fullscreen" select="$buttons[../fullscreen]" />
    <xsl:variable name="game"><xsl:call-template name="namespace" /></xsl:variable>
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'main.cpp'" /></xsl:call-template>
    <xsl:text>//
// The window: keys in, a frame of the time since the last one, the picture</xsl:text><xsl:if test="$sounds"> and
// the sounds</xsl:if><xsl:text> out.

#include "</xsl:text><xsl:value-of select="$name" /><xsl:text>.h"
</xsl:text>
    <xsl:if test="$drawn-by">#include "canvas.h"&#10;</xsl:if>
    <xsl:if test="$sounds">#include "sounds.h"&#10;</xsl:if>
    <xsl:text>
#include &lt;SFML/Graphics.hpp&gt;
</xsl:text><xsl:if test="$with-drawings">#include &lt;lunasvg.h&gt;&#10;</xsl:if><xsl:text>
#include &lt;...&gt;
</xsl:text>
    <xsl:if test="$has-pads"><xsl:value-of select="concat('&#10;using ', $game, '::Pad;&#10;')" /></xsl:if>
    <xsl:variable name="window-larger"><xsl:if test="window/scale != 1"><xsl:value-of select="concat(' * ', window/scale)" /></xsl:if></xsl:variable>
    <xsl:text>
const char* const title = </xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="$title" /></xsl:call-template><xsl:text>;
const sf::VideoMode ownSize({ static_cast&lt;unsigned&gt;(windowWidth)</xsl:text><xsl:value-of select="$window-larger" /><xsl:text>, static_cast&lt;unsigned&gt;(windowHeight)</xsl:text><xsl:value-of select="$window-larger" /><xsl:text> });
</xsl:text>
    <xsl:if test="$keeping"><xsl:value-of select="concat('const char* const keptFile = &quot;', $name, '-kept.txt&quot;;&#10;')" /></xsl:if>
    <xsl:text>
sf::View fitted(sf::Vector2u window);
void prepare(sf::RenderWindow&amp; window);
</xsl:text>
    <xsl:apply-templates select="$words" mode="window-prototype"><xsl:sort select="name()" /></xsl:apply-templates>
    <xsl:call-template name="sheet-prototype" />
    <xsl:call-template name="drawing-prototype" />
    <xsl:call-template name="outline-prototypes" />
    <xsl:text>void draw(</xsl:text><xsl:value-of select="$canvas-given" /><xsl:text>, const Thing&amp; thing);&#10;</xsl:text>
    <xsl:call-template name="darkness-prototype" />
    <xsl:call-template name="bar-prototype" />
    <xsl:call-template name="particles-prototype" />
    <xsl:call-template name="views-prototype" />
    <xsl:call-template name="pad-prototypes" />
    <xsl:choose>
      <xsl:when test="$beside">
        <xsl:text>
int main(int, char* argv[])
{
	// its files are beside the program
	if (const std::filesystem::path folder = std::filesystem::path(argv[0]).parent_path(); !folder.empty()) { std::filesystem::current_path(folder); }

</xsl:text>
      </xsl:when>
      <xsl:otherwise>&#10;int main()&#10;{&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>	sf::RenderWindow window(ownSize, title);
	prepare(window);
</xsl:text>
    <xsl:if test="$fullscreen">&#9;bool fullscreen = false;&#10;</xsl:if>
    <xsl:value-of select="concat('&#10;&#9;', $game, '::Game game;&#10;')" />
    <xsl:if test="$keeping">&#9;if (std::ifstream kept(keptFile); kept) { game.recall(kept); }&#10;</xsl:if>
    <xsl:if test="$sounds">&#9;Speaker speaker;&#10;</xsl:if>
    <xsl:if test="$drawn-by">&#9;Canvas canvas;&#10;</xsl:if>
    <xsl:if test="$drawn-by and $entries">&#9;const Thing entered; // what the cursor and the keyboard are drawn as&#10;</xsl:if>
    <xsl:if test="$has-pads">&#9;std::array&lt;std::set&lt;Pad&gt;, 2&gt; pads;&#10;</xsl:if>
    <xsl:text>	sf::Clock clock;
	while (window.isOpen())
	{
		while (const std::optional event = window.pollEvent())
		{
			if (event->is&lt;sf::Event::Closed>()) { window.close(); }
			if (const auto* resized = event->getIf&lt;sf::Event::Resized>()) { window.setView(fitted(resized->size)); }
</xsl:text>
    <xsl:if test="$mouse">&#9;&#9;&#9;if (const auto* moved = event->getIf&lt;sf::Event::MouseMoved>()) { game.mouse(window.mapPixelToCoords(moved->position)); }&#10;</xsl:if>
    <xsl:if test="$entries"><xsl:text>			if (const auto* typed = event->getIf&lt;sf::Event::TextEntered>(); typed &amp;&amp; typed->unicode &lt; 128) { game.type(static_cast&lt;char&gt;(typed->unicode)); }
			if (const auto* click = event->getIf&lt;sf::Event::MouseButtonPressed>(); click &amp;&amp; game.clickKey(window.mapPixelToCoords(click->position), click->button == sf::Mouse::Button::Left)) { continue; }
</xsl:text></xsl:if>
    <xsl:call-template name="talk-events" />
    <xsl:call-template name="menu-events" />
    <xsl:if test="$clicks">&#9;&#9;&#9;if (const auto* click = event->getIf&lt;sf::Event::MouseButtonPressed>()) { game.click(click->button, true); }&#10;&#9;&#9;&#9;if (const auto* click = event->getIf&lt;sf::Event::MouseButtonReleased>()) { game.click(click->button, false); }&#10;</xsl:if>
    <xsl:text>			if (const auto* key = event->getIf&lt;sf::Event::KeyReleased>()) { game.key(key->code, false); }
			if (const auto* key = event->getIf&lt;sf::Event::KeyPressed>())
			{
</xsl:text>
    <xsl:choose>
      <xsl:when test="$fullscreen">
        <xsl:text>				game.key(key->code, true);
				if (</xsl:text><xsl:call-template name="fullscreen-keys" /><xsl:text>)
				{
					fullscreen = !fullscreen;
					reopen(window, fullscreen);
				}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>&#9;&#9;&#9;&#9;game.key(key->code, true);&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>			}
		}
</xsl:text>
    <xsl:if test="$has-pads">
      <xsl:text>		for (unsigned pad = 0; pad &lt; pads.size(); ++pad)
		{
			const std::set&lt;Pad&gt; down = padButtons(pad);
			const int number = static_cast&lt;int&gt;(pad) + 1;
			for (const Pad button : down)
			{
				if (!pads[pad].contains(button)) { game.pad(number, button, true); }
			}
			for (const Pad button : pads[pad])
			{
				if (!down.contains(button)) { game.pad(number, button, false); }
			}
			pads[pad] = down;
		}
</xsl:text>
    </xsl:if>
    <xsl:if test="$sticks">
      <xsl:text>		for (unsigned pad = 0; pad &lt; 2; ++pad)
		{
			if (sf::Joystick::isConnected(pad)) { game.padStick(static_cast&lt;int&gt;(pad) + 1, stickOver(pad)); }
		}
</xsl:text>
    </xsl:if>
    <xsl:text>
		// after a hitch, an eighth of a second at most
		game.frame(std::min(clock.restart().asSeconds(), 0.125f));
</xsl:text>
    <xsl:if test="$sounds">&#9;&#9;speaker.play(game.heard);&#10;&#9;&#9;game.heard.clear();&#10;</xsl:if>
    <xsl:if test="$loops">&#9;&#9;speaker.goRound(game.goingRound());&#10;</xsl:if>
    <xsl:if test="$part-way">&#9;&#9;const auto places = game.goPartWay();&#10;</xsl:if>
    <xsl:value-of select="concat('&#10;&#9;&#9;', $canvas, substring('.begin(', 1, 7 * boolean($drawn-by)), substring('.clear(', 1, 7 * not($drawn-by)))" />
    <xsl:for-each select="window/background">
      <xsl:if test="normalize-space(.) != 'white' and normalize-space(.) != 'black'"><xsl:value-of select="concat($game, '::')" /></xsl:if>
      <xsl:apply-templates select="." mode="color" />
    </xsl:for-each>
    <xsl:text>);
</xsl:text><xsl:if test="$outlines">&#9;&#9;const Walls walls = wallsAmong(game.things<xsl:if test="$screens">()</xsl:if>);&#10;</xsl:if><xsl:choose><xsl:when test="$viewed"><xsl:text>		std::vector&lt;Thing*&gt; shown = game.things</xsl:text><xsl:if test="$screens">()</xsl:if><xsl:text>;
		std::erase_if(shown, [](const Thing* thing) { return !(thing->visible</xsl:text><xsl:if test="$secret"> &amp;&amp; !thing->hidden</xsl:if><xsl:if test="$blanks"> &amp;&amp; !thing->blank</xsl:if><xsl:if test="$darks"> &amp;&amp; thing->lit</xsl:if><xsl:text>); });
		drawSeen(window, shown, game.seen);
</xsl:text></xsl:when><xsl:when test="$darknesses"><xsl:call-template name="draw-layers"><xsl:with-param name="each"><xsl:if test="$glowing">&#9;&#9;&#9;&#9;&#9;if (thing->visible<xsl:if test="$darks"> &amp;&amp; thing->lit</xsl:if> &amp;&amp; thing->glow) { drawSight(window, *thing, game.things<xsl:if test="$screens">()</xsl:if>); }&#10;</xsl:if><xsl:text>					if (thing->visible</xsl:text><xsl:if test="$secret"> &amp;&amp; !thing->hidden</xsl:if><xsl:if test="$blanks"> &amp;&amp; !thing->blank</xsl:if><xsl:if test="$darks"> &amp;&amp; thing->lit</xsl:if><xsl:text>) { </xsl:text><xsl:if test="$outlines">thing->outline ? drawWall(window, *thing, walls) : </xsl:if><xsl:text>draw(window, *thing); }
</xsl:text></xsl:with-param></xsl:call-template></xsl:when><xsl:otherwise><xsl:call-template name="draw-beside"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template><xsl:text>		for (const Thing* thing : game.things</xsl:text><xsl:if test="$screens">()</xsl:if><xsl:text>)
		{
</xsl:text><xsl:if test="$drawn-by">&#9;&#9;&#9;canvas.next(*thing);&#10;</xsl:if><xsl:call-template name="particles-beside"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /><xsl:with-param name="under" select="'true'" /></xsl:call-template><xsl:if test="$glowing">&#9;&#9;&#9;if (thing->visible<xsl:if test="$darks"> &amp;&amp; thing->lit</xsl:if> &amp;&amp; thing->glow) { drawSight(<xsl:value-of select="$canvas" />, *thing, game.things<xsl:if test="$screens">()</xsl:if>); }&#10;</xsl:if><xsl:text>			if (thing->visible</xsl:text><xsl:if test="$secret"> &amp;&amp; !thing->hidden</xsl:if><xsl:if test="$blanks"> &amp;&amp; !thing->blank</xsl:if><xsl:if test="$darks"> &amp;&amp; thing->lit</xsl:if><xsl:text>) { </xsl:text><xsl:if test="$outlines"><xsl:value-of select="concat('thing->outline ? drawWall(', $canvas, ', *thing, walls) : ')" /></xsl:if><xsl:value-of select="concat('draw(', $canvas, ', *thing);')" /><xsl:text> }
</xsl:text><xsl:call-template name="particles-beside"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /><xsl:with-param name="under" select="'false'" /></xsl:call-template><xsl:text>		}
</xsl:text><xsl:call-template name="draw-strays"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template></xsl:otherwise></xsl:choose><xsl:if test="$entries"><xsl:text>&#9;&#9;if (game.isEntering())&#10;&#9;&#9;{&#10;</xsl:text><xsl:if test="$drawn-by">&#9;&#9;&#9;canvas.next(entered);&#10;</xsl:if><xsl:text>			for (Thing part : game.entering.drawn())
			{
				if (!part.text.empty()) { part.position += sf::Text(font(</xsl:text><xsl:if test="$fonts[2]">part.font</xsl:if><xsl:text>), part.text, part.textSize).getLocalBounds().position; }
				draw(</xsl:text><xsl:value-of select="$canvas" /><xsl:text>, part);
			}
&#9;&#9;}&#10;</xsl:text></xsl:if><xsl:if test="$drawn-by">&#9;&#9;canvas.show(window<xsl:if test="$most-on-line">, game.mostOnLine()</xsl:if>);&#10;</xsl:if><xsl:if test="$part-way">&#9;&#9;for (const auto&amp; [thing, place] : places) { thing->position = place; }&#10;</xsl:if><xsl:text>		window.display();
	}
</xsl:text>
    <xsl:if test="$keeping">&#10;&#9;std::ofstream kept(keptFile);&#10;&#9;game.keep(kept);&#10;</xsl:if>
    <xsl:text>}

// The game's own pixels as large as fit in the window, its proportions kept and
// the rest left as bars.
sf::View fitted(sf::Vector2u window)
{
	const sf::Vector2f across(window);
	const float scale = std::min(across.x / windowWidth, across.y / windowHeight);
	const sf::Vector2f part{ windowWidth * scale / across.x, windowHeight * scale / across.y };
	sf::View view(sf::FloatRect({ 0, 0 }, { windowWidth, windowHeight }));
	view.setViewport(sf::FloatRect({ (1 - part.x) / 2, (1 - part.y) / 2 }, part));
	return view;
}

void prepare(sf::RenderWindow&amp; window)
{
	window.setView(fitted(window.getSize()));
	window.setFramerateLimit(</xsl:text><xsl:value-of select="sum(window/framerate) + 60 * not(window/framerate)" /><xsl:text>);
	window.setKeyRepeatEnabled(false);
}
</xsl:text>
    <xsl:apply-templates select="$words" mode="window"><xsl:sort select="name()" /></xsl:apply-templates>
    <xsl:call-template name="sheet-window" />
    <xsl:call-template name="drawing-window" />
    <xsl:call-template name="outline-window" />
    <xsl:text>
void draw(</xsl:text><xsl:value-of select="$canvas-given" /><xsl:text>, const Thing&amp; thing)
{
</xsl:text>
    <xsl:if test="$blinking">&#9;if (blinkedOut(thing)) { return; }&#10;</xsl:if>
    <xsl:if test="$menus-turned or $menu-pointers">&#9;if (thing.aside) { return; }&#10;</xsl:if>
    <xsl:call-template name="draw-lying" />
    <xsl:call-template name="draw-bar" />
    <xsl:if test="$flying or $arcs">&#9;const sf::Vector2f position = thing.position - sf::Vector2f{ 0, thing.altitude };&#10;</xsl:if>
    <xsl:call-template name="draw-page" />
    <xsl:if test="//text">
      <xsl:text>	if (!thing.text.empty())
	{
		sf::Text words(font(</xsl:text><xsl:if test="$fonts[2]">thing.font</xsl:if><xsl:text>), thing.text, thing.textSize</xsl:text><xsl:value-of select="$larger" /><xsl:text>);
		words.setFillColor(</xsl:text><xsl:value-of select="$its-color" /><xsl:text>);
</xsl:text>
      <xsl:if test="$larger != ''"><xsl:value-of select="concat('&#9;&#9;words.setScale({ 1.0f /', substring-after($larger, '*'), ', 1.0f /', substring-after($larger, '*'), ' }); // as sharp as the window is&#10;')" /></xsl:if>
      <xsl:text>		words.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text> - words.getLocalBounds().position</xsl:text><xsl:if test="$larger != ''"><xsl:value-of select="concat(' /', substring-after($larger, '*'), '.0f')" /></xsl:if><xsl:text>);
		</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(words);
		return;
	}
</xsl:text>
    </xsl:if>
    <xsl:call-template name="draw-patches" />
    <xsl:call-template name="draw-lines" />
    <xsl:call-template name="draw-ties" />
    <xsl:if test="$painted and $shown-pictures">
      <xsl:text>	if (thing.picture)
	{
		sf::Sprite sprite(painted(*thing.picture</xsl:text><xsl:if test="$palettes">, thing.wears</xsl:if><xsl:text>));
</xsl:text>
      <xsl:choose>
        <xsl:when test="$headings">
          <xsl:text>		sprite.setOrigin(sprite.getLocalBounds().size / 2.0f);
		sprite.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text> + thing.size / 2.0f);
		sprite.setRotation(sf::degrees(std::round(</xsl:text><xsl:call-template name="seen-turned"><xsl:with-param name="heading" select="'thing.heading'" /></xsl:call-template><xsl:text>)));
</xsl:text>
          <xsl:if test="$mirrors">&#9;&#9;const bool turned = thing.mirror == thing.toward; // the other way round while it goes the way its mirror is for&#10;</xsl:if>
        </xsl:when>
        <xsl:when test="$mirrors">
          <xsl:text>		// the other way round while it goes the way its mirror is for
		const bool turned = thing.mirror == thing.toward;
		sprite.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text> + sf::Vector2f{ turned ? thing.size.x : 0, 0 });
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;sprite.setPosition(', $drawn-at, ');&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$faint">&#9;&#9;sprite.setColor(faded(sf::Color::White, thing));&#10;</xsl:if>
      <xsl:if test="$in-rows"><xsl:text>		sprite.setScale({ </xsl:text><xsl:if test="$mirrors">turned ? -thing.picture->scale : </xsl:if><xsl:text>thing.picture->scale, thing.picture->scale });
</xsl:text></xsl:if>
      <xsl:text>		</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(sprite);
		return;
	}
</xsl:text>
    </xsl:if>
    <xsl:call-template name="draw-sheets" />
    <xsl:if test="$rounds">
      <xsl:text>	if (thing.round)
	{
		sf::CircleShape circle(thing.size.x / 2);
		circle.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text>);
</xsl:text>
      <xsl:if test="$colored or $faint"><xsl:value-of select="concat('&#9;&#9;circle.setFillColor(', $its-color, ');&#10;')" /></xsl:if>
      <xsl:text>		</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(circle);
		return;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$lines">
      <xsl:text>	if (thing.thickness > 0)
	{
		sf::RectangleShape line({ std::hypot(thing.size.x, thing.size.y), thing.thickness });
		line.setOrigin({ 0, thing.thickness / 2 });
		line.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text>);
		line.setRotation(sf::radians(std::atan2(thing.size.y, thing.size.x)));
</xsl:text>
      <xsl:if test="$colored or $faint"><xsl:value-of select="concat('&#9;&#9;line.setFillColor(', $its-color, ');&#10;')" /></xsl:if>
      <xsl:text>		</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(line);
		return;
	}
</xsl:text>
    </xsl:if>
    <xsl:text>	sf::RectangleShape shape(thing.size);
	shape.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text>);
</xsl:text>
    <xsl:if test="$colored or $faint"><xsl:value-of select="concat('&#9;shape.setFillColor(', $its-color, ');&#10;')" /></xsl:if>
    <xsl:text>	</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(shape);
}
</xsl:text>
    <xsl:call-template name="darkness-window" />
    <xsl:call-template name="bar-window" />
    <xsl:call-template name="particles-window" />
    <xsl:call-template name="pages-window" />
    <xsl:call-template name="image-of" />
    <xsl:call-template name="views-window" />
    <xsl:call-template name="pad-window" />
  </xsl:template>

  <!-- files beside the program: a font, what is kept -->
  <xsl:variable name="beside" select="//text | $keeping | $picture-files | $recordings" />

  <xsl:template name="namespace">
    <xsl:if test="contains($digits, substring($name, 1, 1))">n</xsl:if>
    <xsl:call-template name="free-name"><xsl:with-param name="name" select="translate($name, '-. ', '___')" /></xsl:call-template>
  </xsl:template>

  <!-- where the frame leaves everything, or the game puts it at first -->
  <xsl:template name="rest">
    <xsl:param name="list" />
    <xsl:value-of select="concat('&#9;&#9;for (Thing* thing : ', $list, ') { thing->was = ', substring('thing->touchable ? thing->position : nowhere', 1, 200 * boolean(//touchable)), substring('thing->position', 1, 200 * not(//touchable)), ';', substring(' thing->showed = thing->picture;', 1, 32 * boolean($reshaped)), ' }&#10;')" />
  </xsl:template>
</xsl:stylesheet>
