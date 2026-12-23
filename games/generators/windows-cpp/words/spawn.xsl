<?xml version="1.0" encoding="UTF-8"?>
<!-- spawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <spawn object="food"><free /></spawn>: one more of a map's group, in a free
     cell of the map at random. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/spawn[free] | action/spawn[free] | timer/spawn[free] | condition/spawn[free] | input/spawn[free] | spawn/free[not(* | @*)]" mode="knows" />
  <xsl:template match="spawn/@object" mode="knows">
    <xsl:if test="not(. = $map-groups/@name)">that is no group of a map</xsl:if>
  </xsl:template>

  <!-- the groups more of which come -->
  <xsl:variable name="spawned" select="$map-groups[@name = //spawn/@object]" />

  <xsl:template match="spawn" mode="statement">
    <xsl:text>spawn</xsl:text><xsl:apply-templates select="$map-groups[@name = current()/@object]" mode="title" /><xsl:text>();</xsl:text>
  </xsl:template>
</xsl:stylesheet>
