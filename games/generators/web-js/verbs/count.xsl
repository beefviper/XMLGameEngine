<?xml version="1.0" encoding="UTF-8"?>
<!-- count.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <count>: how many of a class there are on the maps. About a cell: how many are
     where a thing stands, about it or in the one cell beside it a <beside> names, on any map laid in the same place. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="count[@who = 'self'][here][not(*[not(self::here)])]" mode="knows">
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:variable name="others" select="$maps[*[self::object or self::group]/@class = current()/@class]" />
    <xsl:choose>
      <xsl:when test="not($map and (ancestor::action or ancestor::collision))">by a thing that stands in no cell</xsl:when>
      <xsl:when test="not($others)">of a class that is on no map</xsl:when>
      <xsl:when test="$others[normalize-space(tile) != normalize-space($map/tile) or normalize-space(position) != normalize-space($map/position)]">over a map laid in another place</xsl:when>
      <xsl:when test="not(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable/@name = @into)">into a number it does not have</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- how many are in the cells about it, or only of those that are like it -->
  <xsl:template match="count[@who = 'self'][around][not(*[not(self::around)])]" mode="knows">
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:variable name="others" select="$maps[*[self::object or self::group]/@class = current()/@class]" />
    <xsl:choose>
      <xsl:when test="not($map and (ancestor::action or ancestor::collision))">by a thing that stands in no cell</xsl:when>
      <xsl:when test="not($others)">of a class that is on no map</xsl:when>
      <xsl:when test="$others[normalize-space(tile) != normalize-space($map/tile) or normalize-space(position) != normalize-space($map/position)]">over a map laid in another place</xsl:when>
      <xsl:when test="not(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable/@name = @into)">into a number it does not have</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- how many are in the one cell beside it, of a class or of anything -->
  <xsl:template match="count[@who = 'self'][beside][not(*[not(self::beside)])]" mode="knows">
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:variable name="others" select="$maps[*[self::object or self::group]/@class = current()/@class]" />
    <xsl:choose>
      <xsl:when test="not($map and (ancestor::action or ancestor::collision))">by a thing that stands in no cell</xsl:when>
      <xsl:when test="$map/cells/*">beside a cell that is not square</xsl:when>
      <xsl:when test="@class and not($others)">of a class that is on no map</xsl:when>
      <xsl:when test="$others[normalize-space(tile) != normalize-space($map/tile) or normalize-space(position) != normalize-space($map/position)]">over a map laid in another place</xsl:when>
      <xsl:when test="not(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable/@name = @into)">into a number it does not have</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="count/beside | count/beside/@direction | trigger/beside | trigger/beside/@direction" mode="knows" />
  <!-- 1, 0: across and down to the cell a <beside> names -->
  <xsl:template match="beside" mode="offset">
    <xsl:value-of select="contains(@direction, 'right') - contains(@direction, 'left')" /><xsl:text>, </xsl:text><xsl:value-of select="contains(@direction, 'down') - contains(@direction, 'up')" />
  </xsl:template>
  <xsl:template match="count[not(*)]" mode="knows">
    <xsl:if test="$kinds[ancestor-or-self::*[@class][1]/@class = current()/@class][not(ancestor::map) or self::object]">of what may be out of play</xsl:if>
    <xsl:if test="not(contains(@into, '.'))">into no thing's number</xsl:if>
  </xsl:template>
  <xsl:template match="count[not(*)]" mode="do" priority="2">
    <xsl:apply-templates select="@into" mode="value" /><xsl:text> = </xsl:text>
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/@class]" /></xsl:call-template>
    <xsl:text>.length;</xsl:text>
  </xsl:template>
  <xsl:template match="count/around | around/straight | around/alike | around/alike/@variable" mode="knows" />
  <!-- sameCell(spot, crate), or beside(each, tile) && each.value === tile.value -->
  <xsl:template match="count | trigger" mode="counts-if">
    <xsl:param name="each" />
    <xsl:param name="it" />
    <xsl:value-of select="concat(substring('sameCell', 1, 8 * boolean(here)), substring('isAt', 1, 4 * boolean(beside)), substring('beside', 1, 6 * boolean(around/straight)), substring('around', 1, 6 * boolean(around[not(straight)])), '(', $each, ', ', $it)" />
    <xsl:for-each select="beside"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="offset" /></xsl:for-each>
    <xsl:text>)</xsl:text>
    <xsl:for-each select="around/alike">
      <xsl:variable name="field"><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat(' &amp;&amp; ', $each, '.', $field, ' === ', $it, '.', $field)" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="count/@who | count/@class | count/@into | count/here" mode="knows" />

  <xsl:template match="count" mode="do">
    <xsl:param name="it" />
    <xsl:variable name="counted" select="$maps/*[@class = current()/@class]" />
    <xsl:variable name="one"><xsl:choose><xsl:when test="count($counted) = 1"><xsl:apply-templates select="$counted" mode="one" /></xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="each"><xsl:choose><xsl:when test="$one = $it">each</xsl:when><xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:value-of select="concat($it, '.')" /><xsl:call-template name="field-name"><xsl:with-param name="name" select="@into" /></xsl:call-template><xsl:text> = </xsl:text>
    <xsl:if test="not(@class)"><xsl:value-of select="concat('thingAt(', $it, ', ')" /><xsl:apply-templates select="beside" mode="offset" /><xsl:text>) ? 1 : 0;</xsl:text></xsl:if>
    <xsl:if test="@class">
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$counted" /></xsl:call-template>
    <xsl:value-of select="concat('.filter(', $each, ' =&gt; ')" />
    <xsl:apply-templates select="." mode="counts-if"><xsl:with-param name="each" select="$each" /><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:text>).length;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
