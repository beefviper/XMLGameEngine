<?xml version="1.0" encoding="UTF-8"?>
<!-- values.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A value as C++ (../words/values.xsl writes the sums): its numbers, names
     and functions. A function of degrees or signs is a verb of verbs.h, written
     there when the game uses it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:include href="../words/values.xsl" />

  <!-- 45, 0.5f; 800.0f where whole numbers alone would be divided or be
       chosen between as whole ones -->
  <xsl:template match="*" mode="number">
    <xsl:variable name="number" select="normalize-space(.)" />
    <xsl:value-of select="$number" />
    <xsl:choose>
      <xsl:when test="contains($number, '.')">f</xsl:when>
      <xsl:when test="ancestor-or-self::move or ancestor-or-self::value[parent::divide][not(preceding-sibling::value)]">.0f</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- margin, or ball.speed: an object's (or member's) own variable -->
  <xsl:template match="*" mode="name">
    <xsl:variable name="name" select="normalize-space(.)" />
    <xsl:choose>
      <xsl:when test="/game/variables/variable/@name = $name">
        <xsl:call-template name="number-name"><xsl:with-param name="name" select="$name" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="owner" select="$objects[@name = substring-before($name, '.')]" />
        <xsl:variable name="variable" select="($owner | $owner/parent::group)/variables/variable[@name = substring-after($name, '.')]" />
        <xsl:if test="not($variable)">
          <xsl:message terminate="yes">windows-cpp cannot write the number <xsl:value-of select="$name" /> yet</xsl:message>
        </xsl:if>
        <xsl:apply-templates select="$owner" mode="field" />
        <xsl:text>.</xsl:text>
        <xsl:for-each select="$variable"><xsl:call-template name="member-name" /></xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="window-width">windowWidth</xsl:template>
  <xsl:template name="window-height">windowHeight</xsl:template>

  <xsl:template match="random" mode="between">
    <xsl:param name="low" />
    <xsl:param name="high" />
    <xsl:value-of select="concat('between(', $low, ', ', $high, ')')" />
  </xsl:template>

  <xsl:template match="sign | sine | cosine" mode="knows" />
  <xsl:template match="sign | sine | cosine" mode="function">
    <xsl:param name="of" />
    <xsl:value-of select="concat(name(), '(', $of, ')')" />
  </xsl:template>
  <xsl:template match="sign" mode="verb">
// 1 above nothing, -1 below it.
inline float sign(float number) { return number > 0 ? 1.0f : number &lt; 0 ? -1.0f : 0.0f; }
</xsl:template>
  <xsl:template match="sine" mode="verb">
inline float sine(float degrees) { return std::sin(degrees * std::numbers::pi_v&lt;float&gt; / 180); }
</xsl:template>
  <xsl:template match="cosine" mode="verb">
inline float cosine(float degrees) { return std::cos(degrees * std::numbers::pi_v&lt;float&gt; / 180); }
</xsl:template>

  <!-- <centered />: its middle on the window's -->
  <xsl:template match="position/x/centered[not(node() | @*)] | position/y/centered[not(node() | @*)]" mode="knows" />
  <xsl:template match="centered" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:choose>
      <xsl:when test="parent::x">(windowWidth</xsl:when>
      <xsl:otherwise>(windowHeight</xsl:otherwise>
    </xsl:choose>
    <xsl:text> - </xsl:text>
    <xsl:apply-templates select="$self" mode="field" />
    <xsl:value-of select="concat('.size.', name(..), ') / 2')" />
  </xsl:template>
</xsl:stylesheet>
