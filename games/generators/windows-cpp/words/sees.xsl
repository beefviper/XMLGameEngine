<?xml version="1.0" encoding="UTF-8"?>
<!-- sees.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <condition><sees object="player"><past class="wall" /></sees>: whether nothing
     of that class is on the line from the thing to the nearest of those. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:key name="seen-past" match="sees/past | seen/past | sight/past | noise/past" use="@class" />
  <!-- groups of groups of a class, those not in one of them, and the things alone -->
  <xsl:variable name="in-sight" select="($outer-groups | $kinds)[key('seen-past', @class)]" />

  <xsl:template match="condition/sees | sees/@object | sees/past" mode="knows" />
  <xsl:template match="sees" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not(($objects | $kinds | $outer-groups)[not(ancestor::map)]/@name = @object)">what is not there, or in a map</xsl:when>
      <xsl:when test="not(past)">with nothing in the way</xsl:when>
      <xsl:when test="past[not(@class = $in-sight/@class)]">past what is not there</xsl:when>
      <xsl:when test="$in-sight[columns or rows] and $in-sight[not(columns or rows)]">past rows of things and others</xsl:when>
      <xsl:when test="$in-sight[.//sprite/circle or collisions/type or ancestor::map]">past what is no box</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- sees(robot, &player, wallsThings) -->
  <xsl:template match="sees" mode="test">
    <xsl:param name="thing" />
    <xsl:variable name="to"><xsl:call-template name="nearest-of"><xsl:with-param name="name" select="@object" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:variable>
    <xsl:call-template name="sees-past"><xsl:with-param name="one" select="$thing" /><xsl:with-param name="to" select="$to" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="sees-past">
    <xsl:param name="one" />
    <xsl:param name="to" />
    <xsl:for-each select="$in-sight[@class = current()/past/@class]">
      <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
      <xsl:value-of select="concat('sees(', $one, ', ', $to, ', ')" />
      <xsl:choose>
        <xsl:when test="group"><xsl:apply-templates select="." mode="list" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="all-of" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>)</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="crossing">
// Whether a line that way from there goes through a thing.
inline bool crosses(sf::Vector2f from, sf::Vector2f way, const Thing&amp; thing)
{
	float in = 0;
	float out = 1;
	for (const auto axis : { &amp;sf::Vector2f::x, &amp;sf::Vector2f::y })
	{
		const float to = thing.position.*axis - from.*axis;
		const float past = to + thing.size.*axis;
		if (way.*axis == 0)
		{
			if (to &gt;= 0 || past &lt;= 0) { return false; }
			continue;
		}
		in = std::max(in, std::min(to / way.*axis, past / way.*axis));
		out = std::min(out, std::max(to / way.*axis, past / way.*axis));
	}
	return in &lt; out;
}
</xsl:template>

  <xsl:template match="seen" mode="verb"><xsl:if test="not(//sees)"><xsl:call-template name="sees-verb" /></xsl:if></xsl:template>
  <xsl:template match="sees" mode="verb" name="sees-verb">
    <xsl:if test="not($darks and $opaque)"><xsl:call-template name="crossing" /></xsl:if>
    <xsl:variable name="arrays" select="$in-sight[columns or rows]" />
    <xsl:variable name="few" select="$in-sight[not(group or columns or rows)]" />
    <xsl:variable name="gone" select="$in-sight/descendant-or-self::*[count(. | $dying) = count($dying)]" />
    <xsl:text>
// Whether the middle of the other is seen from the middle of one, with none of
// those things in the way.
template &lt;typename Things&gt;
bool sees(const Thing&amp; one, const Thing* other, const Things&amp; past)
{
	if (!one.visible || !other || !other->visible) { return false; }
	const sf::Vector2f from = one.position + one.size / 2.0f;
	const sf::Vector2f way = other->position + other->size / 2.0f - from;
	return std::none_of(past.begin(), past.end(), [&amp;](const </xsl:text>
    <xsl:choose>
      <xsl:when test="$arrays">Thing&amp; thing) { return </xsl:when>
      <xsl:otherwise>Thing* thing) { return </xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="dot"><xsl:choose><xsl:when test="$arrays">.</xsl:when><xsl:otherwise>-></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:if test="$gone"><xsl:value-of select="concat('thing', $dot, 'visible &amp;&amp; ')" /></xsl:if>
    <xsl:if test="$rooms"><xsl:value-of select="concat('thing', $dot, 'here &amp;&amp; ')" /></xsl:if>
    <xsl:text>crosses(from, way, </xsl:text><xsl:if test="not($arrays)">*</xsl:if><xsl:text>thing); });
}
</xsl:text>
    <xsl:if test="$few">
      <xsl:text>inline bool sees(const Thing&amp; one, const Thing* other, std::initializer_list&lt;const Thing*&gt; past)
{
	return sees&lt;std::initializer_list&lt;const Thing*&gt;&gt;(one, other, past);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
