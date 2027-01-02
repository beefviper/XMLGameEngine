<?xml version="1.0" encoding="UTF-8"?>
<!-- color.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <color> and <background>: each color the game names is a constant of its name;
     white and black are SFML's own. magentaColor where something
     else is called magenta. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:include href="../../words/colors.xsl" />

  <!-- Each color the game names, once. -->
  <xsl:key name="color" match="color | background" use="normalize-space(.)" />
  <xsl:key name="color" match="object/field/*" use="normalize-space(.)" />
  <xsl:variable name="colored" select="//rectangle/color | //circle/color | //text | //style | $bitmaps | $outlines | //tie | $particles" />

  <xsl:template match="window/background | rectangle/color | circle/color | style/color | text/color | bitmap/color" mode="knows">
    <xsl:if test="not(contains($colors, concat(' ', normalize-space(.), '=')))">the color <xsl:value-of select="." /></xsl:if>
  </xsl:template>

  <xsl:template name="color-constants">
    <xsl:for-each select="(//color | //background | $fields/field/*)[generate-id() = generate-id(key('color', normalize-space(.))[1])]">
      <xsl:variable name="name" select="normalize-space(.)" />
      <xsl:if test="$name != 'white' and $name != 'black'">
        <xsl:text>&#9;constexpr sf::Color </xsl:text>
        <xsl:apply-templates select="." mode="color" />
        <xsl:text>(</xsl:text><xsl:call-template name="rgb"><xsl:with-param name="color" select="$name" /></xsl:call-template><xsl:text>);&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="color | background | object/field/*" mode="color">
    <xsl:choose>
      <xsl:when test="normalize-space(.) = 'white'">sf::Color::White</xsl:when>
      <xsl:when test="normalize-space(.) = 'black'">sf::Color::Black</xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="number-name">
          <xsl:with-param name="name">
            <xsl:value-of select="normalize-space(.)" />
            <xsl:if test="($objects | $kinds)/@name = normalize-space(.) or /game/variables/variable/@name = normalize-space(.)">Color</xsl:if>
          </xsl:with-param>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
