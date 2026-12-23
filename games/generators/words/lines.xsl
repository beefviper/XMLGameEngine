<?xml version="1.0" encoding="UTF-8"?>
<!-- lines.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Pictures of <line>s, as the game is prepared (prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- What is drawn with lines is a picture like those in rows, <bitmap><line>...</line></bitmap>:
       as big as they reach, and with a heading, as the square they turn in. -->
  <xsl:template match="objects//drawing[@from] | pictures/drawing[line]" mode="animated">
    <bitmap><xsl:copy-of select="@* | node()[not(self::line)]" /><xsl:apply-templates select="line" mode="lines-worked" /></bitmap>
  </xsl:template>
  <xsl:template match="objects//sprite[line]" mode="animated">
    <sprite><xsl:copy-of select="@*" /><bitmap><xsl:copy-of select="node()[not(self::line)]" /><xsl:apply-templates select="line" mode="lines-worked" /></bitmap></sprite>
  </xsl:template>
  <!-- where they go, worked out -->
  <xsl:template match="drawing/line | sprite/line" mode="lines-worked"><line><xsl:copy-of select="@*" /><xsl:for-each select="*">
    <xsl:choose>
      <xsl:when test="(x or y) and *[*]"><xsl:copy><xsl:for-each select="*"><xsl:copy><xsl:apply-templates select="." mode="worth" /></xsl:copy></xsl:for-each></xsl:copy></xsl:when>
      <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
    </xsl:choose>
  </xsl:for-each></line></xsl:template>
  <!-- what a number comes to, by the game's own -->
  <xsl:template match="*" mode="worth">
    <xsl:variable name="said" select="normalize-space(.)" />
    <xsl:choose>
      <xsl:when test="*[1]"><xsl:apply-templates select="*[1]" mode="worth" /></xsl:when>
      <xsl:when test="/game/variables/variable[@name = $said]"><xsl:apply-templates select="/game/variables/variable[@name = $said]" mode="worth" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$said" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="add | subtract | multiply | divide" mode="worth" name="worth-so-far">
    <xsl:param name="done" select="1" />
    <xsl:param name="so-far"><xsl:apply-templates select="value[1]" mode="worth" /></xsl:param>
    <xsl:variable name="next"><xsl:apply-templates select="value[$done + 1]" mode="worth" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$done &gt;= count(value)"><xsl:value-of select="$so-far" /></xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="worth-so-far">
          <xsl:with-param name="done" select="$done + 1" />
          <xsl:with-param name="so-far">
            <xsl:choose>
              <xsl:when test="self::add"><xsl:value-of select="$so-far + $next" /></xsl:when>
              <xsl:when test="self::subtract"><xsl:value-of select="$so-far - $next" /></xsl:when>
              <xsl:when test="self::multiply"><xsl:value-of select="$so-far * $next" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="$so-far div $next" /></xsl:otherwise>
            </xsl:choose>
          </xsl:with-param>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="bitmap[line or /game/pictures/bitmap[line]/@name = @from]" mode="size" priority="1">
    <xsl:variable name="lines" select="line | /game/pictures/bitmap[@name = current()/@from]/line" />
    <xsl:variable name="thick"><xsl:call-template name="thickest"><xsl:with-param name="lines" select="$lines" /></xsl:call-template></xsl:variable>
    <xsl:variable name="ends">
      <xsl:for-each select="$lines/from | $lines/to"><xsl:variable name="its" select="sum(../thickness) + not(../thickness)" /><end x="{x}" y="{y}" right="{round(x) + $its}" bottom="{round(y) + $its}" /></xsl:for-each>
    </xsl:variable>
    <xsl:variable name="end" select="exsl:node-set($ends)/end" />
    <xsl:choose>
      <xsl:when test="parent::sprite/../heading">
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
