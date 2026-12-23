<?xml version="1.0" encoding="UTF-8"?>
<!-- friction.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <friction>: what a thing loses along a surface it bounces or is knocked off, a share
     of how hard it meets it. Pulled down on something, it comes to rest there. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="rubbed" select="$movable[friction]" />
  <!-- What is pulled settles on what it bounces off rather than bounce for ever. -->
  <xsl:variable name="settling" select="$slanted and $accelerating[count(. | $pulled) != count($pulled)][ancestor-or-self::*/collisions/collision[not(@edge)][bounce or knock] or mass or friction]" />

  <xsl:template match="object/friction | group/friction" mode="knows">
    <xsl:choose>
      <xsl:when test="../collisions/collision[@edge]//bounce">of what bounces off a side of the window</xsl:when>
      <xsl:when test="not(../acceleration)">of what nothing pulls</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="settling">
    <xsl:if test="$settling">
      <xsl:text>
// How slowly something pulled has to meet what is that way out of to settle on it: as
// fast as its pull into it makes it in four sixtieths of a second.
function settlingSpeed({ accelerationX = 0, accelerationY = 0 }, way) {
  return Math.max(0, -(accelerationX * way.x + accelerationY * way.y)) * 4 / 60;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$rubbed">
      <xsl:text>
// After it met what is that way out of, coming at `before`: slowed along it by its
// friction. If it settles there, and its pull cannot slide it or wedges it between two,
// it lies still.
function rub(thing, other, way, before, otherSpeed = { x: 0, y: 0 }) {
  if (!thing.friction) return;
  const out = ({ x, y }) => x * way.x + y * way.y;
  const along = speed => ({ x: speed.x - way.x * out(speed), y: speed.y - way.y * out(speed) });
  const against = speed => ({ x: speed.x - otherSpeed.x, y: speed.y - otherSpeed.y });

  const came = out(against(before));
  let now = against({ x: thing.velocityX, y: thing.velocityY });
  const slide = along(now);
  const sliding = Math.hypot(slide.x, slide.y);
  const met = out(now) - came;
  if (sliding > 0 &amp;&amp; met > 0) {
    const lost = Math.min(sliding, thing.friction * met) / sliding;
    now = { x: now.x - slide.x * lost, y: now.y - slide.y * lost };
    thing.velocityX = otherSpeed.x + now.x;
    thing.velocityY = otherSpeed.y + now.y;
  }

  const slow = settlingSpeed(thing, way);
  if (-came >= slow) return;
  const support = { thing: other, x: other.x, y: other.y, heading: other.heading };
  const last = thing.settled;
  thing.settled = { support, way, ago: 0 };
  const pull = { x: thing.accelerationX, y: thing.accelerationY };
  const into = -out(pull);
  const moves = </xsl:text><xsl:if test="$swinging">other.spin || </xsl:if><xsl:text>otherSpeed.x || otherSpeed.y;
  if (moves || Math.hypot(now.x, now.y) >= slow || into &lt;= 0) return;
  const downhill = along(pull);
  const slides = Math.hypot(downhill.x, downhill.y) > thing.friction * into;
  if (slides &amp;&amp; !(last &amp;&amp; last.ago &lt; 0.034 &amp;&amp; isBetween(pull, last.way, way))) return;
  thing.rest = { on: slides ? [support, last.support] : [support], x: thing.x, y: thing.y };
  thing.velocityX = 0;
  thing.velocityY = 0;
}

// Whether what is pulled that way is pulled in between two it lies against, that are
// those ways out of.
function isBetween(pull, one, another) {
  const turned = (from, to) => from.x * to.y - from.y * to.x;
  const up = { x: -pull.x, y: -pull.y };
  return one.x * another.x + one.y * another.y &lt; 0.95
    &amp;&amp; up.x * one.x + up.y * one.y > 0
    &amp;&amp; turned(one, up) * turned(up, another) > 0;
}

// Whether it still lies where it came to rest, on what is still there.
function isLying(thing) {
  const { rest } = thing;
  if (!rest) return false;
  const isThere = ({ thing: on, x, y, heading }) => on.x === x &amp;&amp; on.y === y &amp;&amp; on.heading === heading</xsl:text><xsl:if test="$swinging"> &amp;&amp; !on.spin</xsl:if><xsl:text>;
  const isStill = !thing.velocityX &amp;&amp; !thing.velocityY &amp;&amp; thing.x === rest.x &amp;&amp; thing.y === rest.y;
  if (!isStill || !rest.on.every(isThere)) thing.rest = undefined;
  return Boolean(thing.rest);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
