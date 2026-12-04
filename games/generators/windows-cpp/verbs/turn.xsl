<?xml version="1.0" encoding="UTF-8"?>
<!-- turn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 4, 2026 -->

<!-- <turn direction>degrees</turn> in an action: while its key is held,
     the heading turned that many degrees a second, clockwise up and
     counterclockwise down: tank1.heading += turnrate * elapsed. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: clockwise or counterclockwise, in an action of a thing that turns -->
  <xsl:template match="action/turn" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'direction'] or not(@direction = 'clockwise' or @direction = 'counterclockwise') or * or not(ancestor::*[self::object or self::group][1][heading or member/heading])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;turn&gt; other than clockwise or counterclockwise, of a thing that turns'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="turn" mode="held">
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:value-of select="$who" />
    <xsl:choose>
      <xsl:when test="@direction = 'clockwise'">.heading += </xsl:when>
      <xsl:otherwise>.heading -= </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template>
    <xsl:text> * elapsed;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
