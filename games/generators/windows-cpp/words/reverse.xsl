<?xml version="1.0" encoding="UTF-8"?>
<!-- reverse.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <reverse />: back the way it came. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="reverse[not(* or @*)]" mode="knows">
    <xsl:if test="ancestor::map or not(ancestor::object or ancestor::group)">of nothing that moves freely</xsl:if>
  </xsl:template>
  <xsl:template match="reverse" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat($thing, '.velocity = -', $thing, '.velocity;')" />
  </xsl:template>
</xsl:stylesheet>
