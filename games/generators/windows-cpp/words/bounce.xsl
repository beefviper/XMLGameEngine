<?xml version="1.0" encoding="UTF-8"?>
<!-- bounce.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <bounce />: off the edge of the window it reached, or off what it touched. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/bounce[not(node() | @*)]" mode="knows" />
  <xsl:template match="bounce" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('bounce(', $thing, ', side);')" />
  </xsl:template>
  <xsl:template match="bounce" mode="verb">
// Back from the side it reached, as fast as it came.
inline void bounce(Thing&amp; thing, Side side)
{
	switch (side)
	{
	case Side::Left: thing.velocity.x = std::abs(thing.velocity.x); break;
	case Side::Right: thing.velocity.x = -std::abs(thing.velocity.x); break;
	case Side::Top: thing.velocity.y = std::abs(thing.velocity.y); break;
	case Side::Bottom: thing.velocity.y = -std::abs(thing.velocity.y); break;
	}
}
</xsl:template>
</xsl:stylesheet>
