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
  <xsl:template match="way/@name[. = ../../../variables/variable/@name or . = ../../../map/@name or . = 'name' or . = 'conditions' or . = 'timers' or . = 'waiting' or . = 'start']
      | scene/variables/variable/@name[. = ../../../map/@name or . = 'name' or . = 'conditions' or . = 'timers' or . = 'waiting' or . = 'start']" mode="knows" priority="2">that something else of the scene has</xsl:template>

  <xsl:variable name="scenes" select="$states/scenes[not(@apart)]/scene" />
  <xsl:variable name="scene-one" select="string($scenes[1]/../@one)" />
  <xsl:variable name="scene-things" select="$kinds[ancestor-or-self::*/@in = 'scenes'] | $objects[ancestor-or-self::*/@in = 'scenes'] | $families[ancestor-or-self::*/@in = 'scenes']" />
  <xsl:variable name="scene-named" select="$scenes and (//text()[contains(., '.@scene')] or //@variable[contains(., '@scene')] or //@looks)" />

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
        <xsl:for-each select="ways/way[@name = //enter[not(ancestor::scene) or ancestor::scene/@name = $scene/@name or ancestor::scene/@name = $scene/conditions/@like]/@way]">
          <xsl:text>    </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>: '</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@scene" /></xsl:call-template><xsl:text>',&#10;</xsl:text>
        </xsl:for-each>
        <xsl:apply-templates select="variables/variable" mode="number-field"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
        <xsl:for-each select="map">
          <xsl:text>    </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: [&#10;</xsl:text>
          <xsl:apply-templates select="row" mode="row-of-letters"><xsl:with-param name="indent" select="'      '" /></xsl:apply-templates>
          <xsl:text>    ],&#10;</xsl:text>
        </xsl:for-each>
        <xsl:variable name="its-own" select="($started | $begun | $begun-groups)[ancestor-or-self::*/@only = $scene/@name]" />
        <xsl:if test="count($its-own) = 1"><xsl:text>    start: </xsl:text><xsl:apply-templates select="$its-own" mode="start-function-name" /><xsl:text>,&#10;</xsl:text></xsl:if>
        <xsl:if test="$its-own[2]"><xsl:text>    start() {&#10;</xsl:text><xsl:apply-templates select="$its-own" mode="start-call"><xsl:with-param name="indent" select="'      '" /></xsl:apply-templates><xsl:text>    },&#10;</xsl:text></xsl:if>
        <xsl:if test="waiting">
          <xsl:text>    waiting: </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[@name = current()/waiting/@object]" /></xsl:call-template><xsl:text>,&#10;</xsl:text>
        </xsl:if>
        <xsl:apply-templates select="timers[timer]" mode="record"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
        <xsl:for-each select="conditions">
          <xsl:text>    conditions: </xsl:text><xsl:apply-templates select="parent::scene[not(current()/@like)] | $scenes[@name = current()/@like]" mode="conditions-name" /><xsl:text>,&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>  },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('};&#10;let ', $scene-one, ';&#10;')" />

      <xsl:value-of select="concat('&#10;// Into a ', $scene-one, ', everything there as it starts.&#10;function ')" />
      <xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template>
      <xsl:value-of select="concat('(name) {&#10;  ', $scene-one, ' = ', $many, '[name];&#10;')" />
      <xsl:if test="//undo"><xsl:text>  undoSteps = [];&#10;</xsl:text></xsl:if>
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
    </xsl:if>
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
    <xsl:if test="$scenes">
      <xsl:value-of select="$indent" /><xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template>
      <xsl:text>('</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="$scenes[1]/@name" /></xsl:call-template><xsl:text>');&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
