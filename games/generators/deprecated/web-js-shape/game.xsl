<?xml version="1.0" encoding="UTF-8"?>
<!-- game.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 24, 2026 -->

<!-- The page: <game>.html, its numbers, its things and its rules in a
     module script (its names its own, apart from the page's, such as
     window.top), then the few lines that play them on a canvas. Each thing is a
     plain object (where it is, how it moves, how big it is, and what it
     counts); the screens are a stack of their names. key() and pad() note
     which buttons are down and answer the presses of the screen on top;
     frame() plays the played screen: the keys held (and the computer's),
     everything moving, the window's edges, the meetings and the game's own
     tests. Each command is written by its verb's file (verbs/) in one of
     four modes: held (a key held, on who), edge (at one edge, on who and
     that edge), touch (on a meeting, on who and other) and do (anywhere).
     Nothing of the engine is in it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- What the game has, and so what it is written with. -->
  <!-- the game's own tests said on="start" or on="end" -->
  <xsl:variable name="once-tests" select="$played/conditions/condition[@on]" />
  <xsl:variable name="inputs" select="$states/inputs//input" />
  <!-- The keys that fill the screen with the page, or put it back in a
       window (an input beside the states holding <fullscreen />). -->
  <xsl:variable name="fullscreen-keys" select="/game/states/inputs/input[fullscreen]/button | /game/states/inputs/input[fullscreen]/@button" />
  <!-- actions a key presses once, each a function: those that hop or fire -->
  <xsl:variable name="pressed" select="($everything/actions/action | $states/objects/group/actions/action)[count(. | $dice-actions | $dice-groups/actions/action) != count($dice-actions | $dice-groups/actions/action)][hop or fire or spawn or slide or drop or jump or ((set or become) and not(move) and @name = //input/trigger/@action)][not(@name = //input[@on = 'hold']/trigger/@action)] | $goers/actions/action[go] | $hoppers/actions/action[not(track)]" />
  <xsl:variable name="held-inputs" select="$inputs[trigger][not(trigger/@action = $pressed/@name)][count(ancestor::state[1] | $dice-state) != count($dice-state)]" />
  <xsl:variable name="held-list">
    <xsl:for-each select="$held-inputs/@button | $held-inputs/button">
      <b><xsl:call-template name="button-of" /></b>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="held-keys" select="exsl:node-set($held-list)/b[not(. = preceding-sibling::b)][not(starts-with(., 'pad'))]" />
  <xsl:variable name="held-pads" select="exsl:node-set($held-list)/b[not(. = preceding-sibling::b)][starts-with(., 'pad')]" />
  <xsl:variable name="all-list">
    <xsl:for-each select="$inputs/@button | $inputs/button">
      <b><xsl:call-template name="button-of" /></b>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="all-keys" select="exsl:node-set($all-list)/b[not(. = preceding-sibling::b)][not(starts-with(., 'pad') or starts-with(., 'mouse.'))]" />
  <!-- mouse buttons pressed: click() -->
  <xsl:variable name="uses-clicks" select="boolean(exsl:node-set($all-list)/b[starts-with(., 'mouse.')])" />
  <!-- cells meeting on a slant too: touching() -->
  <xsl:variable name="touching" select="boolean($map-lists//*[self::count or self::trigger]/around[not(*)])" />
  <xsl:variable name="uses-pads" select="boolean(exsl:node-set($all-list)/b[starts-with(., 'pad')])" />
  <xsl:variable name="computer" select="$played/computer" />
  <xsl:variable name="moved" select="$things[@name = $held-inputs/trigger/@object]" />
  <xsl:variable name="owners" select="$taken[count(. | $things) = count($things)] | $shared[count(. | $things) = count($things)] | $played/objects/object[count(. | $things) = count($things)] | $played/objects/group[member[count(. | $things) = count($things)]]" />
  <xsl:variable name="edge-owners" select="$owners[collisions/collision[@edge]] | $grids[collisions/collision[@edge]] | $squads[(collisions | group/collisions)/collision[@edge]]" />
  <!-- grids whose cells move: the way across of their rows -->
  <xsl:variable name="moving-grids" select="$grids[row/velocity or group/velocity] | $squads | $loose-grids" />
  <!-- rules on meeting what is fired, by its name or its class: written
       with what is fired (fired-meetings) -->
  <xsl:variable name="on-fired" select="//collision[not(@edge)][not(ancestor::map)][@object = $fired/@name or @class = $fired/@class]" />
  <!-- (in a drift, everything meets by its outline: drifts.xsl) -->
  <xsl:variable name="touch-owners" select="(($owners[self::object][collisions/collision[not(@edge)][count(. | $on-fired) != count($on-fired) or @class = $squads/@class or @class = $loose-grids/@class][not(@class = $map-lists/@class)] or @name = $grids/collisions/collision/@object][count(. | $table-owners) != count($table-owners)]
      | $owners[self::group][collisions/collision[not(@edge)][count(. | $on-fired) != count($on-fired)]][not(member[count(. | $table-owners) = count($table-owners)])])[not($drift-sizes)][count(. | $rollers) != count($rollers)][not(collisions/collision[not(@edge)][@class = $rollers/@class])])[count(. | $runners) != count($runners)][not($runners) or collisions/collision[not(@edge)][not(@class = $runners/@class)]]" />
  <!-- what is fired and meets the window's edges, or things -->
  <xsl:variable name="fired-edges" select="$fired[collisions/collision[@edge]]" />
  <!-- squads in parts meeting a grid by class -->
  <xsl:variable name="grid-squads" select="$parted-squads[collisions/collision/@class = $grids/@class or @class = $grids/collisions/collision/@class]" />
  <!-- turning to chase or aim at another: wayTo(), wayToNearest() -->
  <xsl:variable name="steering" select="($everything | $squads | $crowds | $crowds/group | $fired)/timers/timer/*[self::chase or self::aim]" />
  <!-- what is fired with a timer once after a while, each its own -->
  <xsl:variable name="fired-once" select="$fired[timers/timer/after]" />
  <xsl:variable name="fired-touchers" select="$fired[collisions/collision[not(@edge)][not(@class = $map-lists/@class)] or @name = $on-fired/@object or @class = $on-fired/@class][not($drift-sizes)]" />
  <!-- things with timers, and grids whose cells each have them -->
  <!-- (a timer that only sends a thing round its path again is the path's: tracks.xsl) -->
  <xsl:variable name="timed" select="$things[timers/timer[not(follow)][not(normalize-space(after) = '0' and count(*) = 2 and become[@style][not(@object or @sprite)])]][not(maze)]" />
  <xsl:variable name="timed-cells" select="$grids[timers/timer] | $squads[timers/timer]" />
  <xsl:variable name="timed-lanes" select="$laned-squads[group/timers/timer]" />
  <!-- what has a timer of its own that goes off once: each its time left -->
  <!-- (a timer that puts another style's colours on as it starts is its start) -->
  <xsl:variable name="once-owners" select="$everything[timers/timer[after][not(normalize-space(after) = '0' and count(*) = 2 and become[@style][not(@object or @sprite)])]][not(maze)]" />
  <!-- the played screen's own timers; the screens that keep time while
       on top, for a timer after a while or the pictures they show in turn -->
  <xsl:variable name="state-timers" select="$played/timers/timer" />
  <xsl:variable name="timed-screens" select="$states[count(. | $played) != 1][timers/timer[after or every[../*[last()][self::pop]]] or objects/object[count(. | $screen-animated) = count($screen-animated)]]" />
  <!-- what touches by its picture's lit pixels -->
  <!-- touching by lit pixels; a picture that turns touches by its box -->
  <xsl:variable name="pixel-touchers" select="$owners[collisions/type = 'pixel'][not(heading or member/heading)][count(. | $shaped) != count($shaped)][not(member[count(. | $shaped) = count($shaped)])] | $grids[collisions/type = 'pixel'][@name = $on-fired/../../@name]" />
  <!-- grids whose cells are chipped by holes, each its own picture -->
  <xsl:variable name="holed" select="$grids[collisions/collision/hole]" />
  <xsl:variable name="new-game" select="boolean($inputs/reset[not(@object)])" />
  <xsl:variable name="reset-names" select="//reset/@object | //collision/reset[not(@object)]/ancestor::object[1]/@name" />
  <xsl:variable name="started" select="($things | $records)[not(@name = $kept/@name)][count(. | $things) = count($things)]
      [count(. | $records) = count($records) or .//random or @name = $reset-names] | $grids | $squads | $member-lists" />
  <!-- members that go back where they started: their start kept in their record -->
  <xsl:variable name="returners" select="$states/objects/group[member][collisions/collision/reset[not(@* or node())]]/member
      | $things[actions/action/reset[not(@* or node())] or @name = //reveal/@object]" />
  <!-- things that go out of play for a while, and what touches by a
       box pulled in from its picture's sides -->
  <!-- things only ever put somewhere by a command, never moving -->
  <xsl:variable name="put" select="$things[@name = exsl:node-set($placed-list)/n][not(velocity or parent::group/velocity or collisions or actions)][count(. | $moved) != count($moved)]" />
  <xsl:variable name="dying" select="$things[actions/action/die or collisions//collision/die or waiting or timers/timer/despawn[not(@object)] or @name = //despawn/@object or count(. | $scene-only) = count($scene-only)] | $roomed" />
  <xsl:variable name="hitboxed" select="$things[collisions/hitbox]" />
  <xsl:variable name="evenly-hitboxed" select="$hitboxed[collisions/hitbox[not(top or bottom or left or right) and (all or (horizontal and vertical))]]" />
  <!-- whether a rule passes over a touch while another is touched too -->
  <xsl:variable name="unless-grids" select="$grids[@class = //collision/@unless or @name = //collision/@unless]" />
  <!-- what is fired meeting a list (Tank Duel's shells and its logs): touchingAny() -->
  <xsl:variable name="fired-on-lists" select="$fired/collisions/collision[not(@edge)][@class = ($member-lists | $room-lists)/@class or @object = $member-lists/@name]" />
  <xsl:variable name="randoms" select="$everything//random | $dice-groups//random | $fallers//random | $grids//random | $squads//random | $crowds//random | $swarms//random | $walkers/timers/timer/wander" />
  <!-- the played screen's timers that go off once: each a countdown still to go, or null -->
  <xsl:variable name="once-timers" select="$state-timers[after]" />
  <xsl:variable name="deflects" select="$played//deflect" />
  <xsl:variable name="sounds" select="/game/sounds/sound" />
  <!-- The played screen's music, a sound that loops while it is on top. -->
  <xsl:variable name="music" select="$played/music" />
  <xsl:variable name="uses-people" select="boolean(//people or $computer)" />
  <!-- sounds that loop while a key is held (Tank Duel's engines): engineSounding() -->
  <xsl:variable name="looped" select="/game/sounds/sound[loop][@name = //action/play/@sound]" />
  <xsl:variable name="thrusts" select="boolean($things/actions/action/thrust | $things/parent::group/actions/action/thrust)" />
  <xsl:variable name="uses-angles" select="boolean($everything//sine | $everything//cosine | $deflects | $turners//fire | $turners/parent::group//fire | $grippers) or $thrusts" />
  <xsl:variable name="styles" select="/game/styles/style[@name = ($texts | $text-rows | $map-lists | $box-columns)/sprite/text/@style]" />
  <xsl:variable name="touch-bounces" select="$played/objects/object[count(. | $rollers | $runners) != count($rollers | $runners)]/collisions/collision[not(@edge)]/bounce | $member-lists/collisions/collision[not(@edge)]/bounce | $table-owners/parent::group/collisions/collision[not(@edge)]/bounce" />
  <!-- bounces that keep a share of the speed (Speedway's barriers): bounce(car, wall, 0.4) -->
  <xsl:variable name="bounce-shares" select="$touch-bounces[normalize-space(.) != ''][not(../@class = $courses/@class)][count(. | $round-bounces) != count($round-bounces)]" />
  <!-- a round thing's bounces off round ones: bounceOff(ball, awayFrom(post, ball), 1.3) -->
  <xsl:variable name="round-bounces" select="$played/objects/object[sprite/circle][count(. | $rollers) != count($rollers)]/collisions/collision[not(@edge)][@class = ($scene-lists | $things)[sprite/circle]/@class]/bounce" />
  <!-- the mouse, or pad 1's stick, steering a thing across: mouse() -->
  <xsl:variable name="mouse-input" select="$states/inputs//input[@axis = 'mouse.x' or @axis = 'pad1.x'][not(trigger/@object = $map-pieces/@name)]" />
  <!-- the mouse pointing a piece of a map to a cell: mouse(at) -->
  <xsl:variable name="pointing" select="$states/inputs//input[@axis = 'mouse.x' or @axis = 'mouse.y'][trigger/@object = $map-pieces/@name]" />
  <xsl:variable name="stick-input" select="$mouse-input[@axis = 'pad1.x']" />
  <!-- pictures with colours of their own, or their style's: a palette each -->
  <!-- grids whose kinds are pictures: a picture and colours by look -->
  <xsl:variable name="looked-grids" select="$looking-grids[group][(sprite | group/sprite)/bitmap]" />
  <xsl:variable name="colored-pictures" select="$pictures[color or @style = /game/styles/style[color]/@name]
      [@name = ($everything | $fired)/sprite/bitmap/@from or @name = $everything/parent::group/sprite/bitmap/@from
        or @name = $grids[count(. | $looked-grids) != count($looked-grids)]/sprite/bitmap/@from or @name = $marching/row/sprite/bitmap/@from
        or @name = $squads/sprite/bitmap/@from or @name = $scenes/objects/group[@name = $squads/@name]/sprite/bitmap/@from
        or @name = $states/objects/group[not(member)][columns or rows][count(. | $grids) != count($grids)]/sprite/bitmap/@from
        or @name = $stack-lists/sprite/bitmap/@from or @name = $swarms/descendant::group/sprite/bitmap/@from or @name = $chase-maps//sprite/bitmap/@from]
      [not(@name = $posing/sprite[position() &gt; 1]/bitmap/@from) or @name = ($everything[count(. | $posing) != count($posing)] | $fired | $posing/sprite[1] | $pose-colored/sprite)/descendant-or-self::sprite/bitmap/@from]" />
  <xsl:variable name="painted" select="boolean($colored-pictures | $looked-grids)" />
  <!-- the actions rules run, each a function of its own -->
  <xsl:variable name="called" select="($everything | $kinded-grids)/actions/action[count(. | $pressed | $dice-actions) != count($pressed | $dice-actions)][@name = //trigger[not(parent::input)]/@action]" />
  <!-- sounds that name their wave, slide or loudness, or have several notes -->
  <xsl:variable name="shaped-sounds" select="$sounds[@wave or note/@wave or note/@to or volume or count(note) &gt; 1]" />

  <!-- What the game is called: its window's name, or else the program's. -->
  <xsl:variable name="title">
    <xsl:choose>
      <xsl:when test="/game/window/@name != ''"><xsl:value-of select="/game/window/@name" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:variable>

  <!-- <game>.html -->
  <xsl:template name="page-file">
    <xsl:text>&lt;!DOCTYPE html&gt;&#10;</xsl:text>
    <xsl:value-of select="concat('&lt;!-- ', $name, '.html --&gt;&#10;&lt;!-- ', $title, ' --&gt;&#10;&lt;!-- author: beefviper --&gt;&#10;&lt;!-- date: ', $date, ' --&gt;&#10;')" />
    <xsl:value-of select="concat('&#10;&lt;!-- ', $title, ': its numbers, its things and its rules, then the page that&#10;     plays them. Open it in a browser. --&gt;&#10;')" />
    <xsl:text>&lt;html lang="en"&gt;
&lt;head&gt;
&lt;meta charset="utf-8"&gt;
&lt;title&gt;</xsl:text>
    <xsl:value-of select="$title" />
    <xsl:text>&lt;/title&gt;
&lt;style&gt;
	html, body { margin: 0; height: 100%; background: black; overflow: hidden; }
	body { display: flex; align-items: center; justify-content: center; }
&lt;/style&gt;
&lt;/head&gt;
&lt;body&gt;
&lt;canvas id="game"&gt;&lt;/canvas&gt;
&lt;script type="module"&gt;
const windowWidth = </xsl:text>
    <xsl:call-template name="value"><xsl:with-param name="node" select="window/width" /></xsl:call-template>
    <xsl:text>;&#10;const windowHeight = </xsl:text>
    <xsl:call-template name="value"><xsl:with-param name="node" select="window/height" /></xsl:call-template>
    <xsl:text>;&#10;</xsl:text>
    <xsl:call-template name="constants" />
    <xsl:call-template name="helpers" />
    <xsl:for-each select="$pictures">
      <xsl:value-of select="concat('&#10;// The ', @name, ' picture, a row a line: lit where it is not a dot.&#10;const ')" />
      <xsl:call-template name="picture-name" />
      <xsl:text> = [</xsl:text>
      <xsl:for-each select="row">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat('&quot;', normalize-space(.), '&quot;')" />
      </xsl:for-each>
      <xsl:text>];&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="flipped-pictures" />
    <xsl:if test="$cell-maps"><xsl:call-template name="map-constants" /></xsl:if>
    <xsl:call-template name="track-constants" />
    <xsl:call-template name="course-constants" />
    <xsl:call-template name="shape-constants" />
    <xsl:call-template name="drift-constants" />
    <xsl:if test="$tabled-scenes"><xsl:call-template name="scene-table" /></xsl:if>
    <xsl:for-each select="$started">
      <xsl:choose>
        <xsl:when test="count(. | $squads) = count($squads)"><xsl:call-template name="squad-start-function" /></xsl:when>
        <xsl:when test="count(. | $grids) = count($grids)"><xsl:call-template name="grid-start-function" /></xsl:when>
        <xsl:when test="count(. | $member-lists) = count($member-lists)"><xsl:call-template name="list-start-function" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="start-function" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:call-template name="map-functions" />
    <xsl:if test="$ground-maps/group/timers">
      <xsl:text>&#10;// The walls that turn round together.&#10;</xsl:text>
      <xsl:call-template name="wall-timer-fields" />
    </xsl:if>
    <xsl:if test="$animated-squads or $animated-grids">
      <xsl:text>&#10;// The pictures of a group that flaps, all together.&#10;</xsl:text>
      <xsl:for-each select="$animated-squads | $animated-grids">
        <xsl:text>let </xsl:text>
        <xsl:call-template name="squad-picture-timer" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:value-of select="concat('; // until the ', substring(concat(../../@name, $quote, 's '), 1, number(count(. | $scene-squads) = count($scene-squads)) * 99), @name, ' show their next picture&#10;')" />
      </xsl:for-each>
    </xsl:if>
    <xsl:text>
// Each thing on the screen: where it is, how it moves, how big it is</xsl:text>
    <xsl:if test="$records">, and what it counts</xsl:if>
    <xsl:text>.&#10;</xsl:text>
    <xsl:if test="$uses-people"><xsl:text>let people = 1;&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$everything[count(. | $things | $records) = count($things | $records)] | $grids | $squads | $member-lists">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text> = </xsl:text>
      <xsl:choose>
        <xsl:when test="self::group/waiting and count(. | $revealed-grids) = count($revealed-grids)">[]</xsl:when>
        <xsl:otherwise><xsl:call-template name="start-value" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>;&#10;</xsl:text>
      <xsl:if test="count(. | $revealed-grids) = count($revealed-grids)">
        <xsl:text>let </xsl:text>
        <xsl:call-template name="out-name" />
        <xsl:choose>
          <xsl:when test="waiting">
            <xsl:text> = </xsl:text>
            <xsl:call-template name="start-value" />
            <xsl:value-of select="concat('; // ', @name, ' waiting, a cell at a time, until revealed&#10;')" />
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat(' = []; // ', @name, ' out of play, until revealed&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
    </xsl:for-each>
    <xsl:for-each select="$fired | $scattered">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="fired-list-name" />
      <xsl:text> = [];&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="course-lets" />
    <xsl:call-template name="ground-lets" />
    <xsl:call-template name="map-lets" />
    <xsl:call-template name="stack-state" />
    <xsl:call-template name="swarm-state" />
    <xsl:call-template name="school-state" />
    <xsl:call-template name="chase-state" />
    <xsl:call-template name="drift-state" />
    <xsl:if test="$crawlers"><xsl:call-template name="crawl-lists" /></xsl:if>
    <xsl:if test="$dice-state"><xsl:call-template name="dice-state" /></xsl:if>
    <xsl:call-template name="sky-state" />
    <xsl:call-template name="ranked-state" />
    <xsl:if test="$undoes"><xsl:text>let history = []; // before each move, the last last&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$scene-timers">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="timer-name" />
      <xsl:value-of select="concat(' = 0; // the ', $scene-word, $quote, 's ', @name, ' timer&#10;')" />
    </xsl:for-each>
    <xsl:if test="$scene-once-timers">
      <xsl:value-of select="concat('let ', $scene-time, ' = 0; // how long the ', $scene-word, ' has gone on&#10;')" />
    </xsl:if>
    <xsl:for-each select="$state-timers">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every | after" /></xsl:call-template>
      <xsl:text>;</xsl:text>
      <xsl:if test="after"><xsl:text> // until it goes off, once; null when it has</xsl:text></xsl:if>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$marching">
      <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
      <xsl:value-of select="concat('let ', $cell, 'Frame = 0; // which of their ', count(animation/frame), ' pictures the ', @name, ' show&#10;')" />
      <xsl:value-of select="concat('let ', $cell, 'Time = 0; // since the ', @name, ' last stepped&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$timed-screens">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="screen-time" />
      <xsl:value-of select="concat(' = 0; // how long the ', @name, ' screen has been on top&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$once-tests">
      <xsl:variable name="once"><xsl:call-template name="once-name" /></xsl:variable>
      <xsl:value-of select="concat('let ', $once, 'Held = false; // whether its test held last frame&#10;let ', $once, 'Due = false; // it has started (or ended) holding, its turn to come&#10;')" />
    </xsl:for-each>
    <xsl:if test="$tabled-scenes"><xsl:call-template name="scene-start-function" /></xsl:if>
    <xsl:call-template name="room-functions" />
    <xsl:call-template name="maze-functions" />
    <xsl:call-template name="light-functions" />
    <xsl:call-template name="flipper-functions" />
    <xsl:call-template name="faller-functions" />
    <xsl:call-template name="crawl-functions" />
    <xsl:if test="$dice-state"><xsl:call-template name="dice-functions" /></xsl:if>
    <xsl:for-each select="$rule-looped">
      <xsl:text>&#10;let </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' on')" /></xsl:call-template>
      <xsl:value-of select="concat(' = false; // the ', @name, ' going round, from a rule till silenced&#10;')" />
    </xsl:for-each>
    <xsl:if test="$screens">
      <xsl:text>&#10;// The screens, the one on top played.&#10;let screens = [</xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$states[1]/@name" /></xsl:call-template>
      <xsl:text>];
function screen() { return screens[screens.length - 1]; }
</xsl:text>
    </xsl:if>
    <xsl:if test="$new-game">
      <xsl:text>
// A new game: everything as it starts but what is kept, from the first screen.
function newGame() {
</xsl:text>
      <xsl:for-each select="($things | $records)[not(@name = $kept/@name)][count(. | $taken) != count($taken)] | $grids[count(. | $taken-grids) != count($taken-grids)] | $member-lists">
        <xsl:call-template name="grid-starts" />
      </xsl:for-each>
      <xsl:for-each select="$cell-maps[count(. | $scene-maps) != count($scene-maps)]">
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="map-start-name" />
        <xsl:text>();&#10;</xsl:text>
      </xsl:for-each>
      <xsl:call-template name="stack-starts" />
      <xsl:call-template name="swarm-starts" />
      <xsl:call-template name="school-starts" />
    <xsl:call-template name="chase-starts" />
      <xsl:call-template name="drift-starts" />
      <xsl:call-template name="sky-starts" />
      <xsl:call-template name="dice-starts" />
      <xsl:if test="$tabled-scenes"><xsl:value-of select="concat('&#9;', $scene-start, '(0);&#10;')" /></xsl:if>
      <xsl:if test="$undoes"><xsl:text>&#9;history = [];&#10;</xsl:text></xsl:if>
      <xsl:for-each select="$rule-looped">
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' on')" /></xsl:call-template>
        <xsl:text> = false;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$fired | $scattered">
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="fired-list-name" />
        <xsl:text> = [];&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$state-timers">
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="timer-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="every | after" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$marching">
        <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;', $cell, 'Frame = 0;&#10;&#9;', $cell, 'Time = 0;&#10;')" />
      </xsl:for-each>
      <xsl:call-template name="room-start" />
      <xsl:if test="$turn-takers"><xsl:text>&#9;giveTurn(0);&#10;</xsl:text></xsl:if>
      <xsl:if test="$screens">
        <xsl:text>&#9;screens = [</xsl:text>
        <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$states[1]/@name" /></xsl:call-template>
        <xsl:text>];&#10;</xsl:text>
      </xsl:if>
      <xsl:text>}&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="turn-functions" />
    <xsl:if test="$kept">
      <xsl:call-template name="keep-functions" />
    </xsl:if>
    <xsl:if test="$sounds and not($shaped-sounds)">
      <xsl:call-template name="sound-function" />
    </xsl:if>
    <xsl:if test="$shaped-sounds">
      <xsl:call-template name="shaped-sound-function" />
    </xsl:if>
    <xsl:call-template name="key-function" />
    <xsl:if test="$uses-pads">
      <xsl:call-template name="pad-function" />
    </xsl:if>
    <xsl:if test="$uses-clicks">
      <xsl:call-template name="click-function" />
    </xsl:if>
    <xsl:if test="$pointing">
      <xsl:call-template name="pointing-function" />
    </xsl:if>
    <xsl:if test="$mouse-input">
      <xsl:call-template name="mouse-function" />
    </xsl:if>
    <xsl:call-template name="frame-function" />
    <xsl:for-each select="$called[count(../.. | $classed) != count($classed) or count(../.. | $classed-first) = count($classed-first)]">
      <xsl:call-template name="action-function" />
    </xsl:for-each>
    <xsl:for-each select="$pressed[count(../.. | $classed) != count($classed) or count(../.. | $classed-first) = count($classed-first)]">
      <xsl:call-template name="pressed-function" />
    </xsl:for-each>
    <xsl:for-each select="$holed">
      <xsl:call-template name="hole-function" />
    </xsl:for-each>
    <xsl:if test="$computer and not($dice-state)">
      <xsl:call-template name="computer-function" />
    </xsl:if>
    <xsl:call-template name="page-script" />
    <xsl:text>&lt;/script&gt;
&lt;/body&gt;
&lt;/html&gt;
</xsl:text>
  </xsl:template>

  <!-- The game's <variables> and the objects' that nothing changes, each a
       constant: those the game reads. -->
  <xsl:template name="constants">
    <xsl:variable name="written">
      <xsl:for-each select="/game/variables/variable">
        <xsl:variable name="named" select="@name" />
        <xsl:if test="//*[not(*[not(self::search)])][normalize-space(.) = $named][count(. | current()) != 1]">
          <xsl:text>const </xsl:text>
          <xsl:call-template name="number-name"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text> = </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:for-each select="$everything/variables/variable | $states/objects/group[count(. | $marching | $schools | $dice-groups) != count($marching | $schools | $dice-groups)]/variables/variable">
        <xsl:variable name="kind"><xsl:call-template name="variable-kind" /></xsl:variable>
        <xsl:variable name="owner" select="../.." />
        <xsl:variable name="named" select="@name" />
        <xsl:if test="$kind = 'constant' and //*[not(*)][normalize-space(.) = concat($owner/@name, '.', $named) or normalize-space(.) = concat($owner/member/@name, '.', $named)
            or (self::self and normalize-space(.) = $named and ancestor::*[@name = $owner/@name])]">
          <xsl:text>const </xsl:text>
          <xsl:call-template name="constant-name" />
          <xsl:text> = </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="string($written) != ''">
      <xsl:value-of select="concat('&#10;', $written)" />
    </xsl:if>
  </xsl:template>

  <!-- startBall: the ball as it starts, and starts again. -->
  <xsl:template name="start-name">
    <xsl:param name="object" select="." />
    <xsl:variable name="camel"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('start', translate(substring($camel, 1, 1), $lower, $upper), substring($camel, 2))" />
  </xsl:template>

  <!-- What a thing or record is as it starts: its start function's, or
       written out. -->
  <!-- ice = startIce();, or for a grid whose cells wait, house = []; houseOut = startHouse(); -->
  <xsl:template name="grid-starts">
    <xsl:param name="indent" select="'&#9;'" />
    <xsl:value-of select="$indent" />
    <xsl:call-template name="object-name" />
    <xsl:text> = </xsl:text>
    <xsl:choose>
      <xsl:when test="self::group/waiting and count(. | $revealed-grids) = count($revealed-grids)">[]</xsl:when>
      <xsl:otherwise><xsl:call-template name="start-value" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>;&#10;</xsl:text>
    <xsl:if test="count(. | $revealed-grids) = count($revealed-grids)">
      <xsl:value-of select="$indent" />
      <xsl:call-template name="out-name" />
      <xsl:text> = </xsl:text>
      <xsl:choose>
        <xsl:when test="waiting"><xsl:call-template name="start-value" /></xsl:when>
        <xsl:otherwise>[]</xsl:otherwise>
      </xsl:choose>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="start-value">
    <xsl:choose>
      <!-- a scene's own group, in a later scene: none yet -->
      <xsl:when test="count(. | $scene-squads) = count($scene-squads) and count(../.. | $scenes[1]) != 1">[]</xsl:when>
      <xsl:when test="count(. | $started) = count($started)">
        <xsl:call-template name="start-name" />
        <xsl:text>()</xsl:text>
      </xsl:when>
      <xsl:when test="count(. | $things) = count($things)">
        <xsl:text>{ position: </xsl:text>
        <xsl:call-template name="pair"><xsl:with-param name="of" select="position | parent::group/position[not(current()/position)]" /></xsl:call-template>
        <xsl:text>, velocity: </xsl:text>
        <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity | parent::group/velocity[not(current()/velocity)]" /></xsl:call-template>
        <xsl:text>, size: </xsl:text>
        <xsl:call-template name="size" />
        <!-- (with rooms, every thing: whether it is in the room the hero is in) -->
        <xsl:if test="count(. | $dying) = count($dying) or $rooms"><xsl:value-of select="concat(', inPlay: ', string(not(waiting)))" /></xsl:if>
        <xsl:if test="count(. | $roomed) = count($roomed)">, away: false</xsl:if>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="parts">
          <xsl:call-template name="record-parts" />
        </xsl:variable>
        <xsl:text>{ </xsl:text>
        <xsl:for-each select="exsl:node-set($parts)/part">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:value-of select="." />
        </xsl:for-each>
        <xsl:text> }</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- look: "easy", level: 1: a record's look and live variables as they start. -->
  <xsl:template name="record-parts">
    <xsl:param name="start" select="false()" />
    <xsl:variable name="object" select="." />
    <xsl:if test="count(. | $thrusters) = count($thrusters)"><part>thrusting: false</part></xsl:if>
    <xsl:if test="count(sprite) &gt; 1 and count(. | $thrusters) != count($thrusters)">
      <part><xsl:value-of select="concat('look: &quot;', (animation[count(current() | $looping-looks) = count($looping-looks)] | sprite[count(current() | $looping-looks) != count($looping-looks)])[1]/@name, '&quot;')" /></part>
    </xsl:if>
    <xsl:for-each select="variables/variable | parent::group/variables/variable">
      <xsl:variable name="kind"><xsl:call-template name="variable-kind" /></xsl:variable>
      <xsl:if test="$kind = 'live'">
        <part>
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$object" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        </part>
      </xsl:if>
    </xsl:for-each>
    <!-- a record's own timers, wound up (a thing's are its start's) -->
    <xsl:if test="count(. | $things) != count($things)">
      <xsl:for-each select="timers/timer">
        <part>
          <xsl:call-template name="timer-name" />
          <xsl:text>: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="every | after" /><xsl:with-param name="self" select="$object" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        </part>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- The small functions the rules are written with, those they use. -->
  <xsl:template name="helpers">
    <xsl:variable name="parts">
      <xsl:if test="$uses-angles">
        <part>function sine(degrees) { return Math.sin(degrees * Math.PI / 180); }
function cosine(degrees) { return Math.cos(degrees * Math.PI / 180); }
</part>
      </xsl:if>
      <xsl:if test="$thrusts">
        <part>// Faster by `amount` the way a thing points.
function speedUp(thing, amount) {
	thing.velocity.x += sine(thing.heading) * amount;
	thing.velocity.y -= cosine(thing.heading) * amount;
}
</part>
      </xsl:if>
      <xsl:if test="$cell-maps"><xsl:call-template name="map-helpers" /></xsl:if>
      <xsl:if test="$randoms">
        <part>function between(min, max) { return min + Math.random() * (max - min); }
</part>
      </xsl:if>
      <xsl:if test="//text/letter">
        <part>// A number as a letter: 0 is A and 25 Z, round again past either end.
function letterOf(number) { return String.fromCharCode(65 + (number % 26 + 26) % 26); }
</part>
      </xsl:if>
      <xsl:if test="$steering">
        <part>// The way from a thing's middle to another's, one long; none when they are at one place.
function wayTo(thing, other) {
	const x = other.position.x + other.size.x / 2 - (thing.position.x + thing.size.x / 2);
	const y = other.position.y + other.size.y / 2 - (thing.position.y + thing.size.y / 2);
	const distance = Math.hypot(x, y);
	return distance === 0 ? null : { x: x / distance, y: y / distance };
}
</part>
      </xsl:if>
      <xsl:if test="$steering[@object = $grids/@name or @object = $grids/@class]">
        <part>// The way to the nearest of a list; none when it is empty.
function wayToNearest(thing, list) {
	let nearest = null;
	let closest = 0;
	for (const one of list) {
		const x = one.position.x + one.size.x / 2 - (thing.position.x + thing.size.x / 2);
		const y = one.position.y + one.size.y / 2 - (thing.position.y + thing.size.y / 2);
		if (!nearest || x * x + y * y &lt; closest) {
			nearest = one;
			closest = x * x + y * y;
		}
	}
	return nearest ? wayTo(thing, nearest) : null;
}
</part>
      </xsl:if>
      <xsl:if test="$steering[ancestor::*[heading]] or $followers">
        <part>// The heading a way points: degrees clockwise from straight up.
function headingOf(way) { return Math.atan2(way.x, -way.y) * 180 / Math.PI; }
</part>
      </xsl:if>
      <xsl:if test="$touch-owners[count(. | $shaped) != count($shaped)] or $rollers or $schools or $chase-maps or $fired-touchers or $cell-touchers or $grid-squads or ($table-owners | $ruled-lists)/collisions/collision[not(@edge)][@class = ($member-lists | $scene-lists)[not(sprite/circle)]/@class]">
        <part>function touching(a, b) {
	return a.position.x &lt; b.position.x + b.size.x &amp;&amp; b.position.x &lt; a.position.x + a.size.x
		&amp;&amp; a.position.y &lt; b.position.y + b.size.y &amp;&amp; b.position.y &lt; a.position.y + a.size.y;
}
</part>
      </xsl:if>
      <xsl:if test="$cell-touchers">
        <xsl:variable name="map" select="$map-lists[@class = $cell-classes][1]/.." />
        <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$map" /></xsl:call-template></xsl:variable>
        <part>
          <xsl:value-of select="concat('// Whether a thing overlaps a cell of the ', $map/@name, '.&#10;function touchingCell(thing, spot) {&#10;')" />
          <xsl:value-of select="concat('&#9;const corner = { x: ', $named, 'Position.x + spot.column * ', $named, 'Tile.x, y: ', $named, 'Position.y + spot.row * ', $named, 'Tile.y };&#10;')" />
          <xsl:value-of select="concat('&#9;return touching(thing, { position: corner, size: ', $named, 'Tile });&#10;}&#10;')" />
        </part>
      </xsl:if>
      <xsl:if test="$footed">
        <part>// Coming down onto the top of what it meets (its feet above that
// before this step, not going up): put on it, its fall stopped.
function landOn(thing, onto, elapsed) {
	if (thing.velocity.y &lt; 0 || thing.position.y + thing.size.y - thing.velocity.y * elapsed &gt; onto.position.y + 0.5) { return false; }
	thing.position.y = onto.position.y - thing.size.y;
	thing.velocity.y = 0;
	return true;
}
</part>
      </xsl:if>
      <xsl:if test="$climbers[actions/action/climb/@class = $ladder-grids/@class][collisions/collision[land]/@class = $grids/@class]">
        <part>// Something of `floors` under it within 2 of `feet`, to step off a ladder onto.
function floorAt(climber, floors, feet) {
	return floors.some((floor) =&gt; climber.position.x &lt; floor.position.x + floor.size.x &amp;&amp; floor.position.x &lt; climber.position.x + climber.size.x
		&amp;&amp; Math.abs(floor.position.y - feet) &lt;= 2);
}
</part>
      </xsl:if>
      <xsl:if test="$climbers">
        <part>// At a ladder: its middle across within it, its feet from its top to its bottom.
function atLadder(climber, ladder) {
	const middle = climber.position.x + climber.size.x / 2;
	const feet = climber.position.y + climber.size.y;
	return middle &gt;= ladder.position.x &amp;&amp; middle &lt;= ladder.position.x + ladder.size.x
		&amp;&amp; feet &gt;= ladder.position.y - 0.5 &amp;&amp; feet &lt;= ladder.position.y + ladder.size.y + 0.5;
}
</part>
      </xsl:if>
      <xsl:if test="count($hitboxed) &gt; count($evenly-hitboxed) or $fallers/collisions/hitbox">
        <part>// A thing's box pulled in from each side by so much.
function inset(thing, fromLeft, fromTop, fromRight, fromBottom) {
	return {
		position: { x: thing.position.x + fromLeft, y: thing.position.y + fromTop },
		velocity: thing.velocity,
		size: { x: thing.size.x - fromLeft - fromRight, y: thing.size.y - fromTop - fromBottom },
	};
}
</part>
      </xsl:if>
      <xsl:if test="$hitboxed and count($hitboxed) = count($evenly-hitboxed)">
        <part>// A thing's box pulled in at the sides by `across` and at the top and bottom by `down`.
function inset(thing, across, down) {
	return {
		position: { x: thing.position.x + across, y: thing.position.y + down },
		velocity: thing.velocity,
		size: { x: thing.size.x - 2 * across, y: thing.size.y - 2 * down },
	};
}
</part>
      </xsl:if>
      <xsl:if test="$unless-grids or $fired-on-lists or $room-lists">
        <part>function touchingAny(thing, list) { return list.some(one =&gt; touching(thing, one)); }
</part>
      </xsl:if>
      <xsl:if test="$pixel-touchers">
        <part>// Whether a lit pixel of `picture`, drawn over `thing`, overlaps `other`.
function touchingPixels(thing, picture, other) {
	if (!touching(thing, other)) { return false; }
	const pixelSize = { x: thing.size.x / picture[0].length, y: thing.size.y / picture.length };
	for (let row = 0; row &lt; picture.length; ++row) {
		for (let column = 0; column &lt; picture[row].length; ++column) {
			if (picture[row][column] === ".") { continue; }
			const lit = { position: { x: thing.position.x + column * pixelSize.x, y: thing.position.y + row * pixelSize.y }, size: pixelSize };
			if (touching(lit, other)) { return true; }
		}
	}
	return false;
}
</part>
      </xsl:if>
      <xsl:call-template name="table-helpers" />
      <xsl:call-template name="track-helpers" />
      <xsl:call-template name="course-helpers" />
      <xsl:call-template name="ground-helpers" />
      <xsl:call-template name="shape-helpers" />
      <xsl:call-template name="drift-helpers" />
      <xsl:call-template name="flipper-helpers" />
      <xsl:call-template name="faller-helpers" />
      <xsl:if test="$crawlers"><xsl:call-template name="crawl-helpers" /></xsl:if>
      <xsl:if test="$judges"><part><xsl:call-template name="dice-helpers" /></part></xsl:if>
      <xsl:call-template name="room-helpers" />
      <xsl:call-template name="crowd-helpers" />
      <xsl:call-template name="seek-helpers" />
      <xsl:call-template name="stack-helpers" />
      <xsl:call-template name="hop-helpers" />
      <xsl:if test="$bounce-shares">
        <part>// Off the side of `other` it hit, if it is going into it: its speed into
// that side turned round, keeping `share` of it.
function bounce(thing, other, share) {
	const apart = {
		x: thing.position.x + thing.size.x / 2 - (other.position.x + other.size.x / 2),
		y: thing.position.y + thing.size.y / 2 - (other.position.y + other.size.y / 2),
	};
	const reach = { x: (thing.size.x + other.size.x) / 2, y: (thing.size.y + other.size.y) / 2 };
	if (reach.x - Math.abs(apart.x) &lt; reach.y - Math.abs(apart.y)) {
		if ((apart.x &lt; 0) === (thing.velocity.x &gt; 0)) { thing.velocity.x *= -share; }
	} else if ((apart.y &lt; 0) === (thing.velocity.y &gt; 0)) { thing.velocity.y *= -share; }
}
</part>
      </xsl:if>
      <xsl:if test="$touch-bounces and not($bounce-shares)">
        <part>// Off the side of `other` it hit: its speed into that side turned round.
function bounce(thing, other) {
	const apart = {
		x: thing.position.x + thing.size.x / 2 - (other.position.x + other.size.x / 2),
		y: thing.position.y + thing.size.y / 2 - (other.position.y + other.size.y / 2),
	};
	const reach = { x: (thing.size.x + other.size.x) / 2, y: (thing.size.y + other.size.y) / 2 };
	if (reach.x - Math.abs(apart.x) &lt; reach.y - Math.abs(apart.y)) {
		thing.velocity.x = apart.x &lt; 0 ? -Math.abs(thing.velocity.x) : Math.abs(thing.velocity.x);
	} else {
		thing.velocity.y = apart.y &lt; 0 ? -Math.abs(thing.velocity.y) : Math.abs(thing.velocity.y);
	}
}
</part>
      </xsl:if>
      <xsl:if test="$deflects">
        <part>// Off the side of `other` it hit, at the same speed, up to `degrees` off
// straight out: steeper the further from that side's middle, towards the
// end it hit nearer to.
function deflect(thing, other, degrees) {
	const middle = { x: thing.position.x + thing.size.x / 2, y: thing.position.y + thing.size.y / 2 };
	const otherMiddle = { x: other.position.x + other.size.x / 2, y: other.position.y + other.size.y / 2 };
	const apart = { x: middle.x - otherMiddle.x, y: middle.y - otherMiddle.y };
	const reach = { x: (thing.size.x + other.size.x) / 2, y: (thing.size.y + other.size.y) / 2 };
	const speed = Math.hypot(thing.velocity.x, thing.velocity.y);

	if (reach.x - Math.abs(apart.x) &lt; reach.y - Math.abs(apart.y)) {
		// its left or right side
		const away = apart.x &lt; 0 ? -1 : 1;
		const angle = degrees * Math.max(-1, Math.min(1, apart.y / (other.size.y / 2)));
		thing.velocity = { x: away * speed * cosine(angle), y: speed * sine(angle) };
		thing.position.x = otherMiddle.x + away * reach.x - thing.size.x / 2;
	} else {
		// its top or bottom
		const away = apart.y &lt; 0 ? -1 : 1;
		const angle = degrees * Math.max(-1, Math.min(1, apart.x / (other.size.x / 2)));
		thing.velocity = { x: speed * sine(angle), y: away * speed * cosine(angle) };
		thing.position.y = otherMiddle.y + away * reach.y - thing.size.y / 2;
	}
}
</part>
      </xsl:if>
    </xsl:variable>
    <xsl:for-each select="exsl:node-set($parts)/part">
      <xsl:text>&#10;</xsl:text>
      <xsl:value-of select="." />
    </xsl:for-each>
  </xsl:template>

  <!-- { x: ..., y: ... } of a <position> or <velocity>, a member's axis its
       group's when it leaves it out; 0, 0 when there is none. -->
  <xsl:template name="pair">
    <xsl:param name="of" />
    <xsl:param name="self" select="." />
    <xsl:param name="start" select="false()" />
    <xsl:choose>
      <xsl:when test="$of">
        <xsl:variable name="kin" select="$self/parent::group/*[name() = name($of[1])]" />
        <xsl:text>{ x: </xsl:text>
        <xsl:call-template name="axis-value"><xsl:with-param name="node" select="$of/x | $kin/x[not($of/x)]" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="axis" select="'x'" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:text>, y: </xsl:text>
        <xsl:call-template name="axis-value"><xsl:with-param name="node" select="$of/y | $kin/y[not($of/y)]" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="axis" select="'y'" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:otherwise>{ x: 0, y: 0 }</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- One axis of a pair: its value, or 0 when the file leaves it out. -->
  <xsl:template name="axis-value">
    <xsl:param name="node" />
    <xsl:param name="self" />
    <xsl:param name="axis" />
    <xsl:param name="start" />
    <xsl:choose>
      <xsl:when test="$node"><xsl:call-template name="value"><xsl:with-param name="node" select="$node" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="axis" select="$axis" /><xsl:with-param name="start" select="$start" /></xsl:call-template></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- { x: width, y: height } of its rectangle or picture, or its group's,
       or its kinds' when they are all one size. -->
  <xsl:template name="size">
    <xsl:variable name="sprite" select="(sprite | parent::group/sprite | group[1]/sprite)[1]" />
    <xsl:variable name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" />
    <xsl:choose>
      <xsl:when test="$sprite/line or $sprite/drawing"><xsl:call-template name="lines-size" /></xsl:when>
      <xsl:when test="$sprite/polygon"><xsl:call-template name="ground-extent" /></xsl:when>
      <xsl:when test="not($sprite)">{ x: 0, y: 0 }</xsl:when>
      <xsl:when test="$bitmap">
        <xsl:variable name="turned" select="count(. | $turners) = count($turners)" />
        <xsl:variable name="x"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'x'" /><xsl:with-param name="turned" select="$turned" /></xsl:call-template></xsl:variable>
        <xsl:variable name="y"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'y'" /><xsl:with-param name="turned" select="$turned" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('{ x: ', $x, ', y: ', $y, ' }')" />
      </xsl:when>
      <xsl:when test="$sprite/circle">
        <!-- a circle: the box round it -->
        <xsl:variable name="across"><xsl:call-template name="circle-across"><xsl:with-param name="circle" select="$sprite/circle" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('{ x: ', $across, ', y: ', $across, ' }')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>{ x: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$sprite/rectangle/width" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, y: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$sprite/rectangle/height" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- startBall(): its numbers drawn at random (drawn again each time),
       then the thing: its place, way and size, and what it counts. -->
  <xsl:template name="start-function">
    <xsl:variable name="object" select="." />
    <xsl:text>&#10;</xsl:text>
    <xsl:if test="@name = $reset-names">
      <xsl:value-of select="concat('// The ', @name, ' as it starts, and starts again.&#10;')" />
    </xsl:if>
    <xsl:text>function </xsl:text>
    <xsl:call-template name="start-name" />
    <xsl:text>() {&#10;</xsl:text>
    <xsl:for-each select="variables/variable | parent::group/variables/variable">
      <xsl:variable name="kind"><xsl:call-template name="variable-kind" /></xsl:variable>
      <xsl:if test="$kind = 'start'">
        <xsl:text>&#9;const </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$object" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:variable name="returns" select="count(. | $returners) = count($returners)" />
    <xsl:choose>
      <!-- words: where they are is worked out as they are drawn -->
      <xsl:when test="count(. | $word-things) = count($word-things)">
        <xsl:text>&#9;return {&#10;</xsl:text>
      </xsl:when>
      <xsl:when test="$returns">
        <!-- where it starts, kept to go back to -->
        <xsl:text>&#9;const position = </xsl:text>
        <xsl:call-template name="pair"><xsl:with-param name="of" select="position | parent::group/position[not(current()/position)]" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
        <xsl:text>;&#10;&#9;return {&#10;&#9;&#9;position,</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#9;return {&#10;&#9;&#9;position: </xsl:text>
        <xsl:call-template name="pair"><xsl:with-param name="of" select="position | parent::group/position[not(current()/position)]" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
        <xsl:text>,</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="count(. | $word-things) != count($word-things)">
      <xsl:text>&#10;&#9;&#9;velocity: </xsl:text>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity | parent::group/velocity[not(current()/velocity)]" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
      <xsl:text>,&#10;&#9;&#9;size: </xsl:text>
      <xsl:call-template name="size" />
      <xsl:text>,&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$returns and count(. | $word-things) != count($word-things)"><xsl:text>&#9;&#9;start: { ...position },&#10;</xsl:text></xsl:if>
    <xsl:if test="count(. | $dying) = count($dying) or ($rooms and count(. | $things) = count($things))"><xsl:text>&#9;&#9;inPlay: </xsl:text><xsl:value-of select="string(not(waiting))" /><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:call-template name="room-start-parts" />
    <xsl:call-template name="light-start-parts" />
    <xsl:if test="heading/@update = 'live'">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="worked"><xsl:call-template name="value"><xsl:with-param name="node" select="heading" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
      <xsl:text>&#9;&#9;// degrees clockwise from straight up, worked out from its own numbers&#10;&#9;&#9;heading() { return </xsl:text>
      <xsl:call-template name="replace"><xsl:with-param name="text" select="$worked" /><xsl:with-param name="from" select="concat($named, '.')" /><xsl:with-param name="to" select="'this.'" /></xsl:call-template>
      <xsl:text>; },&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $turners) = count($turners) and $headings-change and not(heading/@update = 'live')">
      <xsl:text>&#9;&#9;heading: </xsl:text>
      <xsl:value-of select="normalize-space((heading | parent::group/heading)[last()])" />
      <xsl:text>, // degrees clockwise from straight up&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="follower-start" />
    <xsl:if test="timers/timer/aim or (count(. | $classed) = count($classed) and $classed[@class = current()/@class]/timers/timer/aim)"><xsl:text>&#9;&#9;aim: { x: 0, y: -1 }, // the way what it fires goes&#10;</xsl:text></xsl:if>
    <xsl:if test="count(. | $facers) = count($facers)">
      <xsl:text>&#9;&#9;facing: { </xsl:text>
      <xsl:call-template name="facing-way" />
      <xsl:text> }, // the way it last moved, what it fires goes that way&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $fliers) = count($fliers)">
      <xsl:text>&#9;&#9;hop: { x: 0, y: 0 }, // the hop under way, the whole of it&#10;</xsl:text>
      <xsl:text>&#9;&#9;airTime: 0, // how long until it lands, touching nothing till then&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $arcing) = count($arcing)">
      <xsl:text>&#9;&#9;altitude: 0, // how high it is drawn over its way&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $stack-meeters) = count($stack-meeters)">
      <xsl:text>&#9;&#9;metAt: { x: NaN, y: NaN }, // where it last met the pieces under it: nowhere yet, put here as it starts&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $mirrorers) = count($mirrorers)">
      <xsl:value-of select="concat('&#9;&#9;mirrored: ', normalize-space(mirror) = 'right', ', // drawn the other way round, as it last went ', normalize-space(mirror), '&#10;')" />
    </xsl:if>
    <xsl:if test="count(. | $aging) = count($aging)"><xsl:text>&#9;&#9;age: 0, // how long, for the picture it shows&#10;</xsl:text></xsl:if>
    <xsl:if test="acceleration">
      <xsl:text>&#9;&#9;pull: </xsl:text>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="acceleration" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text>, // how much faster it goes each second, that way&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="flipper-fields" />
    <xsl:call-template name="runner-fields" />
    <xsl:call-template name="restyle-fields" />
    <xsl:for-each select="animation[count(. | $timed-looks) = count($timed-looks)]">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="timed-look-name" />
      <xsl:value-of select="concat(': 0, // how long the ', @name, ' look has left&#10;')" />
    </xsl:for-each>
    <xsl:if test="count(. | $footed) = count($footed)">
      <xsl:text>&#9;&#9;grounded: false, // standing on something&#10;&#9;&#9;jumping: false, // in a jump: its way across kept till it lands&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $climbers) = count($climbers)">
      <xsl:text>&#9;&#9;climbing: false, // on a ladder, nothing pulling it&#10;&#9;&#9;climb: 0, // how fast the keys held climb it, down from up&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="altitude">
      <xsl:text>&#9;&#9;altitude: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="altitude/start" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text>, // how high it is over the ground&#10;&#9;&#9;rise: </xsl:text>
      <xsl:choose>
        <xsl:when test="altitude/rise"><xsl:call-template name="value"><xsl:with-param name="node" select="altitude/rise" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:when>
        <xsl:otherwise>0</xsl:otherwise>
      </xsl:choose>
      <xsl:text>, // how fast it goes up&#10;</xsl:text>
    </xsl:if>
    <xsl:variable name="parts"><xsl:call-template name="record-parts"><xsl:with-param name="start" select="true()" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="exsl:node-set($parts)/part">
      <xsl:value-of select="concat('&#9;&#9;', ., ',&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="timers/timer[not(follow)][not(../../maze)][not(normalize-space(after) = '0' and count(*) = 2 and become[@style][not(@object or @sprite)])]">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="timer-name" />
      <xsl:text>: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every | after" /><xsl:with-param name="self" select="$object" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;};&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- keep() and its reading back: each kept object's look and live
       variables, in the browser's storage for this page. -->
  <xsl:template name="keep-functions">
    <xsl:variable name="kept-list">
      <xsl:for-each select="$kept">
        <xsl:variable name="object" select="." />
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:if test="count(sprite) &gt; 1">
          <value member="{$thing}.look" check="[{concat('&quot;', sprite[1]/@name, '&quot;')}{concat(', &quot;', sprite[position() &gt; 1]/@name, '&quot;')}].includes(kept.{$thing}Look)">
            <xsl:attribute name="check">
              <xsl:text>[</xsl:text>
              <xsl:for-each select="sprite">
                <xsl:if test="position() &gt; 1">, </xsl:if>
                <xsl:value-of select="concat('&quot;', @name, '&quot;')" />
              </xsl:for-each>
              <xsl:value-of select="concat('].includes(kept.', $thing, 'Look)')" />
            </xsl:attribute>
            <xsl:attribute name="key"><xsl:value-of select="concat($thing, 'Look')" /></xsl:attribute>
          </value>
        </xsl:if>
        <xsl:for-each select="variables/variable | parent::group/variables/variable">
          <xsl:variable name="kind"><xsl:call-template name="variable-kind" /></xsl:variable>
          <xsl:if test="$kind = 'live'">
            <xsl:variable name="camel"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
            <xsl:variable name="key"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($object/@name, ' ', @name)" /></xsl:call-template></xsl:variable>
            <value member="{$thing}.{$camel}" key="{$key}" check="typeof kept.{$key} === &quot;number&quot;" />
          </xsl:if>
        </xsl:for-each>
      </xsl:for-each>
      <!-- a table of the best, whole -->
      <xsl:for-each select="$ranked[@name = /game/keeps/keep/@object]">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <value member="{$named}" key="{$named}" check="Array.isArray(kept.{$named}) &amp;&amp; kept.{$named}.length === {count(member)}" />
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="values" select="exsl:node-set($kept-list)/value" />
    <xsl:value-of select="concat('&#10;// What is kept from one game to the next, in the browser for this page.&#10;function keep() {&#10;&#9;try {&#10;&#9;&#9;localStorage.setItem(&quot;', $name, '-kept&quot;, JSON.stringify({ ')" />
    <xsl:for-each select="$values">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:value-of select="concat(@key, ': ', @member)" />
    </xsl:for-each>
    <xsl:text> }));
	} catch {
		// a page the browser keeps nothing for plays on
	}
}

function readKept() {
	try {
		const kept = JSON.parse(localStorage.getItem("</xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text>-kept")) ?? {};
</xsl:text>
    <xsl:for-each select="$values">
      <xsl:value-of select="concat('&#9;&#9;if (', @check, ') { ', @member, ' = kept.', @key, '; }&#10;')" />
    </xsl:for-each>
    <xsl:text>	} catch {
		// nothing kept yet
	}
}
</xsl:text>
  </xsl:template>

  <!-- play(): a sound, a square wave each, as the page can once a key is
       pressed. -->
  <xsl:template name="sound-function">
    <xsl:text>
// The sounds, a square wave each: how high, how long.
const sounds = {
</xsl:text>
    <xsl:for-each select="$sounds">
      <xsl:variable name="hertz"><xsl:call-template name="hertz"><xsl:with-param name="pitch" select="normalize-space(note/@pitch)" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;', @name, ': { hertz: ', $hertz, ', seconds: ', normalize-space(note), ' },&#10;')" />
    </xsl:for-each>
    <xsl:text>};
let audio = null;

// A sound, faded in and out over two thousandths of a second so it doesn't
// click. The browser lets a page make sounds once a key has been pressed.
function play(sound) {
	audio ??= new AudioContext();
	const { hertz, seconds } = sounds[sound];
	const now = audio.currentTime;
	const tone = audio.createOscillator();
	const volume = audio.createGain();
	tone.type = "square";
	tone.frequency.value = hertz;
	volume.gain.setValueAtTime(0, now);
	volume.gain.linearRampToValueAtTime(0.15, now + 0.002);
	volume.gain.setValueAtTime(0.15, now + seconds - 0.002);
	volume.gain.linearRampToValueAtTime(0, now + seconds);
	tone.connect(volume).connect(audio.destination);
	tone.start(now);
	tone.stop(now + seconds);
}
</xsl:text>
  </xsl:template>

  <!-- play(): a sound, as the page can once a key is pressed: each its
       note or notes, and the wave, slide and loudness of those that have
       their own. -->
  <xsl:template name="shaped-sound-function">
    <xsl:variable name="noisy" select="$sounds[@wave = 'noise' or note/@wave = 'noise']" />
    <xsl:variable name="tunes" select="$sounds[count(note | rest) &gt; 1 or part]" />
    <xsl:variable name="parted" select="$sounds[part]" />
    <xsl:text>
// The sounds: how high, how long, and where a sound has its own, its wave,
// the pitch it slides to and how loud it is</xsl:text>
    <xsl:if test="$tunes">; a tune is its notes, one after another</xsl:if>
    <xsl:if test="$sounds/rest">, and a note
// of no pitch is a rest</xsl:if>
    <xsl:if test="$parted">,
// and a sound in parts plays its parts at once</xsl:if>
    <xsl:text>.
const sounds = {
</xsl:text>
    <xsl:for-each select="$sounds">
      <xsl:value-of select="concat('&#9;', @name, ': {')" />
      <xsl:choose>
        <xsl:when test="part">
          <xsl:if test="@wave"><xsl:value-of select="concat(' wave: &quot;', @wave, '&quot;,')" /></xsl:if>
          <xsl:if test="volume"><xsl:value-of select="concat(' volume: ', normalize-space(volume), ',')" /></xsl:if>
          <xsl:text> parts: [&#10;</xsl:text>
          <xsl:for-each select="part">
            <xsl:text>&#9;&#9;{</xsl:text>
            <xsl:if test="@wave"><xsl:value-of select="concat(' wave: &quot;', @wave, '&quot;,')" /></xsl:if>
            <xsl:text> notes: [</xsl:text>
            <xsl:for-each select="note | rest">
              <xsl:if test="position() &gt; 1">,</xsl:if>
              <xsl:text> { </xsl:text>
              <xsl:choose>
                <xsl:when test="self::rest"><xsl:value-of select="concat('hertz: 0, seconds: ', normalize-space(.))" /></xsl:when>
                <xsl:otherwise><xsl:call-template name="note-parts"><xsl:with-param name="wave" select="@wave" /></xsl:call-template></xsl:otherwise>
              </xsl:choose>
              <xsl:text> }</xsl:text>
            </xsl:for-each>
            <xsl:text> ] },&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>&#9;] },&#10;</xsl:text>
        </xsl:when>
        <xsl:when test="count(note | rest) &gt; 1">
          <xsl:if test="@wave"><xsl:value-of select="concat(' wave: &quot;', @wave, '&quot;,')" /></xsl:if>
          <xsl:if test="volume"><xsl:value-of select="concat(' volume: ', normalize-space(volume), ',')" /></xsl:if>
          <xsl:if test="decay"><xsl:value-of select="concat(' decay: ', normalize-space(decay), ',')" /></xsl:if>
          <xsl:text> notes: [&#10;</xsl:text>
          <xsl:for-each select="note | rest">
            <xsl:text>&#9;&#9;{ </xsl:text>
            <xsl:choose>
              <xsl:when test="self::rest"><xsl:value-of select="concat('hertz: 0, seconds: ', normalize-space(.))" /></xsl:when>
              <xsl:otherwise><xsl:call-template name="note-parts"><xsl:with-param name="wave" select="@wave" /></xsl:call-template></xsl:otherwise>
            </xsl:choose>
            <xsl:text> },&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>&#9;] },&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text> </xsl:text>
          <xsl:for-each select="note"><xsl:call-template name="note-parts"><xsl:with-param name="wave" select="(@wave | ../@wave)[1]" /></xsl:call-template></xsl:for-each>
          <xsl:if test="volume"><xsl:value-of select="concat(', volume: ', normalize-space(volume))" /></xsl:if>
          <xsl:if test="decay"><xsl:value-of select="concat(', decay: ', normalize-space(decay))" /></xsl:if>
          <xsl:text> },&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>};
let audio = null;
</xsl:text>
    <xsl:if test="$noisy">
      <xsl:text>
// Noise, `seconds` long: a new random level every half cycle, held in
// between, so the pitch sets how coarse the hiss is.
function noise(hertz, to, seconds) {
	const buffer = audio.createBuffer(1, Math.ceil(seconds * audio.sampleRate), audio.sampleRate);
	const samples = buffer.getChannelData(0);
	let phase = 0;
	let held = Math.random() * 2 - 1;
	for (let i = 0; i &lt; samples.length; ++i) {
		samples[i] = held;
		phase += hertz * Math.pow(to / hertz, i / samples.length) / audio.sampleRate;
		if (phase &gt;= 0.5) {
			held = Math.random() * 2 - 1;
			phase -= 0.5;
		}
	}
	const source = audio.createBufferSource();
	source.buffer = buffer;
	return source;
}
</xsl:text>
    </xsl:if>
    <xsl:text>
// A sound</xsl:text>
    <xsl:if test="$tunes">, note by note</xsl:if>
    <xsl:text>, sliding evenly in pitch where it slides, faded in and
// out over two thousandths of a second so it doesn't click, at half its
// loudness as every sound here is</xsl:text>
    <xsl:if test="$sounds/decay"><xsl:text>,&#10;// dying away over its decay where it has one</xsl:text></xsl:if>
    <xsl:text>. The browser lets a page make sounds once
// a key has been pressed.</xsl:text>
    <xsl:if test="$music or $looped or $rule-looped"><xsl:text> Its notes, and when they end, come back.</xsl:text></xsl:if>
    <xsl:text>
function play(name) {
	audio ??= new AudioContext();
	const sound = sounds[name];
	const volume = sound.volume ?? 0.3;
</xsl:text>
    <xsl:if test="$music or $looped or $rule-looped"><xsl:text>&#9;const tones = [];&#10;</xsl:text></xsl:if>
    <xsl:variable name="from">
      <xsl:choose>
        <xsl:when test="$parted">part</xsl:when>
        <xsl:otherwise>sound</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="notes">
      <xsl:text>	let at = audio.currentTime;
	for (const { hertz, seconds, wave = </xsl:text>
      <xsl:if test="$parted">part.wave ?? </xsl:if>
      <xsl:text>sound.wave ?? "square", to = hertz } of </xsl:text>
    <xsl:choose>
      <xsl:when test="$tunes"><xsl:value-of select="concat($from, '.notes ?? [', $from, ']')" /></xsl:when>
      <xsl:otherwise>[sound]</xsl:otherwise>
    </xsl:choose>
    <xsl:text>) {
</xsl:text>
    <xsl:if test="$sounds//rest">
      <xsl:text>		if (hertz === 0) {
			at += seconds;
			continue;
		}
</xsl:text>
    </xsl:if>
    <xsl:choose>
      <xsl:when test="$noisy">
        <xsl:text>		let tone;
		if (wave === "noise") {
			tone = noise(hertz, to, seconds);
		} else {
			tone = audio.createOscillator();
			tone.type = wave;
			tone.frequency.setValueAtTime(hertz, at);
			tone.frequency.exponentialRampToValueAtTime(to, at + seconds);
		}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>		const tone = audio.createOscillator();
		tone.type = wave;
		tone.frequency.setValueAtTime(hertz, at);
		tone.frequency.exponentialRampToValueAtTime(to, at + seconds);
</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>		const fade = audio.createGain();
		fade.gain.setValueAtTime(0, at);
		fade.gain.linearRampToValueAtTime(volume / 2, at + 0.002);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$sounds/decay">
        <xsl:text>		if (sound.decay) {
			fade.gain.linearRampToValueAtTime(0, at + Math.min(seconds, sound.decay));
		} else {
			fade.gain.setValueAtTime(volume / 2, at + seconds - 0.002);
			fade.gain.linearRampToValueAtTime(0, at + seconds);
		}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>		fade.gain.setValueAtTime(volume / 2, at + seconds - 0.002);
		fade.gain.linearRampToValueAtTime(0, at + seconds);
</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>		tone.connect(fade).connect(audio.destination);
		tone.start(at);
		tone.stop(at + seconds);
</xsl:text>
    <xsl:if test="$music or $looped or $rule-looped"><xsl:text>&#9;&#9;tones.push(tone);&#10;</xsl:text></xsl:if>
    <xsl:text>		at += seconds;
	}
</xsl:text>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$parted">
        <xsl:variable name="ends" select="boolean($music or $looped or $rule-looped)" />
        <xsl:if test="$ends"><xsl:text>&#9;let end = audio.currentTime; // when the longest part ends&#10;</xsl:text></xsl:if>
        <xsl:text>	// the parts at once, each its notes one after another
	for (const part of sound.parts ?? [sound]) {
	</xsl:text>
        <xsl:call-template name="indent-more"><xsl:with-param name="text" select="$notes" /></xsl:call-template>
        <xsl:if test="$ends"><xsl:text>&#9;&#9;end = Math.max(end, at);&#10;</xsl:text></xsl:if>
        <xsl:text>	}
</xsl:text>
        <xsl:if test="$ends"><xsl:text>&#9;return { tones, end };&#10;</xsl:text></xsl:if>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$notes" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="($music or $looped or $rule-looped) and not($parted)"><xsl:text>&#9;return { tones, end: at };&#10;</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
    <xsl:if test="$music">
      <xsl:value-of select="concat('&#10;// The ', $music/@sound, ', again each time it ends, while the ', $played/@name, ' screen is on top;&#10;// stopped, it starts over.&#10;let music = null;&#10;function keepMusic() {&#10;')" />
      <xsl:if test="$screens">
        <xsl:text>&#9;if (screen() !== </xsl:text>
        <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$played/@name" /></xsl:call-template>
        <xsl:text>) {
		if (music) {
			for (const tone of music.tones) { tone.stop(); }
			music = null;
		}
		return;
	}
</xsl:text>
      </xsl:if>
      <xsl:value-of select="concat('&#9;if (audio &amp;&amp; (!music || audio.currentTime &gt;= music.end)) { music = play(&quot;', $music/@sound, '&quot;); }&#10;}&#10;')" />
    </xsl:if>
    <xsl:for-each select="$looped"><xsl:call-template name="keep-looped" /></xsl:for-each>
    <xsl:for-each select="$rule-looped"><xsl:call-template name="keep-rule-looped" /></xsl:for-each>
  </xsl:template>

  <!-- A sound a rule starts and another silences: whether it is on
       (clatterOn), and keepClatter, playing it again each time it ends
       while it is on and the played screen is on top. -->
  <xsl:template name="keep-rule-looped">
    <xsl:variable name="named"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
    <xsl:variable name="on"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' on')" /></xsl:call-template></xsl:variable>
    <xsl:variable name="keep"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('keep ', @name)" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;// The ', @name, ', again each time it ends, while it is on and the ', $played/@name, ' screen is on top.&#10;let ', $named, ' = null;&#10;function ', $keep, '() {&#10;&#9;if (')" />
    <xsl:if test="$screens">
      <xsl:text>screen() !== </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$played/@name" /></xsl:call-template>
      <xsl:text> || </xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('!', $on, ') {&#10;&#9;&#9;if (', $named, ') {&#10;&#9;&#9;&#9;for (const tone of ', $named, '.tones) { tone.stop(); }&#10;&#9;&#9;&#9;', $named, ' = null;&#10;&#9;&#9;}&#10;&#9;&#9;return;&#10;&#9;}&#10;')" />
    <xsl:value-of select="concat('&#9;if (audio &amp;&amp; (!', $named, ' || audio.currentTime &gt;= ', $named, '.end)) { ', $named, ' = play(&quot;', @name, '&quot;); }&#10;}&#10;')" />
  </xsl:template>

  <!-- A sound that loops while a key that plays it is held: whether one
       is (engineSounding), and keepEngine, playing it again each time it
       ends while one is, stopping it when none is. -->
  <xsl:template name="keep-looped">
    <xsl:variable name="sound" select="@name" />
    <xsl:variable name="named"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
    <xsl:variable name="sounding"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' sounding')" /></xsl:call-template></xsl:variable>
    <xsl:variable name="keep"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('keep ', @name)" /></xsl:call-template></xsl:variable>
    <xsl:variable name="tests">
      <xsl:for-each select="$played/inputs//input/trigger">
        <xsl:variable name="owner" select="$things[@name = current()/@object]" />
        <xsl:variable name="action" select="($owner/actions/action | $owner/parent::group/actions/action)[@name = current()/@action]" />
        <xsl:if test="$action/play/@sound = $sound">
          <xsl:variable name="whose"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template></xsl:variable>
          <xsl:variable name="held"><xsl:call-template name="held-test"><xsl:with-param name="input" select=".." /></xsl:call-template></xsl:variable>
          <!-- not while it is out of play, nor out of what it burns -->
          <xsl:variable name="unless">
            <xsl:if test="count($owner | $dying) = count($dying)"><xsl:value-of select="concat(' &amp;&amp; ', $whose, '.inPlay')" /></xsl:if>
            <xsl:for-each select="$action/thrust/@burn">
              <xsl:value-of select="concat(' &amp;&amp; ', $whose, '.')" />
              <xsl:call-template name="camel"><xsl:with-param name="name" select="." /></xsl:call-template>
              <xsl:text> &gt; 0</xsl:text>
            </xsl:for-each>
          </xsl:variable>
          <xsl:choose>
            <xsl:when test="$unless != ''"><t><xsl:value-of select="concat('(', $held, ')', $unless)" /></t></xsl:when>
            <xsl:otherwise><t><xsl:value-of select="$held" /></t></xsl:otherwise>
          </xsl:choose>
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:value-of select="concat('&#10;// Whether the ', @name, ' sounds: a key that plays it held.&#10;function ', $sounding, '() {&#10;&#9;return ')" />
    <xsl:if test="$screens">
      <xsl:text>screen() === </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$played/@name" /></xsl:call-template>
      <xsl:text> &amp;&amp; (</xsl:text>
    </xsl:if>
    <xsl:for-each select="exsl:node-set($tests)/t">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="." />
    </xsl:for-each>
    <xsl:if test="$screens">)</xsl:if>
    <xsl:text>;&#10;}&#10;</xsl:text>
    <xsl:value-of select="concat('&#10;// The ', @name, ', again each time it ends, while it sounds; let go, it stops.&#10;let ', $named, ' = null;&#10;function ', $keep, '() {&#10;')" />
    <xsl:value-of select="concat('&#9;if (!', $sounding, '()) {&#10;&#9;&#9;if (', $named, ') {&#10;&#9;&#9;&#9;for (const tone of ', $named, '.tones) { tone.stop(); }&#10;&#9;&#9;&#9;', $named, ' = null;&#10;&#9;&#9;}&#10;&#9;&#9;return;&#10;&#9;}&#10;')" />
    <xsl:value-of select="concat('&#9;if (audio &amp;&amp; (!', $named, ' || audio.currentTime &gt;= ', $named, '.end)) { ', $named, ' = play(&quot;', $sound, '&quot;); }&#10;}&#10;')" />
  </xsl:template>

  <!-- Lines a tab further in: each line break followed by a tab gets one
       more. -->
  <xsl:template name="indent-more">
    <xsl:param name="text" />
    <xsl:choose>
      <xsl:when test="contains($text, '&#10;&#9;')">
        <xsl:value-of select="concat(substring-before($text, '&#10;&#9;'), '&#10;&#9;&#9;')" />
        <xsl:call-template name="indent-more"><xsl:with-param name="text" select="substring-after($text, '&#10;&#9;')" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$text" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- hertz: 329.63, seconds: 0.4, wave: "triangle", to: 82.41: a note's
       pitch and length, and its wave and slide where it has them. -->
  <xsl:template name="note-parts">
    <xsl:param name="wave" />
    <xsl:variable name="hertz"><xsl:call-template name="hertz"><xsl:with-param name="pitch" select="normalize-space(@pitch)" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('hertz: ', $hertz, ', seconds: ', normalize-space(.))" />
    <xsl:if test="$wave"><xsl:value-of select="concat(', wave: &quot;', $wave, '&quot;')" /></xsl:if>
    <xsl:if test="@to">
      <xsl:text>, to: </xsl:text>
      <xsl:call-template name="hertz"><xsl:with-param name="pitch" select="normalize-space(@to)" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- key(): which keys are down, then the presses the screen on top
       answers. -->
  <xsl:template name="key-function">
    <xsl:if test="$held-keys | $held-pads">
      <xsl:text>
