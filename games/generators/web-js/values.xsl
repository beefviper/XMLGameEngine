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
    <xsl:call-template name="live"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="live">
    <xsl:param name="text" />
    <xsl:variable name="owner" select="$objects[@name = substring-before($text, '.')]" />
    <xsl:variable name="field" select="substring-after($text, '.')" />
    <xsl:variable name="own" select="$owner/variables/variable[@name = $field] or $owner/parent::group/variables/variable[@name = $field]
        or contains(' x y width height velocity.x velocity.y ', concat(' ', $field, ' '))" />
    <xsl:choose>
      <xsl:when test="/game/variables/variable[@name = $text]"><xsl:apply-templates select="/game/variables/variable[@name = $text]" mode="called" /></xsl:when>
      <!-- a record cannot name a record while it is being made -->
      <xsl:when test="$own and not(ancestor::variables)">
        <xsl:apply-templates select="$owner" mode="called" />
        <xsl:text>.</xsl:text>
        <xsl:call-template name="field-name"><xsl:with-param name="name" select="$field" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:message terminate="yes">web-js cannot write the name <xsl:value-of select="$text" /> in &lt;<xsl:value-of select="name()" />&gt; of <xsl:value-of select="$source" /> yet</xsl:message>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- <self>worth</self>: of the thing whose rule or action it is in -->
  <xsl:template match="collision/*//self | action/*//self" mode="knows">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]" />
    <xsl:if test="not($its/descendant-or-self::*/variables/variable[@name = normalize-space(current())])">of a number it does not have</xsl:if>
  </xsl:template>
  <xsl:template match="self" mode="operation">
    <xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="one" />
    <xsl:text>.</xsl:text>
    <xsl:call-template name="field-name"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template>
  </xsl:template>

  <xsl:template match="sign | sine | cosine" mode="knows" />
  <xsl:template match="sign" mode="function"><xsl:param name="of" /><xsl:value-of select="concat('Math.sign(', $of, ')')" /></xsl:template>
  <xsl:template match="sine | cosine" mode="function"><xsl:param name="of" /><xsl:value-of select="concat(name(), '(', $of, ')')" /></xsl:template>

  <xsl:template match="random" mode="between">
    <xsl:param name="low" />
    <xsl:param name="high" />
    <xsl:value-of select="concat('between(', $low, ', ', $high, ')')" />
  </xsl:template>

  <!-- Whatever draws a number at random. -->
  <xsl:variable name="chances" select="//random | //spawn/free" />

  <!-- The page's own small functions these need. -->
  <xsl:template name="value-functions">
    <xsl:if test="$chances">
      <xsl:if test="$demo"><xsl:call-template name="seeded" /></xsl:if>
      <xsl:text>&#10;// A number drawn at random between two.&#10;</xsl:text>
      <xsl:choose>
        <xsl:when test="$demo">
          <xsl:text>let random = Math.random;

function between(low, high) {
  return low + random() * (high - low);
}
</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>function between(low, high) {
  return low + Math.random() * (high - low);
}
</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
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
