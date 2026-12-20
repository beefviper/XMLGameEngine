<?xml version="1.0" encoding="UTF-8"?>
<!-- pop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 24, 2026 -->

<!-- <pop /> goes back to the screen beneath; <pop state> puts another in
     place of the one on top. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, anywhere -->
  <xsl:template match="pop[not(@* or node())]" mode="covers" />

  <!-- and in place of the screen on top, another -->
  <xsl:template match="pop[@state and not(node())]" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'state'] or not($states[@name = current()/@state])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;pop state&gt; other than of a state'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="pop/@state" mode="covers" />

  <xsl:template match="pop" mode="do">screens.pop();</xsl:template>
  <xsl:template match="pop[@state]" mode="do" priority="2">
    <xsl:text>screens[screens.length - 1] = </xsl:text>
    <xsl:call-template name="screen-name"><xsl:with-param name="state" select="@state" /></xsl:call-template>
    <xsl:text>;</xsl:text>
    <xsl:variable name="state" select="$states[@name = current()/@state]" />
    <xsl:if test="count($state | $timed-screens) = count($timed-screens)">
      <xsl:text>&#10;</xsl:text>
      <xsl:call-template name="screen-time"><xsl:with-param name="state" select="$state" /></xsl:call-template>
      <xsl:text> = 0;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
