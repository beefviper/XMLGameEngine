<?xml version="1.0" encoding="UTF-8"?>
<!-- live.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Numbers written update="live": worked out again each frame from what they read,
     when everything has moved and before the conditions. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="@update[. = 'once']" mode="knows" />
  <xsl:template match="position/*/@update | variables/variable/@update | object/heading/@update | group/heading/@update" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test=". = 'once'" />
      <xsl:when test=". != 'live'"><xsl:value-of select="." /></xsl:when>
      <xsl:when test="ancestor::map">of a map's</xsl:when>
      <xsl:when test="ancestor::group[columns or rows][not(@many)]">of things in rows</xsl:when>
      <xsl:when test="not(ancestor::state) and not(parent::variable/parent::variables/parent::game)">of one of every state</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:variable name="live" select="($kinds | $objects)[(position/* | variables/variable | heading)/@update = 'live']" />

  <!-- one of the game's is asked for where it is read: potodds() -->
  <xsl:variable name="live-numbers" select="/game/variables/variable[@update = 'live']" />
  <xsl:template name="live-number-names">
    <xsl:for-each select="$live-numbers"><xsl:text>&#9;&#9;float </xsl:text><xsl:call-template name="number-name" /><xsl:text>() const;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="live-number-functions">
    <xsl:for-each select="$live-numbers"><xsl:text>&#10;&#9;float Game::</xsl:text><xsl:call-template name="number-name" /><xsl:text>() const&#10;&#9;{&#10;&#9;&#9;return </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;&#9;}&#10;</xsl:text></xsl:for-each>
  </xsl:template>

  <!-- followPlaying(), a function each screen: beam.position.x = player.position.x + 18; -->
  <xsl:template name="follow-name">follow<xsl:if test="$screens"><xsl:apply-templates select="." mode="screen-title" /></xsl:if></xsl:template>
  <xsl:variable name="followings" select="$states[.//*[count(. | $live) = count($live)]]" />
  <xsl:template name="follow-names">
    <xsl:for-each select="$followings"><xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="follow-name" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="follow-functions">
    <xsl:for-each select="$followings">
      <xsl:text>&#10;&#9;// What goes by the numbers of others is where they say.&#10;&#9;void Game::</xsl:text><xsl:call-template name="follow-name" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select=".//*[count(. | $live) = count($live)]">
        <xsl:variable name="thing"><xsl:choose><xsl:when test="self::member"><xsl:apply-templates select="." mode="field" /></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="one" /></xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:variable name="numbers" select="(position/* | variables/variable | heading)[@update = 'live']" />
        <xsl:variable name="loop"><xsl:if test="self::group"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="called"><xsl:choose><xsl:when test="member[2]">each</xsl:when><xsl:otherwise><xsl:value-of select="$thing" /></xsl:otherwise></xsl:choose></xsl:with-param></xsl:apply-templates></xsl:if></xsl:variable>
        <xsl:value-of select="$loop" />
        <xsl:if test="$loop != ''">&#9;&#9;{&#10;</xsl:if>
        <xsl:if test="$loop != '' and member[2]"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $thing, ' = *each;&#10;')" /></xsl:if>
        <xsl:for-each select="$numbers">
          <xsl:if test="$loop != ''"><xsl:text>&#9;</xsl:text></xsl:if>
          <!-- some of the rows have their own way to it -->
          <xsl:variable name="its" select="." />
          <xsl:variable name="rows" select="self::variable/../../row[variables/variable/@name = current()/@name]" />
          <xsl:if test="$rows"><xsl:for-each select="../variable[@counts = 'rows']"><xsl:variable name="whole"><xsl:apply-templates select="." mode="is-count" /></xsl:variable><xsl:value-of select="concat('&#9;&#9;switch (', substring('static_cast&lt;int&gt;(', 1, 17 * ($whole = '')), $thing, '.')" /><xsl:call-template name="member-name" /><xsl:value-of select="substring(')', 1, number($whole = ''))" /></xsl:for-each><xsl:text>)&#10;&#9;&#9;&#9;{&#10;</xsl:text></xsl:if>
          <xsl:for-each select="$rows">
            <xsl:for-each select="@number | number"><xsl:value-of select="concat('&#9;&#9;&#9;case ', number(.), ': ')" /></xsl:for-each>
            <xsl:value-of select="concat($thing, '.')" /><xsl:for-each select="$its"><xsl:call-template name="member-name" /></xsl:for-each><xsl:text> = </xsl:text>
            <xsl:apply-templates select="variables/variable[@name = $its/@name]" mode="value"><xsl:with-param name="self" select="string($thing)" /></xsl:apply-templates><xsl:text>; break;&#10;</xsl:text>
          </xsl:for-each>
          <xsl:if test="$rows"><xsl:text>&#9;&#9;&#9;default: </xsl:text></xsl:if>
          <xsl:value-of select="concat(substring('&#9;&#9;', 1, 2 * not($rows)), $thing)" />
          <xsl:choose>
            <xsl:when test="self::variable">.<xsl:call-template name="member-name" /></xsl:when>
            <xsl:when test="self::heading">.heading</xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('.position.', name())" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text> = </xsl:text><xsl:choose>
            <xsl:when test="self::variable or self::heading"><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="string($thing)" /></xsl:apply-templates></xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="ancestor::*[self::object or self::group or self::member][1]" /></xsl:apply-templates></xsl:otherwise>
          </xsl:choose><xsl:text>;</xsl:text><xsl:if test="$rows"> break;&#10;&#9;&#9;&#9;}</xsl:if><xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:if test="$loop != ''">&#9;&#9;}&#10;</xsl:if>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
