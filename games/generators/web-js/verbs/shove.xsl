<?xml version="1.0" encoding="UTF-8"?>
<!-- shove.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <shove />: what a step was refused by is pushed one cell on, by a step of its
     own (takeStep, cells.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/*/collisions/collision[not(@edge)]/shove" mode="knows" />

  <xsl:template match="shove" mode="asked">shove(other, side)</xsl:template>

  <xsl:template match="shove" mode="function-of">
    <xsl:text>
// Pushes a thing a cell on, away from whoever stepped into it. Says whether it
// went.
function shove(thing, side) {
  return takeStep(thing, { left: 'left', right: 'right', top: 'up', bottom: 'down' }[side]);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
