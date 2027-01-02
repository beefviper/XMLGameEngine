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

  <xsl:template match="object/poses | group/poses | poses/*/@sprite" mode="knows" />
  <!-- on the ground and off it, of what lands; what never does walks as it goes sideways -->
  <xsl:template match="poses/walking[not(../skidding or ../rising or ../falling or ../thrusting)]" mode="knows" priority="0.6" />
  <xsl:template match="poses/walking | poses/skidding | poses/rising | poses/falling" mode="knows"><xsl:if test="not(../..//land and ../../acceleration/y) or ../thrusting">of what never lands</xsl:if></xsl:template>
  <xsl:template match="poses/standing | poses/thrusting" mode="knows" />
  <xsl:template match="poses/*[not(@sprite = ../../sprite/@name)]" mode="knows" priority="1">of a look it has not</xsl:template>
  <xsl:template match="object/poses" mode="knows" priority="1">
    <xsl:if test="thrusting and not(../actions/action/thrust)">for a thrust it has not</xsl:if>
  </xsl:template>

  <xsl:template name="pose-names">
    <xsl:for-each select="$posed"><xsl:text>&#9;&#9;void pose</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:if test="self::group"><xsl:apply-templates select="." mode="type" />&amp; <xsl:apply-templates select="." mode="one" /></xsl:if><xsl:text>);&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="pose-functions">
    <xsl:for-each select="$posed">
      <xsl:variable name="it"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;&#9;// How it looks as it moves now.&#10;&#9;void Game::pose</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:if test="self::group"><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $it)" /></xsl:if><xsl:text>)&#10;&#9;{&#10;</xsl:text>
      <xsl:if test="(. | member)[count(. | $dying) = count($dying)]"><xsl:value-of select="concat('&#9;&#9;if (!', $it, '.visible) { return; }&#10;')" /></xsl:if>
      <xsl:if test="sprite[not(@name = ../poses/*/@sprite)]">
        <xsl:text>&#9;&#9;if (</xsl:text>
        <xsl:for-each select="sprite[@name = ../poses/*/@sprite]">
          <xsl:variable name="sprite" select="@name" />
          <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if><xsl:value-of select="concat($it, '.look != ')" /><xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
        </xsl:for-each>
        <xsl:text>) { return; }&#10;</xsl:text>
      </xsl:if>
      <xsl:variable name="lands" select="boolean(poses/*[self::walking or self::skidding or self::rising or self::falling]) and boolean(.//land and acceleration/y)" />
      <xsl:choose><xsl:when test="$lands">&#9;&#9;auto look = </xsl:when><xsl:otherwise>&#9;&#9;const auto look = </xsl:otherwise></xsl:choose>
      <xsl:if test="poses/thrusting">
        <xsl:for-each select="actions/action[thrust]"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat($it, '.')" /><xsl:call-template name="member-name" /></xsl:for-each>
        <xsl:text> ? </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="poses/thrusting/@sprite" /></xsl:call-template><xsl:text> : </xsl:text>
      </xsl:if>
      <xsl:if test="poses/walking and not($lands)">
        <xsl:value-of select="concat($it, '.velocity.x != 0 ? ')" /><xsl:call-template name="look"><xsl:with-param name="sprite" select="poses/walking/@sprite" /></xsl:call-template><xsl:text> : </xsl:text>
      </xsl:if>
      <xsl:call-template name="look"><xsl:with-param name="sprite" select="poses/standing/@sprite" /></xsl:call-template>
      <xsl:if test="$lands">
        <xsl:variable name="fall" select="(poses/falling | poses/standing[not(../falling)])/@sprite" />
        <xsl:variable name="rise" select="(poses/rising/@sprite | $fall[not(current()/poses/rising)])" />
        <xsl:variable name="walk" select="(poses/walking | poses/standing[not(../walking)])/@sprite" />
        <xsl:variable name="skid" select="poses/skidding[../../grip]/@sprite" />
        <xsl:value-of select="concat(';&#10;&#9;&#9;if (!', $it, '.grounded) { look = ')" />
        <xsl:if test="$rise != $fall"><xsl:value-of select="concat($it, '.velocity.y &lt; 0 ? ')" /><xsl:call-template name="look"><xsl:with-param name="sprite" select="$rise" /></xsl:call-template> : </xsl:if>
        <xsl:call-template name="look"><xsl:with-param name="sprite" select="$fall" /></xsl:call-template>
        <xsl:value-of select="concat('; }&#10;&#9;&#9;else if (', $it, '.velocity.x != 0) { look = ')" />
        <xsl:if test="$skid"><xsl:value-of select="concat($it, '.velocity.x * ', $it, '.across > 0 ? ')" /></xsl:if>
        <xsl:call-template name="look"><xsl:with-param name="sprite" select="$walk" /></xsl:call-template>
        <xsl:if test="$skid"><xsl:text> : </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$skid" /></xsl:call-template></xsl:if>
        <xsl:text>; }&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="not($lands)">;&#10;</xsl:if><xsl:text>&#9;&#9;if (</xsl:text><xsl:value-of select="$it" /><xsl:text>.look != look) { become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text><xsl:if test="self::group"><xsl:value-of select="concat($it, ', ')" /></xsl:if><xsl:text>look); }&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
