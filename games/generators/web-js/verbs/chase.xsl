<?xml version="1.0" encoding="UTF-8"?>
<!-- chase.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <chase>: for the nearest of some things, at a speed, stopping when it is near
     enough: straight at it, or as its method= says at where the two will meet, across
     and down at once or along the longer of the two; <avoid>: round some things when
     they are in between. <flock>: on at a speed, as those of its kind near it pull
     it, and to or from others. Each is done once, so a timer does it again. What finds
     the nearest and turns a thing is aim.xsl's. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/timers//chase | group/timers//chase | chase/@object | chase/@method | chase/near | chase/avoid | avoid/@method | avoid/tile" mode="knows" />
  <xsl:template match="object/timers//flock | group/timers//flock | flock/near | flock/apart | flock/alike | flock/together | flock/toward | flock/from" mode="knows" />
  <xsl:template match="chase[ancestor::*[self::object or self::group][1][facing and .//fire]]" mode="knows" priority="3">by a thing that fires the way it faces</xsl:template>
  <xsl:template match="avoid/@object | flock/@object | flock/*/@object" mode="knows"><xsl:if test="not($kinds[ancestor-or-self::*/@name = current()] or $objects/@name = current())">what is not there</xsl:if></xsl:template>
  <xsl:template match="avoid/@class | flock/@class | flock/*/@class" mode="knows"><xsl:if test="not($kinds/ancestor-or-self::*/@class = current())">what is not there</xsl:if></xsl:template>

  <!-- all of an object=, a group or a class= -->
  <xsl:template name="all-named">
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[self::object or self::group]/@name = current()/@object or ancestor-or-self::*[@class][1]/@class = current()/@class]" /></xsl:call-template>
  </xsl:template>

  <!-- chase(wolf, nearest(wolf, lambs), status.pace, seconds);
       goRound(goose, hedges, 18, nearest(goose, cabbages), 40, seconds) || chase(goose, ...); -->
  <xsl:template match="chase" mode="do">
    <xsl:param name="it" />
    <xsl:variable name="how">
      <xsl:text>, </xsl:text><xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:text>, </xsl:text><xsl:apply-templates select="." mode="lead-value" /><xsl:text>, seconds</xsl:text>
      <xsl:if test="near"><xsl:text>, </xsl:text><xsl:apply-templates select="near" mode="value" /></xsl:if>
      <xsl:text>)</xsl:text>
    </xsl:variable>
    <xsl:for-each select="avoid">
      <xsl:value-of select="concat('goRound(', $it, ', ')" /><xsl:call-template name="all-named" /><xsl:text>, </xsl:text>
      <xsl:apply-templates select="tile" mode="value" />
      <xsl:if test="not(tile)"><xsl:value-of select="concat('Math.ceil(Math.max(', $it, '.width, ', $it, '.height))')" /></xsl:if>
      <xsl:value-of select="concat($how, ' || ')" />
    </xsl:for-each>
    <xsl:text>chase</xsl:text><xsl:choose><xsl:when test="@method = 'meet'">ToMeet</xsl:when><xsl:when test="@method = 'eight'">BothWays</xsl:when><xsl:when test="@method = 'four'">LongerWay</xsl:when></xsl:choose>
    <xsl:value-of select="concat('(', $it, $how, ';')" />
  </xsl:template>

  <xsl:variable name="chasers-turned" select="boolean($kinds[.//chase][heading])" />
  <xsl:variable name="stopping-near" select="boolean(//chase/near)" />
  <xsl:variable name="near-given" select="substring(', near = 0', 1, 10 * $stopping-near)" />

  <xsl:template match="chase" mode="function-of">
    <xsl:text>
// Sends a thing straight at another, but no further than its middle in so many
// seconds</xsl:text><xsl:if test="$stopping-near">, or than so near it</xsl:if><xsl:if test="$chasers-turned">; it turns that way</xsl:if><xsl:text>.
function chase(thing, other, speed, seconds</xsl:text><xsl:value-of select="$near-given" /><xsl:text>) {
  if (!other) return;
  const { x, y, distance } = wayTo(thing, other);
  const pace = Math.</xsl:text>
    <xsl:choose>
      <xsl:when test="$stopping-near">max(0, Math.min(speed, (distance - near) / seconds))</xsl:when>
      <xsl:otherwise>min(speed, distance / seconds)</xsl:otherwise>
    </xsl:choose>
    <xsl:text>;
  thing.velocityX = x * pace;
  thing.velocityY = y * pace;
</xsl:text>
    <xsl:if test="$chasers-turned"><xsl:value-of select="concat('  if (', substring(&quot;'heading' in thing &amp;&amp; &quot;, 1, 99 * boolean($kinds[.//chase][not(heading)])), 'distance &gt; ', substring('near', 1, 4 * $stopping-near), substring('0', 1, 1 * not($stopping-near)), ') thing.heading = headingOf(x, y);&#10;')" /></xsl:if>
    <xsl:text>}
