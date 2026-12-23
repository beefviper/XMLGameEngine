<?xml version="1.0" encoding="UTF-8"?>
<!-- despawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <despawn />: one of a map's group is out of the game at once, and off its list
     when the frame is over. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/group/collisions/collision/despawn[not(@*)]" mode="knows">
    <xsl:if test="ancestor::map/object/chain/@object = ancestor::group/@name">of what follows something</xsl:if>
  </xsl:template>

  <xsl:template match="despawn" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('despawn(', $thing, ');')" />
  </xsl:template>
</xsl:stylesheet>
