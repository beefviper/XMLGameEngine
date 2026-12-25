<?xml version="1.0" encoding="UTF-8"?>
<!-- taps.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A state's <computer> whose conditions <hold> keys that a person taps: such a key does
     what it does once, as the condition begins to be so. (Keys that stay down are in
     computer.xsl.) -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="tapping" select="$states[not(inputs//input[@on])]/computer/condition[hold]" />
  <xsl:key name="tapped" match="state/computer/condition/hold" use="concat(generate-id(ancestor::state), ' ', @button)" />
  <!-- the first of each key in each state -->
  <xsl:variable name="taps" select="$tapping/hold[generate-id() = generate-id(key('tapped', concat(generate-id(ancestor::state), ' ', @button))[1])]" />

  <xsl:template match="state/computer[condition/hold][not(../inputs//input[@on])]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(@seat)">of no seat</xsl:when>
      <xsl:when test="$holds">beside keys that stay down</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="state[not(inputs//input[@on])]/computer/condition/hold" mode="knows" priority="2"><xsl:if test="../*[self::condition or self::otherwise or self::first]">in a condition that has more to it</xsl:if></xsl:template>
  <xsl:template match="state/computer/condition/hold/@button" mode="knows" priority="2">
    <xsl:if test="not(ancestor::state/inputs//input[@button = current() or button = current()])">a key that does nothing there</xsl:if>
  </xsl:template>

  <xsl:template name="tap-names"><xsl:if test="$tapping">&#9;&#9;void computerTaps();&#10;</xsl:if></xsl:template>
  <xsl:template name="tap-fields"><xsl:if test="$tapping">&#9;&#9;std::set&lt;Key&gt; computerKeys; // those it has down&#10;</xsl:if></xsl:template>
  <xsl:template name="tap-functions">
    <xsl:if test="$tapping">
      <xsl:text>
	// The keys the computer taps for a player nobody is.
	void Game::computerTaps()
	{
		const auto taps = [this](Key key, bool wants)
		{
			if (!wants) { computerKeys.erase(key); }
			return wants &amp;&amp; computerKeys.insert(key).second;
		};
</xsl:text>
      <xsl:for-each select="$taps">
        <xsl:variable name="state" select="ancestor::state" />
        <xsl:variable name="key" select="@button" />
        <xsl:variable name="when" select="key('tapped', concat(generate-id($state), ' ', @button))" />
        <xsl:variable name="seat" select="ancestor::computer/@seat" />
        <xsl:text>&#9;&#9;if (taps(</xsl:text><xsl:call-template name="key"><xsl:with-param name="button" select="@button" /></xsl:call-template>
        <xsl:text>, screen() == </xsl:text><xsl:apply-templates select="$state" mode="screen" /><xsl:value-of select="concat(' &amp;&amp; people &lt; ', $seat, ' &amp;&amp; ')" />
        <xsl:if test="$when[2]">(</xsl:if>
        <xsl:for-each select="$when">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:variable name="test"><xsl:apply-templates select=".." mode="test" /></xsl:variable>
          <xsl:choose>
            <xsl:when test="$when[2] and contains($test, ' &amp;&amp; ')"><xsl:value-of select="concat('(', $test, ')')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="$test" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:if test="$when[2]">)</xsl:if><xsl:text>))&#10;&#9;&#9;{&#10;</xsl:text>
        <xsl:for-each select="($state/inputs/input | $state/inputs/seat[not($nobodys)][1]/input)[@button = $key or button = $key]/*[not(self::button)]"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
