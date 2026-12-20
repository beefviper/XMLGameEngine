<?xml version="1.0" encoding="UTF-8"?>
<!-- chases.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 7, 2026 -->

<!-- A chase (Crumbs' kitchen) written out; kinds.xsl says what is one. Its
     map is its rows, kept as they are: the walls drawn from them, the food
     a list of each kind made from them, slow ground and the places of its
     pieces looked up in them. The walker and the hunters each keep the way
     they go and the tile they last chose at; in the middle of a tile the
     walker takes the way its keys asked if it is open, and a hunter the
     way whose next tile is nearest its target, never back, or one at
     random while scared. What a hunter makes for follows from its look and
     the mode: its corner, its own chase, or home. The mode switches as
     each wave of the schedule runs out. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:variable name="chase-map" select="$chase-maps[1]" />
  <xsl:variable name="chase-hero" select="$chase-heroes[1]" />
  <xsl:variable name="chase-pack" select="$chase-hunters[1]" />
  <!-- the map's lists: each group of it with a letter that is not a wall, slow ground or a hunter -->
  <xsl:variable name="chase-walls" select="$chase-map//group[@char][(ancestor-or-self::group/@class) = $chase-hero/maze/wall/@class]" />
  <xsl:variable name="chase-slows" select="$chase-map/group[@char][@class = $chase-pack/maze/slow/@class]" />
  <xsl:variable name="chase-food" select="$chase-map/group[not(@char)][count(. | $chase-pack) != count($chase-pack)][not(@class = $chase-hero/maze/wall/@class)]/group[@char]" />
  <xsl:variable name="chase-marks" select="$chase-map/object[not(maze)][count(sprite) = 1][hidden]" />
  <xsl:variable name="chase-pieces" select="$chase-map/object[not(maze)][count(sprite) &gt; 1]" />

  <!-- names: maze, mazeRows, mouse, Mouse, cats, cat, Cat, Mode -->
  <xsl:template name="chase-rows-name">
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-map" /></xsl:call-template>
    <xsl:text>Rows</xsl:text>
  </xsl:template>
  <xsl:template name="chase-hero-type">
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$chase-hero/@name" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="chase-pack-type">
    <xsl:call-template name="record-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="chase-pack-one">
    <xsl:call-template name="camel"><xsl:with-param name="name"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$chase-pack/@class" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>
  <xsl:template name="chase-mode-type">
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$chase-mode/@name" /></xsl:call-template>
  </xsl:template>
  <!-- Cat::Look::Scared, Cat::Name::Smoke -->
  <xsl:template name="chase-pack-word">
    <xsl:param name="enum" />
    <xsl:param name="name" />
    <xsl:call-template name="chase-pack-type" />
    <xsl:value-of select="concat('::', $enum, '::')" />
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$name" /></xsl:call-template>
  </xsl:template>
  <!-- { -1, 0 } for left -->
  <xsl:template name="chase-way">
    <xsl:param name="direction" />
    <xsl:choose>
      <xsl:when test="$direction = 'up'">{ 0, -1 }</xsl:when>
      <xsl:when test="$direction = 'down'">{ 0, 1 }</xsl:when>
      <xsl:when test="$direction = 'left'">{ -1, 0 }</xsl:when>
      <xsl:otherwise>{ 1, 0 }</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- a piece that starts between two tiles: half a tile on, as placeOf's offset -->
  <xsl:template name="chase-between">
    <xsl:param name="piece" select="." />
    <xsl:if test="$piece/@between = 'right'">, { 0.5f, 0.0f }</xsl:if>
    <xsl:if test="$piece/@between = 'down'">, { 0.0f, 0.5f }</xsl:if>
  </xsl:template>
  <!-- the size of a piece by its first look, or its largest -->
  <xsl:template name="chase-size">
    <xsl:param name="piece" />
    <xsl:variable name="sprite" select="($piece/sprite[*] | $piece/../sprite[*])[1]" />
    <xsl:choose>
      <xsl:when test="$sprite/bitmap"><xsl:call-template name="picture-size"><xsl:with-param name="named" select="$sprite/bitmap/@from" /></xsl:call-template></xsl:when>
      <xsl:otherwise>
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$sprite/rectangle/width" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$sprite/rectangle/height" /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- In the header: the rows, the paths out, the walkers' records, the mode. -->
  <xsl:template name="chase-constants">
    <xsl:if test="$chase-map">
      <xsl:variable name="rows"><xsl:call-template name="chase-rows-name" /></xsl:variable>
      <xsl:text>&#10;&#9;// The </xsl:text>
      <xsl:value-of select="$chase-map/@name" />
      <xsl:text>, a row a line, a letter a tile:</xsl:text>
      <xsl:for-each select="$chase-map//group[@char] | $chase-map/object[@char]">
        <xsl:value-of select="concat(' ', @char, ' ', @name)" />
        <xsl:if test="position() &lt; last()">,</xsl:if>
      </xsl:for-each>
      <xsl:text>.&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;inline const std::vector&lt;std::string&gt; ', $rows, '{&#10;')" />
      <xsl:for-each select="$chase-map/row">
        <xsl:value-of select="concat('&#9;&#9;&quot;', ., '&quot;,&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
      <xsl:text>&#9;constexpr float mazeLeft = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="$chase-map/position/x" /></xsl:call-template>
      <xsl:text>;&#10;&#9;constexpr float mazeTop = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="$chase-map/position/y" /></xsl:call-template>
      <xsl:text>;&#10;&#9;constexpr float tileSize = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="$chase-map/tile/width" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
      <!-- the corners -->
      <xsl:for-each select="$chase-corners/member">
        <xsl:value-of select="concat('&#9;inline const sf::Vector2f ', @name, '{ ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
        <xsl:value-of select="concat(' }; // a corner the ', $chase-pack/@name, ' make for&#10;')" />
      </xsl:for-each>
      <!-- the paths out -->
      <xsl:text>
	// A way out of the basket: how fast, then its legs, each so far across
	// and down, after going home to where it starts.
	struct Path
	{
		float speed;
		std::vector&lt;sf::Vector2f&gt; legs;
	};
</xsl:text>
      <xsl:for-each select="$chase-paths">
        <xsl:text>&#9;inline const Path </xsl:text>
        <xsl:call-template name="path-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="speed" /></xsl:call-template>
        <xsl:text>, {</xsl:text>
        <xsl:for-each select="step">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:text> { </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="x" /></xsl:call-template>
          <xsl:text>, </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="y" /></xsl:call-template>
          <xsl:text> }</xsl:text>
        </xsl:for-each>
        <xsl:text> } };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:variable name="hero-type"><xsl:call-template name="chase-hero-type" /></xsl:variable>
      <xsl:variable name="pack-type"><xsl:call-template name="chase-pack-type" /></xsl:variable>
      <xsl:text>
	// One that walks the maze: the way it goes (a step across or down; none
	// standing still), the way it faces, and the tile where it last chose.
	struct Walker : Thing
	{
		sf::Vector2i going;
		sf::Vector2i facing;
		sf::Vector2i chosenAt{ -1, -1 };
	};
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;struct ', $hero-type, ' : Walker&#10;&#9;{&#10;')" />
      <xsl:text>		sf::Vector2i wish; // the way its keys asked for
		float speed{ 0 };
		bool inPlay{ true };
	};
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// One of the ', $chase-pack/@name, ': which, its mood, and its way out while it takes it.&#10;')" />
      <xsl:value-of select="concat('&#9;struct ', $pack-type, ' : Walker&#10;&#9;{&#10;&#9;&#9;enum class Name { ')" />
      <xsl:for-each select="$chase-pack/group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;enum class Look { </xsl:text>
      <xsl:for-each select="$chase-pack/sprite">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };

		Name name{ Name::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="$chase-pack/group[1]/@name" /></xsl:call-template>
      <xsl:text> };
		Look look{ Look::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="$chase-pack/sprite[1]/@name" /></xsl:call-template>
      <xsl:text> };
		float lookTime{ 0 }; // how long it has shown its look
		sf::Vector2f start; // where it starts: home, on its way out
		const Path* path{ nullptr }; // its way out, while it takes it
		std::size_t leg{ 0 }; // the leg it is on, home before the first
		bool legStarted{ false };
		sf::Vector2f legLeft; // how far it has still to go on that leg
		float untilOut{ -1 }; // until its own timer lets it out, if it has one
	};