// Which keys are down.
</xsl:text>
    </xsl:if>
    <xsl:for-each select="$held-keys | $held-pads">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="held-name"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
      <xsl:text> = false;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:variable name="presses">
      <xsl:call-template name="presses"><xsl:with-param name="kind" select="'key'" /></xsl:call-template>
    </xsl:variable>
    <xsl:text>
// The keys the game uses, kept from the page (the arrows would scroll it).
const gameKeys = new Set([</xsl:text>
    <xsl:for-each select="$all-keys">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="key-code"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
    </xsl:for-each>
    <xsl:text>]);

function key(code, pressed) {
</xsl:text>
    <xsl:if test="$held-keys">
      <xsl:text>&#9;switch (code) {&#10;</xsl:text>
      <xsl:for-each select="$held-keys">
        <xsl:text>&#9;case </xsl:text>
        <xsl:call-template name="key-code"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
        <xsl:text>: </xsl:text>
        <xsl:call-template name="held-name"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
        <xsl:text> = pressed; break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:variable name="releases">
      <xsl:if test="$inputs[@on = 'release']"><xsl:call-template name="presses"><xsl:with-param name="kind" select="'key'" /><xsl:with-param name="moment" select="'release'" /></xsl:call-template></xsl:if>
    </xsl:variable>
    <xsl:if test="string($releases) != ''">
      <!-- the keys let go: what they do then -->
      <xsl:text>&#9;if (!pressed) {&#10;&#9;</xsl:text>
      <xsl:call-template name="replace">
        <xsl:with-param name="text" select="substring($releases, 1, string-length($releases) - 1)" />
        <xsl:with-param name="from" select="'&#10;'" />
        <xsl:with-param name="to" select="'&#10;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#10;&#9;&#9;return;&#10;&#9;}&#10;&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="string($presses) != ''">
      <xsl:if test="string($releases) = ''"><xsl:text>&#9;if (!pressed) { return; }&#10;&#10;</xsl:text></xsl:if>
      <xsl:value-of select="$presses" />
    </xsl:if>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- pad(): which pad buttons are down, then the presses. -->
  <xsl:template name="pad-function">
    <xsl:text>&#10;function pad(pad, button, pressed) {&#10;</xsl:text>
    <xsl:for-each select="$held-pads">
      <xsl:text>&#9;if (</xsl:text>
      <xsl:call-template name="pad-test"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
      <xsl:text>) { </xsl:text>
      <xsl:call-template name="held-name"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
      <xsl:text> = pressed; }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:variable name="presses">
      <xsl:call-template name="presses"><xsl:with-param name="kind" select="'pad'" /></xsl:call-template>
    </xsl:variable>
    <xsl:variable name="releases">
      <xsl:if test="$inputs[@on = 'release']"><xsl:call-template name="presses"><xsl:with-param name="kind" select="'pad'" /><xsl:with-param name="moment" select="'release'" /></xsl:call-template></xsl:if>
    </xsl:variable>
    <xsl:if test="string($releases) != ''">
      <!-- the buttons let go: what they do then -->
      <xsl:text>&#9;if (!pressed) {&#10;&#9;</xsl:text>
      <xsl:call-template name="replace">
        <xsl:with-param name="text" select="substring($releases, 1, string-length($releases) - 1)" />
        <xsl:with-param name="from" select="'&#10;'" />
        <xsl:with-param name="to" select="'&#10;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#10;&#9;&#9;return;&#10;&#9;}&#10;&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="string($presses) != ''">
      <xsl:if test="string($releases) = ''"><xsl:text>&#9;if (!pressed) { return; }&#10;&#10;</xsl:text></xsl:if>
      <xsl:value-of select="$presses" />
    </xsl:if>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- The presses of key() (or of pad()): with screens, a case for each
       screen that answers some. -->
  <xsl:template name="presses">
    <xsl:param name="kind" />
    <!-- 'release': the keys let go (on="release") -->
    <xsl:param name="moment" select="''" />
    <xsl:variable name="pads" select="$kind = 'pad'" />
    <xsl:variable name="cases">
      <xsl:for-each select="$states">
        <xsl:variable name="lines">
          <xsl:if test="count(. | $dice-state) = count($dice-state) and $moment = '' and $kind != 'mouse'"><xsl:call-template name="dice-key-lines"><xsl:with-param name="kind" select="$kind" /></xsl:call-template></xsl:if>
          <xsl:for-each select="inputs//input[not(trigger) or trigger/@action = $pressed/@name or (play and trigger/@object = $swingers/@name)][($moment = 'release' and @on = 'release') or ($moment = '' and not(@on = 'release'))]">
            <xsl:variable name="test">
              <xsl:for-each select="@button | button">
                <xsl:variable name="button"><xsl:call-template name="button-of" /></xsl:variable>
                <xsl:variable name="its-kind">
                  <xsl:choose>
                    <xsl:when test="starts-with($button, 'pad')">pad</xsl:when>
                    <xsl:when test="starts-with($button, 'mouse.')">mouse</xsl:when>
                    <xsl:otherwise>key</xsl:otherwise>
                  </xsl:choose>
                </xsl:variable>
                <xsl:if test="$its-kind = $kind">
                  <xsl:text>|</xsl:text>
                  <xsl:choose>
                    <xsl:when test="$pads"><xsl:call-template name="pad-test"><xsl:with-param name="button" select="$button" /></xsl:call-template></xsl:when>
                    <xsl:when test="$kind = 'mouse'"><xsl:value-of select="concat('button === &quot;', substring-after($button, '.'), '&quot;')" /></xsl:when>
                    <xsl:otherwise>
                      <xsl:text>code === </xsl:text>
                      <xsl:call-template name="key-code"><xsl:with-param name="button" select="$button" /></xsl:call-template>
                    </xsl:otherwise>
                  </xsl:choose>
                </xsl:if>
              </xsl:for-each>
            </xsl:variable>
            <xsl:if test="$test != ''">
              <line>
                <xsl:text>if (</xsl:text>
                <xsl:variable name="parts" select="substring($test, 2)" />
                <xsl:variable name="from" select="trigger[@from][1]" />
                <xsl:if test="$from and contains($parts, '|')">(</xsl:if>
                <xsl:call-template name="join-tests"><xsl:with-param name="tests" select="$parts" /><xsl:with-param name="bracket" select="$pads" /></xsl:call-template>
                <xsl:if test="$from and contains($parts, '|')">)</xsl:if>
                <xsl:for-each select="$from">
                  <!-- only from that look -->
                  <xsl:variable name="done" select="$everything[@name = current()/@object]" />
                  <xsl:text> &amp;&amp; </xsl:text>
                  <xsl:call-template name="object-name"><xsl:with-param name="object" select="$done" /></xsl:call-template>
                  <xsl:text>.look === </xsl:text>
                  <xsl:call-template name="look-name"><xsl:with-param name="object" select="$done" /><xsl:with-param name="look" select="@from" /></xsl:call-template>
                </xsl:for-each>
                <xsl:text>) {</xsl:text>
                <xsl:for-each select="*[not(self::button or self::people or self::trigger)] | people">
                  <xsl:text> </xsl:text>
                  <xsl:apply-templates select="." mode="do" />
                </xsl:for-each>
                <xsl:for-each select="trigger[not(@object = $swingers/@name)]">
                  <xsl:variable name="done" select="$everything[@name = current()/@object]" />
                  <xsl:text> </xsl:text>
                  <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
                  <xsl:text>(</xsl:text>
                  <xsl:if test="($done/parent::group and not($done/actions/action[@name = current()/@action])) or ($done and count($done | $classed) = count($classed))"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$done" /></xsl:call-template></xsl:if>
                  <xsl:text>);</xsl:text>
                </xsl:for-each>
                <xsl:text> }</xsl:text>
              </line>
            </xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:if test="exsl:node-set($lines)/line">
          <case>
            <xsl:attribute name="screen"><xsl:call-template name="screen-name"><xsl:with-param name="state" select="@name" /></xsl:call-template></xsl:attribute>
            <xsl:if test="$undoes and count(. | $played) = 1">
              <xsl:attribute name="before"><xsl:call-template name="moment-before" /></xsl:attribute>
              <xsl:attribute name="kept"><xsl:call-template name="moment-kept" /></xsl:attribute>
            </xsl:if>
            <xsl:copy-of select="exsl:node-set($lines)/line" />
          </case>
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="all" select="exsl:node-set($cases)/case" />
    <xsl:choose>
      <xsl:when test="not($all)" />
      <xsl:when test="not($screens)">
        <xsl:for-each select="$all/line"><xsl:value-of select="concat('&#9;', ., '&#10;')" /></xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#9;switch (screen()) {&#10;</xsl:text>
        <xsl:for-each select="$all">
          <xsl:choose>
            <xsl:when test="@before">
              <!-- a move kept, to be taken back -->
              <xsl:value-of select="concat('&#9;case ', @screen, ': {&#10;&#9;&#9;', @before, '&#10;')" />
              <xsl:for-each select="line"><xsl:value-of select="concat('&#9;&#9;', ., '&#10;')" /></xsl:for-each>
              <xsl:value-of select="concat('&#9;&#9;', @kept, '&#10;&#9;&#9;break;&#10;&#9;}&#10;')" />
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="concat('&#9;case ', @screen, ':&#10;')" />
              <xsl:for-each select="line"><xsl:value-of select="concat('&#9;&#9;', ., '&#10;')" /></xsl:for-each>
              <xsl:text>&#9;&#9;break;&#10;</xsl:text>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- a|b|c as a || b || c, each bracketed when it is an && itself. -->
  <xsl:template name="join-tests">
    <xsl:param name="tests" />
    <xsl:param name="bracket" />
    <xsl:param name="many" select="contains($tests, '|')" />
    <xsl:variable name="one">
      <xsl:choose>
        <xsl:when test="contains($tests, '|')"><xsl:value-of select="substring-before($tests, '|')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$tests" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$bracket and $many"><xsl:value-of select="concat('(', $one, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="contains($tests, '|')">
      <xsl:text> || </xsl:text>
      <xsl:call-template name="join-tests">
        <xsl:with-param name="tests" select="substring-after($tests, '|')" />
        <xsl:with-param name="bracket" select="$bracket" />
        <xsl:with-param name="many" select="true()" />
      </xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- frame(): the keys held, everything moving, the window's edges, the
       meetings, the game's own tests. -->
  <xsl:template name="frame-function">
    <xsl:text>&#10;function frame(elapsed) {&#10;</xsl:text>
    <xsl:for-each select="$states[count(. | $played) = 2][conditions/condition or count(. | $timed-screens) = count($timed-screens)]">
      <!-- a screen that waits for keys, keeping time or testing as it waits -->
      <xsl:text>&#9;if (screen() === </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="@name" /></xsl:call-template>
      <xsl:text>) {&#10;</xsl:text>
      <xsl:if test="count(. | $timed-screens) = count($timed-screens)">
        <xsl:variable name="time"><xsl:call-template name="screen-time" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $time, ' += elapsed;&#10;')" />
        <!-- every so often, when the first time leaves the screen, is once -->
        <xsl:for-each select="timers/timer[after or every]">
          <xsl:variable name="body">
            <xsl:for-each select="*[not(self::after or self::every)]">
              <line><xsl:apply-templates select="." mode="do" /></line>
            </xsl:for-each>
          </xsl:variable>
          <xsl:call-template name="write-block">
            <xsl:with-param name="header">
              <xsl:value-of select="concat('if (', $time, ' &gt;= ')" />
              <xsl:call-template name="value"><xsl:with-param name="node" select="after | every" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:with-param>
            <xsl:with-param name="lines" select="exsl:node-set($body)/line[. != '']" />
            <xsl:with-param name="indent" select="'&#9;&#9;'" />
          </xsl:call-template>
        </xsl:for-each>
      </xsl:if>
      <!-- what falls while it is on top (Cellar Pests' keeper, dropping) -->
      <xsl:for-each select="objects/object[count(. | $screen-fallers) = count($screen-fallers)]">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.velocity.x += ', $thing, '.pull.x * elapsed;&#10;&#9;&#9;', $thing, '.velocity.y += ', $thing, '.pull.y * elapsed;&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.position.x += ', $thing, '.velocity.x * elapsed;&#10;&#9;&#9;', $thing, '.position.y += ', $thing, '.velocity.y * elapsed;&#10;')" />
      </xsl:for-each>
      <xsl:if test="conditions/condition">
        <xsl:value-of select="concat('&#9;&#9;// the ', @name, ' screen', &quot;'s own tests, the first that holds&#10;&quot;)" />
      </xsl:if>
      <xsl:for-each select="conditions/condition">
        <xsl:call-template name="state-condition">
          <xsl:with-param name="before">
            <xsl:if test="position() &gt; 1">else </xsl:if>
          </xsl:with-param>
          <xsl:with-param name="indent" select="'&#9;&#9;'" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:text>&#9;&#9;return;&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$screens">
      <xsl:text>&#9;if (screen() !== </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$played/@name" /></xsl:call-template>
      <xsl:text>) { return; }&#10;&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$dice-state"><xsl:call-template name="dice-frame-lines" /></xsl:if>
    <xsl:if test="$moved">
      <xsl:choose>
        <xsl:when test="$computer">
          <xsl:value-of select="concat('&#9;// the keys held, seat ', $computer/@seat, &quot;'s by the computer while nobody has it&#10;&#9;let seat&quot;, $computer/@seat, ' = { ')" />
          <xsl:for-each select="$played/inputs/seat[@number = $computer/@seat]/input[trigger]">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:call-template name="seat-key" />
            <xsl:text>: </xsl:text>
            <xsl:call-template name="held-test" />
          </xsl:for-each>
          <xsl:value-of select="concat(' };&#10;&#9;if (people &lt; ', $computer/@seat, ') { seat', $computer/@seat, ' = computerHolds(); }&#10;')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>&#9;// the keys held&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:for-each select="$moved">
        <xsl:call-template name="held-moves" />
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$crawlers or $scene-once-timers or $timed or $state-timers or $scene-timers or $timed-lanes or $timed-cells or $once-owners or $animated-squads or $animated-grids or $room-timers or $crowds[timers or group/timers or animation] or $fired-once or $ground-maps/group/timers or $stack-lists[animation] or $swarms or $skies or $chase-maps or $fallers/timers or $timed-looks">
      <xsl:text>&#9;// the timers: each, as often as the time owes it&#10;</xsl:text>
      <xsl:for-each select="$timed | $played[timers/timer[every]]">
        <xsl:call-template name="timer-lines" />
      </xsl:for-each>
      <xsl:call-template name="scene-timer-lines" />
      <xsl:call-template name="scene-once-lines" />
      <xsl:call-template name="room-timer-lines" />
      <xsl:call-template name="crowd-timer-lines" />
      <xsl:call-template name="stack-timer-lines" />
      <xsl:call-template name="swarm-timer-lines" />
      <xsl:call-template name="sky-timer-lines" />
      <xsl:call-template name="chase-timer-lines" />
      <xsl:for-each select="$once-timers">
        <xsl:call-template name="once-timer-lines" />
      </xsl:for-each>
      <xsl:for-each select="$once-owners/timers/timer[not(normalize-space(after) = '0' and count(*) = 2 and become[@style][not(@object or @sprite)])]">
        <xsl:call-template name="own-once-timer-lines" />
      </xsl:for-each>
      <xsl:for-each select="$fired-once/timers/timer">
        <xsl:call-template name="fired-once-timer-lines" />
      </xsl:for-each>
      <xsl:call-template name="faller-timer-lines" />
      <xsl:call-template name="crawl-timer-lines" />
      <xsl:for-each select="$timed-looks"><xsl:call-template name="timed-look-lines" /></xsl:for-each>
      <xsl:for-each select="$animated-squads | $animated-grids"><xsl:call-template name="squad-animation-lines" /></xsl:for-each>
      <xsl:call-template name="wall-timer-lines" />
      <xsl:for-each select="$timed-lanes"><xsl:call-template name="lane-timer-lines" /></xsl:for-each>
      <xsl:for-each select="$timed-cells">
        <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
        <xsl:variable name="lines"><xsl:call-template name="timer-lines"><xsl:with-param name="who" select="$cell" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#9;for (const ', $cell, ' of ')" />
        <xsl:call-template name="object-name" />
        <xsl:text>) {&#10;&#9;</xsl:text>
        <xsl:call-template name="replace">
          <xsl:with-param name="text" select="substring($lines, 1, string-length($lines) - 1)" />
          <xsl:with-param name="from" select="'&#10;'" />
          <xsl:with-param name="to" select="'&#10;&#9;'" />
        </xsl:call-template>
        <xsl:text>&#10;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
    <xsl:variable name="going" select="$things[count(. | $dying) = count($dying) and (velocity or count(. | $moved) = count($moved) or (count(. | $roomed) = count($roomed) and (timers/timer/chase or maze)))][not(acceleration)]" />
    <!-- what stays put: words, and shapes that do not move -->
    <xsl:variable name="still" select="$things[not(sprite or parent::group/sprite) or (sprite | parent::group/sprite)[1]/text or (count(. | $shaped) = count($shaped) and not(velocity or actions or parent::group/actions))]" />
    <xsl:call-template name="track-lines" />
    <xsl:call-template name="drag-lines" />
    <xsl:call-template name="seek-lines" />
    <xsl:call-template name="maze-walk-lines" />
    <xsl:variable name="moves" select="$things or $scattered or $moving-grids or $fired or $rolling-lists" />
    <xsl:variable name="drifting" select="$things[count(. | $going | $put | $still) != count($going | $put | $still)][count(. | $swingers) != count($swingers)][not(shadow)][not(acceleration)]" />
    <xsl:if test="$moves">
      <xsl:text>	// everything moves&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="swarm-move-lines" />
    <xsl:call-template name="school-move-lines" />
    <xsl:call-template name="chase-move-lines" />
    <xsl:call-template name="drift-move-lines" />
    <xsl:call-template name="flipper-move-lines" />
    <xsl:call-template name="faller-move-lines" />
    <xsl:call-template name="sky-move-lines" />
    <xsl:call-template name="crawl-move-lines" />
    <!-- given a pull as it was let go: its speed changed by it first -->
    <xsl:for-each select="$fired[@name = //spawn/acceleration/../@object][count(. | $fallers) != count($fallers)]">
      <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ')" />
      <xsl:call-template name="fired-list-name" />
      <xsl:value-of select="concat(') {&#10;&#9;&#9;', $one, '.velocity.x += ', $one, '.acceleration.x * elapsed;&#10;&#9;&#9;', $one, '.velocity.y += ', $one, '.acceleration.y * elapsed;&#10;&#9;}&#10;')" />
    </xsl:for-each>
    <xsl:variable name="flying" select="$fired[count(. | $fallers) != count($fallers)]" />
    <xsl:if test="$drifting or $moving-grids or $flying or $rolling-lists">
      <xsl:text>	for (const thing of </xsl:text>
      <xsl:call-template name="all-things"><xsl:with-param name="things" select="$drifting" /><xsl:with-param name="spread" select="$moving-grids | $flying | $rolling-lists" /></xsl:call-template>
      <xsl:text>) {
		thing.position.x += thing.velocity.x * elapsed;
		thing.position.y += thing.velocity.y * elapsed;
	}
</xsl:text>
    </xsl:if>
    <!-- pulled, its speed changed by its pull before it moves, while it is in play -->
    <xsl:for-each select="$things[acceleration][count(. | $put) != count($put)][count(. | $rollers | $screen-fallers) != count($rollers | $screen-fallers)]">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="pulled" select="concat($thing, '.velocity.x += ', $thing, '.pull.x * elapsed; ', $thing, '.velocity.y += ', $thing, '.pull.y * elapsed;')" />
      <xsl:variable name="lines">
        <xsl:choose>
          <!-- standing on things: off the ground until it lands again; up or down a ladder, nothing pulling it -->
          <xsl:when test="count(. | $climbers) = count($climbers)">
            <xsl:call-template name="climb-lines" />
            <xsl:value-of select="concat('&#9;', $thing, '.grounded = false;&#10;&#9;if (!', $thing, '.climbing) { ', $pulled, ' }&#10;')" />
          </xsl:when>
          <xsl:when test="count(. | $footed) = count($footed)">
            <xsl:value-of select="concat('&#9;', $thing, '.grounded = false;&#10;&#9;', $thing, '.velocity.x += ', $thing, '.pull.x * elapsed;&#10;&#9;', $thing, '.velocity.y += ', $thing, '.pull.y * elapsed;&#10;')" />
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('&#9;', $thing, '.velocity.x += ', $thing, '.pull.x * elapsed;&#10;&#9;', $thing, '.velocity.y += ', $thing, '.pull.y * elapsed;&#10;')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat('&#9;', $thing, '.position.x += ', $thing, '.velocity.x * elapsed;&#10;&#9;', $thing, '.position.y += ', $thing, '.velocity.y * elapsed;&#10;')" />
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="count(. | $dying) = count($dying)">
          <xsl:value-of select="concat('&#9;if (', $thing, '.inPlay) {&#10;')" />
          <xsl:call-template name="replace"><xsl:with-param name="text" select="$lines" /><xsl:with-param name="from" select="'&#9;'" /><xsl:with-param name="to" select="'&#9;&#9;'" /></xsl:call-template>
          <xsl:text>&#9;}&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="$lines" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <!-- a thing with a way of its own goes only while it is in play -->
    <xsl:for-each select="$going">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;if (', $thing, '.inPlay) {&#10;&#9;&#9;', $thing, '.position.x += ', $thing, '.velocity.x * elapsed;&#10;&#9;&#9;', $thing, '.position.y += ', $thing, '.velocity.y * elapsed;&#10;&#9;}&#10;')" />
    </xsl:for-each>
    <xsl:call-template name="carried-moves" />
    <xsl:call-template name="crowd-moves" />
    <xsl:call-template name="scattered-moves" />
    <xsl:for-each select="$things[position/*/@update = 'live']">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;// the ', @name, ' steered: where it is, worked out anew&#10;')" />
      <xsl:for-each select="position/*[@update = 'live']">
        <xsl:value-of select="concat('&#9;', $thing, '.position.', local-name(), ' = ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="../.." /><xsl:with-param name="axis" select="local-name()" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:for-each select="$fired[position/*/@update = 'live']">
      <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;// the ', @name, ' steered: where it is, worked out anew&#10;&#9;for (const ', $one, ' of ')" />
      <xsl:call-template name="fired-list-name" />
      <xsl:text>) { </xsl:text>
      <xsl:for-each select="position/*[@update = 'live']">
        <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
        <xsl:value-of select="concat($one, '.position.', local-name(), ' = ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="../.." /><xsl:with-param name="axis" select="local-name()" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:for-each>
      <xsl:text> }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$marching">
      <xsl:call-template name="march" />
    </xsl:for-each>
    <xsl:call-template name="map-steps"><xsl:with-param name="after" select="$moves" /></xsl:call-template>
    <xsl:for-each select="$aging">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;', $thing, '.age += elapsed;&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$fliers">
      <!-- a hop through the air going on by this step's share of it -->
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="seconds"><xsl:call-template name="value"><xsl:with-param name="node" select="actions/action/hop/seconds" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;if (', $thing, '.airTime &gt; 0) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const share = Math.min(elapsed, ', $thing, '.airTime) / ', $seconds, ';&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.position.x += ', $thing, '.hop.x * share;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.position.y += ', $thing, '.hop.y * share;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.airTime -= elapsed;&#10;')" />
      <xsl:if test="count(. | $arcing) = count($arcing)">
        <xsl:value-of select="concat('&#9;&#9;const flown = 1 - Math.max(', $thing, '.airTime, 0) / ', $seconds, '; // how far through the hop&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.altitude = 4 * ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="actions/action/hop/arc" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> * flown * (1 - flown);&#10;</xsl:text>
      </xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$aloft">
      <!-- in the air: rising less each step by its fall, bouncing where it
           lands with some of its speed, and staying down once that is too
           little to leave the ground -->
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="fall"><xsl:call-template name="value"><xsl:with-param name="node" select="altitude/fall" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
      <xsl:variable name="bounce"><xsl:call-template name="value"><xsl:with-param name="node" select="altitude/bounce" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;', $thing, '.altitude += (', $thing, '.rise - ', $fall, ' * elapsed / 2) * elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;', $thing, '.rise -= ', $fall, ' * elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;if (', $thing, '.altitude &lt;= 0) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.altitude = 0;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const up = -', $thing, '.rise * ', $bounce, ';&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.rise = up &gt; ', $fall, ' / 60 ? up : 0;&#10;&#9;}&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$shadows">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="caster"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = current()/shadow/@object]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;// the ', @name, ' under the ', shadow/@object, ' on the ground&#10;')" />
      <xsl:value-of select="concat('&#9;', $thing, '.position.x = ', $caster, '.position.x + ', $caster, '.size.x / 2 - ', $thing, '.size.x / 2;&#10;')" />
      <xsl:value-of select="concat('&#9;', $thing, '.position.y = ', $caster, '.position.y + ', $caster, '.size.y / 2 - ', $thing, '.size.y / 2;&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$fired[animation][count(. | $fallers) != count($fallers)]">
      <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ')" />
      <xsl:call-template name="fired-list-name" />
      <xsl:value-of select="concat(') { ', $one, '.age += elapsed; }&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$timed-grids">
      <xsl:call-template name="look-timers" />
    </xsl:for-each>
    <xsl:for-each select="$fired[animation/once]">
      <xsl:call-template name="played-through" />
    </xsl:for-each>
    <xsl:if test="$posing">
      <xsl:text>&#10;&#9;// a pose played through: back to the first look&#10;</xsl:text>
      <xsl:for-each select="$posing"><xsl:call-template name="poses-through" /></xsl:for-each>
    </xsl:if>
    <xsl:if test="$edge-owners or $fired-edges">
      <xsl:text>
	// at the window's edges
</xsl:text>
      <xsl:for-each select="$edge-owners">
        <xsl:call-template name="edges" />
      </xsl:for-each>
      <xsl:for-each select="$fired-edges">
        <xsl:call-template name="fired-edges" />
      </xsl:for-each>
    </xsl:if>
    <xsl:if test="$touch-owners or $fired-touchers or $cell-touchers or $grid-squads or $tables or $swarms or $schools or $chase-maps or $drift-sizes or $crawlers">
      <xsl:text>
	// what meets what
</xsl:text>
      <xsl:call-template name="shape-lines" />
      <xsl:for-each select="$table-owners | $ruled-lists">
        <xsl:call-template name="table-meetings" />
      </xsl:for-each>
      <xsl:if test="$boxed">
        <xsl:call-template name="boxes" />
        <xsl:call-template name="box-touches" />
      </xsl:if>
      <xsl:for-each select="$touch-owners">
        <!-- one that takes itself away on meeting a thing whose rules
             meet its class last, unless they stop that thing: both
             rules see the meeting -->
        <xsl:sort select="number(collisions/collision[die[not(@*)] or reset[not(@*)]]/@object = $touch-owners[collisions/collision[@class = current()/@class or @object = current()/@name][not(stop)]]/@name)" data-type="number" />
        <xsl:call-template name="meetings" />
      </xsl:for-each>
      <xsl:for-each select="$fired-touchers">
        <xsl:call-template name="fired-meetings" />
      </xsl:for-each>
      <xsl:call-template name="crowd-meetings" />
      <xsl:call-template name="stack-meetings" />
      <xsl:call-template name="swarm-meetings" />
      <xsl:call-template name="school-meetings" />
      <xsl:call-template name="chase-meetings" />
      <xsl:call-template name="drift-meetings" />
      <xsl:call-template name="crawl-meeting-lines" />
      <xsl:for-each select="$grid-squads">
        <xsl:call-template name="squad-grid-meetings" />
      </xsl:for-each>
      <xsl:call-template name="cell-meetings" />
      <xsl:call-template name="room-going" />
    </xsl:if>
    <xsl:call-template name="runner-pose-lines" />
    <xsl:if test="$played/conditions/condition or $scenes/conditions/condition">
      <!-- after what came before it, a line between -->
      <xsl:if test="$moved or $moves or $goers or $chain-lists or $edge-owners or $fired-edges or $touch-owners or $fired-touchers or $cell-touchers or $grid-squads or $tables">
        <xsl:text>&#10;</xsl:text>
      </xsl:if>
      <xsl:call-template name="once-lines" />
      <xsl:choose>
        <xsl:when test="$played/conditions/condition"><xsl:text>&#9;// the game's own tests, the first that holds&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;// the ', $scene-word, $quote, 's own tests, the first that holds&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <!-- (the last only silencing a sound that loops says nothing: silence.xsl) -->
      <xsl:for-each select="$played/conditions/condition[not(not(following-sibling::condition) and silence and not(*[not(self::silence or self::atmost or self::atleast or self::above or self::below or self::equal or self::unequal)]))]">
        <xsl:call-template name="state-condition">
          <xsl:with-param name="before">
            <xsl:if test="position() &gt; 1">else </xsl:if>
          </xsl:with-param>
        </xsl:call-template>
      </xsl:for-each>
      <xsl:if test="$scenes">
        <xsl:call-template name="scene-tests"><xsl:with-param name="after" select="boolean($played/conditions/condition)" /></xsl:call-template>
      </xsl:if>
    </xsl:if>
    <xsl:call-template name="room-tests" />
    <xsl:call-template name="light-lines" />
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- What is fired with a timer once after a while: each one's goes off
       once, as it runs out. -->
  <!-- A look shown a while: its time running out, then the look it gives
       way to and what it does then. -->
  <xsl:template name="timed-look-lines">
    <xsl:variable name="object" select=".." />
    <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
    <xsl:variable name="left"><xsl:value-of select="concat($thing, '.')" /><xsl:call-template name="timed-look-name" /></xsl:variable>
    <xsl:variable name="then">
      <line>
        <xsl:value-of select="concat($thing, '.look = ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="then/@sprite" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </line>
      <xsl:for-each select="then/*">
        <line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$object" /></xsl:apply-templates></line>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="inner">
      <line><xsl:value-of select="concat($left, ' -= elapsed;')" /></line>
      <xsl:call-template name="block-lines">
        <xsl:with-param name="header" select="concat('if (', $left, ' &lt;= 0)')" />
        <xsl:with-param name="lines" select="exsl:node-set($then)/line" />
      </xsl:call-template>
    </xsl:variable>
    <xsl:variable name="outer">
      <xsl:call-template name="block-lines">
        <xsl:with-param name="header" select="concat('if (', $left, ' &gt; 0)')" />
        <xsl:with-param name="lines" select="exsl:node-set($inner)/line" />
      </xsl:call-template>
    </xsl:variable>
    <xsl:value-of select="concat('&#9;// the ', $object/@name, $quote, 's ', @name, ' look, a while, then ', then/@sprite, '&#10;')" />
    <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($outer)/line" /><xsl:with-param name="indent" select="'&#9;'" /></xsl:call-template>
  </xsl:template>

  <xsl:template name="fired-once-timer-lines">
    <xsl:variable name="piece" select="../.." />
    <xsl:variable name="one"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="left"><xsl:value-of select="concat($one, '.')" /><xsl:call-template name="timer-name" /></xsl:variable>
    <xsl:variable name="body">
      <xsl:for-each select="*[not(self::after)]">
        <line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$piece" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates></line>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <!-- only taking itself away: gone once its time is up -->
      <xsl:when test="count(*) = 2 and despawn[not(@* or node())]">
        <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $list, ') { ', $left, ' -= elapsed; }&#10;')" />
        <xsl:value-of select="concat('&#9;', $list, ' = ', $list, '.filter((', $one, ') =&gt; ', $left, ' &gt; 0);&#10;')" />
      </xsl:when>
      <xsl:otherwise>
    <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $list)" />
    <xsl:value-of select="concat(') {&#10;&#9;&#9;if (', $left, ' &lt;= 0) { continue; } // gone off already&#10;&#9;&#9;', $left, ' -= elapsed;&#10;')" />
    <xsl:call-template name="write-block">
      <xsl:with-param name="header" select="concat('if (', $left, ' &lt;= 0)')" />
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- An object's timer that goes off once: its time left counts down
       while there is some, and as it runs out its verbs run. -->
  <xsl:template name="own-once-timer-lines">
    <xsl:variable name="owner" select="../.." />
    <xsl:variable name="left"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>.<xsl:call-template name="timer-name" /></xsl:variable>
    <xsl:variable name="body">
      <xsl:for-each select="*[not(self::after)]">
        <line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$owner" /></xsl:apply-templates></line>
      </xsl:for-each>
    </xsl:variable>
    <!-- (one of a thing that waits to be let in counts only while it is in) -->
    <xsl:variable name="waits"><xsl:if test="($owner/waiting or count($owner | $scene-only) = count($scene-only)) and count($owner | $things) = count($things)"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>.inPlay &amp;&amp; </xsl:if></xsl:variable>
    <xsl:value-of select="concat('&#9;if (', $waits, $left, ' &gt; 0) {&#10;&#9;&#9;', $left, ' -= elapsed;&#10;')" />
    <xsl:call-template name="write-block">
      <xsl:with-param name="header" select="concat('if (', $left, ' &lt;= 0)')" />
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- A timer of the played screen that goes off once: while it is still
       to go, it counts down, and at 0 it is done and its verbs run. -->
  <xsl:template name="once-timer-lines">
    <xsl:variable name="until"><xsl:call-template name="timer-name" /></xsl:variable>
    <xsl:value-of select="concat('&#9;if (', $until, ' !== null) {&#10;&#9;&#9;', $until, ' -= elapsed;&#10;&#9;&#9;if (', $until, ' &lt;= 0) {&#10;&#9;&#9;&#9;', $until, ' = null;&#10;')" />
    <xsl:for-each select="*[not(self::after)]">
      <xsl:variable name="line"><xsl:apply-templates select="." mode="do" /></xsl:variable>
      <xsl:text>&#9;&#9;&#9;</xsl:text>
      <xsl:call-template name="replace"><xsl:with-param name="text" select="$line" /><xsl:with-param name="from" select="'&#10;'" /><xsl:with-param name="to" select="'&#10;&#9;&#9;&#9;'" /></xsl:call-template>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- A thing's timers, or the screen's: each counts down, and as often as
       it is done its verbs run and it counts again, the time worked out anew. -->
  <xsl:template name="timer-lines">
    <xsl:param name="who" select="''" />
    <xsl:variable name="object" select="self::object | self::group | self::member" />
    <xsl:variable name="thing">
      <xsl:choose>
        <xsl:when test="$who != ''"><xsl:value-of select="concat($who, '.')" /></xsl:when>
        <xsl:when test="$object"><xsl:call-template name="object-name" /><xsl:text>.</xsl:text></xsl:when>
      </xsl:choose>
    </xsl:variable>
    <xsl:for-each select="timers/timer[every]">
      <xsl:variable name="until"><xsl:call-template name="timer-name" /></xsl:variable>
      <xsl:variable name="left" select="concat($thing, $until)" />
      <xsl:variable name="body">
        <xsl:for-each select="*[not(self::every)]">
          <line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$object" /><xsl:with-param name="who" select="$who" /></xsl:apply-templates></line>
        </xsl:for-each>
        <line>
          <xsl:value-of select="concat($left, ' += ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$object" /></xsl:call-template>
          <xsl:text>;</xsl:text>
        </line>
      </xsl:variable>
      <xsl:variable name="lines">
        <xsl:value-of select="concat('&#9;', $left, ' -= elapsed;&#10;')" />
        <xsl:value-of select="concat('&#9;while (', $left, ' &lt;= 0) {&#10;')" />
        <xsl:call-template name="print-lines">
          <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
          <xsl:with-param name="indent" select="'&#9;&#9;'" />
        </xsl:call-template>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:variable>
      <xsl:choose>
        <!-- a timer of words waiting to be shown runs only while they are -->
        <xsl:when test="(count($object | $word-things) = count($word-things) and $object/waiting) or @sprite or ($object and count($object | $roomed) = count($roomed)) or ($object/waiting and count($object | $things) = count($things))">
          <!-- one of a look, only while it shows it; one of a thing in a room, only while that is where the hero is -->
          <xsl:variable name="lasting" select="@sprite and $object and count($object | $dying) != count($dying)" />
          <xsl:text>&#9;if (</xsl:text>
          <xsl:if test="not($lasting)"><xsl:value-of select="concat($thing, 'inPlay')" /></xsl:if>
          <xsl:if test="@sprite">
            <xsl:if test="not($lasting)"> &amp;&amp; </xsl:if>
            <xsl:value-of select="concat($thing, 'look === ')" />
            <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
          </xsl:if>
          <xsl:text>) {&#10;&#9;</xsl:text>
          <xsl:call-template name="replace">
            <xsl:with-param name="text" select="substring($lines, 1, string-length($lines) - 1)" />
            <xsl:with-param name="from" select="'&#10;'" />
            <xsl:with-param name="to" select="'&#10;&#9;'" />
          </xsl:call-template>
          <xsl:text>&#10;&#9;}&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="$lines" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- A grid that marches: every so long its cells' next picture comes
       up, with its sound, and they all step on as far as they go in that
       time. -->
  <xsl:template name="march">
    <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="frames" select="animation/frame" />
    <xsl:variable name="beat"><xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// the ', @name, ' step on together every ', normalize-space(animation/seconds), ' seconds')" />
    <xsl:if test="$frames/play">, a sound a step</xsl:if>
    <xsl:text>&#10;</xsl:text>
    <xsl:if test="$frames/play">
      <xsl:value-of select="concat('&#9;const ', $cell, 'Sounds = [')" />
      <xsl:for-each select="$frames">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="sound-name"><xsl:with-param name="sound" select="play/@sound" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>];&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#9;', $cell, 'Time += elapsed;&#10;&#9;while (', $cell, 'Time &gt;= ', $beat, ') {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $cell, 'Time -= ', $beat, ';&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $cell, 'Frame = (', $cell, 'Frame + 1) % ', count($frames), ';&#10;')" />
    <xsl:if test="$frames/play">
      <xsl:value-of select="concat('&#9;&#9;play(', $cell, 'Sounds[', $cell, 'Frame]);&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat('&#9;&#9;for (const ', $cell, ' of ')" />
    <xsl:call-template name="object-name" />
    <xsl:value-of select="concat(') {&#10;&#9;&#9;&#9;', $cell, '.position.x += ', $cell, '.velocity.x * ', $beat, ';&#10;&#9;&#9;&#9;', $cell, '.position.y += ', $cell, '.velocity.y * ', $beat, ';&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- A grid's looks that last a while: each cell's time in its look,
       and on to the next look when it is up. -->
  <xsl:template name="look-timers">
    <xsl:variable name="grid" select="." />
    <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// the ', @name, &quot;'s looks that last a while&#10;&#9;for (const &quot;, $cell, ' of ')" />
    <xsl:call-template name="object-name" />
    <xsl:value-of select="concat(') {&#10;&#9;&#9;', $cell, '.lookTime += elapsed;&#10;')" />
    <xsl:for-each select="group/timers/timer">
      <xsl:variable name="kind" select="../.." />
      <xsl:variable name="named"><xsl:call-template name="kind-look"><xsl:with-param name="kind" select="$kind" /><xsl:with-param name="sprite" select="$kind/sprite[@name = current()/@sprite]" /></xsl:call-template></xsl:variable>
      <xsl:variable name="header">
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:value-of select="concat('if (', $cell, '.look === ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$grid" /><xsl:with-param name="look" select="$named" /></xsl:call-template>
        <xsl:value-of select="concat(' &amp;&amp; ', $cell, '.lookTime &gt;= ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="after" /><xsl:with-param name="self" select="$kind" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:variable>
      <xsl:variable name="body">
        <xsl:for-each select="become">
          <line><xsl:call-template name="cell-becomes"><xsl:with-param name="cell" select="$cell" /></xsl:call-template></line>
        </xsl:for-each>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header" select="$header" />
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- What plays its pictures once through: when the last is over, what
       it does then, and it is taken away. -->
  <xsl:template name="played-through">
    <xsl:variable name="piece" select="." />
    <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
    <xsl:variable name="frames" select="animation/frame" />
    <xsl:variable name="length" select="count($frames[not(seconds)]) * number(animation/seconds) + sum($frames/seconds)" />
    <xsl:variable name="body">
      <xsl:for-each select="animation/then/*[not(self::despawn and not(@object))]">
        <line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$piece" /></xsl:apply-templates></line>
      </xsl:for-each>
      <line><xsl:value-of select="concat($list, '.splice(', $list, '.indexOf(', $one, '), 1);')" /></line>
    </xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// a ', @name, ' played through, then what it does&#10;')" />
    <xsl:value-of select="concat('&#9;for (const ', $one, ' of [...', $list, ']) {&#10;')" />
    <xsl:call-template name="write-block">
      <xsl:with-param name="header" select="concat('if (', $one, '.age &gt;= ', $length, ')')" />
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- What is fired at the window's edges: each in flight in turn; or,
       when it is only taken away there, those left inside kept. -->
  <xsl:template name="fired-edges">
    <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="collisions/collision[@edge][count(*) &gt; 1][*[last()][self::despawn[not(@* or node())]]] and not(collisions/collision[@edge][not(*[last()][self::despawn[not(@* or node())]])])">
        <xsl:call-template name="fired-edges-done"><xsl:with-param name="one" select="$one" /><xsl:with-param name="rules" select="collisions/collision[@edge]" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="not(collisions/collision[@edge][not(count(*) = 1 and despawn[not(@* or node())])])">
        <xsl:call-template name="fired-edges-gone"><xsl:with-param name="one" select="$one" /><xsl:with-param name="rules" select="collisions/collision[@edge]" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <!-- the rest in a loop, then those taken away at an edge -->
        <xsl:call-template name="fired-edges-loop"><xsl:with-param name="one" select="$one" /><xsl:with-param name="rules" select="collisions/collision[@edge][not(count(*) = 1 and despawn[not(@* or node())])]" /></xsl:call-template>
        <xsl:if test="collisions/collision[@edge][count(*) = 1 and despawn[not(@* or node())]]">
          <xsl:call-template name="fired-edges-gone"><xsl:with-param name="one" select="$one" /><xsl:with-param name="rules" select="collisions/collision[@edge][count(*) = 1 and despawn[not(@* or node())]]" /></xsl:call-template>
        </xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Those past the edges the rules name taken off the list, each rule's
       verbs done first. -->
  <xsl:template name="fired-edges-done">
    <xsl:param name="one" />
    <xsl:param name="rules" />
    <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
    <xsl:value-of select="concat('&#9;', $list, ' = ', $list, '.filter((', $one, ') =&gt; {&#10;')" />
    <xsl:for-each select="$rules">
      <xsl:variable name="body">
        <xsl:for-each select="*[position() &lt; last()]">
          <line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="../../.." /></xsl:apply-templates></line>
        </xsl:for-each>
        <line>return false;</line>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header"><xsl:text>if (</xsl:text><xsl:call-template name="edge-tests"><xsl:with-param name="of" select="concat($one, '.')" /></xsl:call-template><xsl:text>)</xsl:text></xsl:with-param>
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:text>&#9;&#9;return true;&#10;&#9;});&#10;</xsl:text>
  </xsl:template>

  <!-- Those past the edges the rules name taken off the list. -->
  <xsl:template name="fired-edges-gone">
    <xsl:param name="one" />
    <xsl:param name="rules" />
    <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
    <xsl:value-of select="concat('&#9;', $list, ' = ', $list, '.filter((', $one, ') =&gt; !(')" />
    <xsl:for-each select="$rules">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:call-template name="edge-tests"><xsl:with-param name="of" select="concat($one, '.')" /></xsl:call-template>
    </xsl:for-each>
    <xsl:text>));&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="fired-edges-loop">
    <xsl:param name="one" />
    <xsl:param name="rules" select="collisions/collision[@edge]" />
    <xsl:value-of select="concat('&#9;for (const ', $one, ' of ')" />
    <xsl:call-template name="fired-list-name" />
    <xsl:text>) {&#10;</xsl:text>
    <xsl:for-each select="$rules">
      <xsl:call-template name="edge-rule">
        <xsl:with-param name="of" select="concat($one, '.')" />
        <xsl:with-param name="self" select="../.." />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- What is fired meeting what its rules name, or what names it in its
       own: each in flight in turn, over a copy of the list so that one taken
       away leaves the rest in turn, against a thing, the first cell of a
       grid or the first of another piece it touches; both sides' rules, then
       whichever is taken away spliced out. A pair of pieces is written once,
       with the first in the file. -->
  <xsl:template name="fired-meetings">
    <xsl:variable name="piece" select="." />
    <xsl:variable name="earlier" select="$fired-touchers[count(. | $piece/preceding-sibling::object) = count($piece/preceding-sibling::object)]" />
    <xsl:variable name="named">
      <xsl:for-each select="collisions/collision[not(@edge)]">
        <xsl:variable name="rule" select="." />
        <xsl:for-each select="$things[@name = $rule/@object or ($rule/@class and (@class | parent::group/@class) = $rule/@class)]"><t kind="thing" id="{generate-id()}" /></xsl:for-each>
        <xsl:for-each select="($grids | $squads)[@name = $rule/@object or ($rule/@class and (@class = $rule/@class or @name = $rule/@class))]"><t kind="grid" id="{generate-id()}" /></xsl:for-each>
        <xsl:for-each select="$fired[@name = $rule/@object or ($rule/@class and @class = $rule/@class)]"><t kind="fired" id="{generate-id()}" /></xsl:for-each>
        <xsl:for-each select="($member-lists | $room-lists)[@name = $rule/@object or ($rule/@class and @class = $rule/@class)]"><t kind="list" id="{generate-id()}" /></xsl:for-each>
      </xsl:for-each>
      <xsl:for-each select="$things[(collisions | parent::group/collisions)/collision[count(. | $on-fired) = count($on-fired)][@object = $piece/@name or @class = $piece/@class]]"><t kind="thing" id="{generate-id()}" /></xsl:for-each>
      <xsl:for-each select="($grids | $squads)[collisions/collision[count(. | $on-fired) = count($on-fired)][@object = $piece/@name or @class = $piece/@class]]"><t kind="grid" id="{generate-id()}" /></xsl:for-each>
      <xsl:for-each select="$fired[collisions/collision[not(@edge)][@object = $piece/@name or @class = $piece/@class]]"><t kind="fired" id="{generate-id()}" /></xsl:for-each>
    </xsl:variable>
    <!-- a part of a grid first: met while it still sinks into it, before it lands -->
    <xsl:for-each select="collisions/collision[not(@edge)][@object = $grids//group/@name]">
      <xsl:call-template name="part-meeting"><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
    </xsl:for-each>
    <xsl:for-each select="exsl:node-set($named)/t[not(@id = preceding-sibling::t/@id)]">
      <xsl:variable name="target" select="$things[generate-id() = current()/@id] | $grids[generate-id() = current()/@id] | $squads[generate-id() = current()/@id] | $fired[generate-id() = current()/@id] | ($member-lists | $room-lists)[generate-id() = current()/@id]" />
      <xsl:if test="not(@kind = 'fired' and (count($target | $earlier) = count($earlier) or generate-id($target) = generate-id($piece)))">
        <xsl:call-template name="fired-pair">
          <xsl:with-param name="piece" select="$piece" />
          <xsl:with-param name="target" select="$target" />
          <xsl:with-param name="kind" select="string(@kind)" />
        </xsl:call-template>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- One piece and one thing, grid or other piece it meets. -->
  <xsl:template name="fired-pair">
    <xsl:param name="piece" />
    <xsl:param name="target" />
    <xsl:param name="kind" />
    <xsl:variable name="one"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="mine" select="$piece/collisions/collision[not(@edge)][@object = $target/@name or ($target/@class and @class = $target/@class) or ($kind = 'thing' and @class = $target/parent::group/@class) or ($kind = 'grid' and @class = $target/@name)]" />
    <xsl:variable name="theirs" select="($target/collisions | $target[$kind = 'thing']/parent::group/collisions)/collision[not(@edge)][@object = $piece/@name or ($piece/@class and @class = $piece/@class)]" />
    <xsl:variable name="gone" select="boolean($mine/despawn[not(@object)])" />
    <!-- taken away only when its rule's tests hold -->
    <xsl:variable name="maybe-gone" select="boolean($mine[despawn[not(@object)]][condition or any])" />
    <!-- a list with rules of its own on it: the one of it met, as a grid's cell -->
    <xsl:variable name="ruled" select="$kind = 'list' and boolean($theirs)" />
    <xsl:variable name="other">
      <xsl:choose>
        <xsl:when test="$kind = 'grid' or $ruled"><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$target" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$target" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="pieces"><xsl:call-template name="pair-list"><xsl:with-param name="target" select="$target" /><xsl:with-param name="kind" select="$kind" /></xsl:call-template></xsl:variable>
    <xsl:variable name="falls" select="count($piece | $fallers) = count($fallers)" />
    <!-- what falls meets by its hitbox, but by its picture what it lands on -->
    <xsl:variable name="me-box">
      <xsl:choose>
        <xsl:when test="$falls"><xsl:for-each select="$piece"><xsl:call-template name="faller-box"><xsl:with-param name="me" select="$one" /><xsl:with-param name="landing" select="boolean($mine/land | $theirs/land)" /></xsl:call-template></xsl:for-each></xsl:when>
        <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="body">
      <xsl:for-each select="$mine">
        <xsl:call-template name="rule-lines">
          <xsl:with-param name="who" select="$one" />
          <xsl:with-param name="self" select="$piece" />
          <xsl:with-param name="other" select="$other" />
          <xsl:with-param name="skip" select="despawn[not(@object)]" />
          <xsl:with-param name="guard"><xsl:if test="$falls"><xsl:call-template name="faller-guard"><xsl:with-param name="rule" select="." /><xsl:with-param name="piece" select="$piece" /><xsl:with-param name="me" select="$one" /><xsl:with-param name="met" select="$other" /></xsl:call-template></xsl:if></xsl:with-param>
          <xsl:with-param name="last"><xsl:if test="$maybe-gone and despawn[not(@object)]"><xsl:value-of select="concat($list, '.splice(', $list, '.indexOf(', $one, '), 1);')" /></xsl:if></xsl:with-param>
        </xsl:call-template>
      </xsl:for-each>
      <xsl:for-each select="$theirs">
        <xsl:call-template name="rule-lines">
          <xsl:with-param name="who" select="$other" />
          <xsl:with-param name="self" select="$target" />
          <xsl:with-param name="other" select="$one" />
          <xsl:with-param name="skip" select="despawn[not(@object)] | die[$kind = 'grid' or $kind = 'list']" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:if test="$kind = 'grid' and $theirs/die and count($target | $revealed-grids) = count($revealed-grids)">
        <line>
          <xsl:call-template name="out-name"><xsl:with-param name="grid" select="$target" /></xsl:call-template>
          <xsl:value-of select="concat('.push(', $other, ');')" />
        </line>
      </xsl:if>
      <xsl:if test="$kind != 'thing' and $theirs/despawn[not(@object)] | $theirs/die[$kind = 'grid' or $kind = 'list']">
        <line><xsl:value-of select="concat($pieces, '.splice(', $pieces, '.indexOf(', $other, '), 1);')" /></line>
      </xsl:if>
      <xsl:if test="$gone and not($maybe-gone)">
        <line><xsl:value-of select="concat($list, '.splice(', $list, '.indexOf(', $one, '), 1);')" /></line>
      </xsl:if>
    </xsl:variable>
    <xsl:variable name="test">
      <xsl:choose>
        <xsl:when test="$kind = 'thing'">
          <xsl:if test="count($target | $dying) = count($dying)"><xsl:value-of select="concat($other, '.inPlay &amp;&amp; ')" /></xsl:if>
          <xsl:choose>
            <xsl:when test="count($target | $grounds) = count($grounds)"><xsl:value-of select="concat('touchingGround(', $other, ', ', $one, ')')" /></xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="concat('touching(', $me-box, ', ')" />
              <xsl:choose>
                <xsl:when test="count($target | $hitboxed) = count($hitboxed)"><xsl:for-each select="$target"><xsl:call-template name="body"><xsl:with-param name="thing" select="$other" /></xsl:call-template></xsl:for-each></xsl:when>
                <xsl:otherwise><xsl:value-of select="$other" /></xsl:otherwise>
              </xsl:choose>
              <xsl:text>)</xsl:text>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <!-- any of a list, which has no rules of its own on it -->
        <xsl:when test="$kind = 'list' and not($ruled)"><xsl:value-of select="concat('touchingAny(', $me-box, ', ', $other, ')')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$other" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:value-of select="concat('&#9;for (const ', $one, ' of ')" />
    <xsl:choose>
      <xsl:when test="$gone"><xsl:value-of select="concat('[...', $list, ']')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$list" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>) {&#10;</xsl:text>
    <xsl:if test="$kind = 'grid' and $falls and ($mine/land or $theirs/land)">
      <!-- a slope's cells overlap: what falls lands on the lowest it touches -->
      <xsl:value-of select="concat('&#9;&#9;let ', $other, ' = null;&#10;&#9;&#9;for (const each of ', $pieces, ') {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (touching(', $me-box, ', each) &amp;&amp; (!', $other, ' || each.position.y &gt; ', $other, '.position.y)) { ', $other, ' = each; }&#10;&#9;&#9;}&#10;')" />
    </xsl:if>
    <xsl:if test="($kind = 'grid' or $kind = 'fired' or $ruled) and not($kind = 'grid' and $falls and ($mine/land or $theirs/land))">
      <xsl:value-of select="concat('&#9;&#9;const ', $other, ' = ', $pieces, '.find((each) =&gt; ')" />
      <xsl:choose>
        <xsl:when test="$kind = 'grid' and $target/collisions/type = 'pixel' and count($target | $turning-squads) != count($turning-squads)">
          <xsl:text>touchingPixels(each, </xsl:text>
          <xsl:choose>
            <xsl:when test="$target/collisions/collision/hole">each.picture</xsl:when>
            <xsl:otherwise><xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $target/sprite/bitmap/@from]" /></xsl:call-template></xsl:otherwise>
          </xsl:choose>
          <xsl:value-of select="concat(', ', $one, ')')" />
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('touching(', $me-box, ', each)')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>);&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="write-block">
      <xsl:with-param name="header" select="concat('if (', $test, ')')" />
      <xsl:with-param name="lines" select="exsl:node-set($body)/line[. != '']" />
      <xsl:with-param name="indent" select="'&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- The list a piece meets in: a grid's, or another piece's. -->
  <xsl:template name="pair-list">
    <xsl:param name="target" />
    <xsl:param name="kind" />
    <xsl:choose>
      <xsl:when test="$kind = 'grid' or $kind = 'list'"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$target" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$target" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- cutHole(): a hole in a cell's own picture, as <hole> cuts one. -->
  <xsl:template name="hole-function">
    <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// A hole in a ', $cell, &quot;'s own picture where `other` struck it: its lit pixels&#10;&quot;)" />
    <xsl:text>// within `radius` of the lit one nearest the middle of `other`, near enough
// to be touched by it, each at the edge kept at random by up to `rough`
// of the radius.
</xsl:text>
    <xsl:value-of select="concat('function cutHole(', $cell, ', other, radius, rough) {&#10;')" />
    <xsl:value-of select="concat('&#9;const rows = ', $cell, '.picture;&#10;')" />
    <xsl:value-of select="concat('&#9;const pixelSize = { x: ', $cell, '.size.x / rows[0].length, y: ', $cell, '.size.y / rows.length };&#10;')" />
    <xsl:value-of select="concat('&#9;const from = { x: other.position.x - ', $cell, '.position.x, y: other.position.y - ', $cell, '.position.y };&#10;')" />
    <xsl:text>	const middle = { x: from.x + other.size.x / 2, y: from.y + other.size.y / 2 };
	const centre = (row, column) =&gt; ({ x: (column + 0.5) * pixelSize.x, y: (row + 0.5) * pixelSize.y });

	// where it struck: the lit pixel nearest that middle, within 2 of the other's box
	let struck = middle;
	let nearest = -1;
	for (let row = 0; row &lt; rows.length; ++row) {
		for (let column = 0; column &lt; rows[row].length; ++column) {
			const at = centre(row, column);
			if (rows[row][column] === "." || at.x &lt; from.x - 2 || at.x &gt; from.x + other.size.x + 2 || at.y &lt; from.y - 2 || at.y &gt; from.y + other.size.y + 2) { continue; }
			const away = (at.x - middle.x) ** 2 + (at.y - middle.y) ** 2;
			if (nearest &lt; 0 || away &lt; nearest) {
				nearest = away;
				struck = at;
			}
		}
	}

	// each lit pixel within reach of it cleared
	for (let row = 0; row &lt; rows.length; ++row) {
		const pixels = [...rows[row]];
		for (let column = 0; column &lt; pixels.length; ++column) {
			const at = centre(row, column);
			const reach = radius * (1 - rough * between(0, 1));
			if ((at.x - struck.x) ** 2 + (at.y - struck.y) ** 2 &lt;= reach ** 2) { pixels[column] = "."; }
		}
		rows[row] = pixels.join("");
	}
}
</xsl:text>
  </xsl:template>

  <!-- A test said on="start" or on="end": extraLife by its name=, else
       once1, once2 in order. -->
  <xsl:template name="once-name">
    <xsl:choose>
      <xsl:when test="@name"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('once', count(preceding-sibling::condition[@on]) + 1)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Before the tests: each said on= marked due the frame it starts (or
       ends) holding, so that it runs when its turn comes. -->
  <xsl:template name="once-lines">
    <xsl:for-each select="$once-tests">
      <xsl:variable name="once"><xsl:call-template name="once-name" /></xsl:variable>
      <xsl:variable name="test"><xsl:call-template name="test"><xsl:with-param name="joined" select="false()" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;', 'const ', $once, 'Holds = ', $test, ';&#10;')" />
      <xsl:choose>
        <xsl:when test="@on = 'start'"><xsl:value-of select="concat('&#9;', 'if (', $once, 'Holds &amp;&amp; !', $once, 'Held) { ', $once, 'Due = true; }&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;', 'if (!', $once, 'Holds &amp;&amp; ', $once, 'Held) { ', $once, 'Due = true; }&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat('&#9;', $once, 'Held = ', $once, 'Holds;&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- One of the game's own tests and what it does; one holding a
       condition is tested with it (&&), and does what that one does. -->
  <xsl:template name="state-condition">
    <xsl:param name="before" />
    <xsl:param name="tests" select="''" />
    <xsl:param name="indent" select="'&#9;'" />
    <xsl:variable name="test">
      <xsl:call-template name="test"><xsl:with-param name="joined" select="$tests != '' or condition" /></xsl:call-template>
    </xsl:variable>
    <xsl:variable name="all">
      <xsl:if test="$tests != ''"><xsl:value-of select="concat($tests, ' &amp;&amp; ')" /></xsl:if>
      <xsl:value-of select="$test" />
    </xsl:variable>
    <xsl:choose>
      <!-- first doing something, then the first of those it holds that
           holds, else what it does otherwise -->
      <xsl:when test="first or otherwise">
        <xsl:value-of select="concat($indent, $before, 'if (', $all, ') {&#10;')" />
        <xsl:for-each select="first/*">
          <xsl:value-of select="concat($indent, '&#9;')" />
          <xsl:apply-templates select="." mode="do" />
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="condition">
          <xsl:call-template name="state-condition">
            <xsl:with-param name="before"><xsl:if test="position() &gt; 1">else </xsl:if></xsl:with-param>
            <xsl:with-param name="indent" select="concat($indent, '&#9;')" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:if test="otherwise">
          <xsl:variable name="body">
            <xsl:for-each select="otherwise/*"><line><xsl:apply-templates select="." mode="do" /></line></xsl:for-each>
          </xsl:variable>
          <xsl:call-template name="write-block">
            <xsl:with-param name="header" select="'else'" />
            <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
            <xsl:with-param name="indent" select="concat($indent, '&#9;')" />
          </xsl:call-template>
        </xsl:if>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:when>
      <!-- the last test holding several: the test, and the first of them
           that holds inside it -->
      <xsl:when test="count(condition) &gt; 1 and $tests = '' and not(following-sibling::condition) and not($scenes)">
        <xsl:value-of select="concat($indent, $before, 'if (', $test, ') {&#10;')" />
        <xsl:for-each select="condition">
          <xsl:call-template name="state-condition">
            <xsl:with-param name="before"><xsl:if test="position() &gt; 1">else </xsl:if></xsl:with-param>
            <xsl:with-param name="indent" select="concat($indent, '&#9;')" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:when>
      <xsl:when test="condition">
        <xsl:for-each select="condition">
          <xsl:call-template name="state-condition">
            <xsl:with-param name="before">
              <xsl:choose>
                <xsl:when test="position() &gt; 1">else </xsl:when>
                <xsl:otherwise><xsl:value-of select="$before" /></xsl:otherwise>
              </xsl:choose>
            </xsl:with-param>
            <xsl:with-param name="tests" select="$all" />
            <xsl:with-param name="indent" select="$indent" />
          </xsl:call-template>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <!-- on=: its turn once it has started (or ended) holding -->
        <xsl:variable name="once"><xsl:if test="@on"><xsl:call-template name="once-name" /></xsl:if></xsl:variable>
        <xsl:variable name="body">
          <xsl:if test="@on"><line><xsl:value-of select="concat($once, 'Due = false;')" /></line></xsl:if>
          <xsl:for-each select="*[not(self::any or self::remaining or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal)]">
            <line><xsl:apply-templates select="." mode="do" /></line>
          </xsl:for-each>
        </xsl:variable>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header">
            <xsl:choose>
              <xsl:when test="@on"><xsl:value-of select="concat($before, 'if (', $once, 'Due)')" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat($before, 'if (', $all, ')')" /></xsl:otherwise>
            </xsl:choose>
          </xsl:with-param>
          <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
          <xsl:with-param name="indent" select="$indent" />
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- click(): the mouse's buttons, the presses the screen on top answers. -->
  <xsl:template name="click-function">
    <xsl:text>&#10;function click(button, pressed) {&#10;&#9;if (!pressed) { return; }&#10;&#10;</xsl:text>
    <xsl:call-template name="presses"><xsl:with-param name="kind" select="'mouse'" /></xsl:call-template>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- mouse(at): the piece the mouse points to the cell under it, across
       and down each while the mouse is over its map. -->
  <xsl:template name="pointing-function">
    <xsl:variable name="piece" select="$map-pieces[@name = $pointing[1]/trigger/@object]" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="map"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece/.." /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;// The mouse over the ', $piece/../@name, ': the ', $piece/@name, ' to the cell under it, across and down each&#10;// while the mouse is over the ', $piece/../@name, '.&#10;function mouse(at) {&#10;')" />
    <xsl:if test="$screens">
      <xsl:text>&#9;if (screen() !== </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$pointing[1]/ancestor::state/@name" /></xsl:call-template>
      <xsl:text>) { return; }&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#9;const column = Math.floor((at.x - ', $map, 'Position.x) / ', $map, 'Tile.x);&#10;')" />
    <xsl:value-of select="concat('&#9;const row = Math.floor((at.y - ', $map, 'Position.y) / ', $map, 'Tile.y);&#10;')" />
    <xsl:value-of select="concat('&#9;if (column &gt;= 0 &amp;&amp; column &lt; ', $map, 'Columns) { ', $named, '.column = column; }&#10;')" />
    <xsl:value-of select="concat('&#9;if (row &gt;= 0 &amp;&amp; row &lt; ', $map, 'Rows) { ', $named, '.row = row; }&#10;}&#10;')" />
  </xsl:template>

  <!-- mouse(): the thing the mouse steers, its middle at the mouse, kept in the window. -->
  <xsl:template name="mouse-function">
    <xsl:variable name="input" select="$mouse-input[1]" />
    <xsl:variable name="object" select="$things[@name = $input/trigger/@object]" />
    <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
    <xsl:text>&#10;// The mouse</xsl:text>
    <xsl:if test="$stick-input"> (or pad 1's stick)</xsl:if>
    <xsl:value-of select="concat(' across the window: the ', $object/@name, &quot;'s middle follows it, kept inside the window.&#10;function mouse(x) {&#10;&quot;)" />
    <xsl:if test="$screens">
      <xsl:text>&#9;if (screen() !== </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$input/ancestor::state/@name" /></xsl:call-template>
      <xsl:text>) { return; }&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#9;', $thing, '.position.x = Math.max(0, Math.min(windowWidth - ', $thing, '.size.x, x - ', $thing, '.size.x / 2));&#10;}&#10;')" />
  </xsl:template>

  <!-- An action a rule runs: faster(), its verbs on the thing it is of. -->
  <xsl:template name="action-function">
    <xsl:variable name="object" select="ancestor::object[1] | ancestor::group[last()][count(. | $kinded-grids) = count($kinded-grids)]" />
    <xsl:text>&#10;function </xsl:text>
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@name" /></xsl:call-template>
    <!-- one of a class: done to the one it is given, keeper.down -->
    <xsl:variable name="classed-one" select="count($object | $classed) = count($classed)" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
    <xsl:variable name="who"><xsl:if test="$classed-one"><xsl:call-template name="camel"><xsl:with-param name="name" select="$object/@class" /></xsl:call-template></xsl:if></xsl:variable>
    <xsl:value-of select="concat('(', $who, ') {&#10;')" />
    <xsl:call-template name="out-of-play"><xsl:with-param name="object" select="$object" /><xsl:with-param name="who" select="$who" /></xsl:call-template>
    <xsl:variable name="body">
      <xsl:for-each select="*">
        <xsl:variable name="done"><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$object" /><xsl:with-param name="who" select="$who" /></xsl:apply-templates></xsl:variable>
        <line>
          <xsl:choose>
            <xsl:when test="$classed-one and contains($done, concat($named, '.'))">
              <xsl:call-template name="replace"><xsl:with-param name="text" select="$done" /><xsl:with-param name="from" select="concat($named, '.')" /><xsl:with-param name="to" select="concat($who, '.')" /></xsl:call-template>
            </xsl:when>
            <xsl:otherwise><xsl:value-of select="$done" /></xsl:otherwise>
          </xsl:choose>
        </line>
      </xsl:for-each>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;'" />
    </xsl:call-template>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- if (!duckling.inPlay) { return; }: a thing out of play does nothing. -->
  <xsl:template name="out-of-play">
    <xsl:param name="object" />
    <xsl:param name="who" select="''" />
    <xsl:if test="count($object | $dying) = count($dying)">
      <xsl:text>&#9;if (!</xsl:text>
      <xsl:choose>
        <xsl:when test="$who != ''"><xsl:value-of select="$who" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text>.inPlay) { return; }&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- An action a key presses: up(hedgehog1), its verbs done once, a hop
       that cannot land ending it. -->
  <xsl:template name="pressed-function">
    <xsl:variable name="owner" select="../.." />
    <xsl:variable name="who">
      <xsl:choose>
        <xsl:when test="$owner/self::group"><xsl:call-template name="loop-name"><xsl:with-param name="group" select="$owner" /></xsl:call-template></xsl:when>
        <xsl:when test="count($owner | $classed) = count($classed)"><xsl:call-template name="camel"><xsl:with-param name="name" select="$owner/@class" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="count($owner | $classed) = count($classed)"><xsl:value-of select="concat('&#10;// A ', $owner/@class, $quote, 's ', @name, ': ')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#10;// ', $owner/@name, ' ', @name, ': ')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:for-each select="hop[not(ancestor::map)]">
      <xsl:if test="position() &gt; 1">, then </xsl:if>
      <xsl:value-of select="concat('a hop ', @direction)" />
    </xsl:for-each>
    <xsl:if test="hop[not(ancestor::map)]"> when it lands inside the window</xsl:if>
    <xsl:for-each select="hop[ancestor::map]">
      <xsl:value-of select="concat('a cell ', @direction)" />
      <xsl:if test="following-sibling::*">, and only when it goes the rest</xsl:if>
    </xsl:for-each>
    <xsl:for-each select="go">
      <xsl:value-of select="concat('on ', @direction, ', ', normalize-space(.), ' cells a second')" />
    </xsl:for-each>
    <xsl:for-each select="set[not(*) and not(contains(@variable, '.'))]">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:value-of select="concat('its ', @variable, ' set to ', normalize-space(.))" />
    </xsl:for-each>
    <xsl:for-each select="trigger[@class][here]">
      <xsl:value-of select="concat('the ', $map-lists[@class = current()/@class]/@name, ' in its cell told to ', @action)" />
    </xsl:for-each>
    <xsl:if test="drop">what it carries put down where it is</xsl:if>
    <xsl:if test="jump">up off the ground</xsl:if>
    <xsl:for-each select="slide">
      <xsl:value-of select="concat('every one of the ', $slid[@class = current()/@class]/@name, ' as far as it goes ', @direction)" />
      <xsl:if test="following-sibling::*">, and only when one moved the rest</xsl:if>
    </xsl:for-each>
    <xsl:for-each select="spawn[not(@object = preceding-sibling::spawn/@object)]">
      <xsl:if test="position() = 1 and ../set[not(*) and not(contains(@variable, '.'))]">, </xsl:if>
      <xsl:variable name="many" select="count(../spawn[@object = current()/@object])" />
      <xsl:variable name="most" select="normalize-space($fired[@name = current()/@object]/most)" />
      <xsl:choose>
        <xsl:when test="$many = 1"><xsl:value-of select="concat('a ', @object)" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($many, ' ', @object, 's')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text> let go</xsl:text>
      <xsl:choose>
        <xsl:when test="$most = '1'">, when none is out</xsl:when>
        <xsl:when test="$most != ''"><xsl:value-of select="concat(', while fewer than ', $most, ' are out')" /></xsl:when>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="become[not(@object)]">
      <xsl:value-of select="concat('its ', @sprite, ' from the start')" />
    </xsl:for-each>
    <xsl:for-each select="set[$owner/light and @variable = concat($owner/@name, '.light')][1]">
      <xsl:value-of select="concat('its light out to ', normalize-space(.))" />
    </xsl:for-each>
    <xsl:if test="set[@variable = concat($owner/@name, '.x')]//random and set[@variable = concat($owner/@name, '.y')]//random">somewhere else at random</xsl:if>
    <xsl:for-each select="set[starts-with(substring-after(@variable, '.'), 'velocity.')][1]">
      <xsl:value-of select="concat('the ', substring-before(@variable, '.'), ' sent on its way')" />
    </xsl:for-each>
    <xsl:for-each select="fire[not(preceding-sibling::hop)]">
      <xsl:variable name="most" select="normalize-space($fired[@name = current()/@object]/most)" />
      <xsl:value-of select="concat('a ', @object, ' fired')" />
      <xsl:choose>
        <xsl:when test="$most = '1'">, when none is in flight</xsl:when>
        <xsl:when test="$most != ''"><xsl:value-of select="concat(', when fewer than ', $most, ' are in flight')" /></xsl:when>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>.&#10;function </xsl:text>
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@name" /></xsl:call-template>
    <xsl:text>(</xsl:text>
    <xsl:if test="$owner/self::group or count($owner | $classed) = count($classed)"><xsl:value-of select="$who" /></xsl:if>
    <xsl:text>) {&#10;</xsl:text>
    <xsl:call-template name="out-of-play"><xsl:with-param name="object" select="$owner" /><xsl:with-param name="who"><xsl:if test="count($owner | $classed) = count($classed)"><xsl:value-of select="$who" /></xsl:if></xsl:with-param></xsl:call-template>
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template></xsl:variable>
    <xsl:variable name="body">
      <xsl:for-each select="*">
        <xsl:variable name="done"><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$owner" /><xsl:with-param name="who" select="$who" /></xsl:apply-templates></xsl:variable>
        <line>
          <xsl:choose>
            <!-- one of a class: its own numbers by the name it is given -->
            <xsl:when test="count($owner | $classed) = count($classed) and contains($done, concat($named, '.'))">
              <xsl:call-template name="replace"><xsl:with-param name="text" select="$done" /><xsl:with-param name="from" select="concat($named, '.')" /><xsl:with-param name="to" select="concat($who, '.')" /></xsl:call-template>
            </xsl:when>
            <xsl:otherwise><xsl:value-of select="$done" /></xsl:otherwise>
          </xsl:choose>
        </line>
      </xsl:for-each>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;'" />
    </xsl:call-template>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- up: a held input of the computer's seat, by its first button. -->
  <xsl:template name="seat-key">
    <xsl:param name="input" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name" select="normalize-space(($input/@button | $input/button)[1])" />
    </xsl:call-template>
  </xsl:template>

  <!-- wHeld || pad1UpHeld: any of an input's buttons down. -->
  <xsl:template name="held-test">
    <xsl:param name="input" select="." />
    <xsl:for-each select="$input/@button | $input/button">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:call-template name="held-name"><xsl:with-param name="button"><xsl:call-template name="button-of" /></xsl:with-param></xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- [ball, paddle1, paddle2]: these things, or every one, and those spread
       in. -->
  <xsl:template name="all-things">
    <xsl:param name="things" select="$things" />
    <xsl:param name="spread" select="/.." />
    <xsl:text>[</xsl:text>
    <xsl:for-each select="$things">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="object-name" />
    </xsl:for-each>
    <!-- and every cell of these grids, every one of these in flight -->
    <xsl:for-each select="$spread">
      <xsl:if test="$things or position() &gt; 1">, </xsl:if>
      <xsl:text>...</xsl:text>
      <xsl:choose>
        <xsl:when test="count(. | $fired) = count($fired)"><xsl:call-template name="fired-list-name" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <!-- Up or down a ladder of its class: a climb held from the ground at
       one puts it on, at its middle; on it, its feet go the climb's way,
       kept between the ladder's top and bottom, and off at either end. -->
  <xsl:template name="climb-lines">
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="ladders" select="$things[@class = current()/actions/action/climb/@class]" />
    <xsl:variable name="ladder-list" select="$ladder-grids[@class = current()/actions/action/climb/@class][1]" />
    <!-- a list of whole ladders, and what it steps off them onto -->
    <xsl:variable name="floors" select="$grids[@class = current()/collisions/collision[land]/@class][1]" />
    <xsl:text>&#9;const at = </xsl:text>
    <xsl:choose>
      <xsl:when test="$ladder-list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$ladder-list" /></xsl:call-template></xsl:when>
      <xsl:otherwise>
        <xsl:text>[</xsl:text>
        <xsl:for-each select="$ladders">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:call-template name="object-name" />
        </xsl:for-each>
        <xsl:text>]</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>.find((each) =&gt; </xsl:text>
    <xsl:if test="$ladders[count(. | $dying) = count($dying)]">each.inPlay &amp;&amp; </xsl:if>
    <xsl:value-of select="concat('atLadder(', $thing, ', each)); // the ladder it is at&#10;')" />
    <xsl:value-of select="concat('&#9;const feet = ', $thing, '.position.y + ', $thing, '.size.y;&#10;')" />
    <xsl:value-of select="concat('&#9;if (!at) { ', $thing, '.climbing = false; }&#10;')" />
    <xsl:value-of select="concat('&#9;else if (', $thing, '.climbing || (', $thing, '.grounded &amp;&amp; ((', $thing, '.climb &lt; 0 &amp;&amp; feet &gt; at.position.y + 0.5) || (', $thing, '.climb &gt; 0 &amp;&amp; feet &lt; at.position.y + at.size.y - 0.5)))) {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (!', $thing, '.climbing) {&#10;&#9;&#9;&#9;', $thing, '.climbing = true;&#10;&#9;&#9;&#9;', $thing, '.jumping = false;&#10;&#9;&#9;&#9;', $thing, '.position.x = at.position.x + at.size.x / 2 - ', $thing, '.size.x / 2;&#10;&#9;&#9;}&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const to = Math.min(Math.max(feet + ', $thing, '.climb * elapsed, at.position.y), at.position.y + at.size.y);&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $thing, '.velocity = { x: 0, y: elapsed &gt; 0 ? (to - feet) / elapsed : 0 };&#10;')" />
    <xsl:choose>
      <xsl:when test="$ladder-list and $floors">
        <!-- off at an end only onto something to stand on: it holds at the top of a broken ladder -->
        <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.climb !== 0 &amp;&amp; (to &lt;= at.position.y || to &gt;= at.position.y + at.size.y) &amp;&amp; floorAt(', $thing, ', ')" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$floors" /></xsl:call-template>
        <xsl:value-of select="concat(', to)) { ', $thing, '.climbing = false; }&#10;&#9;}&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.climb !== 0 &amp;&amp; (to &lt;= at.position.y || to &gt;= at.position.y + at.size.y)) { ', $thing, '.climbing = false; }&#10;&#9;}&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A thing the keys move: still, then each held key's moves. -->
  <xsl:template name="held-moves">
    <xsl:choose>
      <xsl:when test="count(. | $swingers) = count($swingers)"><xsl:call-template name="swing-line" /></xsl:when>
      <xsl:when test="count(. | $runners) = count($runners)"><xsl:call-template name="runner-held-lines" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="held-moves-of" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="held-moves-of">
    <xsl:variable name="object" select="." />
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <!-- the keys set the speed of what they <move>; what they <thrust> keeps it -->
    <xsl:choose>
      <!-- standing on things, only the way across, and that not in a jump -->
      <xsl:when test="count($object | $footed) = count($footed)">
        <xsl:if test="count($object | $climbers) = count($climbers)">
          <xsl:value-of select="concat('&#9;', $thing, '.climb = 0;&#10;')" />
        </xsl:if>
        <xsl:value-of select="concat('&#9;if (!', $thing, '.jumping) { ', $thing, '.velocity.x = 0; }&#10;')" />
      </xsl:when>
      <xsl:when test="not(($object/actions/action | $object/parent::group/actions/action)[thrust or turn]) or ($object/actions/action | $object/parent::group/actions/action)/move">
        <xsl:value-of select="concat('&#9;', $thing, '.velocity = { x: 0, y: 0 };&#10;')" />
      </xsl:when>
    </xsl:choose>
    <!-- a shape whose flame shows while it thrusts: whether a key held thrusts it -->
    <xsl:if test="count($object | $thrusters) = count($thrusters)">
      <xsl:value-of select="concat('&#9;', $thing, '.thrusting = ')" />
      <xsl:for-each select="$played/inputs//input[not(@axis)][trigger[@object = $object/@name][@action = $object/actions/action[thrust]/@name]]">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:call-template name="held-test" />
      </xsl:for-each>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="$played/inputs//input[not(@axis)][trigger/@object = $object/@name][not(trigger/@action = $pressed/@name)]">
      <xsl:text>&#9;if (</xsl:text>
      <xsl:variable name="bracketed" select="trigger[@object = $object/@name][@from] and count(@button | button) &gt; 1" />
      <xsl:if test="$bracketed">(</xsl:if>
      <xsl:choose>
        <xsl:when test="$computer and ancestor::seat/@number = $computer/@seat">
          <xsl:value-of select="concat('seat', $computer/@seat, '.')" />
          <xsl:call-template name="seat-key" />
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="held-test" /></xsl:otherwise>
      </xsl:choose>
      <xsl:for-each select="trigger[@object = $object/@name][@from][1]">
        <!-- only while it shows that look -->
        <xsl:if test="$bracketed">)</xsl:if>
        <xsl:value-of select="concat(' &amp;&amp; ', $thing, '.look === ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@from" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>) {</xsl:text>
      <xsl:for-each select="trigger[@object = $object/@name]">
        <xsl:variable name="action" select="@action" />
        <xsl:variable name="done" select="($object/actions/action[@name = $action] | $object/parent::group/actions/action[@name = $action])[1]" />
        <xsl:if test="not($done)">
          <xsl:message terminate="yes">web-js-shape cannot find the action '<xsl:value-of select="$action" />' of '<xsl:value-of select="$object/@name" />'</xsl:message>
        </xsl:if>
        <!-- a looping sound sounds while the key is held (keepEngine) -->
        <xsl:for-each select="$done/*[not(self::play[@sound = $looped/@name])]">
          <xsl:text> </xsl:text>
          <xsl:apply-templates select="." mode="held">
            <xsl:with-param name="who" select="$thing" />
            <xsl:with-param name="self" select="$object" />
          </xsl:apply-templates>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text> }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="count($object | $facers) = count($facers)">
      <xsl:value-of select="concat('&#9;if (', $thing, '.velocity.x !== 0 || ', $thing, '.velocity.y !== 0) {&#10;&#9;&#9;const speed = Math.hypot(', $thing, '.velocity.x, ', $thing, '.velocity.y);&#10;&#9;&#9;', $thing, '.facing = { x: ', $thing, '.velocity.x / speed, y: ', $thing, '.velocity.y / speed };&#10;&#9;}&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- x: 1, y: 0: the way a facing names, across and down. -->
  <xsl:template name="facing-way">
    <xsl:variable name="facing" select="normalize-space(facing)" />
    <xsl:choose>
      <xsl:when test="$facing = 'up'">x: 0, y: -1</xsl:when>
      <xsl:when test="$facing = 'down'">x: 0, y: 1</xsl:when>
      <xsl:when test="$facing = 'left'">x: -1, y: 0</xsl:when>
      <xsl:otherwise>x: 1, y: 0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- An object's or a group's <collision edge>s: for a group, each of its
       members in turn. -->
  <xsl:template name="edges">
    <xsl:choose>
      <xsl:when test="count(. | $laned-squads) = count($laned-squads)"><xsl:call-template name="lane-edges" /></xsl:when>
      <xsl:when test="count(. | $marching) = count($marching)"><xsl:call-template name="marching-edges" /></xsl:when>
      <xsl:when test="count(. | $grids | $squads) = count($grids | $squads)">
        <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;for (const ', $cell, ' of ')" />
        <xsl:call-template name="object-name" />
        <xsl:text>) {&#10;</xsl:text>
        <xsl:for-each select="collisions/collision[@edge]">
          <xsl:call-template name="edge-rule">
            <xsl:with-param name="of" select="concat($cell, '.')" />
            <xsl:with-param name="self" select="../.." />
            <xsl:with-param name="indent" select="'&#9;&#9;'" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:when test="self::group">
        <xsl:variable name="one"><xsl:call-template name="loop-name"><xsl:with-param name="group" select="." /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#9;for (const ', $one, ' of ')" />
        <xsl:call-template name="all-things"><xsl:with-param name="things" select="member" /></xsl:call-template>
        <xsl:text>) {&#10;</xsl:text>
        <xsl:for-each select="collisions/collision[@edge]">
          <xsl:call-template name="edge-rule">
            <xsl:with-param name="of" select="concat($one, '.')" />
            <xsl:with-param name="self" select="../.." />
            <xsl:with-param name="indent" select="'&#9;&#9;'" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="rules">
          <xsl:for-each select="collisions/collision[@edge]">
            <xsl:call-template name="edge-rule">
              <xsl:with-param name="of" select="concat($thing, '.')" />
              <xsl:with-param name="self" select="../.." />
              <xsl:with-param name="indent" select="'&#9;'" />
            </xsl:call-template>
          </xsl:for-each>
        </xsl:variable>
        <xsl:choose>
          <!-- a thing with a way of its own meets them only while it is in play -->
          <xsl:when test="count(. | $dying) = count($dying) and velocity">
            <xsl:call-template name="wrapped">
              <xsl:with-param name="header" select="concat('if (', $thing, '.inPlay)')" />
              <xsl:with-param name="text" select="$rules" />
            </xsl:call-template>
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="$rules" /></xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A grid that marches at the window's sides: when any cell is past
       one, every cell turns round, goes back by the step it took, and does
       the rest of the rule. -->
  <xsl:template name="marching-edges">
    <xsl:variable name="grid" select="." />
    <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="beat"><xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="3" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="collisions/collision[@edge]">
      <xsl:value-of select="concat('&#9;// the ', $grid/@name, ' at the window', &quot;'s sides, all together: turned round, back a step and on&#10;&quot;)" />
      <xsl:value-of select="concat('&#9;if (', $list, '.some((', $cell, ') =&gt; ')" />
      <xsl:call-template name="edge-tests"><xsl:with-param name="of" select="concat($cell, '.')" /></xsl:call-template>
      <xsl:text>)) {&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;for (const ', $cell, ' of ', $list, ') {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $cell, '.velocity.x = -', $cell, '.velocity.x;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $cell, '.position.x += ', $cell, '.velocity.x * ', $beat, ';&#10;')" />
      <xsl:for-each select="*[not(self::bounce)]">
        <xsl:text>&#9;&#9;&#9;</xsl:text>
        <xsl:apply-templates select="." mode="touch"><xsl:with-param name="who" select="$cell" /><xsl:with-param name="self" select="$grid" /></xsl:apply-templates>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- a.position.y < 0 || ...: whether a thing is past the edges a rule names. -->
  <xsl:template name="edge-tests">
    <xsl:param name="of" />
    <xsl:param name="edge" select="@edge" />
    <xsl:variable name="named">
      <xsl:choose>
        <xsl:when test="$edge = 'vertical'">top bottom </xsl:when>
        <xsl:when test="$edge = 'horizontal'">left right </xsl:when>
        <xsl:when test="$edge = 'all'">top bottom left right </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($edge, ' ')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="contains($named, 'top ')"><xsl:value-of select="concat($of, 'position.y &lt; 0')" /></xsl:if>
    <xsl:if test="contains($named, 'bottom ')">
      <xsl:if test="contains($named, 'top ')"> || </xsl:if>
      <xsl:value-of select="concat($of, 'position.y &gt; windowHeight - ', $of, 'size.y')" />
    </xsl:if>
    <xsl:if test="contains($named, 'left ')">
      <xsl:if test="contains($named, 'top ') or contains($named, 'bottom ')"> || </xsl:if>
      <xsl:value-of select="concat($of, 'position.x &lt; 0')" />
    </xsl:if>
    <xsl:if test="contains($named, 'right ')">
      <xsl:if test="$named != 'right '"> || </xsl:if>
      <xsl:value-of select="concat($of, 'position.x &gt; windowWidth - ', $of, 'size.x')" />
    </xsl:if>
  </xsl:template>

  <!-- One <collision edge>: an if for each edge it names, or one if for
       them all when it does the same at each. -->
  <xsl:template name="edge-rule">
    <xsl:param name="of" />
    <xsl:param name="self" />
    <xsl:param name="indent" />
    <xsl:variable name="rule" select="." />
    <xsl:variable name="named">
      <xsl:choose>
        <xsl:when test="@edge = 'vertical'"><edge>top</edge><edge>bottom</edge></xsl:when>
        <xsl:when test="@edge = 'horizontal'"><edge>left</edge><edge>right</edge></xsl:when>
        <xsl:when test="@edge = 'all'"><edge>top</edge><edge>bottom</edge><edge>left</edge><edge>right</edge></xsl:when>
        <xsl:otherwise><edge><xsl:value-of select="@edge" /></edge></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="written">
      <xsl:for-each select="exsl:node-set($named)/edge">
        <xsl:variable name="edge" select="string(.)" />
        <rule>
          <test>
            <xsl:choose>
              <xsl:when test="$edge = 'top'"><xsl:value-of select="concat($of, 'position.y &lt; 0')" /></xsl:when>
              <xsl:when test="$edge = 'bottom'"><xsl:value-of select="concat($of, 'position.y &gt; windowHeight - ', $of, 'size.y')" /></xsl:when>
              <xsl:when test="$edge = 'left'"><xsl:value-of select="concat($of, 'position.x &lt; 0')" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat($of, 'position.x &gt; windowWidth - ', $of, 'size.x')" /></xsl:otherwise>
            </xsl:choose>
          </test>
          <xsl:for-each select="$rule/*">
            <line>
              <xsl:apply-templates select="." mode="edge">
                <xsl:with-param name="of" select="$of" />
                <xsl:with-param name="self" select="$self" />
                <xsl:with-param name="edge" select="$edge" />
              </xsl:apply-templates>
            </line>
          </xsl:for-each>
        </rule>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="rules" select="exsl:node-set($written)/rule" />
    <xsl:variable name="first-code">
      <xsl:for-each select="$rules[1]/line"><xsl:value-of select="concat(., '|')" /></xsl:for-each>
    </xsl:variable>
    <xsl:variable name="differ">
      <xsl:for-each select="$rules">
        <xsl:variable name="code"><xsl:for-each select="line"><xsl:value-of select="concat(., '|')" /></xsl:for-each></xsl:variable>
        <xsl:if test="$code != $first-code">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="not($rule/*[not(self::wrap)])">
        <!-- a wrap writes its own test: its lines as they are -->
        <xsl:call-template name="print-lines">
          <xsl:with-param name="lines" select="$rules/line" />
          <xsl:with-param name="indent" select="$indent" />
        </xsl:call-template>
      </xsl:when>
      <xsl:when test="count($rules) &gt; 1 and $differ = ''">
        <xsl:variable name="header">
          <xsl:text>if (</xsl:text>
          <xsl:for-each select="$rules">
            <xsl:if test="position() &gt; 1"> || </xsl:if>
            <xsl:value-of select="test" />
          </xsl:for-each>
          <xsl:text>)</xsl:text>
        </xsl:variable>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="$header" />
          <xsl:with-param name="lines" select="$rules[1]/line" />
          <xsl:with-param name="indent" select="$indent" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$rules">
          <xsl:call-template name="write-block">
            <xsl:with-param name="header" select="concat('if (', test, ')')" />
            <xsl:with-param name="lines" select="line" />
            <xsl:with-param name="indent" select="$indent" />
          </xsl:call-template>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- An object's <collision>s naming no edge: on meeting another thing,
       of the class or the object it names, or any. Rules that name the same
       share one loop, in the file's order; a grid's array is looped over
       with its cells' own rules (grids.xsl), even where the thing has none
       for them. -->
  <xsl:template name="meetings">
    <xsl:choose>
      <xsl:when test="self::group">
        <!-- each member in turn, the group's rules on it -->
        <xsl:variable name="one"><xsl:call-template name="loop-name"><xsl:with-param name="group" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="each">
          <xsl:call-template name="object-meetings"><xsl:with-param name="thing" select="$one" /></xsl:call-template>
        </xsl:variable>
        <xsl:value-of select="concat('&#9;for (const ', $one, ' of ')" />
        <xsl:call-template name="all-things"><xsl:with-param name="things" select="member" /></xsl:call-template>
        <xsl:text>) {&#10;&#9;</xsl:text>
        <xsl:call-template name="replace">
          <xsl:with-param name="text" select="substring($each, 1, string-length($each) - 1)" />
          <xsl:with-param name="from" select="'&#10;'" />
          <xsl:with-param name="to" select="'&#10;&#9;'" />
        </xsl:call-template>
        <xsl:text>&#10;&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="object-meetings" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The meetings of an object, or of a group's member ($thing). -->
  <xsl:template name="object-meetings">
    <xsl:param name="thing"><xsl:call-template name="object-name" /></xsl:param>
    <xsl:variable name="object" select="." />
    <xsl:variable name="touches" select="collisions/collision[not(@edge)][count(. | $on-fired) != count($on-fired) or @class = $squads/@class or @class = $loose-grids/@class][not(@class = $map-lists/@class)][not(@class = ($stack-lists | $stack-lists/group)/@class)][not(@class = $swarms/@class)][not(@class = $schools/@class)][not(@by or @hitbox or collision)]" />
    <xsl:variable name="all">
      <xsl:if test="count(. | $boxed) = count($boxed)">
        <xsl:call-template name="boxed-meetings"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
      </xsl:if>
      <xsl:if test="count(. | $hitboxed) = count($hitboxed) and count(. | $boxed) != count($boxed) and ($touches or $grids[(collisions | group/collisions)/collision/@object = $object/@name])">
        <xsl:value-of select="concat('&#9;const ', $thing, 'Body = ')" />
        <xsl:call-template name="body"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:for-each select="$touches">
        <xsl:variable name="rule" select="." />
        <xsl:variable name="alike" select="$touches[string(@class) = string($rule/@class) and string(@object) = string($rule/@object) and string(@unless) = string($rule/@unless)]" />
        <xsl:if test="generate-id($alike[1]) = generate-id($rule)">
          <xsl:call-template name="meeting">
            <xsl:with-param name="object" select="$object" />
            <xsl:with-param name="thing" select="$thing" />
            <xsl:with-param name="rules" select="$alike" />
          </xsl:call-template>
        </xsl:if>
      </xsl:for-each>
      <xsl:for-each select="$grids[(collisions | group/collisions)/collision/@object = $object/@name][not((@class | @name) = $touches/@class or @name = $touches/@object)]">
        <xsl:call-template name="grid-meeting">
          <xsl:with-param name="grid" select="." />
          <xsl:with-param name="thing" select="$thing" />
          <xsl:with-param name="object" select="$object" />
          <xsl:with-param name="rules" select="/.." />
        </xsl:call-template>
      </xsl:for-each>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="normalize-space($all) = ''" />
      <xsl:when test="count(. | $dying) = count($dying)">
        <xsl:call-template name="wrapped">
          <xsl:with-param name="header">
            <xsl:value-of select="concat('if (', $thing, '.inPlay')" />
            <xsl:if test="count(. | $fliers) = count($fliers)"><xsl:value-of select="concat(' &amp;&amp; ', $thing, '.airTime &lt;= 0')" /></xsl:if>
            <xsl:text>)</xsl:text>
          </xsl:with-param>
          <xsl:with-param name="text" select="$all" />
        </xsl:call-template>
      </xsl:when>
      <!-- in the air, it touches nothing -->
      <xsl:when test="count(. | $fliers) = count($fliers)">
        <xsl:call-template name="wrapped">
          <xsl:with-param name="header" select="concat('if (', $thing, '.airTime &lt;= 0)')" />
          <xsl:with-param name="text" select="$all" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$all" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- inset(duckling, 6, 4): the box a thing with a hitbox (the context)
       touches with; a side each when any thing's sides differ. -->
  <xsl:template name="body">
    <xsl:param name="thing" />
    <xsl:variable name="box" select="collisions/hitbox" />
    <xsl:value-of select="concat('inset(', $thing, ', ')" />
    <xsl:choose>
      <xsl:when test="count($hitboxed) = count($evenly-hitboxed)">
        <xsl:call-template name="value"><xsl:with-param name="node" select="$box/*[self::horizontal or self::all][1]" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$box/*[self::vertical or self::all][1]" /><xsl:with-param name="self" select="." /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="side"><xsl:with-param name="side" select="$box/left | $box/horizontal[not(../left)] | $box/all[not(../left or ../horizontal)]" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="side"><xsl:with-param name="side" select="$box/top | $box/vertical[not(../top)] | $box/all[not(../top or ../vertical)]" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="side"><xsl:with-param name="side" select="$box/right | $box/horizontal[not(../right)] | $box/all[not(../right or ../horizontal)]" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="side"><xsl:with-param name="side" select="$box/bottom | $box/vertical[not(../bottom)] | $box/all[not(../bottom or ../vertical)]" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template name="side">
    <xsl:param name="side" />
    <xsl:choose>
      <xsl:when test="$side"><xsl:value-of select="normalize-space($side)" /></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Lines already written at one tab, put one deeper in a block:
       header { text }. -->
  <xsl:template name="wrapped">
    <xsl:param name="header" />
    <xsl:param name="text" />
    <xsl:value-of select="concat('&#9;', $header, ' {&#10;&#9;')" />
    <xsl:call-template name="replace">
      <xsl:with-param name="text" select="substring($text, 1, string-length($text) - 1)" />
      <xsl:with-param name="from" select="'&#10;'" />
      <xsl:with-param name="to" select="'&#10;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#10;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- !touchingAny(ducklingBody, nests): whether a thing touches none of a
       class (or a grid by name) that a rule is passed over for. -->
  <xsl:template name="unless-test">
    <xsl:param name="object" />
    <xsl:param name="thing" />
    <xsl:param name="unless" />
    <xsl:variable name="body">
      <xsl:value-of select="$thing" />
      <xsl:if test="count($object | $hitboxed) = count($hitboxed)">Body</xsl:if>
    </xsl:variable>
    <xsl:variable name="tests">
      <xsl:for-each select="$grids[@class = $unless or @name = $unless]">
        <t>
          <xsl:value-of select="concat('touchingAny(', $body, ', ')" />
          <xsl:call-template name="object-name" />
          <xsl:text>)</xsl:text>
        </t>
      </xsl:for-each>
      <xsl:for-each select="$things[(@class | parent::group/@class) = $unless or @name = $unless][generate-id() != generate-id($object)]">
        <t>
          <xsl:value-of select="concat('touching(', $body, ', ')" />
          <xsl:call-template name="object-name" />
          <xsl:text>)</xsl:text>
        </t>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="all" select="exsl:node-set($tests)/t" />
    <xsl:choose>
      <xsl:when test="count($all) = 1"><xsl:value-of select="concat('!', $all)" /></xsl:when>
      <xsl:otherwise>
        <xsl:text>!(</xsl:text>
        <xsl:for-each select="$all">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:value-of select="." />
        </xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- touching(ball, paddle), or by the lit pixels of a picture,
       touchingPixels(rocket, rocketsPicture, cell). -->
  <xsl:template name="touch-test">
    <xsl:param name="object" />
    <xsl:param name="thing" />
    <xsl:param name="other" />
    <xsl:choose>
      <xsl:when test="count($object | $shaped) = count($shaped)">
        <xsl:text>meet(</xsl:text>
        <xsl:call-template name="shape-of"><xsl:with-param name="object" select="$object" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:choose>
          <xsl:when test="$things[@name = $other]"><xsl:call-template name="shape-of"><xsl:with-param name="object" select="$things[@name = $other]" /></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:value-of select="$other" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="$object/collisions/type = 'pixel' and not($object/heading)">
        <xsl:value-of select="concat('touchingPixels(', $thing, ', ')" />
        <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $object/sprite/bitmap/@from]" /></xsl:call-template>
        <xsl:value-of select="concat(', ', $other, ')')" />
      </xsl:when>
      <!-- what it stands on, under its feet's whole width -->
      <xsl:when test="count($object | $hitboxed) = count($hitboxed) and not(self::collision[land])">
        <xsl:value-of select="concat('touching(', $thing, 'Body, ', $other, ')')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('touching(', $thing, ', ', $other, ')')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The rules of one thing that name the same class, object or any. -->
  <xsl:template name="meeting">
    <xsl:param name="object" />
    <xsl:param name="thing" />
    <xsl:param name="rules" />
    <xsl:variable name="class" select="@class" />
    <xsl:variable name="named" select="@object" />
    <xsl:variable name="grid" select="$grids[($class and (@class = $class or @name = $class)) or @name = $named] | $squads[$class and (@class = $class or @name = $class)]" />
    <xsl:variable name="others" select="$things[generate-id() != generate-id($object)]
        [($named and (@name | parent::group/@name) = $named) or ($class and (@class | parent::group/@class) = $class) or (not($named) and not($class))]" />
    <xsl:variable name="other">
      <xsl:choose>
        <xsl:when test="count($others) = 1"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$others" /></xsl:call-template></xsl:when>
        <xsl:when test="$named and $others[1]/parent::group/@name = $named"><xsl:call-template name="loop-name"><xsl:with-param name="group" select="$others[1]/parent::group" /></xsl:call-template></xsl:when>
        <!-- (each of a class named like a number of the game's: eachWall) -->
        <xsl:when test="$class and /game/variables/variable[@name = $class]"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('each ', $class)" /></xsl:call-template></xsl:when>
        <xsl:when test="$class"><xsl:call-template name="camel"><xsl:with-param name="name" select="$class" /></xsl:call-template></xsl:when>
        <xsl:otherwise>other</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <!-- among others met by their boxes, those met by the lit pixels of a picture -->
    <xsl:variable name="pixel-others" select="$others[count($others) &gt; 1][collisions/type = 'pixel'][sprite/bitmap/@from][not(heading)][not($object/collisions/type = 'pixel')][count($object | $shaped) != count($shaped)]" />
    <xsl:variable name="body">
      <xsl:for-each select="$rules">
        <xsl:call-template name="rule-lines">
          <xsl:with-param name="who" select="$thing" />
          <xsl:with-param name="self" select="$object" />
          <xsl:with-param name="other" select="$other" />
        </xsl:call-template>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="lines" select="exsl:node-set($body)/line" />
    <xsl:variable name="all">
      <!-- a room map's list of the class, any of it -->
      <xsl:for-each select="$room-lists[$class and @class = $class]">
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="concat('if (touchingAny(', $thing, ', ', $list, '))')" />
          <xsl:with-param name="lines" select="$lines" />
          <xsl:with-param name="indent" select="'&#9;'" />
        </xsl:call-template>
      </xsl:for-each>
      <!-- a crowd, any of it in play -->
      <xsl:for-each select="$crowds[($class and @class = $class) or @name = $named]">
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="each"><xsl:call-template name="crowd-one" /></xsl:variable>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="concat('if (', $list, '.some(', $each, ' =&gt; ', $each, '.inPlay &amp;&amp; touching(', $thing, ', ', $each, ')))')" />
          <xsl:with-param name="lines" select="$lines" />
          <xsl:with-param name="indent" select="'&#9;'" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:for-each select="$grid">
        <xsl:call-template name="grid-meeting">
          <xsl:with-param name="grid" select="." />
          <xsl:with-param name="thing" select="$thing" />
          <xsl:with-param name="object" select="$object" />
          <xsl:with-param name="rules" select="$rules" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:choose>
        <xsl:when test="count($others) = 1">
          <xsl:call-template name="write-block">
            <xsl:with-param name="header">
              <xsl:text>if (</xsl:text>
              <!-- one out of play is touched by nothing -->
              <xsl:if test="count($others | $dying) = count($dying)"><xsl:value-of select="concat($other, '.inPlay &amp;&amp; ')" /></xsl:if>
              <xsl:if test="count($others | $fliers) = count($fliers)"><xsl:value-of select="concat($other, '.airTime &lt;= 0 &amp;&amp; ')" /></xsl:if>
              <!-- only while it shows that look -->
              <xsl:for-each select="$rules[@sprite][1]">
                <xsl:value-of select="concat($thing, '.look === ')" />
                <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
                <xsl:text> &amp;&amp; </xsl:text>
              </xsl:for-each>
              <xsl:call-template name="touch-test"><xsl:with-param name="object" select="$object" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="other" select="$other" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:with-param>
            <xsl:with-param name="lines" select="$lines" />
            <xsl:with-param name="indent" select="'&#9;'" />
          </xsl:call-template>
        </xsl:when>
        <xsl:when test="$others">
          <xsl:value-of select="concat('&#9;for (const ', $other, ' of ')" />
          <xsl:choose>
            <!-- shapes meeting shapes: their lines -->
            <xsl:when test="count($object | $shaped) = count($shaped) and count($others | $shaped) = count($shaped)">
              <xsl:text>[</xsl:text>
              <xsl:for-each select="$others">
                <xsl:if test="position() &gt; 1">, </xsl:if>
                <xsl:call-template name="shape-of"><xsl:with-param name="object" select="." /></xsl:call-template>
              </xsl:for-each>
              <xsl:text>]</xsl:text>
            </xsl:when>
            <xsl:otherwise><xsl:call-template name="all-things"><xsl:with-param name="things" select="$others[count(. | $pixel-others) != count($pixel-others)]" /></xsl:call-template></xsl:otherwise>
          </xsl:choose>
          <xsl:text>) {&#10;</xsl:text>
          <xsl:call-template name="write-block">
            <xsl:with-param name="header">
              <xsl:text>if (</xsl:text>
              <!-- in rooms, one out of play is touched by nothing -->
              <xsl:if test="$rooms and $others[count(. | $dying) = count($dying)]"><xsl:value-of select="concat($other, '.inPlay &amp;&amp; ')" /></xsl:if>
              <!-- nor one in the air -->
              <xsl:if test="$others[count(. | $fliers) = count($fliers)] and count($object | $shaped) != count($shaped)"><xsl:value-of select="concat('!(', $other, '.airTime &gt; 0) &amp;&amp; ')" /></xsl:if>
              <xsl:call-template name="touch-test"><xsl:with-param name="object" select="$object" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="other" select="$other" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:with-param>
            <xsl:with-param name="lines" select="$lines" />
            <xsl:with-param name="indent" select="'&#9;&#9;'" />
          </xsl:call-template>
          <xsl:text>&#9;}&#10;</xsl:text>
          <!-- and those met by their lit pixels, each by itself -->
          <xsl:for-each select="$pixel-others">
            <xsl:variable name="pixel-one"><xsl:call-template name="object-name" /></xsl:variable>
            <xsl:variable name="pixel-body">
              <xsl:for-each select="$rules">
                <xsl:call-template name="rule-lines">
                  <xsl:with-param name="who" select="$thing" />
                  <xsl:with-param name="self" select="$object" />
                  <xsl:with-param name="other" select="$pixel-one" />
                </xsl:call-template>
              </xsl:for-each>
            </xsl:variable>
            <xsl:call-template name="write-block">
              <xsl:with-param name="header">
                <xsl:text>if (</xsl:text>
                <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat($pixel-one, '.inPlay &amp;&amp; ')" /></xsl:if>
                <xsl:value-of select="concat('touchingPixels(', $pixel-one, ', ')" />
                <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = current()/sprite/bitmap/@from]" /></xsl:call-template>
                <xsl:value-of select="concat(', ', $thing, '))')" />
              </xsl:with-param>
              <xsl:with-param name="lines" select="exsl:node-set($pixel-body)/line" />
              <xsl:with-param name="indent" select="'&#9;'" />
            </xsl:call-template>
          </xsl:for-each>
        </xsl:when>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$rules[1]/@unless">
        <xsl:call-template name="wrapped">
          <xsl:with-param name="header">
            <xsl:text>if (</xsl:text>
            <xsl:call-template name="unless-test"><xsl:with-param name="object" select="$object" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="unless" select="string($rules[1]/@unless)" /></xsl:call-template>
            <xsl:text>)</xsl:text>
          </xsl:with-param>
          <xsl:with-param name="text" select="$all" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$all" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A rule's lines: its commands, behind the tests it starts with. -->
  <xsl:template name="rule-lines">
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:param name="other" />
    <xsl:param name="skip" select="/.." />
    <!-- a test of how it met, before its own; a line after its commands -->
    <xsl:param name="guard" select="''" />
    <xsl:param name="last" select="''" />
    <xsl:variable name="tests" select="*[self::any or self::condition][not(preceding-sibling::*[not(self::any or self::condition)])]" />
    <!-- a <carry> that takes nothing does nothing more: what comes after
         it waits on it -->
    <xsl:variable name="gate" select="carry[1]" />
    <xsl:variable name="commands">
      <xsl:for-each select="*[count(. | $tests) != count($tests)][count(. | $skip) != count($skip)][not($gate) or count(. | $gate/preceding-sibling::*) = count($gate/preceding-sibling::*)]">
        <line>
          <xsl:apply-templates select="." mode="touch">
            <xsl:with-param name="who" select="$who" />
            <xsl:with-param name="self" select="$self" />
            <xsl:with-param name="other" select="$other" />
          </xsl:apply-templates>
        </line>
      </xsl:for-each>
      <xsl:if test="$gate">
        <xsl:variable name="after">
          <xsl:for-each select="$gate | $gate/following-sibling::*[count(. | $skip) != count($skip)]">
            <line>
              <xsl:apply-templates select="." mode="touch">
                <xsl:with-param name="who" select="$who" />
                <xsl:with-param name="self" select="$self" />
                <xsl:with-param name="other" select="$other" />
              </xsl:apply-templates>
            </line>
          </xsl:for-each>
        </xsl:variable>
        <xsl:call-template name="block-lines">
          <xsl:with-param name="header">
            <xsl:apply-templates select="$gate" mode="gate">
              <xsl:with-param name="who" select="$who" />
              <xsl:with-param name="self" select="$self" />
              <xsl:with-param name="other" select="$other" />
            </xsl:apply-templates>
          </xsl:with-param>
          <xsl:with-param name="lines" select="exsl:node-set($after)/line" />
        </xsl:call-template>
      </xsl:if>
      <xsl:if test="$last != ''"><line><xsl:value-of select="$last" /></line></xsl:if>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$tests or $guard != ''">
        <xsl:variable name="header">
          <xsl:text>if (</xsl:text>
          <xsl:value-of select="$guard" />
          <xsl:for-each select="$tests">
            <xsl:if test="position() &gt; 1 or $guard != ''"> &amp;&amp; </xsl:if>
            <xsl:call-template name="test"><xsl:with-param name="self" select="$self" /><xsl:with-param name="joined" select="count($tests) &gt; 1" /></xsl:call-template>
          </xsl:for-each>
          <xsl:text>)</xsl:text>
        </xsl:variable>
        <xsl:call-template name="block-lines">
          <xsl:with-param name="header" select="$header" />
          <xsl:with-param name="lines" select="exsl:node-set($commands)/line" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:copy-of select="exsl:node-set($commands)/line" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A condition's (or <any>'s) test: what it looks at, compared.
       $joined: it stands beside another with &&, so an || is bracketed. -->
  <xsl:template name="test">
    <xsl:param name="condition" select="." />
    <xsl:param name="self" select="/.." />
    <xsl:param name="joined" select="false()" />
    <xsl:variable name="written">
      <xsl:choose>
        <xsl:when test="$condition/self::any">
          <xsl:for-each select="$condition/condition | $condition/any">
            <xsl:if test="position() &gt; 1"> || </xsl:if>
            <xsl:call-template name="test"><xsl:with-param name="self" select="$self" /></xsl:call-template>
          </xsl:for-each>
        </xsl:when>
        <xsl:when test="$condition/any">
          <xsl:call-template name="test"><xsl:with-param name="condition" select="$condition/any" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
        </xsl:when>
        <xsl:when test="$condition/@class and $chase-maps/group[@class = $condition/@class]">
          <!-- how much food is left in the maze -->
          <xsl:variable name="compare" select="$condition/*[self::remaining or self::atmost][1]" />
          <xsl:text>(</xsl:text>
          <xsl:call-template name="chase-count"><xsl:with-param name="class" select="$condition/@class" /></xsl:call-template>
          <xsl:choose>
            <xsl:when test="normalize-space($compare) = '0'">) === 0</xsl:when>
            <xsl:otherwise><xsl:value-of select="concat(') &lt;= ', normalize-space($compare))" /></xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:when test="($condition/remaining and ($drift-sizes[@name = $condition/@object] or $drift-sizes[@class = $condition/@class])) or ($condition/@distance and $condition/@total = 'lowest' and $drift-sizes[@class = $condition/@class])">
          <!-- a drift: none of a size, or of its class, left; the nearest so far -->
          <xsl:variable name="drift"><xsl:call-template name="drift-test"><xsl:with-param name="condition" select="$condition" /></xsl:call-template></xsl:variable>
          <xsl:choose>
            <xsl:when test="contains($drift, ' &amp;&amp; ') and $condition/parent::any"><xsl:value-of select="concat('(', $drift, ')')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="$drift" /></xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:when test="$condition/remaining">
          <!-- no more than so many of a grid's cells left -->
          <xsl:variable name="squad-lists" select="$taken-squads[@class = $condition/@class] | $condition/ancestor::scene[1]/objects/group[@class = $condition/@class][count(. | $scene-squads) = count($scene-squads)]" />
          <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$grids[@name = $condition/@object] | $grids[@class = $condition/@class] | $chain-lists[@class = $condition/@class] | $squad-lists[1] | $member-lists[@name = $condition/@object] | $crowds[@class = $condition/@class] | $swarms[@class = $condition/@class] | $dying[@name = $condition/@object]" /></xsl:call-template></xsl:variable>
          <xsl:choose>
            <!-- none of one thing: it is gone -->
            <xsl:when test="normalize-space($condition/remaining) = '0' and $fired[@name = $condition/@object]">
              <xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$fired[@name = $condition/@object]" /></xsl:call-template>
              <xsl:text>.length === 0</xsl:text>
            </xsl:when>
            <xsl:when test="normalize-space($condition/remaining) = '0' and $dying[@name = $condition/@object]">
              <xsl:value-of select="concat('!', $list, '.inPlay')" />
            </xsl:when>
            <xsl:when test="normalize-space($condition/remaining) = '0' and $squad-lists">
              <!-- none of the class: its squads in this scene, and those of it in flight -->
              <xsl:for-each select="$squad-lists">
                <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
                <xsl:call-template name="object-name" />
                <xsl:text>.length === 0</xsl:text>
              </xsl:for-each>
              <xsl:for-each select="$fired[@class = $condition/@class]">
                <xsl:text> &amp;&amp; </xsl:text>
                <xsl:call-template name="fired-list-name" />
                <xsl:text>.length === 0</xsl:text>
              </xsl:for-each>
            </xsl:when>
            <xsl:when test="normalize-space($condition/remaining) = '0'"><xsl:value-of select="concat($list, '.length === 0')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat($list, '.length &lt;= ', normalize-space($condition/remaining))" /></xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:when test="$condition/@class and $map-lists[@class = $condition/@class] and ($condition/@total = 'count' or $record-lists[@class = $condition/@class])">
          <!-- of a map's list: how many, a number of theirs added up, any of them or all -->
          <xsl:variable name="list" select="$map-lists[@class = $condition/@class]" />
          <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
          <xsl:variable name="one"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
          <xsl:variable name="number"><xsl:call-template name="camel"><xsl:with-param name="name" select="$condition/@variable" /></xsl:call-template></xsl:variable>
          <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal][1]" />
          <xsl:variable name="sign">
            <xsl:choose>
              <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
              <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
              <xsl:when test="$compare/self::above"> &gt; </xsl:when>
              <xsl:when test="$compare/self::below"> &lt; </xsl:when>
              <xsl:when test="$compare/self::equal"> === </xsl:when>
              <xsl:otherwise> !== </xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:variable name="against"><xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
          <xsl:choose>
            <xsl:when test="$condition/@total = 'count'"><xsl:value-of select="concat($named, '.length', $sign, $against)" /></xsl:when>
            <xsl:when test="$condition/@total = 'sum'">
              <xsl:value-of select="concat($named, '.reduce((sum, ', $one, ') =&gt; sum + ', $one, '.', $number, ', 0)', $sign, $against)" />
            </xsl:when>
            <xsl:otherwise>
              <xsl:choose>
                <xsl:when test="not($condition/@total) or ($condition/@total = 'highest') = boolean($compare/self::atleast or $compare/self::above)"><xsl:value-of select="concat($named, '.some((')" /></xsl:when>
                <xsl:otherwise><xsl:value-of select="concat($named, '.every((')" /></xsl:otherwise>
              </xsl:choose>
              <xsl:value-of select="concat($one, ') =&gt; ', $one, '.', $number, $sign, $against, ')')" />
            </xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:when test="$condition/@distance and ($fired[@name = $condition/@distance] or $fired[@class = $condition/@class])">
          <!-- how far a thing is from any one of what is fired, or of a class of it -->
          <xsl:variable name="piece" select="$fired[@name = $condition/@distance] | $fired[@class = $condition/@class][not($condition/@object)]" />
          <xsl:variable name="one"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
          <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below][1]" />
          <xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
          <xsl:value-of select="concat('.some((', $one, ') =&gt; distance(')" />
          <xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $condition/@object or (@name = $condition/@distance and not($condition/@object))]" /></xsl:call-template>
          <xsl:value-of select="concat(', ', $one, ')')" />
          <xsl:choose>
            <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
            <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
            <xsl:when test="$compare/self::above"> &gt; </xsl:when>
            <xsl:otherwise> &lt; </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:when>
        <xsl:when test="$condition/@total = 'count' and ($things | $squads)[@name = $condition/@object] and not($condition/@variable)">
          <!-- one thing: in play or not; a scene's own group: how many are left -->
          <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below][1]" />
          <xsl:variable name="against" select="normalize-space($compare)" />
          <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="($things | $squads)[@name = $condition/@object]" /></xsl:call-template></xsl:variable>
          <xsl:variable name="some" select="($compare/self::atleast and $against = '1') or ($compare/self::above and $against = '0')" />
          <xsl:variable name="none" select="($compare/self::atmost and $against = '0') or ($compare/self::below and $against = '1')" />
          <xsl:variable name="thing" select="$things[@name = $condition/@object]" />
          <xsl:choose>
            <xsl:when test="$thing and $some"><xsl:value-of select="concat($named, '.inPlay')" /></xsl:when>
            <xsl:when test="$thing and $none"><xsl:value-of select="concat('!', $named, '.inPlay')" /></xsl:when>
            <xsl:when test="$some"><xsl:value-of select="concat($named, '.length &gt; 0')" /></xsl:when>
            <xsl:when test="$none"><xsl:value-of select="concat($named, '.length === 0')" /></xsl:when>
            <xsl:otherwise>
              <xsl:choose>
                <xsl:when test="$thing"><xsl:value-of select="concat('(', $named, '.inPlay ? 1 : 0)')" /></xsl:when>
                <xsl:otherwise><xsl:value-of select="concat($named, '.length')" /></xsl:otherwise>
              </xsl:choose>
              <xsl:choose>
                <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
                <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
                <xsl:when test="$compare/self::above"> &gt; </xsl:when>
                <xsl:otherwise> &lt; </xsl:otherwise>
              </xsl:choose>
              <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:when test="$condition/@total = 'count' and $fired[@name = $condition/@object]">
          <!-- how many of what is fired are about -->
          <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below][1]" />
          <xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$fired[@name = $condition/@object]" /></xsl:call-template>
          <xsl:text>.length</xsl:text>
          <xsl:choose>
            <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
            <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
            <xsl:when test="$compare/self::above"> &gt; </xsl:when>
            <xsl:otherwise> &lt; </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
        </xsl:when>
        <xsl:when test="$condition/@sprite and not($condition/@variable)">
          <!-- the look a thing shows -->
          <xsl:variable name="looked" select="$everything[@name = $condition/@object]" />
          <xsl:call-template name="object-name"><xsl:with-param name="object" select="$looked" /></xsl:call-template>
          <xsl:text>.look === </xsl:text>
          <xsl:call-template name="look-name"><xsl:with-param name="object" select="$looked" /><xsl:with-param name="look" select="$condition/@sprite" /></xsl:call-template>
        </xsl:when>
        <xsl:when test="$condition/@distance">
          <!-- how far apart two things are -->
          <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below][1]" />
          <!-- of one that may be away, only while it is here -->
          <xsl:if test="$condition/parent::collision and $roomed[@name = $condition/@object]">
            <xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $condition/@object]" /></xsl:call-template>
            <xsl:text>.inPlay &amp;&amp; </xsl:text>
          </xsl:if>
          <xsl:text>distance(</xsl:text>
          <xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $condition/@object]" /></xsl:call-template>
          <xsl:text>, </xsl:text>
          <xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $condition/@distance]" /></xsl:call-template>
          <xsl:text>)</xsl:text>
          <xsl:choose>
            <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
            <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
            <xsl:when test="$compare/self::above"> &gt; </xsl:when>
            <xsl:otherwise> &lt; </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
        </xsl:when>
        <xsl:when test="$condition/@total">
          <!-- of a grid's cells: how many, or any of them -->
          <xsl:variable name="grid" select="$grids[@class = $condition/@class]" />
          <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$grid" /></xsl:call-template></xsl:variable>
          <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below][1]" />
          <xsl:variable name="sign">
            <xsl:choose>
              <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
              <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
              <xsl:when test="$compare/self::above"> &gt; </xsl:when>
              <xsl:otherwise> &lt; </xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:variable name="against"><xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
          <xsl:choose>
            <xsl:when test="$condition/@total = 'count'">
              <xsl:value-of select="concat($list, '.length', $sign, $against)" />
            </xsl:when>
            <xsl:otherwise>
              <!-- the highest at least so much: some; at most: every; the lowest the other way about -->
              <xsl:variable name="any" select="($condition/@total = 'highest') = boolean($compare/self::atleast or $compare/self::above)" />
              <xsl:variable name="cell"><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
              <xsl:choose>
                <xsl:when test="$any"><xsl:value-of select="concat($list, '.some((')" /></xsl:when>
                <xsl:otherwise><xsl:value-of select="concat($list, '.every((')" /></xsl:otherwise>
              </xsl:choose>
              <xsl:value-of select="concat($cell, ') =&gt; ', $cell, '.position.', $condition/@variable, $sign, $against, ')')" />
            </xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal][1]" />
          <xsl:variable name="sign">
            <xsl:choose>
              <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
              <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
              <xsl:when test="$compare/self::above"> &gt; </xsl:when>
              <xsl:when test="$compare/self::below"> &lt; </xsl:when>
              <xsl:when test="$compare/self::equal"> === </xsl:when>
              <xsl:otherwise> !== </xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:variable name="against">
            <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
          </xsl:variable>
          <xsl:variable name="looked" select="$things[$condition/@class and (@class | parent::group/@class) = $condition/@class]
              | $everything[@name = $condition/@object] | $self[not($condition/@object or $condition/@class)][count(. | $map-lists) != count($map-lists)][count(. | $grids) != count($grids)]" />
          <xsl:if test="$self[count(. | $grids) = count($grids)] and not($condition/@object or $condition/@class)">
            <!-- a number of a grid's cell, in the loop over them: rock.worth -->
            <xsl:call-template name="loop-name"><xsl:with-param name="group" select="$self" /></xsl:call-template>
            <xsl:text>.</xsl:text>
            <xsl:call-template name="camel"><xsl:with-param name="name" select="$condition/@variable" /></xsl:call-template>
            <xsl:value-of select="concat($sign, $against)" />
          </xsl:if>
          <xsl:if test="$self[count(. | $map-lists) = count($map-lists)] and not($condition/@object or $condition/@class)">
            <!-- one of a map's list, in a function of its own: crate.home -->
            <xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$self" /></xsl:call-template>
            <xsl:text>.</xsl:text>
            <xsl:call-template name="camel"><xsl:with-param name="name" select="$condition/@variable" /></xsl:call-template>
            <xsl:value-of select="concat($sign, $against)" />
          </xsl:if>
          <xsl:for-each select="$looked">
            <xsl:if test="position() &gt; 1"> || </xsl:if>
            <xsl:call-template name="name-or-number">
              <xsl:with-param name="text" select="concat(@name, '.', $condition/@variable)" />
              <xsl:with-param name="self" select="." />
            </xsl:call-template>
            <xsl:value-of select="concat($sign, $against)" />
          </xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$joined and contains($written, ' || ')"><xsl:value-of select="concat('(', $written, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$written" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- computerHolds(): every one of its conditions that holds holds its
       buttons. -->
  <xsl:template name="computer-function">
    <xsl:value-of select="concat('&#10;// The computer in seat ', $computer/@seat, ': the keys it holds.&#10;function computerHolds() {&#10;&#9;const holds = { ')" />
    <xsl:for-each select="$played/inputs/seat[@number = $computer/@seat]/input[trigger]">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="seat-key" />
      <xsl:text>: false</xsl:text>
    </xsl:for-each>
    <xsl:text> };&#10;</xsl:text>
    <xsl:variable name="body">
      <xsl:for-each select="$computer/condition">
        <xsl:call-template name="computer-condition" />
      </xsl:for-each>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;return holds;&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- One of the computer's conditions: its test, then the buttons it
       holds or the conditions inside it; one holding a single condition
       and nothing else is one test with it. -->
  <xsl:template name="computer-condition">
    <xsl:param name="before" select="''" />
    <xsl:variable name="test">
      <xsl:call-template name="test"><xsl:with-param name="joined" select="$before != '' or (count(condition) = 1 and not(hold))" /></xsl:call-template>
    </xsl:variable>
    <xsl:variable name="tests">
      <xsl:if test="$before != ''"><xsl:value-of select="concat($before, ' &amp;&amp; ')" /></xsl:if>
      <xsl:value-of select="$test" />
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="count(condition) = 1 and not(hold)">
        <xsl:for-each select="condition">
          <xsl:call-template name="computer-condition"><xsl:with-param name="before" select="$tests" /></xsl:call-template>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="body">
          <xsl:for-each select="hold">
            <line><xsl:apply-templates select="." mode="do" /></line>
          </xsl:for-each>
          <xsl:for-each select="condition">
            <xsl:call-template name="computer-condition" />
          </xsl:for-each>
        </xsl:variable>
        <xsl:call-template name="block-lines">
          <xsl:with-param name="header" select="concat('if (', $tests, ')')" />
          <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A block as lines: `header { line }` when it is one plain line, else
       the header and the lines one deeper, closed. -->
  <xsl:template name="block-lines">
    <xsl:param name="header" />
    <xsl:param name="lines" />
    <xsl:choose>
      <xsl:when test="count($lines) = 1 and not($lines/@depth) and not(contains($lines, '&#10;'))">
        <line><xsl:value-of select="concat($header, ' { ', $lines, ' }')" /></line>
      </xsl:when>
      <xsl:otherwise>
        <line><xsl:value-of select="concat($header, ' {')" /></line>
        <xsl:for-each select="$lines">
          <line depth="{1 + number(concat('0', @depth))}"><xsl:value-of select="." /></line>
        </xsl:for-each>
        <line>}</line>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The lines written out, each at its depth. -->
  <xsl:template name="print-lines">
    <xsl:param name="lines" />
    <xsl:param name="indent" />
    <xsl:for-each select="$lines[string(.) != '']">
      <xsl:call-template name="print-line">
        <xsl:with-param name="text" select="string(.)" />
        <xsl:with-param name="indent">
          <xsl:value-of select="$indent" />
          <xsl:if test="@depth">
            <xsl:value-of select="substring('&#9;&#9;&#9;&#9;&#9;&#9;&#9;&#9;&#9;&#9;', 1, @depth)" />
          </xsl:if>
        </xsl:with-param>
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- A line, or a line of several (a verb that writes two statements), each at the indent. -->
  <xsl:template name="print-line">
    <xsl:param name="text" />
    <xsl:param name="indent" />
    <xsl:choose>
      <xsl:when test="contains($text, '&#10;')">
        <xsl:value-of select="concat($indent, substring-before($text, '&#10;'), '&#10;')" />
        <xsl:call-template name="print-line">
          <xsl:with-param name="text" select="substring-after($text, '&#10;')" />
          <xsl:with-param name="indent" select="$indent" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($indent, $text, '&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A block written out. -->
  <xsl:template name="write-block">
    <xsl:param name="header" />
    <xsl:param name="lines" />
    <xsl:param name="indent" />
    <xsl:variable name="block">
      <xsl:call-template name="block-lines">
        <xsl:with-param name="header" select="$header" />
        <xsl:with-param name="lines" select="$lines" />
      </xsl:call-template>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($block)/line" />
      <xsl:with-param name="indent" select="$indent" />
    </xsl:call-template>
  </xsl:template>

  <!-- The page's part: the canvas, the keys and pads in, a frame each time
       the browser draws, and the picture. -->
  <xsl:template name="page-script">
    <xsl:text>
// The page: the canvas as large as the browser's window holds, the game's
// proportions kept, with a canvas pixel for each of the screen's.
const canvas = document.getElementById("game");
const context = canvas.getContext("2d");

function fit() {
	const scale = Math.min(innerWidth / windowWidth, innerHeight / windowHeight);
	canvas.style.width = Math.floor(windowWidth * scale) + "px";
	canvas.style.height = Math.floor(windowHeight * scale) + "px";
	canvas.width = Math.max(1, Math.round(windowWidth * scale * devicePixelRatio));
	canvas.height = Math.max(1, Math.round(windowHeight * scale * devicePixelRatio));
}
addEventListener("resize", fit);
fit();

// Keys in, a key held down saying so once. Away from the page nothing stays
// held.
const held = new Set();
addEventListener("keydown", (event) =&gt; {
	if (!gameKeys.has(event.code)) { return; }
	event.preventDefault();
	if (!event.repeat) { held.add(event.code); key(event.code, true); }
});
addEventListener("keyup", (event) =&gt; {
	if (!gameKeys.has(event.code)) { return; }
	event.preventDefault();
	held.delete(event.code);
	key(event.code, false);
});
addEventListener("blur", () =&gt; {
	for (const code of held) { key(code, false); }
	held.clear();
});
</xsl:text>
    <xsl:if test="$fullscreen-keys">
      <xsl:text>
// The page fills the screen, or goes back to a window.
const fullscreenKeys = new Set([</xsl:text>
      <xsl:for-each select="$fullscreen-keys">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="key-code"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>]);
addEventListener("keydown", (event) =&gt; {
	if (!fullscreenKeys.has(event.code) || event.repeat) { return; }
	event.preventDefault();
	if (document.fullscreenElement) { document.exitFullscreen(); }
	else { document.documentElement.requestFullscreen(); }
});
</xsl:text>
    </xsl:if>
    <xsl:if test="$pointing">
      <xsl:text>
// The mouse over the canvas, as the game's x and y.
canvas.addEventListener("mousemove", (event) =&gt; {
	const area = canvas.getBoundingClientRect();
	mouse({ x: (event.clientX - area.left) * windowWidth / area.width, y: (event.clientY - area.top) * windowHeight / area.height });
});
</xsl:text>
    </xsl:if>
    <xsl:if test="$uses-clicks">
      <xsl:text>
// The mouse's buttons on the canvas; a right click is the game's, not the page's menu.
const mouseButtons = ["left", "middle", "right"];
canvas.addEventListener("mousedown", (event) =&gt; { click(mouseButtons[event.button], true); });
canvas.addEventListener("mouseup", (event) =&gt; { click(mouseButtons[event.button], false); });
canvas.addEventListener("contextmenu", (event) =&gt; { event.preventDefault(); });
</xsl:text>
    </xsl:if>
    <xsl:if test="$mouse-input[@axis = 'mouse.x']">
      <xsl:text>
// The mouse across the canvas, as the game's x.
canvas.addEventListener("mousemove", (event) =&gt; {
	const area = canvas.getBoundingClientRect();
	mouse((event.clientX - area.left) * windowWidth / area.width);
});
</xsl:text>
    </xsl:if>
    <xsl:if test="$uses-pads">
      <xsl:text>
// The pads' buttons by the browser's standard layout, an Xbox pad's, and
// their directions by the d-pad or the left stick past halfway; a button is
// pressed or let go when it is not as it was.
const padButtons = { a: 0, b: 1, x: 2, y: 3, lb: 4, rb: 5, back: 8, start: 9, up: 12, down: 13, left: 14, right: 15 };
const padsWere = [{}, {}];
</xsl:text>
      <xsl:if test="$stick-input"><xsl:text>let stickWas = 0;&#10;</xsl:text></xsl:if>
      <xsl:text>function readPads() {
	const pads = navigator.getGamepads ? navigator.getGamepads() : [];
	for (let number = 0; number &lt; 2; ++number) {
		const found = pads[number];
		const now = {};
		for (const [button, index] of Object.entries(padButtons)) { now[button] = !!found?.buttons[index]?.pressed; }
		if (found) {
			now.up ||= found.axes[1] &lt; -0.5;
			now.down ||= found.axes[1] &gt; 0.5;
			now.left ||= found.axes[0] &lt; -0.5;
			now.right ||= found.axes[0] &gt; 0.5;
		}
		for (const button in now) {
			if (now[button] !== !!padsWere[number][button]) { pad(number + 1, button, now[button]); }
		}
		padsWere[number] = now;
	}
</xsl:text>
      <xsl:if test="$stick-input">
        <xsl:text>	// pad 1's stick across, -1 to 1, is the mouse across the window when it moves
	const stick = pads[0]?.axes[0] ?? 0;
	if (stick !== stickWas) { mouse((stick + 1) / 2 * windowWidth); }
	stickWas = stick;
</xsl:text>
      </xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
    <xsl:if test="$texts">
      <xsl:text>
// The words' styles: how big, what colour.
</xsl:text>
      <xsl:for-each select="$styles">
        <xsl:text>const </xsl:text>
        <xsl:call-template name="style-name"><xsl:with-param name="style" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat(' = { size: ', normalize-space(size), ', color: ')" />
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(color)" /></xsl:call-template>
        <xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>
// How big words are drawn: the box their letters cover.
function measure(words, style) {
	context.font = style.size + "px sans-serif";
	const letters = context.measureText(words);
	return {
		x: letters.actualBoundingBoxLeft + letters.actualBoundingBoxRight,
		y: letters.actualBoundingBoxAscent + letters.actualBoundingBoxDescent,
	};
}

// Words with their letters' top left at x, y.
function text(words, style, x, y) {
	context.font = style.size + "px sans-serif";
	const letters = context.measureText(words);
	context.fillStyle = style.color;
	context.fillText(words, x + letters.actualBoundingBoxLeft, y + letters.actualBoundingBoxAscent);
}
</xsl:text>
    </xsl:if>
    <xsl:for-each select="$grids[count(group) &gt; 1][group/sprite/rectangle/color]">
      <xsl:variable name="word"><xsl:call-template name="cell-word" /></xsl:variable>
      <xsl:value-of select="concat('&#10;// a', substring('n', 1, number(contains('aeiou', substring($word, 1, 1)))), ' ', $word)" />
      <xsl:text>'s colour by its look&#10;</xsl:text>
      <xsl:value-of select="concat('const ', $word, 'Colors = { ')" />
      <xsl:for-each select="group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>: </xsl:text>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space((sprite/rectangle/color | ../sprite/rectangle/color)[1])" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>
function box(x, y, width, height, color = "white") {
	context.fillStyle = color;
	context.fillRect(x, y, width, height);
}
</xsl:text>
    <xsl:call-template name="map-draw-helpers" />
    <xsl:call-template name="table-draw-helpers" />
    <xsl:call-template name="track-drawings" />
    <xsl:if test="$painted">
      <xsl:if test="$colored-pictures">
        <xsl:text>
// The pictures' colours: a letter's own, or the rest's.
</xsl:text>
        <xsl:call-template name="palettes" />
      </xsl:if>
      <xsl:call-template name="pose-palettes" />
      <xsl:call-template name="crowd-palettes" />
      <xsl:call-template name="school-palettes" />
      <xsl:call-template name="chase-palettes" />
      <xsl:call-template name="restyle-palettes" />
      <xsl:if test="$crawlers"><xsl:call-template name="crawl-pictures" /></xsl:if>
      <xsl:call-template name="runner-pictures" />
      <xsl:call-template name="dice-pictures" />
      <xsl:for-each select="$looked-grids">
        <xsl:call-template name="grid-drawings" />
      </xsl:for-each>
      <xsl:for-each select="$squads[generate-id() = $squad-types[not(. = preceding-sibling::s)]/@id][count(. | $drawn-squads) = count($drawn-squads)]">
        <xsl:call-template name="squad-drawings" />
      </xsl:for-each>
      <xsl:text>
// The lit pixels of a picture's rows over the box at x, y, width by height,
// each its letter's colour.
function pixels(rows, x, y, width, height, colors = { rest: "white", letters: {} }) {
	const pixelSize = { x: width / rows[0].length, y: height / rows.length };
	for (let row = 0; row &lt; rows.length; ++row) {
		for (let column = 0; column &lt; rows[row].length; ++column) {
			const letter = rows[row][column];
			if (letter !== ".") { box(x + column * pixelSize.x, y + row * pixelSize.y, pixelSize.x, pixelSize.y, colors.letters[letter] ?? colors.rest); }
		}
	}
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$mirrorers">
      <xsl:text>
// A picture's rows the other way round when `mirror`, as they are when not.
function mirroredIf(mirror, rows) {
	return mirror ? rows.map((row) =&gt; [...row].reverse().join("")) : rows;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$pictures and not($painted)">
      <xsl:text>
// The lit pixels of a picture's rows over the box at x, y, width by height.
function pixels(rows, x, y, width, height, color = "white") {
	const pixelSize = { x: width / rows[0].length, y: height / rows.length };
	for (let row = 0; row &lt; rows.length; ++row) {
		for (let column = 0; column &lt; rows[row].length; ++column) {
			if (rows[row][column] !== ".") { box(x + column * pixelSize.x, y + row * pixelSize.y, pixelSize.x, pixelSize.y, color); }
		}
	}
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$texts/sprite/text/choose">
      <xsl:text>
// One of the words by a number: the first for 0 or less, the last for as
// many as there are or more.
function wordOf(words, which) {
	return words[Math.min(Math.max(Math.floor(which), 0), words.length - 1)];
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$courses or $line-pictures or $shaped or $scattered or $states/objects/object/sprite/tether[thickness]">
      <xsl:text>
// A line from one place to another, `thickness` wide.
function thickLine(from, to, thickness, color = "white") {
	context.strokeStyle = color;
	context.lineWidth = thickness;
	context.beginPath();
	context.moveTo(from.x, from.y);
	context.lineTo(to.x, to.y);
	context.stroke();
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$states/objects/object/sprite/tether[not(thickness)]">
      <xsl:text>
// A line from x, y to toX, toY, a pixel wide.
function line(x, y, toX, toY, color = "white") {
	context.strokeStyle = color;
	context.lineWidth = 1;
	context.beginPath();
	context.moveTo(x, y);
	context.lineTo(toX, toY);
	context.stroke();
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$turners[count(. | $shaped) != count($shaped)] or $turning-squads or $chase-heroes/heading">
      <xsl:text>
// The same about the middle x, y, turned degrees clockwise.
function turned(rows, x, y, width, height, degrees, colors) {
	context.save();
	context.translate(x, y);
	context.rotate(degrees * Math.PI / 180);
	pixels(rows, -width / 2, -height / 2, width, height, colors);
	context.restore();
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$screens">
      <xsl:call-template name="draw-functions" />
    </xsl:if>
    <xsl:text>
// A frame each time the browser draws: the time since the last one, at most
// a quarter of a second, then the picture.
let last = performance.now();
function playFrame(now) {
</xsl:text>
    <xsl:if test="$uses-pads"><xsl:text>&#9;readPads();&#10;</xsl:text></xsl:if>
    <xsl:text>	frame(Math.min(Math.max(now - last, 0) / 1000, 0.25));
	last = now;
</xsl:text>
    <xsl:if test="$music"><xsl:text>&#9;keepMusic();&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$looped | $rule-looped">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('keep ', @name)" /></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>
	context.setTransform(canvas.width / windowWidth, 0, 0, canvas.height / windowHeight, 0, 0);
	context.fillStyle = </xsl:text>
    <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(/game/window/background)" /><xsl:with-param name="none" select="'&quot;black&quot;'" /></xsl:call-template>
    <xsl:text>;
	context.fillRect(0, 0, windowWidth, windowHeight);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$screens"><xsl:text>&#9;draw();&#10;</xsl:text></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="drawn">
          <xsl:for-each select="$states[1]/objects/*"><xsl:call-template name="draw-lines" /></xsl:for-each>
        </xsl:variable>
        <xsl:call-template name="print-lines">
          <xsl:with-param name="lines" select="exsl:node-set($drawn)/line" />
          <xsl:with-param name="indent" select="'&#9;'" />
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>	requestAnimationFrame(playFrame);
}
</xsl:text>
    <xsl:if test="$kept">
      <xsl:text>readKept();
addEventListener("pagehide", keep);
</xsl:text>
    </xsl:if>
    <xsl:text>requestAnimationFrame(playFrame);
</xsl:text>
  </xsl:template>

  <!-- status.flags, or Math.trunc(arrow.power) for a number a key held adds
       to by the time it is held: a shown number, as the whole one it holds. -->
  <xsl:template name="shown-number">
    <xsl:param name="number" />
    <xsl:variable name="value"><xsl:call-template name="value"><xsl:with-param name="node" select="$number" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="//action[@name = //input[@on = 'hold']/trigger/@action]/inc[@variable = normalize-space($number)]"><xsl:value-of select="concat('Math.trunc(', $value, ')')" /></xsl:when>
      <!-- a thing's own number changed by the time a key is held, or a copy of one -->
      <xsl:when test="//object[@name = substring-before(normalize-space($number), '.')]/actions/action[@name = //input[@on = 'hold']/trigger/@action]/*[self::inc or self::dec]/@variable = substring-after(normalize-space($number), '.')
          or //object[@name = substring-before(normalize-space($number), '.')]/actions/action/set[@variable = substring-after(normalize-space($number), '.')][count(*) = 1]/self[../../../action[@name = //input[@on = 'hold']/trigger/@action]/*[self::inc or self::dec]/@variable = normalize-space(.)]"><xsl:value-of select="concat('Math.trunc(', $value, ')')" /></xsl:when>
      <!-- burned away a little each frame -->
      <xsl:when test="//action/thrust[@burn][concat(ancestor::object[1]/@name, '.', @burn) = normalize-space($number)]"><xsl:value-of select="concat('Math.trunc(', $value, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$value" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A colour as the page says it. -->
  <xsl:template name="color">
    <xsl:param name="color" />
    <xsl:param name="none" select="'&quot;white&quot;'" />
    <xsl:variable name="table" select="'|green 0, 255, 0|grey 128, 128, 128|darkgrey 64, 64, 64|lightgrey 192, 192, 192|brown 139, 69, 19|orange 255, 165, 0|purple 128, 0, 128|darkblue 0, 0, 139|darkgreen 0, 100, 0|forestgreen 34, 139, 34|gold 230, 180, 30|peach 255, 214, 170|'" />
    <xsl:choose>
      <xsl:when test="$color = ''"><xsl:value-of select="$none" /></xsl:when>
      <xsl:when test="contains($table, concat('|', $color, ' '))">
        <xsl:value-of select="concat('&quot;rgb(', substring-before(substring-after($table, concat('|', $color, ' ')), '|'), ')&quot;')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&quot;', $color, '&quot;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- const impColors = { rest: "yellow", letters: { r: "red" } }: each
       picture's palette, or its style's, once. -->
  <!-- const trafficDrawings = { lane1: ... }: a grid's picture and colours
       by look, each kind's colour in place of its picture's own. -->
  <xsl:template name="grid-drawings">
    <xsl:variable name="grid" select="." />
    <xsl:text>&#10;// a</xsl:text>
    <xsl:if test="contains('aeiou', substring(@class, 1, 1))">n</xsl:if>
    <xsl:value-of select="concat(' ', (@class | @name[not(../@class)]), &quot;'s picture and colours by its look&#10;const &quot;)" />
    <xsl:call-template name="grid-drawings-name" />
    <xsl:text> = {&#10;</xsl:text>
    <xsl:variable name="named"><xsl:call-template name="grid-looks" /></xsl:variable>
    <xsl:for-each select="exsl:node-set($named)/look">
      <xsl:variable name="look" select="." />
      <!-- a kind's, or the grid's own when its kinds have none -->
      <xsl:for-each select="$grid/group[generate-id() = $look/@kind] | $grid[$look/@kind = '']">
        <xsl:variable name="sprite" select="sprite[generate-id() = $look/@sprite] | self::*[not(sprite)]/../sprite[1]" />
        <xsl:variable name="picture"><xsl:call-template name="kind-picture"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:variable>
        <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = $picture]" />
        <xsl:variable name="colors"><xsl:call-template name="kind-colors"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:variable>
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$grid" /><xsl:with-param name="look" select="$look/@name" /></xsl:call-template>
        <xsl:text>: { rows: </xsl:text>
        <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
        <xsl:text>, colors: { rest: </xsl:text>
        <xsl:call-template name="color"><xsl:with-param name="color" select="string(exsl:node-set($colors)/rest)" /></xsl:call-template>
        <xsl:text>, letters: {</xsl:text>
        <xsl:for-each select="exsl:node-set($colors)/letter">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:call-template name="letter-key" />
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(.)" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text> } } },&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:text>};&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="grid-drawings-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat((@class | @name[not(../@class)]), ' drawings')" /></xsl:call-template>
  </xsl:template>

  <xsl:template name="palettes">
    <xsl:for-each select="$colored-pictures">
      <xsl:variable name="named"><xsl:call-template name="palette-name" /></xsl:variable>
      <xsl:variable name="earlier">
        <xsl:for-each select="preceding-sibling::bitmap[count(. | $colored-pictures) = count($colored-pictures)]">
          <xsl:variable name="each"><xsl:call-template name="palette-name" /></xsl:variable>
          <xsl:if test="$each = $named">x</xsl:if>
        </xsl:for-each>
      </xsl:variable>
      <xsl:if test="$earlier = ''">
        <xsl:variable name="style" select="/game/styles/style[@name = current()/@style]" />
        <xsl:variable name="colors" select="color | $style/color[not(@char = current()/color/@char)]" />
        <xsl:value-of select="concat('const ', $named, ' = { rest: ')" />
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space((color[not(@char)] | $style/color[not(@char)])[1])" /></xsl:call-template>
        <xsl:text>, letters: {</xsl:text>
        <xsl:for-each select="$colors[@char]">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:call-template name="letter-key" />
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(.)" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text> } };&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- What a screen draws: for the one played, what its scene takes; its
       objects, the shared ones it shows; then what is in flight. -->
  <xsl:template name="state-draw-lines">
    <xsl:variable name="state" select="." />
    <xsl:variable name="played-here" select="count(. | $played) = 1" />
    <!-- a sky behind everything -->
    <xsl:for-each select="$skies[@name = $state/shows/show/@object]"><xsl:call-template name="draw-lines" /></xsl:for-each>
    <xsl:if test="$played-here">
      <xsl:for-each select="$taken | $taken-grids | $squads | $scene-maps | $scene-things | $scene-lists | $swarms | $scene-only"><xsl:call-template name="draw-lines" /></xsl:for-each>
      <xsl:if test="$crawlers"><xsl:call-template name="crawl-draw-lines" /></xsl:if>
    </xsl:if>
    <xsl:for-each select="objects/*"><xsl:call-template name="draw-lines" /></xsl:for-each>
    <xsl:for-each select="($shared | $ranked)[@name = $state/shows/show/@object]"><xsl:call-template name="draw-lines" /></xsl:for-each>
    <xsl:if test="$played-here">
      <xsl:for-each select="$fired | $scattered | $drift-sizes[parent::objects/parent::game]"><xsl:call-template name="draw-lines" /></xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- drawTitle(), drawPlaying() ...: each screen's objects, then those it
       shows; draw(): the screen on top, over those it shows still. -->
  <xsl:template name="draw-functions">
    <xsl:for-each select="$states">
      <xsl:variable name="state" select="." />
      <xsl:variable name="drawn"><xsl:call-template name="state-draw-lines" /></xsl:variable>
      <xsl:if test="exsl:node-set($drawn)/line">
        <xsl:text>&#10;function draw</xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>() {&#10;</xsl:text>
        <xsl:call-template name="print-lines">
          <xsl:with-param name="lines" select="exsl:node-set($drawn)/line" />
          <xsl:with-param name="indent" select="'&#9;'" />
        </xsl:call-template>
        <xsl:text>}&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:text>
// The screen on top, over those it shows still beneath it.
function draw() {
	switch (screen()) {
</xsl:text>
    <xsl:for-each select="$states">
      <xsl:text>&#9;case </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="@name" /></xsl:call-template>
      <xsl:text>:</xsl:text>
      <xsl:for-each select="$states[@name = current()/shows/show/@state] | .">
        <xsl:variable name="state" select="." />
        <xsl:if test="objects/* or $shared[@name = $state/shows/show/@object] or (count(. | $played) = 1 and ($taken or $fired))">
          <xsl:text> draw</xsl:text>
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>();</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:text> break;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>	}
}
</xsl:text>
  </xsl:template>

  <!-- Words run together, each with a capital: comet run CometRun. -->
  <xsl:template name="type-word">
    <xsl:param name="name" />
    <xsl:variable name="camel">
      <xsl:call-template name="camel">
        <xsl:with-param name="name" select="$name" />
      </xsl:call-template>
    </xsl:variable>
    <xsl:value-of select="concat(translate(substring($camel, 1, 1), $lower, $upper), substring($camel, 2))" />
  </xsl:template>

  <!-- The lines that draw one object, group or member. -->
  <xsl:template name="draw-lines">
    <xsl:param name="in-play" select="false()" />
    <xsl:variable name="object" select="." />
    <xsl:variable name="sprite" select="(sprite | parent::group/sprite)[1]" />
    <xsl:variable name="color">
      <xsl:if test="$sprite/rectangle/color">
        <xsl:text>, </xsl:text>
        <!-- in a room that gives it a colour of its own, that -->
        <xsl:for-each select="room/color[not(. = preceding::color[parent::room/parent::object = $object])]">
          <xsl:variable name="hue" select="normalize-space(.)" />
          <xsl:variable name="where" select="$object/room[normalize-space(color) = $hue]" />
          <xsl:if test="count($where) &gt; 1">(</xsl:if>
          <xsl:for-each select="$where">
            <xsl:if test="position() &gt; 1"> || </xsl:if>
            <xsl:text>room === </xsl:text>
            <xsl:call-template name="room-name"><xsl:with-param name="room" select="@name" /></xsl:call-template>
          </xsl:for-each>
          <xsl:if test="count($where) &gt; 1">)</xsl:if>
          <xsl:text> ? </xsl:text>
          <xsl:call-template name="color"><xsl:with-param name="color" select="$hue" /></xsl:call-template>
          <xsl:text> : </xsl:text>
        </xsl:for-each>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($sprite/rectangle/color)" /></xsl:call-template>
      </xsl:if>
    </xsl:variable>
    <xsl:choose>
      <!-- never drawn, or with no look -->
      <xsl:when test="hidden or (self::object and not(sprite) and count(. | $things) = count($things))" />
      <xsl:when test="sprite/tether[@to = $things/@name]">
        <!-- a line between two things' middles -->
        <xsl:variable name="tether" select="sprite/tether" />
        <xsl:variable name="from"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $tether/@from]" /></xsl:call-template></xsl:variable>
        <xsl:variable name="to"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $tether/@to]" /></xsl:call-template></xsl:variable>
        <line>
          <xsl:choose>
            <xsl:when test="$tether/thickness"><xsl:text>thickLine({ x: </xsl:text></xsl:when>
            <xsl:otherwise><xsl:text>line(</xsl:text></xsl:otherwise>
          </xsl:choose>
          <xsl:value-of select="concat($from, '.position.x + ', $from, '.size.x / 2')" />
          <xsl:if test="$tether/thickness">, y: </xsl:if>
          <xsl:if test="not($tether/thickness)">, </xsl:if>
          <xsl:value-of select="concat($from, '.position.y + ', $from, '.size.y / 2')" />
          <xsl:if test="$tether/thickness"> }, { x: </xsl:if>
          <xsl:if test="not($tether/thickness)">, </xsl:if>
          <xsl:value-of select="concat($to, '.position.x + ', $to, '.size.x / 2')" />
          <xsl:if test="$tether/thickness">, y: </xsl:if>
          <xsl:if test="not($tether/thickness)">, </xsl:if>
          <xsl:value-of select="concat($to, '.position.y + ', $to, '.size.y / 2')" />
          <xsl:if test="$tether/thickness"><xsl:value-of select="concat(' }, ', normalize-space($tether/thickness))" /></xsl:if>
          <xsl:if test="$tether/color">
            <xsl:text>, </xsl:text>
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($tether/color)" /></xsl:call-template>
          </xsl:if>
          <xsl:text>);</xsl:text>
        </line>
      </xsl:when>
      <xsl:when test="sprite/tether">
        <!-- a line to one of what is fired, while it is in flight -->
        <xsl:variable name="tether" select="sprite/tether" />
        <xsl:variable name="from"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $tether/@from]" /></xsl:call-template></xsl:variable>
        <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$fired[@name = substring-before($tether/@to, '.')]" /></xsl:call-template></xsl:variable>
        <xsl:variable name="number" select="number(substring-after($tether/@to, '.'))" />
        <xsl:variable name="one" select="concat($list, '[', $number - 1, ']')" />
        <line>
          <xsl:value-of select="concat('if (', $list, '.length &gt;= ', $number, ') { line(', $from, '.position.x + ', $from, '.size.x / 2, ', $from, '.position.y + ', $from, '.size.y / 2, ', $one, '.position.x + ', $one, '.size.x / 2, ', $one, '.position.y + ', $one, '.size.y / 2')" />
          <xsl:if test="$tether/color">
            <xsl:text>, </xsl:text>
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($tether/color)" /></xsl:call-template>
          </xsl:if>
          <xsl:text>); }</xsl:text>
        </line>
      </xsl:when>
      <xsl:when test="count(. | $runners) = count($runners)"><xsl:call-template name="runner-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $dying) = count($dying) and not($in-play)">
        <!-- only while it is in play -->
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="lines"><xsl:call-template name="draw-lines"><xsl:with-param name="in-play" select="true()" /></xsl:call-template></xsl:variable>
        <!-- and, dark, while it is lit or once it has been -->
        <xsl:variable name="dark"><xsl:call-template name="dark-test"><xsl:with-param name="named" select="$thing" /></xsl:call-template></xsl:variable>
        <xsl:call-template name="block-lines">
          <xsl:with-param name="header" select="concat('if (', $thing, '.inPlay', substring(' &amp;&amp; ', 1, 4 * number($dark != '')), $dark, ')')" />
          <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
        </xsl:call-template>
      </xsl:when>
      <xsl:when test="count(. | $marching) = count($marching)">
        <xsl:call-template name="march-draw-lines" />
      </xsl:when>
      <xsl:when test="count(. | $grounds) = count($grounds)"><xsl:call-template name="ground-draw-line" /></xsl:when>
      <xsl:when test="count(. | $courses) = count($courses)"><xsl:call-template name="course-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $scene-lists) = count($scene-lists)">
        <!-- the scene's own of a piece, each a disc or a box -->
        <xsl:variable name="list"><xsl:call-template name="scene-list-name" /></xsl:variable>
        <xsl:variable name="one"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
        <xsl:variable name="its-color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/*/color)" /></xsl:call-template></xsl:variable>
        <line>
          <xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') { ')" />
          <xsl:choose>
            <xsl:when test="sprite/circle"><xsl:value-of select="concat('disc(', $one, ', ', $its-color, ');')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('box(', $one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y, ', $its-color, ');')" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text> }</xsl:text>
        </line>
      </xsl:when>
      <xsl:when test="count(. | $squads) = count($squads)">
        <xsl:call-template name="squad-draw-lines" />
      </xsl:when>
      <xsl:when test="count(. | $ground-maps) = count($ground-maps) and group/velocity">
        <!-- walls that move: each where it is now -->
        <xsl:for-each select="group">
          <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
          <line>
            <xsl:value-of select="concat('for (const ', @class, ' of ', $list, ') { box(', @class, '.position.x, ', @class, '.position.y, ', @class, '.size.x, ', @class, '.size.y, ')" />
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template>
            <xsl:text>); }</xsl:text>
          </line>
        </xsl:for-each>
      </xsl:when>
      <xsl:when test="count(. | $ground-maps) = count($ground-maps)">
        <line>
          <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('draw ', @name)" /></xsl:call-template>
          <xsl:text>();</xsl:text>
        </line>
      </xsl:when>
      <xsl:when test="count(. | $room-maps) = count($room-maps)">
        <xsl:call-template name="room-map-draw-lines" />
      </xsl:when>
      <xsl:when test="count(. | $swarms) = count($swarms)"><xsl:call-template name="swarm-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $schools) = count($schools)"><xsl:call-template name="school-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $chase-maps) = count($chase-maps)"><xsl:call-template name="chase-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $ranked) = count($ranked)"><xsl:call-template name="ranked-draw-lines" /></xsl:when>
      <xsl:when test="self::map">
        <xsl:choose>
          <xsl:when test="count(. | $stacks) = count($stacks)"><xsl:call-template name="stack-draw-lines" /></xsl:when>
          <xsl:when test="count(. | $skies) = count($skies)"><xsl:call-template name="sky-draw-lines" /></xsl:when>
          <xsl:otherwise><xsl:call-template name="map-draw-lines" /></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="count(. | $crowds) = count($crowds)">
        <xsl:call-template name="crowd-draw-lines" />
      </xsl:when>
      <xsl:when test="count(. | $holed) = count($holed)">
        <!-- each with its own picture, holes and all -->
        <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="bitmap" select="$pictures[@name = current()/sprite/bitmap/@from]" />
        <line>
          <xsl:value-of select="concat('for (const ', $cell, ' of ', $list, ') { pixels(', $cell, '.picture, ', $cell, '.position.x, ', $cell, '.position.y, ', $cell, '.size.x, ', $cell, '.size.y')" />
          <xsl:if test="count($bitmap | $colored-pictures) = count($colored-pictures)">
            <xsl:text>, </xsl:text>
            <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          </xsl:if>
          <xsl:text>); }</xsl:text>
        </line>
      </xsl:when>
      <xsl:when test="count(. | $screen-animated) = count($screen-animated)">
        <!-- its picture by how long its screen has been on top -->
        <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="size"><xsl:call-template name="size" /></xsl:variable>
        <xsl:variable name="time"><xsl:call-template name="screen-time"><xsl:with-param name="state" select="../.." /></xsl:call-template></xsl:variable>
        <xsl:choose>
          <xsl:when test="animation/once">
            <!-- once through, each picture as long as it says, the last kept -->
            <xsl:variable name="each" select="number(animation/seconds)" />
            <line>
              <xsl:text>const frame = </xsl:text>
              <xsl:for-each select="animation/frame[position() &lt; last()]">
                <xsl:variable name="so-far" select="preceding-sibling::frame | ." />
                <xsl:value-of select="concat($time, ' &lt; ', format-number(sum($so-far/seconds) + count($so-far[not(seconds)]) * $each, '0.###'), ' ? ', position() - 1, ' : ')" />
              </xsl:for-each>
              <xsl:value-of select="concat(count(animation/frame) - 1, ';')" />
            </line>
          </xsl:when>
          <xsl:otherwise>
            <line>
              <xsl:value-of select="concat('const frame = Math.floor(', $time, ' / ')" />
              <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="4" /></xsl:call-template>
              <xsl:value-of select="concat(') % ', count(animation/frame), ';')" />
            </line>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:variable name="frames">
          <xsl:for-each select="animation/frame[position() &gt; 1]">
            <look test="frame === {position()}" at="{count(../../sprite[@name = current()/@sprite]/preceding-sibling::sprite) + 1}" />
          </xsl:for-each>
          <look at="{count(sprite[@name = current()/animation/frame[1]/@sprite]/preceding-sibling::sprite) + 1}" />
        </xsl:variable>
        <!-- where another thing is: its place and this one's own size; or
             where it has fallen to -->
        <xsl:variable name="fallen"><xsl:if test="count(. | $screen-fallers) = count($screen-fallers)"><xsl:call-template name="object-name" /></xsl:if></xsl:variable>
        <xsl:variable name="box">
          <xsl:if test="$fallen != ''"><xsl:value-of select="concat($fallen, '.position.x, ', $fallen, '.position.y, ', $fallen, '.size.x, ', $fallen, '.size.y')" /></xsl:if>
          <xsl:if test="$fallen = ''">
          <xsl:value-of select="concat($x, ', ', $y, ', ')" />
          <xsl:value-of select="substring-before(substring-after($size, 'x: '), ',')" />
          <xsl:text>, </xsl:text>
          <xsl:value-of select="substring-before(substring-after($size, 'y: '), ' }')" />
          </xsl:if>
        </xsl:variable>
        <line><xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($frames)/look" /><xsl:with-param name="thing" select="''" /><xsl:with-param name="box" select="$box" /></xsl:call-template></line>
      </xsl:when>
      <xsl:when test="count(. | $grids) = count($grids)">
        <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
        <xsl:variable name="word"><xsl:call-template name="cell-word" /></xsl:variable>
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="cell-color">
          <xsl:choose>
            <xsl:when test="count(group) &gt; 1 and group/sprite/rectangle/color"><xsl:value-of select="concat(', ', $word, 'Colors[', $cell, '.look]')" /></xsl:when>
            <xsl:when test="group/sprite/rectangle/color">
              <xsl:text>, </xsl:text>
              <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(group[1]/sprite/rectangle/color)" /></xsl:call-template>
            </xsl:when>
            <xsl:otherwise><xsl:value-of select="$color" /></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="not(group) and count(sprite) &gt; 1">
            <!-- each look of its own, the first when it has none of the others -->
            <xsl:variable name="draws">
              <xsl:for-each select="sprite">
                <xsl:variable name="bitmap" select="$pictures[@name = current()/bitmap/@from]" />
                <d>
                  <xsl:choose>
                    <xsl:when test="$bitmap">
                      <xsl:text>pixels(</xsl:text>
                      <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
                      <xsl:value-of select="concat(', ', $cell, '.position.x, ', $cell, '.position.y, ', $cell, '.size.x, ', $cell, '.size.y')" />
                      <xsl:if test="count($bitmap | $colored-pictures) = count($colored-pictures)">
                        <xsl:text>, </xsl:text>
                        <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
                      </xsl:if>
                      <xsl:text>);</xsl:text>
                    </xsl:when>
                    <xsl:otherwise>
                      <xsl:value-of select="concat('box(', $cell, '.position.x, ', $cell, '.position.y, ', $cell, '.size.x, ', $cell, '.size.y, ')" />
                      <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(rectangle/color)" /></xsl:call-template>
                      <xsl:text>);</xsl:text>
                    </xsl:otherwise>
                  </xsl:choose>
                </d>
              </xsl:for-each>
            </xsl:variable>
            <xsl:variable name="each" select="exsl:node-set($draws)/d" />
            <line><xsl:value-of select="concat('for (const ', $cell, ' of ', $list, ') {')" /></line>
            <xsl:for-each select="sprite[position() &gt; 1]">
              <xsl:variable name="at" select="position() + 1" />
              <line depth="1">
                <xsl:if test="position() &gt; 1">else </xsl:if>
                <xsl:value-of select="concat('if (', $cell, '.look === ')" />
                <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
                <xsl:value-of select="concat(') { ', $each[$at], ' }')" />
              </line>
            </xsl:for-each>
            <line depth="1"><xsl:value-of select="concat('else { ', $each[1], ' }')" /></line>
            <line>}</line>
          </xsl:when>
          <xsl:when test="count(. | $looked-grids) = count($looked-grids)">
            <xsl:variable name="drawings"><xsl:call-template name="grid-drawings-name" /></xsl:variable>
            <line><xsl:value-of select="concat('for (const ', $cell, ' of ', $list, ') {')" /></line>
            <line><xsl:value-of select="concat('&#9;const drawing = ', $drawings, '[', $cell, '.look];')" /></line>
            <line><xsl:value-of select="concat('&#9;pixels(drawing.rows, ', $cell, '.position.x, ', $cell, '.position.y, ', $cell, '.size.x, ', $cell, '.size.y, drawing.colors);')" /></line>
            <line>}</line>
          </xsl:when>
          <xsl:when test="count(. | $ladder-grids) = count($ladder-grids)">
            <!-- each ladder its rungs, the picture again and again down it -->
            <xsl:variable name="bitmap" select="$pictures[@name = current()/sprite/bitmap/@from]" />
            <xsl:variable name="width"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
            <xsl:variable name="height"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
            <line><xsl:value-of select="concat('for (const ', $cell, ' of ', $list, ') {')" /></line>
            <line depth="1">
              <xsl:value-of select="concat('for (let down = 0; down &lt; ', $cell, '.size.y; down += ', $height, ') { pixels(')" />
              <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
              <xsl:value-of select="concat(', ', $cell, '.position.x, ', $cell, '.position.y + down, ', $width, ', ', $height)" />
              <xsl:if test="count($bitmap | $colored-pictures) = count($colored-pictures)">
                <xsl:text>, </xsl:text>
                <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
              </xsl:if>
              <xsl:text>); }</xsl:text>
            </line>
            <line>}</line>
          </xsl:when>
          <xsl:when test="(not(group) or count(. | $placed-grids) = count($placed-grids)) and sprite/bitmap/@from">
            <!-- each its one picture -->
            <xsl:variable name="bitmap" select="$pictures[@name = current()/sprite/bitmap/@from]" />
            <line>
              <xsl:value-of select="concat('for (const ', $cell, ' of ', $list, ') { pixels(')" />
              <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
              <xsl:value-of select="concat(', ', $cell, '.position.x, ', $cell, '.position.y, ', $cell, '.size.x, ', $cell, '.size.y')" />
              <xsl:if test="count($bitmap | $colored-pictures) = count($colored-pictures)">
                <xsl:text>, </xsl:text>
                <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
              </xsl:if>
              <xsl:text>); }</xsl:text>
            </line>
          </xsl:when>
          <xsl:otherwise>
            <line><xsl:value-of select="concat('for (const ', $cell, ' of ', $list, ') { box(', $cell, '.position.x, ', $cell, '.position.y, ', $cell, '.size.x, ', $cell, '.size.y', $cell-color, '); }')" /></line>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="count(. | $dice-groups) = count($dice-groups)"><xsl:call-template name="dice-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $member-lists) = count($member-lists)"><xsl:call-template name="list-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $shaped) = count($shaped)"><xsl:call-template name="shape-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $drift-sizes) = count($drift-sizes)"><xsl:call-template name="drift-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $scattered) = count($scattered)"><xsl:call-template name="scattered-draw-lines" /></xsl:when>
      <xsl:when test="self::group[member]">
        <xsl:for-each select="member"><xsl:call-template name="draw-lines" /></xsl:for-each>
      </xsl:when>
      <xsl:when test="count(. | $text-rows) = count($text-rows)">
        <xsl:call-template name="text-row-lines" />
      </xsl:when>
      <xsl:when test="count(. | $fallers) = count($fallers)"><xsl:call-template name="faller-draw-lines" /></xsl:when>
      <xsl:when test="count(. | $fired) = count($fired)">
        <!-- each in flight, its picture by how long it has flown -->
        <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
        <xsl:choose>
          <xsl:when test="animation/once">
            <!-- each picture until its time is up, the last after -->
            <xsl:variable name="frames">
              <xsl:for-each select="animation/frame">
                <xsl:variable name="end" select="count((preceding-sibling::frame | .)[not(seconds)]) * number(../seconds) + sum((preceding-sibling::frame | .)/seconds)" />
                <look test="{concat($one, '.age &lt; ', $end)}" at="{count(../../sprite[@name = current()/@sprite]/preceding-sibling::sprite) + 1}" />
              </xsl:for-each>
            </xsl:variable>
            <line>
              <xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') { ')" />
              <xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($frames)/look" /><xsl:with-param name="thing" select="$one" /><xsl:with-param name="ordered" select="true()" /></xsl:call-template>
              <xsl:text> }</xsl:text>
            </line>
          </xsl:when>
          <xsl:when test="$sprite/rectangle">
            <line><xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') { box(', $one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y', $color, '); }')" /></line>
          </xsl:when>
          <xsl:when test="$sprite/circle">
            <xsl:variable name="its-color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($sprite/circle/color)" /></xsl:call-template></xsl:variable>
            <line><xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') { disc(', $one, ', ', $its-color, '); }')" /></line>
          </xsl:when>
          <xsl:when test="animation">
            <xsl:variable name="frames">
              <xsl:for-each select="animation/frame">
                <look test="frame === {position() - 1}" at="{count(../../sprite[@name = current()/@sprite]/preceding-sibling::sprite) + 1}" />
              </xsl:for-each>
            </xsl:variable>
            <line><xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') {')" /></line>
            <line depth="1">
              <xsl:value-of select="concat('const frame = Math.floor(', $one, '.age / ')" />
              <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="4" /></xsl:call-template>
              <xsl:value-of select="concat(') % ', count(animation/frame), ';')" />
            </line>
            <line depth="1"><xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($frames)/look" /><xsl:with-param name="thing" select="$one" /></xsl:call-template></line>
            <line>}</line>
          </xsl:when>
          <xsl:otherwise>
            <xsl:variable name="frames"><look at="1" /></xsl:variable>
            <line>
              <xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') { ')" />
              <xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($frames)/look" /><xsl:with-param name="thing" select="$one" /></xsl:call-template>
              <xsl:text> }</xsl:text>
            </line>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="count(. | $posing) = count($posing)"><xsl:call-template name="pose-drawing" /></xsl:when>
      <xsl:when test="count(. | $looping-looks) = count($looping-looks)">
        <!-- the pictures of its look's animation in turn, by how long it has shown it -->
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="frame" select="concat($thing, 'Frame')" />
        <line>
          <xsl:value-of select="concat('const ', $frame, ' = ')" />
          <xsl:for-each select="animation">
            <xsl:if test="position() &lt; last()">
              <xsl:value-of select="concat($thing, '.look === &quot;', @name, '&quot; ? ')" />
            </xsl:if>
            <xsl:value-of select="concat('Math.floor(', $thing, '.age / ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="seconds" /><xsl:with-param name="self" select="$object" /><xsl:with-param name="wrap" select="4" /></xsl:call-template>
            <xsl:value-of select="concat(') % ', count(frame))" />
            <xsl:if test="position() &lt; last()"> : </xsl:if>
          </xsl:for-each>
          <xsl:text>;</xsl:text>
        </line>
        <xsl:variable name="frames">
          <xsl:for-each select="animation/frame">
            <look test="{$thing}.look === &quot;{../@name}&quot; &amp;&amp; {$frame} === {count(preceding-sibling::frame)}" at="{count(../../sprite[@name = current()/@sprite]/preceding-sibling::sprite) + 1}" />
          </xsl:for-each>
        </xsl:variable>
        <line><xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($frames)/look" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></line>
      </xsl:when>
      <xsl:when test="count(. | $flapping) = count($flapping)">
        <!-- its pictures in turn, by how long it has been about -->
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="animation" select="(animation | parent::group/animation)[1]" />
        <xsl:variable name="frame" select="concat($thing, 'Frame')" />
        <line>
          <xsl:value-of select="concat('const ', $frame, ' = Math.floor(', $thing, '.age / ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="$animation/seconds" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="4" /></xsl:call-template>
          <xsl:value-of select="concat(') % ', count($animation/frame), ';')" />
        </line>
        <xsl:variable name="frames">
          <xsl:for-each select="$animation/frame">
            <look test="{$frame} === {position() - 1}" at="{count(../../sprite[@name = current()/@sprite]/preceding-sibling::sprite) + 1}" />
          </xsl:for-each>
        </xsl:variable>
        <line><xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($frames)/look" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></line>
      </xsl:when>
      <xsl:when test="count(. | $things) = count($things) and $pictures[@name = $sprite/bitmap/@from]">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="looks">
          <xsl:for-each select="sprite[position() &gt; 1]">
            <look at="{position() + 1}" test="{concat($thing, '.look === &quot;', @name, '&quot;')}" />
          </xsl:for-each>
          <look at="1" />
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="count(sprite) &gt; 1 and sprite[rectangle]">
            <!-- a plain box for a look that is one, else the picture of its look -->
            <xsl:variable name="pictured">
              <xsl:for-each select="sprite[bitmap][position() &gt; 1]">
                <look at="{count(preceding-sibling::sprite) + 1}" test="{concat($thing, '.look === &quot;', @name, '&quot;')}" />
              </xsl:for-each>
              <look at="{count(sprite[bitmap][1]/preceding-sibling::sprite) + 1}" />
            </xsl:variable>
            <xsl:for-each select="sprite[rectangle]">
              <line>
                <xsl:if test="position() &gt; 1">else </xsl:if>
                <xsl:value-of select="concat('if (', $thing, '.look === &quot;', @name, '&quot;) { box(', $thing, '.position.x, ', $thing, '.position.y, ', $thing, '.size.x, ', $thing, '.size.y, ')" />
                <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(rectangle/color)" /></xsl:call-template>
                <xsl:text>); }</xsl:text>
              </line>
            </xsl:for-each>
            <line>
              <xsl:text>else { </xsl:text>
              <xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($pictured)/look" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
              <xsl:text> }</xsl:text>
            </line>
          </xsl:when>
          <xsl:when test="count(sprite) &gt; 1">
            <!-- the picture of its look -->
            <line>
              <xsl:value-of select="concat('const ', $thing, 'Look = ')" />
              <xsl:call-template name="look-choice"><xsl:with-param name="looks" select="exsl:node-set($looks)/look" /><xsl:with-param name="part" select="'picture'" /></xsl:call-template>
              <xsl:text>;</xsl:text>
            </line>
            <line>
              <xsl:call-template name="pixels-call">
                <xsl:with-param name="looks" select="exsl:node-set($looks)/look" />
                <xsl:with-param name="thing" select="$thing" />
                <xsl:with-param name="rows" select="concat($thing, 'Look')" />
              </xsl:call-template>
            </line>
          </xsl:when>
          <xsl:otherwise>
            <line><xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($looks)/look" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="color" select="$color" /></xsl:call-template></line>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="count(. | $line-pictures) = count($line-pictures)">
        <!-- each line where the picture is put -->
        <xsl:variable name="x" select="number(position/x)" />
        <xsl:variable name="y" select="number(position/y)" />
        <xsl:variable name="thickness" select="normalize-space($sprite/line[1]/thickness)" />
        <xsl:variable name="line-color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($sprite/line[1]/color)" /></xsl:call-template></xsl:variable>
        <xsl:for-each select="$sprite/line">
          <line><xsl:value-of select="concat('thickLine({ x: ', $x + from/x, ', y: ', $y + from/y, ' }, { x: ', $x + to/x, ', y: ', $y + to/y, ' }, ', $thickness, ', ', $line-color, ');')" /></line>
        </xsl:for-each>
      </xsl:when>
      <xsl:when test="count(. | $things) = count($things) and $sprite/circle">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <line>
          <xsl:value-of select="concat('disc(', $thing, ', ')" />
          <xsl:choose>
            <xsl:when test="count(. | $colored-looks) = count($colored-looks)"><xsl:call-template name="look-color"><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:when>
            <xsl:otherwise><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($sprite/circle/color)" /></xsl:call-template></xsl:otherwise>
          </xsl:choose>
          <xsl:if test="altitude"><xsl:value-of select="concat(', ', $thing, '.altitude')" /></xsl:if>
          <xsl:text>);</xsl:text>
        </line>
      </xsl:when>
      <xsl:when test="count(. | $word-things) = count($word-things)">
        <xsl:call-template name="text-lines" />
      </xsl:when>
      <xsl:when test="count(. | $things) = count($things)">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:choose>
          <xsl:when test="count(. | $colored-looks) = count($colored-looks)">
            <line><xsl:value-of select="concat('box(', $thing, '.position.x, ', $thing, '.position.y, ', $thing, '.size.x, ', $thing, '.size.y, ')" /><xsl:call-template name="look-color"><xsl:with-param name="thing" select="$thing" /></xsl:call-template><xsl:text>);</xsl:text></line>
          </xsl:when>
          <xsl:otherwise>
            <line><xsl:value-of select="concat('box(', $thing, '.position.x, ', $thing, '.position.y, ', $thing, '.size.x, ', $thing, '.size.y', $color, ');')" /></line>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="self::group[not(member)][columns or rows][not(padding/*/*)] and $sprite/bitmap/@from">
        <!-- a block of one picture over and over, each in its place -->
        <xsl:variable name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" />
        <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="w"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="h"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="across" select="$w + number(concat('0', padding/x))" />
        <xsl:variable name="down" select="$h + number(concat('0', padding/y))" />
        <xsl:variable name="named"><xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:variable>
        <xsl:variable name="colors">
          <xsl:if test="count($bitmap | $colored-pictures) = count($colored-pictures)">
            <xsl:text>, </xsl:text>
            <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          </xsl:if>
        </xsl:variable>
        <line><xsl:value-of select="concat('for (let row = 0; row &lt; ', number(concat('0', rows)) + number(not(rows)), '; ++row) {')" /></line>
        <line><xsl:value-of select="concat('&#9;for (let column = 0; column &lt; ', number(concat('0', columns)) + number(not(columns)), '; ++column) { pixels(', $named, ', ', $x, ' + ', $across, ' * column, ', $y, ' + ', $down, ' * row, ', $w, ', ', $h, $colors, '); }')" /></line>
        <line>}</line>
      </xsl:when>
      <xsl:when test="$sprite/rectangle">
        <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="size">
          <xsl:call-template name="value"><xsl:with-param name="node" select="$sprite/rectangle/width" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:text>, </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="$sprite/rectangle/height" /><xsl:with-param name="self" select="." /></xsl:call-template>
        </xsl:variable>
        <xsl:variable name="across"><xsl:call-template name="cell-step"><xsl:with-param name="along" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="down"><xsl:call-template name="cell-step"><xsl:with-param name="along" select="'y'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="columns" select="number(concat('0', normalize-space(columns)))" />
        <xsl:variable name="rows" select="number(concat('0', normalize-space(rows)))" />
        <xsl:variable name="at-x">
          <xsl:value-of select="$x" />
          <xsl:if test="$columns &gt; 1"><xsl:value-of select="concat(' + ', $across, ' * column')" /></xsl:if>
        </xsl:variable>
        <xsl:variable name="at-y">
          <xsl:value-of select="$y" />
          <xsl:if test="$rows &gt; 1"><xsl:value-of select="concat(' + ', $down, ' * row')" /></xsl:if>
        </xsl:variable>
        <xsl:variable name="draw" select="concat('box(', $at-x, ', ', $at-y, ', ', $size, $color, ');')" />
        <xsl:choose>
          <xsl:when test="$columns &gt; 1 and $rows &gt; 1">
            <line><xsl:value-of select="concat('for (let row = 0; row &lt; ', $rows, '; ++row) {')" /></line>
            <line depth="1"><xsl:value-of select="concat('for (let column = 0; column &lt; ', $columns, '; ++column) { ', $draw, ' }')" /></line>
            <line>}</line>
          </xsl:when>
          <xsl:when test="$columns &gt; 1 or $rows &gt; 1">
            <xsl:variable name="along">
              <xsl:choose>
                <xsl:when test="$rows &gt; 1">row</xsl:when>
                <xsl:otherwise>column</xsl:otherwise>
              </xsl:choose>
            </xsl:variable>
            <line><xsl:value-of select="concat('for (let ', $along, ' = 0; ', $along, ' &lt; ', $rows + $columns - 1, '; ++', $along, ') { ', $draw, ' }')" /></line>
          </xsl:when>
          <xsl:otherwise><line><xsl:value-of select="$draw" /></line></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$sprite/text">
        <xsl:call-template name="text-lines" />
      </xsl:when>
      <!-- a picture that stays where the file puts it (Cellar Pests' pipes) -->
      <xsl:when test="self::object and count(sprite) = 1 and $pictures[@name = $sprite/bitmap/@from]">
        <xsl:variable name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" />
        <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="x-extent"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="y-extent"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
        <line>
          <xsl:text>pixels(</xsl:text>
          <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          <xsl:value-of select="concat(', ', $x, ', ', $y, ', ', $x-extent, ', ', $y-extent)" />
          <xsl:if test="count($bitmap | $colored-pictures) = count($colored-pictures)">
            <xsl:text>, </xsl:text>
            <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          </xsl:if>
          <xsl:text>);</xsl:text>
        </line>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- pixels(rows, thing.position.x, ..., colours): the picture and palette
       of the look whose test holds, or the last's. -->
  <xsl:template name="pixels-call">
    <xsl:param name="looks" />
    <xsl:param name="thing" />
    <xsl:param name="rows" select="''" />
    <xsl:param name="color" select="''" />
    <xsl:param name="object" select="." />
    <xsl:param name="ordered" select="false()" />
    <xsl:param name="box" select="concat($thing, '.position.x, ', $thing, '.position.y, ', $thing, '.size.x, ', $thing, '.size.y')" />
    <!-- a member's own colour of its group's picture -->
    <xsl:variable name="own-color" select="$object/sprite/bitmap[not(@from)]/color" />
    <xsl:variable name="colors">
      <xsl:choose>
        <xsl:when test="$own-color and $painted">
          <xsl:text>{ rest: </xsl:text>
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($own-color)" /></xsl:call-template>
          <xsl:text>, letters: {} }</xsl:text>
        </xsl:when>
        <xsl:when test="$own-color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($own-color)" /></xsl:call-template></xsl:when>
        <xsl:otherwise>
          <xsl:variable name="own-colors"><xsl:call-template name="look-choice"><xsl:with-param name="looks" select="$looks" /><xsl:with-param name="part" select="'colors'" /><xsl:with-param name="object" select="$object" /><xsl:with-param name="ordered" select="$ordered" /></xsl:call-template></xsl:variable>
          <xsl:choose>
            <!-- in a style's colours it has put on -->
            <xsl:when test="count($object | $restyled) = count($restyled)">
              <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
              <xsl:for-each select="$object"><xsl:call-template name="restyle-choice"><xsl:with-param name="thing" select="$named" /><xsl:with-param name="colors" select="$own-colors" /></xsl:call-template></xsl:for-each>
            </xsl:when>
            <xsl:otherwise><xsl:value-of select="$own-colors" /></xsl:otherwise>
          </xsl:choose>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="turned" select="count($object | $turners) = count($turners)" />
    <xsl:choose>
      <xsl:when test="$turned">turned(</xsl:when>
      <xsl:otherwise>pixels(</xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="mirrored" select="count($object | $mirrorers) = count($mirrorers)" />
    <xsl:if test="$mirrored"><xsl:value-of select="concat('mirroredIf(', $thing, '.mirrored, ')" /></xsl:if>
    <xsl:choose>
      <xsl:when test="$rows != ''"><xsl:value-of select="$rows" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="look-choice"><xsl:with-param name="looks" select="$looks" /><xsl:with-param name="part" select="'picture'" /><xsl:with-param name="object" select="$object" /><xsl:with-param name="ordered" select="$ordered" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$mirrored">)</xsl:if>
    <xsl:choose>
      <xsl:when test="$turned">
        <!-- about its middle, the picture its own size -->
        <xsl:variable name="bitmap" select="$pictures[@name = ($object/sprite | $object/parent::group/sprite)/bitmap/@from]" />
        <xsl:variable name="width"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="height"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat(', ', $thing, '.position.x + ', $thing, '.size.x / 2, ', $thing, '.position.y + ', $thing, '.size.y / 2, ', $width, ', ', $height, ', ')" />
        <xsl:call-template name="heading-of"><xsl:with-param name="thing" select="$object" /><xsl:with-param name="named" select="$thing" /></xsl:call-template>
      </xsl:when>
      <!-- drawn up off its way, as high as it is -->
      <xsl:when test="count($object | $arcing) = count($arcing)"><xsl:value-of select="concat(', ', $thing, '.position.x, ', $thing, '.position.y - ', $thing, '.altitude, ', $thing, '.size.x, ', $thing, '.size.y')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(', ', $box)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$colors != ''"><xsl:value-of select="concat(', ', $colors)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$color" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- a ? x : b ? y : z, the picture (or palette) of each look by its test,
       the last's when none holds; one name when they all have the same. -->
  <xsl:template name="look-choice">
    <xsl:param name="looks" />
    <xsl:param name="part" />
    <xsl:param name="object" select="." />
    <!-- tests each holding when the one before does, age &lt; 0.2 then
         age &lt; 0.4: a look the same as the next is left to the next's test -->
    <xsl:param name="ordered" select="false()" />
    <xsl:variable name="names">
      <xsl:for-each select="$looks">
        <xsl:variable name="sprite" select="($object/sprite[bitmap/@from or not(bitmap)] | $object/parent::group[not($object/sprite[bitmap/@from or not(bitmap)])]/sprite)[number(current()/@at)]" />
        <xsl:variable name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" />
        <n>
          <xsl:choose>
            <xsl:when test="$part = 'picture'"><xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:when>
            <!-- a picture in colours of its own: those -->
            <xsl:when test="$sprite/bitmap[@from]/color">
              <xsl:variable name="own" select="$sprite/bitmap/color" />
              <xsl:text>{ rest: </xsl:text>
              <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(($own[not(@char)] | $bitmap/color[not(@char)])[1])" /></xsl:call-template>
              <xsl:text>, letters: {</xsl:text>
              <xsl:for-each select="$own[@char] | $bitmap/color[@char][not(@char = $own/@char)]">
                <xsl:if test="position() &gt; 1">,</xsl:if>
                <xsl:call-template name="letter-key" />
                <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(.)" /></xsl:call-template>
              </xsl:for-each>
              <xsl:text> } }</xsl:text>
            </xsl:when>
            <xsl:when test="$bitmap and count($bitmap | $colored-pictures) = count($colored-pictures)"><xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:when>
          </xsl:choose>
        </n>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="all" select="exsl:node-set($names)/n" />
    <xsl:choose>
      <xsl:when test="not($all[. != $all[1]])"><xsl:value-of select="$all[1]" /></xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$looks[position() &lt; last()]">
          <xsl:variable name="at" select="position()" />
          <xsl:if test="not($ordered and $all[$at] = $all[$at + 1]) and not(not($ordered) and $all[$at] = $all[last()])">
            <xsl:value-of select="concat(@test, ' ? ', $all[$at], substring('undefined', 1, 9 * ($all[$at] = '')), ' : ')" />
          </xsl:if>
        </xsl:for-each>
        <xsl:value-of select="concat($all[last()], substring('undefined', 1, 9 * ($all[last()] = '')))" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A march's cells: each look's picture by the frame the march is on,
       a row's own pictures for the rows that have them. -->
  <xsl:template name="march-draw-lines">
    <xsl:variable name="grid" select="." />
    <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="grid-looks" /></xsl:variable>
    <xsl:variable name="looks" select="exsl:node-set($named)/look" />
    <xsl:variable name="draws">
      <xsl:for-each select="$looks">
        <xsl:variable name="from" select="$grid/row[generate-id() = current()/@row] | $grid[current()/@row = '']" />
        <xsl:variable name="frames">
          <xsl:for-each select="$grid/animation/frame[@sprite != $grid/animation/frame[1]/@sprite]">
            <xsl:variable name="name" select="@sprite" />
            <xsl:if test="not(preceding-sibling::frame[@sprite = $name])">
              <look at="{count($from/sprite[@name = $name]/preceding-sibling::sprite) + 1}">
                <xsl:attribute name="test">
                  <xsl:variable name="all" select="$grid/animation/frame" />
                  <xsl:choose>
                    <xsl:when test="count($all) mod 2 = 0 and not($all[position() mod 2 = 1][@sprite != $all[1]/@sprite]) and not($all[position() mod 2 = 0][@sprite != $all[2]/@sprite])">
                      <!-- every other frame -->
                      <xsl:value-of select="concat($cell, 'Frame % 2 === 1')" />
                    </xsl:when>
                    <xsl:otherwise>
                      <xsl:for-each select="../frame[@sprite = $name]">
                        <xsl:if test="position() &gt; 1"> || </xsl:if>
                        <xsl:value-of select="concat($cell, 'Frame === ', count(preceding-sibling::frame))" />
                      </xsl:for-each>
                    </xsl:otherwise>
                  </xsl:choose>
                </xsl:attribute>
              </look>
            </xsl:if>
          </xsl:for-each>
          <look at="{count($from/sprite[@name = $grid/animation/frame[1]/@sprite]/preceding-sibling::sprite) + 1}" />
        </xsl:variable>
        <d>
          <xsl:call-template name="pixels-call">
            <xsl:with-param name="looks" select="exsl:node-set($frames)/look" />
            <xsl:with-param name="thing" select="$cell" />
            <xsl:with-param name="object" select="$from" />
          </xsl:call-template>
        </d>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="each" select="exsl:node-set($draws)/d" />
    <line><xsl:value-of select="concat('for (const ', $cell, ' of ', $list, ') {')" /></line>
    <xsl:for-each select="$looks[position() &gt; 1]">
      <xsl:variable name="at" select="position() + 1" />
      <line depth="1">
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:value-of select="concat('if (', $cell, '.look === ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$grid" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat(') { ', $each[$at], ' }')" />
      </line>
    </xsl:for-each>
    <line depth="1"><xsl:value-of select="concat('else { ', $each[1], ' }')" /></line>
    <line>}</line>
  </xsl:template>

  <!-- How far one cell of a block is from the next. -->
  <xsl:template name="cell-step">
    <xsl:param name="along" />
    <xsl:variable name="rectangle" select="(sprite | parent::group/sprite)[1]/rectangle" />
    <xsl:variable name="size" select="$rectangle/*[local-name() = substring('widthheight', 1 + 5 * number($along = 'y'), 5 + number($along = 'y'))]" />
    <xsl:variable name="padding" select="padding/*[local-name() = $along]" />
    <xsl:choose>
      <xsl:when test="not($padding)">
        <xsl:call-template name="value"><xsl:with-param name="node" select="$size" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="3" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="string(number($size)) != 'NaN' and string(number($padding)) != 'NaN'">
        <xsl:value-of select="number($size) + number($padding)" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>(</xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$size" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> + </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$padding" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="1" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A text: its words (a look's, or a number the game counts), measured
       when where it goes depends on its size, then drawn. -->
  <xsl:template name="text-lines">
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="base"><xsl:call-template name="style-name"><xsl:with-param name="style" select="sprite[1]/text/@style" /></xsl:call-template></xsl:variable>
    <xsl:variable name="first-style"><xsl:call-template name="text-style"><xsl:with-param name="sprite" select="sprite[1]" /><xsl:with-param name="style" select="$base" /></xsl:call-template></xsl:variable>
    <xsl:variable name="styled">
      <xsl:for-each select="sprite[position() &gt; 1]">
        <xsl:variable name="own"><xsl:call-template name="text-style"><xsl:with-param name="sprite" select="." /><xsl:with-param name="style" select="$base" /></xsl:call-template></xsl:variable>
        <xsl:if test="$own != $first-style">yes</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="colored" select="$styled != ''" />
    <xsl:variable name="style">
      <xsl:choose>
        <xsl:when test="$colored"><xsl:value-of select="concat($named, 'Style')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$first-style" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="words">
      <xsl:choose>
        <xsl:when test="sprite/text/choose or sprite/text/*[1][self::number]/following-sibling::content or sprite/text[count(content) &gt; 2 or count(number) &gt; 1] or (count(sprite) &gt; 1 and sprite/text/number)">
          <!-- words chosen by a number among the rest, a number then words, or more than three, a space between each -->
          <xsl:for-each select="sprite[position() &gt; 1]">
            <xsl:value-of select="concat($named, '.look === &quot;', @name, '&quot; ? ')" />
            <xsl:call-template name="text-pieces"><xsl:with-param name="text" select="text" /></xsl:call-template>
            <xsl:text> : </xsl:text>
          </xsl:for-each>
          <xsl:call-template name="text-pieces"><xsl:with-param name="text" select="sprite[1]/text" /></xsl:call-template>
        </xsl:when>
        <xsl:when test="count(sprite) &gt; 1">
          <xsl:for-each select="sprite[position() &gt; 1]">
            <xsl:value-of select="concat($named, '.look === &quot;', @name, '&quot; ? ')" />
            <xsl:call-template name="string"><xsl:with-param name="text" select="text/content" /></xsl:call-template>
            <xsl:text> : </xsl:text>
          </xsl:for-each>
          <xsl:call-template name="string"><xsl:with-param name="text" select="sprite[1]/text/content" /></xsl:call-template>
        </xsl:when>
        <xsl:when test="sprite/text/letter"><xsl:call-template name="letter-words"><xsl:with-param name="text" select="sprite/text" /></xsl:call-template></xsl:when>
        <xsl:when test="sprite/text/number/following-sibling::content">
          <!-- words, the number, words: "flags " + String(status.flags) + " of 10" -->
          <xsl:call-template name="string"><xsl:with-param name="text" select="sprite/text/content[1]" /></xsl:call-template>
          <xsl:text> + String(</xsl:text>
          <xsl:call-template name="shown-number"><xsl:with-param name="number" select="sprite/text/number" /></xsl:call-template>
          <xsl:text>) + </xsl:text>
          <xsl:call-template name="string"><xsl:with-param name="text" select="sprite/text/content[2]" /></xsl:call-template>
        </xsl:when>
        <xsl:when test="sprite/text/number and sprite/text/content">
          <xsl:call-template name="string"><xsl:with-param name="text" select="concat(normalize-space(sprite/text/content), ' ')" /></xsl:call-template>
          <xsl:text> + String(</xsl:text>
          <xsl:call-template name="shown-number"><xsl:with-param name="number" select="sprite/text/number" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:when>
        <xsl:when test="sprite/text/number">
          <xsl:text>String(</xsl:text>
          <xsl:call-template name="shown-number"><xsl:with-param name="number" select="sprite/text/number" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:call-template name="string"><xsl:with-param name="text" select="sprite/text/content" /></xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="measured" select="contains(concat($x, $y), concat($named, 'Size'))" />
    <xsl:variable name="literal" select="not(sprite/text/number or sprite/text/choose or sprite/text/letter) and count(sprite) = 1" />
    <xsl:variable name="shown">
      <xsl:choose>
        <xsl:when test="$measured and not($literal)"><xsl:value-of select="concat($named, 'Text')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$words" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$colored">
      <line>
        <xsl:value-of select="concat('const ', $named, 'Style = ')" />
        <xsl:for-each select="sprite[position() &gt; 1]">
          <xsl:value-of select="concat($named, '.look === &quot;', @name, '&quot; ? ')" />
          <xsl:call-template name="text-style"><xsl:with-param name="sprite" select="." /><xsl:with-param name="style" select="$base" /></xsl:call-template>
          <xsl:text> : </xsl:text>
        </xsl:for-each>
        <xsl:call-template name="text-style"><xsl:with-param name="sprite" select="sprite[1]" /><xsl:with-param name="style" select="$base" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </line>
    </xsl:if>
    <xsl:if test="$measured and not($literal)">
      <line><xsl:value-of select="concat('const ', $named, 'Text = ', $words, ';')" /></line>
    </xsl:if>
    <xsl:if test="$measured">
      <line><xsl:value-of select="concat('const ', $named, 'Size = measure(', $shown, ', ', $style, ');')" /></line>
    </xsl:if>
    <line><xsl:value-of select="concat('text(', $shown, ', ', $style, ', ', $x, ', ', $y, ');')" /></line>
  </xsl:template>

  <!-- A text's pieces joined, a space between each: "LOVE" for a word, or
       wordOf(["LOVE", "15"], cpu.points) for words chosen by a number. -->
  <xsl:template name="text-pieces">
    <xsl:param name="text" />
    <xsl:for-each select="$text/content | $text/number | $text/choose">
      <xsl:if test="position() &gt; 1"> + " " + </xsl:if>
      <xsl:choose>
        <xsl:when test="self::content"><xsl:call-template name="string"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template></xsl:when>
        <xsl:when test="self::number">
          <xsl:text>String(</xsl:text>
          <xsl:call-template name="shown-number"><xsl:with-param name="number" select="." /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>wordOf([</xsl:text>
          <xsl:for-each select="word">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:call-template name="string"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template>
          </xsl:for-each>
          <xsl:text>], </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="by" /><xsl:with-param name="self" select="ancestor::object[1]" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- A text's style: the style it names, or that style with a size or
       colour of the text's own. -->
  <xsl:template name="text-style">
    <xsl:param name="sprite" />
    <xsl:param name="style" />
    <xsl:choose>
      <xsl:when test="$sprite/text/color or $sprite/text/size">
        <!-- with no style of its own, its size and colour alone -->
        <xsl:choose>
          <xsl:when test="$style != ''"><xsl:value-of select="concat('{ ...', $style)" /></xsl:when>
          <xsl:otherwise>{</xsl:otherwise>
        </xsl:choose>
        <xsl:if test="$sprite/text/size"><xsl:value-of select="concat(substring(',', 1, number($style != '')), ' size: ', normalize-space($sprite/text/size))" /></xsl:if>
        <xsl:if test="$sprite/text/color">
          <xsl:value-of select="substring(',', 1, number($style != '' or $sprite/text/size))" />
          <xsl:text> color: </xsl:text>
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($sprite/text/color)" /></xsl:call-template>
        </xsl:if>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$style" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A group of texts in rows: each row's words, centred on themselves
       across, the first row placed as the group is and each next one the
       padding further down. -->
  <xsl:template name="text-row-lines">
    <xsl:variable name="group" select="." />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="style"><xsl:if test="sprite/text/@style"><xsl:call-template name="style-name"><xsl:with-param name="style" select="sprite/text/@style" /></xsl:call-template></xsl:if></xsl:variable>
    <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="." /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="size" select="concat($named, 'Size.')" />
    <xsl:variable name="first" select="concat($named, '1Size.')" />
    <xsl:variable name="padding" select="padding/y" />
    <xsl:for-each select="row">
      <xsl:sort select="@number" data-type="number" />
      <xsl:variable name="number" select="normalize-space(@number)" />
      <xsl:variable name="row-size" select="concat($named, $number, 'Size.')" />
      <xsl:variable name="words"><xsl:call-template name="string"><xsl:with-param name="text" select="sprite/text/content" /></xsl:call-template></xsl:variable>
      <xsl:variable name="at-x"><xsl:call-template name="replace"><xsl:with-param name="text" select="$x" /><xsl:with-param name="from" select="$size" /><xsl:with-param name="to" select="$row-size" /></xsl:call-template></xsl:variable>
      <xsl:variable name="at-y">
        <xsl:call-template name="replace"><xsl:with-param name="text" select="$y" /><xsl:with-param name="from" select="$size" /><xsl:with-param name="to" select="$first" /></xsl:call-template>
        <xsl:if test="$number &gt; 1 and $padding">
          <xsl:text> + </xsl:text>
          <xsl:choose>
            <!-- a row with a step of its own before it, worked out -->
            <xsl:when test="$group/row/padding/y[string(number(.)) = 'NaN']">
              <xsl:call-template name="row-offset"><xsl:with-param name="group" select="$group" /><xsl:with-param name="number" select="$number" /></xsl:call-template>
            </xsl:when>
            <xsl:when test="string(number($padding)) != 'NaN'"><xsl:value-of select="($number - 1) * number($padding)" /></xsl:when>
            <xsl:otherwise>
              <xsl:if test="$number &gt; 2"><xsl:value-of select="concat($number - 1, ' * ')" /></xsl:if>
              <xsl:call-template name="value"><xsl:with-param name="node" select="$padding" /><xsl:with-param name="self" select="$group" /><xsl:with-param name="wrap" select="3" /></xsl:call-template>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:if>
      </xsl:variable>
      <xsl:variable name="own"><xsl:call-template name="text-style"><xsl:with-param name="sprite" select="sprite" /><xsl:with-param name="style" select="$style" /></xsl:call-template></xsl:variable>
      <xsl:if test="contains(concat($at-x, $at-y), concat($named, $number, 'Size'))">
        <line><xsl:value-of select="concat('const ', $named, $number, 'Size = measure(', $words, ', ', $own, ');')" /></line>
      </xsl:if>
      <line><xsl:value-of select="concat('text(', $words, ', ', $own, ', ', $at-x, ', ', $at-y, ');')" /></line>
    </xsl:for-each>
  </xsl:template>

  <!-- How far below the first row of a group the row `number` is: each
       step to it, the group's or a row's own: 5 * rowstep + (lowery - ...). -->
  <xsl:template name="row-offset">
    <xsl:param name="group" />
    <xsl:param name="number" />
    <xsl:variable name="padding" select="$group/padding/y" />
    <xsl:variable name="steps" select="$number - 1 - count($group/row[@number &gt; 1 and @number &lt;= $number and padding/y])" />
    <xsl:if test="$steps &gt; 0">
      <xsl:if test="$steps &gt; 1"><xsl:value-of select="concat($steps, ' * ')" /></xsl:if>
      <xsl:call-template name="value"><xsl:with-param name="node" select="$padding" /><xsl:with-param name="self" select="$group" /><xsl:with-param name="wrap" select="3" /></xsl:call-template>
    </xsl:if>
    <xsl:for-each select="$group/row[@number &gt; 1 and @number &lt;= $number]/padding/y">
      <xsl:if test="$steps &gt; 0 or position() &gt; 1"> + </xsl:if>
      <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$group" /><xsl:with-param name="wrap" select="1" /></xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- Every `from` in `text` written as `to`. -->
  <xsl:template name="replace">
    <xsl:param name="text" />
    <xsl:param name="from" />
    <xsl:param name="to" />
    <xsl:choose>
      <xsl:when test="contains($text, $from)">
        <xsl:value-of select="concat(substring-before($text, $from), $to)" />
        <xsl:call-template name="replace"><xsl:with-param name="text" select="substring-after($text, $from)" /><xsl:with-param name="from" select="$from" /><xsl:with-param name="to" select="$to" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$text" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A verb at an edge or on a touch that says nothing of either is
       written as anywhere else. -->
  <xsl:template match="*" mode="edge">
    <xsl:param name="self" />
    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="*" mode="touch">
    <xsl:param name="self" />
    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
  </xsl:template>

  <!-- A verb web-js-shape has no words for yet. -->
  <xsl:template match="*" mode="do">
    <xsl:message terminate="yes">web-js-shape cannot write &lt;<xsl:value-of select="local-name()" />&gt; here yet; use web-asm for this game</xsl:message>
  </xsl:template>
  <!-- what a key held does to a number, the way a press would; what it
       adds, by the time it is held (on="hold") -->
  <xsl:template match="set" mode="held">
    <xsl:param name="self" />
    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="inc" mode="held">
    <xsl:param name="self" />
    <xsl:variable name="added"><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="target" select="substring-before($added, ' += ')" />
    <xsl:variable name="amount" select="substring-before(substring-after($added, ' += '), ';')" />
    <xsl:choose>
      <xsl:when test="contains($amount, ' ')"><xsl:value-of select="concat($target, ' += (', $amount, ') * elapsed;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($target, ' += ', $amount, ' * elapsed;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="dec" mode="held">
    <xsl:param name="self" />
    <xsl:variable name="taken"><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="target" select="substring-before($taken, ' -= ')" />
    <xsl:variable name="amount" select="substring-before(substring-after($taken, ' -= '), ';')" />
    <xsl:choose>
      <xsl:when test="contains($amount, ' ')"><xsl:value-of select="concat($target, ' -= (', $amount, ') * elapsed;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($target, ' -= ', $amount, ' * elapsed;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="become" mode="held">
    <xsl:param name="self" />
    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="*" mode="held">
    <xsl:message terminate="yes">web-js-shape cannot write &lt;<xsl:value-of select="local-name()" />&gt; in an action yet; use web-asm for this game</xsl:message>
  </xsl:template>

  <!-- A thing whose looks differ only in colour: the colour of the look it
       shows, lane1.look === "lit" ? "yellow" : "rgb(64, 64, 64)" -->
  <xsl:template name="look-color">
    <xsl:param name="thing" />
    <xsl:variable name="object" select="." />
    <xsl:for-each select="sprite[position() &gt; 1]">
      <xsl:value-of select="concat($thing, '.look === ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
      <xsl:text> ? </xsl:text>
      <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(*/color)" /></xsl:call-template>
      <xsl:text> : </xsl:text>
    </xsl:for-each>
    <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite[1]/*/color)" /></xsl:call-template>
  </xsl:template>

</xsl:stylesheet>
