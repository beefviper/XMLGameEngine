<?xml version="1.0" encoding="UTF-8"?>
<!-- bounce.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <bounce />: off the edge of the window it reached, or off what it touched. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- where what touches has corners, or is touched where it is drawn, and so may face any way -->
  <xsl:variable name="slanting" select="($round or $pixels or $settling) and $touch-rules//bounce" />
  <xsl:variable name="shared" select="$touches//bounce[node()]" />

  <xsl:template match="collision/bounce[not(@*)]" mode="knows" />
  <xsl:template match="bounce" mode="statement">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="$slanting and not(ancestor::collision/@edge)"><xsl:value-of select="concat('bounceOff(', $thing, ', other, side')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('bounce(', $thing, ', side')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="node()"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="bounce" mode="verb">
<xsl:variable name="how-fast"><xsl:choose><xsl:when test="$shared">with that share of the speed it came at</xsl:when><xsl:otherwise>as fast as it came</xsl:otherwise></xsl:choose></xsl:variable>
<xsl:variable name="share"><xsl:if test="$shared">, float share = 1</xsl:if></xsl:variable>
<xsl:variable name="times"><xsl:if test="$shared"> * share</xsl:if></xsl:variable>
<xsl:if test="$slanting">
// Back off what it met, <xsl:value-of select="$how-fast" />: straight back from a side, and aside
// from what is <xsl:choose><xsl:when test="$round">round</xsl:when><xsl:otherwise>drawn aslant</xsl:otherwise></xsl:choose>.
inline void bounceOff(Thing&amp; thing, const Thing&amp; other, Side side<xsl:value-of select="$share" />)
{
	const Way way = wayApart(thing, other, side);
	const float speed = along(thing.velocity, way.out);
<xsl:choose><xsl:when test="$settling">	if (speed >= 0) { return; }
	const bool settles = <xsl:if test="$shared">share &lt;= 1 &amp;&amp; </xsl:if>-speed &lt; settlingSpeed(thing, way.out);
<xsl:if test="$rubbing">	const sf::Vector2f before = thing.velocity;
</xsl:if>	thing.velocity -= way.out * ((settles ? 1 : <xsl:choose><xsl:when test="$shared">1 + share</xsl:when><xsl:otherwise>2.0f</xsl:otherwise></xsl:choose>) * speed);
<xsl:if test="$rubbing">	rub(thing, other, way.out, {}, before);
</xsl:if></xsl:when><xsl:otherwise>	if (speed &lt; 0) { thing.velocity -= way.out * (<xsl:choose><xsl:when test="$shared">(1 + share)</xsl:when><xsl:otherwise>2</xsl:otherwise></xsl:choose> * speed); }
</xsl:otherwise></xsl:choose>}
</xsl:if>
<xsl:if test="(not($slanting) or //collision[@edge]//bounce) and //bounce[not(ancestor::collisions/lockstep)]">// Back from the side it reached, <xsl:value-of select="$how-fast" />.
inline void bounce(Thing&amp; thing, Side side<xsl:value-of select="$share" />)
{
<xsl:choose><xsl:when test="$shared">	const auto back = [share](float speed) { return speed &lt; 0 ? -speed * share : speed; };
	switch (side)
	{
	case Side::Left: thing.velocity.x = back(thing.velocity.x); break;
	case Side::Right: thing.velocity.x = -back(-thing.velocity.x); break;
	case Side::Top: thing.velocity.y = back(thing.velocity.y); break;
	case Side::Bottom: thing.velocity.y = -back(-thing.velocity.y); break;
	}
</xsl:when><xsl:otherwise>	switch (side)
	{
	case Side::Left: thing.velocity.x = std::abs(thing.velocity.x); break;
	case Side::Right: thing.velocity.x = -std::abs(thing.velocity.x); break;
	case Side::Top: thing.velocity.y = std::abs(thing.velocity.y); break;
	case Side::Bottom: thing.velocity.y = -std::abs(thing.velocity.y); break;
	}
</xsl:otherwise></xsl:choose>}
</xsl:if></xsl:template>
</xsl:stylesheet>