</xsl:text>
      <xsl:for-each select="$chase-pieces">
        <xsl:value-of select="concat('&#10;&#9;struct ', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2), ' : Thing&#10;&#9;{&#10;&#9;&#9;enum class Look { ')" />
        <xsl:for-each select="sprite">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text> };&#10;&#10;&#9;&#9;Look look{ Look::</xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="sprite[1]/@name" /></xsl:call-template>
        <xsl:text> };&#10;&#9;&#9;float shown{ 0 }; // how long it has shown that look&#10;&#9;};&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#10;&#9;enum class </xsl:text>
      <xsl:call-template name="chase-mode-type" />
      <xsl:text> { </xsl:text>
      <xsl:for-each select="$chase-mode/sprite">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- The class's own. -->
  <xsl:template name="chase-members">
    <xsl:if test="$chase-map">
      <xsl:variable name="mode-type"><xsl:call-template name="chase-mode-type" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', translate(substring($chase-hero/@name, 1, 1), $lower, $upper), substring($chase-hero/@name, 2), ' ', $chase-hero/@name, ';&#10;')" />
      <xsl:text>&#9;&#9;std::vector&lt;</xsl:text>
      <xsl:call-template name="chase-pack-type" />
      <xsl:text>&gt; </xsl:text>
      <xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
      <xsl:for-each select="$chase-food">
        <xsl:text>&#9;&#9;std::vector&lt;Thing&gt; </xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$chase-marks">
        <xsl:text>&#9;&#9;Thing </xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$chase-pieces">
        <xsl:value-of select="concat('&#9;&#9;', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2), ' ')" />
        <xsl:call-template name="object-name" />
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$chase-food[animation]">
        <xsl:text>&#9;&#9;float </xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>Time{ 0 }; // for its pictures in turn&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;float ', $chase-hero/@name, 'Time{ 0 }; // for its pictures in turn&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $mode-type, ' ', $chase-mode/@name, '{ ', $mode-type, '::')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="$chase-mode/sprite[1]/@name" /></xsl:call-template>
      <xsl:value-of select="concat(' };&#10;&#9;&#9;float ', $chase-mode/@name, 'Time{ 0 }; // how long it has been so&#10;')" />
      <xsl:text>&#9;&#9;std::vector&lt;float&gt; schedule; // how long each wave to come lasts, the next first&#10;</xsl:text>
      <xsl:for-each select="$chase-nudges">
        <xsl:value-of select="concat('&#9;&#9;float until', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2), '{ 0 };&#10;')" />
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <xsl:template name="chase-private">
    <xsl:if test="$chase-map">
      <xsl:variable name="hero-type"><xsl:call-template name="chase-hero-type" /></xsl:variable>
      <xsl:variable name="pack-type"><xsl:call-template name="chase-pack-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
      <part>
        <xsl:text>		using Chooser = std::function&lt;std::optional&lt;sf::Vector2i&gt;(sf::Vector2i at, bool moving)&gt;;
		void walk(Walker&amp; walker, float speed, float elapsed, const Chooser&amp; choose);
		bool open(sf::Vector2i at, sf::Vector2i way, sf::Vector2i going, bool moving, bool doors) const;
		char letterAt(sf::Vector2i cell) const;
		sf::Vector2i tileOf(sf::Vector2f point) const;
		sf::Vector2f placeOf(char letter, sf::Vector2f size, sf::Vector2f offset = {}) const;
</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;std::optional&lt;sf::Vector2i&gt; wayOf(', $pack-type, '&amp; ', $one, ', sf::Vector2i at, bool moving);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;std::optional&lt;sf::Vector2f&gt; targetOf(const ', $pack-type, '&amp; ', $one, ') const;&#10;')" />
        <xsl:if test="$chase-pack/timers/timer[hunt/search]"><xsl:text>&#9;&#9;std::vector&lt;int&gt; stepsTo(sf::Vector2i to, bool doors) const;&#10;</xsl:text></xsl:if>
        <xsl:value-of select="concat('&#9;&#9;float speedOf(const ', $pack-type, '&amp; ', $one, ') const;&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;void letOut(', $pack-type, '&amp; ', $one, ');&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;void takePath(', $pack-type, '&amp; ', $one, ', float elapsed);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;void turnRound(', $pack-type, '&amp; ', $one, ');&#10;')" />
        <xsl:text>&#9;&#9;void go(sf::Vector2i way, float speed);&#10;</xsl:text>
        <xsl:text>		void scare();
		void switchMode();
</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;void start', translate(substring($chase-hero/@name, 1, 1), $lower, $upper), substring($chase-hero/@name, 2), '();&#10;')" />
        <xsl:text>&#9;&#9;void start</xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template></xsl:with-param></xsl:call-template>
        <xsl:text>();&#10;</xsl:text>
        <xsl:for-each select="$chase-map/group[group/@char = $chase-food/@char]">
          <xsl:text>&#9;&#9;void start</xsl:text>
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>();&#10;</xsl:text>
        </xsl:for-each>
        <xsl:value-of select="concat('&#9;&#9;void start', translate(substring($chase-mode/@name, 1, 1), $lower, $upper), substring($chase-mode/@name, 2), '();&#10;')" />
      </part>
    </xsl:if>
  </xsl:template>

  <!-- in newGame: everything in its place, the schedule full -->
  <xsl:template name="chase-starts">
    <xsl:if test="$chase-map">
      <xsl:value-of select="concat('&#9;&#9;start', translate(substring($chase-hero/@name, 1, 1), $lower, $upper), substring($chase-hero/@name, 2), '();&#10;')" />
      <xsl:text>&#9;&#9;start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template></xsl:with-param></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
      <xsl:for-each select="$chase-map/group[group/@char = $chase-food/@char]">
        <xsl:text>&#9;&#9;start</xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>();&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$chase-marks">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $named, ' = { placeOf(', $quote, @char, $quote, ', ', $size)" />
        <xsl:call-template name="chase-between" />
        <xsl:value-of select="concat('), {}, ', $size, ' };&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$chase-pieces">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="sprite[*][1]/.." /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $named, ' = {};&#10;&#9;&#9;', $named, '.size = ', $size, ';&#10;&#9;&#9;', $named, '.position = placeOf(', $quote, @char, $quote, ', ', $named, '.size')" />
        <xsl:call-template name="chase-between" />
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;start', translate(substring($chase-mode/@name, 1, 1), $lower, $upper), substring($chase-mode/@name, 2), '();&#10;')" />
      <xsl:text>&#9;&#9;schedule = {</xsl:text>
      <xsl:for-each select="$chase-waves">
        <xsl:variable name="waves" select="." />
        <xsl:call-template name="chase-wave-list">
          <xsl:with-param name="waves" select="$waves" />
          <xsl:with-param name="at" select="1" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
      <xsl:for-each select="$chase-nudges">
        <xsl:value-of select="concat('&#9;&#9;until', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2), ' = ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="timers/timer/every" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>
  <!-- 7, 20, 7, ...: each column's seconds, its own or the waves' -->
  <xsl:template name="chase-wave-list">
    <xsl:param name="waves" />
    <xsl:param name="at" />
    <xsl:if test="$at &lt;= number($waves/columns)">
      <xsl:if test="$at &gt; 1">,</xsl:if>
      <xsl:text> </xsl:text>
      <xsl:variable name="own" select="$waves/column[number = $at]/variables/variable" />
      <xsl:choose>
        <xsl:when test="$own"><xsl:value-of select="normalize-space($own)" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="normalize-space($waves/variables/variable)" /></xsl:otherwise>
      </xsl:choose>
      <xsl:call-template name="chase-wave-list">
        <xsl:with-param name="waves" select="$waves" />
        <xsl:with-param name="at" select="$at + 1" />
      </xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- what a hunter does: an action of its own, or the pack's -->
  <xsl:template name="chase-pack-do">
    <xsl:param name="commands" />
    <xsl:param name="one" />
    <xsl:param name="indent" />
    <xsl:variable name="pack-type"><xsl:call-template name="chase-pack-type" /></xsl:variable>
    <xsl:for-each select="$commands">
      <xsl:value-of select="$indent" />
      <xsl:choose>
        <xsl:when test="self::become[not(@object)]">
          <xsl:value-of select="concat($one, '.look = ', $pack-type, '::Look::')" />
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
          <xsl:value-of select="concat(';&#10;', $indent, $one, '.lookTime = 0;')" />
        </xsl:when>
        <xsl:when test="self::trigger[@action = 'out']"><xsl:value-of select="concat('letOut(', $one, ');')" /></xsl:when>
        <xsl:when test="self::trigger[@object = $chase-hero/@name]">
          <xsl:value-of select="concat($chase-hero/@name, '.inPlay = false;')" />
        </xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="do" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="chase-functions">
    <xsl:if test="$chase-map">
      <xsl:variable name="rows"><xsl:call-template name="chase-rows-name" /></xsl:variable>
      <xsl:variable name="hero" select="$chase-hero/@name" />
      <xsl:variable name="Hero" select="concat(translate(substring($hero, 1, 1), $lower, $upper), substring($hero, 2))" />
      <xsl:variable name="hero-type"><xsl:call-template name="chase-hero-type" /></xsl:variable>
      <xsl:variable name="pack-type"><xsl:call-template name="chase-pack-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
      <xsl:variable name="pack"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template></xsl:variable>
      <xsl:variable name="Pack"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$pack" /></xsl:call-template></xsl:variable>
      <xsl:variable name="mode" select="$chase-mode/@name" />
      <xsl:variable name="mode-type"><xsl:call-template name="chase-mode-type" /></xsl:variable>
      <xsl:variable name="hero-size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="$chase-hero" /></xsl:call-template></xsl:variable>
      <xsl:variable name="pack-size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="$chase-pack" /></xsl:call-template></xsl:variable>
      <xsl:variable name="door-looks" select="$chase-pack/maze/wall[@sprite]/@sprite" />
      <!-- the lists, the walker, the pack -->
      <xsl:for-each select="$chase-map/group[group/@char = $chase-food/@char]">
        <xsl:variable name="group" select="." />
        <xsl:text>&#10;&#9;// The </xsl:text>
        <xsl:value-of select="@name" />
        <xsl:text>, each in the middle of its tile.&#10;&#9;void </xsl:text>
        <xsl:value-of select="concat($class, '::start')" />
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>()&#10;&#9;{&#10;</xsl:text>
        <xsl:for-each select="group[@char = $chase-food/@char]">
          <xsl:text>&#9;&#9;</xsl:text>
          <xsl:call-template name="object-name" />
          <xsl:text>.clear();&#10;</xsl:text>
        </xsl:for-each>
        <xsl:value-of select="concat('&#9;&#9;for (std::size_t row = 0; row &lt; ', $rows, '.size(); ++row)&#10;&#9;&#9;{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;for (std::size_t column = 0; column &lt; ', $rows, '[row].size(); ++column)&#10;&#9;&#9;&#9;{&#10;')" />
        <xsl:text>				const sf::Vector2f middle{ mazeLeft + (static_cast&lt;float&gt;(column) + 0.5f) * tileSize, mazeTop + (static_cast&lt;float&gt;(row) + 0.5f) * tileSize };
