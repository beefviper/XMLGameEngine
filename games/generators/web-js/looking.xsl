<?xml version="1.0" encoding="UTF-8"?>
<!-- looking.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <sight method="..."> and <light method="...">: how one looks past what is in the
     way, when it is not by a line tried against each thing. By tiles the window is
     cut into them, and one is seen where the tile its middle is on is. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="looking" select="$kinds/sight | $kinds/light[past]" />
  <xsl:variable name="tiles-looking" select="$looking[@method = 'tiles' or @method = 'shadows']" />
  <xsl:variable name="by-walks" select="$looking[@method = 'tiles']" />
  <xsl:variable name="by-shadows" select="$looking[@method = 'shadows']" />
  <xsl:variable name="by-steps" select="$looking[@method = 'steps']" />

  <xsl:template match="sight/@method | light/@method | sight/tile | light/tile" mode="knows" />
  <xsl:template match="sight[@method = 'tiles' or @method = 'shadows'] | light[@method = 'tiles' or @method = 'shadows']" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(tile) and ../maze">by the tiles of its map, which it does not say</xsl:when>
      <xsl:when test="self::sight and not(../heading)">of what has no heading</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- looks: 'shadows', tile: 16, -->
  <xsl:template name="seeing-fields">
    <xsl:param name="how" select="'looks'" />
    <xsl:param name="side" select="'tile'" />
    <xsl:param name="indent" />
    <xsl:if test="@method and @method != 'line'">
      <xsl:value-of select="concat($indent, $how, &quot;: '&quot;, @method, &quot;'&quot;)" />
      <xsl:if test="tile and @method != 'steps'"><xsl:value-of select="concat(', ', $side, ': ')" /><xsl:apply-templates select="tile" mode="value" /></xsl:if>
      <xsl:text>,&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="looking">
    <xsl:if test="$tiles-looking">
      <xsl:text>
// The window cut into tiles, as one thing sees it: its own tile, and which are shut,
// their middle inside a wall.
function outlookOf(thing, walls, looks, side, reach) {
  const tile = side ?? Math.ceil(Math.max(thing.width, thing.height));
  const outlook = { tile, columns: Math.ceil(windowWidth / tile), rows: Math.ceil(windowHeight / tile), shut: [] };
  const { columns, rows, shut } = outlook;
  outlook.here = tileOf(outlook, thing.x + thing.width / 2, thing.y + thing.height / 2);
  for (const wall of walls) {
    if (wall === thing</xsl:text><xsl:if test="$hides"> || !wall.visible</xsl:if><xsl:text>) continue;
    for (let row = Math.max(0, Math.floor(wall.y / tile + 0.5)); row &lt; rows &amp;&amp; (row + 0.5) * tile &lt; wall.y + wall.height; ++row) {
      for (let column = Math.max(0, Math.floor(wall.x / tile + 0.5)); column &lt; columns &amp;&amp; (column + 0.5) * tile &lt; wall.x + wall.width; ++column) {
        shut[row * columns + column] = true;
      }
    }
  }
</xsl:text>
      <xsl:if test="$by-shadows"><xsl:text>  </xsl:text><xsl:if test="$by-walks">if (looks === 'shadows') </xsl:if><xsl:text>outlook.seen = castShadows(outlook, Math.ceil(reach / tile) + 1);
</xsl:text></xsl:if>
      <xsl:text>  return outlook;
}

// The tile a place is on, if it is on the ground.
function tileOf({ tile, columns, rows }, x, y) {
  const column = Math.floor(x / tile);
  const row = Math.floor(y / tile);
  return column &gt;= 0 &amp;&amp; row &gt;= 0 &amp;&amp; column &lt; columns &amp;&amp; row &lt; rows ? { column, row } : undefined;
}

