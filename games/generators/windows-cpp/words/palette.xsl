<?xml version="1.0" encoding="UTF-8"?>
<!-- palette.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- <become style="kept" />: another style's colors on its picture, whichever look it has.
     A palette is a constant, and a thing wears one. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="palettes" select="/game/styles/style[@name = //become/@style]" />

  <xsl:template match="become/@style" mode="knows"><xsl:if test="not($palettes/@name = .)">of a style that is not there</xsl:if></xsl:template>
  <xsl:template match="become[@style][@object]" mode="knows" priority="2">in another's colors, of another thing</xsl:template>
  <xsl:template match="become[@style][@sprite]" mode="knows" priority="3">another look and its colors at once</xsl:template>
  <xsl:template match="become[@style][not(@object or @sprite)]" mode="knows" priority="2">
    <xsl:if test="ancestor::*[self::object or self::group][1]/descendant::sprite[bitmap][not(bitmap/@from)]">of a picture not in rows</xsl:if>
  </xsl:template>

  <!-- inline const Palette keptPalette{ { 'w', gold } }; -->
  <xsl:template name="palette-name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' palette')" /></xsl:call-template></xsl:template>
  <xsl:template name="palette-constants">
    <xsl:if test="$palettes">
      <xsl:text>&#10;&#9;// The colors a thing may wear: those letters of its picture in these.&#10;</xsl:text>
      <xsl:for-each select="$palettes">
        <xsl:text>&#9;inline const Palette </xsl:text><xsl:call-template name="palette-name" /><xsl:text>{ </xsl:text>
        <xsl:for-each select="color[@char]"><xsl:if test="position() &gt; 1">, </xsl:if>{ '<xsl:value-of select="@char" />', <xsl:apply-templates select="." mode="color" /><xsl:text> }</xsl:text></xsl:for-each>
        <xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>
  <xsl:template name="palette-field"><xsl:if test="$palettes">&#9;const Palette* wears = nullptr; // colors its picture is drawn in instead of its own&#10;</xsl:if></xsl:template>

  <!-- die.wears = &keptPalette; -->
  <xsl:template match="become[@style]" mode="statement" priority="2">
    <xsl:param name="thing" />
    <xsl:value-of select="concat($thing, '.wears = &amp;')" />
    <xsl:for-each select="$palettes[@name = current()/@style]"><xsl:call-template name="palette-name" /></xsl:for-each>
    <xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
