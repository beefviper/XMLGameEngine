<?xml version="1.0" encoding="UTF-8"?>
<!-- seek.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <seek object="wasp">: the way a thing goes turns towards another, so many degrees
     a second. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="seekers" select="($kinds | $outer-groups)[seek]" />

  <xsl:template match="object/seek | group/seek | seek/@object" mode="knows" />
  <xsl:template match="seek" mode="knows" priority="1">
    <xsl:if test="ancestor::map or not(($objects | $kinds | $outer-groups)[not(ancestor::map)]/@name = @object)">of what is not there, or in a map</xsl:if>
  </xsl:template>

  <!-- turnTowards(guard, wasp, 120 * elapsed); in a frame -->
  <xsl:template match="object | group" mode="seek-call">
    <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="it"><xsl:apply-templates select="." mode="it" /></xsl:variable>
    <xsl:variable name="line">
      <xsl:value-of select="concat('turnTowards(', $it, ', ')" />
      <xsl:call-template name="nearest-of"><xsl:with-param name="name" select="seek/@object" /><xsl:with-param name="thing" select="string($it)" /></xsl:call-template>
      <xsl:text>, </xsl:text><xsl:apply-templates select="seek" mode="value"><xsl:with-param name="wrap" select="2" /></xsl:apply-templates><xsl:text> * elapsed);</xsl:text>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$loop != ''"><xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { ', $line, ' }&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $line, '&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="seek" mode="verb">
// The way it goes turns towards the other by no more than that, as fast as before.
inline void turnTowards(Thing&amp; thing, const Thing* to, float degrees)
{
	if (!to<xsl:if test="$dying"> || !to->visible || !thing.visible</xsl:if>) { return; }
	const sf::Vector2f way = towards(thing, *to);
	if (way == sf::Vector2f{} || thing.velocity == sf::Vector2f{}) { return; }
	const float most = degrees * std::numbers::pi_v&lt;float&gt; / 180;
	const float now = std::atan2(thing.velocity.y, thing.velocity.x);
	const float turn = std::remainder(std::atan2(way.y, way.x) - now, 2 * std::numbers::pi_v&lt;float&gt;);
	const float after = now + std::clamp(turn, -most, most);
	thing.velocity = std::hypot(thing.velocity.x, thing.velocity.y) * sf::Vector2f{ std::cos(after), std::sin(after) };
}
</xsl:template>
</xsl:stylesheet>
