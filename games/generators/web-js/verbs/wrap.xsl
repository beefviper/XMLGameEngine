<?xml version="1.0" encoding="UTF-8"?>
<!-- wrap.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <wrap />: out of one side of the window and in at the other. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[@edge]/wrap" mode="knows" />

  <xsl:template match="wrap" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('wrap(', $it, ', side);')" /></xsl:template>

  <xsl:template match="wrap" mode="function-of">
    <xsl:text>
// Wholly out of one side of the window, it comes in again at the other, a window
// and its own size away, so that things in a row keep their spacing.
function wrap(thing, side) {
  const across = windowWidth + thing.width;
  const down = windowHeight + thing.height;
  if (side === 'left' &amp;&amp; thing.velocityX &lt; 0 &amp;&amp; thing.x &lt;= -thing.width) thing.x += across;
  if (side === 'right' &amp;&amp; thing.velocityX > 0 &amp;&amp; thing.x >= windowWidth) thing.x -= across;
  if (side === 'top' &amp;&amp; thing.velocityY &lt; 0 &amp;&amp; thing.y &lt;= -thing.height) thing.y += down;
  if (side === 'bottom' &amp;&amp; thing.velocityY > 0 &amp;&amp; thing.y >= windowHeight) thing.y -= down;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
