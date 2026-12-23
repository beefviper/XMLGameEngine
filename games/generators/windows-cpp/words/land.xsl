<?xml version="1.0" encoding="UTF-8"?>
<!-- land.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <land />: coming down onto the top of what it touched, it stands there. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[not(@edge)]//land" mode="knows">
    <xsl:variable name="met" select="ancestor::collision/@class | ancestor::collision/@object" />
    <xsl:if test="($kinds | $outer-groups)[(@name | @class) = $met or generate-id() = generate-id(current()/ancestor::collisions/..)]/descendant-or-self::*/collisions/type or ($kinds | $outer-groups)[(@name | @class) = $met or generate-id() = generate-id(current()/ancestor::collisions/..)]/ancestor::group/collisions/type">where something is met by what is drawn of it</xsl:if>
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
	if (side != Side::Bottom || thing.velocity.y &lt; 0<xsl:if test="$climbs"> || thing.climbing</xsl:if>) { return; }
	thing.position.y = other.position.y - thing.size.y;
	thing.velocity.y = 0;
<xsl:if test="$footed">	thing.grounded = true;
</xsl:if><xsl:if test="$jumps">	if (thing.jumping)
	{
		thing.jumping = false;
		thing.velocity.x = thing.across;
	}
</xsl:if>}
</xsl:template>
</xsl:stylesheet>
