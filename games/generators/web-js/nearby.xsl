<?xml version="1.0" encoding="UTF-8"?>
<!-- nearby.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- <nearby>: how the pairs near enough to meet are found at each look for the first: by a
     grid of cells, in a sorted list, on the tiles under what moves or by rows. Named `pairs`, or not at all, each is looked at, in a
     game of many things by one compare first (collisions.xsl, couldMeet). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="by-grid" select="/game/physics/nearby/@method = 'grid'" />
  <xsl:variable name="by-list" select="/game/physics/nearby/@method = 'sorted'" />
  <xsl:variable name="by-tiles" select="/game/physics/nearby/@method = 'tiles'" />
  <xsl:variable name="by-rows" select="/game/physics/nearby/@method = 'rows'" />
  <xsl:variable name="near-only" select="$by-grid or $by-list or $by-tiles or $by-rows" />

  <!-- in whole numbers a thing has with it how far it went -->
  <xsl:variable name="in-time" select="substring(', seconds', 1, 9 * not($whole))" />

  <xsl:template name="reach-boxes">
    <xsl:text>
// How far from where it is a thing comes in the time, with a pixel to spare.
function reachOf(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>) {
  return 1 + </xsl:text><xsl:if test="not($whole)">seconds * </xsl:if><xsl:text>Math.hypot(</xsl:text><xsl:choose>
      <xsl:when test="$whole">toPixels(thing.wentX ?? 0), toPixels(thing.wentY ?? 0)</xsl:when>
      <xsl:when test="$whole-speeds">thing.paceX ?? 0, thing.paceY ?? 0</xsl:when>
      <xsl:when test="$striding or $riders">goesX(thing), goesY(thing)</xsl:when>
      <xsl:otherwise>thing.velocityX, thing.velocityY</xsl:otherwise>
    </xsl:choose><xsl:text>)</xsl:text><xsl:if test="$swinging"> + Math.hypot(thing.width, thing.height)</xsl:if><xsl:text>;
}

function reachBox(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>) {
  const reach = reachOf(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>);
  const { x, y, width, height } = thing;
  return { thing, left: x - reach, top: y - reach, right: x + width + reach, bottom: y + height + reach };
}

// Whether two boxes have a part in common.
function isOver(box, other) {
  return box.left &lt; other.right &amp;&amp; other.left &lt; box.right &amp;&amp; box.top &lt; other.bottom &amp;&amp; other.top &lt; box.bottom;
}
</xsl:text>
  </xsl:template>

  <xsl:template name="near-pairs">
    <xsl:text>
// Of a list of pairs: the things in them, each with those it is paired with and the
// number of that pair. Those with the edge of the window are apart.
const partnersOf = new WeakMap();

function partnersIn(pairs) {
  if (partnersOf.has(pairs)) return partnersOf.get(pairs);
  const partners = new Map();
  const edges = [];
  const add = (one, other, number) => {
    if (!partners.has(one)) partners.set(one, new Map());
    partners.get(one).set(other, number);
  };
  pairs.forEach(({ thing, other }, number) => {
    if (!other) {
      edges.push(number);
      return;
    }
    add(thing, other, number);
    add(other, thing, number);
  });
  const known = { partners, edges, boxes: [...partners.keys()].map(thing => ({ thing })) };
  partnersOf.set(pairs, known);
  return known;
}
</xsl:text>
    <xsl:if test="$by-grid"><xsl:text>
// The pairs near enough to meet in the time, in their own order. Each thing is put in
// every cell of a grid that its move goes over, and looked at with those there already.
// What is past the window is in the cells at its sides.
function nearPairs(pairs</xsl:text><xsl:value-of select="$in-time" /><xsl:text>) {
  const { partners, edges, boxes } = partnersIn(pairs);
</xsl:text>
      <xsl:choose>
        <xsl:when test="/game/physics/nearby/cell"><xsl:value-of select="concat('  const cell = ', normalize-space(/game/physics/nearby/cell), ';&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:text>  // a cell is twice as wide as the things are: most are in one or two of them
  const sides = boxes.reduce((sum, { thing }) => sum + Math.max(thing.width, thing.height), 0);
  const cell = Math.max(1, 2 * sides / boxes.length || windowWidth);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  const across = place => Math.floor(Math.min(Math.max(place, 0), windowWidth) / cell);
  const down = place => Math.floor(Math.min(Math.max(place, 0), windowHeight) / cell);
  const columns = across(windowWidth) + 1;
  const cells = [];
  const near = new Set(edges);
  for (const { thing } of boxes) {
    const box = reachBox(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>);
    for (let row = down(box.top); row &lt;= down(box.bottom); ++row) {
      for (let column = across(box.left); column &lt;= across(box.right); ++column) {
        const there = cells[row * columns + column] ??= [];
        for (const other of there) {
          const number = partners.get(thing).get(other.thing);
          if (number !== undefined &amp;&amp; isOver(box, other)) near.add(number);
        }
        there.push(box);
      }
    }
  }
  return [...near].sort((a, b) => a - b).map(number => pairs[number]);
}
</xsl:text></xsl:if>
    <xsl:if test="$by-list"><xsl:text>
