<?xml version="1.0" encoding="UTF-8"?>
<!-- drawings.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- An <svg> is a picture like any other: <bitmap drawing="assets/images/sheet.svg">, with
     the part of the drawing it shows and the size it comes to. One in a <row> takes what
     it does not say from the group's.

     Mode "drawn" is done after the pieces are written out. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:template match="@* | node()" mode="drawn">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="drawn" /></xsl:copy>
  </xsl:template>

  <xsl:template match="svg" mode="drawn">
    <xsl:variable name="sprite" select="ancestor::row[1]/../sprite[string(@name) = string(current()/../@name)]" />
    <xsl:variable name="own" select="* | $sprite/svg/*[not(name() = name(current()/*))]" />
    <xsl:choose>
      <xsl:when test="$own[self::x] and $own[self::y] and $own[self::width] and $own[self::height]">
        <bitmap drawing="{normalize-space($own[self::path])}">
          <part><xsl:copy-of select="$own[self::x] | $own[self::y] | $own[self::width] | $own[self::height]" /></part>
          <xsl:copy-of select="$own[self::scale] | $own[self::hide] | $own[self::flip]" />
        </bitmap>
      </xsl:when>
      <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- so many whole pixels as the part is wide, and a last one for what is left over -->
  <xsl:template match="bitmap[@drawing]" mode="size" priority="2">
    <xsl:variable name="scale"><xsl:choose><xsl:when test="scale"><xsl:apply-templates select="scale" mode="worked-out" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="across"><xsl:apply-templates select="part/width" mode="worked-out" /></xsl:variable>
    <xsl:variable name="down"><xsl:apply-templates select="part/height" mode="worked-out" /></xsl:variable>
    <width><xsl:value-of select="ceiling($across * $scale - 0.001)" /></width>
    <height><xsl:value-of select="ceiling($down * $scale - 0.001)" /></height>
  </xsl:template>
</xsl:stylesheet>
