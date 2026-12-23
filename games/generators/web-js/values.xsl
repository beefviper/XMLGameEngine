<?xml version="1.0" encoding="UTF-8"?>
<!-- values.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What ../words/values.xsl leaves to the target: how JavaScript says a number,
     a name, a function and a <random>. An angle is in degrees, as in the file. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template name="window-width">windowWidth</xsl:template>
  <xsl:template name="window-height">windowHeight</xsl:template>

  <xsl:template match="*" mode="number"><xsl:value-of select="number(.)" /></xsl:template>

  <!-- margin, or ball.speed -->
  <xsl:template match="*" mode="name">
    <xsl:variable name="text" select="normalize-space(.)" />
    <xsl:variable name="owner" select="$objects[@name = substring-before($text, '.')]" />
    <xsl:variable name="own" select="$owner/variables/variable[@name = substring-after($text, '.')]" />
    <xsl:choose>
      <xsl:when test="/game/variables/variable[@name = $text]"><xsl:apply-templates select="/game/variables/variable[@name = $text]" mode="called" /></xsl:when>
      <!-- a record cannot name a record while it is being made -->
      <xsl:when test="$own and not(ancestor::variables)">
        <xsl:apply-templates select="$owner" mode="called" />
        <xsl:text>.</xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="$own/@name" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:message terminate="yes">web-js cannot write the name <xsl:value-of select="$text" /> in &lt;<xsl:value-of select="name()" />&gt; of <xsl:value-of select="$source" /> yet</xsl:message>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- In the engine a number divided by 0 is 0. -->
  <xsl:template match="divide[value[position() &gt; 1][* or not(number(.) &lt; 0 or number(.) &gt; 0)]]" mode="knows" priority="2">by something that may be 0</xsl:template>

  <xsl:template match="sign | sine | cosine" mode="knows" />
  <xsl:template match="sign" mode="function"><xsl:param name="of" /><xsl:value-of select="concat('Math.sign(', $of, ')')" /></xsl:template>
  <xsl:template match="sine | cosine" mode="function"><xsl:param name="of" /><xsl:value-of select="concat(name(), '(', $of, ')')" /></xsl:template>

  <xsl:template match="random" mode="between">
    <xsl:param name="low" />
    <xsl:param name="high" />
    <xsl:value-of select="concat('between(', $low, ', ', $high, ')')" />
  </xsl:template>

  <!-- The page's own small functions these need. -->
  <xsl:template name="value-functions">
    <xsl:if test="//random">
      <xsl:text>
// A number drawn at random between two.
function between(low, high) {
  return low + Math.random() * (high - low);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="//sine | //cosine | //deflect">
      <xsl:text>
// Of an angle in degrees.
function sine(degrees) {
  return Math.sin(degrees * Math.PI / 180);
}

function cosine(degrees) {
  return Math.cos(degrees * Math.PI / 180);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
