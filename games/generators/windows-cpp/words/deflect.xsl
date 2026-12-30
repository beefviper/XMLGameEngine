<?xml version="1.0" encoding="UTF-8"?>
<!-- deflect.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <deflect>degrees</deflect>: off what it touched, at an angle set by where. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[not(@edge)]/deflect" mode="knows" />
  <xsl:template match="deflect" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('deflect(', $thing, ', other, side, ')" />
    <xsl:apply-templates select="." mode="value" />
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="deflect" mode="verb">
// Off the other, as fast as it came: straight back from the middle of the side
// it hit, and up to `widest` degrees from that towards the end it hit nearer.
inline void deflect(Thing&amp; thing, const Thing&amp; other, Side side, float widest)
{
	const sf::Vector2f apart = (thing.position + thing.size / 2.0f) - (other.position + other.size / 2.0f);
	const bool beside = side == Side::Left || side == Side::Right;
	const float along = std::clamp(beside ? apart.y / (other.size.y / 2) : apart.x / (other.size.x / 2), -1.0f, 1.0f);
	const float angle = widest * along<xsl:if test="not($tabled)"> * std::numbers::pi_v&lt;float&gt; / 180</xsl:if>;

	const float speed = std::hypot(thing.velocity.x, thing.velocity.y);
	const float away = speed * <xsl:choose><xsl:when test="$tabled">cosineOf(directionOf(angle))</xsl:when><xsl:otherwise>std::cos(angle)</xsl:otherwise></xsl:choose>;
	const float across = speed * <xsl:choose><xsl:when test="$tabled">sineOf(directionOf(angle))</xsl:when><xsl:otherwise>std::sin(angle)</xsl:otherwise></xsl:choose>;
	switch (side)
	{
	case Side::Left: thing.velocity = { away, across }; break;
	case Side::Right: thing.velocity = { -away, across }; break;
	case Side::Top: thing.velocity = { across, away }; break;
	case Side::Bottom: thing.velocity = { across, -away }; break;
	}
}
</xsl:template>
</xsl:stylesheet>
