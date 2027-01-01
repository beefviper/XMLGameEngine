<?xml version="1.0" encoding="UTF-8"?>
<!-- round.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <avoid> in a <chase>: how one that walks freely finds its way round some things:
     over tiles, from corner to corner of them, or through a mesh of the open ground.
     Each is written only where a game names it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="over-tiles" select="//avoid[not(@method) or @method = 'field']" />
  <xsl:variable name="by-corners" select="//avoid[@method = 'corners']" />
  <xsl:variable name="through-mesh" select="//avoid[@method = 'mesh']" />

  <xsl:template name="go-round"><xsl:text>
// What is in the way of one that goes round it: some boxes, each larger by half of
// that one, so that it can be looked at as a point, which can go from low to high.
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
const isInside = ({ left, right, top, bottom }, { x, y }) =&gt; x &gt; left &amp;&amp; x &lt; right &amp;&amp; y &gt; top &amp;&amp; y &lt; bottom;
</xsl:text><xsl:if test="$over-tiles"><xsl:text>
// Over the ground cut into tiles: for each tile it was after something on, how far
// every other is from there. Of the tiles about it, it goes to the one on the shortest
// way that it can go straight to.
function overTiles(ground, size) {
  const { boxes, low } = ground;
  const tile = size || Math.max(low.x * 2, low.y * 2, 1);
  const columns = Math.ceil(windowWidth / tile);
  const rows = Math.ceil(windowHeight / tile);
  const middleOf = place =&gt; ({ x: (place % columns + 0.5) * tile, y: (Math.floor(place / columns) + 0.5) * tile });
  const shut = Array.from({ length: columns * rows }, (none, place) =&gt; boxes.some(box =&gt; isInside(box, middleOf(place))));
  const kept = new Map();

  const placeAt = ({ x, y }) =&gt; {
    const within = (number, count) =&gt; Math.max(0, Math.min(count - 1, Math.floor(number / tile)));
    return within(y, rows) * columns + within(x, columns);
  };
  // those beside one first, and nothing past the edge
  const aboutOne = [[0, -1], [-1, 0], [0, 1], [1, 0], [-1, -1], [-1, 1], [1, 1], [1, -1]];
  const placesAbout = place =&gt; aboutOne.map(([across, down]) =&gt; {
    const column = place % columns + across;
    const row = Math.floor(place / columns) + down;
    return column &lt; 0 || row &lt; 0 || column &gt;= columns || row &gt;= rows ? undefined : row * columns + column;
  });
  // How far every place is from that one round what is shut, out from it: 5 to one
  // beside, 7 to one at a corner, never past the corner of a box.
  const lengthsTo = there =&gt; {
    if (kept.has(there)) return kept.get(there);
    const lengths = [];
    const open = [[there]]; // by how far they are
    for (let length = 0; length &lt; open.length; length += 1) {
      for (const place of open[length] ?? []) {
        if (lengths[place] !== undefined) continue;
        lengths[place] = length;
        const about = placesAbout(place);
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
  };

  return (from, to) =&gt; {
    if (isClear(ground, from, to)) return undefined;
    const lengths = lengthsTo(placeAt(to));
    const farBy = (place, more) =&gt; {
      const { x, y } = middleOf(place);
      return { x, y, far: lengths[place] * tile / 5 + Math.hypot(x - from.x, y - from.y) + more };
    };
    const ways = placesAbout(placeAt(from)).filter(place =&gt; lengths[place] !== undefined).map(place =&gt; farBy(place, 0));
    // its own, when a box's corner hides the next one from the edge of it
    const own = placeAt(from);
    if (lengths[own] !== undefined &amp;&amp; Math.hypot(middleOf(own).x - from.x, middleOf(own).y - from.y) &gt; 1) ways.push(farBy(own, tile / 10));
    const shortest = some =&gt; some.reduce((best, way) =&gt; way.far &lt; (best?.far ?? Infinity) ? way : best, undefined);
    return shortest(ways.filter(way =&gt; isClear(ground, from, way))) ?? shortest(ways);
  };
}
</xsl:text></xsl:if><xsl:text></xsl:text><xsl:if test="$by-corners or $through-mesh"><xsl:text>
const isOpen = ({ boxes, low, high }, at) =&gt;
  at.x &gt;= low.x &amp;&amp; at.y &gt;= low.y &amp;&amp; at.x &lt;= high.x &amp;&amp; at.y &lt;= high.y &amp;&amp; !boxes.some(box =&gt; isInside(box, at));
const farFrom = (one, other) =&gt; Math.hypot(other.x - one.x, other.y - one.y);

// The nearest open place to one in a box, out at one of its sides.
function nearestOpen(ground, at) {
  for (let tries = 0; tries &lt; 4; tries += 1) {
    const box = ground.boxes.find(each =&gt; isInside(each, at));
    if (!box) break;
    const { x, y } = at;
    const sides = [{ x: box.left, y }, { x: box.right, y }, { x, y: box.top }, { x, y: box.bottom }]
      .sort((one, other) =&gt; farFrom(at, one) - farFrom(at, other));
    at = sides.find(side =&gt; isOpen(ground, side)) ?? sides[0];
  }
  return at;
}

// The corners of a box, and which way each is off its middle.
const cornersOf = ({ left, right, top, bottom }) =&gt; [
  { x: left, y: top, outX: -1, outY: -1 }, { x: right, y: top, outX: 1, outY: -1 },
  { x: left, y: bottom, outX: -1, outY: 1 }, { x: right, y: bottom, outX: 1, outY: 1 }];

// Where to head for the next place of a way so as to go round each corner in a curve.
// A circle as wide each way as the bend lies in every corner, its edge on the corner
// itself; who would cut one goes along its tangent.
function bentRound(ground, from, next, bend) {
  const length = farFrom(from, next);
  if (!bend || length === 0) return next;
  const aheadX = (next.x - from.x) / length;
  const aheadY = (next.y - from.y) / length;

  // Of the circles the straight line cuts, the tangent that turns furthest off it, to
  // the side on which the line passes the first of them.
  const cut = [];
  for (const corner of ground.boxes.flatMap(cornersOf)) {
    const { x, y, outX, outY } = corner;
    const middle = { x: x - outX * bend * Math.SQRT1_2, y: y - outY * bend * Math.SQRT1_2 };
    const along = aheadX * (middle.x - from.x) + aheadY * (middle.y - from.y);
    const across = aheadX * (middle.y - from.y) - aheadY * (middle.x - from.x);
    if (along &lt;= 0 || Math.abs(across) &gt;= bend - 0.01 || farFrom(middle, next) &lt; bend - 0.01) continue;
    const reached = along - Math.sqrt(bend ** 2 - across ** 2);
    const isCorner = [0.1, -0.1].every(beside =&gt; isOpen(ground, { x: x + outX * beside, y: y - outY * beside }));
    if (reached &gt;= length || !isCorner) continue;
    const apart = farFrom(from, middle);
    const off = Math.asin(Math.min(1, bend / apart)) - Math.asin(Math.min(1, Math.abs(across) / apart));
    cut.push({ reached, off, side: across &gt; 0 ? -1 : 1, length: Math.sqrt(Math.max(0, apart ** 2 - bend ** 2)) });
  }
  if (cut.length === 0) return next;
  const { side } = cut.reduce((first, one) =&gt; one.reached &lt; first.reached ? one : first);
  const tangent = cut.filter(one =&gt; one.side === side).reduce((widest, one) =&gt; one.off &gt; widest.off ? one : widest);
  const sine = Math.sin(tangent.off) * side;
  const cosine = Math.cos(tangent.off);
  const far = Math.max(tangent.length, bend / 2);
  const bent = { x: from.x + (aheadX * cosine - aheadY * sine) * far, y: from.y + (aheadX * sine + aheadY * cosine) * far };
  return isOpen(ground, bent) &amp;&amp; isClear(ground, from, bent) ? bent : next;
}

// Where to go first from one place to another; nothing when that is straight on, or no
// way leads there. firstOf: the first place of the way between two open ones.
function goingRound(ground, bend, from, to, firstOf) {
  let next = to;
  if (!isClear(ground, from, to)) {
    const start = nearestOpen(ground, from);
    const end = nearestOpen(ground, to);
    if (farFrom(from, start) &gt; 0) next = start;
    else next = isClear(ground, start, end) ? end : firstOf(start, end);
  }
  if (!next) return undefined;
  const bent = bentRound(ground, from, next, bend);
  return farFrom(bent, to) === 0 ? undefined : bent;
}

// Takes the nearest of those reached off the list.
function takeNearest(open) {
  const nearest = open.reduce((best, one, index) =&gt; one.whole &lt; open[best].whole ? index : best, 0);
  return open.splice(nearest, 1)[0];
}
</xsl:text></xsl:if><xsl:text></xsl:text><xsl:if test="$by-corners"><xsl:text>
// From corner to corner of what is in the way, the shortest way there is. The corners
// that see each other are joined once, and a way goes along those lines.
function byCorners(ground, bend) {
  const corners = ground.boxes.flatMap(cornersOf).filter(corner =&gt; isOpen(ground, corner)).map(corner =&gt; ({ ...corner, lines: [] }));
  // The shortest way goes on along one of its two sides, never straight off it.
  const isPassed = ({ outX, outY }, from, to) =&gt; outX * (to.x - from.x) * outY * (to.y - from.y) &lt;= 0;
  corners.forEach((one, index) =&gt; {
    for (const other of corners.slice(0, index)) {
      if (!isPassed(one, one, other) || !isPassed(other, one, other) || !isClear(ground, one, other)) continue;
      one.lines.push(other);
      other.lines.push(one);
    }
  });

  // Out from the start, the corner whose whole way may be shortest first.
  const firstCorner = (start, end) =&gt; {
    const lengths = new Map();
    const open = [];
    const reach = (corner, length, first) =&gt; {
      if (length &gt;= (lengths.get(corner) ?? Infinity)) return;
      lengths.set(corner, length);
      open.push({ corner, length, first, whole: length + farFrom(corner, end) });
    };
    for (const corner of corners) {
      if (isPassed(corner, start, corner) &amp;&amp; isClear(ground, start, corner)) reach(corner, farFrom(start, corner), corner);
    }
    while (open.length &gt; 0) {
      const { corner, length, first } = takeNearest(open);
      if (corner === end) return first;
      if (length &gt; lengths.get(corner)) continue;
      if (isClear(ground, corner, end)) reach(end, length + farFrom(corner, end), first);
      for (const next of corner.lines) reach(next, length + farFrom(corner, next), first);
    }
    return undefined;
  };
  return (from, to) =&gt; goingRound(ground, bend, from, to, firstCorner);
}
</xsl:text></xsl:if><xsl:text></xsl:text><xsl:if test="$through-mesh"><xsl:text>
// Through the open ground, cut upright into a few boxes at the sides of what is in the
// way: from box to box by the doorways between them, then pulled tight.
function throughMesh(ground, bend) {
  const { low, high } = ground;
  const pieces = cutUpright(ground);
  const pieceAt = ({ x, y }) =&gt; pieces.find(({ left, top, right, bottom }) =&gt; x &gt;= left &amp;&amp; x &lt;= right &amp;&amp; y &gt;= top &amp;&amp; y &lt;= bottom);
  const between = (least, most, number) =&gt; Math.max(least, Math.min(most, number));
  const inWindow = ({ x, y }) =&gt; ({ x: between(low.x, high.x, x), y: between(low.y, high.y, y) });

  // Through each doorway where a straight line to the end would go, or nearest to it.
  const doorwaysTo = (from, to) =&gt; {
    const first = pieceAt(from);
    const last = pieceAt(to);
    if (!first || !last) return undefined;
    const entered = new Map([[first, { length: 0, at: from }]]);
    const open = [{ piece: first, whole: 0 }];
    const done = new Set();
    while (open.length &gt; 0 &amp;&amp; !done.has(last)) {
      const { piece } = takeNearest(open);
      if (done.has(piece)) continue;
      done.add(piece);
      const { length, at } = entered.get(piece);
      const ahead = to.x - at.x;
      for (const doorway of piece.doorways) {
        const far = doorway.x - at.x;
        const straight = far * ahead &gt; 0 ? at.y + (to.y - at.y) * Math.min(1, far / ahead) : at.y;
        const through = { x: doorway.x, y: between(doorway.top, doorway.bottom, straight) };
        const further = length + farFrom(at, through);
        if (done.has(doorway.into) || further &gt;= (entered.get(doorway.into)?.length ?? Infinity)) continue;
        entered.set(doorway.into, { length: further, at: through, piece, doorway });
        open.push({ piece: doorway.into, whole: further + farFrom(through, to) });
      }
    }
    if (!done.has(last)) return undefined;
    // the two posts of each, as one goes through it
    const posts = [{ left: to, right: to }];
    for (let into = last; into !== first; into = entered.get(into).piece) {
      const { x, top, bottom } = entered.get(into).doorway;
      const upper = { x, y: top };
      const lower = { x, y: bottom };
      posts.unshift(into.left === x ? { left: upper, right: lower } : { left: lower, right: upper });
    }
    return posts;
  };

  // What can be gone to straight narrows with each doorway; where that closes, the way
  // turns about the post it closes on.
  const pulledTight = (from, to, doorways) =&gt; {
    const turn = (one, other) =&gt; (one.x - from.x) * (other.y - from.y) - (one.y - from.y) * (other.x - from.x);
    const isHere = post =&gt; farFrom(from, post) === 0;
    let seen = { left: from, right: from };
    const at = { left: 0, right: 0 };
    for (let index = 0; index &lt; doorways.length; index += 1) {
      const { left, right } = doorways[index];
      let closedOn;
      if (turn(seen.right, right) &lt;= 0) {
        if (!isHere(seen.right) &amp;&amp; turn(seen.left, right) &lt;= 0) closedOn = 'left';
        else [seen.right, at.right] = [right, index];
      }
      if (!closedOn &amp;&amp; turn(seen.left, left) &gt;= 0) {
        if (!isHere(seen.left) &amp;&amp; turn(seen.right, left) &gt;= 0) closedOn = 'right';
        else [seen.left, at.left] = [left, index];
      }
      if (!closedOn) continue;
      if (!isHere(seen[closedOn])) return seen[closedOn];
      index = at[closedOn];
      at.left = index;
      at.right = index;
      seen = { left: from, right: from };
    }
    return to;
  };

  return (start, to) =&gt; goingRound(ground, bend, start, to, from =&gt; {
    const inside = inWindow(from);
    if (farFrom(from, inside) &gt; 0) return inside;
    const end = nearestOpen(ground, inWindow(to));
    const doorways = doorwaysTo(from, end);
    return doorways &amp;&amp; pulledTight(from, end, doorways);
  });
}

// Upright strips from each side of a box to the next; in each, what is open from top to
// bottom. A piece goes on into the next strip while it is as high.
function cutUpright({ boxes, low, high }) {
  const pieces = [];
  const inside = boxes.flatMap(({ left, right }) =&gt; [left, right]).filter(x =&gt; x &gt; low.x &amp;&amp; x &lt; high.x);
  const sides = [...new Set([low.x, high.x, ...inside])].sort((one, other) =&gt; one - other);
  let before = [];
  sides.slice(1).forEach((right, index) =&gt; {
    const left = sides[index];
    const shut = boxes.filter(box =&gt; box.left &lt;= left &amp;&amp; box.right &gt;= right).sort((one, other) =&gt; one.top - other.top);
    const strip = [];
    let top = low.y;
    for (const box of [...shut, { top: high.y, bottom: high.y }]) {
      const bottom = Math.min(box.top, high.y);
      if (bottom &gt; top) {
        let piece = before.find(one =&gt; one.top === top &amp;&amp; one.bottom === bottom);
        if (piece) piece.right = right;
        else pieces.push(piece = { left, top, right, bottom, doorways: [] });
        strip.push(piece);
      }
      top = Math.max(top, box.bottom);
    }
    for (const one of before) {
      for (const other of strip) {
        const doorway = { x: left, top: Math.max(one.top, other.top), bottom: Math.min(one.bottom, other.bottom) };
        if (one === other || doorway.top &gt;= doorway.bottom) continue;
        one.doorways.push({ ...doorway, into: other });
        other.doorways.push({ ...doorway, into: one });
      }
    }
    before = strip;
  });
  return pieces;
}
</xsl:text></xsl:if><xsl:text>
// Sends a thing round some others to another, when they are in between: whether they
// are. way: how it goes; by: how large its tiles are, or how wide it bends. Each way
// is kept as it was made, while the others stay.
const waysRound = new Map();
function goRound(thing, others, way, by, other, speed, seconds</xsl:text><xsl:value-of select="$near-given" /><xsl:text>) {
  if (!other</xsl:text><xsl:if test="$stopping-near"><xsl:text> || wayTo(thing, other).distance &lt;= near</xsl:text></xsl:if><xsl:text>) return false;
  const half = { x: Math.ceil(thing.width) / 2, y: Math.ceil(thing.height) / 2 };
  const boxes = others</xsl:text><xsl:if test="$hides"><xsl:text>.filter(one =&gt; one.visible)</xsl:text></xsl:if><xsl:text>.map(({ x, y, width, height }) =&gt; (
    { left: x - half.x, right: x + width + half.x, top: y - half.y, bottom: y + height + half.y }));
  const looks = `${way.name} ${by} ${half.x} ${half.y} ${boxes.map(box =&gt; Object.values(box)).join(' ')}`;
  if (!waysRound.has(looks)) {
    if (waysRound.size === 8) waysRound.delete(waysRound.keys().next().value);
    waysRound.set(looks, way({ boxes, low: half, high: { x: windowWidth - half.x, y: windowHeight - half.y } }, by));
  }
  const middle = one =&gt; ({ x: one.x + one.width / 2, y: one.y + one.height / 2 });
  const next = waysRound.get(looks)(middle(thing), middle(other));
  if (next) chase(thing, { x: next.x, y: next.y, width: 0, height: 0 }, speed, seconds);
  return next !== undefined;
}
</xsl:text></xsl:template>
</xsl:stylesheet>
