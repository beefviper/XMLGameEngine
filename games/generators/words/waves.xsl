<?xml version="1.0" encoding="UTF-8"?>
<!-- waves.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- The waves of the game's own (<wave name="" method="">) that a note takes, and
     a drawn one's picture as numbers. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="made" select="/game/sounds/wave[@name = ../sound/descendant-or-self::*/@wave]" />

  <xsl:template match="sounds/wave | wave/@name | wave/@method | wave/by | wave/depth | wave/fade | wave/row | wave/bits | wave/tap | wave/ring" mode="knows" />

  <!-- 1, 0.3333, -1: how far out a drawn wave is at each column, 1 at the top row
       and -1 at the bottom -->
  <xsl:template match="wave" mode="heights">
    <xsl:param name="column" select="1" />
    <xsl:if test="$column &lt;= string-length(normalize-space(row[1]))">
      <xsl:if test="$column &gt; 1">, </xsl:if>
      <xsl:for-each select="row[substring(normalize-space(.), $column, 1) = '*']">
        <xsl:value-of select="round(10000 - 20000 * count(preceding-sibling::row) div (count(../row) - 1)) div 10000" />
      </xsl:for-each>
      <xsl:apply-templates select="." mode="heights"><xsl:with-param name="column" select="$column + 1" /></xsl:apply-templates>
    </xsl:if>
  </xsl:template>

  <!-- 1, 7 -->
  <xsl:template match="wave" mode="taps">
    <xsl:for-each select="tap"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="number(.)" /></xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
