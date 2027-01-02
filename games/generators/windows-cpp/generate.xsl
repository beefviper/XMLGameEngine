<?xml version="1.0" encoding="UTF-8"?>
<!-- generate.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The windows-cpp target: a game file in, a program of its own out, on SFML 3
     and nothing else, as a person would write that one game: its numbers, its
     objects as records with the file's names, and the verbs it uses as small
     functions. Nothing in it is the engine's or names it.

     No stylesheet here knows a kind of game. A word has a file in words/, which
     says where it knows the word (mode "knows", ../words/gaps.xsl) and what is
     written for it: a line where the file uses it (mode "statement") and its
     function in verbs.h (mode "verb") or main.cpp (mode "window"), written once
     and only for a game that uses it. A word no file knows stops the run.

     Run by xgecli (xge/cli/source/generate.cpp) once the engine has read and
     checked the game. The files are written with EXSLT's exsl:document; this
     stylesheet's own output is their list, and what xgecli copies in. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:include href="../words/bodies.xsl" />
  <xsl:include href="../words/entry.xsl" />
  <xsl:include href="../words/gaps.xsl" />
  <xsl:include href="../words/views.xsl" />
  <xsl:include href="names.xsl" />
  <xsl:include href="values.xsl" />
  <xsl:include href="things.xsl" />
  <xsl:include href="program.xsl" />
  <xsl:include href="project.xsl" />
  <xsl:include href="headers.xsl" />
  <xsl:include href="words/aim.xsl" />
  <xsl:include href="words/altitude.xsl" />
  <xsl:include href="words/animation.xsl" />
  <xsl:include href="words/become.xsl" />
  <xsl:include href="words/bitmap.xsl" />
  <xsl:include href="words/board.xsl" />
  <xsl:include href="words/bodies.xsl" />
  <xsl:include href="words/solver.xsl" />
  <xsl:include href="words/bounce.xsl" />
  <xsl:include href="words/cells.xsl" />
  <xsl:include href="words/chase.xsl" />
  <xsl:include href="words/round.xsl" />
  <xsl:include href="words/checks.xsl" />
  <xsl:include href="words/carry.xsl" />
  <xsl:include href="words/choose.xsl" />
  <xsl:include href="words/circle.xsl" />
  <xsl:include href="words/collision.xsl" />
  <xsl:include href="words/nearby.xsl" />
  <xsl:include href="words/small-steps.xsl" />
  <xsl:include href="words/whole-steps.xsl" />
  <xsl:include href="words/sums.xsl" />
  <xsl:include href="words/color.xsl" />
  <xsl:include href="words/computer.xsl" />
  <xsl:include href="words/condition.xsl" />
  <xsl:include href="words/copies.xsl" />
  <xsl:include href="words/deflect.xsl" />
  <xsl:include href="words/demo.xsl" />
  <xsl:include href="words/despawn.xsl" />
  <xsl:include href="words/die.xsl" />
  <xsl:include href="words/drag.xsl" />
  <xsl:include href="words/time.xsl" />
  <xsl:include href="words/pulls.xsl" />
  <xsl:include href="words/drawing.xsl" />
  <xsl:include href="words/entry.xsl" />
  <xsl:include href="words/field.xsl" />
  <xsl:include href="words/fire.xsl" />
  <xsl:include href="words/follow.xsl" />
  <xsl:include href="words/forces.xsl" />
  <xsl:include href="words/found.xsl" />
  <xsl:include href="words/friction.xsl" />
  <xsl:include href="words/fullscreen.xsl" />
  <xsl:include href="words/go.xsl" />
  <xsl:include href="words/grip.xsl" />
  <xsl:include href="words/grow.xsl" />
  <xsl:include href="words/heading.xsl" />
  <xsl:include href="words/held.xsl" />
  <xsl:include href="words/hitbox.xsl" />
  <xsl:include href="words/live.xsl" />
  <xsl:include href="words/holders.xsl" />
  <xsl:include href="words/accepts.xsl" />
  <xsl:include href="words/pick.xsl" />
  <xsl:include href="words/orders.xsl" />
  <xsl:include href="words/things.xsl" />
  <xsl:include href="words/outline.xsl" />
  <xsl:include href="words/owns.xsl" />
  <xsl:include href="words/tricks.xsl" />
  <xsl:include href="words/selecting.xsl" />
  <xsl:include href="words/melds.xsl" />
  <xsl:include href="words/hands.xsl" />
  <xsl:include href="words/lists.xsl" />
  <xsl:include href="words/hole.xsl" />
  <xsl:include href="words/hop.xsl" />
  <xsl:include href="words/inc.xsl" />
  <xsl:include href="words/joins.xsl" />
  <xsl:include href="words/jump.xsl" />
  <xsl:include href="words/keep.xsl" />
  <xsl:include href="words/knock.xsl" />
  <xsl:include href="words/land.xsl" />
  <xsl:include href="words/letters.xsl" />
  <xsl:include href="words/light.xsl" />
  <xsl:include href="words/filled.xsl" />
  <xsl:include href="words/menus.xsl" />
  <xsl:include href="words/talks.xsl" />
  <xsl:include href="words/darkness.xsl" />
  <xsl:include href="words/page.xsl" />
  <xsl:include href="words/particles.xsl" />
  <xsl:include href="words/noise.xsl" />
  <xsl:include href="words/sight.xsl" />
  <xsl:include href="words/looking.xsl" />
  <xsl:include href="words/line.xsl" />
  <xsl:include href="words/march.xsl" />
  <xsl:include href="words/match.xsl" />
  <xsl:include href="words/maze.xsl" />
  <xsl:include href="words/move.xsl" />
  <xsl:include href="words/pad.xsl" />
  <xsl:include href="words/parts.xsl" />
  <xsl:include href="words/play.xsl" />
  <xsl:include href="words/players.xsl" />
  <xsl:include href="words/polygon.xsl" />
  <xsl:include href="words/poses.xsl" />
  <xsl:include href="words/rectangle.xsl" />
  <xsl:include href="words/randoms.xsl" />
  <xsl:include href="words/reset.xsl" />
  <xsl:include href="words/reveal.xsl" />
  <xsl:include href="words/ride.xsl" />
  <xsl:include href="words/reverse.xsl" />
  <xsl:include href="words/rooms.xsl" />
  <xsl:include href="words/rows.xsl" />
  <xsl:include href="words/scenes.xsl" />
  <xsl:include href="words/screens.xsl" />
  <xsl:include href="words/seat.xsl" />
  <xsl:include href="words/sees.xsl" />
  <xsl:include href="words/screen.xsl" />
  <xsl:include href="words/seek.xsl" />
  <xsl:include href="words/shape.xsl" />
  <xsl:include href="words/sheet.xsl" />
  <xsl:include href="words/shove.xsl" />
  <xsl:include href="words/spawn.xsl" />
  <xsl:include href="words/split.xsl" />
  <xsl:include href="words/steps.xsl" />
  <xsl:include href="words/stick.xsl" />
  <xsl:include href="words/swing.xsl" />
  <xsl:include href="words/tether.xsl" />
  <xsl:include href="words/marks.xsl" />
  <xsl:include href="words/claims.xsl" />
  <xsl:include href="words/hexagons.xsl" />
  <xsl:include href="words/moves.xsl" />
  <xsl:include href="words/supply.xsl" />
  <xsl:include href="words/connects.xsl" />
  <xsl:include href="words/piles.xsl" />
  <xsl:include href="words/routes.xsl" />
  <xsl:include href="words/stacks.xsl" />
  <xsl:include href="words/taps.xsl" />
  <xsl:include href="words/holding.xsl" />
  <xsl:include href="words/manner.xsl" />
  <xsl:include href="words/palette.xsl" />
  <xsl:include href="words/blink.xsl" />
  <xsl:include href="words/mirror.xsl" />
  <xsl:include href="words/through.xsl" />
  <xsl:include href="words/patterns.xsl" />
  <xsl:include href="words/onto.xsl" />
  <xsl:include href="words/think.xsl" />
  <xsl:include href="words/playouts.xsl" />
  <xsl:include href="words/text.xsl" />
  <xsl:include href="words/stop.xsl" />
  <xsl:include href="words/thrust.xsl" />
  <xsl:include href="words/tiles.xsl" />
  <xsl:include href="words/turns.xsl" />
  <xsl:include href="words/timer.xsl" />
  <xsl:include href="words/total.xsl" />
  <xsl:include href="words/touchable.xsl" />
  <xsl:include href="words/track.xsl" />
  <xsl:include href="words/trigger.xsl" />
  <xsl:include href="words/type.xsl" />
  <xsl:include href="words/undo.xsl" />
  <xsl:include href="words/views.xsl" />
  <xsl:include href="words/wrap.xsl" />

  <xsl:output method="xml" indent="yes" encoding="UTF-8" />

  <!-- The program's name (volley_min), the game file it is made from and the
       date for the files' headers. -->
  <xsl:param name="name" select="'game'" />
  <xsl:param name="source" select="concat($name, '.xml')" />
  <xsl:param name="date" select="''" />
  <xsl:variable name="title" select="normalize-space(/game/window/@name)" />

  <xsl:template match="/">
    <xsl:call-template name="stop-at-gaps">
      <xsl:with-param name="target" select="'windows-cpp'" />
      <xsl:with-param name="source" select="$source" />
    </xsl:call-template>

    <xsl:for-each select="game">
      <xsl:variable name="verbs-text"><xsl:call-template name="verbs-file" /></xsl:variable>
      <xsl:variable name="header-text"><xsl:call-template name="header-file" /></xsl:variable>
      <xsl:variable name="game-text"><xsl:call-template name="game-file" /></xsl:variable>
      <xsl:variable name="main-text"><xsl:call-template name="main-file" /></xsl:variable>
      <exsl:document href="source/verbs.h" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($verbs-text)" /></xsl:call-template></exsl:document>
      <exsl:document href="source/{$name}.h" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($header-text)" /></xsl:call-template></exsl:document>
      <exsl:document href="source/{$name}.cpp" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($game-text)" /><xsl:with-param name="known" select="concat($verbs-text, $header-text)" /></xsl:call-template></exsl:document>
      <exsl:document href="source/main.cpp" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($main-text)" /></xsl:call-template></exsl:document>
      <xsl:if test="$drawn-by">
        <xsl:variable name="canvas-header-text"><xsl:call-template name="canvas-header" /></xsl:variable>
        <xsl:variable name="canvas-text"><xsl:call-template name="canvas-file" /></xsl:variable>
        <exsl:document href="source/canvas.h" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($canvas-header-text)" /></xsl:call-template></exsl:document>
        <exsl:document href="source/canvas.cpp" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($canvas-text)" /><xsl:with-param name="known" select="concat($verbs-text, $canvas-header-text)" /></xsl:call-template></exsl:document>
      </xsl:if>
      <xsl:if test="$viewed">
        <xsl:variable name="views-header-text"><xsl:call-template name="views-header" /></xsl:variable>
        <xsl:variable name="views-text"><xsl:call-template name="views-file" /></xsl:variable>
        <exsl:document href="source/views.h" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($views-header-text)" /></xsl:call-template></exsl:document>
        <exsl:document href="source/views.cpp" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($views-text)" /><xsl:with-param name="known" select="concat($verbs-text, $views-header-text)" /></xsl:call-template></exsl:document>
      </xsl:if>
      <xsl:if test="$sounds">
        <exsl:document href="source/sounds.h" method="text" encoding="UTF-8"><xsl:call-template name="sounds-header" /></exsl:document>
        <exsl:document href="source/sounds.cpp" method="text" encoding="UTF-8"><xsl:call-template name="sounds-file" /></exsl:document>
      </xsl:if>
      <xsl:if test="$pieces">
        <xsl:variable name="board-header-text"><xsl:call-template name="board-header" /></xsl:variable>
        <xsl:variable name="board-text"><xsl:call-template name="board-file" /></xsl:variable>
        <exsl:document href="source/board.h" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($board-header-text)" /></xsl:call-template></exsl:document>
        <exsl:document href="source/board.cpp" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($board-text)" /><xsl:with-param name="known" select="concat($verbs-text, $board-header-text)" /></xsl:call-template></exsl:document>
      </xsl:if>
      <xsl:if test="$bodies">
        <xsl:variable name="solver-header-text"><xsl:call-template name="solver-header" /></xsl:variable>
        <xsl:variable name="solver-text"><xsl:call-template name="solver-file" /></xsl:variable>
        <exsl:document href="source/bodies.h" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($solver-header-text)" /></xsl:call-template></exsl:document>
        <exsl:document href="source/bodies.cpp" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($solver-text)" /><xsl:with-param name="known" select="concat($verbs-text, $solver-header-text)" /></xsl:call-template></exsl:document>
      </xsl:if>
      <xsl:if test="$paged">
        <xsl:variable name="pages-header-text"><xsl:call-template name="pages-header" /></xsl:variable>
        <xsl:variable name="pages-text"><xsl:call-template name="pages-file" /></xsl:variable>
        <exsl:document href="source/pages.h" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($pages-header-text)" /></xsl:call-template></exsl:document>
        <exsl:document href="source/pages.cpp" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($pages-text)" /><xsl:with-param name="known" select="concat($verbs-text, $pages-header-text)" /></xsl:call-template></exsl:document>
      </xsl:if>
      <xsl:if test="$entries">
        <xsl:variable name="entry-header-text"><xsl:call-template name="entry-header" /></xsl:variable>
        <xsl:variable name="entry-text"><xsl:call-template name="entry-file" /></xsl:variable>
        <exsl:document href="source/entry.h" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($entry-header-text)" /></xsl:call-template></exsl:document>
        <exsl:document href="source/entry.cpp" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($entry-text)" /><xsl:with-param name="known" select="concat($verbs-text, $entry-header-text)" /></xsl:call-template></exsl:document>
      </xsl:if>
      <xsl:if test="$particles">
        <xsl:variable name="particles-header-text"><xsl:call-template name="particles-header" /></xsl:variable>
        <xsl:variable name="particles-text"><xsl:call-template name="particles-file" /></xsl:variable>
        <exsl:document href="source/particles.h" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($particles-header-text)" /></xsl:call-template></exsl:document>
        <exsl:document href="source/particles.cpp" method="text" encoding="UTF-8"><xsl:call-template name="with-headers"><xsl:with-param name="text" select="string($particles-text)" /><xsl:with-param name="known" select="concat($verbs-text, $particles-header-text)" /></xsl:call-template></exsl:document>
      </xsl:if>
      <xsl:if test="$demo">
        <exsl:document href="source/demo.h" method="text" encoding="UTF-8"><xsl:call-template name="demo-file" /></exsl:document>
      </xsl:if>
      <exsl:document href="CMakeLists.txt" method="text" encoding="UTF-8"><xsl:call-template name="cmake-file" /></exsl:document>
      <exsl:document href="README.md" method="text" encoding="UTF-8"><xsl:call-template name="readme-file" /></exsl:document>
      <exsl:document href=".gitignore" method="text" encoding="UTF-8"># where the game is built, and the built game
