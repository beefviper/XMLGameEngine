<?xml version="1.0" encoding="UTF-8"?>
<!-- stick.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <stick />: stops at the edge of the window. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[@edge]/stick" mode="knows" />
  <xsl:template match="stick" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('stick(', $thing, ', side);')" />
  </xsl:template>
  <xsl:template match="stick" mode="verb">
// Stops at the side it reached, no further out.
inline void stick(Thing&amp; thing, Side side)
{
	switch (side)
	{
	case Side::Left:
		thing.position.x = std::max(thing.position.x, 0.0f);
		thing.velocity.x = std::max(thing.velocity.x, 0.0f);
		break;
	case Side::Right:
		thing.position.x = std::min(thing.position.x, windowWidth - thing.size.x);
		thing.velocity.x = std::min(thing.velocity.x, 0.0f);
		break;
	case Side::Top:
		thing.position.y = std::max(thing.position.y, 0.0f);
		thing.velocity.y = std::max(thing.velocity.y, 0.0f);
		break;
	case Side::Bottom:
		thing.position.y = std::min(thing.position.y, windowHeight - thing.size.y);
		thing.velocity.y = std::min(thing.velocity.y, 0.0f);
		break;
	}
}
</xsl:template>
</xsl:stylesheet>
