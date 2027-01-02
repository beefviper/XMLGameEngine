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
  <xsl:variable name="entered-next" select="//reset[@way = following-sibling::*[1]/self::enter/@way or @scene = following-sibling::*[1]/self::enter/@scene or @numbered = following-sibling::*[1]/self::enter/@numbered]" />
  <xsl:template match="enter/number | enter/@numbered | reset/number | reset/@numbered" mode="knows" />
  <xsl:template match="reset[@numbered = following-sibling::*[1]/self::enter/@numbered] | enter[@numbered = preceding-sibling::*[1]/self::reset/@numbered]" mode="knows" priority="6" />
  <xsl:template match="reset[@way = following-sibling::*[1]/self::enter/@way or @scene = following-sibling::*[1]/self::enter/@scene]" mode="knows" priority="6" />
  <xsl:template match="enter[@way = preceding-sibling::*[1]/self::reset/@way or @scene = preceding-sibling::*[1]/self::reset/@scene]" mode="knows" priority="6" />
  <xsl:template match="conditions//condition/enter | input/enter | collision/enter | action//enter | timer/enter" mode="knows">
    <xsl:variable name="own" select="ancestor::scene/@name | ancestor::*/@only" />
    <xsl:variable name="from" select="$scenes[not($own) or @name = $own or conditions/@like = $own]" />
    <xsl:choose>
      <xsl:when test="$rooms and (@way or @numbered)" />
      <xsl:when test="@way and not($from/ways/way/@name = @way)">by no way</xsl:when>
      <xsl:when test="not($rooms) and $from[not(current()/@way) or ways/way/@name = current()/@way][not((. | following-sibling::scene)/@name = current()/@scene or (. | following-sibling::scene)/@name = ways/way[@name = current()/@way]/@scene)]">of a scene that may have been left before</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="enter/@way | enter/@scene | reset/@way | reset/@scene" mode="knows" />
  <xsl:template match="reset[@numbered][not(@numbered = following-sibling::*[1]/self::enter/@numbered)]" mode="knows" priority="7">of a scene that may not be the one played</xsl:template>
  <xsl:template match="reset[@way or @scene][/game/states/state/scenes/@rooms]" mode="knows" priority="7">of a scene that is gone back to</xsl:template>
  <xsl:template match="input/reset[@way or @scene] | action/reset[@way or @scene] | conditions//condition/reset[@way or @scene] | state/timers/timer/reset[@way or @scene]" mode="knows">
    <xsl:variable name="own" select="ancestor::scene/@name" />
    <xsl:variable name="from" select="$scenes[not($own) or @name = $own or conditions/@like = $own]" />
    <xsl:if test="$from[not(@name = current()/@scene or @name = ways/way[@name = current()/@way]/@scene)]">of a scene that may not be the one played</xsl:if>
  </xsl:template>

  <!-- cave.next, asked where some scene this can be run in has no such way -->
  <xsl:template match="enter" mode="there">
    <xsl:variable name="own" select="ancestor::scene/@name | ancestor::*/@only" />
    <xsl:if test="@way and $scenes[not($own) or @name = $own or conditions/@like = $own][not(ways/way/@name = current()/@way)]"><xsl:value-of select="concat($scene-one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@way" /></xsl:call-template></xsl:if>
  </xsl:template>
  <xsl:template match="enter[@numbered]/otherwise" mode="knows" priority="1" />
  <xsl:template match="enter/otherwise" mode="knows">
    <xsl:variable name="there"><xsl:apply-templates select=".." mode="there" /></xsl:variable>
    <xsl:if test="$there = ''">where there is always one to enter</xsl:if>
  </xsl:template>
  <xsl:template match="enter[@numbered or contains(' next previous scene-next scene-previous ', concat(' ', @way, ' '))][not(otherwise)][following-sibling::*[not(self::otherwise)]]" mode="knows" priority="8">
    <xsl:variable name="there"><xsl:apply-templates select="." mode="there" /></xsl:variable>
    <xsl:if test="$there != '' or @numbered">that may not be there, with more after it</xsl:if>
  </xsl:template>
  <!-- if (cave.next) enterCave(cave.next); else { ... } -->
  <xsl:template match="enter" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="there"><xsl:apply-templates select="." mode="there" /></xsl:variable>
    <xsl:variable name="others" select="otherwise/*[count(. | $entered-next) != count($entered-next)]" />
    <xsl:choose>
      <!-- if (!enterRoomNumber(first.room)) { ... } -->
      <xsl:when test="@numbered">
        <xsl:if test="otherwise">if (!</xsl:if>
        <xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template><xsl:text>Number(</xsl:text><xsl:apply-templates select="number" mode="value" /><xsl:text>)</xsl:text>
        <xsl:choose><xsl:when test="otherwise">) </xsl:when><xsl:otherwise>;</xsl:otherwise></xsl:choose>
      </xsl:when>
      <xsl:otherwise>
        <xsl:if test="$there != ''"><xsl:value-of select="concat('if (', $there, ') ')" /></xsl:if>
        <xsl:apply-templates select="." mode="entered" />
        <xsl:if test="otherwise"><xsl:value-of select="concat('&#10;', $indent, 'else ')" /></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="otherwise">
      <xsl:choose>
        <xsl:when test="count($others) = 1 and not($others/self::condition)"><xsl:apply-templates select="$others" mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:when>
        <xsl:otherwise>
          <xsl:text>{&#10;</xsl:text>
          <xsl:call-template name="commands"><xsl:with-param name="things" select="$others" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
          <xsl:value-of select="concat($indent, '}')" />
        </xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>
  <xsl:template match="enter" mode="entered">
    <xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="@way"><xsl:value-of select="concat('(', $scene-one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@way" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(&quot;('&quot;, @scene, &quot;'&quot;)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="reset[@way or @scene]" mode="do" priority="4"><xsl:call-template name="scene-does"><xsl:with-param name="does" select="'start'" /></xsl:call-template><xsl:text>();</xsl:text></xsl:template>
</xsl:stylesheet>
