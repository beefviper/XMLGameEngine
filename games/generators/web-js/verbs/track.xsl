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
  <xsl:template match="track" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('track(', $it, ', axis, at);')" /></xsl:template>

  <xsl:template match="track" mode="function-of">
    <xsl:if test="$maps//track"><xsl:text>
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
