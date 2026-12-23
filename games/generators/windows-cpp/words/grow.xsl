<?xml version="1.0" encoding="UTF-8"?>
<!-- grow.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <grow />: one more follows it, from its next step on (cells.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/object[chain]/collisions/collision/grow | map/object[chain]/actions/action/grow" mode="knows" />

  <xsl:template match="grow" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat($thing, '.growing += 1;')" />
  </xsl:template>
</xsl:stylesheet>
