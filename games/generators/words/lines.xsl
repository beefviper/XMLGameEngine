<?xml version="1.0" encoding="UTF-8"?>
<!-- lines.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Pictures of <line>s and <polygon>s, as the game is prepared (prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- What is drawn with lines or polygons is a picture like those in rows, <bitmap><line>...</line></bitmap>:
       as big as they reach, and with a heading, as the square they turn in. -->
  <xsl:template match="objects//drawing[@from] | pictures/drawing" mode="animated">
    <bitmap><xsl:apply-templates select="@* | node()" mode="animated" /></bitmap>
  </xsl:template>
  <xsl:template match="objects//sprite[line or polygon]" mode="animated"><xsl:apply-templates select="." mode="a-look" /></xsl:template>
  <xsl:template match="sprite[line or polygon]" mode="a-look">
    <sprite><xsl:copy-of select="@*" /><bitmap><xsl:apply-templates select="node()" mode="animated" /></bitmap></sprite>
  </xsl:template>
  <xsl:template match="animation/frame[line or polygon]" mode="animated">
    <frame><xsl:copy-of select="@*" /><bitmap><xsl:copy-of select="line | polygon" /></bitmap><xsl:copy-of select="*[not(self::line or self::polygon)]" /></frame>
  </xsl:template>
  <xsl:template match="bitmap[polygon or /game/pictures/bitmap[polygon]/@name = @from]" mode="size" priority="1">
    <xsl:variable name="points" select="(. | /game/pictures/bitmap[@name = current()/@from])/polygon/point" />
    <width><xsl:for-each select="$points"><xsl:sort select="x" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="ceiling(x)" /></xsl:if></xsl:for-each></width>
    <height><xsl:for-each select="$points"><xsl:sort select="y" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="ceiling(y)" /></xsl:if></xsl:for-each></height>
  </xsl:template>
  <xsl:template match="bitmap[line or /game/pictures/bitmap[line]/@name = @from]" mode="size" priority="1">
    <xsl:variable name="lines" select="line | /game/pictures/bitmap[@name = current()/@from]/line" />
    <xsl:variable name="thick"><xsl:call-template name="thickest"><xsl:with-param name="lines" select="$lines" /></xsl:call-template></xsl:variable>
    <xsl:variable name="ends">
      <xsl:for-each select="$lines/from | $lines/to"><xsl:variable name="its" select="sum(../thickness) + not(../thickness)" /><end x="{x}" y="{y}" right="{round(x) + $its}" bottom="{round(y) + $its}" /></xsl:for-each>
    </xsl:variable>
    <xsl:variable name="end" select="exsl:node-set($ends)/end" />
    <xsl:choose>
      <xsl:when test="ancestor::sprite/../heading">
        <xsl:variable name="across"><xsl:call-template name="outermost"><xsl:with-param name="numbers" select="$end/@x" /></xsl:call-template></xsl:variable>
        <xsl:variable name="down"><xsl:call-template name="outermost"><xsl:with-param name="numbers" select="$end/@y" /></xsl:call-template></xsl:variable>
        <xsl:variable name="reaches"><xsl:for-each select="$end"><reach square="{(@x - $across) * (@x - $across) + (@y - $down) * (@y - $down)}" /></xsl:for-each></xsl:variable>
        <xsl:variable name="far"><xsl:for-each select="exsl:node-set($reaches)/reach"><xsl:sort select="@square" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="@square" /></xsl:if></xsl:for-each></xsl:variable>
        <xsl:variable name="reach"><xsl:call-template name="root-above"><xsl:with-param name="square" select="$far" /><xsl:with-param name="from" select="0" /></xsl:call-template></xsl:variable>
        <width><xsl:value-of select="2 * ($reach + $thick) + 1" /></width><height><xsl:value-of select="2 * ($reach + $thick) + 1" /></height>
      </xsl:when>
      <xsl:otherwise>
        <width><xsl:for-each select="$end"><xsl:sort select="@right" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="@right" /></xsl:if></xsl:for-each></width>
        <height><xsl:for-each select="$end"><xsl:sort select="@bottom" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="@bottom" /></xsl:if></xsl:for-each></height>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="thickest">
    <xsl:param name="lines" />
    <xsl:for-each select="$lines"><xsl:sort select="sum(thickness) + not(thickness)" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="sum(thickness) + not(thickness)" /></xsl:if></xsl:for-each>
  </xsl:template>
  <!-- a place along a line that is said with the game's numbers -->
  <xsl:template match="line/from/*[string(number(.)) = 'NaN'] | line/to/*[string(number(.)) = 'NaN'] | line/thickness[string(number(.)) = 'NaN']" mode="animated">
    <xsl:copy><xsl:apply-templates select="." mode="reckoned" /></xsl:copy>
  </xsl:template>
  <xsl:template match="*" mode="reckoned">
    <xsl:variable name="named" select="/game/variables/variable[@name = normalize-space(current())]" />
    <xsl:choose>
      <xsl:when test="*"><xsl:apply-templates select="*[1]" mode="reckoned" /></xsl:when>
      <xsl:when test="$named"><xsl:apply-templates select="$named" mode="reckoned" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="normalize-space(.)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="add | subtract | multiply | divide" mode="reckoned">
    <xsl:param name="so-far"><xsl:apply-templates select="value[1]" mode="reckoned" /></xsl:param>
    <xsl:param name="next" select="2" />
    <xsl:choose>
      <xsl:when test="value[$next]">
        <xsl:variable name="number"><xsl:apply-templates select="value[$next]" mode="reckoned" /></xsl:variable>
        <xsl:apply-templates select="." mode="reckoned">
          <xsl:with-param name="so-far">
            <xsl:choose>
              <xsl:when test="self::add"><xsl:value-of select="$so-far + $number" /></xsl:when>
              <xsl:when test="self::subtract"><xsl:value-of select="$so-far - $number" /></xsl:when>
              <xsl:when test="self::multiply"><xsl:value-of select="$so-far * $number" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="$so-far div $number" /></xsl:otherwise>
            </xsl:choose>
          </xsl:with-param>
          <xsl:with-param name="next" select="$next + 1" />
        </xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$so-far" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- halfway between the least and the most of them -->
  <xsl:template name="outermost">
    <xsl:param name="numbers" />
    <xsl:variable name="ends"><xsl:for-each select="$numbers"><xsl:sort select="." data-type="number" /><xsl:if test="position() = 1 or position() = last()"><end><xsl:value-of select="." /></end></xsl:if></xsl:for-each></xsl:variable>
    <xsl:value-of select="sum(exsl:node-set($ends)/end) div 2" />
  </xsl:template>
  <!-- the square is worked out of the lines, not of how big it is unturned -->
  <xsl:template match="objects//bitmap[line or @from = /game/pictures/bitmap[line]/@name]" mode="sized" priority="1">
    <bitmap><xsl:copy-of select="@* | *[not(self::width or self::height)]" /><xsl:apply-templates select="." mode="size" /></bitmap>
  </xsl:template>
</xsl:stylesheet>