// Whether nothing is between its own tile and another.
function isTileClear(outlook, there) {
  const { here } = outlook;
  if (!here || !there) return false;
  if (here.column === there.column &amp;&amp; here.row === there.row) return true;
</xsl:text>
      <xsl:if test="$by-shadows"><xsl:text>  </xsl:text><xsl:if test="$by-walks">if (outlook.seen) </xsl:if><xsl:text>return outlook.seen[there.row * outlook.columns + there.column] === true;
</xsl:text></xsl:if>
      <xsl:if test="$by-walks"><xsl:text>  // from the same end whichever of the two looks
  const isFirst = here.row &lt; there.row || here.row === there.row &amp;&amp; here.column &lt; there.column;
  return isFirst ? walkOver(outlook, here, there) : walkOver(outlook, there, here);
</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
    <xsl:if test="$by-walks">
      <xsl:text>
// Bresenham's line from tile to tile: the error says when the shorter way takes a
// step too.
function walkOver({ columns, shut }, from, to) {
  const wide = Math.abs(to.column - from.column);
  const high = -Math.abs(to.row - from.row);
  let { column, row } = from;
  let error = wide + high;
  for (;;) {
    const twice = 2 * error;
    if (twice &gt;= high) {
      error += high;
      column += Math.sign(to.column - from.column);
    }
    if (twice &lt;= wide) {
      error += wide;
      row += Math.sign(to.row - from.row);
    }
    if (column === to.column &amp;&amp; row === to.row) return true;
    if (shut[row * columns + column]) return false;
  }
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$by-shadows">
      <xsl:text>
// All the tiles seen from its own, no more than so many away: row by row outward in
// each quarter, between two slopes. A wall ends the part before it and begins
// another after it. A slope is so many tiles aside to so many away.
function castShadows({ columns, rows, shut, here }, within) {
  const seen = [];
  if (!here) return seen;
  const quarters = [
    (away, aside) =&gt; [here.column + aside, here.row - away], (away, aside) =&gt; [here.column + aside, here.row + away],
    (away, aside) =&gt; [here.column + away, here.row + aside], (away, aside) =&gt; [here.column - away, here.row + aside],
  ];
  for (const placeOf of quarters) {
    const parts = [{ away: 1, first: [-1, 1], last: [1, 1] }];
    while (parts.length) {
      let { away, first, last } = parts.pop();
      if (away &gt; within) continue;
      let wasShut;
      const end = Math.ceil(away * last[0] / last[1] - 0.5);
      for (let aside = Math.floor(away * first[0] / first[1] + 0.5); aside &lt;= end; ++aside) {
        const [column, row] = placeOf(away, aside);
        if (column &lt; 0 || row &lt; 0 || column &gt;= columns || row &gt;= rows) continue;
        const isShut = shut[row * columns + column] === true;
        const isBetween = aside * first[1] &gt;= away * first[0] &amp;&amp; aside * last[1] &lt;= away * last[0];
        if (isShut || isBetween) seen[row * columns + column] = true;
        const side = [2 * aside - 1, 2 * away];
        if (wasShut === true &amp;&amp; !isShut) first = side;
        if (wasShut === false &amp;&amp; isShut) parts.push({ away: away + 1, first, last: side });
        wasShut = isShut;
      }
      if (wasShut === false) parts.push({ away: away + 1, first, last });
    }
  }
  return seen;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$by-steps">
      <xsl:text>
// Whether the way from a place, so far across and down, is clear: in jumps, each as
// long as the nearest wall is far. Within half a pixel of one it is stopped.
function isClearByJumps(x, y, across, down, walls) {
  const length = Math.hypot(across, down);
  for (let gone = 0; gone &lt; length;) {
    const atX = x + across * gone / length;
    const atY = y + down * gone / length;
    const far = Math.min(Infinity, ...walls.map(wall =&gt; Math.hypot(
      Math.max(wall.x - atX, 0, atX - wall.x - wall.width), Math.max(wall.y - atY, 0, atY - wall.y - wall.height))));
    if (far &lt; 0.5) return false;
    gone += far;
  }
  return true;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$tiles-looking[self::sight]">
      <xsl:text>
// Whether a thing sees a tile: its middle is in its sight, and nothing is between.
function seesTile(thing, outlook, there) {
  const { here, tile } = outlook;
  if (!here || !there) return false;
  if (here.column === there.column &amp;&amp; here.row === there.row) return true;
  const across = (there.column + 0.5) * tile - thing.x - thing.width / 2;
  const down = (there.row + 0.5) * tile - thing.y - thing.height / 2;
  return isInSight(thing, across, down) &amp;&amp; isTileClear(outlook, there);
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="tiles-drawing">
    <xsl:if test="$tiles-looking[self::sight][color]">
      <xsl:text>
// The open tiles a thing sees, lying beneath it.
function drawTiles(thing) {
  const outlook = outlookOf(thing, thing.blockers(), thing.looks, thing.tile, thing.reach);
  const edge = place =&gt; Math.round(place * outlook.tile);
  pen.globalAlpha = 0.28;
  pen.fillStyle = thing.glow;
  for (let row = 0; row &lt; outlook.rows; ++row) {
    for (let column = 0; column &lt; outlook.columns; ++column) {
      if (outlook.shut[row * outlook.columns + column] || !seesTile(thing, outlook, { column, row })) continue;
      pen.fillRect(edge(column), edge(row), edge(column + 1) - edge(column), edge(row + 1) - edge(row));
    }
  }
  pen.globalAlpha = 1;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
