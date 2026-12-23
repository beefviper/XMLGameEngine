<?xml version="1.0" encoding="UTF-8"?>
<!-- poses.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <poses>: the look a thing takes for how it moves, once it has moved:
     poseShip(). Only while it has one of those looks. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="posed" select="$kinds[poses]" />

  <xsl:template match="object/poses | poses/*/@sprite" mode="knows" />
  <xsl:template match="poses/standing | poses/thrusting" mode="knows" />
  <xsl:template match="poses/*[not(@sprite = ../../sprite/@name)]" mode="knows" priority="1">of a look it has not</xsl:template>
  <xsl:template match="object/poses" mode="knows" priority="1">
    <xsl:if test="thrusting and not(../actions/action/thrust)">for a thrust it has not</xsl:if>
  </xsl:template>

  <xsl:template name="pose-names">
    <xsl:for-each select="$posed"><xsl:text>&#9;&#9;void pose</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="pose-functions">
    <xsl:for-each select="$posed">
      <xsl:variable name="it"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:text>&#10;&#9;// How it looks as it moves now.&#10;&#9;void Game::pose</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat('&#9;&#9;if (!', $it, '.visible) { return; }&#10;')" /></xsl:if>
      <xsl:if test="sprite[not(@name = ../poses/*/@sprite)]">
        <xsl:text>&#9;&#9;if (</xsl:text>
        <xsl:for-each select="sprite[@name = ../poses/*/@sprite]">
          <xsl:variable name="sprite" select="@name" />
          <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if><xsl:value-of select="concat($it, '.look != ')" /><xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
        </xsl:for-each>
        <xsl:text>) { return; }&#10;</xsl:text>
      </xsl:if>
      <xsl:text>&#9;&#9;const auto look = </xsl:text>
      <xsl:if test="poses/thrusting">
        <xsl:for-each select="actions/action[thrust]"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat($it, '.')" /><xsl:call-template name="member-name" /></xsl:for-each>
        <xsl:text> ? </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="poses/thrusting/@sprite" /></xsl:call-template><xsl:text> : </xsl:text>
      </xsl:if>
      <xsl:call-template name="look"><xsl:with-param name="sprite" select="poses/standing/@sprite" /></xsl:call-template>
      <xsl:text>;&#10;&#9;&#9;if (</xsl:text><xsl:value-of select="$it" /><xsl:text>.look != look) { become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(look); }&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
