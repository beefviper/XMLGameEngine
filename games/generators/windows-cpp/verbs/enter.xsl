<?xml version="1.0" encoding="UTF-8"?>
<!-- enter.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 25, 2026 -->

<!-- <enter way /> in a scene's test or an action: the next scene starts
     (a scene's ways each lead to the next, the last's maybe round to the
     first, covers.xsl), anew: startWave(waveAt + 1), or
     startNight((nightAt + 1) % std::size(nights)). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: by a way, in a scene's test -->
  <xsl:template match="scene/conditions/condition/enter[@way and not(node())]" mode="covers">
    <xsl:if test="not(ancestor::scene/ways/way[@name = current()/@way])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;enter way=', $quote, @way, $quote, '&gt; that its scene has not')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: by a way every scene has, in an action, the scene it leads
       to put back as it started first when the ways go round -->
  <xsl:template match="object/actions/action/enter[@way and not(@scene or node())] | state/conditions//condition/enter[@way and not(@scene or node())]" mode="covers">
    <xsl:if test="$scenes[not(ways/way[@name = current()/@way])] or ($scenes-round and not(preceding-sibling::reset[@way = current()/@way]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;enter way=', $quote, @way, $quote, '&gt; in an action other than a way every scene has, put back first when they go round')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: by a way every scene has, in a thing's rule on a touch -->
  <xsl:template match="object/collisions/collision[not(@edge)]/enter[@way and not(@scene or node())]" mode="covers">
    <xsl:if test="$scenes[not(ways/way[@name = current()/@way])] or $scenes-round">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;enter way=', $quote, @way, $quote, '&gt; in a rule other than a way every scene has, not round')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: by name, the next scene, in a scene's test -->
  <xsl:template match="scene/conditions/condition/enter[@scene and not(@way or node())]" mode="covers">
    <xsl:if test="string(@scene) != string(ancestor::scene/following-sibling::scene[1]/@name)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;enter scene&gt; of a scene other than the next'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="enter/@scene" mode="covers" />

  <!-- in rooms: the room that way, gone to once all have met (ways.xsl) -->
  <xsl:template match="state[rooms]//enter" mode="do" priority="2">
    <xsl:text>going = </xsl:text>
    <xsl:call-template name="way-function"><xsl:with-param name="way" select="@way" /></xsl:call-template>
    <xsl:text>();</xsl:text>
  </xsl:template>
  <xsl:template match="enter" mode="do">
    <xsl:variable name="word"><xsl:call-template name="scene-word" /></xsl:variable>
    <xsl:variable name="at"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, ' at')" /></xsl:call-template></xsl:variable>
    <xsl:text>start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$word" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="$scenes-round">
        <xsl:value-of select="concat('((', $at, ' + 1) % std::size(')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, 's')" /></xsl:call-template>
        <xsl:text>));</xsl:text>
      </xsl:when>
      <xsl:when test="$scenes-again and $scenes[last()]/ways/way[@name = current()/@way][@scene = $scenes[last()]/@name]">
        <!-- the last again -->
        <xsl:value-of select="concat('(std::min(', $at, ' + 1, std::size(')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, 's')" /></xsl:call-template>
        <xsl:text>) - 1));</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('(', $at, ' + 1);')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$undoes">&#10;history.clear();</xsl:if>
  </xsl:template>
</xsl:stylesheet>
