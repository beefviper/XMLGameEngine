<?xml version="1.0" encoding="UTF-8"?>
<!-- hop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 27, 2026 -->

<!-- <hop direction>distance</hop> in an action its key presses: at once that
     far that way, or not at all when it would land outside the window, and
     then nothing after it in the action happens:
     if (hedgehog.position.y - cell < 0) { return; } hedgehog.position.y -= cell; -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: up, down, left or right by a distance, at once, in an action
       of hops and sounds -->
  <xsl:template match="action/hop[@direction = 'up' or @direction = 'down' or @direction = 'left' or @direction = 'right'][not(*)]" mode="covers">
    <xsl:if test="../*[not(self::hop or self::play)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hop&gt; in an action that does more than hop and play'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="text()" mode="covers" />
  </xsl:template>
  <xsl:template match="hop/@direction" mode="covers" />
  <!-- covered: the same, through the air for a while, by a thing:
       pim.hop = { 0, -rowgap }; pim.airTime = hoptime; -->
  <xsl:template match="object/actions/action/hop[@direction = 'up' or @direction = 'down' or @direction = 'left' or @direction = 'right'][count(*) = 1][seconds]" mode="covers">
    <xsl:if test="../*[not(self::hop or self::play)] or seconds/@* or seconds/* or ancestor::object[1]//hop[not(seconds)] or count(../../action/hop[normalize-space(seconds) != normalize-space(current()/seconds)]) &gt; 0">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hop&gt; through the air other than in an action that only hops and plays, every hop of the thing as long'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="text() | seconds/node()" mode="covers" />
  </xsl:template>
  <!-- covered: on a diagonal by a thing, an <x> across and a <y> down,
       through the air for a while and drawn up off its way, in an action
       that hops, takes a look and plays; every hop of the thing as long
       and as high: if (!hop(pip, { across, -down }, flight)) { return; } -->
  <xsl:template match="object/actions/action/hop[@direction = 'up-left' or @direction = 'up-right' or @direction = 'down-left' or @direction = 'down-right'][x and y and seconds]" mode="covers">
    <xsl:variable name="hops" select="ancestor::object[1]//hop" />
    <xsl:if test="../*[not(self::hop or self::play or self::become)] or *[not(self::x or self::y or self::seconds or self::arc)] or text()[normalize-space()] or */@* or count(../hop) != 1 or count(ancestor::object[1] | $things) != count($things)
        or $hops[not(seconds) or normalize-space(seconds) != normalize-space(current()/seconds) or normalize-space(arc) != normalize-space(current()/arc)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hop&gt; on a diagonal other than of a thing through the air, every hop of it as long and as high'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*/node()" mode="covers" />
  </xsl:template>
  <!-- covered: by a piece of a map, a cell that way, the rest of the action
       only when it went: if (!stepWorker({ 0, -1 })) { return; } -->
  <xsl:template match="map/object/actions/action/hop[@direction = 'up' or @direction = 'down' or @direction = 'left' or @direction = 'right'][not(node())]" mode="covers" priority="2" />

  <xsl:template match="hop" mode="do">
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:variable name="distance">
      <xsl:choose>
        <xsl:when test="x and y" />
        <xsl:when test="seconds"><xsl:call-template name="name-or-number"><xsl:with-param name="text" select="normalize-space(text())" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="2" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="x and y">
      <xsl:call-template name="diagonal-hop"><xsl:with-param name="who" select="$who" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
    </xsl:if>
    <xsl:if test="not(x and y)">
    <xsl:variable name="axis" select="substring('yx', 1 + number(@direction = 'left' or @direction = 'right'), 1)" />
    <xsl:variable name="at" select="concat($who, '.position.', $axis)" />
    <!-- one in the air already waits for the landing -->
    <xsl:if test="seconds"><xsl:value-of select="concat('if (', $who, '.airTime &gt; 0) { return; }&#10;')" /></xsl:if>
    <xsl:choose>
      <xsl:when test="@direction = 'up' or @direction = 'left'">
        <xsl:value-of select="concat('if (', $at, ' - ', $distance, ' &lt; 0) { return; }&#10;')" />
        <xsl:call-template name="hop-move"><xsl:with-param name="at" select="$at" /><xsl:with-param name="by" select="concat('-', $distance)" /><xsl:with-param name="who" select="$who" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="edge">
          <xsl:choose>
            <xsl:when test="$axis = 'y'">windowHeight</xsl:when>
            <xsl:otherwise>windowWidth</xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:value-of select="concat('if (', $at, ' + ', $distance, ' &gt; ', $edge, ' - ', $who, '.size.', $axis, ') { return; }&#10;')" />
        <xsl:call-template name="hop-move"><xsl:with-param name="at" select="$at" /><xsl:with-param name="by" select="$distance" /><xsl:with-param name="who" select="$who" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
    </xsl:if>
  </xsl:template>

  <!-- if (!hop(pip, { across, -down }, flight)) { return; } pip.mirrored = false; -->
  <xsl:template name="diagonal-hop">
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:variable name="thing" select="($self | ancestor::object[1])[1]" />
    <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="x" /><xsl:with-param name="self" select="$thing" /></xsl:call-template></xsl:variable>
    <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="y" /><xsl:with-param name="self" select="$thing" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('if (!hop(', $who, ', { ', substring('-', 1, number(contains(@direction, 'left'))), $x, ', ', substring('-', 1, number(starts-with(@direction, 'up'))), $y, ' }, ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="seconds" /><xsl:with-param name="self" select="$thing" /></xsl:call-template>
    <xsl:text>)) { return; }</xsl:text>
    <xsl:if test="count($thing | $mirrorers) = count($mirrorers)">
      <xsl:value-of select="concat('&#10;', $who, '.mirrored = ', contains(@direction, normalize-space($thing/mirror)), ';')" />
    </xsl:if>
  </xsl:template>

  <!-- a timer hunting by hops: the diagonal that lands nearest
       hop(hornet, nearestHop(hornet, pip, across, down), bounce); -->
  <xsl:template match="timers/timer/hunt[hop]" mode="do">
    <xsl:param name="self" />
    <xsl:param name="who" select="''" />
    <xsl:variable name="thing" select="($self | ancestor::object[1])[1]" />
    <xsl:variable name="name">
      <xsl:choose>
        <xsl:when test="$who != ''"><xsl:value-of select="$who" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$thing" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="target"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = current()/@object]" /></xsl:call-template></xsl:variable>
    <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="hop/x" /><xsl:with-param name="self" select="$thing" /></xsl:call-template></xsl:variable>
    <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="hop/y" /><xsl:with-param name="self" select="$thing" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('hop(', $name, ', nearestHop(', $name, ', ', $target, ', ', $x, ', ', $y, '), ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="hop/seconds" /><xsl:with-param name="self" select="$thing" /></xsl:call-template>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- The helpers a diagonal hop is written with. -->
  <xsl:template name="hop-helpers">
    <xsl:if test="$diagonal-hops">
      <part>		// Off through the air by `way` for `seconds`, unless it is in the air
		// already or would land outside the window.
		template &lt;typename Hopper&gt;
		bool hop(Hopper&amp; thing, sf::Vector2f way, float seconds)
		{
			const sf::Vector2f landing = thing.position + way;
			if (thing.airTime &gt; 0 || landing.x &lt; 0 || landing.y &lt; 0 || landing.x &gt; windowWidth - thing.size.x || landing.y &gt; windowHeight - thing.size.y) { return false; }
			thing.hop = way;
			thing.airTime = seconds;
			return true;
		}
</part>
    </xsl:if>
    <xsl:if test="$diagonal-hops/parent::hunt">
      <part>		// Of the four hops on the diagonals, `wide` and `high`, the one that lands nearest `target`.
		sf::Vector2f nearestHop(const Thing&amp; thing, const Thing&amp; target, float wide, float high)
		{
			const sf::Vector2f ways[] = { { wide, -high }, { wide, high }, { -wide, high }, { -wide, -high } };
			const sf::Vector2f aim = target.position + target.size / 2.0f - (thing.position + thing.size / 2.0f);
			sf::Vector2f nearest = ways[0];
			for (const sf::Vector2f way : ways)
			{
				if ((aim - way).lengthSquared() &lt; (aim - nearest).lengthSquared()) { nearest = way; }
			}
			return nearest;
		}
</part>
    </xsl:if>
  </xsl:template>
  <!-- there at once, or on its way through the air -->
  <xsl:template name="hop-move">
    <xsl:param name="at" />
    <xsl:param name="by" />
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:choose>
      <xsl:when test="seconds">
        <xsl:value-of select="concat($who, '.hop = { ')" />
        <xsl:choose>
          <xsl:when test="@direction = 'left' or @direction = 'right'"><xsl:value-of select="concat($by, ', 0')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('0, ', $by)" /></xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat(' };&#10;', $who, '.airTime = ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="seconds" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:when>
      <xsl:when test="starts-with($by, '-')"><xsl:value-of select="concat($at, ' -= ', substring($by, 2), ';')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($at, ' += ', $by, ';')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="map/object/actions/action/hop" mode="do">
    <xsl:param name="self" />
    <!-- alone: stepCursor({ 0, -1 }); -->
    <xsl:if test="following-sibling::*"><xsl:text>if (!</xsl:text></xsl:if>
    <xsl:call-template name="step-name"><xsl:with-param name="piece" select="$self" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="@direction = 'up'">({ 0, -1 })</xsl:when>
      <xsl:when test="@direction = 'down'">({ 0, 1 })</xsl:when>
      <xsl:when test="@direction = 'left'">({ -1, 0 })</xsl:when>
      <xsl:otherwise>({ 1, 0 })</xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="following-sibling::*">) { return; }</xsl:when>
      <xsl:otherwise>;</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
