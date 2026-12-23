<?xml version="1.0" encoding="UTF-8"?>
<!-- aim.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <aim object="...">: the way to the nearest of them, which what the thing fires
     goes from then on. One with a <heading> is turned that way. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="aimers" select="$kinds[.//aim or ancestor::group/*//aim]" />

  <xsl:template match="aim | aim/@object" mode="knows">
    <xsl:if test="self::aim">
      <xsl:choose>
        <xsl:when test="not(ancestor::*[self::object or self::group])">by nothing</xsl:when>
        <xsl:when test="not(($objects | $kinds | $outer-groups)[not(ancestor::map)]/@name = @object)">at what is not there, or in a map</xsl:when>
        <xsl:when test="$aimers/facing and //fire">by what faces a way</xsl:when>
        <xsl:when test="$aimers[heading] and $aimers[not(heading)]">by some that turn and some that do not</xsl:when>
      </xsl:choose>
    </xsl:if>
  </xsl:template>

  <!-- aim(gun, nearest(gun, hounds)); -->
  <xsl:template match="aim" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="aim"><xsl:value-of select="concat('aim(', $thing, ', ')" /><xsl:call-template name="nearest-of"><xsl:with-param name="name" select="@object" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template><xsl:text>)</xsl:text></xsl:variable>
    <xsl:choose>
      <xsl:when test="$aimers/heading"><xsl:value-of select="concat('if (', $aim, ') { turnTo(', $thing, ', ', $thing, '.aim); }')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($aim, ';')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="aim" mode="verb">
    <xsl:variable name="turns" select="$aimers/heading" />
    <xsl:text>
// Straight at the middle of the other, from then on</xsl:text><xsl:if test="$turns">; false with none to aim at</xsl:if><xsl:text>.
inline </xsl:text><xsl:choose><xsl:when test="$turns">bool</xsl:when><xsl:otherwise>void</xsl:otherwise></xsl:choose><xsl:text> aim(Thing&amp; thing, const Thing* other)
{
	if (!other || !other->visible || distance(thing, *other) == 0) { return</xsl:text><xsl:if test="$turns"> false</xsl:if><xsl:text>; }
	thing.aim = towards(thing, *other) / distance(thing, *other);
</xsl:text>
    <xsl:if test="$turns">&#9;return true;&#10;</xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
