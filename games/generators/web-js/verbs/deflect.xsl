<?xml version="1.0" encoding="UTF-8"?>
<!-- deflect.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <deflect>degrees</deflect> on a touch: off the other at an angle set by where
     along it the touch was. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[not(@edge)]/deflect" mode="knows" />

  <xsl:template match="deflect" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('deflect(', $it, ', other, side, ')" />
    <xsl:apply-templates select="." mode="value" />
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="deflect" mode="function-of">
    <xsl:text>
// Off another thing at the same speed: straight back off its middle, up to
// `widest` degrees towards the end it was met nearer to.
function deflect(thing, other, side, widest) {
  const speed = Math.hypot(thing.velocityX, thing.velocityY);
  const beside = side === 'left' || side === 'right';
  const off = beside
    ? (thing.y + thing.height / 2 - other.y - other.height / 2) / (other.height / 2)
    : (thing.x + thing.width / 2 - other.x - other.width / 2) / (other.width / 2);
  const angle = widest * Math.max(-1, Math.min(1, off));
  const back = speed * cosine(angle) * (side === 'left' || side === 'top' ? 1 : -1);
  const along = speed * sine(angle);
  thing.velocityX = beside ? back : along;
  thing.velocityY = beside ? along : back;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
