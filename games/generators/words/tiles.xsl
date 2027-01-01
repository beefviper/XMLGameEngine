<?xml version="1.0" encoding="UTF-8"?>
<!-- tiles.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <map> of tiles, which are only where things start: the map keeps its rows, and
     the things in it stand beside it as any others do, each saying where:

       <map name="garden"> <tile> <position> <row>...
       <group name="clover" many="82" map="garden" char=".">
         <position><x><centered><on-tile axis="x" /></centered></x>...

     A group of groups that have nothing of their own but a letter says so:
     letters="yes". In a scene, where another has other rows, how many is not said:
     copies="any", made again from the rows of the scene that is entered (or, where the target enters each afresh, how many it has). A map of <cells />, which things step about in, is left as it is. What starts
     the map again starts what was in it.

     Mode "laid", before the scenes are put together (prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:template match="@* | node()" mode="laid">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="laid" /></xsl:copy>
  </xsl:template>

  <xsl:template match="state/objects/map[row and not(cells)] | scene/objects/map[row and not(cells)]" mode="laid">
    <map><xsl:copy-of select="@* | *[not(self::group or self::object)]" /></map>
    <xsl:apply-templates select="group | object" mode="laid" />
  </xsl:template>

  <!-- One every state may show: as the target takes it, laid out too or left a map. -->
  <xsl:variable name="shared-maps-laid" select="true()" />
  <xsl:template match="states/objects/map[row and not(cells)]" mode="laid">
    <xsl:choose>
      <xsl:when test="$shared-maps-laid">
        <map><xsl:copy-of select="@* | *[not(self::group or self::object)]" /></map>
        <xsl:apply-templates select="group | object" mode="laid" />
      </xsl:when>
      <xsl:otherwise><xsl:copy><xsl:apply-templates select="@* | node()" mode="laid" /></xsl:copy></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="map[row and not(cells)]//group[@char] | map[row and not(cells)]/object[@char]" mode="laid">
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:variable name="rows"><xsl:for-each select="$map/row"><xsl:value-of select="normalize-space(.)" /></xsl:for-each></xsl:variable>
    <!-- a group on one tile only is that one thing -->
    <xsl:variable name="alone" select="$one-on-a-map and self::group[@name][not(ancestor::scene)] and string-length($rows) - string-length(translate($rows, @char, '')) = 1" />
    <xsl:copy>
      <xsl:copy-of select="@name | @class" />
      <xsl:if test="$alone"><xsl:attribute name="single">yes</xsl:attribute></xsl:if>
      <xsl:if test="self::group and not($alone)">
        <xsl:choose>
          <xsl:when test="ancestor::scene and not($enters-afresh)"><xsl:attribute name="copies">any</xsl:attribute></xsl:when>
          <xsl:otherwise><xsl:attribute name="many"><xsl:value-of select="string-length($rows) - string-length(translate($rows, @char, ''))" /></xsl:attribute></xsl:otherwise>
        </xsl:choose>
        <xsl:attribute name="map"><xsl:value-of select="$map/@name" /></xsl:attribute>
        <xsl:copy-of select="@char | @between" />
      </xsl:if>
      <xsl:apply-templates select="@*[not(name() = 'name' or name() = 'class' or name() = 'char' or name() = 'between')] | node()[not(self::position)]" mode="laid" />
      <position>
        <x><centered><on-tile axis="x"><xsl:call-template name="which-tile"><xsl:with-param name="map" select="$map" /><xsl:with-param name="alone" select="$alone" /></xsl:call-template></on-tile></centered></x>
        <y><centered><on-tile axis="y"><xsl:call-template name="which-tile"><xsl:with-param name="map" select="$map" /><xsl:with-param name="alone" select="$alone" /></xsl:call-template></on-tile></centered></y>
      </position>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="map[row and not(cells)]//group[group[2] and not(group[not(@char) or * or @*[not(name() = 'name' or name() = 'char')]])]" mode="laid">
    <group letters="yes"><xsl:apply-templates select="@* | node()" mode="laid" /></group>
  </xsl:template>

  <!-- A map of <cells /> where all of a group are made as the one group in it says,
       <group name="fresh">: that group is the outer one, with its own numbers. -->
  <xsl:template match="map[cells]/group[group[@name][not(@* [name() != 'name'] or *[not(self::variables)])] and not(group[2] or @char)]" mode="laid">
    <group>
      <xsl:copy-of select="@*" />
      <xsl:apply-templates select="group" mode="taken"><xsl:with-param name="outer" select="." /></xsl:apply-templates>
      <xsl:copy-of select="*[not(self::group or self::variables or self::sprite)]" />
    </group>
  </xsl:template>
  <xsl:template match="spawn/@object[. = //map[cells]/group[not(group[2] or @char)]/group[not(@* [name() != 'name'] or *[not(self::variables)])]/@name]" mode="laid">
    <xsl:attribute name="object"><xsl:value-of select="//map[cells]/group[group/@name = current()]/@name" /></xsl:attribute>
  </xsl:template>

  <!-- In one that starts empty, groups in a group that each only look another way are
       the looks of one group: number="yes", for the number of its look is told as one
       is made. Of what a shape's cells are, told="yes": the letter of the cell tells
       which, or any="yes" when they share one, for it is any of them. -->
  <xsl:variable name="told-by-cell" select="true()" />
  <!-- whether the target writes a group on one tile only as the one thing it is -->
  <xsl:variable name="one-on-a-map" select="true()" />
  <xsl:template match="map[cells and not(row)]/group[group[2] and not(group[not(@name and sprite) or sprite[2] or sprite/@name or *[not(self::sprite)] or @*[not(name() = 'name' or name() = 'char')]])]" mode="laid">
    <xsl:variable name="outer" select="." />
    <group>
      <xsl:choose>
        <xsl:when test="$told-by-cell and ..//shape and @char"><xsl:attribute name="any">yes</xsl:attribute><xsl:copy-of select="@char" /></xsl:when>
        <xsl:when test="$told-by-cell and ..//shape"><xsl:attribute name="told">yes</xsl:attribute></xsl:when>
        <xsl:otherwise><xsl:attribute name="number">yes</xsl:attribute></xsl:otherwise>
      </xsl:choose>
      <xsl:copy-of select="@*[not(name() = 'char')]" />
      <xsl:for-each select="group">
        <xsl:variable name="look"><xsl:call-template name="sprites"><xsl:with-param name="outer" select="$outer" /></xsl:call-template></xsl:variable>
        <sprite name="{@name}"><xsl:if test="$told-by-cell and $outer/..//shape"><xsl:copy-of select="@char" /></xsl:if><xsl:copy-of select="exsl:node-set($look)/sprite/*" /></sprite>
      </xsl:for-each>
      <xsl:copy-of select="*[not(self::group or self::sprite)]" />
    </group>
  </xsl:template>

  <!-- Shapes that differ by their rows only are one group, with each of its shapes:
       <shape name="rod"><row>o</row></shape>. -->
  <xsl:template match="map[cells]/group[group/shape and not(sprite or group[not(@name and shape) or *[not(self::shape)] or @*[name() != 'name']]) and not(group/@name = //@object)]" mode="laid">
    <group>
      <xsl:copy-of select="@* | *[not(self::group)]" />
      <xsl:for-each select="group"><shape name="{@name}"><xsl:copy-of select="shape/row" /></shape></xsl:for-each>
    </group>
  </xsl:template>

  <!-- What marks where a shape would land, or a move may go, comes and goes: a group. -->
  <xsl:template match="map[cells]/object[(not(@char) or not(contains(../row, @char))) and @name = //marks/*/@object]" mode="laid" priority="2">
    <group><xsl:apply-templates select="@*[name() != 'char'] | node()" mode="laid" /></group>
  </xsl:template>

  <!-- One of a map that no row has, only ever made while the game runs, is a group. -->
  <xsl:template match="map[cells]/object[not(@char) and @name = //spawn/@object]" mode="laid">
    <group><xsl:apply-templates select="@* | node()" mode="laid" /></group>
  </xsl:template>

  <!-- one thing says the letter; of a group each has one of its own -->
  <xsl:template name="which-tile">
    <xsl:param name="map" />
    <xsl:param name="alone" />
    <xsl:if test="self::object or $alone">
      <xsl:attribute name="map"><xsl:value-of select="$map/@name" /></xsl:attribute>
      <xsl:copy-of select="@char | @between" />
    </xsl:if>
  </xsl:template>

  <!-- a map every state may show: what is in it is shown -->
  <xsl:template match="show[@object = /game/states/objects/map[row and not(cells)]/@name]" mode="laid">
    <xsl:if test="not($shared-maps-laid)"><xsl:copy-of select="." /></xsl:if>
    <xsl:for-each select="/game/states/objects/map[$shared-maps-laid][@name = current()/@object]/*[self::group or self::object]">
      <show object="{@name}" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="reset[@object = (//state | //states)/objects/map[row and not(cells)]/@name]" mode="laid">
    <xsl:for-each select="(//state | //states)/objects/map[@name = current()/@object]/*[self::group or self::object][.//collisions/* or .//timers or .//sprite[2] or .//variables or .//maze]">
      <reset object="{@name}" />
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
