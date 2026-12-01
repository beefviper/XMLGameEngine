<?xml version="1.0" encoding="UTF-8"?>
<!-- enter.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 25, 2026 -->

<!-- <enter way /> in a scene's test: the next scene starts (a scene's ways
     each lead to the next, covers.xsl): startWave(waveAt + 1). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: by a way, in a scene's test -->
  <xsl:template match="scene/conditions/condition/enter[@way and not(node())]" mode="covers">
    <xsl:if test="not(ancestor::scene/ways/way[@name = current()/@way])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;enter way=', $quote, @way, $quote, '&gt; that its scene has not')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: by name, the next scene, in a scene's test -->
  <xsl:template match="scene/conditions/condition/enter[@scene and not(@way or node())]" mode="covers">
    <xsl:if test="string(@scene) != string(ancestor::scene/following-sibling::scene[1]/@name)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;enter scene&gt; of a scene other than the next'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="enter/@scene" mode="covers" />

  <xsl:template match="enter" mode="do">
    <xsl:variable name="word"><xsl:call-template name="scene-word" /></xsl:variable>
    <xsl:variable name="at"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, ' at')" /></xsl:call-template></xsl:variable>
    <xsl:text>start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$word" /></xsl:call-template>
    <xsl:value-of select="concat('(', $at, ' + 1);')" />
    <xsl:if test="$undoes">&#10;history.clear();</xsl:if>
  </xsl:template>
</xsl:stylesheet>
