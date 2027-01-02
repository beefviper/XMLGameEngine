<?xml version="1.0" encoding="UTF-8"?>
<!-- set.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <inc>, <dec> and <set>: a number of a thing changed, one of its own (score) or
     where it is and how fast it goes (ball.velocity.x). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/inc | collision/dec | collision/set | action/inc | action/dec | action/set | input/inc | input/dec | input/set
      | condition/inc | condition/dec | condition/set | timer/inc | timer/dec | timer/set | then/inc | then/dec | then/set | inc/@variable | dec/@variable | set/@variable | full/inc | full/dec | full/set | checks/line/inc | checks/line/dec | checks/line/set | checks/connects/inc | checks/connects/dec | checks/connects/set | otherwise/inc | otherwise/dec | otherwise/set" mode="knows" />

  <!-- group="dice": of each of them -->
  <xsl:template match="set/@group" mode="knows">
    <xsl:variable name="its" select="$kinds/ancestor-or-self::group[@name = current()]" />
    <xsl:choose>
      <xsl:when test="not($its)">that is not there</xsl:when>
      <xsl:when test="not($its//variables/variable/@name = ../@variable or $its/ancestor::*/variables/variable/@name = ../@variable or contains(' x y velocity.x velocity.y ', concat(' ', ../@variable, ' ')))">of a number they do not have</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- who="self": the one the rule or the action is of. -->
  <xsl:template match="inc/@who | dec/@who | set/@who" mode="knows">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]" />
    <xsl:choose>
      <xsl:when test="(. = 'others' or . = 'self' and not(ancestor::objects)) and count(ancestor::condition[1] | $each-found) = count($each-found)"><xsl:variable name="found" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/ancestor::condition[1]/@class or ancestor-or-self::*/@name = current()/ancestor::condition[1]/@object]" /><xsl:if test="not(contains(' x y velocity.x velocity.y ', concat(' ', ../@variable, ' ')) or $found and not($found[not(ancestor-or-self::*/variables/variable/@name = current()/../@variable)]))">of a number they do not have</xsl:if></xsl:when>
      <xsl:when test=". = 'other' and ancestor::collision[not(@edge)]">
        <xsl:variable name="met" select="$movable[not(current()/ancestor::collision/@class) or ancestor-or-self::*[@class][1]/@class = current()/ancestor::collision/@class][not(current()/ancestor::collision/@object) or ancestor-or-self::*/@name = current()/ancestor::collision/@object]" />
        <xsl:if test="not(contains(' x y velocity.x velocity.y ', concat(' ', ../@variable, ' '))) and $met[not(ancestor-or-self::*/variables/variable/@name = current()/../@variable)]">of a number not all it touches have</xsl:if>
      </xsl:when>
      <xsl:when test=". != 'self'"><xsl:value-of select="." /></xsl:when>
      <xsl:when test="not(ancestor::collision or ancestor::action or ancestor::timer[ancestor::objects])">of itself, outside its own rules</xsl:when>
      <xsl:when test="../@variable = 'worth' and count($its | $thrown) = count($thrown)" />
      <xsl:when test="not($its/descendant-or-self::*/variables/variable[@name = current()/../@variable]) and not(contains(' x y velocity.x velocity.y ', concat(' ', ../@variable, ' '))) and not(../@variable = 'heading' and $its/descendant-or-self::*/heading) and not(../@variable = 'opacity' and $its/descendant-or-self::*/opacity) and not(../@variable = 'stream' and $its/descendant-or-self::*/stream) and not(../@variable = 'light' and $its/descendant-or-self::*/light)">of a number it does not have</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="inc | dec | set" mode="do">
    <xsl:param name="it" />
    <xsl:if test="@group">
      <xsl:text>for (const each of </xsl:text>
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::group/@name = current()/@group]" /></xsl:call-template>
      <xsl:text>) </xsl:text>
    </xsl:if>
    <xsl:choose>
      <xsl:when test="@group">each.<xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:when>
      <xsl:when test="@who = 'others' or @who = 'other'">other.<xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:when>
      <xsl:when test="@who = 'self'"><xsl:value-of select="concat($it, '.')" /><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="live"><xsl:with-param name="text" select="@variable" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="self::inc"> += </xsl:when>
      <xsl:when test="self::dec"> -= </xsl:when>
      <xsl:otherwise> = </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="node()"><xsl:apply-templates select="." mode="value"><xsl:with-param name="wrap" select="count(.. | $adding | $while-down) = count($adding | $while-down)" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="self::inc | self::dec" mode="a-second" />
    <xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
