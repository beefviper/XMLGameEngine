<?xml version="1.0" encoding="UTF-8"?>
<!-- nearby.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- <nearby>: how the pairs near enough to meet are found at each look for the first, by a
     grid of cells or in a sorted list. Named `pairs`, or not at all, each is looked at, in a
     game of many things by one compare first (collisions.xsl, couldMeet). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="by-grid" select="/game/physics/nearby/@method = 'grid'" />
  <xsl:variable name="by-list" select="/game/physics/nearby/@method = 'sorted'" />

  <!-- in whole numbers a thing has with it how far it went -->
  <xsl:variable name="in-time" select="substring(', seconds', 1, 9 * not($whole))" />

  <xsl:template name="near-pairs">
    <xsl:text>
// How far from where it is a thing comes in the time, with a pixel to spare.
function reachOf(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>) {
  return 1 + </xsl:text><xsl:if test="not($whole)">seconds * </xsl:if><xsl:text>Math.hypot(</xsl:text><xsl:choose>
      <xsl:when test="$whole">toPixels(thing.wentX ?? 0), toPixels(thing.wentY ?? 0)</xsl:when>
      <xsl:when test="$stepping or $riders">goesX(thing), goesY(thing)</xsl:when>
      <xsl:otherwise>thing.velocityX, thing.velocityY</xsl:otherwise>
    </xsl:choose><xsl:text>)</xsl:text><xsl:if test="$swinging"> + Math.hypot(thing.width, thing.height)</xsl:if><xsl:text>;
}

function reachBox(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>) {
  const reach = reachOf(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>);
  const { x, y, width, height } = thing;
  return { thing, left: x - reach, top: y - reach, right: x + width + reach, bottom: y + height + reach };
}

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

// Whether two boxes have a part in common.
function isOver(box, other) {
  return box.left &lt; other.right &amp;&amp; other.left &lt; box.right &amp;&amp; box.top &lt; other.bottom &amp;&amp; other.top &lt; box.bottom;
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
  </xsl:template>
</xsl:stylesheet>
