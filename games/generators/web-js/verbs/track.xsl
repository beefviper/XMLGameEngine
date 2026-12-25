<?xml version="1.0" encoding="UTF-8"?>
<!-- track.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <track /> in an action the mouse runs: its middle where the mouse is, kept in
     the window. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/track[not(@* or node())]" mode="knows" />

  <xsl:template match="map/object/actions/action/track" mode="do" priority="2"><xsl:param name="it" /><xsl:value-of select="concat('trackCell(', $it, ', axis, at);')" /></xsl:template>
  <xsl:template match="map/object/actions/action/track[onto]" mode="do" priority="3"><xsl:param name="it" /><xsl:value-of select="concat('trackOnto(', $it, ', axis, at, ')" /><xsl:call-template name="onto-kinds" /><xsl:text>);</xsl:text></xsl:template>
  <xsl:template match="track" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('track(', $it, ', axis, at);')" /></xsl:template>

  <xsl:template match="track" mode="function-of">
    <xsl:if test="$maps//track[not(onto)] and ($hexes or $gapped)"><xsl:text>
// Into the cell whose middle is nearest to the pointer, while that is over </xsl:text><xsl:choose><xsl:when test="$gapped">it or not far off</xsl:when><xsl:otherwise>the map</xsl:otherwise></xsl:choose><xsl:text>.
function trackCell(thing, axis, at) {
  const { map, column, row } = thing;
  thing.pointer = { ...middleOf(map, column, row), ...thing.pointer, [axis]: at };
  const { x, y } = thing.pointer;
  const { length: rows, [0]: { length: columns } } = map.rows;
  if (x &lt; map.x || x &gt; map.x + </xsl:text><xsl:choose><xsl:when test="$hexes">(columns + (rows - 1) / 2)</xsl:when><xsl:otherwise>columns</xsl:otherwise></xsl:choose><xsl:text> * map.tileWidth) return;
  if (y &lt; map.y || y &gt; map.y + rows * map.tileHeight) return;
  let nearest = </xsl:text><xsl:choose><xsl:when test="$gapped">0.6 * Math.max(map.tileWidth, map.tileHeight)</xsl:when><xsl:otherwise>Infinity</xsl:otherwise></xsl:choose><xsl:text>;
  for (let down = 1; down &lt;= rows; ++down) {
    for (let across = 1; across &lt;= columns; ++across) {
</xsl:text><xsl:if test="$gapped">      if (!isCell(map, across, down)) continue;&#10;</xsl:if><xsl:text>      const middle = middleOf(map, across, down);
      const far = Math.hypot(middle.x - x, middle.y - y);
      if (far &gt;= nearest) continue;
      nearest = far;
      putInCell(thing, map, across, down);
    }
  }
}
</xsl:text></xsl:if>
    <xsl:if test="$maps//track/onto"><xsl:text>
// Into the cell of the thing of these kinds that is nearest to the pointer, while that
// is over the map.
function trackOnto(thing, axis, at, onto) {
  const middle = ({ x, y, width, height }) =&gt; ({ x: x + width / 2, y: y + height / 2 });
  thing.pointer = { ...middle(thing), ...thing.pointer, [axis]: at };
  const { x, y } = thing.pointer;
  const { map } = thing;
  if (x &lt; map.x || x &gt; map.x + map.rows[0].length * map.tileWidth) return;
  if (y &lt; map.y || y &gt; map.y + map.rows.length * map.tileHeight) return;
  const howFar = to =&gt; Math.hypot(middle(to).x - x, middle(to).y - y);
  const [nearest] = </xsl:text><xsl:apply-templates select="$onto-maps" mode="called" /><xsl:text>.things.flat()
    .filter(to =&gt; onto.includes(to.kind))
    .sort((one, two) =&gt; howFar(one) - howFar(two));
  if (nearest) putInCell(thing, map, nearest.column, nearest.row);
}
</xsl:text></xsl:if>
    <xsl:if test="$maps//track[not(onto)] and not($hexes or $gapped)"><xsl:text>
// Into the column or the row that is at so many pixels across or down.
function trackCell(thing, axis, at) {
  const { map, column, row } = thing;
  const [from, size, most] = axis === 'x' ? [map.x, map.tileWidth, map.rows[0].length] : [map.y, map.tileHeight, map.rows.length];
  const cell = Math.floor((at - from) / size) + 1;
  if (cell &lt; 1 || cell &gt; most) return;
  putInCell(thing, map, ...axis === 'x' ? [cell, row] : [column, cell]);
}
</xsl:text></xsl:if>
    <xsl:if test="//track[not(ancestor::map/cells or ancestor::actions//pick)]">
    <xsl:text>
// Its middle at so many pixels across or down, all of it kept in the window.
function track(thing, axis, at) {
  const [size, room] = axis === 'x' ? [thing.width, windowWidth] : [thing.height, windowHeight];
  thing[axis] = Math.max(0, Math.min(at - size / 2, room - size));
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
