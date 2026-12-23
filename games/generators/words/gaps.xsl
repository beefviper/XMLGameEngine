<?xml version="1.0" encoding="UTF-8"?>
<!-- gaps.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What a target cannot write yet. Every target includes this file.

     Beside what it writes, a word's stylesheet says where it knows the word,
     with an empty template in mode "knows":

       <xsl:template match="collision[not(@edge)]/deflect" mode="knows" />

     Attributes are said the same way (collision/@edge). A template that
     gives text instead of nothing refuses that use of the word, the text
     being why. Whatever no template knows is a gap. The parts inside a gap are
     not listed again.

     A target calls "stop-at-gaps" on the game before it writes anything. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="xsi exsl">

  <xsl:template match="* | @*" mode="knows" priority="-10">unknown</xsl:template>
  <xsl:template match="game | game/@xsi:*" mode="knows" />

  <!-- Lists every gap once, with how often it is met, and stops. -->
  <xsl:template name="stop-at-gaps">
    <xsl:param name="target" />
    <xsl:param name="source" />
    <xsl:variable name="walked"><xsl:apply-templates select="/game" mode="walk" /></xsl:variable>
    <xsl:variable name="gaps" select="exsl:node-set($walked)/gap" />
    <xsl:if test="$gaps">
      <xsl:message terminate="yes">
        <xsl:value-of select="concat($target, ' cannot write these parts of ', $source, ' yet:')" />
        <xsl:for-each select="$gaps[not(. = preceding-sibling::gap)]">
          <xsl:variable name="times" select="count($gaps[. = current()])" />
          <xsl:value-of select="concat('&#10;  ', .)" />
          <xsl:if test="$times &gt; 1"><xsl:value-of select="concat(' (', $times, ' times)')" /></xsl:if>
        </xsl:for-each>
      </xsl:message>
    </xsl:if>
  </xsl:template>

  <xsl:template match="* | @*" mode="walk">
    <xsl:variable name="answer"><xsl:apply-templates select="." mode="knows" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$answer = ''"><xsl:apply-templates select="@* | *" mode="walk" /></xsl:when>
      <xsl:otherwise>
        <gap>
          <xsl:apply-templates select="." mode="place" />
          <xsl:if test="$answer != 'unknown'"><xsl:value-of select="concat(': ', normalize-space($answer))" /></xsl:if>
        </gap>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Where a part is: <wrap> in <collision>, or class= on <group>. -->
  <xsl:template match="*" mode="place">
    <xsl:value-of select="concat('&lt;', name(), '&gt;')" />
    <xsl:if test="parent::*"><xsl:value-of select="concat(' in &lt;', name(..), '&gt;')" /></xsl:if>
  </xsl:template>
  <xsl:template match="@*" mode="place">
    <xsl:value-of select="concat(name(), '= on &lt;', name(..), '&gt;')" />
  </xsl:template>
</xsl:stylesheet>
