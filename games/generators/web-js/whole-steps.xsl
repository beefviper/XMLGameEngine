<?xml version="1.0" encoding="UTF-8"?>
<!-- whole-steps.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- The stepped physics in whole numbers (<physics method="whole">), as a machine with
     no multiply would do it: a place is a count of 65,536ths of a pixel, a step is the
     frame's move halved again and again, and how long ago two touched is found in 256ths
     of a step, a bit at a time. Each template stands in for the one with fractions
     (small-steps.xsl). What is round, drawn or turning is looked at with fractions. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="whole" select="/game/physics/@method = 'whole'" />
  <!-- what a part of a thing has of it besides where it is -->
  <xsl:variable name="went-too" select="substring(', wentX, wentY', 1, 14 * $whole)" />
  <!-- what the length of a move is given in -->
  <xsl:variable name="span"><xsl:choose><xsl:when test="$whole">gone</xsl:when><xsl:otherwise>seconds</xsl:otherwise></xsl:choose></xsl:variable>

  <xsl:template name="whole-meeting">
    <xsl:text>
// Places are compared in whole numbers, 65,536 to a pixel.
function toWhole(number) {
  return Math.round(number * 65536);
}

function toPixels(whole) {
  return whole / 65536;
}

// A thousandth of a pixel: nearer than that is a rounding.
const aRounding = 66;

// How far the one went past the other in the last step.
function wentPast(thing, other) {
  return [(thing.wentX ?? 0) - (other.wentX ?? 0), (thing.wentY ?? 0) - (other.wentY ?? 0)];
}

// After a step, of which so many 256ths went the way things go now: whether one thing is
// in another, how far into those they touched, with which of its sides, and how deep it
// is in there. That is the side it crossed last; of one that was in already, the side it
// is least far in by. Two standing still do not touch</xsl:text><xsl:if test="$newcomers">, but when one of them has just been put there</xsl:if><xsl:text>.
function meeting(thing, other, gone</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>) {
</xsl:text>
    <xsl:if test="$round"><xsl:text>  if (thing.round) return roundMeeting(thing, other, gone</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>);
  if (other.round) {
    const found = roundMeeting(other, thing, gone</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>);
    return found &amp;&amp; { time: found.time, side: opposite[found.side] };
  }
</xsl:text></xsl:if>
    <xsl:text>  const x = toWhole(thing.x) - toWhole(other.x);
  const y = toWhole(thing.y) - toWhole(other.y);
  const left = toWhole(other.width) - x;
  const right = toWhole(thing.width) + x;
  const top = toWhole(other.height) - y;
  const bottom = toWhole(thing.height) + y;
  if (left &lt;= 0 || right &lt;= 0 || top &lt;= 0 || bottom &lt;= 0) return undefined;
  if (areStill(thing, other)</xsl:text><xsl:if test="$newcomers"> &amp;&amp; !anew</xsl:if><xsl:text>) return undefined;
  const [across, down] = wentPast(thing, other);
  // resting against the other as it goes along with it is no touch
  if (!across &amp;&amp; !down &amp;&amp; Math.min(left, right, top, bottom) &lt;= aRounding</xsl:text><xsl:if test="$newcomers"> &amp;&amp; !anew</xsl:if><xsl:text>) return undefined;
  const sideways = across > 0 ? { side: 'right', depth: right } : { side: 'left', depth: left };
  const upright = down > 0 ? { side: 'bottom', depth: bottom } : { side: 'top', depth: top };
  const backAcross = enteredBack(sideways.depth, Math.abs(across), gone);
  const backDown = enteredBack(upright.depth, Math.abs(down), gone);
  const last = backAcross &lt; backDown ? sideways : upright;
  const back = Math.min(backAcross, backDown);
  const before = back === Infinity;
  const side = before ? shallowest(thing, other) : last.side;
  // in by no more than a rounding the other way, it goes along that side, not into it
  if (side === 'left' || side === 'right' ? Math.min(top, bottom) &lt;= aRounding : Math.min(left, right) &lt;= aRounding) return undefined;
  if (before) return { time: 0, side };
  return { time: gone - back, side, depth: last.depth, corner: Math.abs(backAcross - backDown) &lt;= 2 };
}

function areStill(thing, other) {
  return !(</xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> || </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> || </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> || </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>);
}

// How many 256ths of a step of that length ago what is so deep in now came in; not to
// be said if it was in before.
function enteredBack(depth, length, gone) {
  if (length &lt;= 2 || depth > length + aRounding) return Infinity;
  const back = shareTaken(depth, length);
  return back &lt;= gone ? back : Infinity;
}

