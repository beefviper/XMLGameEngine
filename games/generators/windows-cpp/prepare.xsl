<?xml version="1.0" encoding="UTF-8"?>
<!-- prepare.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Run on the game before generate.xsl: what a thing takes from around it is
     written out where it is (../words/prepare.xsl). Then a group whose members
     are all alike, though they have names, is also only counted when no rule names
     one (many="8"); and what is counted is an array of so many, as rows of things
     are: it has <columns>8</columns>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:import href="../words/prepare.xsl" />

  <xsl:template match="/">
    <xsl:variable name="prepared"><xsl:apply-imports /></xsl:variable>
    <xsl:apply-templates select="exsl:node-set($prepared)/node()" mode="alike" />
  </xsl:template>

  <xsl:template match="@* | node()" mode="alike">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="alike" /></xsl:copy>
  </xsl:template>
  <xsl:key name="named" match="@object | @into | @from" use="." />
  <xsl:key name="named" match="@variable[contains(., '.')] | *[not(*)][contains(., '.')]" use="substring-before(normalize-space(.), '.')" />
  <xsl:template match="objects//group[member[2]][not(member/* or columns or rows)][not(key('named', member/@name))]" mode="alike">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="many"><xsl:value-of select="count(member)" /></xsl:attribute>
      <columns><xsl:value-of select="count(member)" /></columns>
      <xsl:apply-templates select="node()[not(self::member)]" mode="alike" />
    </xsl:copy>
  </xsl:template>
  <xsl:template match="objects//group[@many][not(columns)]" mode="alike">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <columns><xsl:value-of select="@many" /></columns>
      <xsl:apply-templates select="node()" mode="alike" />
    </xsl:copy>
  </xsl:template>
</xsl:stylesheet>
