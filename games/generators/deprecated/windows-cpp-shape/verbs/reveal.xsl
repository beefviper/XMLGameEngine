<?xml version="1.0" encoding="UTF-8"?>
<!-- reveal.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 27, 2026 -->

<!-- <reveal object /> puts a thing out of play (<die />, <waiting />) back
     in, where it started, going its first way, its numbers drawn at random
     drawn again: duckling.inPlay = true; duckling.position = duckling.start; -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: one, of a thing that dies or waits, or of a grid (or a
       kind of its cells) whose cells die only on meeting what is fired,
       or wait one after another to be let in -->
  <xsl:template match="reveal[@object and not(node())]" mode="covers">
    <xsl:variable name="grid" select="$grids[@name = current()/@object or group/@name = current()/@object]" />
    <xsl:if test="not($things[@name = current()/@object][actions/action/die or collisions/collision/die or waiting]) and not($lanes[@name = current()/@object]) and not($crawlers[@name = substring-before(current()/@object, '.')])
        and not($grid[.//die] and not($grid//die[count(.. | $on-fired) != count($on-fired)])) and not($grid[waiting][not(.//die)])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;reveal&gt; of ', $quote, @object, $quote, ', not a thing that dies')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="reveal/@object" mode="covers" />

  <!-- a grid's: the first of its cells out of play back where it started,
       its timers starting over -->
  <xsl:template name="grid-reveal">
    <xsl:param name="grid" />
    <xsl:variable name="out"><xsl:call-template name="out-name"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
    <xsl:variable name="cell"><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('if (!', $out, '.empty())&#10;{&#10;&#9;')" />
    <xsl:call-template name="cell-type"><xsl:with-param name="grid" select="$grid" /></xsl:call-template>
    <xsl:value-of select="concat(' ', $cell, ' = ', $out, '.front();&#10;&#9;', $out, '.erase(', $out, '.begin());&#10;&#9;', $cell, '.position = ', $cell, '.start;&#10;')" />
    <xsl:for-each select="$grid/timers/timer">
      <xsl:value-of select="concat('&#9;', $cell, '.')" />
      <xsl:call-template name="timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$grid" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;</xsl:text>
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$grid" /></xsl:call-template>
    <xsl:value-of select="concat('.push_back(', $cell, ');&#10;}')" />
  </xsl:template>

  <!-- a kind's: the first of its cells out of play, by its look -->
  <xsl:template name="kind-reveal">
    <xsl:param name="kind" />
    <xsl:variable name="grid" select="$kind/.." />
    <xsl:variable name="out"><xsl:call-template name="out-name"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
    <xsl:variable name="cell"><xsl:call-template name="camel"><xsl:with-param name="name"><xsl:call-template name="singular"><xsl:with-param name="name" select="$kind/@name" /></xsl:call-template></xsl:with-param></xsl:call-template></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="cell-type"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('const auto ', $cell, ' = std::find_if(', $out, '.begin(), ', $out, '.end(), [](const ', $type, '&amp; out) { return out.look == ')" />
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$grid" /><xsl:with-param name="look"><xsl:for-each select="$kind"><xsl:call-template name="kind-look" /></xsl:for-each></xsl:with-param></xsl:call-template>
    <xsl:value-of select="concat('; });&#10;if (', $cell, ' != ', $out, '.end())&#10;{&#10;&#9;', $cell, '-&gt;position = ', $cell, '-&gt;start;&#10;&#9;')" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$grid" /></xsl:call-template>
    <xsl:value-of select="concat('.push_back(*', $cell, ');&#10;&#9;', $out, '.erase(', $cell, ');&#10;}')" />
  </xsl:template>

  <xsl:template match="reveal" mode="do">
    <xsl:choose>
      <xsl:when test="$revealed-grids[@name = current()/@object]">
        <xsl:call-template name="grid-reveal"><xsl:with-param name="grid" select="$revealed-grids[@name = current()/@object]" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$revealed-grids/group[@name = current()/@object]">
        <xsl:call-template name="kind-reveal"><xsl:with-param name="kind" select="$revealed-grids/group[@name = current()/@object]" /></xsl:call-template>
      </xsl:when>
      <!-- a lane's: one into it, revealRaider(Raider::Lane::Lane1) (squads.xsl) -->
      <xsl:when test="$lanes[@name = current()/@object]">
        <xsl:variable name="lane" select="$lanes[@name = current()/@object]" />
        <xsl:call-template name="reveal-name"><xsl:with-param name="squad" select="$lane/.." /></xsl:call-template>
        <xsl:text>(</xsl:text>
        <xsl:call-template name="lane-name"><xsl:with-param name="lane" select="$lane" /></xsl:call-template>
        <xsl:text>);</xsl:text>
      </xsl:when>
      <!-- one of a kind of pests: let out of its pipe, letOut(beetles[0]) (bumps.xsl) -->
      <xsl:when test="$crawlers[@name = substring-before(current()/@object, '.')]">
        <xsl:value-of select="concat('letOut(', substring-before(@object, '.'), '[', substring-after(@object, '.') - 1, ']);')" />
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="thing-reveal" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="thing-reveal">
    <xsl:variable name="object" select="$things[@name = current()/@object]" />
    <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <!-- words: shown, their timers starting over -->
      <xsl:when test="count($object | $word-things) = count($word-things)">
        <xsl:value-of select="concat($thing, '.inPlay = true;')" />
        <xsl:for-each select="$object/timers/timer[every]">
          <xsl:value-of select="concat('&#10;', $thing, '.')" />
          <xsl:call-template name="timer-name" />
          <xsl:text> = </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$object" /></xsl:call-template>
          <xsl:text>;</xsl:text>
        </xsl:for-each>
      </xsl:when>
      <!-- tested again and again: only one out of play comes back -->
      <xsl:when test="ancestor::conditions or ancestor::timer[every]">
        <xsl:variable name="back"><xsl:call-template name="thing-reveal-back" /></xsl:variable>
        <xsl:value-of select="concat('if (!', $thing, '.inPlay)&#10;{&#10;&#9;')" />
        <xsl:call-template name="replace">
          <xsl:with-param name="text" select="$back" />
          <xsl:with-param name="from" select="'&#10;'" />
          <xsl:with-param name="to" select="'&#10;&#9;'" />
        </xsl:call-template>
        <xsl:text>&#10;}</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="thing-reveal-back" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="thing-reveal-back">
    <xsl:variable name="object" select="$things[@name = current()/@object]" />
    <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat($thing, '.inPlay = true;&#10;', $thing, '.position = ', $thing, '.start;&#10;', $thing, '.velocity = ')" />
    <xsl:call-template name="pair"><xsl:with-param name="of" select="$object/velocity" /><xsl:with-param name="self" select="$object" /></xsl:call-template>
    <xsl:text>;</xsl:text>
    <xsl:for-each select="$object/variables/variable[.//random]">
      <xsl:variable name="kind"><xsl:call-template name="variable-kind" /></xsl:variable>
      <xsl:if test="$kind = 'live'">
        <xsl:value-of select="concat('&#10;', $thing, '.')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$object" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