build/
output/
</exsl:document>
    </xsl:for-each>

    <generated target="windows-cpp" name="{$name}">
      <file path="source/verbs.h" />
      <file path="source/{$name}.h" />
      <file path="source/{$name}.cpp" />
      <file path="source/main.cpp" />
      <xsl:if test="$drawn-by">
        <file path="source/canvas.h" />
        <file path="source/canvas.cpp" />
      </xsl:if>
      <xsl:if test="$viewed">
        <file path="source/views.h" />
        <file path="source/views.cpp" />
      </xsl:if>
      <xsl:if test="$sounds">
        <file path="source/sounds.h" />
        <file path="source/sounds.cpp" />
      </xsl:if>
      <xsl:if test="$pieces">
        <file path="source/board.h" />
        <file path="source/board.cpp" />
      </xsl:if>
      <xsl:if test="$bodies">
        <file path="source/bodies.h" />
        <file path="source/bodies.cpp" />
      </xsl:if>
      <xsl:if test="$entries">
        <file path="source/entry.h" />
        <file path="source/entry.cpp" />
      </xsl:if>
      <xsl:if test="$paged">
        <file path="source/pages.h" />
        <file path="source/pages.cpp" />
      </xsl:if>
      <xsl:if test="$particles">
        <file path="source/particles.h" />
        <file path="source/particles.cpp" />
      </xsl:if>
      <xsl:if test="$demo"><file path="source/demo.h" /></xsl:if>
      <file path="CMakeLists.txt" />
      <file path="README.md" />
      <file path=".gitignore" />
      <license path="LICENSE" from="LICENSE" />
      <xsl:for-each select="$fonts"><asset path="{.}" /></xsl:for-each>
      <xsl:for-each select="$word-files"><asset path="{normalize-space(.)}" /></xsl:for-each>
      <xsl:for-each select="$picture-files | $recordings/path"><asset path="{normalize-space(.)}" /></xsl:for-each>
    </generated>
  </xsl:template>
</xsl:stylesheet>
