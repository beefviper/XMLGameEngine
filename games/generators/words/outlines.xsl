<?xml version="1.0" encoding="UTF-8"?>
<!-- outlines.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- A wall that draws itself, <outline>, with all of the one it is from, and as big
     as a tile of its map: <width>, <height>. The change is the engine's: margin,
     radius and each shape one by one, the bands together.

     Mode "drawn" (prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="pictures/outline" mode="drawn" />
  <xsl:template match="objects//sprite/outline" mode="drawn">
    <xsl:variable name="own" select="." />
    <xsl:variable name="from" select="/game/pictures/outline[@name = current()/@from]" />
    <xsl:variable name="tile" select="ancestor::map[1]/tile" />
    <outline>
      <xsl:copy-of select="$from/@class | @class" />
      <xsl:if test="@from and not($from)"><xsl:copy-of select="@from" /></xsl:if>
      <xsl:copy-of select="margin | $from/margin[not($own/margin)] | radius | $from/radius[not($own/radius)]" />
      <xsl:copy-of select="band | gap | bitmap | ($from/band | $from/gap | $from/bitmap)[not($own/band or $own/gap or $own/bitmap)]" />
      <xsl:variable name="shapes" select="*[not(self::margin or self::radius or self::band or self::gap or self::bitmap)]" />
      <xsl:copy-of select="$shapes" />
      <xsl:for-each select="$from/*[not(self::margin or self::radius or self::band or self::gap or self::bitmap)]">
        <xsl:if test="not($shapes[name() = name(current())])"><xsl:copy-of select="." /></xsl:if>
      </xsl:for-each>
      <xsl:copy-of select="$tile/width | $tile/height" />
    </outline>
  </xsl:template>
</xsl:stylesheet>