// How many 256ths of the whole it takes to cover a part of it: a long division, a bit at
// a time.
function shareTaken(part, whole) {
  if (part >= whole) return 256;
  let share = 0;
  for (let bit = 0; bit &lt; 8; ++bit) {
    part += part;
    share += share;
    if (part >= whole) {
      part -= whole;
      ++share;
    }
  }
  return part > 0 ? share + 1 : share;
}

// So many 256ths of a distance: a long multiplication.
function shareOf(distance, share) {
  let sum = 0;
  for (let part = distance; share > 0; share >>= 1, part += part) {
    if (share &amp; 1) sum += part;
  }
  return Math.floor(sum / 256);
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
  </xsl:template>

  <!-- how far into the step: the 256th before it, so that the two do not quite touch there -->
  <xsl:template name="whole-round-meeting">
    <xsl:text>
// As meeting, where one or both are round: how deep the ball is in says how long ago
// they touched. The answer is the 256th before that, so that they do not quite touch.
function roundMeeting(ball, other, gone</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>) {
  if (areStill(ball, other)</xsl:text><xsl:if test="$newcomers"> &amp;&amp; !anew</xsl:if><xsl:text>) return undefined;
  const way = wayApart(ball, other);
  if (way.depth &lt;= 1e-9) return undefined;
  const [across, down] = wentPast(ball, other).map(toPixels);
  if (!across &amp;&amp; !down &amp;&amp; way.depth &lt;= 0.001</xsl:text><xsl:if test="$newcomers"> &amp;&amp; !anew</xsl:if><xsl:text>) return undefined;
  const closing = -(across * way.x + down * way.y);
  const back = way.depth &lt; closing ? Math.ceil(256 * way.depth / closing) : gone;
  return { time: Math.max(0, gone - back), side: sideFacing(way) };
}
</xsl:text>
  </xsl:template>

  <xsl:template name="whole-edge-meeting">
    <xsl:text>
// When in a step a thing went past a side of the window, and how far past it is.
function edgeMeeting(thing, side, gone) {
  const [past, going] = {
    left: [-toWhole(thing.x), -thing.wentX],
    right: [toWhole(thing.x) + toWhole(thing.width - windowWidth), thing.wentX],
    top: [-toWhole(thing.y), -thing.wentY],
    bottom: [toWhole(thing.y) + toWhole(thing.height - windowHeight), thing.wentY],
  }[side];
  if (past &lt;= 0) return undefined;
  const back = past &lt; going ? shareTaken(past, going) : 0;
  return back &amp;&amp; back &lt;= gone ? { time: gone - back, side, depth: past } : { time: gone, side };
}
</xsl:text>
  </xsl:template>

  <xsl:template name="whole-moves">
    <xsl:param name="pairs" />
    <xsl:param name="list" />
    <xsl:text>  const met = new Set();
  // so many steps that one is the frame halved, and halved again
  let halvings = 0;
  while (1 &lt;&lt; halvings &lt; seconds * </xsl:text><xsl:value-of select="$steps-a-second" /><xsl:text> - 0.01) ++halvings;
</xsl:text><xsl:if test="$swinging"><xsl:text>  stepSeconds = seconds / (1 &lt;&lt; halvings);
</xsl:text></xsl:if><xsl:text>  let ran = true; // rules, that may have changed how anything goes
  for (let step = 0; step &lt; 1 &lt;&lt; halvings; ++step) {
    if (ran) </xsl:text><xsl:value-of select="$list" /><xsl:text>.forEach(thing => setPace(thing, seconds, halvings));
    ran = moveStep(</xsl:text><xsl:value-of select="concat($list, ', ', $pairs)" /><xsl:text>, met, seconds, halvings);
  }
</xsl:text>
  </xsl:template>

  <xsl:template name="whole-step">
    <xsl:param name="edges" />
    <xsl:if test="$swinging"><xsl:text>
// How long a step of this frame is, for what turns.
let stepSeconds = 0;
</xsl:text></xsl:if>
    <xsl:text>
// How far a thing goes in a frame, in whole numbers, and in one of its steps.
function setPace(thing, seconds, halvings) {
  thing.paceX = toWhole(</xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> * seconds);
  thing.paceY = toWhole(</xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> * seconds);
  thing.wentX = thing.paceX >> halvings;
  thing.wentY = thing.paceY >> halvings;
  thing.lostX = 0;
  thing.lostY = 0;
}

// One step on. What the halving loses is kept, so that the steps come to the whole move.
function stepOn(thing, halvings) {
</xsl:text>
    <xsl:if test="$hides"><xsl:text>  if (!thing.visible) {
    thing.wentX = 0;
    thing.wentY = 0;
    return;
  }
</xsl:text></xsl:if>
    <xsl:if test="$swinging"><xsl:text>  if (thing.spin) {
    const { x, y } = thing;
    moveOn(thing, stepSeconds);
    thing.wentX = toWhole(thing.x - x);
    thing.wentY = toWhole(thing.y - y);
    return;
  }
</xsl:text></xsl:if>
    <xsl:text>  const x = thing.paceX + thing.lostX;
  const y = thing.paceY + thing.lostY;
  thing.wentX = x >> halvings;
  thing.wentY = y >> halvings;
  thing.lostX = x - (thing.wentX &lt;&lt; halvings);
  thing.lostY = y - (thing.wentY &lt;&lt; halvings);
  putAt(thing, thing.wentX, thing.wentY);
}

// So far on from where it is.
function putAt(thing, across, down) {
  if (across) thing.x = toPixels(toWhole(thing.x) + across);
  if (down) thing.y = toPixels(toWhole(thing.y) + down);
}

// Everything goes one small step. Then, of all that came into something, the first to
// have touched first: the two go back to where they touched, their rules run there,
// and they go the rest of the step as they go now. Says whether any rules ran.
function moveStep(movers, pairs, met, seconds, halvings) {
  for (const thing of movers) stepOn(thing, halvings);
  const since = new Map(); // for how many 256ths one has gone the way it goes now, if not all
  let ran = false;
  for (;;) {
    const next = firstMeeting(pairs, met, since);
    if (!next) return ran;
    ran = true;
    met.add(next.pair);
    const { thing</xsl:text><xsl:if test="$touches">, other</xsl:if><xsl:text> } = next.pair;
    const both = </xsl:text><xsl:choose>
      <xsl:when test="$edges and $touches">other ? [thing, other] : [thing]</xsl:when>
      <xsl:when test="$touches">[thing, other]</xsl:when>
      <xsl:otherwise>[thing]</xsl:otherwise>
    </xsl:choose><xsl:text>;
    const undone = undoneFor(next, both);
    const before = both.map((one, index) => {
      putAt(one, -undone[index].x, -undone[index].y);
      return goingOf(one);
    });
</xsl:text>
    <xsl:call-template name="run-rules"><xsl:with-param name="edges" select="$edges" /></xsl:call-template>
    <xsl:call-template name="let-go-of" />
    <xsl:text>    both.forEach((one, index) => {
      if (goingOf(one) === before[index]) {
        putAt(one, undone[index].x, undone[index].y);
        return;
      }
      since.set(one, next.back);
      setPace(one, seconds, halvings);
</xsl:text>
    <xsl:if test="$hides"><xsl:text>      if (!one.visible) return;&#10;</xsl:text></xsl:if>
    <xsl:text>      putAt(one, shareOf(one.wentX, next.back), shareOf(one.wentY, next.back));
    });
  }
}

// How far each goes back to be where they touched: its share of the step and, across the
// side they met at, just as far as they are in.
function undoneFor({ side, back, depth }, both) {
  const undone = both.map(one => ({ x: shareOf(one.wentX ?? 0, back), y: shareOf(one.wentY ?? 0, back) }));
  if (!depth) return undone;
  const [its, others = { x: 0, y: 0 }] = undone;
  const way = side === 'left' || side === 'right' ? 'x' : 'y';
  const inBy = side === 'right' || side === 'bottom' ? depth : -depth;
  const moves = way === 'x' ? both[0].wentX : both[0].wentY;
  if (moves) its[way] = others[way] + inBy;
  else others[way] = its[way] - inBy;
  return undone;
}

// Where a thing is and how it goes, to be compared.
function goingOf(thing) {
  return [thing.x, thing.y, </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>, </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:if test="$swinging">, thing.spin</xsl:if><xsl:text>].join();
}
</xsl:text>
  </xsl:template>

  <!-- how far the one may go past the other in a step -->
  <xsl:template name="goes-past">
    <xsl:param name="axis" />
    <xsl:choose>
      <xsl:when test="$whole"><xsl:value-of select="concat('toPixels(Math.abs((thing.went', $axis, ' ?? 0) - (other.went', $axis, ' ?? 0)))')" /></xsl:when>
      <xsl:otherwise>
        <xsl:text>Math.abs(</xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="$axis" /></xsl:call-template>
        <xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="$axis" /></xsl:call-template>
        <xsl:text>) * seconds</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
