<?xml version="1.0" encoding="UTF-8"?>
<!-- through.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <through />: a step into a taken cell is made all the same (takeStep, ../cells.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map//collision/through" mode="knows" />

  <xsl:template match="through" mode="do"><xsl:param name="it" /><xsl:value-of select="concat($it, '.passes = true;')" /></xsl:template>
</xsl:stylesheet>