</xsl:text>
        <xsl:for-each select="group[@char = $chase-food/@char]">
          <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
          <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $rows, '[row][column] == ', $quote, @char, $quote, ') { ')" />
          <xsl:call-template name="object-name" />
          <xsl:value-of select="concat('.push_back({ middle - sf::Vector2f', $size, ' / 2.0f, {}, ', $size, ' }); }&#10;')" />
        </xsl:for-each>
        <xsl:text>			}
		}
	}
</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#10;&#9;void ', $class, '::start', $Hero, '()&#10;&#9;{&#10;&#9;&#9;', $hero, ' = {};&#10;&#9;&#9;', $hero, '.size = ', $hero-size, ';&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $hero, '.position = placeOf(', $quote, $chase-hero/@char, $quote, ', ', $hero, '.size')" />
      <xsl:call-template name="chase-between"><xsl:with-param name="piece" select="$chase-hero" /></xsl:call-template>
      <xsl:text>);&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;', $hero, '.facing = ')" />
      <xsl:call-template name="chase-way"><xsl:with-param name="direction" select="normalize-space($chase-hero/facing)" /></xsl:call-template>
      <xsl:text>;&#10;&#9;}&#10;</xsl:text>
      <!-- the pack -->
      <xsl:value-of select="concat('&#10;&#9;// The ', $chase-pack/@name, ', each at its letter.&#10;&#9;void ', $class, '::start', $Pack, '()&#10;&#9;{&#10;&#9;&#9;', $pack, '.clear();&#10;')" />
      <xsl:for-each select="$chase-pack/group">
        <xsl:value-of select="concat('&#9;&#9;', $pack-type, ' ', @name, ';&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', @name, '.name = ')" />
        <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Name'" /><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat(';&#10;&#9;&#9;', @name, '.size = ', $pack-size, ';&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', @name, '.position = placeOf(', $quote, @char, $quote, ', ', @name, '.size);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', @name, '.start = ', @name, '.position;&#10;')" />
        <xsl:for-each select="timers/timer[trigger/@action = 'out']">
          <xsl:value-of select="concat('&#9;&#9;', ../../@name, '.untilOut = ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="after" /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:value-of select="concat('&#9;&#9;', $pack, '.push_back(', @name, ');&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
      <!-- the mode -->
      <xsl:value-of select="concat('&#10;&#9;void ', $class, '::start', translate(substring($mode, 1, 1), $lower, $upper), substring($mode, 2), '()&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $mode, ' = ', $mode-type, '::')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="$chase-mode/sprite[1]/@name" /></xsl:call-template>
      <xsl:value-of select="concat(';&#10;&#9;&#9;', $mode, 'Time = 0;&#10;&#9;}&#10;')" />
      <!-- the map -->
      <xsl:value-of select="concat('&#10;&#9;// The letter of a tile of the ', $chase-map/@name, ', a space off it.&#10;')" />
      <xsl:value-of select="concat('&#9;char ', $class, '::letterAt(sf::Vector2i cell) const&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (cell.y &lt; 0 || cell.y &gt;= static_cast&lt;int&gt;(', $rows, '.size())) { return ', $quote, ' ', $quote, '; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const std::string&amp; row = ', $rows, '[static_cast&lt;std::size_t&gt;(cell.y)];&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (cell.x &lt; 0 || cell.x &gt;= static_cast&lt;int&gt;(row.size())) { return ', $quote, ' ', $quote, '; }&#10;')" />
      <xsl:text>		return row[static_cast&lt;std::size_t&gt;(cell.x)];
	}
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;sf::Vector2i ', $class, '::tileOf(sf::Vector2f point) const&#10;&#9;{&#10;')" />
      <xsl:text>		return { static_cast&lt;int&gt;(std::floor((point.x - mazeLeft) / tileSize)), static_cast&lt;int&gt;(std::floor((point.y - mazeTop) / tileSize)) };
	}
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// Where a piece of that size starts: in the middle of the tile of its&#10;&#9;// letter, moved on by `offset` tiles (half a tile for one that starts&#10;&#9;// between two).&#10;&#9;sf::Vector2f ', $class, '::placeOf(char letter, sf::Vector2f size, sf::Vector2f offset) const&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;for (std::size_t row = 0; row &lt; ', $rows, '.size(); ++row)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;const std::size_t column = ', $rows, '[row].find(letter);&#10;')" />
      <xsl:text>			if (column == std::string::npos) { continue; }
