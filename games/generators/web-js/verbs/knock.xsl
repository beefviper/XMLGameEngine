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
    <!-- it would go through that, to what lies on the other side of it -->
    <xsl:if test="$met[not(mass)]">into a thing with no mass</xsl:if>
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
  const way = </xsl:text><xsl:value-of select="$way-off" /><xsl:text>(thing, other, side);
  const ease = thing.mass ? 1 / thing.mass : 0;
  const otherEase = other.mass ? 1 / other.mass : 0;
  if (ease + otherEase === 0) return;
  const share = ease / (ease + otherEase);
  thing.x += way.x * way.depth * share;
  thing.y += way.y * way.depth * share;
  other.x -= way.x * way.depth * (1 - share);
  other.y -= way.y * way.depth * (1 - share);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$swinging"><xsl:text>  const speed = speedAt(thing, way.point);
  const otherSpeed = speedAt(other, way.point);
  const closing = (otherSpeed.x - speed.x) * way.x + (otherSpeed.y - speed.y) * way.y;
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  const closing = (other.velocityX - thing.velocityX) * way.x + (other.velocityY - thing.velocityY) * way.y;
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>  if (closing &lt;= 0) return;
</xsl:text>
    <xsl:if test="$settling"><xsl:text>  // on what nothing moves, what is pulled settles
  const back = { x: -way.x, y: -way.y };
  if (!thing.mass ? closing &lt; settlingSpeed(other, back) : !other.mass &amp;&amp; closing &lt; settlingSpeed(thing, way)) bounciness = 0;
</xsl:text></xsl:if>
    <xsl:if test="$rubbed"><xsl:text>  const before = { x: thing.velocityX, y: thing.velocityY };
  const otherBefore = { x: other.velocityX, y: other.velocityY };
</xsl:text></xsl:if>
    <xsl:text>  const push = (1 + bounciness) * closing;
  thing.velocityX += way.x * push * share;
  thing.velocityY += way.y * push * share;
  other.velocityX -= way.x * push * (1 - share);
  other.velocityY -= way.y * push * (1 - share);
</xsl:text>
    <xsl:if test="$rubbed">
      <xsl:choose>
        <xsl:when test="$swinging"><xsl:text>  if (!other.mass) rub(thing, other, way, before, otherSpeed);
  if (!thing.mass) rub(other, thing, back, otherBefore, speed);
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  if (!other.mass) rub(thing, other, way, before, { x: other.velocityX, y: other.velocityY });
  if (!thing.mass) rub(other, thing, back, otherBefore, { x: thing.velocityX, y: thing.velocityY });
</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
