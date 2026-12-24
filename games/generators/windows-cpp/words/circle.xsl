<?xml version="1.0" encoding="UTF-8"?>
<!-- circle.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <sprite> that is a <circle>: a round thing as wide and as high as two of its
     <radius>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="sprite/circle | circle/radius | circle[radius]/width | circle[radius]/height" mode="knows" />
  <!-- A round thing touches as one, but what is touched where it is drawn by its pixels. -->
  <xsl:variable name="rounds" select="//sprite/circle" />
  <xsl:variable name="by-shape" select="($kinds[not(parent::map)] | $mixed)[(. | ancestor::group)/collisions][not($pixels and (. | ancestor::group)/collisions/type)]" />
  <xsl:variable name="round" select="$touch-rules and (not($pixels) or $by-shape[2]) and $by-shape[sprite/circle or member/sprite/circle]" />

  <xsl:template match="sprite[circle]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:variable name="across"><xsl:text>2 * </xsl:text><xsl:apply-templates select="circle/radius" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:variable>
    <xsl:value-of select="concat($indent, $thing, '.size = { ', $across, ', ', $across, ' };&#10;', $indent, $thing, '.round = true;&#10;')" />
    <xsl:if test="../sprite[bitmap or animation]"><xsl:value-of select="concat($indent, $thing, '.picture = nullptr;&#10;')" /></xsl:if>
    <xsl:if test="../sprite/text"><xsl:value-of select="concat($indent, $thing, '.text.clear();&#10;')" /></xsl:if>
    <xsl:if test="../sprite/animation"><xsl:value-of select="concat($indent, $thing, '.animation = nullptr;&#10;')" /></xsl:if>
    <xsl:if test="circle/color">
      <xsl:value-of select="concat($indent, $thing, '.color = ')" /><xsl:apply-templates select="circle/color" mode="color" /><xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <!-- white, after another look's color -->
    <xsl:if test="not(circle/color) and ../sprite/*/color"><xsl:value-of select="concat($indent, $thing, '.color = sf::Color::White;&#10;')" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
