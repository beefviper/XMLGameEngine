<?xml version="1.0" encoding="UTF-8"?>
<!-- generate.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 13, 2026 -->

<!-- The windows-cpp-shape target: a game file in, a program of its own out, written
     as a person would write that one game over a weekend, on SFML 3 and
     nothing else. Its numbers are constants, its objects Things (where, how
     fast, how big), its rules plain code in one frame() and a few small
     functions. It does what the file says, in its own words: nothing of the
     engine goes with it, and nothing in it names the engine.

     Run by xgecli (xge/cli/source/generate.cpp) with libxslt, after the engine
     has read and checked the game. It writes source/<game>.h and .cpp (the
     game, game.xsl), source/main.cpp, CMakeLists.txt, README.md and .gitignore
     (program.xsl) with EXSLT's exsl:document; its own output is the list of
     those and of what xgecli copies in. Before it writes, it walks the game
     (covers.xsl, and each verb's file in verbs/): every part it has no
     words for yet is listed, and it stops. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:include href="../windows-engine/text.xsl" />
  <xsl:include href="kinds.xsl" />
  <xsl:include href="names.xsl" />
  <xsl:include href="values.xsl" />
  <xsl:include href="covers.xsl" />
  <xsl:include href="game.xsl" />
  <xsl:include href="grids.xsl" />
  <xsl:include href="cells.xsl" />
  <xsl:include href="chains.xsl" />
  <xsl:include href="squads.xsl" />
  <xsl:include href="scenes.xsl" />
  <xsl:include href="bouts.xsl" />
  <xsl:include href="tables.xsl" />
  <xsl:include href="tracks.xsl" />
  <xsl:include href="courses.xsl" />
  <xsl:include href="grounds.xsl" />
  <xsl:include href="lines.xsl" />
  <xsl:include href="shapes.xsl" />
  <xsl:include href="rooms.xsl" />
  <xsl:include href="ways.xsl" />
  <xsl:include href="crowds.xsl" />
  <xsl:include href="stacks.xsl" />
  <xsl:include href="arcade.xsl" />
  <xsl:include href="swarms.xsl" />
  <xsl:include href="schools.xsl" />
  <xsl:include href="chases.xsl" />
  <xsl:include href="drifts.xsl" />
  <xsl:include href="flippers.xsl" />
  <xsl:include href="fallers.xsl" />
  <xsl:include href="bumps.xsl" />
  <xsl:include href="dice.xsl" />
  <xsl:include href="skies.xsl" />
  <xsl:include href="ranks.xsl" />
  <xsl:include href="turns.xsl" />
  <xsl:include href="mazes.xsl" />
  <xsl:include href="lights.xsl" />
  <xsl:include href="homing.xsl" />
  <xsl:include href="program.xsl" />
  <xsl:include href="verbs/become.xsl" />
  <xsl:include href="verbs/bounce.xsl" />
  <xsl:include href="verbs/carry.xsl" />
  <xsl:include href="verbs/climb.xsl" />
  <xsl:include href="verbs/jump.xsl" />
  <xsl:include href="verbs/land.xsl" />
  <xsl:include href="verbs/copy.xsl" />
  <xsl:include href="verbs/count.xsl" />
  <xsl:include href="verbs/dec.xsl" />
  <xsl:include href="verbs/deflect.xsl" />
  <xsl:include href="verbs/despawn.xsl" />
  <xsl:include href="verbs/drop.xsl" />
  <xsl:include href="verbs/die.xsl" />
  <xsl:include href="verbs/enter.xsl" />
  <xsl:include href="verbs/fire.xsl" />
  <xsl:include href="verbs/go.xsl" />
  <xsl:include href="verbs/grow.xsl" />
  <xsl:include href="verbs/hold.xsl" />
  <xsl:include href="verbs/hole.xsl" />
  <xsl:include href="verbs/hop.xsl" />
  <xsl:include href="verbs/inc.xsl" />
  <xsl:include href="verbs/knock.xsl" />
  <xsl:include href="verbs/merge.xsl" />
  <xsl:include href="verbs/move.xsl" />
  <xsl:include href="verbs/people.xsl" />
  <xsl:include href="verbs/play.xsl" />
  <xsl:include href="verbs/pop.xsl" />
  <xsl:include href="verbs/push.xsl" />
  <xsl:include href="verbs/reset.xsl" />
  <xsl:include href="verbs/reveal.xsl" />
  <xsl:include href="verbs/reverse.xsl" />
  <xsl:include href="verbs/shift.xsl" />
  <xsl:include href="verbs/chase.xsl" />
  <xsl:include href="verbs/aim.xsl" />
  <xsl:include href="verbs/ride.xsl" />
  <xsl:include href="verbs/set.xsl" />
  <xsl:include href="verbs/shove.xsl" />
  <xsl:include href="verbs/slide.xsl" />
  <xsl:include href="verbs/spawn.xsl" />
  <xsl:include href="verbs/silence.xsl" />
  <xsl:include href="verbs/swing.xsl" />
  <xsl:include href="verbs/stick.xsl" />
  <xsl:include href="verbs/stop.xsl" />
  <xsl:include href="verbs/thrust.xsl" />
  <xsl:include href="verbs/track.xsl" />
  <xsl:include href="verbs/trigger.xsl" />
  <xsl:include href="verbs/turn.xsl" />
  <xsl:include href="verbs/undo.xsl" />
  <xsl:include href="verbs/wrap.xsl" />

  <xsl:output method="xml" indent="yes" encoding="UTF-8" />

  <!-- The program's name (volley_min), the game file it is made from
       (volley_min.xml) and the date for the files' headers. -->
  <xsl:param name="name" select="'game'" />
  <xsl:param name="source" select="concat($name, '.xml')" />
  <xsl:param name="function" select="'game'" />
  <xsl:param name="date" select="''" />

  <xsl:template match="/">
    <xsl:if test="not(game)">
      <xsl:message terminate="yes">windows-cpp-shape: this is not a game file (no &lt;game&gt;)</xsl:message>
    </xsl:if>
    <!-- every part it has no words for yet, once each: then it stops -->
    <xsl:variable name="walked">
      <xsl:apply-templates select="game" mode="covers" />
    </xsl:variable>
    <xsl:variable name="gaps" select="exsl:node-set($walked)/gap" />
    <xsl:if test="$gaps">
      <xsl:message terminate="yes">
        <xsl:value-of select="concat('windows-cpp-shape cannot write these parts of ', $source, ' yet; use windows-engine for this game:')" />
        <xsl:for-each select="$gaps[not(. = preceding-sibling::gap)]">
          <xsl:value-of select="concat('&#10;  ', .)" />
        </xsl:for-each>
      </xsl:message>
    </xsl:if>

    <exsl:document href="source/{$name}.h" method="text" encoding="UTF-8">
      <xsl:for-each select="game"><xsl:call-template name="header-file" /></xsl:for-each>
    </exsl:document>
    <exsl:document href="source/{$name}.cpp" method="text" encoding="UTF-8">
      <xsl:for-each select="game"><xsl:call-template name="game-file" /></xsl:for-each>
    </exsl:document>
    <exsl:document href="source/main.cpp" method="text" encoding="UTF-8">
      <xsl:for-each select="game"><xsl:call-template name="main-file" /></xsl:for-each>
    </exsl:document>
    <exsl:document href="CMakeLists.txt" method="text" encoding="UTF-8">
      <xsl:call-template name="cmake-file" />
    </exsl:document>
    <exsl:document href="README.md" method="text" encoding="UTF-8">
      <xsl:call-template name="readme-file" />
    </exsl:document>
    <exsl:document href=".gitignore" method="text" encoding="UTF-8">
      <xsl:text># where the game is built, and the built game
build/
output/
</xsl:text>
    </exsl:document>

    <generated target="windows-cpp-shape" name="{$name}">
      <file path="source/{$name}.h" />
      <file path="source/{$name}.cpp" />
      <file path="source/main.cpp" />
      <file path="CMakeLists.txt" />
      <file path="README.md" />
      <file path=".gitignore" />
      <license path="LICENSE" from="LICENSE" />
      <xsl:if test="$texts"><asset path="{$font-file}" /></xsl:if>
    </generated>
  </xsl:template>

  <!-- The block every C++ file of the program starts with: the game's own
       name where the engine's files say the engine's. -->
  <xsl:template name="header">
    <xsl:param name="file" />
    <xsl:value-of select="concat('// ', $file, '&#10;// ', $title, '&#10;// author: beefviper&#10;// date: ', $date, '&#10;')" />
  </xsl:template>
</xsl:stylesheet>
