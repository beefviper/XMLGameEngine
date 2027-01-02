<?xml version="1.0" encoding="UTF-8"?>
<!-- scenes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Scenes: the levels, rooms or waves of a state, one there at a time. Their
     things have been written once, and what is a scene's own (../words/scenes.xsl)
     is a record each: where it leads, its numbers, the rows of its maps, its
     conditions. enterRoom() makes one the scene played, all in it as it starts. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/scenes | scenes/@one | scenes/@many | scenes/scene | scene/@name | scene/ways | ways/way | way/@name | way/@scene
      | scene/variables | scene/variables/variable | scene/map | scene/conditions | scene/timers | scene/waiting | scene/waiting/@object | conditions/@like | objects/*/@in" mode="knows" />
  <xsl:template match="scenes[@apart]" mode="knows" priority="2">with something of each in &apos;<xsl:value-of select="@apart" />&apos;</xsl:template>
  <xsl:template match="state[preceding-sibling::state/scenes]/scenes" mode="knows" priority="3">in a second state</xsl:template>
  <xsl:template match="way/@name[. = ../../../variables/variable/@name or . = ../../../map/@name or . = 'name' or . = 'number' and //scene[not(parent::scenes)] or . = 'conditions' or . = 'timers' or . = 'waiting' or . = 'start']
      | scene/variables/variable/@name[. = ../../../map/@name or . = 'name' or . = 'number' and //scene[not(parent::scenes)] or . = 'conditions' or . = 'timers' or . = 'waiting' or . = 'start']" mode="knows" priority="2">that something else of the scene has</xsl:template>

  <xsl:template match="scenes[@rooms]/@rooms | scenes[@rooms]/scene/has | scenes[@rooms]/scene/has/@object" mode="knows" />
  <xsl:template match="scenes[@rooms]/scene/timers | scenes[@rooms]/scene/waiting" mode="knows" priority="2">of a scene that is gone back to</xsl:template>

  <!-- Scenes gone back to, as they were left: rooms. -->
  <xsl:variable name="rooms" select="boolean($states/scenes[not(@apart)][@rooms = 'yes'])" />
  <xsl:variable name="scenes" select="$states/scenes[not(@apart)]/scene" />
  <xsl:variable name="scene-one" select="string($scenes[1]/../@one)" />
  <xsl:variable name="scene-things" select="$kinds[ancestor-or-self::*/@in = 'scenes'] | $objects[ancestor-or-self::*/@in = 'scenes'] | $families[ancestor-or-self::*/@in = 'scenes']" />
  <xsl:variable name="scene-named" select="$scenes and (//text()[contains(., '.@scene')] or //@variable[contains(., '@scene')] or //@looks)" />

  <!-- <scene /> in a value: room.number, its place among them -->
  <xsl:variable name="scene-counted" select="boolean(//scene[not(parent::scenes)])" />
  <xsl:template match="scene[not(parent::scenes)]" mode="knows"><xsl:if test="not($scenes)">where there are none</xsl:if></xsl:template>
  <xsl:template match="scene" mode="operation"><xsl:value-of select="concat($scene-one, '.number')" /></xsl:template>

  <!-- enterRoom, startRoom -->
  <xsl:template name="scene-does">
    <xsl:param name="does" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($does, ' ', $scene-one)" /></xsl:call-template>
  </xsl:template>

  <!-- roomConditions for those that most have, room6Conditions for its own -->
  <xsl:template match="scene" mode="conditions-name">
    <xsl:variable name="whose">
      <xsl:choose>
        <xsl:when test="$scenes/conditions/@like = @name or count($scenes) = 1"><xsl:value-of select="$scene-one" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="@name" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="second" select="preceding-sibling::scene[@name = $scenes/conditions/@like]" />
    <xsl:choose>
      <xsl:when test="$whose = $scene-one and $second"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' conditions')" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($whose, ' conditions')" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="scenes">
    <xsl:if test="$scenes">
      <xsl:variable name="many" select="$scenes[1]/../@many" />
      <xsl:value-of select="concat('&#10;// The ', $many, ': what is different in each. The one played is ', $scene-one, '.&#10;const ', $many, ' = {&#10;')" />
      <xsl:for-each select="$scenes">
        <xsl:variable name="scene" select="." />
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: {&#10;</xsl:text>
        <xsl:if test="$scene-named">
          <xsl:text>    name: '</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>',&#10;</xsl:text>
        </xsl:if>
        <xsl:for-each select="ways/way[@name = //enter[not(ancestor::scene or ancestor::*/@only) or ancestor::*/@only = $scene/@name or ancestor::scene/@name = $scene/@name or ancestor::scene/@name = $scene/conditions/@like]/@way]">
          <xsl:text>    </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>: '</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@scene" /></xsl:call-template><xsl:text>',&#10;</xsl:text>
        </xsl:for-each>
        <xsl:apply-templates select="variables/variable" mode="number-field"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
        <xsl:for-each select="map">
          <xsl:text>    </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: [&#10;</xsl:text>
          <xsl:apply-templates select="row" mode="row-of-letters"><xsl:with-param name="indent" select="'      '" /></xsl:apply-templates>
          <xsl:text>    ],&#10;</xsl:text>
        </xsl:for-each>
        <xsl:apply-templates select="." mode="darkness-field" />
        <xsl:if test="$scene-counted"><xsl:value-of select="concat('    number: ', position(), ',&#10;')" /></xsl:if>
        <!-- ground: pictures.groundField1, what holes are cut in (verbs/hole.xsl) -->
        <xsl:for-each select="$holed[sprite/bitmap/@by = 'scenes']">
          <xsl:variable name="picture" select="key('picture', concat(@name, '-', $scene/@name))" />
          <xsl:text>    </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: </xsl:text><xsl:apply-templates select="$picture" mode="called" /><xsl:text>,&#10;</xsl:text>
        </xsl:for-each>
        <xsl:if test="$rooms"><xsl:value-of select="concat('    ', substring('thingshas', 1 + 6 * boolean($carriers or $lays), 6), ': [')" /><xsl:call-template name="room-things"><xsl:with-param name="scene" select="." /></xsl:call-template><xsl:text>],&#10;</xsl:text></xsl:if>
        <xsl:variable name="its-own" select="($started[not($rooms)] | $begun[not($rooms)] | $begun-groups[not($rooms)])[ancestor-or-self::*/@only = $scene/@name]" />
        <xsl:if test="count($its-own) = 1"><xsl:text>    start: </xsl:text><xsl:apply-templates select="$its-own" mode="start-function-name" /><xsl:text>,&#10;</xsl:text></xsl:if>
        <xsl:if test="$its-own[2]"><xsl:text>    start() {&#10;</xsl:text><xsl:apply-templates select="$its-own" mode="start-call"><xsl:with-param name="indent" select="'      '" /></xsl:apply-templates><xsl:text>    },&#10;</xsl:text></xsl:if>
        <xsl:if test="waiting">
          <xsl:text>    waiting: </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[@name = current()/waiting/@object]" /></xsl:call-template><xsl:text>,&#10;</xsl:text>
        </xsl:if>
        <xsl:apply-templates select="timers[timer]" mode="record"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
        <xsl:for-each select="conditions">
          <xsl:text>    conditions: </xsl:text><xsl:apply-templates select="parent::scene[not(current()/@like)] | $scenes[@name = current()/@like]" mode="conditions-name" /><xsl:text>,&#10;</xsl:text>
        </xsl:for-each>
        <xsl:if test="told"><xsl:text>    told: </xsl:text><xsl:apply-templates select="." mode="told-name" /><xsl:text>,&#10;</xsl:text></xsl:if>
        <xsl:text>  },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('};&#10;let ', $scene-one, ';&#10;')" />

      <xsl:choose>
        <xsl:when test="$rooms"><xsl:call-template name="room-functions" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="scene-functions" /></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="//enter[@numbered]">
        <xsl:variable name="enter"><xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#10;// The first of the ', $many, ' is 1. Says whether there is one of that number.&#10;function ', $enter, 'Number(number) {&#10;  const name = Object.keys(', $many, ')[Math.round(number) - 1];&#10;  if (name) ', $enter, '(name);&#10;  return Boolean(name);&#10;}&#10;')" />
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- What is in a room, but for what stands on its tiles. -->
  <xsl:template name="room-things">
    <xsl:param name="scene" />
    <xsl:variable name="names" select="$scene/has/@object" />
    <xsl:for-each select="$kinds[not(@copies)][ancestor-or-self::*/@name = $names or member/@name = $names]">
      <xsl:variable name="members" select="member[@name = $names][not(current()/ancestor-or-self::*/@name = $names)]" />
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:choose>
        <xsl:when test="$members"><xsl:for-each select="$members"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="called" /></xsl:for-each></xsl:when>
        <xsl:otherwise><xsl:if test="self::group">...</xsl:if><xsl:apply-templates select="." mode="called" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="room-functions">
    <xsl:variable name="many" select="$scenes[1]/../@many" />
    <xsl:variable name="enter"><xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="start"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('start ', $many)" /></xsl:call-template></xsl:variable>
    <xsl:variable name="show"><xsl:call-template name="scene-does"><xsl:with-param name="does" select="'show'" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;// The things of a ', $scene-one, ' that is left stay as they are, out of play.&#10;function putAway(things) {&#10;')" />
    <xsl:text>  for (const thing of things) {
    thing.asLeft = thing.visible;
    thing.visible = false;
  }
}

