<?xml version="1.0" encoding="UTF-8"?>
<!-- generate.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 24, 2026 -->

<!-- The web-js-shape target: a game file in, one web page out (<game>.html),
     written as a person would write that one game in plain JavaScript on a
     canvas. Its numbers are constants, its objects plain objects (where, how
     fast, how big), its rules plain code in one frame() and a few small
     functions. It does what the file says, in its own words: nothing of the
     engine goes with it, and nothing in it names the engine. It is
     windows-cpp-shape's twin for the browser, and covers what windows-cpp-shape covers;
     web-asm covers every game, as WebAssembly nobody reads.

     Run by xgecli (xge/cli/source/generate.cpp) with libxslt, after the engine
     has read and checked the game. It writes <game>.html (game.xsl) and
     README.md with EXSLT's exsl:document; its own output is the list of
     those and of what xgecli copies in. Before it writes, it walks the game
     (windows-cpp-shape's covers.xsl, and each verb's file in verbs/): every part it
     has no words for yet is listed, and it stops. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:include href="../windows-engine/text.xsl" />
  <xsl:include href="../windows-cpp-shape/covers.xsl" />
  <xsl:include href="../windows-cpp-shape/kinds.xsl" />
  <xsl:include href="names.xsl" />
  <xsl:include href="values.xsl" />
  <xsl:include href="game.xsl" />
  <xsl:include href="grids.xsl" />
  <xsl:include href="cells.xsl" />
  <xsl:include href="chains.xsl" />
  <xsl:include href="scenes.xsl" />
  <xsl:include href="squads.xsl" />
  <xsl:include href="bouts.xsl" />
  <xsl:include href="tables.xsl" />
  <xsl:include href="tracks.xsl" />
  <xsl:include href="courses.xsl" />
  <xsl:include href="grounds.xsl" />
  <xsl:include href="../windows-cpp-shape/lines.xsl" />
  <xsl:include href="shapes.xsl" />
  <xsl:include href="../windows-cpp-shape/rooms.xsl" />
  <xsl:include href="ways.xsl" />
  <xsl:include href="crowds.xsl" />
  <xsl:include href="stacks.xsl" />
  <xsl:include href="../windows-cpp-shape/arcade.xsl" />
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
  <xsl:include href="verbs/inc.xsl" />
  <xsl:include href="verbs/knock.xsl" />
  <xsl:include href="verbs/merge.xsl" />
  <xsl:include href="verbs/hop.xsl" />
  <xsl:include href="verbs/shift.xsl" />
  <xsl:include href="verbs/move.xsl" />
  <xsl:include href="verbs/people.xsl" />
  <xsl:include href="verbs/play.xsl" />
  <xsl:include href="verbs/pop.xsl" />
  <xsl:include href="verbs/push.xsl" />
  <xsl:include href="verbs/reset.xsl" />
  <xsl:include href="verbs/reveal.xsl" />
  <xsl:include href="verbs/reverse.xsl" />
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

  <!-- The page's name (volley_min), the game file it is made from
       (volley_min.xml) and the date for its header. -->
  <xsl:param name="name" select="'game'" />
  <xsl:param name="source" select="concat($name, '.xml')" />
  <xsl:param name="function" select="'game'" />
  <xsl:param name="date" select="''" />

  <xsl:template match="/">
    <xsl:if test="not(game)">
      <xsl:message terminate="yes">web-js-shape: this is not a game file (no &lt;game&gt;)</xsl:message>
    </xsl:if>
    <!-- every part it has no words for yet, once each: then it stops -->
    <xsl:variable name="walked">
      <xsl:apply-templates select="game" mode="covers" />
    </xsl:variable>
    <xsl:variable name="gaps" select="exsl:node-set($walked)/gap" />
    <xsl:if test="$gaps">
      <xsl:message terminate="yes">
        <xsl:value-of select="concat('web-js-shape cannot write these parts of ', $source, ' yet; use web-asm for this game:')" />
        <xsl:for-each select="$gaps[not(. = preceding-sibling::gap)]">
          <xsl:value-of select="concat('&#10;  ', .)" />
        </xsl:for-each>
      </xsl:message>
    </xsl:if>

    <exsl:document href="{$name}.html" method="text" encoding="UTF-8">
      <xsl:for-each select="game"><xsl:call-template name="page-file" /></xsl:for-each>
    </exsl:document>
    <exsl:document href="README.md" method="text" encoding="UTF-8">
      <xsl:call-template name="readme-file" />
    </exsl:document>

    <generated target="web-js-shape" name="{$name}">
      <file path="{$name}.html" />
      <file path="README.md" />
      <license path="LICENSE" from="LICENSE" />
    </generated>
  </xsl:template>

  <xsl:template name="readme-file">
    <xsl:value-of select="concat('# ', $title, '&#10;&#10;', $title, ' from `', $source, '`, written as one web page of its own in plain JavaScript.&#10;')" />
    <xsl:text>
| File | What |
|---|---|
| `</xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text>.html` | the game: its numbers, its things, its rules, and the canvas they are drawn on |
| `LICENSE` | the licence (MIT) |

## Play

Open `</xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text>.html` in a browser. It needs nothing else: no build, no server.
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