</xsl:text>
      <xsl:text>			return { mazeLeft + (static_cast&lt;float&gt;(column) + 0.5f + offset.x) * tileSize - size.x / 2.0f, mazeTop + (static_cast&lt;float&gt;(row) + 0.5f + offset.y) * tileSize - size.y / 2.0f };
		}
		return {};
	}
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// Whether it may go that way from a tile: not back if it is moving,&#10;&#9;// not onto a wall (the flap too, when `doors`), and off the ', $chase-map/@name, '&#10;&#9;// only straight on.&#10;')" />
      <xsl:value-of select="concat('&#9;bool ', $class, '::open(sf::Vector2i at, sf::Vector2i way, sf::Vector2i going, bool moving, bool doors) const&#10;&#9;{&#10;')" />
      <xsl:text>		if (moving &amp;&amp; way == -going) { return false; }
		const char next = letterAt(at + way);
		if (next == ' ' &amp;&amp; (at + way).y &gt;= 0 &amp;&amp; (at + way).y &lt; static_cast&lt;int&gt;(</xsl:text>
      <xsl:value-of select="$rows" />
      <xsl:text>.size()) &amp;&amp; ((at + way).x &lt; 0 || (at + way).x &gt;= static_cast&lt;int&gt;(</xsl:text>
      <xsl:value-of select="$rows" />
      <xsl:text>[0].size()))) { return moving &amp;&amp; way == going; }
		return </xsl:text>
      <xsl:for-each select="$chase-walls[not(@class = $chase-pack/maze/wall[@sprite]/@class)]">
        <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
        <xsl:value-of select="concat('next != ', $quote, @char, $quote)" />
      </xsl:for-each>
      <xsl:for-each select="$chase-walls[@class = $chase-pack/maze/wall[@sprite]/@class]">
        <xsl:value-of select="concat(' &amp;&amp; !(doors &amp;&amp; next == ', $quote, @char, $quote, ')')" />
      </xsl:for-each>
      <xsl:text>;
	}
</xsl:text>
      <!-- walking -->
      <xsl:value-of select="concat('&#10;&#9;// A walker', $quote, 's step: in the middle of its lane; in the middle of a tile it&#10;&#9;// chooses its way, and stops where it may go none. Standing, it sets off&#10;&#9;// from the middle of its tile, or from where it is if that is along the way.&#10;')" />
      <xsl:value-of select="concat('&#9;void ', $class, '::walk(Walker&amp; walker, float speed, float elapsed, const Chooser&amp; choose)&#10;&#9;{&#10;')" />
      <xsl:text>		const sf::Vector2f middle = walker.position + walker.size / 2.0f;
		const sf::Vector2i at = tileOf(middle);
		const sf::Vector2f lane{ mazeLeft + (static_cast&lt;float&gt;(at.x) + 0.5f) * tileSize, mazeTop + (static_cast&lt;float&gt;(at.y) + 0.5f) * tileSize };
		const bool onMaze = letterAt(at) != ' ' || (at.x &gt;= 0 &amp;&amp; at.x &lt; static_cast&lt;int&gt;(</xsl:text>
      <xsl:value-of select="$rows" />
      <xsl:text>[0].size()));
		if (walker.going == sf::Vector2i{})
		{
			if (!onMaze) { return; }
			const auto way = choose(at, false);
			const bool along = way &amp;&amp; (way-&gt;x != 0 ? middle.y == lane.y : middle.x == lane.x);
			if (!along) { walker.position = lane - walker.size / 2.0f; }
			if (!way) { return; }
			walker.going = *way;
			walker.facing = *way;
			walker.chosenAt = along ? sf::Vector2i{ -1, -1 } : at;
		}
		else
		{
			// in the middle of its lane
			if (walker.going.x != 0) { walker.position.y = lane.y - walker.size.y / 2.0f; }
			else { walker.position.x = lane.x - walker.size.x / 2.0f; }
			const float reach = speed * elapsed;
			const sf::Vector2f going(walker.going);
			const float ahead = (lane.x - middle.x) * going.x + (lane.y - middle.y) * going.y;
			if (onMaze &amp;&amp; walker.chosenAt != at &amp;&amp; ahead &gt;= -0.01f &amp;&amp; ahead &lt; reach - 0.01f)
			{
				walker.chosenAt = at;
				const auto way = choose(at, true);
				if (!way)
				{
					walker.position = lane - walker.size / 2.0f;
					walker.going = {};
					walker.velocity = {};
					return;
				}
				// round the corner at the middle: the step below goes on from there along the new way
				walker.position = lane - walker.size / 2.0f - sf::Vector2f(*way) * ahead;
				walker.going = *way;
				walker.facing = *way;
			}
		}
		walker.velocity = sf::Vector2f(walker.going) * speed;
		walker.position += walker.velocity * elapsed;
	}
</xsl:text>
      <!-- the walker's keys -->
      <xsl:value-of select="concat('&#10;&#9;// The ', $hero, $quote, 's keys: that way at the first gap there is; back at once.&#10;')" />
      <xsl:value-of select="concat('&#9;void ', $class, '::go(sf::Vector2i way, float speed)&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $hero, '.wish = way;&#10;&#9;&#9;', $hero, '.speed = speed;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (way == -', $hero, '.going) { ', $hero, '.going = way; ', $hero, '.facing = way; ', $hero, '.chosenAt = { -1, -1 }; }&#10;&#9;}&#10;')" />
      <!-- the pack's way -->
      <xsl:value-of select="concat('&#10;&#9;// Its way from a tile: at random while it is ', $door-looks[last()], ', else the way whose&#10;&#9;// next tile is nearest what it makes for, the first of up, left, down and&#10;&#9;// right on a tie; back only at a dead end.&#10;')" />
      <xsl:value-of select="concat('&#9;std::optional&lt;sf::Vector2i&gt; ', $class, '::wayOf(', $pack-type, '&amp; ', $one, ', sf::Vector2i at, bool moving)&#10;&#9;{&#10;')" />
      <xsl:text>		const bool doors = </xsl:text>
      <xsl:for-each select="$door-looks">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:value-of select="concat($one, '.look == ')" />
        <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="." /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>;
		std::vector&lt;sf::Vector2i&gt; choices;
		for (const sf::Vector2i way : { sf::Vector2i{ 0, -1 }, sf::Vector2i{ -1, 0 }, sf::Vector2i{ 0, 1 }, sf::Vector2i{ 1, 0 } })
		{
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;if (open(at, way, ', $one, '.going, moving, doors)) { choices.push_back(way); }&#10;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (choices.empty())&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (moving &amp;&amp; open(at, -', $one, '.going, ', $one, '.going, false, doors)) { return -', $one, '.going; }&#10;&#9;&#9;&#9;return std::nullopt;&#10;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.look == ')" />
      <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="$chase-pack/timers/timer[wander]/@sprite" /></xsl:call-template>
      <xsl:text>) { return choices[std::uniform_int_distribution&lt;std::size_t&gt;(0, choices.size() - 1)(random)]; }
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;const std::optional&lt;sf::Vector2f&gt; target = targetOf(', $one, ');&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (!target)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;for (const sf::Vector2i way : choices) { if (moving &amp;&amp; way == ', $one, '.going) { return way; } }&#10;&#9;&#9;&#9;return choices.front();&#10;&#9;&#9;}&#10;')" />
      <!-- a look that hunts with <search />: the fewest steps round the walls -->
      <xsl:for-each select="$chase-pack/timers/timer[hunt/search]">
        <xsl:value-of select="concat('&#9;&#9;if (', $one, '.look == ')" />
        <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
        <xsl:text>)
		{
			const std::vector&lt;int&gt; steps = stepsTo(tileOf(*target), doors);
			std::optional&lt;sf::Vector2i&gt; fewest;
			int least = 0;
			for (const sf::Vector2i way : choices)
			{
				const sf::Vector2i next = at + way;
				if (next.x &lt; 0 || next.y &lt; 0 || next.y &gt;= static_cast&lt;int&gt;(mazeRows.size()) || next.x &gt;= static_cast&lt;int&gt;(mazeRows[0].size())) { continue; }
				const int count = steps[static_cast&lt;std::size_t&gt;(next.y) * mazeRows[0].size() + static_cast&lt;std::size_t&gt;(next.x)];
				if (count &gt;= 0 &amp;&amp; (!fewest || count &lt; least))
				{
					fewest = way;
					least = count;
				}
			}
			if (fewest) { return fewest; }
		}
</xsl:text>
      </xsl:for-each>
      <xsl:text>		std::optional&lt;sf::Vector2i&gt; choice;
		float nearest = 0;
		for (const sf::Vector2i way : choices)
		{
			const sf::Vector2f next{ mazeLeft + (static_cast&lt;float&gt;(at.x + way.x) + 0.5f) * tileSize, mazeTop + (static_cast&lt;float&gt;(at.y + way.y) + 0.5f) * tileSize };
			const sf::Vector2f apart = next - *target;
			const float distance = apart.x * apart.x + apart.y * apart.y;
			if (!choice || distance &lt; nearest)
			{
				choice = way;
				nearest = distance;
			}
		}
		return choice;
	}
