<?xml version="1.0" encoding="UTF-8"?>
<!-- small-steps.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- The stepped physics (<physics method="stepped">): everything goes
     a small step, and what is in something else after it touched it on the way. Each
     template here stands in for the swept one it is named after (collisions.xsl,
     swinging.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="small-steps" select="/game/physics/@method = 'stepped' or $whole" />
  <xsl:variable name="steps-a-second"><xsl:choose>
    <xsl:when test="/game/physics/rate"><xsl:value-of select="normalize-space(/game/physics/rate)" /></xsl:when>
    <xsl:otherwise>200</xsl:otherwise>
  </xsl:choose></xsl:variable>

  <!-- how long a turn is looked back for: 256ths of a step are of its seconds -->
  <xsl:variable name="of-step" select="substring(' * stepSeconds / 256', 1, 20 * $whole)" />

  <xsl:template name="stepped-meeting">
    <xsl:if test="$whole"><xsl:call-template name="whole-meeting" /></xsl:if>
    <xsl:if test="not($whole)">
    <xsl:text>
// After a step of so many seconds: whether one thing is in another, how far into the
// step they touched, and with which of its sides. That is the side it crossed last;
// of one that was in already, the side it is least far in by. Two standing still do
// not touch</xsl:text><xsl:if test="$newcomers">, but when one of them has just been put there</xsl:if><xsl:text>.
function meeting(thing, other, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>) {
</xsl:text>
    <xsl:if test="$round"><xsl:text>  if (thing.round) return roundMeeting(thing, other, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>);
  if (other.round) {
    const found = roundMeeting(other, thing, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>);
    return found &amp;&amp; { time: found.time, side: opposite[found.side] };
  }
</xsl:text></xsl:if>
    <xsl:text>  const left = other.x + other.width - thing.x;
  const right = thing.x + thing.width - other.x;
  const top = other.y + other.height - thing.y;
  const bottom = thing.y + thing.height - other.y;
  if (left &lt;= 0 || right &lt;= 0 || top &lt;= 0 || bottom &lt;= 0) return undefined;
  const speedX = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>;
  const speedY = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>;
  const still = !(</xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> || </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>);
  if (still &amp;&amp; !speedX &amp;&amp; !speedY</xsl:text><xsl:if test="$newcomers"> &amp;&amp; !anew</xsl:if><xsl:text>) return undefined;
  const across = enteredAt(speedX > 0 ? right : left, Math.abs(speedX) * seconds);
  const down = enteredAt(speedY > 0 ? bottom : top, Math.abs(speedY) * seconds);
  let side = speedY > 0 ? 'bottom' : 'top';
  if (across === undefined &amp;&amp; down === undefined) side = shallowest(thing, other);
  else if (down === undefined || across > down) side = speedX > 0 ? 'right' : 'left';
  // in by no more than a rounding the other way, it goes along that side, not into it
  const sideways = side === 'left' || side === 'right';
  if (Math.min(sideways ? top : left, sideways ? bottom : right) &lt;= 0.001) return undefined;
  return {
    time: seconds * Math.max(across ?? 0, down ?? 0),
    side,
    corner: Math.abs(across - down) &lt; 0.01,
  };
}

// What share of a step of that length was over when what is so deep in now came in;
// nothing if it was in before.
function enteredAt(depth, length) {
  return length > 0 &amp;&amp; depth &lt;= length + 0.001 ? Math.max(0, 1 - depth / length) : undefined;
}

// Of two that overlap: the side the thing is least far in by.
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
  </xsl:template>

  <xsl:template name="stepped-round-meeting">
    <xsl:if test="$whole"><xsl:call-template name="whole-round-meeting" /></xsl:if>
    <xsl:if test="not($whole)">
    <xsl:text>
// As meeting, where one or both are round: how deep the ball is in says how long ago
// they touched.
function roundMeeting(ball, other, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>) {
  const speedX = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'ball'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>;
  const speedY = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'ball'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>;
  if (speedX === 0 &amp;&amp; speedY === 0</xsl:text><xsl:if test="$newcomers"> &amp;&amp; !anew</xsl:if><xsl:text>) return undefined;
  const way = wayApart(ball, other);
  if (way.depth &lt;= 1e-9) return undefined;
  const closing = -(speedX * way.x + speedY * way.y) * seconds;
  const time = way.depth &lt; closing ? seconds * (1 - way.depth / closing) : 0;
  return { time, side: sideFacing(way) };
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="stepped-edge-meeting">
    <xsl:text>  // past it by less than that is no more than a rounding
  if (room > -1e-4) return undefined;
  return { time: -room &lt; speed * seconds ? seconds + room / speed : seconds, side };
}
</xsl:text>
  </xsl:template>

  <!-- once the rules have run -->
  <xsl:template name="let-go-of">
    <xsl:if test="$carriers and not(//collision/ride)">
      <xsl:text>    // what was let go of goes along no more
    for (const one of both) {
      if (!</xsl:text><xsl:call-template name="carrier-list" /><xsl:text>.some(({ carried }) => carried === one)) one.riding = undefined;
    }
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- after everything has gone a step: what it came into -->
  <xsl:template name="stepped-moves">
    <xsl:param name="pairs" />
    <xsl:param name="list" />
    <xsl:if test="$whole"><xsl:call-template name="whole-moves"><xsl:with-param name="pairs" select="$pairs" /><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:if>
    <xsl:if test="not($whole)">
    <xsl:text>  const met = new Set();
  const steps = Math.max(1, Math.ceil(seconds * </xsl:text><xsl:value-of select="$steps-a-second" /><xsl:text> - 0.01));
  for (let step = 0; step &lt; steps; ++step) moveStep(</xsl:text><xsl:value-of select="concat($list, ', ', $pairs)" /><xsl:text>, seconds / steps, met);
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="stepped-step">
    <xsl:param name="edges" />
    <xsl:if test="$whole"><xsl:call-template name="whole-step"><xsl:with-param name="edges" select="$edges" /></xsl:call-template></xsl:if>
    <xsl:if test="not($whole)">
    <xsl:text>
// Everything goes one small step. Then, of all that came into something, the first to
// have touched first: the two go back to where they touched, their rules run there,
// and they go the rest of the step as they go now.
function moveStep(movers, pairs, seconds, met) {
  for (const thing of movers) moveOn(thing, seconds);
  const since = new Map(); // how long one has gone the way it goes now, if not all step
  for (;;) {
    const next = firstMeeting(pairs, seconds, met, since);
    if (!next) return;
    met.add(next.pair);
    const { thing</xsl:text><xsl:if test="$touches">, other</xsl:if><xsl:text> } = next.pair;
    const both = </xsl:text><xsl:choose>
      <xsl:when test="$edges and $touches">other ? [thing, other] : [thing]</xsl:when>
      <xsl:when test="$touches">[thing, other]</xsl:when>
      <xsl:otherwise>[thing]</xsl:otherwise>
    </xsl:choose><xsl:text>;
    for (const one of both) moveOn(one, -next.back);
    const before = both.map(one => goingOf(one));
</xsl:text>
    <xsl:call-template name="run-rules"><xsl:with-param name="edges" select="$edges" /></xsl:call-template>
    <xsl:call-template name="let-go-of" />
    <xsl:text>    both.forEach((one, index) => {
      if (goingOf(one) !== before[index]) since.set(one, next.back);
      moveOn(one, next.back);
    });
  }
}

// Where a thing is and how it goes, to be compared.
function goingOf(thing) {
  return [thing.x, thing.y, </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>, </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text></xsl:text><xsl:if test="$swinging">, thing.spin</xsl:if><xsl:text>].join();
}
</xsl:text>
    <xsl:if test="not($swinging)"><xsl:text>
function moveOn(thing, seconds) {
</xsl:text>
      <xsl:if test="$hides"><xsl:text>  if (!thing.visible) return;&#10;</xsl:text></xsl:if>
      <xsl:text>  thing.x += </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> * seconds;
  thing.y += </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> * seconds;
}
</xsl:text>
    </xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="stepped-turning">
    <xsl:text>  const touch = back => areOver(after(thing, -back</xsl:text><xsl:value-of select="$of-step" /><xsl:text>), after(other, -back</xsl:text><xsl:value-of select="$of-step" /><xsl:text>));
  if (!touch(0)) return undefined;
</xsl:text>
  </xsl:template>
  <xsl:template name="stepped-turning-time">
    <xsl:text>  if (touch(</xsl:text><xsl:value-of select="$span" /><xsl:text>)) return { time: 0, side };

  // how long ago they touched, closer and closer
  let back = 0;
  let clear = </xsl:text><xsl:value-of select="$span" /><xsl:text>;
  for (let closer = 0; closer &lt; 8; ++closer) {
    const half = (back + clear) / 2;
    if (touch(half)) back = half;
    else clear = half;
  }
  return { time: </xsl:text><xsl:value-of select="$span" /><xsl:text> - back, side };
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
