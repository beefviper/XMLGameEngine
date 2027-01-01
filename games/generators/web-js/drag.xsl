<?xml version="1.0" encoding="UTF-8"?>
<!-- drag.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <drag>: how many seconds a thing takes to lose half its speed. With what pushes a
     thing (driving.xsl) it says how fast it goes. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/drag | group/drag" mode="knows" />

  <xsl:variable name="dragged" select="$movable[drag]" />
  <xsl:variable name="speeding" select="$dragged | $thrusting | $accelerating | $felt" />

  <xsl:template name="lying">
    <xsl:if test="$rubbed"><xsl:text>    if (thing.settled) thing.settled.ago += seconds;
    if (isLying(thing)) continue;
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="dragging">
    <xsl:if test="$speeding">
      <xsl:text>
</xsl:text>
      <xsl:choose>
        <xsl:when test="count($speeding) = count($dragged) and not($thrusting | $accelerating | $felt)">// What drags loses half its speed every `drag` seconds.
function slowDown(<xsl:value-of select="$gained-span" />) {</xsl:when>
        <xsl:when test="$felt">// What is pushed gains speed, and what drags, or is in the air or the water, loses
// half of it every so many seconds.
function changeSpeeds(<xsl:value-of select="$gained-span" />) {</xsl:when>
        <xsl:when test="not($dragged)">// What is pushed gains speed.
function speedUp(<xsl:value-of select="$gained-span" />) {</xsl:when>
        <xsl:otherwise>// What is pushed gains speed, and what drags loses half of it every `drag` seconds:
// it nears the speed at which the one makes up for the other.
function changeSpeeds(<xsl:value-of select="$gained-span" />) {</xsl:otherwise>
      </xsl:choose>
      <xsl:text>
  for (const thing of </xsl:text>
      <xsl:choose>
        <xsl:when test="$gathered">current().movers</xsl:when>
        <xsl:when test="$staged and $some-still">current().moving ?? current().things</xsl:when>
        <xsl:when test="$staged">current().things</xsl:when>
        <xsl:when test="$some-still">moving</xsl:when>
        <xsl:otherwise>things</xsl:otherwise>
      </xsl:choose>
      <xsl:text>) {
</xsl:text>
      <xsl:if test="$gains-when = 'each'"><xsl:text>    const seconds = whole * shareOfGain(thing, before);&#10;</xsl:text></xsl:if>
      <xsl:if test="$bodies"><xsl:text>    if (thing.body) continue;&#10;</xsl:text></xsl:if>
      <xsl:variable name="all-drag" select="not($speeding[not(drag)])" />
      <xsl:choose>
        <xsl:when test="$felt">
          <xsl:call-template name="lying" />
          <xsl:if test="$footed"><xsl:text>    if (thing.grounded</xsl:text><xsl:if test="//climb"> || thing.climbing</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
          <xsl:call-template name="felt-speeds" />
        </xsl:when>
        <xsl:when test="not($thrusting | $accelerating)"><xsl:choose>
          <xsl:when test="$gripping and $grounds"><xsl:text>    const { drag } = thing.under ?? thing;
    if (drag === undefined) continue;
    const kept = 0.5 ** (seconds / drag);
</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>    if (thing.drag === undefined) continue;
    const kept = 0.5 ** (seconds / thing.drag);
</xsl:text></xsl:otherwise>
        </xsl:choose><xsl:text>    thing.velocityX *= kept;
    thing.velocityY *= kept;
</xsl:text></xsl:when>
        <xsl:when test="not($dragged)"><xsl:text>    if (thing.accelerationX === undefined</xsl:text><xsl:if test="$footed"> || thing.grounded</xsl:if><xsl:if test="//climb"> || thing.climbing</xsl:if><xsl:text>) continue;
</xsl:text><xsl:call-template name="lying" /><xsl:text>    thing.velocityX += thing.accelerationX * seconds;
    thing.velocityY += thing.accelerationY * seconds;
</xsl:text></xsl:when>
        <xsl:otherwise>
          <xsl:call-template name="lying" />
          <xsl:if test="$footed"><xsl:text>    if (thing.grounded</xsl:text><xsl:if test="//climb"> || thing.climbing</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
          <xsl:choose>
            <xsl:when test="$gripping and $grounds"><xsl:text>    const { accelerationX = 0, accelerationY = 0 } = thing;
    const { drag } = thing.under ?? thing;
</xsl:text></xsl:when>
            <xsl:otherwise><xsl:text>    const { drag, accelerationX = 0, accelerationY = 0 } = thing;
</xsl:text></xsl:otherwise>
          </xsl:choose>
          <xsl:choose>
            <xsl:when test="$all-drag"><xsl:text>    if (drag === undefined) continue;&#10;</xsl:text></xsl:when>
            <xsl:otherwise><xsl:text>    if (drag === undefined) {
      thing.velocityX += accelerationX * seconds;
      thing.velocityY += accelerationY * seconds;
      continue;
    }
</xsl:text></xsl:otherwise>
          </xsl:choose>
          <xsl:text>    const kept = 0.5 ** (seconds / drag);
    const reachedX = accelerationX * drag / Math.LN2;
    const reachedY = accelerationY * drag / Math.LN2;
    thing.velocityX = reachedX + (thing.velocityX - reachedX) * kept;
    thing.velocityY = reachedY + (thing.velocityY - reachedY) * kept;
</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
