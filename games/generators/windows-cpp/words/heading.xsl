<?xml version="1.0" encoding="UTF-8"?>
<!-- heading.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <heading>: degrees clockwise from straight up that a thing is turned, and drawn
     so. Its size is that of the square its picture turns in. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="headings" select="$kinds/heading | $outer-groups/heading | $kinds/member/heading" />

  <xsl:template match="object/heading | group/heading | member/heading" mode="knows">
    <xsl:choose>
      <xsl:when test="@*[name() != 'update']">that follows something</xsl:when>
      <xsl:when test="../sprite[not(bitmap or animation)] or ../member/sprite[not(bitmap or animation)]">of what is no picture</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- tank.heading = 90; as it starts -->
  <xsl:template name="heading-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <!-- by a <reset /> of its own: what it was told it goes on doing -->
    <xsl:param name="bare" select="false()" />
    <!-- brought back in: it looks and aims where it did -->
    <xsl:param name="revealed" select="false()" />
    <xsl:for-each select="(heading | ancestor::group/heading)[last()][not($revealed)]">
      <xsl:value-of select="concat($indent, $thing, '.heading = ')" /><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="(. | ancestor::group)/body and (. | ancestor::group)/mass and not($revealed)"><xsl:value-of select="concat($indent, $thing, '.body->fresh = true;&#10;')" /></xsl:if>
    <xsl:call-template name="hang-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:if test="not($revealed) and (. | parent::group)[count(. | $aimers) = count($aimers)]"><xsl:value-of select="concat($indent, $thing, '.aim = {};&#10;')" /></xsl:if>
    <xsl:if test="not($bare or $revealed)"><xsl:call-template name="facing-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:if>
    <xsl:if test="(. | parent::group)[count(. | $followers) = count($followers)]"><xsl:value-of select="concat($indent, $thing, '.path = nullptr;&#10;')" /><xsl:if test="$strays"><xsl:value-of select="concat($indent, $thing, '.home = ', $thing, '.position;&#10;')" /></xsl:if></xsl:if>
    <xsl:if test="not($bare)"><xsl:call-template name="walk-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:if>
    <xsl:if test="not($bare)"><xsl:call-template name="field-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:if>
    <xsl:if test="not($bare)"><xsl:call-template name="light-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:if>
    <xsl:if test="not($bare)"><xsl:call-template name="stream-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:if>
    <xsl:if test="not($bare)"><xsl:call-template name="sight-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:if>
    <xsl:if test="not($bare or $revealed)">
      <xsl:call-template name="palette-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      <xsl:call-template name="blink-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    </xsl:if>
    <xsl:call-template name="leap-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="altitude-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="facing-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:for-each select="(. | parent::group)[count(. | $lookers) = count($lookers)]"><xsl:value-of select="concat($indent, $thing, '.facing = ')" /><xsl:apply-templates select="facing" mode="way" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <!-- after it shows a picture -->
  <xsl:template name="in-its-square">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:if test="ancestor::*/heading"><xsl:value-of select="concat($indent, $thing, '.size = turned(')" /><xsl:choose><xsl:when test="(bitmap | animation/frame[1]/bitmap)[count(. | $drawn-with-lines) = count($drawn-with-lines)]"><xsl:apply-templates select="bitmap | animation/frame[1]/bitmap" mode="called" /></xsl:when><xsl:otherwise><xsl:value-of select="concat($thing, '.size')" /></xsl:otherwise></xsl:choose><xsl:text>);&#10;</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template match="heading" mode="verb">
// The way straight on for something turned so many degrees.
inline sf::Vector2f ahead(float heading)
{
<xsl:choose><xsl:when test="$tabled">	return facing(directionOf(heading));
</xsl:when><xsl:otherwise>	const float angle = heading * std::numbers::pi_v&lt;float&gt; / 180;
	return { std::sin(angle), -std::cos(angle) };
</xsl:otherwise></xsl:choose>}

// The square a picture of that size turns in.
inline sf::Vector2f turned(sf::Vector2f size)
{
	const float side = std::ceil(std::hypot(size.x, size.y));
	return { side, side };
}
<xsl:if test="$kinds[heading][.//aim or .//chase or .//flock or .//follow or maze or rides] or $followers/ancestor::group/heading">
// Turned to look that way.
inline void turnTo(Thing&amp; thing, sf::Vector2f way)
{
<xsl:choose><xsl:when test="$tabled">	thing.heading = degreesOf(directionOver(way));
</xsl:when><xsl:otherwise>	const float heading = std::atan2(way.x, -way.y) * 180 / std::numbers::pi_v&lt;float&gt;;
	thing.heading = heading &lt; 0 ? heading + 360 : heading;
</xsl:otherwise></xsl:choose>}
</xsl:if></xsl:template>
</xsl:stylesheet>
