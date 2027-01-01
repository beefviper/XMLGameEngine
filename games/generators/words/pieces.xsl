<?xml version="1.0" encoding="UTF-8"?>
<!-- pieces.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What takes a piece has all of it written out, with its own changes made, and
     so has a scene made from another. The rule for a change is the one for every
     from= (docs/reference/objects.md, "The one change rule"). The pieces
     themselves then go, but those that are only ever spawned. A member of a piece
     taken by its name is the piece with that member alone; of one piece, those
     that a scene takes are one group.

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
    <xsl:variable name="taken"><xsl:apply-templates select="*" mode="whole-piece" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="taken-together"><xsl:with-param name="list" select="exsl:node-set($taken)/*" /></xsl:call-template></xsl:variable>
    <objects><xsl:call-template name="changed-inside"><xsl:with-param name="list" select="exsl:node-set($list)/*" /><xsl:with-param name="own" select="*[not(@name = exsl:node-set($taken)/*[@taken]//member/@name)]" /></xsl:call-template></objects>
  </xsl:template>
  <xsl:template match="scenes/scene" mode="pieces"><xsl:apply-templates select="." mode="whole-scene" /></xsl:template>

  <!-- A thing with all of the piece it takes. -->
  <xsl:template match="*" mode="whole-piece">
    <xsl:variable name="piece" select="/game/objects/*[@name = current()/@from or not(current()/@from or current()/parent::objects/parent::game) and @name = current()/@name]" />
    <xsl:variable name="member" select="/game/objects//member[not($piece)][@name = current()/@from or not(current()/@from or current()/ancestor::objects/parent::game) and @name = current()/@name][not(ancestor::group/@name = current()/../*[count(. | current()) = 2]/@*[name() = 'name' or name() = 'from'])]" />
    <xsl:choose>
      <xsl:when test="$piece">
        <xsl:variable name="base"><xsl:apply-templates select="$piece" mode="whole-piece" /></xsl:variable>
        <xsl:apply-templates select="." mode="changed"><xsl:with-param name="base" select="exsl:node-set($base)/*" /></xsl:apply-templates>
      </xsl:when>
      <xsl:when test="$member">
        <xsl:variable name="own" select="." />
        <xsl:variable name="group"><xsl:apply-templates select="$member/ancestor::group[last()]" mode="only-member"><xsl:with-param name="member" select="$member" /><xsl:with-param name="own" select="." /></xsl:apply-templates></xsl:variable>
        <xsl:variable name="changes"><group name="{$member/ancestor::group[last()]/@name}" taken="yes"><xsl:copy-of select="*[not(self::sprite or self::animation or self::position or self::velocity)]" /></group></xsl:variable>
        <xsl:variable name="made"><xsl:apply-templates select="exsl:node-set($changes)/group" mode="changed"><xsl:with-param name="base" select="exsl:node-set($group)/*" /></xsl:apply-templates></xsl:variable>
        <xsl:for-each select="exsl:node-set($made)/group">
          <xsl:copy>
            <xsl:copy-of select="@* | node()" />
            <xsl:if test="$groups-of-one and exsl:node-set($changes)/group/*"><before><xsl:copy-of select="$group" /></before><own><xsl:copy-of select="exsl:node-set($changes)/group/*" /></own></xsl:if>
            <!-- for one with rules that others taken with it do not have -->
            <xsl:if test="not($groups-of-one) and $member/parent::group/parent::objects">
              <single>
                <xsl:for-each select="$member/..">
                  <xsl:copy>
                    <xsl:copy-of select="@* | *[not(self::group or self::member)]" />
                    <group single="yes"><xsl:copy-of select="$own/@name" /><xsl:copy-of select="exsl:node-set($made)/group/member/* | $own/*[not(self::sprite or self::animation or self::position or self::velocity)]" /></group>
                  </xsl:copy>
                </xsl:for-each>
              </single>
            </xsl:if>
          </xsl:copy>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise><xsl:copy><xsl:apply-templates select="@* | node()" mode="pieces" /></xsl:copy></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="group" mode="only-member">
    <xsl:param name="member" />
    <xsl:param name="own" />
    <xsl:copy>
      <xsl:copy-of select="@* | *[not(self::group or self::member)]" />
      <xsl:apply-templates select="group[.//member[count(. | $member) = 1]]" mode="only-member"><xsl:with-param name="member" select="$member" /><xsl:with-param name="own" select="$own" /></xsl:apply-templates>
      <xsl:for-each select="member[count(. | $member) = 1]">
        <xsl:variable name="changes"><member name="{$own/@name}"><xsl:copy-of select="$own/*[self::sprite or self::animation or self::position or self::velocity]" /></member></xsl:variable>
        <xsl:apply-templates select="exsl:node-set($changes)/member" mode="changed"><xsl:with-param name="base" select="." /></xsl:apply-templates>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>
  <!-- those taken of one piece, in one group: with rules of their own, an object each in it -->
  <xsl:template name="taken-together">
    <xsl:param name="list" />
    <xsl:variable name="asked" select="//@object" />
    <xsl:for-each select="$list">
      <xsl:variable name="its" select="$list[@taken and @name = current()/@name]" />
      <xsl:choose>
        <xsl:when test="not(@taken)"><xsl:copy-of select="." /></xsl:when>
        <xsl:when test="generate-id() = generate-id($its[1])">
          <xsl:choose>
          <!-- each with more of its own: a group in it for each of those -->
          <xsl:when test="$groups-of-one and $its[2] and $its/own and not($its/group)">
            <xsl:copy>
              <xsl:copy-of select="@*[name() != 'taken'] | $its[own][1]/before/group/*[not(self::member)]" />
              <xsl:for-each select="$its">
                <xsl:choose>
                  <xsl:when test="own"><group name="{member/@name}"><xsl:copy-of select="own/*" /><member><xsl:copy-of select="member/@*[name() != 'name'] | member/*" /></member></group></xsl:when>
                  <xsl:otherwise><xsl:copy-of select="member" /></xsl:otherwise>
                </xsl:choose>
              </xsl:for-each>
            </xsl:copy>
          </xsl:when>
          <xsl:otherwise>
          <xsl:variable name="first"><xsl:apply-templates select="$its[1]/*[not(self::member or self::single)]" mode="as-text" /></xsl:variable>
          <xsl:variable name="others">
            <xsl:for-each select="$its[position() &gt; 1]">
              <xsl:variable name="other"><xsl:apply-templates select="*[not(self::member or self::single)]" mode="as-text" /></xsl:variable>
              <xsl:if test="string($other) != string($first)">x</xsl:if>
            </xsl:for-each>
          </xsl:variable>
          <xsl:variable name="whole"><xsl:call-template name="groups-together"><xsl:with-param name="its" select="$its[$others = '' or not(single)] | $its[$others != '']/single/group" /></xsl:call-template></xsl:variable>
          <xsl:call-template name="group-alone"><xsl:with-param name="group" select="exsl:node-set($whole)/group" /><xsl:with-param name="asked" select="$asked" /></xsl:call-template>
          </xsl:otherwise>
          </xsl:choose>
        </xsl:when>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*" mode="as-text">
    <xsl:value-of select="concat('&lt;', name())" />
    <xsl:for-each select="@*"><xsl:sort select="name()" /><xsl:value-of select="concat(' ', name(), '=', .)" /></xsl:for-each>
    <xsl:text>&gt;</xsl:text><xsl:apply-templates select="node()" mode="as-text" /><xsl:text>&lt;/&gt;</xsl:text>
  </xsl:template>
  <xsl:template match="text()" mode="as-text"><xsl:value-of select="normalize-space(.)" /></xsl:template>

  <!-- The same group several times, each with some of its members: with all of them. -->
  <xsl:template name="groups-together">
    <xsl:param name="its" />
    <group>
      <xsl:copy-of select="$its[1]/@*[name() != 'taken'] | $its[1]/*[not(self::group or self::member or self::before or self::own or self::single)] | $its/member" />
      <xsl:for-each select="$its/group">
        <xsl:variable name="same" select="$its/group[@name = current()/@name]" />
        <xsl:if test="generate-id() = generate-id($same[1])"><xsl:call-template name="groups-together"><xsl:with-param name="its" select="$same" /></xsl:call-template></xsl:if>
      </xsl:for-each>
    </group>
  </xsl:template>
  <!-- One left with nothing but a single group in it is that group. -->
  <xsl:template name="group-alone">
    <xsl:param name="group" />
    <xsl:param name="asked" />
    <xsl:variable name="inner" select="$group/group[not($group/member or $group/group[2] or @name = $asked)]" />
    <xsl:choose>
      <xsl:when test="$inner">
        <xsl:variable name="own">
          <group>
            <xsl:copy-of select="$inner/@*" /><xsl:copy-of select="$group/@name" />
            <xsl:for-each select="$inner"><xsl:call-template name="sprites"><xsl:with-param name="outer" select="$group" /></xsl:call-template></xsl:for-each>
            <xsl:copy-of select="$inner/*[not(self::sprite)]" />
          </group>
        </xsl:variable>
        <xsl:variable name="base"><group><xsl:copy-of select="$group/@* | $group/*[not(self::group)]" /></group></xsl:variable>
        <xsl:variable name="one"><xsl:apply-templates select="exsl:node-set($own)/group" mode="changed"><xsl:with-param name="base" select="exsl:node-set($base)/group" /></xsl:apply-templates></xsl:variable>
        <xsl:call-template name="group-alone"><xsl:with-param name="group" select="exsl:node-set($one)/group" /><xsl:with-param name="asked" select="$asked" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:copy-of select="$group" /></xsl:otherwise>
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
          <xsl:when test="self::tie">
            <xsl:copy>
              <xsl:copy-of select="@* | $same/@*" />
              <xsl:copy-of select="$same/*" />
              <xsl:copy-of select="(pin | rod | spring | rope)[not($same/*[self::pin or self::rod or self::spring or self::rope])]" />
              <xsl:copy-of select="from[not($same/from)] | to[not($same/to)] | holds[not($same/holds)]" />
            </xsl:copy>
          </xsl:when>
          <xsl:when test="self::variables or self::actions or self::timers or self::ways or self::conditions">
            <xsl:copy>
              <xsl:copy-of select="@* | $same/@*" />
              <xsl:call-template name="by-name"><xsl:with-param name="base" select="*" /><xsl:with-param name="own" select="$same/*" /></xsl:call-template>
            </xsl:copy>
          </xsl:when>
          <xsl:when test="self::collisions">
            <xsl:copy>
              <xsl:copy-of select="@* | $same/@*" />
              <xsl:copy-of select="*[not(self::hitbox and @name = $same/hitbox/@name)]" /><!-- another of that name instead -->
              <xsl:copy-of select="$same/*" />
            </xsl:copy>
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
              or self::timers or self::ways or self::conditions or self::collisions or self::tie">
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
    <xsl:variable name="parts" select="$own[not(@from)][@name = $list//*[self::group or self::member][not(@name = ancestor::*[last()]/@name)]/@name]" /><!-- a map may hold a group named as it is -->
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
          <xsl:variable name="taken">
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
          <xsl:variable name="list"><xsl:call-template name="taken-together"><xsl:with-param name="list" select="exsl:node-set($taken)/*" /></xsl:call-template></xsl:variable>
          <objects><xsl:call-template name="changed-inside"><xsl:with-param name="list" select="exsl:node-set($list)/*" /><xsl:with-param name="own" select="$objects[not(@name = exsl:node-set($taken)/*[@taken]//member/@name)]" /></xsl:call-template></objects>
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
