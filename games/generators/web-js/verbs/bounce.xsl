<?xml version="1.0" encoding="UTF-8"?>
<!-- bounce.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <bounce /> at a side of the window or of another thing: back off it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/bounce[not(node())]" mode="knows" />

  <xsl:template match="bounce" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('bounce(', $it, ', side);')" /></xsl:template>

  <xsl:template match="bounce" mode="function-of">
    <xsl:text>
</xsl:text>
    <xsl:choose>
      <xsl:when test="//collision[not(@edge)]/bounce">// Back off what it met with that side of it, at the same speed.</xsl:when>
      <xsl:otherwise>// Back off a side of the window at the same speed.</xsl:otherwise>
    </xsl:choose>
    <xsl:text>
function bounce(thing, side) {
  if (side === 'left') thing.velocityX = Math.abs(thing.velocityX);
  if (side === 'right') thing.velocityX = -Math.abs(thing.velocityX);
  if (side === 'top') thing.velocityY = Math.abs(thing.velocityY);
  if (side === 'bottom') thing.velocityY = -Math.abs(thing.velocityY);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
