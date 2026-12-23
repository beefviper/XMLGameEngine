<?xml version="1.0" encoding="UTF-8"?>
<!-- knock.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <knock />: two that meet share what they carry by their <mass>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/mass | group/mass" mode="knows" />
  <xsl:template match="collision[not(@edge)]/knock" mode="knows">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]" />
    <xsl:variable name="met" select="$kinds[(. | ancestor::group)/collisions][not(current()/../@class) or (. | ancestor::group)/@class = current()/../@class][not(current()/../@object) or (. | ancestor::group | member)/@name = current()/../@object]" />
    <xsl:choose>
      <!-- it would go through that, to what lies on the other side of it -->
      <xsl:when test="$met[not(mass)]">into a thing with no mass</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="knock" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('knock(', $thing, ', other, side')" />
    <xsl:if test="node()"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="knock" mode="verb">
// Two that meet as things with weight: along the way apart they share what they
// carry by their masses, and across it each keeps its own. One with no mass is as
// heavy as can be. `bounciness` is from 0, on together, to 1, off at full speed.
inline void knock(Thing&amp; thing, Thing&amp; other, Side side, float bounciness = 1)
{
	const Way way = wayApart(thing, other, side);
	const float ease = thing.mass > 0 ? 1 / thing.mass : 0;
	const float otherEase = other.mass > 0 ? 1 / other.mass : 0;
	if (ease + otherEase &lt;= 0) { return; }
	const float share = ease / (ease + otherEase);
	thing.position += way.out * way.depth * share;
	other.position -= way.out * way.depth * (1 - share);

	const float closing = along(<xsl:choose><xsl:when test="$swinging">speedAt(other, way.point) - speedAt(thing, way.point)</xsl:when><xsl:otherwise>other.velocity - thing.velocity</xsl:otherwise></xsl:choose>, way.out);
	if (closing &lt;= 0) { return; }
<xsl:if test="$settling">	// on what does not move, what is pulled settles
	if (thing.mass &lt;= 0 ? closing &lt; settlingSpeed(other, -way.out) : other.mass &lt;= 0 &amp;&amp; closing &lt; settlingSpeed(thing, way.out)) { bounciness = 0; }
</xsl:if><xsl:if test="$rubbing">	const sf::Vector2f before = thing.velocity;
	const sf::Vector2f otherBefore = other.velocity;
</xsl:if>	const sf::Vector2f push = way.out * ((1 + bounciness) * closing);
	thing.velocity += push * share;
	other.velocity -= push * (1 - share);
<xsl:if test="$rubbing">	if (other.mass &lt;= 0) { rub(thing, other, way.out, <xsl:choose><xsl:when test="$swinging">speedAt(other, way.point)</xsl:when><xsl:otherwise>other.velocity</xsl:otherwise></xsl:choose>, before); }
	else if (thing.mass &lt;= 0) { rub(other, thing, -way.out, <xsl:choose><xsl:when test="$swinging">speedAt(thing, way.point)</xsl:when><xsl:otherwise>thing.velocity</xsl:otherwise></xsl:choose>, otherBefore); }
</xsl:if>}
</xsl:template>
</xsl:stylesheet>
