<?xml version="1.0" encoding="UTF-8"?>
<!-- rooms.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Rooms (Three Keys), what windows-cpp and web-js share: what of them
     is covered, and which things are which. prepare.xsl has made the
     scenes that are rooms <rooms>, and what they take the played state's
     own, each marked with the rooms it is in. Each target writes them
     out in its own ways.xsl: which room the hero is in, the way each
     side leads from each, what is carried and what waits. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:variable name="rooms" select="$states/rooms/room" />
  <!-- what is in some rooms and not others, or carried from one to
       another: in play only in the room the hero is in -->
  <xsl:variable name="roomed" select="$states/objects/object[room][count(room) &lt; count(../../rooms/room) or @class = //collision[carry]/@class]" />
  <!-- what carries things, and what it can carry -->
  <xsl:variable name="carriers" select="$things[collisions/collision[@class]/carry]" />
  <xsl:variable name="items" select="$things[@class = $carriers/collisions/collision[carry]/@class]" />
  <!-- the rooms' numbers: those any room names, each room's its own -->
  <xsl:variable name="room-numbers" select="$rooms/variables/variable[not(@name = preceding::variable[parent::variables/parent::room]/@name)]" />

  <!-- covered: rooms, each its ways to others, its numbers and its tests -->
  <xsl:template match="state/rooms" mode="covers" priority="2">
    <xsl:if test="@* or *[not(self::room)] or count(.. | $played) != 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;rooms&gt; other than of the played screen'" /></xsl:call-template>
    </xsl:if>
    <xsl:for-each select="room">
      <xsl:if test="@*[local-name() != 'name'] or *[not(self::ways or self::variables or self::conditions)] or ways/way[@*[not(local-name() = 'name' or local-name() = 'scene')] or node() or not(@scene = $rooms/@name)]
          or variables/variable[@*[local-name() != 'name'] or * or string(number(.)) = 'NaN']">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a room other than its ways to others, its numbers and its tests'" /></xsl:call-template>
      </xsl:if>
      <xsl:apply-templates select="conditions/*" mode="covers" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="state/objects/object/room" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::color)] or count(color) &gt; 1 or (color and not(../sprite/rectangle/color))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a room of a thing other than a colour of its own there'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="color/text()" mode="covers" />
  </xsl:template>
  <!-- never drawn -->
  <xsl:template match="state/objects/object[sprite]/hidden[not(@* or node())]" mode="covers" priority="2" />
  <!-- through a way out of a room: the room it leads to -->
  <xsl:template match="object[room]/collisions/collision[not(@edge)]/enter[@way and not(@scene or node())]" mode="covers" priority="2">
    <xsl:if test="not($rooms/ways/way[@name = current()/@way])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;enter way=', $quote, @way, $quote, '&gt; that no room has')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- how far one thing is from another, middle to middle -->
  <xsl:template match="conditions/condition/@distance | conditions/condition/condition/@distance" mode="covers" priority="2">
    <xsl:if test="not($things[@name = current()]) or not($things[@name = current()/../@object]) or ../@variable or ../@class">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'distance= on &lt;condition&gt; other than between two things'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
