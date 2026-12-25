<?xml version="1.0" encoding="utf-8"?>
<!-- wrap.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- The page's long lines, broken where a person would break them: a list of
     records has each on a line of its own, a timer's steps too, and a list of
     names goes on over the next line. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="str">

  <xsl:variable name="line-room" select="120" />
  <!-- before each line, so that splitting keeps the empty ones -->
  <xsl:variable name="line-mark" select="'&#xE000;'" />

  <xsl:template name="wrapped">
    <xsl:param name="text" />
    <xsl:for-each select="str:split(str:replace($text, '&#10;', concat('&#10;', $line-mark)), '&#10;')">
      <xsl:if test="position() != 1"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:variable name="line" select="translate(., $line-mark, '')" />
      <xsl:choose>
        <xsl:when test="string-length($line) &gt; $line-room">
          <xsl:call-template name="broken-line">
            <xsl:with-param name="line" select="$line" />
            <xsl:with-param name="indent" select="substring-before($line, substring(normalize-space($line), 1, 1))" />
          </xsl:call-template>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="$line" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="broken-line">
    <xsl:param name="line" />
    <xsl:param name="indent" />
    <xsl:variable name="start" select="normalize-space(substring-before($line, '['))" />
    <xsl:variable name="end" select="substring($line, string-length($line) - 1)" />
    <xsl:variable name="steps" select="substring-before(substring-after($line, ') { '), ' } },')" />
    <xsl:choose>
      <!-- one list of records: frames, notes -->
      <xsl:when test="contains($line, '}, { ') and contains($line, '[{ ') and not(contains(substring-after($line, '[{ '), '[')) and contains($line, ' }]')">
        <xsl:variable name="after" select="substring-after($line, ' }]')" />
        <xsl:value-of select="concat(substring-before($line, '[{ '), '[')" />
        <xsl:for-each select="str:split(substring-before(substring-after($line, '[{ '), ' }]'), ' }, { ')">
          <xsl:value-of select="concat('&#10;', $indent, '  { ', ., ' },')" />
        </xsl:for-each>
        <xsl:value-of select="concat('&#10;', $indent, ']', $after)" />
      </xsl:when>
      <!-- a timer's steps -->
      <xsl:when test="contains($line, ' run(') and $steps != '' and substring-after($line, ' } },') = '' and not(contains($steps, '{'))">
        <xsl:value-of select="concat(substring-before($line, ') { '), ') {')" />
        <xsl:for-each select="str:split(concat($steps, ' '), '; ')">
          <xsl:value-of select="concat('&#10;', $indent, '  ', ., ';')" />
        </xsl:for-each>
        <xsl:value-of select="concat('&#10;', $indent, '} },')" />
      </xsl:when>
      <!-- a list of names -->
      <xsl:when test="($end = '],' or $end = '];') and (starts-with($start, 'const ') and substring($start, string-length($start) - 1) = ' =' or substring($start, string-length($start)) = ':' and not(contains($start, ' ')))">
        <xsl:value-of select="concat(substring-before($line, '['), '[&#10;')" />
        <xsl:call-template name="filled">
          <xsl:with-param name="items" select="str:split(substring(substring-after($line, '['), 1, string-length(substring-after($line, '[')) - 2), ', ')" />
          <xsl:with-param name="indent" select="concat($indent, '  ')" />
        </xsl:call-template>
        <xsl:value-of select="concat(',&#10;', $indent, $end)" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$line" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- As many names on a line as it has room for. -->
  <xsl:template name="filled">
    <xsl:param name="items" />
    <xsl:param name="indent" />
    <xsl:param name="at" select="1" />
    <xsl:param name="used" select="0" />
    <xsl:if test="$at &lt;= count($items)">
      <xsl:variable name="length" select="string-length($items[$at]) + 2" />
      <xsl:variable name="fresh" select="$used = 0 or $used + $length &gt; $line-room - 10" />
      <xsl:choose>
        <xsl:when test="$fresh"><xsl:if test="$at != 1">,&#10;</xsl:if><xsl:value-of select="$indent" /></xsl:when>
        <xsl:otherwise>, </xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="$items[$at]" />
      <xsl:call-template name="filled">
        <xsl:with-param name="items" select="$items" />
        <xsl:with-param name="indent" select="$indent" />
        <xsl:with-param name="at" select="$at + 1" />
        <xsl:with-param name="used" select="$length + $used * not($fresh)" />
      </xsl:call-template>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
