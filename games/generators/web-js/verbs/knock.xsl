<?xml version="1.0" encoding="UTF-8"?>
<!-- knock.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <knock />: two that meet as things with weight, by their <mass>es. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/mass | group/mass" mode="knows" />
  <xsl:template match="collision[not(@edge)]/knock" mode="knows">
    <xsl:variable name="met" select="$movable[not(current()/../@class) or ancestor-or-self::*[@class][1]/@class = current()/../@class][not(current()/../@object) or (ancestor-or-self::* | member)/@name = current()/../@object][collisions]" />
    <xsl:choose>
      <!-- it would go through that, to what lies on the other side of it -->
      <xsl:when test="$met[not(mass)]">into a thing with no mass</xsl:when>
      <xsl:when test="($met | ancestor::*[self::object or self::group][1])[collisions/type = 'pixel']">off what is drawn</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="knock" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('knock(', $it, ', other, side')" />
    <xsl:if test="node()"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="knock" mode="function-of">
    <xsl:text>
// Two that meet as things with weight: along the way apart they share what they
// carry by their masses, and across it each keeps its own. One with no mass is as
// heavy as can be. `bounciness` is from 0, on together, to 1, off at full speed.
function knock(thing, other, side, bounciness = 1) {
  const way = wayApart(thing, other, side);
  const ease = thing.mass ? 1 / thing.mass : 0;
  const otherEase = other.mass ? 1 / other.mass : 0;
  if (ease + otherEase === 0) return;
  const share = ease / (ease + otherEase);
  thing.x += way.x * way.depth * share;
  thing.y += way.y * way.depth * share;
  other.x -= way.x * way.depth * (1 - share);
  other.y -= way.y * way.depth * (1 - share);
  const closing = (other.velocityX - thing.velocityX) * way.x + (other.velocityY - thing.velocityY) * way.y;
  if (closing &lt;= 0) return;
  const push = (1 + bounciness) * closing;
  thing.velocityX += way.x * push * share;
  thing.velocityY += way.y * push * share;
  other.velocityX -= way.x * push * (1 - share);
  other.velocityY -= way.y * push * (1 - share);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
