<?xml version="1.0" encoding="UTF-8"?>
<!-- reverse.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 25, 2026 -->

<!-- <reverse /> sends a thing back the way it came: imp.velocity = { x: -imp.velocity.x, y: -imp.velocity.y }. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, in a thing's timer or a scene's group's -->
  <xsl:template match="object/timers/timer/reverse[not(@* or node())] | scenes/scene/objects/group/timers/timer/reverse[not(@* or node())]" mode="covers" />

  <xsl:template match="reverse" mode="do">
    <xsl:param name="self" />
    <xsl:param name="who" select="''" />
    <xsl:variable name="thing">
      <xsl:choose>
        <!-- one of a list, in the loop over it -->
        <xsl:when test="$who != ''"><xsl:value-of select="$who" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:value-of select="concat($thing, '.velocity = { x: -', $thing, '.velocity.x, y: -', $thing, '.velocity.y };')" />
  </xsl:template>
</xsl:stylesheet>
