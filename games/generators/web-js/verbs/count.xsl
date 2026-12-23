<?xml version="1.0" encoding="UTF-8"?>
<!-- count.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <count> about a cell: how many of a class are where a thing stands, on any map
     laid in the same place. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="count[@who = 'self'][here][not(*[not(self::here)])]" mode="knows">
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:variable name="others" select="$maps[*[self::object or self::group]/@class = current()/@class]" />
    <xsl:choose>
      <xsl:when test="not($map and (ancestor::action or ancestor::collision))">by a thing that stands in no cell</xsl:when>
      <xsl:when test="not($others)">of a class that is on no map</xsl:when>
      <xsl:when test="$others[normalize-space(tile) != normalize-space($map/tile) or normalize-space(position) != normalize-space($map/position)]">over a map laid in another place</xsl:when>
      <xsl:when test="not(ancestor::*[self::object or self::group][1]/variables/variable/@name = @into)">into a number it does not have</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="count/@who | count/@class | count/@into | count/here" mode="knows" />

  <xsl:template match="count" mode="do">
    <xsl:param name="it" />
    <xsl:variable name="counted" select="$maps/*[@class = current()/@class]" />
    <xsl:variable name="one"><xsl:choose><xsl:when test="count($counted) = 1"><xsl:apply-templates select="$counted" mode="one" /></xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="each"><xsl:choose><xsl:when test="$one = $it">each</xsl:when><xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:value-of select="concat($it, '.')" /><xsl:call-template name="field-name"><xsl:with-param name="name" select="@into" /></xsl:call-template><xsl:text> = </xsl:text>
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$counted" /></xsl:call-template>
    <xsl:value-of select="concat('.filter(', $each, ' =&gt; sameCell(', $each, ', ', $it, ')).length;')" />
  </xsl:template>

  <xsl:template match="count" mode="function-of">
    <xsl:text>
function sameCell(one, other) {
  return one.column === other.column &amp;&amp; one.row === other.row;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
