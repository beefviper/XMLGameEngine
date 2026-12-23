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
    <xsl:choose>
      <xsl:when test="$round and not(ancestor::collision/@edge)"><xsl:value-of select="concat('bounceOff(', $thing, ', other, side);')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('bounce(', $thing, ', side);')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="bounce" mode="verb">
<xsl:if test="$round and //collision[not(@edge)]/bounce">
// Back off what it met, as fast as it came: straight back from a side, and aside
// from what is round.
inline void bounceOff(Thing&amp; thing, const Thing&amp; other, Side side)
{
	const Way way = wayApart(thing, other, side);
	const float speed = along(thing.velocity, way.out);
	if (speed &lt; 0) { thing.velocity -= way.out * (2 * speed); }
}
</xsl:if>
<xsl:if test="not($round) or //collision[@edge]/bounce">// Back from the side it reached, as fast as it came.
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
</xsl:if></xsl:template>
</xsl:stylesheet>
