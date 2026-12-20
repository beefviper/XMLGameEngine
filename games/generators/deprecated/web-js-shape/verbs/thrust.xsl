<?xml version="1.0" encoding="UTF-8"?>
<!-- thrust.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 4, 2026 -->

<!-- <thrust>amount</thrust> in an action: while its key is held, that many
     pixels a second added to the speed each second, the way the thing
     points: speedUp(tank1, drive * elapsed); burning a number of the
     thing's 60 a second, and nothing while it is gone. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: an amount, in an action of a thing that turns; burning a
       number of its own, 60 a second, and nothing while that is gone -->
  <xsl:template match="action/thrust" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'burn'] or (@burn and not(ancestor::object[1]/variables/variable[@name = current()/@burn])) or not(ancestor::*[self::object or self::group][1][heading or member/heading])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;thrust&gt; other than an amount along the heading of a thing that turns'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="thrust/@burn" mode="covers" />
  <xsl:template match="thrust" mode="held">
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:variable name="fuel"><xsl:call-template name="camel"><xsl:with-param name="name" select="@burn" /></xsl:call-template></xsl:variable>
    <xsl:if test="@burn"><xsl:value-of select="concat('if (', $who, '.', $fuel, ' &gt; 0) { ')" /></xsl:if>
    <xsl:value-of select="concat('speedUp(', $who, ', ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="3" /></xsl:call-template>
    <xsl:text> * elapsed);</xsl:text>
    <xsl:if test="@burn"><xsl:value-of select="concat(' ', $who, '.', $fuel, ' = Math.max(0, ', $who, '.', $fuel, ' - 60 * elapsed); }')" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
