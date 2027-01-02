<?xml version="1.0" encoding="UTF-8"?>
<!-- places.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- Which things a condition is about, by where they are. One that asks a single
     thing of a place says it as one test of a number: how far the nearest is
     (distance="hero") or how many it is on (touching="reeds"), then the test; none
     within so far is none at all, or the nearest further than that.

     One of a thing's action or timer that does something to each it finds is a
     <found>: the places, and what is done, to other. What goes for the nearest of a
     class goes for that of the one name in it.

     Mode "places", before anything else. What asks more is left as it is written. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="@* | node()" mode="places">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="places" /></xsl:copy>
  </xsl:template>

  <!-- its one place, measured from a thing by name, or on things of a class -->
  <xsl:template match="condition[count(distance | touching | sees | seen | here | around | beside | nearest) = 1 and (distance[@object] or touching[@class]) and not(.//*[@who = 'other'])]" mode="places">
    <xsl:variable name="place" select="distance | touching" />
    <xsl:variable name="rest" select="node()[count(. | $place) != count($place)]" />
    <xsl:choose>
      <xsl:when test="distance/atmost and normalize-space(remaining) = '0'">
        <condition>
          <any>
            <condition><xsl:copy-of select="@* | remaining" /></condition>
            <condition total="lowest" distance="{distance/@object}"><xsl:copy-of select="@*" /><above><xsl:copy-of select="distance/atmost/node()" /></above></condition>
          </any>
          <xsl:apply-templates select="node()[not(self::distance or self::remaining)]" mode="places" />
        </condition>
      </xsl:when>
      <xsl:otherwise>
        <xsl:copy>
          <xsl:copy-of select="@*" />
          <xsl:attribute name="{name($place)}"><xsl:value-of select="distance/@object | touching/@class" /></xsl:attribute>
          <xsl:copy-of select="$place/*" />
          <xsl:if test="touching[not(*)]"><atleast>1</atleast></xsl:if>
          <xsl:apply-templates select="$rest" mode="places" />
        </xsl:copy>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="condition[(distance or touching or sees or seen) and (@class or @object) and (ancestor::action or ancestor::timer[not(../parent::state)]) and not(ancestor::collision) and .//*[@who = 'other']]" mode="places" priority="2">
    <found><xsl:apply-templates select="@* | node()" mode="places" /></found>
  </xsl:template>

  <!-- the nearest of them told to do something, of those some places leave -->
  <xsl:template match="trigger[@class and nearest[not(@* or node())] and not(here or around or beside or touching) and (ancestor::action or ancestor::timer[not(../parent::state)])]" mode="places">
    <found class="{@class}" nearest="yes"><xsl:copy-of select="distance | sees | seen" /><trigger who="other" action="{@action}" /></found>
  </xsl:template>
  <!-- those in a place told to do something: found, and each told -->
  <xsl:template match="trigger[@class and (distance or sees or seen) and not(here or around or beside or touching or nearest) and (ancestor::action or ancestor::timer[not(../parent::state)])]" mode="places">
    <found class="{@class}"><xsl:copy-of select="distance | sees | seen" /><trigger who="other" action="{@action}" /></found>
  </xsl:template>

  <!-- A step of a path that goes one way for so many tiles, of the map that those
       on it walk, or so many seconds is so far across and down; one that stands is
       nowhere on, and <stand> so long. -->
  <xsl:template match="path/step[seconds or tiles]" mode="places">
    <xsl:variable name="followers" select="//follow[@path = current()/../@name]" />
    <xsl:variable name="maps" select="($followers[not(@object)]/ancestor::*[self::object or self::group] | //*[self::object or self::group or self::member][@name = $followers/@object]/ancestor-or-self::*)/maze/@map" />
    <xsl:variable name="tile" select="//map[@name = $maps]/tile" />
    <xsl:variable name="way" select="@direction" />
    <xsl:variable name="far">
      <xsl:call-template name="times">
        <xsl:with-param name="one" select="tiles | seconds" />
        <xsl:with-param name="other" select="$tile[1]/width[current()/tiles][$way = 'left' or $way = 'right'] | $tile[1]/height[current()/tiles][$way = 'up' or $way = 'down'] | ../speed[current()/seconds]" />
        <xsl:with-param name="back" select="$way = 'left' or $way = 'up'" />
      </xsl:call-template>
    </xsl:variable>
    <step>
      <xsl:choose>
        <xsl:when test="not($way)"><x>0</x><y>0</y><stand><xsl:copy-of select="seconds/node()" /></stand></xsl:when>
        <xsl:when test="tiles and (not($tile) or $tile[normalize-space(width) != normalize-space($tile[1]/width) or normalize-space(height) != normalize-space($tile[1]/height)])"><xsl:copy-of select="@direction | tiles" /></xsl:when>
        <xsl:when test="$way = 'left' or $way = 'right'"><x><xsl:copy-of select="$far" /></x><y>0</y></xsl:when>
        <xsl:otherwise><x>0</x><y><xsl:copy-of select="$far" /></y></xsl:otherwise>
      </xsl:choose>
      <xsl:apply-templates select="node()[not(self::tiles or self::seconds)]" mode="places" />
    </step>
  </xsl:template>
  <!-- one value by another, worked out when both are only numbers -->
  <xsl:template name="times">
    <xsl:param name="one" />
    <xsl:param name="other" />
    <xsl:param name="back" />
    <xsl:choose>
      <xsl:when test="not($one/* or $other/*) and string(number($one)) != 'NaN' and string(number($other)) != 'NaN'"><xsl:value-of select="format-number($one * $other * (1 - 2 * $back), '0.####')" /></xsl:when>
      <xsl:otherwise>
        <multiply>
          <value><xsl:copy-of select="$one/node()" /></value>
          <value><xsl:copy-of select="$other/node()" /></value>
          <xsl:if test="$back"><value>-1</value></xsl:if>
        </multiply>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- How fast air, water or ground flows is two numbers of the thing it is of:
       <variable name="flow-x">, and belt.flow.x is belt.flow-x. -->
  <xsl:template match="object[*/flow] | group[*/flow] | member[*/flow]" mode="places">
    <xsl:variable name="flow" select="surface/flow | air/flow | water/flow" />
    <xsl:copy>
      <xsl:apply-templates select="@* | node()[not(self::variables)]" mode="places" />
      <variables>
        <xsl:apply-templates select="variables/node()" mode="places" />
        <xsl:for-each select="$flow/x"><variable name="flow-x"><xsl:copy-of select="node()" /></variable></xsl:for-each>
        <xsl:for-each select="$flow/y"><variable name="flow-y"><xsl:copy-of select="node()" /></variable></xsl:for-each>
        <xsl:if test="not($flow/x) and $flows-set[. = 'flow.x' or contains(., '.flow.x')]"><variable name="flow-x">0</variable></xsl:if>
        <xsl:if test="not($flow/y) and $flows-set[. = 'flow.y' or contains(., '.flow.y')]"><variable name="flow-y">0</variable></xsl:if>
      </variables>
    </xsl:copy>
  </xsl:template>
  <xsl:variable name="flows-set" select="//@variable[contains(., 'flow.')]" />
  <xsl:template match="@variable[contains(., 'flow.x') or contains(., 'flow.y')]" mode="places">
    <xsl:attribute name="variable"><xsl:value-of select="concat(substring-before(., 'flow.'), 'flow-', substring-after(., 'flow.'))" /></xsl:attribute>
  </xsl:template>
  <xsl:template match="text()[(contains(., 'flow.x') or contains(., 'flow.y')) and not(parent::content)]" mode="places"><xsl:value-of select="concat(substring-before(., 'flow.'), 'flow-', substring-after(., 'flow.'))" /></xsl:template>

  <xsl:key name="named-of-class" match="objects//*[self::object or self::group or self::member][@name]" use="@class" />
  <xsl:template match="chase/@class | aim/@class | hunt/@class | avoid/@class | flock/@class | flock/toward/@class | flock/from/@class" mode="places">
    <xsl:variable name="named" select="key('named-of-class', .)" />
    <xsl:choose>
      <xsl:when test="$named and not($named/@name != $named[1]/@name)"><xsl:attribute name="object"><xsl:value-of select="$named[1]/@name" /></xsl:attribute></xsl:when>
      <xsl:otherwise><xsl:copy /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- A body that can be pushed and may turn has a heading of its own, and is marked; a
       box of it that is drawn by its size turns by its four corners. A circle looks the
       same however it is turned. -->
  <xsl:key name="with-mass" match="*[mass or member/mass]" use="@name | @from" />
  <xsl:template match="body[not(upright)][(.. | ../ancestor::group)/mass or key('with-mass', ../@name)]" mode="places">
    <xsl:if test="not(../heading or ../sprite/circle)"><heading>0</heading></xsl:if>
    <body turns="yes"><xsl:apply-templates select="@* | node()" mode="places" /></body>
  </xsl:template>
  <xsl:template match="sprite/rectangle[(../.. | ../../ancestor::group)/body[not(upright)]][(../.. | ../../ancestor::group)/mass]" mode="places">
    <bitmap>
      <polygon>
        <point><x>0</x><y>0</y></point>
        <point><x><xsl:copy-of select="width/node()" /></x><y>0</y></point>
        <point><x><xsl:copy-of select="width/node()" /></x><y><xsl:copy-of select="height/node()" /></y></point>
        <point><x>0</x><y><xsl:copy-of select="height/node()" /></y></point>
        <xsl:copy-of select="color" />
      </polygon>
    </bitmap>
  </xsl:template>
</xsl:stylesheet>
