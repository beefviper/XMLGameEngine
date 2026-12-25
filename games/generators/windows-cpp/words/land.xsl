<?xml version="1.0" encoding="UTF-8"?>
<!-- land.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <land />: coming down onto the top of what it touched, it stands there. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[not(@edge)]//land" mode="knows" />
  <!-- on its feet its keys decide at once how fast it goes across -->
  <xsl:variable name="keyed-steps" select="$footed[.//action/move][count(. | $slithering) != count($slithering)]" />
  <xsl:template match="land" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('land(', $thing, ', other, side);')" />
  </xsl:template>
  <xsl:template match="land" mode="verb">
// Come down onto the top of another, it stands there. A touch of any other side
// does nothing.
inline void land(Thing&amp; thing, const Thing&amp; other, Side side)
{
	if (side != Side::Bottom || thing.velocity.y &lt; 0<xsl:if test="$climbs"> || thing.climbing</xsl:if>) { return; }
<xsl:choose>
  <xsl:when test="$pixels-or-boxes">	if (!thing.byPixels &amp;&amp; !other.byPixels) { thing.position.y = other.position.y - thing.size.y; }
</xsl:when>
  <xsl:when test="$pixels" />
  <xsl:otherwise>	thing.position.y = other.position.y - thing.size.y;
</xsl:otherwise>
</xsl:choose>	thing.velocity.y = 0;
<xsl:if test="$footed">	thing.grounded = true;
</xsl:if><xsl:choose>
  <xsl:when test="$jumps and $keyed-steps">	if (thing.jumping)
	{
		thing.jumping = false;
		<xsl:if test="$slithering">if (thing.grip &lt;= 0) { </xsl:if>thing.velocity.x = thing.across;<xsl:if test="$slithering"> } // what slides goes on</xsl:if>
	}
</xsl:when>
  <xsl:when test="$jumps">	thing.jumping = false;
</xsl:when>
</xsl:choose>}
</xsl:template>
</xsl:stylesheet>
