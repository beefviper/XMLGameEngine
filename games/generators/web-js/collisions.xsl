<?xml version="1.0" encoding="UTF-8"?>
<!-- collisions.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What happens when an object meets a side of the window or another object, and
     how they meet: swept. The first meeting in the frame is found, everything
     moves to that moment, its rules run, and the frame carries on with the time
     left, so nothing fast passes through something thin. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/collisions | group/collisions" mode="knows" />
  <xsl:template match="collisions/collision" mode="knows" />
  <xsl:template match="collision/@edge" mode="knows" />

  <xsl:key name="verb" match="collision/* | action/* | input/*[not(self::button)]" use="name()" />

  <!-- The verbs the game uses, each once, a function each. -->
  <xsl:template name="verbs">
    <xsl:for-each select="(//collision/* | //action/* | //input/*)[generate-id() = generate-id(key('verb', name())[1])]">
      <xsl:sort select="name()" />
      <xsl:apply-templates select="." mode="function-of" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="*" mode="function-of" />

  <!-- In a record: the functions with its rules. -->
  <xsl:template match="object | group" mode="record-rules">
    <xsl:if test="collisions/collision[@edge]">
      <xsl:text>  atEdge: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'at edge'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="collisions/collision[not(@edge)]">
      <xsl:text>  touches: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'touches'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="rules">
    <xsl:for-each select="/game/states/state/objects/*[collisions/collision[@edge]]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'at edge'" /></xsl:apply-templates>
      <xsl:value-of select="concat('(', $one, ', side) {&#10;')" />
      <xsl:apply-templates select="collisions/collision[@edge]" mode="edge-rule"><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="/game/states/state/objects/*[collisions/collision[not(@edge)]]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'touches'" /></xsl:apply-templates>
      <xsl:value-of select="concat('(', $one, ', other, side) {&#10;')" />
      <xsl:apply-templates select="collisions/collision[not(@edge)]" mode="rule"><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="'  '" /></xsl:apply-templates>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="collision[@edge = 'all']" mode="edge-rule">
    <xsl:param name="it" />
    <xsl:apply-templates select="." mode="rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="'  '" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="collision" mode="edge-rule">
    <xsl:param name="it" />
    <xsl:text>  if (</xsl:text>
    <xsl:choose>
      <xsl:when test="@edge = 'vertical'">side === 'top' || side === 'bottom'</xsl:when>
      <xsl:when test="@edge = 'horizontal'">side === 'left' || side === 'right'</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(&quot;side === '&quot;, @edge, &quot;'&quot;)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>) {&#10;</xsl:text>
    <xsl:apply-templates select="." mode="rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:text>  }&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="collision" mode="rule">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:for-each select="*">
      <xsl:value-of select="$indent" />
      <xsl:apply-templates select="." mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="moving">
    <xsl:variable name="edges" select="//collision[@edge]" />
    <xsl:variable name="touches" select="//collision[not(@edge)]" />
    <!-- one with no <collisions> touches nothing and is touched by nothing -->
    <xsl:variable name="all" select="/game/states/state/objects/*" />
    <xsl:variable name="touching" select="$all[collisions]" />
    <xsl:variable name="apart" select="$touches and count($touching) != count($all)" />
    <xsl:if test="$apart">
      <xsl:text>&#10;// The things that can touch; the rest are only seen.&#10;const solid = [</xsl:text>
      <xsl:apply-templates select="$touching" mode="listed" />
      <xsl:text>];&#10;</xsl:text>
    </xsl:if>
    <xsl:variable name="from">
      <xsl:choose>
        <xsl:when test="$apart">solid</xsl:when>
        <xsl:otherwise>things</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:text>
