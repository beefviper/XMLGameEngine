<?xml version="1.0" encoding="UTF-8"?>
<!-- rectangle.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <sprite> that is a <rectangle>: how big it is, and its color. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/sprite | group/sprite | sprite/rectangle | rectangle/width | rectangle/height" mode="knows" />

  <xsl:template match="sprite[rectangle]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:value-of select="concat($indent, $thing, '.size = { ')" />
    <xsl:apply-templates select="rectangle/width" mode="value" />
    <xsl:text>, </xsl:text>
    <xsl:apply-templates select="rectangle/height" mode="value" />
    <xsl:text> };&#10;</xsl:text>
    <xsl:if test="rectangle/color">
      <xsl:value-of select="concat($indent, $thing, '.color = ')" /><xsl:apply-templates select="rectangle/color" mode="color" /><xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="../sprite[bitmap or animation]"><xsl:value-of select="concat($indent, $thing, '.picture = nullptr;&#10;')" /></xsl:if>
    <xsl:if test="../sprite/text"><xsl:value-of select="concat($indent, $thing, '.text.clear();&#10;')" /></xsl:if>
    <xsl:if test="../sprite/animation"><xsl:value-of select="concat($indent, $thing, '.animation = nullptr;&#10;')" /></xsl:if>
    <xsl:if test="../sprite/circle"><xsl:value-of select="concat($indent, $thing, '.round = false;&#10;')" /></xsl:if>
    <!-- white, after another look's color -->
    <xsl:if test="not(rectangle/color) and ../sprite/*/color"><xsl:value-of select="concat($indent, $thing, '.color = sf::Color::White;&#10;')" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
