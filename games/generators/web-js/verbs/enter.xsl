<?xml version="1.0" encoding="UTF-8"?>
<!-- enter.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <enter>: into another scene, by its name or by where a way of this one leads,
     and <reset way> or <reset scene>: the one played starts again (scenes.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- The scenes a verb can be run in: that whose condition it is in and those
       like it, or any. -->
  <!-- A scene started again and then entered: entering starts it. -->
  <xsl:template match="reset[@way = following-sibling::*[1]/self::enter/@way or @scene = following-sibling::*[1]/self::enter/@scene]" mode="knows" priority="6" />
  <xsl:template match="enter[@way = preceding-sibling::*[1]/self::reset/@way or @scene = preceding-sibling::*[1]/self::reset/@scene]" mode="knows" priority="6">
    <xsl:if test="@way and $scenes[not(ways/way/@name = current()/@way)]">by a way that a scene does not have</xsl:if>
  </xsl:template>
  <xsl:template match="conditions//condition/enter | input/enter | collision/enter | action/enter | timer/enter" mode="knows">
    <xsl:variable name="own" select="ancestor::scene/@name | ancestor::*/@only" />
    <xsl:variable name="from" select="$scenes[not($own) or @name = $own or conditions/@like = $own]" />
    <xsl:choose>
      <xsl:when test="$rooms and @way" />
      <xsl:when test="@way and $from[not(ways/way/@name = current()/@way)]">by a way that a scene does not have</xsl:when>
      <xsl:when test="not($rooms) and $from[not((. | following-sibling::scene)/@name = current()/@scene or (. | following-sibling::scene)/@name = ways/way[@name = current()/@way]/@scene)]">of a scene that may have been left before</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="enter/@way | enter/@scene | reset/@way | reset/@scene" mode="knows" />
  <xsl:template match="reset[@way or @scene][/game/states/state/scenes/@rooms]" mode="knows" priority="7">of a scene that is gone back to</xsl:template>
  <xsl:template match="input/reset[@way or @scene] | conditions//condition/reset[@way or @scene]" mode="knows">
    <xsl:variable name="own" select="ancestor::scene/@name" />
    <xsl:variable name="from" select="$scenes[not($own) or @name = $own or conditions/@like = $own]" />
    <xsl:if test="$from[not(@name = current()/@scene or @name = ways/way[@name = current()/@way]/@scene)]">of a scene that may not be the one played</xsl:if>
  </xsl:template>

  <xsl:template match="enter" mode="do">
    <xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="@way"><xsl:value-of select="concat('(', $scene-one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@way" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(&quot;('&quot;, @scene, &quot;'&quot;)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="reset[@way or @scene]" mode="do" priority="4"><xsl:call-template name="scene-does"><xsl:with-param name="does" select="'start'" /></xsl:call-template><xsl:text>();</xsl:text></xsl:template>
</xsl:stylesheet>