</xsl:text>
    <xsl:if test="//chase/@method = 'meet'"><xsl:call-template name="chase-to-meet" /></xsl:if>
    <xsl:if test="//chase[@method = 'eight' or @method = 'four']"><xsl:call-template name="chase-along" /></xsl:if>
    <xsl:if test="//chase/avoid"><xsl:call-template name="go-round" /></xsl:if>
    <xsl:if test="not(//aim)"><xsl:call-template name="aiming" /></xsl:if>
  </xsl:template>

  <xsl:template name="chase-to-meet">
    <xsl:text>
// The same, but at where the two will meet, if the other goes on as it goes.
function chaseToMeet(thing, other, speed, seconds</xsl:text><xsl:value-of select="$near-given" /><xsl:text>) {
  if (!other) return;
  const place = whereMet(thing, other, speed);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$stopping-near"><xsl:text>  if (place.x === other.x &amp;&amp; place.y === other.y || wayTo(thing, other).distance &lt;= near) chase(thing, other, speed, seconds, near);
  else chase(thing, place, speed, seconds);
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  chase(thing, place, speed, seconds);
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>}
</xsl:text>
    <xsl:if test="not(//aim/lead)"><xsl:call-template name="where-met" /></xsl:if>
  </xsl:template>

  <xsl:template name="chase-along">
    <xsl:variable name="is-far"><xsl:choose><xsl:when test="$stopping-near">distance &gt; near</xsl:when><xsl:otherwise>distance &gt; 0</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="ahead"><xsl:if test="$chasers-turned">&#10;  turnAhead(thing);</xsl:if></xsl:variable>
    <xsl:text>
// How fast to go so far along one way: at that speed, and no further than so far.
const upTo = (far, speed, seconds) =&gt; Math.sign(far) * Math.min(speed, Math.abs(far) / seconds);
</xsl:text>
    <xsl:if test="$chasers-turned"><xsl:text>
// Turned to look the way it goes.
function turnAhead(thing) {
  const { velocityX, velocityY } = thing;
  if ('heading' in thing &amp;&amp; (velocityX !== 0 || velocityY !== 0)) thing.heading = headingOf(velocityX, velocityY);
}
</xsl:text></xsl:if>
    <xsl:if test="//chase/@method = 'eight'"><xsl:text>
// Sends a thing across and down at once, each at a speed until it is level with another.
function chaseBothWays(thing, other, speed, seconds</xsl:text><xsl:value-of select="$near-given" /><xsl:text>) {
  if (!other) return;
  const { across, down, distance } = wayTo(thing, other);
  const isFar = </xsl:text><xsl:value-of select="$is-far" /><xsl:text>;
  thing.velocityX = isFar ? upTo(across, speed, seconds) : 0;
  thing.velocityY = isFar ? upTo(down, speed, seconds) : 0;</xsl:text><xsl:value-of select="$ahead" /><xsl:text>
}
</xsl:text></xsl:if>
    <xsl:if test="//chase/@method = 'four'"><xsl:text>
