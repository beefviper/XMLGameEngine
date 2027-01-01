<?xml version="1.0" encoding="UTF-8"?>
<!-- views.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <view>s of a <map>: how far on the screen a tile across goes, a tile down and a
     pixel of height, whether it was given by a method= or by its numbers. And
     what the things of the game are under one: lying, tall, standing, or none
     of these, and then they stay where they are.

     A picture for one view is no look of a thing, so prepare.xsl has it set apart
     first: <sprite view="corner"> is an <under view="corner"> with the sprite in it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="viewed" select="//objects/map[view]" />
  <!-- what is on the map, and what of it shows a picture of its own under a view -->
  <xsl:variable name="switches" select="//switch[$viewed]" />
  <xsl:variable name="laid-down" select="$viewed/ancestor::objects//*[self::lies or self::tall]" />
  <xsl:variable name="under-view" select="$viewed/ancestor::objects//under[@view]" />

  <xsl:template match="map/view | map/view/@name | map/view/@method | view/across | view/down | view/up | view/across/* | view/down/* | view/up/* | view/position | view/position/* | view/keys[@method = 'grid'] | view/keys/@method | under[@view] | under/@view | under/sprite | object/lies | group/lies | member/lies | object/tall | group/tall | member/tall | object/flat | group/flat | member/flat" mode="knows" />
  <xsl:template match="map[view]/view[not(preceding-sibling::view)]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="count($viewed) &gt; 1">of a second map</xsl:when>
      <xsl:when test="../cells">of a map of cells</xsl:when>
      <xsl:when test="/game/screen[@method and @method != 'hardware']">beside a screen method=</xsl:when>
      <xsl:when test="//outline">beside a wall that draws itself</xsl:when>
      <xsl:when test="//objects//light or //objects//sight/color">beside a light that is drawn</xsl:when>
      <xsl:when test="string(number(../tile/width)) = 'NaN' and not(/game/variables/variable[@name = normalize-space(current()/../tile/width)][string(number(.)) != 'NaN'])">of tiles whose size is worked out</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object/tall | group/tall | member/tall" mode="knows" priority="2"><xsl:call-template name="can-lie" /></xsl:template>
  <xsl:template match="flat[ancestor::*[self::object or self::group][1]//track]" mode="knows" priority="2">on what the mouse moves</xsl:template>
  <xsl:template match="object/lies | group/lies | member/lies" mode="knows" priority="2"><xsl:call-template name="can-lie" /></xsl:template>
  <xsl:template name="can-lie">
    <xsl:choose>
      <xsl:when test="$viewed and (../heading or ../body)">of one that is drawn turned</xsl:when>
      <xsl:when test="$viewed and ..//sprite[not(rectangle or circle or bitmap)]">of one drawn with neither a shape nor a bitmap</xsl:when>
      <xsl:when test="$viewed and ..//sprite[2]">of one with several looks</xsl:when>
      <xsl:when test="$viewed and ../group">of groups in it</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- what a thing is under a view: lies, tall, stands or nothing -->
  <xsl:template match="*" mode="under-view">
    <xsl:variable name="objects" select="ancestor::objects[1]" />
    <xsl:variable name="sprite" select="(sprite | parent::group/sprite)[1]" />
    <xsl:choose>
      <xsl:when test="not($objects/map[view])" />
      <xsl:when test="ancestor-or-self::*/lies">lies</xsl:when>
      <xsl:when test="ancestor-or-self::*/tall">tall</xsl:when>
      <xsl:when test="ancestor-or-self::*/flat or not($sprite) or $sprite/text" />
      <xsl:when test="preceding::map[view][ancestor::objects[1][generate-id() = generate-id($objects)]]">stands</xsl:when>
      <xsl:when test="preceding::*[self::lies or self::tall][ancestor::objects[1][generate-id() = generate-id($objects)]]">stands</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- the size of a tile, as a number -->
  <xsl:template name="tile-of-views">
    <xsl:param name="side" />
    <xsl:variable name="said" select="normalize-space($viewed[1]/tile/*[name() = $side])" />
    <xsl:choose>
      <xsl:when test="string(number($said)) != 'NaN'"><xsl:value-of select="number($said)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="number(/game/variables/variable[@name = $said])" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- where a tile across (down; a pixel of height up) goes on the screen: "x, y" -->
  <xsl:template match="view" mode="view-step">
    <xsl:param name="way" />
    <xsl:variable name="width"><xsl:call-template name="tile-of-views"><xsl:with-param name="side" select="'width'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="height"><xsl:call-template name="tile-of-views"><xsl:with-param name="side" select="'height'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="given" select="*[name() = $way]" />
    <xsl:choose>
      <xsl:when test="$given"><xsl:apply-templates select="$given/x" mode="value" />, <xsl:apply-templates select="$given/y" mode="value" /></xsl:when>
      <xsl:when test="$way = 'up' and @method = 'above'">0, 0</xsl:when>
      <xsl:when test="$way = 'up' and @method = 'leaning'">0.5, -0.5</xsl:when>
      <xsl:when test="$way = 'up'">0, -1</xsl:when>
      <xsl:when test="@method = 'isometric' and $way = 'across'"><xsl:value-of select="concat(2 * round($width * 0.375), ', ', round($width * 0.375))" /></xsl:when>
      <xsl:when test="@method = 'isometric'"><xsl:value-of select="concat(-2 * round($height * 0.375), ', ', round($height * 0.375))" /></xsl:when>
      <xsl:when test="@method = 'slanted' and $way = 'across'"><xsl:value-of select="concat(round($width * 0.95), ', ', round($width * 0.25))" /></xsl:when>
      <xsl:when test="@method = 'slanted'"><xsl:value-of select="concat(-1 * round($height * 0.5), ', ', round($height * 0.625))" /></xsl:when>
      <xsl:when test="$way = 'across'"><xsl:value-of select="concat($width, ', 0')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('0, ', $height)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="switch | switch/@view | switch/next | switch/previous | switch/seconds" mode="knows" />
</xsl:stylesheet>
