<?xml version="1.0" encoding="UTF-8"?>
<!-- hunt.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <hunt> by a <hop>: of the four slanting leaps the one that lands nearest to what
     it hunts. A <hunt> through a map is walking.xsl's. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="hunt[hop]" mode="knows" priority="4">
    <xsl:choose>
      <xsl:when test="//hunt[not(hop)]">by hops beside one through a map</xsl:when>
      <xsl:when test="not(hop/x and hop/y and hop/seconds)">by hops along a row or a column, or at once</xsl:when>
      <xsl:when test="not(@object = //objects//*[self::object or self::member]/@name)">of a group</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hunt/hop" mode="knows" priority="4" />

  <!-- leapTowards(hornet, pip, across, down, bounce, height) -->
  <xsl:template match="hunt[hop]" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:value-of select="concat('leapTowards(', $it, ', ')" />
    <xsl:apply-templates select="//objects//*[self::object or self::member][@name = current()/@object][1]" mode="called" />
    <xsl:for-each select="hop/x | hop/y"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>, </xsl:text><xsl:apply-templates select="hop/seconds" mode="value" />
    <xsl:for-each select="hop/arc"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="hunt[hop]" mode="function-of" priority="2">
    <xsl:text>
// Leaps the slanting way that lands nearest to another thing.
function leapTowards(thing, other, across, down, seconds</xsl:text><xsl:if test="$arched">, arc</xsl:if><xsl:text>) {
  if (thing.leap</xsl:text><xsl:if test="$hides"> || !other.visible</xsl:if><xsl:text>) return;
  const offX = thing.x + thing.width / 2 - other.x - other.width / 2;
  const offY = thing.y + thing.height / 2 - other.y - other.height / 2;
  const ways = [[-across, -down], [across, -down], [-across, down], [across, down]];
  ways.sort((one, two) => Math.hypot(offX + one[0], offY + one[1]) - Math.hypot(offX + two[0], offY + two[1]));
  ways.some(([x, y]) => leap(thing, x, y, seconds</xsl:text><xsl:if test="$arched">, arc</xsl:if><xsl:text>));
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
