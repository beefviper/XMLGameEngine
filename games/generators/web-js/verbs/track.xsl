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

  <xsl:template match="track" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('track(', $it, ', axis, at);')" /></xsl:template>

  <xsl:template match="track" mode="function-of">
    <xsl:text>
// Its middle at so many pixels across or down, all of it kept in the window.
function track(thing, axis, at) {
  const [size, room] = axis === 'x' ? [thing.width, windowWidth] : [thing.height, windowHeight];
  thing[axis] = Math.max(0, Math.min(at - size / 2, room - size));
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
