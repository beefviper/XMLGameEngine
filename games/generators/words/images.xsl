<?xml version="1.0" encoding="UTF-8"?>
<!-- images.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- How big a picture from a file is, and a cell cut from a sheet of them, written
     out as the pictures written as text have it: <width>, <height>. A PNG says its
     own size near its start.

     Mode "sized" (prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    xmlns:files="urn:xge:files"
    exclude-result-prefixes="exsl files">

  <xsl:template match="objects//sprite/image[not(width) and substring(path, string-length(path) - 3) = '.png']" mode="sized">
    <xsl:copy><xsl:copy-of select="@* | node()" /><xsl:call-template name="png-size"><xsl:with-param name="path" select="path" /></xsl:call-template></xsl:copy>
  </xsl:template>

  <xsl:template match="objects//sprite/cell[@sheet and not(width)]" mode="sized">
    <xsl:variable name="sheet" select="/game/pictures/sheet[@name = current()/@sheet]" />
    <xsl:variable name="size"><xsl:apply-templates select="$sheet" mode="cell-size" /></xsl:variable>
    <xsl:variable name="scale" select="number(scale)" />
    <xsl:copy>
      <xsl:copy-of select="@* | node()" />
      <xsl:for-each select="exsl:node-set($size)/*">
        <xsl:copy>
          <xsl:choose>
            <xsl:when test="$scale &gt; 0"><xsl:value-of select=". * $scale" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="." /></xsl:otherwise>
          </xsl:choose>
        </xsl:copy>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <!-- as the sheet says, or its share of the whole picture -->
  <xsl:template match="sheet" mode="cell-size">
    <xsl:choose>
      <xsl:when test="cell"><xsl:copy-of select="cell/width | cell/height" /></xsl:when>
      <xsl:when test="columns and rows and substring(path, string-length(path) - 3) = '.png'">
        <xsl:variable name="whole"><xsl:call-template name="png-size"><xsl:with-param name="path" select="path" /></xsl:call-template></xsl:variable>
        <width><xsl:value-of select="(exsl:node-set($whole)/width - 2 * sum(margin) - (columns - 1) * sum(gap)) div columns" /></width>
        <height><xsl:value-of select="(exsl:node-set($whole)/height - 2 * sum(margin) - (rows - 1) * sum(gap)) div rows" /></height>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="png-size">
    <xsl:param name="path" />
    <xsl:variable name="start" select="substring(files:base64(normalize-space($path)), 1, 32)" />
    <width><xsl:call-template name="png-number"><xsl:with-param name="text" select="substring($start, 25, 4)" /><xsl:with-param name="second" select="false()" /></xsl:call-template></width>
    <height><xsl:call-template name="png-number"><xsl:with-param name="text" select="substring($start, 29, 4)" /><xsl:with-param name="second" select="true()" /></xsl:call-template></height>
  </xsl:template>
  <!-- of the three bytes four letters stand for, the first two or the last two -->
  <xsl:template name="png-number">
    <xsl:param name="text" />
    <xsl:param name="second" />
    <xsl:variable name="letters" select="'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'" />
    <xsl:variable name="one" select="string-length(substring-before($letters, substring($text, 1, 1)))" />
    <xsl:variable name="two" select="string-length(substring-before($letters, substring($text, 2, 1)))" />
    <xsl:variable name="three" select="string-length(substring-before($letters, substring($text, 3, 1)))" />
    <xsl:variable name="four" select="string-length(substring-before($letters, substring($text, 4, 1)))" />
    <xsl:variable name="all" select="((($one * 64 + $two) * 64) + $three) * 64 + $four" />
    <xsl:choose>
      <xsl:when test="$second"><xsl:value-of select="$all mod 65536" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="floor($all div 256)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
