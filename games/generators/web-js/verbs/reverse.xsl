<?xml version="1.0" encoding="UTF-8"?>
<!-- reverse.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <reverse />: back the way it came. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="timer/reverse | collision/reverse | action/reverse" mode="knows"><xsl:if test="not(ancestor::objects)">by nothing that moves</xsl:if><xsl:if test="ancestor::map and //objects//reverse[not(ancestor::map)]">where what moves freely does too</xsl:if></xsl:template>

  <xsl:template match="reverse" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('reverse(', $it, ');')" /></xsl:template>

  <xsl:template match="reverse" mode="function-of">
    <xsl:choose><xsl:when test="ancestor::map"><xsl:text>
// Goes on back the way it came.
function reverse(thing) {
  const back = { left: 'right', right: 'left', up: 'down', down: 'up' };
  thing.direction = back[thing.direction];
}
</xsl:text></xsl:when><xsl:otherwise>
    <xsl:text>
// Back the way it came, as fast.
function reverse(thing) {
  thing.velocityX = -thing.velocityX;
  thing.velocityY = -thing.velocityY;
</xsl:text>
    <xsl:variable name="its" select="$walkers[(. | ancestor::group)//reverse]" />
    <xsl:if test="$its"><xsl:value-of select="concat('  ', substring('if (thing.walk) ', 1, 99 * boolean($movable[count(. | $walkers) != count($walkers)][(. | ancestor::group)//reverse])), 'thing.facing = back[thing.facing];&#10;')" /></xsl:if>
    <xsl:text>}
</xsl:text></xsl:otherwise></xsl:choose>
  </xsl:template>
</xsl:stylesheet>