// Sends a thing along the longer of the two ways to another only.
function chaseLongerWay(thing, other, speed, seconds</xsl:text><xsl:value-of select="$near-given" /><xsl:text>) {
  if (!other) return;
  const { across, down, distance } = wayTo(thing, other);
  const isFar = </xsl:text><xsl:value-of select="$is-far" /><xsl:text>;
  const isAcross = Math.abs(across) &gt;= Math.abs(down);
  thing.velocityX = isFar &amp;&amp; isAcross ? upTo(across, speed, seconds) : 0;
  thing.velocityY = isFar &amp;&amp; !isAcross ? upTo(down, speed, seconds) : 0;</xsl:text><xsl:value-of select="$ahead" /><xsl:text>
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="go-round">
    <xsl:text>
// The ground about some boxes, as one sees it that goes round them: cut into tiles,
// and for each tile it was after something on, how far every other is from there.
const grounds = new Map();
function groundRound(boxes, tile) {
  const looks = `${tile} ${boxes.map(box =&gt; Object.values(box)).join(' ')}`;
  if (!grounds.has(looks)) {
    if (grounds.size === 8) grounds.delete(grounds.keys().next().value);
    const columns = Math.ceil(windowWidth / tile);
    const rows = Math.ceil(windowHeight / tile);
    const middleOf = place =&gt; ({ x: (place % columns + 0.5) * tile, y: (Math.floor(place / columns) + 0.5) * tile });
    const isShut = ({ x, y }) =&gt; boxes.some(box =&gt; x &gt; box.left &amp;&amp; x &lt; box.right &amp;&amp; y &gt; box.top &amp;&amp; y &lt; box.bottom);
    const shut = Array.from({ length: columns * rows }, (none, place) =&gt; isShut(middleOf(place)));
    grounds.set(looks, { boxes, tile, columns, rows, middleOf, shut, kept: new Map() });
  }
  return grounds.get(looks);
}

// The place on the ground a point is at; and those about one, beside it first and
// nothing past the edge.
function placeAt({ tile, columns, rows }, { x, y }) {
  const within = (number, count) =&gt; Math.max(0, Math.min(count - 1, Math.floor(number / tile)));
  return within(y, rows) * columns + within(x, columns);
}
const aboutOne = [[0, -1], [-1, 0], [0, 1], [1, 0], [-1, -1], [-1, 1], [1, 1], [1, -1]];
function placesAbout({ columns, rows }, place) {
  return aboutOne.map(([across, down]) =&gt; {
    const column = place % columns + across;
    const row = Math.floor(place / columns) + down;
    return column &lt; 0 || row &lt; 0 || column &gt;= columns || row &gt;= rows ? undefined : row * columns + column;
  });
}

// Whether a straight line goes through none of the boxes.
function isClear({ boxes }, from, to) {
  return !boxes.some(box =&gt; {
    let first = 0;
    let last = 1;
    const isWithin = (start, along, low, high) =&gt; {
      if (along === 0) return start &gt; low &amp;&amp; start &lt; high;
      const ends = [(low - start) / along, (high - start) / along];
      first = Math.max(first, Math.min(...ends));
      last = Math.min(last, Math.max(...ends));
      return first &lt; last;
    };
    return isWithin(from.x, to.x - from.x, box.left, box.right) &amp;&amp; isWithin(from.y, to.y - from.y, box.top, box.bottom);
  });
}

// How far every place is from that one round what is shut, out from it: 5 to one
// beside, 7 to one at a corner, never past the corner of a box.
function lengthsTo(ground, there) {
  const { kept, shut } = ground;
  if (kept.has(there)) return kept.get(there);
  const lengths = [];
  const open = [[there]]; // by how far they are
  for (let length = 0; length &lt; open.length; length += 1) {
    for (const place of open[length] ?? []) {
      if (lengths[place] !== undefined) continue;
      lengths[place] = length;
      const about = placesAbout(ground, place);
      const isOpen = index =&gt; about[index] !== undefined &amp;&amp; !shut[about[index]];
      about.forEach((next, index) =&gt; {
        const isCorner = index &gt;= 4;
        if (!isOpen(index) || isCorner &amp;&amp; !(isOpen(index - 4) &amp;&amp; isOpen((index - 3) % 4))) return;
        (open[length + (isCorner ? 7 : 5)] ??= []).push(next);
      });
    }
  }
  kept.set(there, lengths);
  return lengths;
}

// Sends a thing round some others to another, when they are in between: whether they
// are. Of the tiles about it, it goes to the one on the shortest way that it can go
// straight to.
function goRound(thing, others, tile, other, speed, seconds</xsl:text><xsl:value-of select="$near-given" /><xsl:text>) {
  if (!other</xsl:text><xsl:if test="$stopping-near"> || wayTo(thing, other).distance &lt;= near</xsl:if><xsl:text>) return false;
  const halfWidth = Math.ceil(thing.width) / 2;
  const halfHeight = Math.ceil(thing.height) / 2;
  const boxes = others</xsl:text><xsl:if test="$hides">.filter(one =&gt; one.visible)</xsl:if><xsl:text>.map(({ x, y, width, height }) =&gt; (
    { left: x - halfWidth, right: x + width + halfWidth, top: y - halfHeight, bottom: y + height + halfHeight }));
  const ground = groundRound(boxes, tile);
  const middle = one =&gt; ({ x: one.x + one.width / 2, y: one.y + one.height / 2 });
  const from = middle(thing);
  const to = middle(other);
  if (isClear(ground, from, to)) return false;
  const lengths = lengthsTo(ground, placeAt(ground, to));
  const ways = placesAbout(ground, placeAt(ground, from))
    .filter(place =&gt; lengths[place] !== undefined)
    .map(place =&gt; ({ ...ground.middleOf(place), far: lengths[place] * tile / 5 }));
  for (const way of ways) way.far += Math.hypot(way.x - from.x, way.y - from.y);
  const shortest = some =&gt; some.reduce((best, way) =&gt; way.far &lt; (best?.far ?? Infinity) ? way : best, undefined);
  const next = shortest(ways.filter(way =&gt; isClear(ground, from, way))) ?? shortest(ways);
  if (next) chase(thing, { x: next.x, y: next.y, width: 0, height: 0 }, speed, seconds);
  return next !== undefined;
}
</xsl:text>
  </xsl:template>

  <!-- flock(starling, starlings, { speed: 70, near: 70, apart: 1.1 }, pullTo(...), pullFrom(...)); -->
  <xsl:template match="flock" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('flock(', $it, ', ')" /><xsl:call-template name="all-named" />
    <xsl:text>, { speed: </xsl:text><xsl:apply-templates select="." mode="lead-value" />
    <xsl:for-each select="near | apart | alike | together"><xsl:value-of select="concat(', ', name(), ': ')" /><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text> }</xsl:text>
    <xsl:for-each select="toward | from">
      <xsl:value-of select="concat(', pull', substring('To', 1, 2 * boolean(self::toward)), substring('From', 1, 4 * boolean(self::from)), '(', $it, ', ')" />
      <xsl:choose>
        <xsl:when test="@class"><xsl:value-of select="concat('nearest(', $it, ', ')" /><xsl:call-template name="all-named" /><xsl:text>)</xsl:text></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:otherwise>
      </xsl:choose>
      <xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" />
      <xsl:if test="self::from"><xsl:text>, </xsl:text><xsl:apply-templates select="../near" mode="value" /></xsl:if>
      <xsl:text>)</xsl:text>
    </xsl:for-each>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="flock" mode="function-of">
    <xsl:text>