// Every two that can meet: two things, or a thing and a side of the window.
const pairs = [];
</xsl:text>
    <xsl:if test="$touches">
      <xsl:value-of select="$from" /><xsl:text>.forEach((thing, index) => {
  for (const other of </xsl:text><xsl:value-of select="$from" /><xsl:text>.slice(index + 1)) {
    if (thing.touches || other.touches) pairs.push({ thing, other });
  }
});
</xsl:text>
    </xsl:if>
    <xsl:if test="$edges">
      <xsl:text>for (const thing of things) {
  if (!thing.atEdge) continue;
  for (const side of ['top', 'bottom', 'left', 'right']) pairs.push({ thing, side });
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$touches">
      <xsl:text>
const opposite = { left: 'right', right: 'left', top: 'bottom', bottom: 'top' };

// When one thing first touches another within so many seconds, and with which
// of its sides; nothing when it does not. Going along with the thing, the
// other stands still: they touch once they overlap both across and down.
function meeting(thing, other, seconds) {
  const speedX = thing.velocityX - other.velocityX;
  const speedY = thing.velocityY - other.velocityY;
  const across = overlapping(thing.x, thing.width, speedX, other.x, other.width);
  const down = overlapping(thing.y, thing.height, speedY, other.y, other.height);
  const time = Math.max(across.from, down.from);
  const parted = Math.min(across.to, down.to);
  if (time === -Infinity || time >= parted || parted &lt; 1e-9 || time > seconds) return undefined;
  if (time &lt; -1e-9) return { time: 0, side: shallowest(thing, other) };
  const side = across.from > down.from
    ? (speedX > 0 ? 'right' : 'left')
    : (speedY > 0 ? 'bottom' : 'top');
  return { time: Math.max(time, 0), side };
}

// From when until when a moving stretch overlaps one standing still.
function overlapping(start, length, speed, otherStart, otherLength) {
  const toReach = otherStart - (start + length);
  const toLeave = otherStart + otherLength - start;
  if (speed > 0) return { from: toReach / speed, to: toLeave / speed };
  if (speed &lt; 0) return { from: toLeave / speed, to: toReach / speed };
  const always = toReach &lt; 0 &amp;&amp; toLeave > 0;
  return always ? { from: -Infinity, to: Infinity } : { from: Infinity, to: -Infinity };
}

// Of two that overlap already: the side the thing is least far in by.
function shallowest(thing, other) {
  const depths = {
    left: other.x + other.width - thing.x,
    right: thing.x + thing.width - other.x,
    top: other.y + other.height - thing.y,
    bottom: thing.y + thing.height - other.y,
  };
  return Object.keys(depths).reduce((best, side) => depths[side] &lt; depths[best] ? side : best);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$edges">
      <xsl:text>
// When a thing goes past a side of the window, likewise.
function edgeMeeting(thing, side, seconds) {
  const room = {
    left: thing.x,
    right: windowWidth - thing.x - thing.width,
    top: thing.y,
    bottom: windowHeight - thing.y - thing.height,
  }[side];
  const speed = {
    left: -thing.velocityX,
    right: thing.velocityX,
    top: -thing.velocityY,
    bottom: thing.velocityY,
  }[side];
  if (room &lt; -0.001) return { time: 0, side };
  if (speed &lt;= 0 || room > speed * seconds) return undefined;
  return { time: Math.max(room / speed, 0), side };
}
</xsl:text>
    </xsl:if>
    <xsl:text>
// The first meeting within so many seconds of a pair that has not met yet.
function firstMeeting(seconds, met) {
  let first;
  for (const pair of pairs) {
    if (met.has(pair)) continue;
    const found = </xsl:text>
    <xsl:choose>
      <xsl:when test="$edges and $touches">
        <xsl:text>pair.other
      ? meeting(pair.thing, pair.other, seconds)
      : edgeMeeting(pair.thing, pair.side, seconds);</xsl:text>
      </xsl:when>
      <xsl:when test="$touches">meeting(pair.thing, pair.other, seconds);</xsl:when>
      <xsl:when test="$edges">edgeMeeting(pair.thing, pair.side, seconds);</xsl:when>
      <xsl:otherwise>undefined;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>
    if (found &amp;&amp; (!first || found.time &lt; first.time)) first = { pair, ...found };
  }
  return first;
}

// Everything moves, from meeting to meeting: to the first, its rules run, then
// on with the time left. A pair meets once a frame at most.
function moveAll(seconds) {
  const met = new Set();
  let left = seconds;
  for (;;) {
    const next = firstMeeting(left, met);
    const time = next ? next.time : left;
    for (const thing of things) {
      thing.x += thing.velocityX * time;
      thing.y += thing.velocityY * time;
    }
    if (!next) return;
    left -= time;
    met.add(next.pair);
    const { thing, other } = next.pair;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$edges and $touches">
        <xsl:text>    if (other) {
      thing.touches?.(thing, other, next.side);
      other.touches?.(other, thing, opposite[next.side]);
    } else {
      thing.atEdge(thing, next.side);
    }
</xsl:text>
      </xsl:when>
      <xsl:when test="$touches">
        <xsl:text>    thing.touches?.(thing, other, next.side);
    other.touches?.(other, thing, opposite[next.side]);
</xsl:text>
      </xsl:when>
      <xsl:when test="$edges"><xsl:text>    thing.atEdge(thing, next.side);&#10;</xsl:text></xsl:when>
    </xsl:choose>
    <xsl:text>  }
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
