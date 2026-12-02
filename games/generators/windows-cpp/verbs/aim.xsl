<?xml version="1.0" encoding="UTF-8"?>
<!-- aim.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 2, 2026 -->

<!-- <aim object /> turns a thing toward another: what it fires next goes
     straight at where that one is now (tower.aim, fire.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, in a thing's timer, at a thing that does not turn -->
  <xsl:template match="object/timers/timer/aim" mode="covers">
    <xsl:if test="@*[local-name() != 'object'] or node() or not($things[@name = current()/@object]) or ../../../heading">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;aim&gt; other than at a thing, by a thing that does not turn'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="aim/@object" mode="covers" />

  <xsl:template match="aim" mode="do">
    <xsl:param name="self" />
    <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:variable>
    <xsl:variable name="target"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = current()/@object]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('if (const auto way = wayTo(', $thing, ', ', $target, ')) { ', $thing, '.aim = *way; }')" />
  </xsl:template>
</xsl:stylesheet>
