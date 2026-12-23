<?xml version="1.0" encoding="UTF-8"?>
<!-- pieces.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What takes a piece has all of it written out, with its own changes made, and
     so has a scene made from another. The rule for a change is the one for every
     from= (docs/reference/objects.md, "The one change rule"). The pieces
     themselves then go, but those that are only ever spawned.

     Mode "pieces" is the first thing done to a game (prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:template match="@* | node()" mode="pieces">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="pieces" /></xsl:copy>
  </xsl:template>
  <xsl:template match="comment()" mode="pieces" />

  <xsl:template match="/game/objects" mode="pieces">
    <xsl:variable name="taken" select="/game/states//objects/*" />
    <xsl:variable name="left" select="*[descendant-or-self::*[self::object or self::group or self::member]/@name = (//spawn | //fire)/@object][not(@name = $taken/@from or @name = $taken[not(@from)]/@name)]" />
    <xsl:if test="$left">
      <objects><xsl:apply-templates select="$left" mode="whole-piece" /></objects>
    </xsl:if>
  </xsl:template>
  <xsl:template match="/game/states//objects" mode="pieces">
    <xsl:variable name="list"><xsl:apply-templates select="*" mode="whole-piece" /></xsl:variable>
    <objects><xsl:call-template name="changed-inside"><xsl:with-param name="list" select="exsl:node-set($list)/*" /><xsl:with-param name="own" select="*" /></xsl:call-template></objects>
  </xsl:template>
  <xsl:template match="scenes/scene" mode="pieces"><xsl:apply-templates select="." mode="whole-scene" /></xsl:template>

  <!-- A thing with all of the piece it takes. -->
  <xsl:template match="*" mode="whole-piece">
    <xsl:variable name="piece" select="/game/objects/*[@name = current()/@from or not(current()/@from or current()/parent::objects/parent::game) and @name = current()/@name]" />
    <xsl:choose>
      <xsl:when test="$piece">
        <xsl:variable name="base"><xsl:apply-templates select="$piece" mode="whole-piece" /></xsl:variable>
        <xsl:apply-templates select="." mode="changed"><xsl:with-param name="base" select="exsl:node-set($base)/*" /></xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise><xsl:copy><xsl:apply-templates select="@* | node()" mode="pieces" /></xsl:copy></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- $base with what is written here changed in it. A piece in it that is
       changed too is changed the same way. -->
  <xsl:template match="*" mode="changed">
    <xsl:param name="base" />
    <xsl:variable name="own" select="." />
    <xsl:copy>
      <xsl:copy-of select="$base/@*" />
      <xsl:copy-of select="@*[name() != 'from']" />
      <xsl:for-each select="$base/*">
        <xsl:variable name="same" select="$own/*[name() = name(current())]" />
        <xsl:variable name="named" select="$same[string(@name) = string(current()/@name)]" />
        <xsl:choose>
          <xsl:when test="self::sprite or self::animation">
            <xsl:copy-of select="$named | current()[not($named)]" />
          </xsl:when>
          <xsl:when test="self::group or self::object or self::map">
            <xsl:choose>
              <xsl:when test="$named"><xsl:apply-templates select="$named" mode="changed"><xsl:with-param name="base" select="." /></xsl:apply-templates></xsl:when>
              <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
            </xsl:choose>
          </xsl:when>
          <xsl:when test="self::position or self::velocity or self::acceleration or self::padding">
            <xsl:copy>
              <xsl:copy-of select="@* | $same/@*" />
              <xsl:for-each select="*"><xsl:if test="not($same/*[name() = name(current())])"><xsl:copy-of select="." /></xsl:if></xsl:for-each>
              <xsl:copy-of select="$same/*" />
            </xsl:copy>
          </xsl:when>
          <xsl:when test="self::variables or self::actions or self::timers or self::ways or self::conditions">
            <xsl:copy>
              <xsl:copy-of select="@* | $same/@*" />
              <xsl:call-template name="by-name"><xsl:with-param name="base" select="*" /><xsl:with-param name="own" select="$same/*" /></xsl:call-template>
            </xsl:copy>
          </xsl:when>
          <xsl:when test="self::collisions">
            <xsl:copy><xsl:copy-of select="@* | $same/@*" /><xsl:copy-of select="*" /><xsl:copy-of select="$same/*" /></xsl:copy>
          </xsl:when>
          <xsl:when test="self::waiting and $own/ready or self::ready and $own/waiting" />
          <!-- these all go when any is written, and any other is replaced -->
          <xsl:when test="not($same)"><xsl:copy-of select="." /></xsl:when>
        </xsl:choose>
      </xsl:for-each>
      <!-- what $base has nothing of, or what took its place -->
      <xsl:for-each select="*">
        <xsl:variable name="there" select="$base/*[name() = name(current())]" />
        <xsl:choose>
          <xsl:when test="self::sprite or self::animation or self::group or self::object or self::map">
            <xsl:if test="not($there[string(@name) = string(current()/@name)])"><xsl:copy-of select="." /></xsl:if>
          </xsl:when>
          <xsl:when test="self::position or self::velocity or self::acceleration or self::padding or self::variables or self::actions
              or self::timers or self::ways or self::conditions or self::collisions">
            <xsl:if test="not($there)"><xsl:copy-of select="." /></xsl:if>
          </xsl:when>
          <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <!-- Some things, where one named like a part of another of them is a change of
       that part: <group name="more"><waiting /></group> beside the meteors, which
       hold it. -->
  <xsl:template name="changed-inside">
    <xsl:param name="list" />
    <xsl:param name="own" />
    <xsl:variable name="parts" select="$own[not(@from)][@name = $list//*[self::group or self::member]/@name]" />
    <xsl:apply-templates select="$list[not(@name = $parts/@name)]" mode="inside"><xsl:with-param name="parts" select="$parts" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="*" mode="inside">
    <xsl:param name="parts" />
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:for-each select="node()">
        <xsl:variable name="part" select="$parts[(current()/self::group or current()/self::member) and @name = current()/@name]" />
        <xsl:choose>
          <xsl:when test="$part"><xsl:apply-templates select="$part" mode="changed"><xsl:with-param name="base" select="." /></xsl:apply-templates></xsl:when>
          <xsl:when test="self::group"><xsl:apply-templates select="." mode="inside"><xsl:with-param name="parts" select="$parts" /></xsl:apply-templates></xsl:when>
          <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <!-- One named like another takes its place, the rest come after. -->
  <xsl:template name="by-name">
    <xsl:param name="base" />
    <xsl:param name="own" />
    <xsl:for-each select="$base">
      <xsl:variable name="named" select="$own[@name and @name = current()/@name]" />
      <xsl:copy-of select="$named | current()[not($named)]" />
    </xsl:for-each>
    <xsl:copy-of select="$own[not(@name and @name = $base/@name)]" />
  </xsl:template>

  <!-- A scene with all of the one it is from: its things changed as a piece is,
       its ways, numbers, conditions and timers by their names. -->
  <xsl:template match="scene" mode="whole-scene">
    <xsl:variable name="own"><xsl:copy><xsl:copy-of select="@*[name() != 'from']" /><xsl:apply-templates select="*[not(self::objects)]" mode="pieces" /></xsl:copy></xsl:variable>
    <xsl:variable name="from" select="../scene[@name = current()/@from]" />
    <xsl:choose>
      <xsl:when test="$from">
        <xsl:variable name="made"><xsl:apply-templates select="$from" mode="whole-scene" /></xsl:variable>
        <xsl:variable name="base" select="exsl:node-set($made)/scene" />
        <xsl:variable name="objects" select="objects/*" />
        <scene name="{@name}">
          <xsl:variable name="list">
            <xsl:for-each select="$base/objects/*">
              <xsl:variable name="named" select="$objects[@name = current()/@name]" />
              <xsl:choose>
                <xsl:when test="$named/@from"><xsl:apply-templates select="$named" mode="whole-piece" /></xsl:when>
                <xsl:when test="$named"><xsl:apply-templates select="$named" mode="changed"><xsl:with-param name="base" select="." /></xsl:apply-templates></xsl:when>
                <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
              </xsl:choose>
            </xsl:for-each>
            <xsl:apply-templates select="$objects[not(@name = $base/objects/*/@name)]" mode="whole-piece" />
          </xsl:variable>
          <objects><xsl:call-template name="changed-inside"><xsl:with-param name="list" select="exsl:node-set($list)/*" /><xsl:with-param name="own" select="$objects" /></xsl:call-template></objects>
          <xsl:for-each select="exsl:node-set($own)/scene">
            <xsl:variable name="rest"><xsl:apply-templates select="." mode="changed"><xsl:with-param name="base" select="$base" /></xsl:apply-templates></xsl:variable>
            <xsl:copy-of select="exsl:node-set($rest)/scene/*[not(self::objects)]" />
          </xsl:for-each>
        </scene>
      </xsl:when>
      <xsl:otherwise>
        <xsl:copy>
          <xsl:copy-of select="@*" />
          <xsl:apply-templates select="objects" mode="pieces" />
          <xsl:copy-of select="exsl:node-set($own)/scene/*" />
        </xsl:copy>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
