<?xml version="1.0" encoding="UTF-8"?>
<!-- hop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <hop>: a step into the next cell of its map, at once (takeStep, cells.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/object/actions/action/hop[not(node())]" mode="knows" />
  <xsl:template match="hop/@direction" mode="knows">
    <xsl:if test="contains(., '-')">to a cell that is slanting</xsl:if>
  </xsl:template>

  <xsl:template match="hop" mode="asked"><xsl:param name="it" /><xsl:value-of select="concat('takeStep(', $it, &quot;, '&quot;, @direction, &quot;')&quot;)" /></xsl:template>
</xsl:stylesheet>
