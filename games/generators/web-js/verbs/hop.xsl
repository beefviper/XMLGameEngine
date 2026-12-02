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
       pim.hop = { x: 0, y: -rowgap }; pim.airTime = hoptime; -->
  <xsl:template match="object/actions/action/hop[@direction = 'up' or @direction = 'down' or @direction = 'left' or @direction = 'right'][count(*) = 1][seconds]" mode="covers">
    <xsl:if test="../*[not(self::hop or self::play)] or seconds/@* or seconds/* or ancestor::object[1]//hop[not(seconds)] or count(../../action/hop[normalize-space(seconds) != normalize-space(current()/seconds)]) &gt; 0">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hop&gt; through the air other than in an action that only hops and plays, every hop of the thing as long'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="text() | seconds/node()" mode="covers" />
  </xsl:template>
  <!-- covered: by a piece of a map, a cell that way, the rest of the action
       only when it went: if (!stepWorker({ column: 0, row: -1 })) { return; } -->
  <xsl:template match="map/object/actions/action/hop[@direction = 'up' or @direction = 'down' or @direction = 'left' or @direction = 'right'][not(node())]" mode="covers" priority="2" />

  <xsl:template match="hop" mode="do">
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:variable name="distance">
      <xsl:choose>
        <xsl:when test="seconds"><xsl:call-template name="name-or-number"><xsl:with-param name="text" select="normalize-space(text())" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="2" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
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
          <xsl:when test="@direction = 'left' or @direction = 'right'"><xsl:value-of select="concat('x: ', $by, ', y: 0')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('x: 0, y: ', $by)" /></xsl:otherwise>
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
    <!-- alone: stepCursor({ column: 0, row: -1 }); -->
    <xsl:if test="following-sibling::*"><xsl:text>if (!</xsl:text></xsl:if>
    <xsl:call-template name="step-name"><xsl:with-param name="piece" select="$self" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="@direction = 'up'">({ column: 0, row: -1 })</xsl:when>
      <xsl:when test="@direction = 'down'">({ column: 0, row: 1 })</xsl:when>
      <xsl:when test="@direction = 'left'">({ column: -1, row: 0 })</xsl:when>
      <xsl:otherwise>({ column: 1, row: 0 })</xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="following-sibling::*">) { return; }</xsl:when>
      <xsl:otherwise>;</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
