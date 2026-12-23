<?xml version="1.0" encoding="UTF-8"?>
<!-- chase.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <chase>: straight for the nearest of some things, at a speed, stopping when it
     is near enough. It is done once, so a timer does it again. What finds the
     nearest and turns a thing is aim.xsl's. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/timers//chase | group/timers//chase | chase/@object | chase/near" mode="knows" />
  <xsl:template match="chase[ancestor::*[self::object or self::group][1][facing and .//fire]]" mode="knows" priority="3">by a thing that fires the way it faces</xsl:template>

  <xsl:template match="chase" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('chase(', $it, ', ')" />
    <xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:text>, </xsl:text><xsl:apply-templates select="." mode="lead-value" /><xsl:text>, seconds</xsl:text>
    <xsl:if test="near"><xsl:text>, </xsl:text><xsl:apply-templates select="near" mode="value" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <!-- its speed, said before <near> -->
  <xsl:template match="chase" mode="lead-value">
    <xsl:choose>
      <xsl:when test="*[not(self::near)]"><xsl:apply-templates select="*[not(self::near)][1]" mode="operation" /></xsl:when>
      <xsl:when test="string(number(text()[normalize-space(.) != ''][1])) != 'NaN'"><xsl:value-of select="number(text()[normalize-space(.) != ''][1])" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="live"><xsl:with-param name="text" select="normalize-space(text()[normalize-space(.) != ''][1])" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="chase" mode="function-of">
    <xsl:variable name="near"><xsl:if test="//chase/near"> - near</xsl:if></xsl:variable>
    <xsl:text>
// Sends a thing straight at another, but no further than its middle in so many
// seconds</xsl:text><xsl:if test="$near != ''">, or than so near it</xsl:if><xsl:if test="$chasers-turned">; it turns that way</xsl:if><xsl:text>.
function chase(thing, other, speed, seconds</xsl:text><xsl:if test="$near != ''">, near = 0</xsl:if><xsl:text>) {
  if (!other) return;
  const { x, y, distance } = wayTo(thing, other);
  const pace = Math.</xsl:text>
    <xsl:choose>
      <xsl:when test="$near != ''">max(0, Math.min(speed, (distance - near) / seconds))</xsl:when>
      <xsl:otherwise>min(speed, distance / seconds)</xsl:otherwise>
    </xsl:choose>
    <xsl:text>;
  thing.velocityX = x * pace;
  thing.velocityY = y * pace;
</xsl:text>
    <xsl:if test="$chasers-turned"><xsl:value-of select="concat('  if (', substring(&quot;'heading' in thing &amp;&amp; &quot;, 1, 99 * boolean($kinds[.//chase][not(heading)])), 'pace &gt; 0) thing.heading = headingOf(x, y);&#10;')" /></xsl:if>
    <xsl:text>}
</xsl:text>
    <xsl:if test="not(//aim)"><xsl:call-template name="aiming" /></xsl:if>
  </xsl:template>
  <xsl:variable name="chasers-turned" select="boolean($kinds[.//chase][heading])" />
</xsl:stylesheet>