</xsl:text>
      <xsl:if test="$chase-pack/timers/timer[hunt/search]">
        <xsl:value-of select="concat('&#10;&#9;// How many steps each tile is from `to`, row by row, round the walls; -1 where none.&#10;&#9;std::vector&lt;int&gt; ', $class, '::stepsTo(sf::Vector2i to, bool doors) const&#10;&#9;{&#10;')" />
        <xsl:text>		const int columns = static_cast&lt;int&gt;(mazeRows[0].size());
		const int rows = static_cast&lt;int&gt;(mazeRows.size());
		std::vector&lt;int&gt; steps(static_cast&lt;std::size_t&gt;(columns) * static_cast&lt;std::size_t&gt;(rows), -1);
		if (to.x &lt; 0 || to.y &lt; 0 || to.x &gt;= columns || to.y &gt;= rows) { return steps; }
		const auto index = [columns](sf::Vector2i cell) { return static_cast&lt;std::size_t&gt;(cell.y) * static_cast&lt;std::size_t&gt;(columns) + static_cast&lt;std::size_t&gt;(cell.x); };
		std::vector&lt;sf::Vector2i&gt; next{ to };
		steps[index(to)] = 0;
		for (std::size_t i = 0; i &lt; next.size(); ++i)
		{
			const sf::Vector2i at = next[i];
			for (const sf::Vector2i way : { sf::Vector2i{ 0, -1 }, sf::Vector2i{ -1, 0 }, sf::Vector2i{ 0, 1 }, sf::Vector2i{ 1, 0 } })
			{
				const sf::Vector2i there = at + way;
				if (there.x &lt; 0 || there.y &lt; 0 || there.x &gt;= columns || there.y &gt;= rows || steps[index(there)] &gt;= 0 || !open(at, way, way, false, doors)) { continue; }
				steps[index(there)] = steps[index(at)] + 1;
				next.push_back(there);
			}
		}
		return steps;
	}
</xsl:text>
      </xsl:if>
      <!-- targets -->
      <xsl:call-template name="chase-target-function" />
      <!-- speed -->
      <xsl:value-of select="concat('&#10;&#9;// How fast it goes by its look, slower on ', $chase-slows[1]/@name, ' ground.&#10;')" />
      <xsl:value-of select="concat('&#9;float ', $class, '::speedOf(const ', $pack-type, '&amp; ', $one, ') const&#10;&#9;{&#10;')" />
      <xsl:text>		float speed = </xsl:text>
      <xsl:for-each select="$chase-pack/timers/timer[@sprite][hunt or wander]">
        <xsl:value-of select="concat($one, '.look == ')" />
        <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
        <xsl:text> ? </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="hunt | wander" /></xsl:call-template>
        <xsl:text> : </xsl:text>
      </xsl:for-each>
      <xsl:call-template name="value"><xsl:with-param name="node" select="$chase-pack/group[1]/actions/action[@name = 'chase']/hunt" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
      <xsl:for-each select="$chase-pack/maze/slow">
        <xsl:value-of select="concat('&#9;&#9;if (letterAt(tileOf(', $one, '.position + ', $one, '.size / 2.0f)) == ', $quote, $chase-slows[@class = current()/@class]/@char, $quote, ') { speed *= ', normalize-space(.), 'f; }&#10;')" />
      </xsl:for-each>
      <xsl:text>		return speed;
	}
</xsl:text>
      <!-- out -->
      <xsl:value-of select="concat('&#10;&#9;// Off on its way out, unless it takes it already.&#10;&#9;void ', $class, '::letOut(', $pack-type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.path) { return; }&#10;')" />
      <xsl:for-each select="$chase-pack/group">
        <xsl:value-of select="concat('&#9;&#9;', substring('else ', 1, 5 * number(position() &gt; 1)), 'if (', $one, '.name == ')" />
        <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Name'" /><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat(') { ', $one, '.path = &amp;')" />
        <xsl:call-template name="path-name"><xsl:with-param name="path" select="actions/action[@name = 'out']/follow/@path" /></xsl:call-template>
        <xsl:text>; }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;', $one, '.leg = 0;&#10;&#9;&#9;', $one, '.legStarted = false;&#10;&#9;&#9;', $one, '.untilOut = -1;&#10;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#10;&#9;// Along its way out at the path', $quote, 's speed: home first, then each leg; at its&#10;&#9;// end it stands, to set off again from where it is.&#10;')" />
      <xsl:value-of select="concat('&#9;void ', $class, '::takePath(', $pack-type, '&amp; ', $one, ', float elapsed)&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;float budget = ', $one, '.path-&gt;speed * elapsed;&#10;&#9;&#9;while (', $one, '.path)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;const bool home = ', $one, '.leg == 0;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (!home &amp;&amp; !', $one, '.legStarted)&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;', $one, '.legStarted = true;&#10;&#9;&#9;&#9;&#9;', $one, '.legLeft = ', $one, '.path-&gt;legs[', $one, '.leg - 1];&#10;&#9;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;const sf::Vector2f toGo = home ? ', $one, '.start - ', $one, '.position : ', $one, '.legLeft;&#10;')" />
      <xsl:text>			const float distance = std::hypot(toGo.x, toGo.y);
			if (distance &lt;= budget)
			{
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.position += toGo;&#10;&#9;&#9;&#9;&#9;budget -= distance;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $one, '.leg == ', $one, '.path-&gt;legs.size())&#10;&#9;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;&#9;', $one, '.path = nullptr;&#10;&#9;&#9;&#9;&#9;&#9;', $one, '.going = {};&#10;&#9;&#9;&#9;&#9;&#9;', $one, '.velocity = {};&#10;&#9;&#9;&#9;&#9;&#9;return;&#10;&#9;&#9;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;++', $one, '.leg;&#10;&#9;&#9;&#9;&#9;', $one, '.legStarted = false;&#10;&#9;&#9;&#9;&#9;continue;&#10;&#9;&#9;&#9;}&#10;')" />
      <xsl:text>			const sf::Vector2f stride = toGo * (budget / distance);
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.position += stride;&#10;&#9;&#9;&#9;if (!home) { ', $one, '.legLeft -= stride; }&#10;&#9;&#9;&#9;return;&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
      <!-- turn round -->
      <xsl:value-of select="concat('&#10;&#9;void ', $class, '::turnRound(', $pack-type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.going = -', $one, '.going;&#10;&#9;&#9;', $one, '.facing = ', $one, '.going;&#10;&#9;&#9;', $one, '.chosenAt = { -1, -1 };&#10;&#9;}&#10;')" />
      <!-- cheese -->
      <xsl:variable name="scared" select="$chase-pack/timers/timer[wander]/@sprite" />
      <xsl:value-of select="concat('&#10;&#9;// Fright: every ', $chase-pack/@name, ' not chased off is ', $scared, ' anew, and turns round.&#10;')" />
      <xsl:value-of select="concat('&#9;void ', $class, '::scare()&#10;&#9;{&#10;&#9;&#9;for (', $pack-type, '&amp; ', $one, ' : ', $pack, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:text>			if (</xsl:text>
      <xsl:for-each select="$door-looks">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:value-of select="concat($one, '.look == ')" />
        <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="." /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>)&#10;&#9;&#9;&#9;{&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.look = ')" />
      <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="$scared" /></xsl:call-template>
      <xsl:value-of select="concat(';&#10;&#9;&#9;&#9;&#9;', $one, '.lookTime = 0;&#10;&#9;&#9;&#9;&#9;turnRound(', $one, ');&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
      <!-- switching -->
      <xsl:value-of select="concat('&#10;&#9;// A wave ends: the next one', $quote, 's, the ', $chase-pack/sprite[1]/@name, ' ', $chase-pack/@name, ' turned round. With none left it stays.&#10;')" />
      <xsl:value-of select="concat('&#9;void ', $class, '::switchMode()&#10;&#9;{&#10;')" />
      <xsl:text>		if (schedule.empty()) { return; }
		schedule.erase(schedule.begin());
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;', $mode, ' = ', $mode, ' == ', $mode-type, '::')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="$chase-mode/sprite[1]/@name" /></xsl:call-template>
      <xsl:value-of select="concat(' ? ', $mode-type, '::')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="$chase-mode/sprite[2]/@name" /></xsl:call-template>
      <xsl:value-of select="concat(' : ', $mode-type, '::')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="$chase-mode/sprite[1]/@name" /></xsl:call-template>
      <xsl:value-of select="concat(';&#10;&#9;&#9;', $mode, 'Time = 0;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;for (', $pack-type, '&amp; ', $one, ' : ', $pack, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (', $one, '.look == ')" />
      <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="$chase-pack/sprite[1]/@name" /></xsl:call-template>
      <xsl:value-of select="concat(') { turnRound(', $one, '); }&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- targetOf(): what a hunter makes for by its look and the mode -->
  <xsl:template name="chase-target-function">
    <xsl:variable name="hero" select="$chase-hero/@name" />
    <xsl:variable name="pack-type"><xsl:call-template name="chase-pack-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
    <xsl:variable name="pack"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template></xsl:variable>
    <xsl:variable name="mode" select="$chase-mode/@name" />
    <xsl:variable name="mode-type"><xsl:call-template name="chase-mode-type" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// What it makes for: home while it is ', $chase-pack/timers/timer[hunt]/@sprite, '; else, by the mode, its corner&#10;&#9;// or its own chase of the ', $hero, ' (none while the ', $hero, ' is out of play).&#10;')" />
    <xsl:value-of select="concat('&#9;std::optional&lt;sf::Vector2f&gt; ', $class, '::targetOf(const ', $pack-type, '&amp; ', $one, ') const&#10;&#9;{&#10;')" />
    <xsl:for-each select="$chase-pack/timers/timer[hunt]">
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.look == ')" />
      <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
      <xsl:value-of select="concat(') { return ', hunt/@object, '.position + ', hunt/@object, '.size / 2.0f; }&#10;')" />
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;&#9;const sf::Vector2f there = ', $hero, '.position + ', $hero, '.size / 2.0f;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const sf::Vector2f ahead(', $hero, '.facing);&#10;')" />
    <xsl:text>		switch (</xsl:text>
    <xsl:value-of select="concat($one, '.name)&#10;&#9;&#9;{&#10;')" />
    <xsl:for-each select="$chase-pack/group">
      <xsl:variable name="scatter" select="actions/action[@name = 'scatter']/hunt" />
      <xsl:variable name="chase" select="actions/action[@name = 'chase']/hunt" />
      <xsl:text>&#9;&#9;case </xsl:text>
      <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Name'" /><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>:&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $mode, ' == ', $mode-type, '::')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="'scatter'" /></xsl:call-template>
      <xsl:value-of select="concat(') { return ', $scatter/@object, '; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (!', $hero, '.inPlay) { return std::nullopt; }&#10;')" />
      <xsl:for-each select="$chase/retreat">
        <xsl:value-of select="concat('&#9;&#9;&#9;if (std::hypot(there.x - (', $one, '.position.x + ', $one, '.size.x / 2.0f), there.y - (', $one, '.position.y + ', $one, '.size.y / 2.0f)) &lt; ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
        <xsl:value-of select="concat(' * tileSize) { return ', @object, '; }&#10;')" />
      </xsl:for-each>
      <xsl:choose>
        <xsl:when test="$chase/with">
          <xsl:value-of select="concat('&#9;&#9;&#9;for (const ', $pack-type, '&amp; other : ', $pack, ')&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;if (other.name == ')" />
          <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Name'" /><xsl:with-param name="name" select="$chase/with/@object" /></xsl:call-template>
          <xsl:value-of select="concat(') { return (there + ahead * (', normalize-space($chase/ahead), ' * tileSize)) * 2.0f - (other.position + other.size / 2.0f); }&#10;&#9;&#9;&#9;}&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;return there + ahead * (', normalize-space($chase/ahead), ' * tileSize);&#10;')" />
        </xsl:when>
        <xsl:when test="$chase/ahead"><xsl:value-of select="concat('&#9;&#9;&#9;return there + ahead * (', normalize-space($chase/ahead), ' * tileSize);&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:text>&#9;&#9;&#9;return there;&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>		}
		return std::nullopt;
	}
