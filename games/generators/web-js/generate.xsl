<?xml version="1.0" encoding="UTF-8"?>
<!-- generate.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The web-js target: a game file in, one web page out (<game>.html), plain
     JavaScript on a canvas that a double click plays. The page is the game's
     numbers, its objects as records, the verbs it uses as small functions, its
     rules, and one frame(). Nothing of the engine goes with it and nothing in it
     names the engine.

     A file here is a part of the page or a word, never a kind of game. Each word
     is known (mode "knows", ../words/gaps.xsl) beside what it writes, and is in
     the page only when the game uses it.

     Run by xgecli (xge/cli/source/generate.cpp) with libxslt, after the engine
     has read and checked the game. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:include href="../words/bodies.xsl" />
  <xsl:include href="../words/colors.xsl" />
  <xsl:include href="../words/entry.xsl" />
  <xsl:include href="../words/gaps.xsl" />
  <xsl:include href="../words/names.xsl" />
  <xsl:include href="../words/pitches.xsl" />
  <xsl:include href="../words/values.xsl" />
  <xsl:include href="../words/views.xsl" />
  <xsl:include href="../words/waves.xsl" />
  <xsl:include href="names.xsl" />
  <xsl:include href="values.xsl" />
  <xsl:include href="page.xsl" />
  <xsl:include href="objects.xsl" />
  <xsl:include href="holders.xsl" />
  <xsl:include href="hands.xsl" />
  <xsl:include href="turns.xsl" />
  <xsl:include href="alternating.xsl" />
  <xsl:include href="choosing.xsl" />
  <xsl:include href="images.xsl" />
  <xsl:include href="inputs.xsl" />
  <xsl:include href="collisions.xsl" />
  <xsl:include href="cells.xsl" />
  <xsl:include href="commands.xsl" />
  <xsl:include href="conditions.xsl" />
  <xsl:include href="copies.xsl" />
  <xsl:include href="demo.xsl" />
  <xsl:include href="drag.xsl" />
  <xsl:include href="time.xsl" />
  <xsl:include href="pulls.xsl" />
  <xsl:include href="drawings.xsl" />
  <xsl:include href="driving.xsl" />
  <xsl:include href="fields.xsl" />
  <xsl:include href="forces.xsl" />
  <xsl:include href="found.xsl" />
  <xsl:include href="looking.xsl" />
  <xsl:include href="friction.xsl" />
  <xsl:include href="bodies.xsl" />
  <xsl:include href="grip.xsl" />
  <xsl:include href="blinking.xsl" />
  <xsl:include href="marching.xsl" />
  <xsl:include href="mirror.xsl" />
  <xsl:include href="poses.xsl" />
  <xsl:include href="screen.xsl" />
  <xsl:include href="senses.xsl" />
  <xsl:include href="paths.xsl" />
  <xsl:include href="swinging.xsl" />
  <xsl:include href="facing.xsl" />
  <xsl:include href="rising.xsl" />
  <xsl:include href="orders.xsl" />
  <xsl:include href="outlines.xsl" />
  <xsl:include href="pictures.xsl" />
  <xsl:include href="scenes.xsl" />
  <xsl:include href="shapes.xsl" />
  <xsl:include href="seats.xsl" />
  <xsl:include href="pulling.xsl" />
  <xsl:include href="sounds.xsl" />
  <xsl:include href="states.xsl" />
  <xsl:include href="light.xsl" />
  <xsl:include href="filled.xsl" />
  <xsl:include href="darkness.xsl" />
  <xsl:include href="particles.xsl" />
  <xsl:include href="live.xsl" />
  <xsl:include href="tethers.xsl" />
  <xsl:include href="tricks.xsl" />
  <xsl:include href="patterns.xsl" />
  <xsl:include href="scoring.xsl" />
  <xsl:include href="boards.xsl" />
  <xsl:include href="marks.xsl" />
  <xsl:include href="menus.xsl" />
  <xsl:include href="talks.xsl" />
  <xsl:include href="things.xsl" />
  <xsl:include href="pieces.xsl" />
  <xsl:include href="takings.xsl" />
  <xsl:include href="routes.xsl" />
  <xsl:include href="thinking.xsl" />
  <xsl:include href="text.xsl" />
  <xsl:include href="reading.xsl" />
  <xsl:include href="timers.xsl" />
  <xsl:include href="walking.xsl" />
  <xsl:include href="views.xsl" />
  <xsl:include href="randoms.xsl" />
  <xsl:include href="verbs/aim.xsl" />
  <xsl:include href="verbs/become.xsl" />
  <xsl:include href="verbs/bounce.xsl" />
  <xsl:include href="verbs/carry.xsl" />
  <xsl:include href="verbs/chase.xsl" />
  <xsl:include href="verbs/round.xsl" />
  <xsl:include href="verbs/climb.xsl" />
  <xsl:include href="verbs/copy.xsl" />
  <xsl:include href="verbs/count.xsl" />
  <xsl:include href="verbs/deflect.xsl" />
  <xsl:include href="verbs/despawn.xsl" />
  <xsl:include href="verbs/die.xsl" />
  <xsl:include href="verbs/enter.xsl" />
  <xsl:include href="verbs/fill.xsl" />
  <xsl:include href="verbs/fire.xsl" />
  <xsl:include href="verbs/fullscreen.xsl" />
  <xsl:include href="verbs/go.xsl" />
  <xsl:include href="verbs/grow.xsl" />
  <xsl:include href="verbs/hole.xsl" />
  <xsl:include href="verbs/hop.xsl" />
  <xsl:include href="verbs/hunt.xsl" />
  <xsl:include href="verbs/knock.xsl" />
  <xsl:include href="verbs/jump.xsl" />
  <xsl:include href="verbs/land.xsl" />
  <xsl:include href="verbs/match.xsl" />
  <xsl:include href="verbs/move.xsl" />
  <xsl:include href="verbs/push.xsl" />
  <xsl:include href="verbs/put.xsl" />
  <xsl:include href="verbs/reset.xsl" />
  <xsl:include href="verbs/reveal.xsl" />
  <xsl:include href="verbs/reverse.xsl" />
  <xsl:include href="verbs/ride.xsl" />
  <xsl:include href="verbs/select.xsl" />
  <xsl:include href="verbs/send.xsl" />
  <xsl:include href="verbs/rank.xsl" />
  <xsl:include href="verbs/shift.xsl" />
  <xsl:include href="verbs/set.xsl" />
  <xsl:include href="verbs/settle.xsl" />
  <xsl:include href="verbs/shove.xsl" />
  <xsl:include href="verbs/slide.xsl" />
  <xsl:include href="verbs/spawn.xsl" />
  <xsl:include href="verbs/split.xsl" />
  <xsl:include href="verbs/stick.xsl" />
  <xsl:include href="verbs/stop.xsl" />
  <xsl:include href="verbs/through.xsl" />
  <xsl:include href="verbs/touchable.xsl" />
  <xsl:include href="verbs/track.xsl" />
  <xsl:include href="verbs/type.xsl" />
  <xsl:include href="entry.xsl" />
  <xsl:include href="letters.xsl" />
  <xsl:include href="verbs/undo.xsl" />
  <xsl:include href="verbs/wrap.xsl" />
  <xsl:include href="wrap.xsl" />
  <xsl:include href="nearby.xsl" />
  <xsl:include href="small-steps.xsl" />
  <xsl:include href="whole-steps.xsl" />
  <xsl:include href="sums.xsl" />

  <xsl:output method="xml" indent="yes" encoding="UTF-8" />

  <!-- The page's name (volley_min) and the game file it is made from. -->
  <xsl:param name="name" select="'game'" />
  <xsl:param name="source" select="concat($name, '.xml')" />

  <xsl:template match="/">
    <xsl:call-template name="stop-at-gaps">
      <xsl:with-param name="target" select="'web-js'" />
      <xsl:with-param name="source" select="$source" />
    </xsl:call-template>

    <exsl:document href="{$name}.html" method="text" encoding="UTF-8">
      <xsl:call-template name="wrapped">
        <xsl:with-param name="text"><xsl:apply-templates select="game" mode="page" /></xsl:with-param>
      </xsl:call-template>
    </exsl:document>

    <generated>
      <file path="{$name}.html" />
      <license path="LICENSE" from="LICENSE" />
      <xsl:for-each select="$fonts"><embedded path="{.}" /></xsl:for-each>
      <xsl:for-each select="/game/lists/list/path"><embedded path="{normalize-space(.)}" /></xsl:for-each>
    </generated>
  </xsl:template>
</xsl:stylesheet>