// Those of the one played now are back, all as they were left.
function </xsl:text>
    <xsl:value-of select="concat($show, '() {&#10;  for (const thing of ', $scene-one, '.things) thing.visible = thing.asLeft;&#10;')" />
    <xsl:call-template name="room-tiles" />
    <xsl:text>}&#10;</xsl:text>
    <xsl:if test="$carriers"><xsl:text>
// What is carried comes along.</xsl:text></xsl:if>
    <xsl:value-of select="concat('&#10;function ', $enter, '(name) {&#10;')" />
    <xsl:if test="$scenes/ways/way[@scene = ../../@name] or $scenes//enter[@scene]"><xsl:value-of select="concat('  if (', $many, '[name] === ', $scene-one, ') return;&#10;')" /></xsl:if>
    <xsl:if test="$carriers">
      <xsl:variable name="things" select="concat($scene-one, '.things')" />
      <xsl:value-of select="concat('  const next = ', $many, '[name];&#10;  for (const { carried } of ')" /><xsl:call-template name="carrier-list"><xsl:with-param name="outside" select="true()" /></xsl:call-template>
      <xsl:value-of select="concat(') {&#10;    if (!', $things, '.includes(carried)) continue;&#10;    ', $things, ' = ', $things, '.filter(thing =&gt; thing !== carried);&#10;')" />
      <xsl:text>    next.things = [...next.things, carried];&#10;  }&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$particles"><xsl:text>  flying = [];&#10;</xsl:text></xsl:if>
    <xsl:value-of select="concat('  putAway(', $scene-one, '.things);&#10;  ', $scene-one, ' = ')" />
    <xsl:choose>
      <xsl:when test="$carriers">next</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($many, '[name]')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(';&#10;  ', $show, '();&#10;}&#10;&#10;// Every ', $scene-one, ' as it starts, and the first the one played.&#10;function ', $start, '() {&#10;')" />
    <xsl:if test="$watched"><xsl:text>  watched = {};&#10;</xsl:text></xsl:if>
    <xsl:if test="$carriers or $lays"><xsl:value-of select="concat('  for (const each of Object.values(', $many, ')) each.things = each.has;&#10;')" /></xsl:if>
    <xsl:if test="$lays"><xsl:text>  for (const holder of [</xsl:text><xsl:call-template name="holder-list" /><xsl:text>]) holder.things = [];&#10;</xsl:text></xsl:if>
    <!-- those on a tile once the map is that of their room -->
    <xsl:for-each select="$scenes[has/@object = $room-tiled/ancestor-or-self::*/@name]">
      <xsl:variable name="scene" select="." />
      <xsl:for-each select="$tiled[@in][@name = $scene/map/@name][@name = $room-tiled//on-tile/@map]"><xsl:value-of select="'  '" /><xsl:apply-templates select="." mode="called" /><xsl:value-of select="concat('.rows = ', $many, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="$scene/@name" /></xsl:call-template>.<xsl:apply-templates select="." mode="called" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
      <xsl:apply-templates select="($begun | $started)[count(. | $room-tiled) = count($room-tiled)][ancestor-or-self::*/@name = $scene/has/@object]" mode="start-call" />
    </xsl:for-each>
    <xsl:apply-templates select="($begun | $begun-groups | $started)[count(. | $scene-things) = count($scene-things)][count(. | $room-tiled) != count($room-tiled)]" mode="start-call" />
    <!-- one in several rooms once -->
    <xsl:variable name="shared" select="boolean($scenes/has[@object = ../following-sibling::scene/has/@object][@object = $kinds[not(@copies)]/@name])" />
    <xsl:value-of select="concat('  putAway(', substring('new Set(', 1, 8 * $shared), 'Object.values(', $many, ').flatMap(each =&gt; each.things)', substring(')', 1, 1 * $shared), ');&#10;  ', $scene-one, ' = ', $many, '.')" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="$scenes[1]/@name" /></xsl:call-template>
    <xsl:value-of select="concat(';&#10;  ', $show, '();&#10;}&#10;')" />
  </xsl:template>

  <!-- What stands on its tiles is made again. -->
  <xsl:template name="room-tiles">
    <xsl:if test="$watched-rooms"><xsl:text>  watchedHere = {};&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$tiled[@in]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="its-rows" /></xsl:for-each>
    <xsl:for-each select="$copied[ancestor-or-self::*/@in]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="begin" /></xsl:for-each>
    <xsl:for-each select="$maps[@in]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="begin" /></xsl:for-each>
  </xsl:template>

  <xsl:template name="scene-functions">
      <xsl:variable name="many" select="$scenes[1]/../@many" />
      <xsl:value-of select="concat('&#10;// Into a ', $scene-one, ', everything there as it starts.&#10;function ')" />
      <xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template>
      <xsl:value-of select="concat('(name) {&#10;  ', $scene-one, ' = ', $many, '[name];&#10;')" />
      <xsl:if test="//undo"><xsl:text>  undoSteps = [];&#10;</xsl:text></xsl:if>
      <xsl:if test="$particles"><xsl:text>  flying = [];&#10;</xsl:text></xsl:if>
      <xsl:text>  </xsl:text><xsl:call-template name="scene-does"><xsl:with-param name="does" select="'start'" /></xsl:call-template><xsl:text>();&#10;}&#10;&#10;function </xsl:text>
      <xsl:call-template name="scene-does"><xsl:with-param name="does" select="'start'" /></xsl:call-template>
      <xsl:text>() {&#10;</xsl:text>
      <xsl:if test="$watched"><xsl:text>  watched = {};&#10;</xsl:text></xsl:if>
      <xsl:if test="$scenes/timers"><xsl:value-of select="concat('  startTimers(', $scene-one, ');&#10;')" /></xsl:if>
      <xsl:for-each select="$tiled[@in]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="its-rows" /></xsl:for-each>
      <xsl:apply-templates select="($started | $begun | $begun-groups)[count(. | $scene-things) = count($scene-things)][not(ancestor-or-self::*/@only)]" mode="start-call" />
      <xsl:variable name="only" select="($started | $begun | $begun-groups)[ancestor-or-self::*/@only]" />
      <xsl:if test="$only"><xsl:value-of select="concat('  ', $scene-one, '.start', substring('?.', 1, 2 * boolean($scenes[not(@name = $only/ancestor-or-self::*/@only)])), '();&#10;')" /></xsl:if>
      <xsl:for-each select="$copied[ancestor-or-self::*/@in]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="begin" /></xsl:for-each>
      <xsl:for-each select="$maps[@in]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="begin" /></xsl:for-each>
      <xsl:if test="$scenes/waiting"><xsl:value-of select="concat('  for (const thing of ', $scene-one, '.waiting', substring(' ?? []', 1, 9 * boolean($scenes[not(waiting)])), ') thing.visible = false;&#10;')" /></xsl:if>
      <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="object | member | group" mode="start-call">
    <xsl:param name="indent" select="'  '" />
    <xsl:value-of select="$indent" /><xsl:apply-templates select="." mode="start-function-name" /><xsl:text>();&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="object | member | group" mode="start-function-name">
    <xsl:choose>
      <xsl:when test="self::group or count(. | $begun) = count($begun)"><xsl:apply-templates select="." mode="begin-name" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="start-name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- As the game starts: enterRoom('room1'); -->
  <xsl:template name="first-scene">
    <xsl:param name="indent" select="''" />
    <xsl:if test="$rooms"><xsl:value-of select="$indent" /><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('start ', $scenes[1]/../@many)" /></xsl:call-template><xsl:text>();&#10;</xsl:text></xsl:if>
    <xsl:if test="$scenes and not($rooms)">
      <xsl:value-of select="$indent" /><xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template>
      <xsl:text>('</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="$scenes[1]/@name" /></xsl:call-template><xsl:text>');&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
