<?xml version="1.0" encoding="UTF-8"?>
<!-- spawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 27, 2026 -->

<!-- <spawn object /> in a thing's action or a grid's timer: one of the
     piece onto its list (splats), its middle on the thing's (or cell's)
     middle, or at a <position> of its own, at the piece's own speed.
     Its <most> there already, it is refused, and nothing after it in the
     action happens: if (splats.length >= 1) { return; } In a rule on a
     meeting, of a thing or a grid's cell, it is only left out then. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: in an object's action, bare or at a place of its own, of a
       picture or a rectangle -->
  <xsl:template match="object/actions/action/spawn[@object][not(node()) or (position[x and y and count(*) = 2] and not(*[not(self::position or self::velocity or self::acceleration)]) and not((velocity | acceleration)[not(x and y and count(*) = 2)]))] | object/timers/timer/spawn[@object][not(node()) or (count(*) = 1 and position[x and y and count(*) = 2])]" mode="covers">
    <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
    <xsl:if test="not($piece/sprite[1]/bitmap or $piece/sprite[1]/rectangle or $piece/sprite[1]/circle) or count(ancestor::object[1] | $things) != count($things)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;spawn&gt; of other than a picture, a rectangle or a circle, by a thing'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="position/*/node() | velocity/*/node() | acceleration/*/node()" mode="covers" />
  </xsl:template>
  <!-- covered: bare, in a grid's timer: one from each cell's middle -->
  <xsl:template match="group/timers/timer/spawn[@object and not(node())]" mode="covers">
    <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
    <xsl:if test="not($piece/sprite[1]/bitmap or $piece/sprite[1]/rectangle)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;spawn&gt; of other than a picture or a rectangle, by a grid'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="collisions/collision[not(@edge)]/spawn[@object][not(node()) or (count(*) = 1 and count[not(*) and floor(.) = number(.)])]" mode="covers">
    <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
    <xsl:variable name="owner" select="ancestor::*[self::object or self::group][1]" />
    <xsl:if test="not($piece/sprite[1]/bitmap or $piece/sprite[1]/rectangle or $piece/sprite[1]/circle) or (count($owner | $things) != count($things) and count($owner | $grids | $squads | $fired) != count($grids | $squads | $fired))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;spawn&gt; of other than a picture or a rectangle, on a meeting of a thing, a grid or what is fired'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- covered: in a rule of a list of a map, one more of a list of it in
       a free cell at random, if there is one -->
  <xsl:template match="map/group/collisions/collision/spawn[@object][count(*) = 1][free[not(@* or node())]]" mode="covers">
    <xsl:if test="not(ancestor::map[1]/group[@name = current()/@object])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;spawn&gt; on a map other than of a list of it, in a free cell'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- covered: by the game, in an action or the played screen's timer, one
       of a list of the map it names in a free cell at random, if there is
       one: const spot = freeSpot(); if (spot) { tiles.push({ spot, value: 2, pairs: 0 }); } -->
  <xsl:template match="object/actions/action/spawn[@object and @into][count(*) = 1][free[not(@* or node())]] | state/timers/timer/spawn[@object and @into][count(*) = 1][free[not(@* or node())]] | state/conditions/condition/spawn[@object and @into][count(*) = 1][free[not(@* or node())]]" mode="covers">
    <xsl:if test="not($cell-maps[@name = current()/@into]/group/group[@name = current()/@object]) or $cell-maps//spawn[free] or count(ancestor::state[1] | $played) != 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;spawn into&gt; other than of a list of that map, in a free cell, in the played screen'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="spawn/@into" mode="covers" />
  <xsl:template match="spawn[@into]" mode="do" priority="2">
    <xsl:variable name="list" select="$cell-maps[@name = current()/@into]/group[group/@name = current()/@object]" />
    <!-- one spot for each spawn of the same verbs -->
    <xsl:choose>
      <xsl:when test="preceding-sibling::spawn[@into]">spot = </xsl:when>
      <xsl:when test="following-sibling::spawn[@into]">let spot = </xsl:when>
      <xsl:otherwise>const spot = </xsl:otherwise>
    </xsl:choose>
    <xsl:text>freeSpot();&#10;if (spot) { </xsl:text>
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="count($list | $record-lists) = count($record-lists)">
        <xsl:text>.push(</xsl:text>
        <xsl:for-each select="$list"><xsl:call-template name="map-list-start" /></xsl:for-each>
        <xsl:text>); }</xsl:text>
      </xsl:when>
      <xsl:otherwise>.push(spot); }</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="spawn" mode="cell">
    <xsl:text>const spot = freeSpot(next);&#10;if (spot) { </xsl:text>
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="ancestor::map[1]/group[@name = current()/@object]" /></xsl:call-template>
    <xsl:text>.push(spot); }</xsl:text>
  </xsl:template>
  <xsl:template match="spawn/@object" mode="covers" />

  <xsl:template match="spawn" mode="touch">
    <xsl:param name="who" />
    <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="lines"><xsl:call-template name="spawned"><xsl:with-param name="from" select="$who" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="count">
        <!-- so many, each its own, while there is room -->
        <xsl:value-of select="concat('for (let i = 0; i &lt; ', normalize-space(count))" />
        <xsl:if test="$piece/most"><xsl:value-of select="concat(' &amp;&amp; ', $list, '.length &lt; ', normalize-space($piece/most))" /></xsl:if>
        <xsl:value-of select="concat('; ++i) {&#10;&#9;', '')" />
        <xsl:call-template name="replace"><xsl:with-param name="text" select="$lines" /><xsl:with-param name="from" select="'&#10;'" /><xsl:with-param name="to" select="'&#10;&#9;'" /></xsl:call-template>
        <xsl:text>&#10;}</xsl:text>
      </xsl:when>
      <xsl:when test="$piece/most">
        <xsl:value-of select="concat('if (', $list, '.length &lt; ', normalize-space($piece/most), ') {&#10;&#9;')" />
        <xsl:call-template name="replace"><xsl:with-param name="text" select="$lines" /><xsl:with-param name="from" select="'&#10;'" /><xsl:with-param name="to" select="'&#10;&#9;'" /></xsl:call-template>
        <xsl:text>&#10;}</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$lines" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- In an action its <most> there already ends the action; in a cell's
       timer only this one is left out. -->
  <xsl:template match="spawn" mode="do">
    <xsl:param name="self" />
    <xsl:param name="who" select="''" />
    <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
    <xsl:variable name="from">
      <xsl:choose>
        <xsl:when test="$who != ''"><xsl:value-of select="$who" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="lines"><xsl:call-template name="spawned"><xsl:with-param name="from" select="$from" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="$piece/most and parent::action">
        <xsl:value-of select="concat('if (', $list, '.length &gt;= ', normalize-space($piece/most), ') { return; }&#10;', $lines)" />
      </xsl:when>
      <xsl:when test="count">
        <!-- so many, each its own, while there is room -->
        <xsl:value-of select="concat('for (let i = 0; i &lt; ', normalize-space(count))" />
        <xsl:if test="$piece/most"><xsl:value-of select="concat(' &amp;&amp; ', $list, '.length &lt; ', normalize-space($piece/most))" /></xsl:if>
        <xsl:value-of select="concat('; ++i) {&#10;&#9;', '')" />
        <xsl:call-template name="replace"><xsl:with-param name="text" select="$lines" /><xsl:with-param name="from" select="'&#10;'" /><xsl:with-param name="to" select="'&#10;&#9;'" /></xsl:call-template>
        <xsl:text>&#10;}</xsl:text>
      </xsl:when>
      <xsl:when test="$piece/most">
        <xsl:value-of select="concat('if (', $list, '.length &lt; ', normalize-space($piece/most), ') {&#10;&#9;')" />
        <xsl:call-template name="replace"><xsl:with-param name="text" select="$lines" /><xsl:with-param name="from" select="'&#10;'" /><xsl:with-param name="to" select="'&#10;&#9;'" /></xsl:call-template>
        <xsl:text>&#10;}</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$lines" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The new one, from `from` (duckling or shard), onto its list. -->
  <xsl:template name="spawned">
    <xsl:param name="from" />
    <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="width"><xsl:call-template name="own-size"><xsl:with-param name="self" select="$piece" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="height"><xsl:call-template name="own-size"><xsl:with-param name="self" select="$piece" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat($list, '.push({&#10;')" />
    <xsl:choose>
      <xsl:when test="position[x/centered//self and y/centered//self]">
        <!-- worked out from what spawns it, its middle there -->
        <xsl:text>&#9;position: { </xsl:text>
        <xsl:for-each select="position/x | position/y">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:value-of select="concat(local-name(), ': ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="centered" /><xsl:with-param name="self" select="ancestor::object[1]" /></xsl:call-template>
          <xsl:value-of select="concat(' - ', (number(local-name() = 'x') * $width + number(local-name() = 'y') * $height) div 2)" />
        </xsl:for-each>
        <xsl:text> },&#10;</xsl:text>
      </xsl:when>
      <xsl:when test="position">
        <xsl:text>&#9;position: </xsl:text>
        <xsl:call-template name="pair"><xsl:with-param name="of" select="position" /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
        <xsl:text>,&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="half">
          <xsl:choose>
            <xsl:when test="string(number($width)) = 'NaN' and $piece/sprite[1]/circle"><xsl:call-template name="value"><xsl:with-param name="node" select="$piece/sprite[1]/circle/radius" /><xsl:with-param name="self" select="$piece" /></xsl:call-template></xsl:when>
            <xsl:otherwise><xsl:value-of select="$width div 2" /></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:variable name="half-height">
          <xsl:choose>
            <xsl:when test="string(number($height)) = 'NaN' and $piece/sprite[1]/circle"><xsl:value-of select="$half" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="$height div 2" /></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:value-of select="concat('&#9;position: { x: ', $from, '.position.x + ', $from, '.size.x / 2 - ', $half, ', y: ', $from, '.position.y + ', $from, '.size.y / 2 - ', $half-height, ' },&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>&#9;velocity: </xsl:text>
    <xsl:choose>
      <xsl:when test="velocity"><xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /><xsl:with-param name="self" select="ancestor::object[1]" /></xsl:call-template></xsl:when>
      <xsl:when test="$piece/velocity"><xsl:call-template name="pair"><xsl:with-param name="of" select="$piece/velocity" /><xsl:with-param name="self" select="$piece" /></xsl:call-template></xsl:when>
      <xsl:otherwise>{ x: 0, y: 0 }</xsl:otherwise>
    </xsl:choose>
    <xsl:text>,&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;size: { x: ', $width, ', y: ', $height, ' },&#10;')" />
    <xsl:if test="acceleration">
      <xsl:text>&#9;acceleration: </xsl:text>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="acceleration" /><xsl:with-param name="self" select="ancestor::object[1]" /></xsl:call-template>
      <xsl:text>,&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$piece/animation"><xsl:text>&#9;age: 0,&#10;</xsl:text></xsl:if>
    <xsl:call-template name="faller-fields"><xsl:with-param name="piece" select="$piece[count(. | $fallers) = count($fallers)]" /></xsl:call-template>
    <xsl:for-each select="$piece/timers/timer[after]">
      <xsl:value-of select="'&#9;'" />
      <xsl:call-template name="timer-name" />
      <xsl:text>: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="after" /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
      <xsl:text>, // till it goes off, once&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>});</xsl:text>
  </xsl:template>
</xsl:stylesheet>
