<?xml version="1.0" encoding="UTF-8"?>
<!-- scenes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Scenes laid together. Only one is there at a time, and most have the same
     things with something else of each: other rows of a map, other numbers. So
     what every scene has is written once, among its state's objects (marked
     in="scenes", before the state's own, which are drawn over it), and each scene
     keeps only what is its own:

       <scenes one="room" many="rooms">
         <scene name="room1"><ways> <variables> <map name="board"><row>s <conditions>

     - A number named as the scene is (bests.room1 in room1), in every scene, is
       said as one thing: bests.@scene.
     - Conditions that are those of a scene before it are said so:
       <conditions like="room1" />.
     - A thing that only looks different in each has a look for each, named as the
       scene is, and shows that one (<group name="raiders" looks="scenes">).
     - One that waits in some and is ready in others is ready, and the scene says
       what waits in it: <waiting object="more" />.
     - A thing that is not the same in every scene leaves the scenes as they were,
       with its name (<scenes apart="ridge">), for the list of gaps. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:template match="@* | node()" mode="together">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="together" /></xsl:copy>
  </xsl:template>

  <!-- bests.@scene -->
  <xsl:template match="scene//*[not(*)]/text() | scene//@variable" mode="together">
    <xsl:variable name="scene" select="ancestor::scene/@name" />
    <xsl:variable name="text" select="normalize-space(.)" />
    <xsl:variable name="owner" select="substring($text, 1, string-length($text) - string-length($scene) - 1)" />
    <xsl:variable name="its" select="../@object[name(current()) = 'variable']" />
    <xsl:variable name="numbers" select="//objects//*[@name = $owner and $text = concat($owner, '.', $scene) or @name = $its and $text = $scene]/variables" />
    <xsl:variable name="said">
      <xsl:choose>
        <xsl:when test="not($numbers) or ancestor::scenes/scene[not(@name = $numbers/variable/@name)]"><xsl:value-of select="." /></xsl:when>
        <xsl:when test="$its">@scene</xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($owner, '.@scene')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="self::text()"><xsl:value-of select="$said" /></xsl:when>
      <xsl:otherwise><xsl:attribute name="variable"><xsl:value-of select="$said" /></xsl:attribute></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="state[scenes]" mode="together">
    <xsl:variable name="made"><xsl:apply-templates select="scenes/scene" mode="as-said" /></xsl:variable>
    <xsl:variable name="scenes" select="exsl:node-set($made)/scene" />
    <!-- each thing the first time its name is met, and whether all have it so -->
    <xsl:variable name="found">
      <xsl:for-each select="$scenes/objects/*[not(@name = ../../preceding-sibling::scene/objects/*/@name)]">
        <xsl:variable name="all" select="$scenes/objects/*[@name = current()/@name]" />
        <xsl:variable name="alike"><xsl:call-template name="alike"><xsl:with-param name="things" select="$all" /></xsl:call-template></xsl:variable>
        <xsl:variable name="alike-but-looks">
          <xsl:if test="$alike = 'false'"><xsl:call-template name="alike-but-looks"><xsl:with-param name="things" select="$all" /></xsl:call-template></xsl:if>
        </xsl:variable>
        <xsl:variable name="waits" select="$alike = 'false' and $alike-but-looks != 'true' and $all//*[self::waiting or self::ready]" />
        <xsl:variable name="none-waits"><xsl:if test="$waits"><xsl:apply-templates select="$all" mode="ready" /></xsl:if></xsl:variable>
        <xsl:variable name="ready" select="exsl:node-set($none-waits)/*" />
        <xsl:variable name="ready-alike"><xsl:if test="$waits"><xsl:call-template name="alike"><xsl:with-param name="things" select="$ready" /></xsl:call-template></xsl:if></xsl:variable>
        <xsl:variable name="ready-but-looks"><xsl:if test="$ready-alike = 'false'"><xsl:call-template name="alike-but-looks"><xsl:with-param name="things" select="$ready" /></xsl:call-template></xsl:if></xsl:variable>
        <thing name="{@name}" same="{count($all) = count($scenes) and contains(concat($alike, $alike-but-looks, $ready-alike, $ready-but-looks), 'true')}">
          <xsl:if test="$waits"><xsl:attribute name="waits">apart</xsl:attribute></xsl:if>
          <xsl:copy>
            <xsl:copy-of select="@*" /><xsl:attribute name="in">scenes</xsl:attribute>
            <xsl:choose>
              <xsl:when test="$alike-but-looks = 'true' or $ready-but-looks = 'true'">
                <xsl:attribute name="looks">scenes</xsl:attribute>
                <xsl:for-each select="$all"><sprite name="{ancestor::scene/@name}"><xsl:copy-of select="sprite/*" /></sprite></xsl:for-each>
                <xsl:copy-of select="$ready[1]/*[not(self::sprite)] | *[not($waits)][not(self::sprite)]" />
              </xsl:when>
              <xsl:when test="$waits"><xsl:copy-of select="$ready[1]/*" /></xsl:when>
              <xsl:otherwise><xsl:copy-of select="*[not(self::row and parent::map)]" /></xsl:otherwise>
            </xsl:choose>
          </xsl:copy>
        </thing>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="things" select="exsl:node-set($found)/thing" />
    <xsl:copy>
      <xsl:apply-templates select="@*" mode="together" />
      <xsl:choose>
        <xsl:when test="$things[@same = 'false']">
          <xsl:apply-templates select="*[not(self::scenes)]" mode="together" />
          <scenes apart="{$things[@same = 'false'][1]/@name}" />
        </xsl:when>
        <xsl:otherwise>
          <objects>
            <xsl:copy-of select="$things/*" />
            <xsl:apply-templates select="objects/*" mode="together" />
          </objects>
          <xsl:variable name="stem" select="translate($scenes[1]/@name, '0123456789', '')" />
          <xsl:variable name="one">
            <xsl:choose>
              <xsl:when test="$stem != '' and not($scenes[translate(@name, '0123456789', '') != $stem]) and not((//objects//*[self::object or self::group or self::member or self::map] | /game/variables/variable | /game/styles/style)/@name[. = $stem or . = concat($stem, 's')])"><xsl:value-of select="$stem" /></xsl:when>
              <xsl:otherwise>scene</xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <scenes one="{$one}" many="{$one}s">
            <xsl:for-each select="$scenes">
              <xsl:copy>
                <xsl:copy-of select="@* | *[not(self::objects or self::conditions)]" />
                <xsl:for-each select="objects/*[@name = $things[@waits]/@name]/descendant-or-self::*[self::object or self::group][not(group)][ancestor-or-self::*[waiting or ready][1]/waiting]"><waiting object="{@name}" /></xsl:for-each>
                <xsl:for-each select="objects/map"><map name="{@name}"><xsl:copy-of select="row" /></map></xsl:for-each>
                <xsl:for-each select="conditions">
                  <xsl:variable name="said"><xsl:apply-templates select="." mode="said" /></xsl:variable>
                  <xsl:variable name="like">
                    <xsl:for-each select="../preceding-sibling::scene/conditions">
                      <xsl:variable name="other"><xsl:apply-templates select="." mode="said" /></xsl:variable>
                      <xsl:if test="string($other) = string($said)"><xsl:value-of select="concat(../@name, ' ')" /></xsl:if>
                    </xsl:for-each>
                  </xsl:variable>
                  <xsl:choose>
                    <xsl:when test="string($like) != ''"><conditions like="{substring-before($like, ' ')}" /></xsl:when>
                    <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
                  </xsl:choose>
                </xsl:for-each>
              </xsl:copy>
            </xsl:for-each>
          </scenes>
          <xsl:apply-templates select="*[not(self::objects or self::scenes)]" mode="together" />
        </xsl:otherwise>
      </xsl:choose>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="scene" mode="as-said"><xsl:copy><xsl:apply-templates select="@* | *" mode="together" /></xsl:copy></xsl:template>

  <!-- Things as they are when nothing in them waits. -->
  <xsl:template match="@* | node()" mode="ready"><xsl:copy><xsl:apply-templates select="@* | node()" mode="ready" /></xsl:copy></xsl:template>
  <xsl:template match="*[self::object or self::group][@name]/waiting | *[self::object or self::group][@name]/ready" mode="ready" />

  <!-- Whether they say the same but for how they look, each with one look. -->
  <xsl:template name="alike-but-looks">
    <xsl:param name="things" />
    <xsl:if test="not($things[count(sprite) != 1 or sprite/@name])">
      <xsl:variable name="bare"><xsl:apply-templates select="$things" mode="bare" /></xsl:variable>
      <xsl:call-template name="alike"><xsl:with-param name="things" select="exsl:node-set($bare)/*" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- Whether all of some things say the same. -->
  <xsl:template name="alike">
    <xsl:param name="things" />
    <xsl:variable name="first"><xsl:apply-templates select="$things[1]" mode="said" /></xsl:variable>
    <xsl:variable name="others">
      <xsl:for-each select="$things[position() &gt; 1]">
        <xsl:variable name="other"><xsl:apply-templates select="." mode="said" /></xsl:variable>
        <xsl:if test="string($other) != string($first)">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:value-of select="$others = ''" />
  </xsl:template>
  <xsl:template match="*" mode="bare"><xsl:copy><xsl:copy-of select="@* | *[not(self::sprite)]" /></xsl:copy></xsl:template>

  <!-- All a thing says, as one text, but a map's rows. -->
  <xsl:template match="*" mode="said">
    <xsl:value-of select="concat('&lt;', name())" />
    <xsl:for-each select="@*"><xsl:sort select="name()" /><xsl:value-of select="concat(' ', name(), '=', .)" /></xsl:for-each>
    <xsl:text>&gt;</xsl:text>
    <xsl:apply-templates select="* | text()" mode="said" />
    <xsl:text>&lt;/&gt;</xsl:text>
  </xsl:template>
  <xsl:template match="text()" mode="said"><xsl:value-of select="normalize-space(.)" /></xsl:template>
  <xsl:template match="map/row" mode="said" />
</xsl:stylesheet>
