<?xml version="1.0" encoding="UTF-8"?>
<!-- reverse.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <reverse />: back the way it came. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="timer/reverse | collision/reverse | action/reverse" mode="knows"><xsl:if test="not(ancestor::objects) or ancestor::map">by nothing that moves freely</xsl:if></xsl:template>

  <xsl:template match="reverse" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('reverse(', $it, ');')" /></xsl:template>

  <xsl:template match="reverse" mode="function-of">
    <xsl:text>
// Back the way it came, as fast.
function reverse(thing) {
  thing.velocityX = -thing.velocityX;
  thing.velocityY = -thing.velocityY;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
