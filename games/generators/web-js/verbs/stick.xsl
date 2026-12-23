<?xml version="1.0" encoding="UTF-8"?>
<!-- stick.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <stick /> at a side of the window: it stops there. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[@edge]/stick" mode="knows" />

  <xsl:template match="stick" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('stick(', $it, ', side);')" /></xsl:template>

  <xsl:template match="stick" mode="function-of">
    <xsl:text>
// Stopped at a side of the window, against it.
function stick(thing, side) {
  if (side === 'left' || side === 'right') thing.velocityX = 0;
  else thing.velocityY = 0;
  if (side === 'left') thing.x = 0;
  if (side === 'right') thing.x = windowWidth - thing.width;
  if (side === 'top') thing.y = 0;
  if (side === 'bottom') thing.y = windowHeight - thing.height;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
