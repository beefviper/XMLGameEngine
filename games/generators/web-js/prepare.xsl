<?xml version="1.0" encoding="UTF-8"?>
<!-- prepare.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Run on the game before generate.xsl: what a thing takes from around it is
     written out where it is (../words/prepare.xsl). Then members that say only
     where they are and how they go are a list of places, and the group so many of
     one kind:

       <group name="moths" many="6">
         <places><place><position> <velocity>... -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:import href="../words/prepare.xsl" />

  <xsl:template match="/">
    <xsl:variable name="plain"><xsl:apply-imports /></xsl:variable>
    <xsl:apply-templates select="exsl:node-set($plain)/node()" mode="placed" />
  </xsl:template>

  <xsl:template match="@* | node()" mode="placed">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="placed" /></xsl:copy>
  </xsl:template>
  <xsl:template match="objects//group[member[3]][sprite[not(text)]][timers or sprite[2] or sprite/animation][not(group or columns or rows or @copies or parent::map)]
      [not(member/@* or member/*[not(self::position or self::velocity)])]" mode="placed">
    <xsl:variable name="names" select="ancestor-or-self::group/@name" />
    <xsl:choose>
      <xsl:when test="//reveal[@object = $names] or ancestor-or-self::group/collisions//reset[not(@*)] or //text()[starts-with(normalize-space(.), concat(current()/@name, '.'))]
          or //@object[starts-with(., concat(current()/@name, '.'))] or //@variable[starts-with(., concat(current()/@name, '.'))]">
        <xsl:copy-of select="." />
      </xsl:when>
      <xsl:otherwise>
        <group many="{count(member)}">
          <xsl:copy-of select="@* | *[not(self::member)]" />
          <places><xsl:for-each select="member"><place><xsl:copy-of select="*" /></place></xsl:for-each></places>
        </group>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