</xsl:text>
  </xsl:template>

  <!-- the timers: the mode's waves, the nudge, the pack's looks, a piece's look -->
  <xsl:template name="chase-timer-lines">
    <xsl:if test="$chase-map">
      <xsl:variable name="pack-type"><xsl:call-template name="chase-pack-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
      <xsl:variable name="pack"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template></xsl:variable>
      <xsl:variable name="mode" select="$chase-mode/@name" />
      <xsl:value-of select="concat('&#9;&#9;', $mode, 'Time += elapsed;&#10;&#9;&#9;if (!schedule.empty() &amp;&amp; ', $mode, 'Time &gt;= schedule.front()) { switchMode(); }&#10;')" />
      <xsl:for-each select="$chase-nudges">
        <xsl:variable name="until" select="concat('until', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2))" />
        <xsl:value-of select="concat('&#9;&#9;', $until, ' -= elapsed;&#10;&#9;&#9;if (', $until, ' &lt;= 0)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $until, ' += ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="timers/timer/every" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
        <xsl:for-each select="timers/timer/*[not(self::every)]">
          <xsl:text>&#9;&#9;&#9;</xsl:text>
          <xsl:apply-templates select="." mode="do" />
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;for (', $pack-type, '&amp; ', $one, ' : ', $pack, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $one, '.lookTime += elapsed;&#10;')" />
      <xsl:for-each select="$chase-pack/timers/timer[@sprite][become]">
        <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.look == ')" />
        <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
        <xsl:value-of select="concat(' &amp;&amp; ', $one, '.lookTime &gt;= ')" />
        <xsl:call-template name="float-value"><xsl:with-param name="node" select="after | every" /></xsl:call-template>
        <xsl:text>)&#10;&#9;&#9;&#9;{&#10;</xsl:text>
        <xsl:call-template name="chase-pack-do"><xsl:with-param name="commands" select="*[not(self::after or self::every)]" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.untilOut &gt; 0)&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;', $one, '.untilOut -= elapsed;&#10;&#9;&#9;&#9;&#9;if (', $one, '.untilOut &lt;= 0) { letOut(', $one, '); }&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;')" />
      <xsl:for-each select="$chase-pieces[animation/once]">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;if (', $named, '.look != ', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2), '::Look::')" />
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="animation/then/@sprite" /></xsl:call-template>
        <xsl:value-of select="concat(')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $named, '.shown += elapsed;&#10;&#9;&#9;&#9;if (', $named, '.shown &gt;= ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /></xsl:call-template>
        <xsl:value-of select="concat(') { ', $named, '.look = ', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2), '::Look::')" />
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="animation/then/@sprite" /></xsl:call-template>
        <xsl:text>; }&#10;&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$chase-food[animation]">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>Time += elapsed;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;', $chase-hero/@name, 'Time += elapsed;&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- the moves: the walker, the pack (along the way out, or walking), round at the window's sides -->
  <xsl:template name="chase-move-lines">
    <xsl:if test="$chase-map">
      <xsl:variable name="hero" select="$chase-hero/@name" />
      <xsl:variable name="pack-type"><xsl:call-template name="chase-pack-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
      <xsl:variable name="pack"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template></xsl:variable>
      <xsl:for-each select="$played/inputs//input[trigger/@object = $hero]">
        <xsl:text>&#9;&#9;if (</xsl:text>
        <xsl:call-template name="held-test" />
        <xsl:text>) { </xsl:text>
        <xsl:apply-templates select="trigger" mode="do" />
        <xsl:text> }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;if (', $hero, '.inPlay)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;walk(', $hero, ', ', $hero, '.speed, elapsed, [this](sf::Vector2i at, bool moving) -&gt; std::optional&lt;sf::Vector2i&gt;&#10;&#9;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $hero, '.wish == sf::Vector2i{}) { return std::nullopt; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (open(at, ', $hero, '.wish, ', $hero, '.going, moving, true)) { return ', $hero, '.wish; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (moving &amp;&amp; open(at, ', $hero, '.going, ', $hero, '.going, moving, true)) { return ', $hero, '.going; }&#10;')" />
      <xsl:text>				return std::nullopt;
			});
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $hero, '.position.x + ', $hero, '.size.x &lt; 0) { ', $hero, '.position.x = windowWidth; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;else if (', $hero, '.position.x &gt; windowWidth) { ', $hero, '.position.x = -', $hero, '.size.x; }&#10;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;for (', $pack-type, '&amp; ', $one, ' : ', $pack, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.path) { takePath(', $one, ', elapsed); continue; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;walk(', $one, ', speedOf(', $one, '), elapsed, [this, &amp;', $one, '](sf::Vector2i at, bool moving) { return wayOf(', $one, ', at, moving); });&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.position.x + ', $one, '.size.x &lt; 0) { ', $one, '.position.x = windowWidth; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;else if (', $one, '.position.x &gt; windowWidth) { ', $one, '.position.x = -', $one, '.size.x; }&#10;&#9;&#9;}&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- {12, 12} into a thing of 13 by 13: its hitbox -->
  <xsl:template name="chase-body">
    <xsl:param name="piece" />
    <xsl:param name="named" />
    <xsl:variable name="hitbox" select="$piece/collisions/hitbox" />
    <xsl:choose>
      <xsl:when test="$hitbox/left">
        <xsl:value-of select="concat('Thing{ ', $named, '.position + sf::Vector2f{ ', number($hitbox/left), ', ', number($hitbox/top), ' }, {}, ', $named, '.size - sf::Vector2f{ ', number($hitbox/left) + number($hitbox/right), ', ', number($hitbox/top) + number($hitbox/bottom), ' } }')" />
      </xsl:when>
      <xsl:when test="$hitbox">
        <xsl:value-of select="concat('Thing{ ', $named, '.position + sf::Vector2f{ ', normalize-space($hitbox/position/x), ', ', normalize-space($hitbox/position/y), ' }, {}, { ', normalize-space($hitbox/rectangle/width), ', ', normalize-space($hitbox/rectangle/height), ' } }')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$named" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- what meets the walker: the food, a piece in a look, the pack; the pack meeting a mark -->
  <xsl:template name="chase-meetings">
    <xsl:if test="$chase-map">
      <xsl:variable name="hero" select="$chase-hero/@name" />
      <xsl:variable name="pack-type"><xsl:call-template name="chase-pack-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
      <xsl:variable name="pack"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template></xsl:variable>
      <xsl:variable name="hero-body"><xsl:call-template name="chase-body"><xsl:with-param name="piece" select="$chase-hero" /><xsl:with-param name="named" select="$hero" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;const Thing ', $hero, 'Body = ', $hero-body, ';&#10;')" />
      <xsl:for-each select="$chase-food">
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="rule" select="collisions/collision[@object = $hero]" />
        <xsl:value-of select="concat('&#9;&#9;for (auto at = ', $list, '.begin(); at != ', $list, '.end();)&#10;&#9;&#9;{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;if (!', $hero, '.inPlay || !touching(*at, ', $hero, 'Body)) { ++at; continue; }&#10;')" />
        <xsl:for-each select="$rule/*[not(self::die)][not(self::become[@object = $chase-pack/@name][preceding-sibling::become[@object = $chase-pack/@name]])]">
          <xsl:text>&#9;&#9;&#9;</xsl:text>
          <xsl:choose>
            <xsl:when test="self::become[@object = $chase-pack/@name]">scare();</xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="do" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:value-of select="concat('&#9;&#9;&#9;at = ', $list, '.erase(at);&#10;&#9;&#9;}&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$chase-pieces[collisions/collision[@object = $hero]]">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="rule" select="collisions/collision[@object = $hero]" />
        <xsl:variable name="look" select="(sprite[@name = $rule/@sprite] | animation[@name = $rule/@sprite]/frame)[1]/@sprite | sprite[@name = $rule/@sprite]/@name" />
        <xsl:value-of select="concat('&#9;&#9;if (', $hero, '.inPlay &amp;&amp; ', $named, '.look == ', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2), '::Look::')" />
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="$look" /></xsl:call-template>
        <xsl:value-of select="concat(' &amp;&amp; touching(', $named, ', ', $hero, 'Body))&#10;&#9;&#9;{&#10;')" />
        <xsl:for-each select="$rule/*">
          <xsl:text>&#9;&#9;&#9;</xsl:text>
          <xsl:choose>
            <xsl:when test="self::become[not(@object)]">
              <xsl:value-of select="concat($named, '.look = ', translate(substring(../../../@name, 1, 1), $lower, $upper), substring(../../../@name, 2), '::Look::')" />
              <xsl:call-template name="type-word"><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
              <xsl:text>;</xsl:text>
            </xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="do" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:variable name="pack-body"><xsl:call-template name="chase-body"><xsl:with-param name="piece" select="$chase-pack" /><xsl:with-param name="named" select="$one" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $pack-type, '&amp; ', $one, ' : ', $pack, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="$chase-pack/collisions/collision[@object]">
        <xsl:variable name="mark" select="@object != $hero" />
        <xsl:choose>
          <xsl:when test="collision">
            <xsl:value-of select="concat('&#9;&#9;&#9;if (', $hero, '.inPlay &amp;&amp; touching(', $pack-body, ', ', $hero, 'Body))&#10;&#9;&#9;&#9;{&#10;')" />
            <xsl:for-each select="collision">
              <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', substring('else ', 1, 5 * number(position() &gt; 1)), 'if (', $one, '.look == ')" />
              <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
              <xsl:text>)&#10;&#9;&#9;&#9;&#9;{&#10;</xsl:text>
              <xsl:call-template name="chase-pack-do"><xsl:with-param name="commands" select="*" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;&#9;'" /></xsl:call-template>
              <xsl:text>&#9;&#9;&#9;&#9;}&#10;</xsl:text>
            </xsl:for-each>
            <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.look == ')" />
            <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
            <xsl:value-of select="concat(' &amp;&amp; touching(', $pack-body, ', ', @object, '))&#10;&#9;&#9;&#9;{&#10;')" />
            <xsl:call-template name="chase-pack-do"><xsl:with-param name="commands" select="*" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
            <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- the chase's pieces by name, in other rules -->
  <xsl:template match="reset[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/group/@name or @object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/object[maze]/@name or @object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/../object[timers/timer/send]/@name]" mode="do" priority="7">
    <xsl:text>start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="@object" /></xsl:call-template>
    <xsl:text>();</xsl:text>
  </xsl:template>
  <xsl:template match="reset[@object = /game/states//objects[map[not(cells or room)][object/maze][group/maze]]/object[not(sprite)][timers][not(timers/timer/send)]/@name]" mode="do" priority="7">
    <xsl:variable name="nudge" select="$chase-nudges[@name = current()/@object]" />
    <xsl:value-of select="concat('until', translate(substring(@object, 1, 1), $lower, $upper), substring(@object, 2), ' = ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="$nudge/timers/timer/every" /></xsl:call-template>
    <xsl:text>;</xsl:text>
  </xsl:template>
  <xsl:template match="become[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/object[not(maze)][count(sprite) &gt; 1]/@name]" mode="do" priority="7">
    <xsl:variable name="piece" select="$chase-pieces[@name = current()/@object]" />
    <xsl:variable name="Piece" select="concat(translate(substring($piece/@name, 1, 1), $lower, $upper), substring($piece/@name, 2))" />
    <xsl:variable name="look" select="$piece/sprite[@name = current()/@sprite]/@name | $piece/animation[@name = current()/@sprite]/frame[1]/@sprite" />
    <xsl:value-of select="concat(@object, '.look = ', $Piece, '::Look::')" />
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$look" /></xsl:call-template>
    <xsl:value-of select="concat('; ', @object, '.shown = 0;')" />
  </xsl:template>
  <xsl:template match="trigger[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/object[maze]/@name]" mode="do" priority="7">
    <xsl:variable name="go" select="$chase-hero/actions/action[@name = current()/@action]/go" />
    <xsl:choose>
      <xsl:when test="$go">
        <xsl:text>go(</xsl:text>
        <xsl:call-template name="chase-way"><xsl:with-param name="direction" select="$go/@direction" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$go" /></xsl:call-template>
        <xsl:text>);</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($chase-hero/@name, '.inPlay = false;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="trigger[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/group[maze]/group/@name]" mode="do" priority="7">
    <xsl:variable name="pack"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('letOut(', $pack, '[', count($chase-pack/group[@name = current()/@object]/preceding-sibling::group), ']);')" />
  </xsl:template>
  <!-- how many of a list's class are left: crumbs.size() + cheese.size() -->
  <xsl:template name="chase-count">
    <xsl:param name="class" />
    <xsl:for-each select="$chase-map/group[@class = $class]/group[@char = $chase-food/@char]">
      <xsl:if test="position() &gt; 1"> + </xsl:if>
      <xsl:call-template name="object-name" />
      <xsl:text>.size()</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drawn: the walls from the rows, the food, the pieces, the walker turned, the pack -->
  <xsl:template name="chase-draw-lines">
    <xsl:variable name="rows"><xsl:call-template name="chase-rows-name" /></xsl:variable>
    <xsl:variable name="hero" select="$chase-hero/@name" />
    <xsl:variable name="pack-type"><xsl:call-template name="chase-pack-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
    <xsl:variable name="pack"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template></xsl:variable>
    <line><xsl:value-of select="concat('for (std::size_t row = 0; row &lt; ', $rows, '.size(); ++row)')" /></line>
    <line>{</line>
    <line depth="1"><xsl:value-of select="concat('for (std::size_t column = 0; column &lt; ', $rows, '[row].size(); ++column)')" /></line>
    <line depth="1">{</line>
    <line depth="2">const sf::Vector2f corner{ mazeLeft + static_cast&lt;float&gt;(column) * tileSize, mazeTop + static_cast&lt;float&gt;(row) * tileSize };</line>
    <xsl:for-each select="$chase-walls">
      <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
      <line depth="2">
        <xsl:value-of select="concat('if (', $rows, '[row][column] == ', $quote, @char, $quote, ') { ')" />
        <xsl:choose>
          <xsl:when test="sprite/bitmap">
            <xsl:value-of select="concat($canvas-name, '.pixels(')" />
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = current()/sprite/bitmap/@from]" /></xsl:call-template>
            <xsl:value-of select="concat(', corner, ', $size, ', ')" />
            <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = current()/sprite/bitmap/@from]" /></xsl:call-template>
            <xsl:text>); }</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat($canvas-name, '.box(corner + sf::Vector2f{ 0, (tileSize - ', substring-before(substring-after($size, ', '), ' }'), ') / 2.0f }, ', $size, ', ')" />
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template>
            <xsl:text>); }</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </line>
    </xsl:for-each>
    <line depth="1">}</line>
    <line>}</line>
    <xsl:for-each select="$chase-food">
      <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="animation">
          <xsl:variable name="frames" select="animation/frame" />
          <line><xsl:value-of select="concat('const bool ', $list, 'Lit = static_cast&lt;int&gt;(game.', $list, 'Time / ', normalize-space(animation/seconds), 'f) % ', count($frames), ' == 0;')" /></line>
          <xsl:variable name="first" select="/game/pictures/bitmap[@name = current()/sprite[@name = $frames[1]/@sprite]/bitmap/@from]" />
          <xsl:variable name="second" select="/game/pictures/bitmap[@name = current()/sprite[@name = $frames[2]/@sprite]/bitmap/@from]" />
          <line>
            <xsl:value-of select="concat('for (const Thing&amp; each : game.', $list, ') { ', $canvas-name, '.pixels(', $list, 'Lit ? ')" />
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$first" /></xsl:call-template>
            <xsl:text> : </xsl:text>
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$second" /></xsl:call-template>
            <xsl:text>, each.position, each.size, </xsl:text>
            <xsl:value-of select="concat($list, 'Lit ? ')" />
            <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="$first" /></xsl:call-template>
            <xsl:text> : </xsl:text>
            <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="$second" /></xsl:call-template>
            <xsl:text>); }</xsl:text>
          </line>
        </xsl:when>
        <xsl:otherwise>
          <line>
            <xsl:value-of select="concat('for (const Thing&amp; each : game.', $list, ') { ', $canvas-name, '.box(each.position, each.size, ')" />
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template>
            <xsl:text>); }</xsl:text>
          </line>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$chase-pieces">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:for-each select="sprite[bitmap]">
        <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = current()/bitmap/@from]" />
        <line>
          <xsl:value-of select="concat('if (game.', $named, '.look == ', translate(substring(../@name, 1, 1), $lower, $upper), substring(../@name, 2), '::Look::')" />
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:value-of select="concat(') { ', $canvas-name, '.pixels(')" />
          <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          <xsl:value-of select="concat(', game.', $named, '.position, game.', $named, '.size, ')" />
          <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          <xsl:text>); }</xsl:text>
        </line>
      </xsl:for-each>
    </xsl:for-each>
    <!-- the walker, its pictures in turn, turned the way it faces -->
    <xsl:variable name="frames" select="$chase-hero/animation/frame" />
    <line><xsl:value-of select="concat('if (game.', $hero, '.inPlay)')" /></line>
    <line>{</line>
    <line depth="1"><xsl:value-of select="concat('const int frame = static_cast&lt;int&gt;(game.', $hero, 'Time / ', normalize-space($chase-hero/animation/seconds), 'f) % ', count($frames), ';')" /></line>
    <line depth="1">
      <xsl:text>const std::vector&lt;std::string&gt;&amp; look = </xsl:text>
      <xsl:for-each select="$frames[position() &gt; 1]">
        <xsl:value-of select="concat('frame == ', position(), ' ? ')" />
        <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = $chase-hero/sprite[@name = current()/@sprite]/bitmap/@from]" /></xsl:call-template>
        <xsl:text> : </xsl:text>
      </xsl:for-each>
      <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = $chase-hero/sprite[@name = $frames[1]/@sprite]/bitmap/@from]" /></xsl:call-template>
      <xsl:text>;</xsl:text>
    </line>
    <line depth="1"><xsl:value-of select="concat('const float heading = std::atan2(static_cast&lt;float&gt;(game.', $hero, '.facing.x), static_cast&lt;float&gt;(-game.', $hero, '.facing.y)) * 180.0f / 3.14159265f;')" /></line>
    <line depth="1">
      <xsl:value-of select="concat($canvas-name, '.turned(look, game.', $hero, '.position + game.', $hero, '.size / 2.0f, game.', $hero, '.size, heading, ')" />
      <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = $chase-hero/sprite[1]/bitmap/@from]" /></xsl:call-template>
      <xsl:text>);</xsl:text>
    </line>
    <line>}</line>
    <!-- the pack, each its look, its own colour while it shows the first -->
    <line><xsl:value-of select="concat('for (const ', $pack-type, '&amp; ', $one, ' : game.', $pack, ')')" /></line>
    <line>{</line>
    <xsl:for-each select="$chase-pack/sprite">
      <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = current()/bitmap/@from]" />
      <line depth="1">
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:value-of select="concat('if (', $one, '.look == ')" />
        <xsl:call-template name="chase-pack-word"><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat(') { ', $canvas-name, '.pixels(')" />
        <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
        <xsl:value-of select="concat(', ', $one, '.position, ', $one, '.size, ')" />
        <xsl:choose>
          <xsl:when test="position() = 1">
            <xsl:value-of select="concat($one, 'Colors[static_cast&lt;int&gt;(', $one, '.name)]')" />
          </xsl:when>
          <xsl:otherwise><xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
        <xsl:text>); }</xsl:text>
      </line>
    </xsl:for-each>
    <line>}</line>
  </xsl:template>

  <!-- a picture's palette, or none for one of no colours -->
  <xsl:template name="chase-palette">
    <xsl:param name="bitmap" />
    <xsl:choose>
      <xsl:when test="count($bitmap | $colored-pictures) = count($colored-pictures)"><xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:when>
      <xsl:otherwise>Colors{}</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- const Colors catColors[]: each kind's colours in its first look -->
  <xsl:template name="chase-palettes">
    <xsl:if test="$chase-map">
      <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = $chase-pack/sprite[1]/bitmap/@from]" />
      <xsl:text>&#9;const Colors </xsl:text>
      <xsl:call-template name="chase-pack-one" />
      <xsl:text>Colors[]{ </xsl:text>
      <xsl:for-each select="$chase-pack/group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space((sprite/bitmap/color | $bitmap/color[not(@char)])[1])" /></xsl:call-template>
        <xsl:text>, {</xsl:text>
        <xsl:for-each select="$bitmap/color[@char]">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:value-of select="concat(' { ', $quote, @char, $quote, ', ')" />
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(.)" /></xsl:call-template>
          <xsl:text> }</xsl:text>
        </xsl:for-each>
        <xsl:text> } }</xsl:text>
      </xsl:for-each>
      <xsl:text> }; // a kind's&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
