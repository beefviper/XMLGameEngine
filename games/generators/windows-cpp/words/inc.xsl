<?xml version="1.0" encoding="UTF-8"?>
<!-- inc.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <inc variable="..." />, <dec> and <set>: a number of an object changed. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="inc | dec | set" mode="knows">
    <xsl:choose>
      <xsl:when test="@who and count(.. | $players-picked) = count($players-picked) and @variable = $players/variables/variable/@name" />
      <xsl:when test="@who and count(.. | $picking) = count($picking) and contains(' x y velocity.x velocity.y ', concat(' ', @variable, ' '))" />
      <xsl:when test="@who = 'other' and ancestor::collision[not(@edge)]">
        <xsl:variable name="met"><xsl:apply-templates select="." mode="the-other" /></xsl:variable>
        <xsl:if test="$met = ''">of whichever it met</xsl:if>
      </xsl:when>
      <xsl:when test="@who and @who != 'self'">of <xsl:value-of select="@who" /></xsl:when>
      <xsl:when test="@who and contains(' x y velocity.x velocity.y heading opacity light stream ', concat(' ', @variable, ' '))" />
      <xsl:when test="@group and not($kinds[not(ancestor::map)][@name = current()/@group][(. | parent::group)/variables/variable/@name = current()/@variable or contains(' x y velocity.x velocity.y ', concat(' ', current()/@variable, ' '))])">of each of a group</xsl:when>
      <xsl:when test="@group" />
      <xsl:when test="$objects[starts-with(current()/@variable, concat(@name, '.'))]" />
      <xsl:when test="$players[starts-with(current()/@variable, concat(@name, '.current.'))]/variables/variable/@name = substring-after(@variable, '.current.')" />
      <xsl:when test="(ancestor::collision or ancestor::action or @who = 'self' and ancestor::timer) and ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable/@name = @variable" />
      <xsl:otherwise>of <xsl:value-of select="@variable" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="inc/@variable | dec/@variable | set/@variable" mode="knows" />
  <xsl:template match="inc/@who | dec/@who | set/@who | set/@group" mode="knows" />

  <!-- the only one a rule can be about -->
  <xsl:template match="found//*" mode="the-other" priority="1">other</xsl:template>
  <xsl:template match="*" mode="the-other">
    <xsl:variable name="rule" select="ancestor::collision[last()]" />
    <xsl:variable name="met" select="($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object][count(. | $rule/../..) = 2]" />
    <xsl:variable name="any" select="($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object or member/@name = $rule/@object]" />
    <xsl:variable name="types"><xsl:for-each select="$any"><xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable><xsl:variable name="first"><xsl:apply-templates select="$any[1]" mode="type" /></xsl:variable><xsl:if test="$type != $first">x</xsl:if></xsl:for-each></xsl:variable>
    <xsl:choose>
      <xsl:when test="$met/self::object and not($met[2])"><xsl:apply-templates select="$met" mode="field" /></xsl:when>
      <!-- the one it met, handed to the rule -->
      <xsl:when test="$any and $types = ''">other</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- for (Player* player : { &amp;cpu, &amp;player1 }) { player->points = 0; } -->
  <xsl:template match="set[@group]" mode="statement" priority="1">
    <xsl:variable name="group" select="$kinds[@name = current()/@group]" />
    <xsl:variable name="loop"><xsl:apply-templates select="$group" mode="loop" /></xsl:variable>
    <xsl:variable name="it"><xsl:apply-templates select="$group" mode="it" /></xsl:variable>
    <xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { ')" />
    <xsl:choose>
      <xsl:when test="starts-with($it, '*')"><xsl:value-of select="concat(substring($it, 2), '->')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($it, '.')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="part"><xsl:apply-templates select="$group" mode="part"><xsl:with-param name="part" select="@variable" /></xsl:apply-templates></xsl:variable>
    <xsl:value-of select="concat(substring($part, 2), ' = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>; }</xsl:text>
  </xsl:template>
  <xsl:template match="inc | dec | set" mode="statement">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="contains(@variable, '.') and not(@who)"><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:when>
      <xsl:otherwise>
        <xsl:choose><xsl:when test="@who = 'other'"><xsl:apply-templates select="." mode="the-other" /></xsl:when><xsl:when test="@who = 'others'">other</xsl:when><xsl:otherwise><xsl:value-of select="$thing" /></xsl:otherwise></xsl:choose>
        <xsl:call-template name="whose-part"><xsl:with-param name="part" select="@variable" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="self::inc"> += </xsl:when>
      <xsl:when test="self::dec"> -= </xsl:when>
      <xsl:otherwise> = </xsl:otherwise>
    </xsl:choose>
    <!-- so much a second, of what a key held does -->
    <xsl:variable name="a-second" select="(self::inc or self::dec) and ancestor::action[count(. | $going-on) = count($going-on)]" />
    <xsl:choose>
      <xsl:when test="$a-second and (* or normalize-space(.) != '')"><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /><xsl:with-param name="wrap" select="3" /></xsl:apply-templates> * elapsed</xsl:when>
      <xsl:when test="$a-second">elapsed</xsl:when>
      <xsl:when test="* or normalize-space(.) != ''"><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
    <xsl:text>;</xsl:text>
    <xsl:if test="@variable = $board-marks/@variable"> changed = true;</xsl:if>
  </xsl:template>
</xsl:stylesheet>
