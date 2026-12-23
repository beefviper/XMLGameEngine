<?xml version="1.0" encoding="UTF-8"?>
<!-- bounce.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <bounce /> at a side of the window or of another thing: back off it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/bounce[not(node())]" mode="knows">
    <xsl:if test="not(../@edge) and (ancestor::*[self::object or self::group][1] | $movable[ancestor-or-self::*[@class][1]/@class = current()/../@class or (ancestor-or-self::* | member)/@name = current()/../@object])[collisions/type = 'pixel']">off what is drawn</xsl:if>
  </xsl:template>

  <xsl:template match="bounce" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('bounce(', $it, ', side);')" /></xsl:template>
  <!-- where round things meet, by the way apart and not by the side -->
  <xsl:template match="collision[not(@edge)]/bounce" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:choose>
      <xsl:when test="$round"><xsl:value-of select="concat('bounceOff(', $it, ', other, side);')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('bounce(', $it, ', side);')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="bounce" mode="function-of">
    <xsl:if test="$round and //collision[not(@edge)]/bounce">
      <xsl:text>
// Off what it met as light off a mirror, unless it is already on its way.
function bounceOff(thing, other, side) {
  const way = wayApart(thing, other, side);
  const speed = thing.velocityX * way.x + thing.velocityY * way.y;
  if (speed &gt;= 0) return;
  thing.velocityX -= 2 * speed * way.x;
  thing.velocityY -= 2 * speed * way.y;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="not($round) or //collision[@edge]/bounce"><xsl:call-template name="bounce-side" /></xsl:if>
  </xsl:template>

  <xsl:template name="bounce-side">
    <xsl:text>
</xsl:text>
    <xsl:choose>
      <xsl:when test="not($round) and //collision[not(@edge)]/bounce">// Back off what it met with that side of it, at the same speed.</xsl:when>
      <xsl:otherwise>// Back off a side of the window at the same speed.</xsl:otherwise>
    </xsl:choose>
    <xsl:text>
function bounce(thing, side) {
  if (side === 'left') thing.velocityX = Math.abs(thing.velocityX);
  if (side === 'right') thing.velocityX = -Math.abs(thing.velocityX);
  if (side === 'top') thing.velocityY = Math.abs(thing.velocityY);
  if (side === 'bottom') thing.velocityY = -Math.abs(thing.velocityY);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
