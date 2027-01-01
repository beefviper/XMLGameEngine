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
     - A thing that only starts elsewhere in each, or goes another way, has that as
       a number of the scene: <variable name="cup-x">, "junk-velocity-y".
     - One that waits in some and is ready in others is ready, and the scene says
       what waits in it: <waiting object="more" />.
     - One that some scenes do not have waits in those.
     - A group that is another in each is a group of groups, one a scene, named
       as the scene is (moths: wave1-moths, wave2-moths; each only="wave1"), and
       what a scene does not have waits in it.
     - Scenes that are gone back to, each as it was left (no <reset way=> before
       the <enter way=>), are rooms: <scenes
       rooms="yes">. A thing in several is one thing only when nothing in play changes
       it, and each says what it has: <has object="lamp" />. One that goes on in
       each on its own is a group with a member a room (rat: cellar-rat, attic-rat).
       What stands on the tiles of a room is made again as it is entered, so that it
       may have a look for each. (Where each is always started again as it is entered, and
       the target writes that as one, $enters-afresh, they are no rooms.)
       Members of one name in several rooms have the room's before it.
       One that goes on in each as it was there is a group with one a room (rat:
       floor1-rat, floor2-rat), and a group of which each room has others is one.
     - Any other thing that is not the same in every scene leaves the scenes as
       they were, with its name (<scenes apart="ridge">), for the list of gaps. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- whether the target writes <reset way="..." /><enter way="..." /> as one: its own
       stylesheet says true() -->
  <xsl:variable name="enters-afresh" select="false()" />
  <!-- pieces taken one by one, each with more of its own, are a group each (pieces.xsl);
       if not, they are one, those that differ in it apart -->
  <xsl:variable name="groups-of-one" select="false()" />

  <!-- What goes on in the order the scenes are written is said by a way of each, before
       they are laid together: <enter><next /> is <enter way="next">, and every scene but
       the last has that way. <reset><current /> is by a way each has to itself. A plain
       <number> is the name of that scene; one worked out as the game runs stays, and is
       told by what it says (numbered="first.room"). -->
  <xsl:template match="@* | node()" mode="ordered">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="ordered" /></xsl:copy>
  </xsl:template>
  <!-- next, or scene-next where the game has a way so called -->
  <xsl:template match="next | previous | current" mode="way-name"><xsl:if test="//way/@name = name()">scene-</xsl:if><xsl:value-of select="name()" /></xsl:template>
  <xsl:template match="*[(self::enter or self::reset) and (next or previous or current)]" mode="ordered">
    <xsl:copy>
      <xsl:attribute name="way"><xsl:apply-templates select="next | previous | current" mode="way-name" /></xsl:attribute>
      <xsl:apply-templates select="otherwise" mode="ordered" />
    </xsl:copy>
  </xsl:template>
  <xsl:template match="*[(self::enter or self::reset) and number]" mode="ordered">
    <xsl:variable name="named" select="//scenes/scene[count(preceding-sibling::scene) + 1 = number(current()/number)]/@name" />
    <xsl:copy>
      <xsl:choose>
        <xsl:when test="$named"><xsl:attribute name="scene"><xsl:value-of select="$named" /></xsl:attribute></xsl:when>
        <xsl:otherwise><xsl:attribute name="numbered"><xsl:value-of select="normalize-space(number)" /></xsl:attribute><xsl:apply-templates mode="ordered" /></xsl:otherwise>
      </xsl:choose>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="scenes/scene" mode="ordered">
    <xsl:variable name="next" select="following-sibling::scene[1]" />
    <xsl:variable name="previous" select="preceding-sibling::scene[1]" />
    <xsl:variable name="said" select="//enter | //reset" />
    <xsl:variable name="ways">
      <xsl:if test="$next"><xsl:for-each select="($said/next)[1]"><way scene="{$next/@name}"><xsl:attribute name="name"><xsl:apply-templates select="." mode="way-name" /></xsl:attribute></way></xsl:for-each></xsl:if>
      <xsl:if test="$previous"><xsl:for-each select="($said/previous)[1]"><way scene="{$previous/@name}"><xsl:attribute name="name"><xsl:apply-templates select="." mode="way-name" /></xsl:attribute></way></xsl:for-each></xsl:if>
      <xsl:variable name="this" select="@name" />
      <xsl:for-each select="($said/current)[1]"><way scene="{$this}"><xsl:attribute name="name"><xsl:apply-templates select="." mode="way-name" /></xsl:attribute></way></xsl:for-each>
    </xsl:variable>
    <xsl:copy>
      <xsl:apply-templates select="@*" mode="ordered" />
      <xsl:if test="ways or exsl:node-set($ways)/way"><ways><xsl:copy-of select="ways/way | exsl:node-set($ways)/way" /></ways></xsl:if>
      <xsl:apply-templates select="node()[not(self::ways)]" mode="ordered" />
    </xsl:copy>
  </xsl:template>
  <!-- a number of a scene's own: that scene's place -->
  <xsl:template match="scene/variables//scene" mode="ordered"><xsl:value-of select="count(ancestor::scene/preceding-sibling::scene) + 1" /></xsl:template>

  <xsl:template match="@* | node()" mode="together">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="together" /></xsl:copy>
  </xsl:template>

  <!-- bests.@scene -->
  <xsl:template match="scene//*[not(*)]/text() | scene//@variable" mode="together">
    <xsl:variable name="scene" select="ancestor::scene/@name" />
    <xsl:variable name="text" select="normalize-space(.)" />
    <xsl:variable name="owner" select="substring($text, 1, string-length($text) - string-length($scene) - 1)" />
    <xsl:variable name="its" select="../@object[name(current()) = 'variable']" />
    <xsl:variable name="numbers" select="(/)[$text = $scene or $text = concat($owner, '.', $scene)]//objects//*[@name = $owner and $text = concat($owner, '.', $scene) or @name = $its and $text = $scene]/variables" />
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
    <xsl:variable name="game" select="/" />
    <!-- a scene that starts again as it is entered is not left as it was -->
    <xsl:variable name="afresh" select="$enters-afresh and not(//enter[not(@way = preceding-sibling::reset[1]/@way or @scene = preceding-sibling::reset[1]/@scene or @numbered = preceding-sibling::reset[1]/@numbered)])" />
    <xsl:variable name="each-as-said"><xsl:apply-templates select="scenes/scene" mode="as-said" /></xsl:variable>
    <xsl:variable name="as-said"><xsl:choose>
      <xsl:when test="$afresh"><xsl:apply-templates select="exsl:node-set($each-as-said)/*" mode="as-many" /></xsl:when>
      <xsl:otherwise><xsl:copy-of select="$each-as-said" /></xsl:otherwise>
    </xsl:choose></xsl:variable>
    <xsl:variable name="gone-back-to" select="boolean(scenes/scene/ways/way[@name = (../..//enter | ../../../..//enter[not(ancestor::scene)])/@way][not(@scene = (../.. | ../../following-sibling::scene)/@name)] | .//enter[@scene][not(@scene = ancestor::scene/following-sibling::scene/@name | ancestor::scene/@name)] | //enter[@numbered])" />
    <xsl:variable name="as-left" select="scenes/scene//enter | ..//enter[not(ancestor::scene)]" />
    <xsl:variable name="rooms" select="$gone-back-to and not($afresh) and ($enters-afresh or $as-left[not(preceding-sibling::*[1][self::reset]/@way = @way or preceding-sibling::*[1][self::reset]/@scene = @scene or preceding-sibling::*[1][self::reset]/@numbered = @numbered)])" />
    <xsl:variable name="numbers"><xsl:apply-templates select="exsl:node-set($as-said)/scene[not($rooms)]/objects/*[not(@name = ../../preceding-sibling::scene/objects/*/@name)]" mode="numbers-apart" /></xsl:variable>
    <xsl:variable name="made"><xsl:apply-templates select="exsl:node-set($as-said)/scene" mode="numbered"><xsl:with-param name="numbers" select="exsl:node-set($numbers)/number" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="scenes" select="exsl:node-set($made)/scene" />
    <!-- each thing the first time its name is met, and whether all have it so -->
    <xsl:variable name="found">
      <xsl:for-each select="$scenes/objects/*[not(@name = ../../preceding-sibling::scene/objects/*/@name)]">
        <xsl:variable name="all" select="$scenes/objects/*[@name = current()/@name]" />
        <xsl:variable name="alike-now"><xsl:call-template name="alike"><xsl:with-param name="things" select="$all" /></xsl:call-template></xsl:variable>
        <!-- in each room it goes on as it was there -->
        <xsl:variable name="changes" select="$rooms and $all[2] and boolean($all//*[self::velocity or self::acceleration or self::actions or self::timers or self::variables or self::waiting or self::animation or self::cells]
            | $all//collision//*[self::die or self::become or self::move or self::bounce or self::stick or self::carry or self::reset or self::despawn or self::off]
            | $all/descendant-or-self::*[@name = $game//@object[parent::die or parent::become or parent::reset or parent::reveal or parent::despawn or parent::trigger]]
            | $all/descendant-or-self::*[@name or @class][(@name | @class) = $game//collision[carry]/@*])" />
        <xsl:variable name="alike"><xsl:choose><xsl:when test="$changes">false</xsl:when><xsl:otherwise><xsl:value-of select="$alike-now" /></xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:variable name="alike-but-looks">
          <xsl:if test="$alike = 'false' and (not($rooms) or $all/@copies and not($changes))"><xsl:call-template name="alike-but-looks"><xsl:with-param name="things" select="$all" /></xsl:call-template></xsl:if>
        </xsl:variable>
        <xsl:variable name="waits" select="$alike = 'false' and $alike-but-looks != 'true' and not($rooms) and $all//*[self::waiting or self::ready]" />
        <xsl:variable name="none-waits"><xsl:if test="$waits"><xsl:apply-templates select="$all" mode="ready" /></xsl:if></xsl:variable>
        <xsl:variable name="ready" select="exsl:node-set($none-waits)/*" />
        <xsl:variable name="ready-alike"><xsl:if test="$waits"><xsl:call-template name="alike"><xsl:with-param name="things" select="$ready" /></xsl:call-template></xsl:if></xsl:variable>
        <xsl:variable name="ready-but-looks"><xsl:if test="$ready-alike = 'false'"><xsl:call-template name="alike-but-looks"><xsl:with-param name="things" select="$ready" /></xsl:call-template></xsl:if></xsl:variable>
        <xsl:variable name="same" select="contains(concat($alike, $alike-but-looks, $ready-alike, $ready-but-looks), 'true')" />
        <xsl:variable name="split" select="not($same) and not($all[not(self::group)])" />
        <!-- one a room, or some of a group's -->
        <xsl:variable name="each" select="$enters-afresh and $rooms and $all[2] and not($all[not(self::object)]) and $alike = 'false'" />
        <xsl:variable name="without-members"><xsl:if test="$enters-afresh and $rooms and $split"><xsl:apply-templates select="$all" mode="no-members" /></xsl:if></xsl:variable>
        <xsl:variable name="some-alike"><xsl:if test="$enters-afresh and $rooms and $split and not($all[not(member) or columns or rows])"><xsl:call-template name="alike"><xsl:with-param name="things" select="exsl:node-set($without-members)/*" /></xsl:call-template></xsl:if></xsl:variable>
        <xsl:variable name="some" select="$some-alike = 'true' and not($all/member[not(@name)]) and count($all/member) = count($all/member[not(@name = ../../../preceding-sibling::scene/objects/group/member/@name)])" />
        <!-- one thing in several rooms goes on in each on its own: a member a room -->
        <xsl:variable name="bare-of-place"><xsl:if test="not($enters-afresh) and $rooms and $all[2] and not($all[not(self::object)]) and ($changes or not($same))"><xsl:apply-templates select="$all" mode="bare-of-place" /></xsl:if></xsl:variable>
        <xsl:variable name="one-a-room"><xsl:if test="exsl:node-set($bare-of-place)/*"><xsl:call-template name="alike"><xsl:with-param name="things" select="exsl:node-set($bare-of-place)/*" /></xsl:call-template></xsl:if></xsl:variable>
        <xsl:variable name="members" select="$one-a-room = 'true'" />
        <thing name="{@name}" same="{$each or $split or $members or $same and (count($all) = count($scenes) or not(self::map)) and not($changes and $all[not(self::group)])}">
          <xsl:if test="$waits and not($split)"><xsl:attribute name="waits">apart</xsl:attribute></xsl:if>
          <xsl:if test="$some"><xsl:attribute name="some">yes</xsl:attribute></xsl:if>
          <xsl:choose>
          <xsl:when test="$some">
            <group in="scenes"><xsl:copy-of select="@* | *[not(self::member)] | $all/member" /></group>
          </xsl:when>
          <xsl:when test="$each">
            <xsl:for-each select="$all"><only name="{ancestor::scene/@name}-{@name}" /></xsl:for-each>
            <!-- what they all say so is said once -->
            <xsl:variable name="shared">
              <xsl:for-each select="*">
                <xsl:variable name="its" select="$all/*[name() = name(current())]" />
                <xsl:variable name="its-alike"><xsl:call-template name="alike"><xsl:with-param name="things" select="$its" /></xsl:call-template></xsl:variable>
                <xsl:if test="count($its) = count($all) and $its-alike = 'true' or self::sprite[@name]"><xsl:value-of select="concat(' ', name(), ' ')" /></xsl:if>
              </xsl:for-each>
            </xsl:variable>
            <group in="scenes">
              <xsl:copy-of select="@* | *[contains($shared, concat(' ', name(), ' '))]" />
              <xsl:for-each select="$all">
                <member name="{ancestor::scene/@name}-{@name}"><xsl:copy-of select="*[not(contains($shared, concat(' ', name(), ' ')))]" /></member>
              </xsl:for-each>
            </group>
          </xsl:when>
          <xsl:when test="$split">
            <xsl:for-each select="$all">
              <only name="{ancestor::scene/@name}-{@name}" />
            </xsl:for-each>
            <group name="{@name}" in="scenes">
              <xsl:variable name="class" select="$all[1]/@class[not($all[string(@class) != string($all[1]/@class)])]" />
              <xsl:copy-of select="$class" />
              <!-- the rules they all begin with are said once -->
              <xsl:variable name="shared"><xsl:call-template name="rules-alike"><xsl:with-param name="things" select="$all" /></xsl:call-template></xsl:variable>
              <xsl:if test="$shared &gt; 0 and not($all/collisions/*[not(self::collision)])"><collisions><xsl:copy-of select="collisions/collision[position() &lt;= $shared]" /></collisions></xsl:if>
              <xsl:variable name="rest" select="$shared * not($all/collisions/*[not(self::collision)])" />
              <!-- and the actions, where all have the same -->
              <xsl:variable name="actions-alike"><xsl:if test="count($all/actions) = count($all)"><xsl:call-template name="alike"><xsl:with-param name="things" select="$all/actions" /></xsl:call-template></xsl:if></xsl:variable>
              <xsl:if test="$actions-alike = 'true'"><xsl:copy-of select="actions" /></xsl:if>
              <xsl:for-each select="$all">
                <group name="{ancestor::scene/@name}-{@name}" only="{ancestor::scene/@name}">
                  <xsl:copy-of select="@*[name() != 'name' and not(name() = 'class' and $class)]" />
                  <xsl:apply-templates select="*[not(self::collisions or self::member or self::actions and $actions-alike = 'true')]" mode="of-one-scene" />
                  <xsl:variable name="scene" select="ancestor::scene/@name" />
                  <xsl:for-each select="member">
                    <xsl:copy>
                      <!-- a name it was only taken by from a piece says nothing more -->
                      <xsl:variable name="asked" select="$game//@object[. = current()/@name] | $game//@variable[starts-with(., concat(current()/@name, '.'))] | $game//text()[starts-with(normalize-space(.), concat(current()/@name, '.'))] | current()[not(../member[3]) or ../member/*[not(self::position or self::velocity)]]" />
                      <xsl:copy-of select="@*[name() != 'name' or $asked]" />
                      <xsl:if test="$asked and @name = $all[count(. | current()/..) = 2]/member/@name"><xsl:attribute name="name"><xsl:value-of select="concat($scene, '-', @name)" /></xsl:attribute></xsl:if>
                      <xsl:copy-of select="node()" />
                    </xsl:copy>
                  </xsl:for-each>
                  <xsl:for-each select="collisions[not($rest &gt; 0) or collision[position() &gt; $rest]]"><collisions><xsl:copy-of select="@* | *[position() &gt; $rest]" /></collisions></xsl:for-each>
                </group>
              </xsl:for-each>
            </group>
          </xsl:when>
          <xsl:when test="$members">
            <xsl:variable name="looks-alike"><xsl:call-template name="alike"><xsl:with-param name="things" select="$all/sprite" /></xsl:call-template></xsl:variable>
            <xsl:for-each select="$all"><only name="{ancestor::scene/@name}-{@name}" /></xsl:for-each>
            <group name="{@name}" in="scenes">
              <xsl:copy-of select="@class | *[not(self::position or self::velocity or self::sprite and $looks-alike = 'false')]" />
              <xsl:for-each select="$all">
                <member name="{ancestor::scene/@name}-{@name}" only="{ancestor::scene/@name}">
                  <xsl:copy-of select="sprite[$looks-alike = 'false']" />
                  <xsl:apply-templates select="position | velocity" mode="own" />
                </member>
              </xsl:for-each>
            </group>
          </xsl:when>
          <xsl:otherwise>
          <xsl:copy>
            <xsl:copy-of select="@*" /><xsl:attribute name="in">scenes</xsl:attribute>
            <xsl:if test="count($all) = 1 and count($scenes) &gt; 1"><xsl:attribute name="only"><xsl:value-of select="../../@name" /></xsl:attribute></xsl:if>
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
          </xsl:otherwise>
          </xsl:choose>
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
            <xsl:copy-of select="$things/*[not(self::only)]" />
            <xsl:apply-templates select="objects/*" mode="together" />
          </objects>
          <xsl:variable name="stem" select="translate($scenes[1]/@name, '0123456789', '')" />
          <xsl:variable name="one">
            <xsl:choose>
              <xsl:when test="$stem != '' and not($scenes[translate(@name, '0123456789', '') != $stem]) and not((//objects//*[self::object or self::group or self::member or self::map] | /game/variables/variable | /game/styles/style)/@name[. = $stem or . = concat($stem, 's')])"><xsl:value-of select="$stem" /></xsl:when>
              <xsl:when test="$rooms and not((//objects//*[self::object or self::group or self::member or self::map] | /game/variables/variable | /game/styles/style)/@name[. = 'room' or . = 'rooms'])">room</xsl:when>
              <xsl:otherwise>scene</xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <scenes one="{$one}" many="{$one}s">
            <xsl:if test="$rooms"><xsl:attribute name="rooms">yes</xsl:attribute></xsl:if>
            <xsl:for-each select="$scenes">
              <xsl:copy>
                <xsl:copy-of select="@* | *[not(self::objects or self::conditions)]" />
                <xsl:for-each select="objects/*[@name = $things[@waits]/@name]/descendant-or-self::*[self::object or self::group][not(group)][ancestor-or-self::*[waiting or ready][1]/waiting]"><waiting object="{@name}" /></xsl:for-each>
                <xsl:variable name="scene" select="." />
                <xsl:if test="$rooms"><xsl:for-each select="objects/*[not(@name = $things[@some]/@name)] | objects/*[@name = $things[@some]/@name]/member">
                  <has>
                    <xsl:attribute name="object"><xsl:if test="$things[@name = current()/@name]/only"><xsl:value-of select="concat($scene/@name, '-')" /></xsl:if><xsl:value-of select="@name" /></xsl:attribute>
                  </has>
                </xsl:for-each></xsl:if>
                <xsl:for-each select="$things[not($rooms)][not(only)][not(@name = $scene/objects/*/@name)]/*/descendant-or-self::*[self::object or self::group][not(group)]"><waiting object="{@name}" /></xsl:for-each>
                <xsl:for-each select="$things[not($rooms)]/only[not(starts-with(@name, concat($scene/@name, '-')))]"><waiting object="{@name}" /></xsl:for-each>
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
  <!-- treasure.height, in what has another name now, is cellar-treasure.height -->
  <xsl:template match="@* | node()" mode="own"><xsl:copy><xsl:apply-templates select="@* | node()" mode="own" /></xsl:copy></xsl:template>
  <xsl:template match="objects/object/*//text()" mode="own">
    <xsl:variable name="name" select="ancestor::object[last()]/@name" />
    <xsl:choose>
      <xsl:when test="starts-with(normalize-space(.), concat($name, '.'))"><xsl:value-of select="concat(ancestor::scene/@name, '-', normalize-space(.))" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="." /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="scene" mode="as-said"><xsl:copy><xsl:apply-templates select="@* | *" mode="together" /></xsl:copy></xsl:template>

  <!-- of what stands on tiles, as many as the scene with the most has, and some of
       them are left over in the others: most="yes" -->
  <xsl:template match="@* | node()" mode="as-many"><xsl:copy><xsl:apply-templates select="@* | node()" mode="as-many" /></xsl:copy></xsl:template>
  <xsl:template match="group[@map]/@many" mode="as-many">
    <xsl:variable name="its" select="../@char" />
    <xsl:variable name="map" select="../@map" />
    <xsl:variable name="all" select="ancestor::scene/../scene/objects//group[@map = $map and @char = $its]/@many" />
    <xsl:attribute name="many"><xsl:for-each select="$all"><xsl:sort data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="." /></xsl:if></xsl:for-each></xsl:attribute>
    <xsl:if test="$all[. != current()]"><xsl:attribute name="most">yes</xsl:attribute></xsl:if>
  </xsl:template>

  <!-- The numbers a thing starts with that are not the same in every scene, if with
       them named (<number of="junk" word="velocity" way="y">) it says the same in
       each, but for its look and whether it waits. -->
  <xsl:template match="objects/*" mode="numbers-apart">
    <xsl:variable name="all" select="../../../scene/objects/*[@name = current()/@name]" />
    <xsl:variable name="numbers">
      <xsl:for-each select="$all[self::object or self::group]/position/x[1] | $all[self::object or self::group]/position/y[1] | $all[self::object or self::group]/velocity/x[1] | $all[self::object or self::group]/velocity/y[1]">
        <number of="{../../@name}" word="{name(..)}" way="{name()}" />
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="apart">
      <xsl:for-each select="exsl:node-set($numbers)/number">
        <xsl:variable name="its" select="$all/*[name() = current()/@word]/*[name() = current()/@way]" />
        <xsl:variable name="alike"><xsl:call-template name="alike"><xsl:with-param name="things" select="$its" /></xsl:call-template></xsl:variable>
        <xsl:if test="not(preceding-sibling::number[@word = current()/@word and @way = current()/@way]) and (count($its) != count($all) or $alike = 'false') and not($its[@* or */descendant-or-self::*[not(self::value or self::add or self::subtract or self::multiply or self::divide)]])">
          <xsl:copy-of select="." />
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="$apart != '' or exsl:node-set($apart)/number">
      <xsl:variable name="named"><xsl:apply-templates select="$all" mode="numbered"><xsl:with-param name="numbers" select="exsl:node-set($apart)/number" /></xsl:apply-templates></xsl:variable>
      <xsl:variable name="ready"><xsl:apply-templates select="exsl:node-set($named)/*" mode="ready" /></xsl:variable>
      <xsl:variable name="alike"><xsl:call-template name="alike"><xsl:with-param name="things" select="exsl:node-set($ready)/*" /></xsl:call-template></xsl:variable>
      <xsl:variable name="alike-but-looks"><xsl:call-template name="alike-but-looks"><xsl:with-param name="things" select="exsl:node-set($ready)/*" /></xsl:call-template></xsl:variable>
      <xsl:if test="$alike = 'true' or $alike-but-looks = 'true'"><xsl:copy-of select="$apart" /></xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template match="number" mode="number-name"><xsl:value-of select="concat(@of, substring('-velocity', 1, 9 * (@word = 'velocity')), '-', @way)" /></xsl:template>

  <!-- A scene with those numbers its own, and its things naming them. -->
  <xsl:template match="@* | node()" mode="numbered">
    <xsl:param name="numbers" />
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="numbered"><xsl:with-param name="numbers" select="$numbers" /></xsl:apply-templates></xsl:copy>
  </xsl:template>
  <xsl:template match="scene" mode="numbered">
    <xsl:param name="numbers" />
    <xsl:variable name="scene" select="." />
    <xsl:copy>
      <xsl:copy-of select="@* | *[not(self::objects or self::variables)]" />
      <xsl:variable name="its" select="$numbers[@of = $scene/objects/*/@name]" />
      <xsl:if test="variables or $its">
        <variables>
          <xsl:copy-of select="variables/*" />
          <xsl:for-each select="$its">
            <xsl:sort select="concat(@of, ' ', @word, ' ', @way)" />
            <xsl:variable name="said" select="$scene/objects/*[@name = current()/@of]/*[name() = current()/@word]/*[name() = current()/@way]" />
            <variable>
              <xsl:attribute name="name"><xsl:apply-templates select="." mode="number-name" /></xsl:attribute>
              <xsl:copy-of select="$said/node()" /><xsl:if test="not($said)">0</xsl:if>
            </variable>
          </xsl:for-each>
        </variables>
      </xsl:if>
      <xsl:apply-templates select="objects" mode="numbered"><xsl:with-param name="numbers" select="$numbers" /></xsl:apply-templates>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="object[@name] | group[@name]" mode="numbered">
    <xsl:param name="numbers" />
    <xsl:variable name="its" select="$numbers[@of = current()/@name]" />
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:choose>
        <xsl:when test="$its and not(ancestor::group)">
          <xsl:variable name="thing" select="." />
          <xsl:for-each select="$its[not(@word = preceding-sibling::number[@of = $thing/@name]/@word)]">
            <xsl:variable name="word" select="@word" />
            <xsl:element name="{$word}">
              <xsl:copy-of select="$thing/*[name() = $word]/@*" />
              <xsl:choose>
                <xsl:when test="$its[@word = $word][@way = 'x']"><x><xsl:apply-templates select="$its[@word = $word][@way = 'x']" mode="number-name" /></x></xsl:when>
                <xsl:otherwise><xsl:copy-of select="$thing/*[name() = $word]/x" /></xsl:otherwise>
              </xsl:choose>
              <xsl:choose>
                <xsl:when test="$its[@word = $word][@way = 'y']"><y><xsl:apply-templates select="$its[@word = $word][@way = 'y']" mode="number-name" /></y></xsl:when>
                <xsl:otherwise><xsl:copy-of select="$thing/*[name() = $word]/y" /></xsl:otherwise>
              </xsl:choose>
            </xsl:element>
          </xsl:for-each>
          <xsl:copy-of select="*[not(name() = $its/@word)]" />
        </xsl:when>
        <xsl:otherwise><xsl:copy-of select="node()" /></xsl:otherwise>
      </xsl:choose>
    </xsl:copy>
  </xsl:template>

  <!-- Things as they are when nothing in them waits. -->
  <xsl:template match="@* | node()" mode="ready"><xsl:copy><xsl:apply-templates select="@* | node()" mode="ready" /></xsl:copy></xsl:template>
  <xsl:template match="*[(self::object or self::group) and @name]/waiting | *[(self::object or self::group) and @name]/ready" mode="ready" />

  <!-- How many rules all of some things begin with. -->
  <xsl:template name="rules-alike">
    <xsl:param name="things" />
    <xsl:param name="from" select="0" />
    <xsl:variable name="next" select="$things/collisions/collision[position() = $from + 1]" />
    <xsl:variable name="alike"><xsl:if test="count($next) = count($things)"><xsl:call-template name="alike"><xsl:with-param name="things" select="$next" /></xsl:call-template></xsl:if></xsl:variable>
    <xsl:choose>
      <xsl:when test="$alike = 'true'"><xsl:call-template name="rules-alike"><xsl:with-param name="things" select="$things" /><xsl:with-param name="from" select="$from + 1" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$from" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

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
  <xsl:template match="*" mode="no-members"><xsl:copy><xsl:copy-of select="@* | *[not(self::member)]" /></xsl:copy></xsl:template>
  <xsl:template match="*" mode="bare-of-place"><xsl:copy><xsl:copy-of select="@* | *[not(self::sprite or self::position or self::velocity)]" /></xsl:copy></xsl:template>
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

  <!-- groups in one scene's group that are in another scene's too: named for the scene -->
  <xsl:template match="@* | node()" mode="of-one-scene"><xsl:copy><xsl:apply-templates select="@* | node()" mode="of-one-scene" /></xsl:copy></xsl:template>
  <xsl:template match="group/@name" mode="of-one-scene">
    <xsl:variable name="scene" select="ancestor::scene" />
    <xsl:attribute name="name">
      <xsl:if test="$scene/../scene[count(. | $scene) = 2]/objects//group[parent::group]/@name = . and not(//@object = .)"><xsl:value-of select="concat($scene/@name, '-')" /></xsl:if>
      <xsl:value-of select="." />
    </xsl:attribute>
  </xsl:template>
</xsl:stylesheet>
