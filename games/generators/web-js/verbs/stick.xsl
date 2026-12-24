<?xml version="1.0" encoding="UTF-8"?>
<!-- stick.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <stick />: at a side of the window it stops there, and at a thing it touches it goes no further into it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision//stick" mode="knows" />

  <xsl:template match="stick" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('stick(', $it, ', side);')" /></xsl:template>
  <xsl:template match="collision[not(@edge)]//stick" mode="do" priority="1"><xsl:param name="it" /><xsl:value-of select="concat('slideAlong(', $it, ', side);')" /></xsl:template>

  <xsl:template match="stick" mode="function-of">
    <xsl:if test="//collision[@edge]//stick"><xsl:text>
// Kept inside a side of the window, against it: it goes no further that way.
function stick(thing, side) {
  if (side === 'left') {
    thing.x = 0;
    thing.velocityX = Math.max(thing.velocityX, 0);
  }
  if (side === 'right') {
    thing.x = windowWidth - thing.width;
    thing.velocityX = Math.min(thing.velocityX, 0);
  }
  if (side === 'top') {
    thing.y = 0;
    thing.velocityY = Math.max(thing.velocityY, 0);
  }
  if (side === 'bottom') {
    thing.y = windowHeight - thing.height;
    thing.velocityY = Math.min(thing.velocityY, 0);
  }
}
</xsl:text></xsl:if>
    <xsl:if test="//collision[not(@edge)]//stick"><xsl:text>
// Goes no further into what it met with this side, only along it.
function slideAlong(thing, side) {
  if (side === 'left') thing.velocityX = Math.max(thing.velocityX, 0);
  if (side === 'right') thing.velocityX = Math.min(thing.velocityX, 0);
  if (side === 'top') thing.velocityY = Math.max(thing.velocityY, 0);
  if (side === 'bottom') thing.velocityY = Math.min(thing.velocityY, 0);
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