// Sends a thing on at its speed in a flock: its way now, the pulls it is given and
// those of the flock near it, added up: away from each, more the closer; as they go;
// and to the middle of them.
function flock(thing, things, { speed, near, apart = 0, alike = 0, together = 0 }, ...pulls) {
  const sum = ways =&gt; ways.reduce((all, { x, y }) =&gt; ({ x: all.x + x, y: all.y + y }), { x: 0, y: 0 });
  const times = ({ x, y }, number) =&gt; ({ x: x * number, y: y * number });
  const atMostOne = way =&gt; times(way, 1 / Math.max(1, Math.hypot(way.x, way.y)));
  const velocityOf = one =&gt; ({ x: one.velocityX, y: one.velocityY });
  const others = things
    .filter(one =&gt; one !== thing</xsl:text><xsl:if test="$hides"> &amp;&amp; one.visible</xsl:if><xsl:text>)
    .map(one =&gt; ({ one, ...wayTo(thing, one) }))
    .filter(({ distance }) =&gt; distance &lt; near);
  if (speed &gt; 0) pulls.push(atMostOne(times(velocityOf(thing), 1 / speed)));
  if (others.length &gt; 0) {
    const share = 1 / others.length;
    pulls.push(times(atMostOne(sum(others.map(other =&gt; times(other, other.distance / near - 1)))), apart));
    pulls.push(times(sum(others.map(other =&gt; times(other, other.distance))), share / near * together));
    if (speed &gt; 0) pulls.push(times(atMostOne(times(sum(others.map(({ one }) =&gt; velocityOf(one))), share / speed)), alike));
  }
  const way = sum(pulls);
  const length = Math.hypot(way.x, way.y);
  if (length === 0) return;
  thing.velocityX = way.x * speed / length;
  thing.velocityY = way.y * speed / length;
</xsl:text>
    <xsl:if test="$kinds[(. | ancestor::group)//flock][heading]"><xsl:text>  if ('heading' in thing) thing.heading = headingOf(way.x, way.y);
</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
    <xsl:if test="//flock/toward"><xsl:text>
// The pull to another, however far.
function pullTo(thing, other, weight) {
  if (!other) return { x: 0, y: 0 };
  const { x, y } = wayTo(thing, other);
  return { x: x * weight, y: y * weight };
}
</xsl:text></xsl:if>
    <xsl:if test="//flock/from"><xsl:text>
// The pull away from another that is near, more the closer.
function pullFrom(thing, other, weight, near) {
  if (!other) return { x: 0, y: 0 };
  const { x, y, distance } = wayTo(thing, other);
  const pull = Math.min(0, distance / near - 1) * weight;
  return { x: x * pull, y: y * pull };
}
</xsl:text></xsl:if>
    <xsl:if test="not(//aim or //chase)"><xsl:call-template name="aiming" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
