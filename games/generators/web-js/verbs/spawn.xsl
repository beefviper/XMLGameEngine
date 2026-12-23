<?xml version="1.0" encoding="UTF-8"?>
<!-- spawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <spawn>: one more of a map's group, in a free cell of the map. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/spawn[free] | action/spawn[free] | timer/spawn[free] | condition/spawn[free] | input/spawn[free] | spawn/free[not(*)]" mode="knows" />
  <xsl:template match="spawn/@object" mode="knows">
    <xsl:if test="not(. = $maps/group/@name)">that is no group of a map</xsl:if>
  </xsl:template>

  <xsl:template match="spawn" mode="do">
    <xsl:variable name="group" select="$maps/group[@name = current()/@object]" />
    <xsl:text>spawn(</xsl:text><xsl:apply-templates select="$group" mode="maker-name" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="$group/.." mode="called" /><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="spawn" mode="function-of">
    <xsl:text>
// Makes one more, in a free cell of a map. A full map gets no more.
function spawn(make, map) {
  const cell = freeCell(map);
  if (cell) putInCell(make(), map, ...cell);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
