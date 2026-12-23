<?xml version="1.0" encoding="UTF-8"?>
<!-- land.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <land />: coming down onto the top of what it touched, it stands there. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[not(@edge)]//land" mode="knows">
    <xsl:if test="//jump or //climb or $pixels">where something jumps, climbs or is met by what is drawn of it</xsl:if>
  </xsl:template>
  <xsl:template match="land" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('land(', $thing, ', other, side);')" />
  </xsl:template>
  <xsl:template match="land" mode="verb">
// Come down onto the top of another, it stands there. A touch of any other side
// does nothing.
inline void land(Thing&amp; thing, const Thing&amp; other, Side side)
{
	if (side != Side::Bottom || thing.velocity.y &lt; 0) { return; }
	thing.position.y = other.position.y - thing.size.y;
	thing.velocity.y = 0;
}
</xsl:template>
</xsl:stylesheet>
