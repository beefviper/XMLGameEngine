<?xml version="1.0" encoding="UTF-8"?>
<!-- wrap.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <wrap />: out of one side of the window and in at the other. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[@edge]/wrap" mode="knows" />
  <xsl:template match="wrap" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('wrap(', $thing, ', side);')" />
  </xsl:template>
  <xsl:template match="wrap" mode="verb">
// Once wholly out at that side it comes in again at the other, a window and its
// own size away, so that things in a row keep their spacing.
inline void wrap(Thing&amp; thing, Side side)
{
	const sf::Vector2f away{ windowWidth + thing.size.x, windowHeight + thing.size.y };
	switch (side)
	{
	case Side::Left:
		if (thing.velocity.x &lt; 0 &amp;&amp; thing.position.x &lt;= -thing.size.x) { thing.position.x += away.x; }
		break;
	case Side::Right:
		if (thing.velocity.x > 0 &amp;&amp; thing.position.x >= windowWidth) { thing.position.x -= away.x; }
		break;
	case Side::Top:
		if (thing.velocity.y &lt; 0 &amp;&amp; thing.position.y &lt;= -thing.size.y) { thing.position.y += away.y; }
		break;
	case Side::Bottom:
		if (thing.velocity.y > 0 &amp;&amp; thing.position.y >= windowHeight) { thing.position.y -= away.y; }
		break;
	}
}
</xsl:template>
</xsl:stylesheet>
