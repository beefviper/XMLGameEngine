<?xml version="1.0" encoding="UTF-8"?>
<!-- rooms.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Rooms (Three Keys), what windows-cpp-shape and web-js-shape share: what of them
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
      <xsl:if test="@*[local-name() != 'name'] or *[not(self::ways or self::variables or self::conditions or self::timers)] or ways/way[@*[not(local-name() = 'name' or local-name() = 'scene')] or node() or not(@scene = $rooms/@name)]
          or variables/variable[@*[local-name() != 'name'] or * or string(number(.)) = 'NaN']">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a room other than its ways to others, its numbers and its tests'" /></xsl:call-template>
      </xsl:if>
      <xsl:apply-templates select="conditions/*" mode="covers" />
    </xsl:for-each>
    <!-- a room's timers: each room the same, every so often while the hero is there -->
    <xsl:variable name="first-timers"><xsl:apply-templates select="room[1]/timers" mode="sign" /></xsl:variable>
    <xsl:for-each select="room[timers][1]">
      <xsl:if test="../room[not(timers)] or timers/timer[@* or not(every) or *[not(self::every or self::reveal or self::play)]]">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('a room', $quote, 's timer other than every so often, revealing and sounding')" /></xsl:call-template>
      </xsl:if>
      <xsl:for-each select="../room[timers]">
        <xsl:variable name="own"><xsl:apply-templates select="timers" mode="sign" /></xsl:variable>
        <xsl:if test="$own != $first-timers">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'rooms with timers of their own, unlike'" /></xsl:call-template>
        </xsl:if>
      </xsl:for-each>
      <xsl:apply-templates select="timers/timer/*[not(self::every)] | timers/timer/every//text()" mode="covers" />
    </xsl:for-each>
  </xsl:template>
  <!-- what a part says, its tags and words in order, so two alike are seen to be -->
  <xsl:template match="*" mode="sign">
    <xsl:value-of select="concat('&lt;', local-name())" />
    <xsl:for-each select="@*"><xsl:value-of select="concat(' ', local-name(), '=', .)" /></xsl:for-each>
    <xsl:text>&gt;</xsl:text>
    <xsl:apply-templates select="node()" mode="sign" />
    <xsl:text>&lt;/&gt;</xsl:text>
  </xsl:template>
  <xsl:template match="text()" mode="sign"><xsl:value-of select="normalize-space(.)" /></xsl:template>
  <xsl:template match="comment()" mode="sign" />

  <!-- covered: a map each room gives its rows, its groups lists of boxes,
       each letter one in the middle of its tile -->
  <xsl:template match="state/objects/map[room]" mode="covers" priority="3">
    <xsl:if test="count(ancestor::state[1] | $played) != 1 or *[not(self::tile or self::position or self::group or self::room)]
        or string(number(tile/width)) = 'NaN' or string(number(tile/height)) = 'NaN' or string(number(position/x)) = 'NaN' or string(number(position/y)) = 'NaN'
        or group[not(@class) or *[not(self::sprite or self::collisions or self::group or self::dark or self::room[not(@*[local-name() != 'name'] or *[not(self::color)])])] or collisions/node() or (@char and group) or not(@char or group) or count(sprite) != 1 or not(sprite/rectangle/color) or sprite/@* or sprite/*[not(self::rectangle)]
          or group[not(@char) or string-length(@char) != 1 or @class or *[not(self::sprite)] or sprite/@* or sprite/*[not(self::rectangle)] or sprite/rectangle/*[not(self::width or self::height)]]]
        or count(room) != count($rooms) or room[@*[local-name() != 'name'] or *[not(self::row)]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a map of the rooms other than lists of boxes, a letter each, each room its rows'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="group/sprite/rectangle/*/text() | group/group/sprite/rectangle/*//text() | group/dark" mode="covers" />
  </xsl:template>

  <!-- covered: a crowd, a group piece whose members the rooms take by
       name: its looks in turn, its rules on meeting a list, a thing, what is
       fired or one another, its actions and timers; each inner group a
       kind, a colour, actions and timers of its own -->
  <xsl:template match="state/objects/group[.//member/room]" mode="covers" priority="5">
    <xsl:if test="count(ancestor::state[1] | $played) != 1 or *[not(self::sprite or self::animation or self::position or self::collisions or self::actions or self::timers or self::group)]
        or sprite[not(@name) or *[not(self::bitmap)] or not(bitmap/@from) or bitmap/node()]
        or animation[@* or *[not(self::seconds or self::frame)] or frame[@*[local-name() != 'sprite'] or not(@sprite = ../../sprite/@name)]]
        or group[@*[not(local-name() = 'name' or (local-name() = 'class' and . = ../../@class))] or *[not(self::sprite or self::actions or self::timers or self::member)] or not(member)]
        or group/sprite[not(@name = ../../sprite/@name) or *[not(self::bitmap)] or bitmap/@* or bitmap/*[not(self::color)]]
        or .//member[@*[local-name() != 'name'] or *[not(self::position or self::room)] or count(room) != 1]
        or (timers | group/timers)/timer[@* or not(every) or *[not(self::every or self::chase or self::trigger)]]
        or collisions/*[not(self::collision)] or collisions/collision[@edge or not(@class or @object) or (@class and @object) or *[not(self::trigger[not(@object)] or self::reverse[not(@* or node())] or self::despawn[@object])]]
        or (actions | group/actions)/action/*[not(self::die[not(@* or node())] or self::inc or self::play or self::condition)]
        or (actions | group/actions)/action/condition[@* or *[not(self::sees or self::aim or self::fire or self::play)] or not(*[1][self::sees] or *[1][self::aim])
          or sees[*[not(self::past)] or past[not(@class) or node()]] or aim[not(lined) or *[not(self::lined)]]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a crowd other than its looks, rules on meeting, actions and timers, each kind a colour, actions and timers'" /></xsl:call-template>
    </xsl:if>
    <xsl:for-each select="collisions/collision/trigger | (timers | group/timers)/timer/trigger">
      <xsl:if test="not((ancestor::group[1] | ancestor::group[parent::objects])/actions/action[@name = current()/@action])">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;trigger&gt; of ', $quote, @action, $quote, ', an action it has not')" /></xsl:call-template>
      </xsl:if>
    </xsl:for-each>
    <xsl:for-each select="(actions | group/actions)/action/condition/*[self::sees or self::aim]">
      <xsl:if test="not($things[@name = current()/@object])">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; of a crowd other than of a thing')" /></xsl:call-template>
      </xsl:if>
    </xsl:for-each>
    <xsl:for-each select="(timers | group/timers)/timer/chase">
      <xsl:if test="@*[local-name() != 'object'] or *[not(self::value or self::add or self::subtract or self::multiply)] or not($things[@name = current()/@object])">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;chase&gt; of a crowd other than after a thing, at a speed'" /></xsl:call-template>
      </xsl:if>
    </xsl:for-each>
    <xsl:apply-templates select="(actions | group/actions)/action/*[self::inc or self::play] | (actions | group/actions)/action/condition/*[self::fire or self::play] | collisions/collision/despawn
        | (timers | group/timers)/timer//text() | group/sprite/bitmap/color/text() | .//member/position/*/text()" mode="covers" />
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
  <xsl:template match="conditions//condition/@distance | collision/condition/@distance | computer//condition/@distance" mode="covers" priority="2">
    <!-- or the nearest of a class with a drift in it (drifts.xsl) -->
    <xsl:variable name="nearest" select="$things[@name = current()] and ../@total = 'lowest' and ../@class = $drift-sizes/@class and not(../@object or ../@variable) and ../*[self::above or self::below or self::atleast or self::atmost]" />
    <!-- or any of a class that is fired near a thing (Scaffold's tyres under the builder) -->
    <xsl:variable name="any-near" select="$things[@name = current()] and $fired[@class = current()/../@class] and not(../@object or ../@variable or ../@total) and ../*[self::below or self::atmost]" />
    <xsl:if test="not($nearest or $any-near) and (not($things[@name = current()] or $fired[@name = current()]) or not($things[@name = current()/../@object]) or ../@variable or ../@class)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'distance= on &lt;condition&gt; other than between two things'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
