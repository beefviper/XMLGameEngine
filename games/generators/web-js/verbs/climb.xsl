<?xml version="1.0" encoding="UTF-8"?>
<!-- climb.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- <climb direction class>step</climb> in an action, while its key is
     held: how fast it climbs, down from up (ivy.climb -= climbstep;); the
     frame takes it up or down a ladder of that class (game.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: up or down, alone in an action of a thing that lands, by a class some thing has -->
  <xsl:template match="object/actions/action/climb[@direction = 'up' or @direction = 'down'][@class]" mode="covers">
    <xsl:if test="@*[not(local-name() = 'direction' or local-name() = 'class')] or ../*[not(self::climb)] or count(ancestor::object[1] | $footed) != count($footed)
        or not($things[@class = current()/@class] or $ladder-grids[@class = current()/@class]) or @class != $climbers/actions/action/climb/@class">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;climb&gt; other than alone, of a thing that lands, up or down a ladder of one class'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="node()" mode="covers" />
  </xsl:template>

  <xsl:template match="climb" mode="held">
    <xsl:param name="who" />
    <xsl:value-of select="concat($who, '.climb ', substring('-+', 1 + number(@direction = 'down'), 1), '= ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
    <xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
