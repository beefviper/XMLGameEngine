<?xml version="1.0" encoding="UTF-8"?>
<!-- knock.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <knock />: two that meet as things with weight, by their <mass>es. Into a thing with
     none it goes through it, to what rests on the other side: what a rule with a
     through= does there is that thing's <struck> (prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/mass | group/mass" mode="knows" />
  <xsl:template match="collision[not(@edge)]/knock" mode="knows">
    <xsl:variable name="met" select="$movable[not(current()/../@class) or ancestor-or-self::*[@class][1]/@class = current()/../@class][not(current()/../@object) or (ancestor-or-self::* | member)/@name = current()/../@object][collisions]" />
    <xsl:choose>
      <xsl:when test="$met[mass] and $met[not(mass)]">into things with mass and things with none</xsl:when>
      <xsl:when test="$met[not(mass)] and $knocked-through[count(struck) &gt; 1]">through things of two classes</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="blows" select="//collision[not(@edge)][knock][@class = $movable[not(mass)]/ancestor-or-self::*[@class][1]/@class or @object = $movable[not(mass)]/ancestor-or-self::*/@name]/knock" />
  <xsl:variable name="knocked-through" select="$movable[$blows][mass]" />
  <xsl:template match="object/struck | group/struck | struck/collision" mode="knows" />
  <xsl:template match="struck/@through" mode="knows"><xsl:if test="not($blows/ancestor::collision/@class = current())">of a class nothing is knocked through</xsl:if></xsl:template>
  <xsl:template match="struck//collision/@side | struck//*[self::land or self::knock or self::bounce or self::ride or self::carry or self::deflect]" mode="knows" priority="5">for a blow through another thing</xsl:template>

  <xsl:template match="knock" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat(substring('knockThrough', 1, 5 + 7 * (count(. | $blows) = count($blows))), '(', $it, ', other, side')" />
    <xsl:if test="node()"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="knock" mode="function-of">
    <xsl:if test="$blows"><xsl:text>
// What is hit on one side passes the blow on to all with weight that rests on the
// other: it is sent off as fast as what hit, and runs its rules for that.
function knockThrough(thing, other, side, bounciness = 1) {
  const speed = side === 'left' || side === 'right' ? 'velocityX' : 'velocityY';
  const way = side === 'left' || side === 'top' ? -1 : 1;
  for (const next of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$knocked-through" /></xsl:call-template><xsl:text>) {
    if (</xsl:text><xsl:if test="$hides">!next.visible || </xsl:if><xsl:if test="$untouched">next.touchable === false || </xsl:if><xsl:text>!restsOn(next, other, side)) continue;
    const closing = (thing[speed] - next[speed]) * way;
    if (closing &lt;= 0) continue;
    next[speed] += (1 + bounciness) * closing * way;
    next.struck?.(next, thing);
  }
}

// Whether a thing rests on that side of another.
function restsOn(thing, other, side) {
  const right = thing.x + thing.width;
  const bottom = thing.y + thing.height;
  const isAcross = right > other.x &amp;&amp; thing.x &lt; other.x + other.width;
  const isBeside = bottom > other.y &amp;&amp; thing.y &lt; other.y + other.height;
  if (side === 'top') return isAcross &amp;&amp; Math.abs(bottom - other.y) &lt;= 1;
  if (side === 'bottom') return isAcross &amp;&amp; Math.abs(thing.y - other.y - other.height) &lt;= 1;
  if (side === 'left') return isBeside &amp;&amp; Math.abs(right - other.x) &lt;= 1;
  return isBeside &amp;&amp; Math.abs(thing.x - other.x - other.width) &lt;= 1;
}
</xsl:text></xsl:if>
    <xsl:if test="//knock[count(. | $blows) != count($blows)]"><xsl:call-template name="knock-function" /></xsl:if>
  </xsl:template>
  <xsl:template name="knock-function">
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