// The pairs near enough to meet in the time, in their own order. The things are in a
// list by their left sides, and each is looked at with those after it, up to the first
// that begins past its right side. The list is kept: it is nearly in order from the
// last look, so that putting it in order again is a few moves.
function nearPairs(pairs</xsl:text><xsl:value-of select="$in-time" /><xsl:text>) {
  const { partners, edges, boxes } = partnersIn(pairs);
  boxes.forEach(({ thing }, at) => {
    const box = reachBox(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>);
    let to = at;
    for (; to > 0 &amp;&amp; boxes[to - 1].left > box.left; --to) boxes[to] = boxes[to - 1];
    boxes[to] = box;
  });
  const near = [...edges];
  boxes.forEach((box, at) => {
    for (let next = at + 1; next &lt; boxes.length &amp;&amp; boxes[next].left &lt; box.right; ++next) {
      const number = partners.get(box.thing).get(boxes[next].thing);
      if (number !== undefined &amp;&amp; isOver(box, boxes[next])) near.push(number);
    }
  });
  return near.sort((a, b) => a - b).map(number => pairs[number]);
}
</xsl:text></xsl:if>
    <xsl:if test="$by-rows"><xsl:text>
// The pairs near enough to meet in the time, in their own order. Each thing is put in
// every row of the window that its move goes over, and looked at with those there
// already. What is past the window is in the row at that side.
function nearPairs(pairs</xsl:text><xsl:value-of select="$in-time" /><xsl:text>) {
  const { partners, edges, boxes } = partnersIn(pairs);
</xsl:text>
      <xsl:choose>
        <xsl:when test="/game/physics/nearby/row"><xsl:value-of select="concat('  const high = ', normalize-space(/game/physics/nearby/row), ';&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:text>  // a row is twice as high as the things are: most are in one or two of them
  const heights = boxes.reduce((sum, { thing }) => sum + Math.min(thing.height, windowHeight), 0);
  const high = Math.max(1, 2 * heights / boxes.length || windowHeight);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  const rowAt = place => Math.floor(Math.min(Math.max(place, 0), windowHeight) / high);
  const rows = [];
  const near = new Set(edges);
  for (const { thing } of boxes) {
    const box = reachBox(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>);
    for (let row = rowAt(box.top); row &lt;= rowAt(box.bottom); ++row) {
      const there = rows[row] ??= [];
      for (const other of there) {
        const number = partners.get(thing).get(other.thing);
        if (number !== undefined &amp;&amp; isOver(box, other)) near.add(number);
      }
      there.push(box);
    }
  }
  return [...near].sort((a, b) => a - b).map(number => pairs[number]);
}
</xsl:text></xsl:if>
    <xsl:if test="$by-tiles"><xsl:text>
// What stands still, on tiles as big as most of it is. It is kept from look to look:
// only what came, went or began to move is put down or taken up.
function tilesFor(boxes) {
  const sizes = {};
  for (const { thing: { width, height } } of boxes) (sizes[`${width} ${height}`] ??= { width, height, times: 0 }).times += 1;
  const usual = Object.values(sizes).reduce((most, size) => size.times > most.times ? size : most, { times: 0 });
  return { width: Math.max(1, usual.width), height: Math.max(1, usual.height), under: new Map(), laid: new Map() };
}

// The numbers of the tiles that a box is over; past the window, those at its sides.
function tilesUnder({ left, top, right, bottom }, { width, height }) {
  const across = place => Math.floor(Math.min(Math.max(place, 0), windowWidth) / width);
  const down = place => Math.floor(Math.min(Math.max(place, 0), windowHeight) / height);
  const numbers = [];
  for (let row = down(top); row &lt;= down(bottom); ++row) {
    for (let column = across(left); column &lt;= across(right); ++column) numbers.push(row * (across(windowWidth) + 1) + column);
  }
  return numbers;
}

// The pairs near enough to meet in the time, in their own order: each thing that moves
// with what stands on the tiles under it, and with the others that move.
function nearPairs(pairs</xsl:text><xsl:value-of select="$in-time" /><xsl:text>) {
  const known = partnersIn(pairs);
  const { partners, edges, boxes } = known;
  const tiles = known.tiles ??= tilesFor(boxes);
  const { under, laid } = tiles;
  const movers = [];
  for (const { thing } of boxes) {
    const moves = </xsl:text><xsl:if test="$swinging">thing.spin || </xsl:if><xsl:if test="$newcomers">newcomers.has(thing) || </xsl:if><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> || </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>;
    const { x, y, width, height } = thing;
    const was = laid.get(thing);
    if (was &amp;&amp; (moves || was.x !== x || was.y !== y || was.width !== width || was.height !== height)) {
      for (const tile of was.over) under.get(tile).delete(was.box);
      laid.delete(thing);
    }
    if (!moves &amp;&amp; laid.has(thing)) continue;
    const box = reachBox(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>);
    if (moves) {
      movers.push(box);
      continue;
    }
    const over = tilesUnder(box, tiles);
    for (const tile of over) {
      if (!under.has(tile)) under.set(tile, new Set());
      under.get(tile).add(box);
    }
    laid.set(thing, { x, y, width, height, over, box });
  }
  const near = new Set(edges);
  const look = (box, other) => {
    const number = partners.get(box.thing).get(other.thing);
    if (number !== undefined &amp;&amp; isOver(box, other)) near.add(number);
  };
  movers.forEach((box, at) => {
    for (const tile of tilesUnder(box, tiles)) under.get(tile)?.forEach(other => look(box, other));
    for (const other of movers.slice(at + 1)) look(box, other);
  });
  return [...near].sort((a, b) => a - b).map(number => pairs[number]);
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
