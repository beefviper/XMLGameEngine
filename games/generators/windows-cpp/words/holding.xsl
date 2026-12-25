<?xml version="1.0" encoding="UTF-8"?>
<!-- holding.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A state's <computer> whose conditions <hold> keys that do something for as long as they
     are down, or as they are let go: it does what they do, as a person holding them would.
     (Keys that lead a thing are in computer.xsl, those only tapped in taps.xsl.) -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="holding" select="$states[inputs//input[@on]]/computer[.//hold]" />

  <xsl:template match="state[inputs//input[@on]]/computer[.//hold]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="$holding[2]">in more than one state</xsl:when>
      <xsl:when test="not(../inputs/seat/@turns)">where no turns are taken</xsl:when>
      <xsl:when test=".//hold[not(@button = ancestor::state/inputs/seat/input[@on]/button)]">a key that is only tapped</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="holding-names"><xsl:if test="$holding">&#9;&#9;void computerHolds(<xsl:if test="$by-time">float elapsed</xsl:if>);&#10;</xsl:if></xsl:template>
  <xsl:template name="holding-fields"><xsl:if test="$holding">&#9;&#9;std::set&lt;Key&gt; computerKeys; // those it has down&#10;</xsl:if></xsl:template>

  <xsl:template match="state[inputs//input[@on]]/computer//hold" mode="statement" priority="1">
    <xsl:text>down.insert(</xsl:text><xsl:call-template name="key"><xsl:with-param name="button" select="@button" /></xsl:call-template><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template name="holding-functions">
    <xsl:for-each select="$holding">
      <xsl:text>
	// What the computer does for a player nobody is, by the keys a person would hold.
	void Game::computerHolds(</xsl:text><xsl:if test="$by-time">float elapsed</xsl:if><xsl:text>)
	{
		std::set&lt;Key&gt; down;
		if (screen() == </xsl:text><xsl:apply-templates select=".." mode="screen" /><xsl:text> &amp;&amp; seat() &gt; people)
		{
</xsl:text>
      <xsl:apply-templates select="condition" mode="think-rule"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
      <xsl:text>		}
</xsl:text>
      <xsl:variable name="keys" select=".//hold/@button" />
      <xsl:for-each select="../inputs/seat/input[@on][button = $keys]">
        <xsl:for-each select="button[. = $keys]">
          <xsl:variable name="key"><xsl:call-template name="key"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template></xsl:variable>
          <xsl:text>&#9;&#9;if (</xsl:text>
          <xsl:if test="../@on = 'release'"><xsl:value-of select="concat('computerKeys.contains(', $key, ') &amp;&amp; !')" /></xsl:if>
          <xsl:value-of select="concat('down.contains(', $key, '))&#10;&#9;&#9;{&#10;')" />
          <xsl:for-each select="../*[not(self::button)]"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
          <xsl:text>&#9;&#9;}&#10;</xsl:text>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text>		computerKeys = down;
	}
</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
