<?xml version="1.0" encoding="UTF-8"?>
<!-- game.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 13, 2026 -->

<!-- The game itself: source/<game>.h, its numbers, its records and its
     class, and source/<game>.cpp, its rules. Each thing is a Thing (where it
     is, how it moves, how big it is), or a record built on one when it
     counts something; the screens are an enum and a stack. key() and pad()
     note which buttons are down and answer the presses of the screen on
     top; frame() plays the played screen: the keys held (and the computer's),
     everything moving, the window's edges, the meetings and the game's own
     tests. Each command is written by its verb's file (verbs/) in one of four
     modes: held (a key held, on who), edge (at one edge, on who and that
     edge), touch (on a meeting, on who and other) and do (anywhere). Nothing
     of the engine is in it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- What the game has, and so what it is written with. -->
  <!-- the game's own tests said on="start" or on="end" -->
  <xsl:variable name="once-tests" select="$played/conditions/condition[@on]" />
  <xsl:variable name="class"><xsl:call-template name="class-name" /></xsl:variable>
  <xsl:variable name="inputs" select="$states/inputs//input" />
  <!-- actions a key presses once, each a function: those that hop or fire -->
  <xsl:variable name="pressed" select="($everything/actions/action | $states/objects/group/actions/action)[count(. | $dice-actions | $dice-groups/actions/action) != count($dice-actions | $dice-groups/actions/action)][hop or fire or spawn or slide or drop or jump or ((set or become) and not(move) and @name = //input/trigger/@action)][not(@name = //input[@on = 'hold']/trigger/@action)] | $goers/actions/action[go] | $hoppers/actions/action[not(track)]" />
  <xsl:variable name="held-inputs" select="$inputs[trigger][not(trigger/@action = $pressed/@name)][count(ancestor::state[1] | $dice-state) != count($dice-state)]" />
  <xsl:variable name="press-inputs" select="$inputs[not(trigger) or trigger/@action = $pressed/@name]" />
  <xsl:variable name="held-list">
    <xsl:for-each select="$held-inputs/@button | $held-inputs/button">
      <b><xsl:call-template name="button-of" /></b>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="held-keys" select="exsl:node-set($held-list)/b[not(. = preceding-sibling::b)][not(starts-with(., 'pad'))]" />
  <xsl:variable name="held-pads" select="exsl:node-set($held-list)/b[not(. = preceding-sibling::b)][starts-with(., 'pad')]" />
  <xsl:variable name="held-buttons" select="$held-keys | $held-pads" />
  <xsl:variable name="all-list">
    <xsl:for-each select="$inputs/@button | $inputs/button">
      <b><xsl:call-template name="button-of" /></b>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="uses-pads" select="boolean(exsl:node-set($all-list)/b[starts-with(., 'pad')])" />
  <!-- cells meeting on a slant too: touching() -->
  <xsl:variable name="touching" select="boolean($map-lists//*[self::count or self::trigger]/around[not(*)])" />
  <!-- mouse buttons pressed: click() -->
  <xsl:variable name="uses-clicks" select="boolean(exsl:node-set($all-list)/b[starts-with(., 'mouse.')])" />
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
  <!-- what has a start function: a thing with a record, numbers drawn at
       random or a reset, and every grid; a plain record starts as it is
       declared ({}) -->
  <xsl:variable name="started" select="($things | $records)[not(@name = $kept/@name)]
      [(count(. | $things) = count($things) and count(. | $records) = count($records)) or .//random or @name = $reset-names] | $grids | $squads | $member-lists" />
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
  <xsl:variable name="uses-random" select="boolean($randoms or $free-spawns or $chase-hunters/timers/timer/wander)" />
  <!-- the played screen's timers that go off once: each a countdown still to go, or none -->
  <xsl:variable name="once-timers" select="$state-timers[after]" />
  <xsl:variable name="deflects" select="$played//deflect" />
  <xsl:variable name="sounds" select="/game/sounds/sound" />
  <xsl:variable name="uses-people" select="boolean(//people or $computer)" />
  <xsl:variable name="uses-sign" select="boolean($everything//sign | $crawl-pieces//sign | $crawlers//sign)" />
  <!-- turning to chase or aim at another: wayTo(), wayToNearest() -->
  <xsl:variable name="steering" select="($everything | $squads | $crowds | $crowds/group | $fired)/timers/timer/*[self::chase or self::aim]" />
  <!-- what is fired with a timer once after a while, each its own -->
  <xsl:variable name="fired-once" select="$fired[timers/timer/after]" />
  <xsl:variable name="steered-headings" select="$steering[ancestor::*[heading]]" />
  <!-- sounds that loop while a key is held (Tank Duel's engines): heard(Sound::Engine) -->
  <xsl:variable name="looped" select="/game/sounds/sound[loop][@name = //action/play/@sound]" />
  <xsl:variable name="thrusts" select="boolean($things/actions/action/thrust | $things/parent::group/actions/action/thrust)" />
  <xsl:variable name="uses-angles" select="boolean($everything//sine | $everything//cosine | $deflects | $turners//fire | $turners/parent::group//fire | $grippers) or $thrusts" />
  <xsl:variable name="touch-bounces" select="$played/objects/object[count(. | $rollers | $runners) != count($rollers | $runners)]/collisions/collision[not(@edge)]/bounce | $member-lists/collisions/collision[not(@edge)]/bounce | $table-owners/parent::group/collisions/collision[not(@edge)]/bounce" />
  <!-- bounces that keep a share of the speed (Speedway's barriers): bounce(car, wall, 0.4f) -->
  <xsl:variable name="bounce-shares" select="$touch-bounces[normalize-space(.) != ''][not(../@class = $courses/@class)][count(. | $round-bounces) != count($round-bounces)]" />
  <!-- a round thing's bounces off round ones: bounceOff(ball, awayFrom(post, ball), 1.3f) -->
  <xsl:variable name="round-bounces" select="$played/objects/object[sprite/circle][count(. | $rollers) != count($rollers)]/collisions/collision[not(@edge)][@class = ($scene-lists | $things)[sprite/circle]/@class]/bounce" />
  <!-- the mouse, or pad 1's stick, steering a thing across: mouse() -->
  <xsl:variable name="mouse-input" select="$states/inputs//input[@axis = 'mouse.x' or @axis = 'pad1.x'][not(trigger/@object = $map-pieces/@name)]" />
  <!-- the mouse pointing a piece of a map to a cell: mouse(at) -->
  <xsl:variable name="pointing" select="$states/inputs//input[@axis = 'mouse.x' or @axis = 'mouse.y'][trigger/@object = $map-pieces/@name]" />
  <xsl:variable name="stick-input" select="$mouse-input[@axis = 'pad1.x']" />
  <!-- the actions rules run, each a function of the game's -->
  <xsl:variable name="called" select="($everything | $kinded-grids)/actions/action[count(. | $pressed | $dice-actions) != count($pressed | $dice-actions)][@name = //trigger[not(parent::input)]/@action]" />

  <!-- source/<game>.h -->
  <xsl:template name="header-file">
    <xsl:call-template name="header"><xsl:with-param name="file" select="concat($name, '.h')" /></xsl:call-template>
    <xsl:value-of select="concat('//&#10;// ', $title, ': its numbers, its things and its rules. main.cpp draws it')" />
    <xsl:if test="$sounds"> and plays its sounds</xsl:if>
    <xsl:text>.&#10;
#pragma once

#include &lt;SFML/System/Vector2.hpp&gt;
#include &lt;SFML/Window/Keyboard.hpp&gt;
</xsl:text>
    <xsl:if test="$uses-clicks"><xsl:text>#include &lt;SFML/Window/Mouse.hpp&gt;&#10;</xsl:text></xsl:if>
    <xsl:if test="$uses-random or $kept or $screens or $sounds or $grids or $pictures or $fired or $scenes or $cell-maps or $once-timers or $member-lists">
      <xsl:text>&#10;</xsl:text>
      <xsl:if test="$dice-state"><xsl:text>#include &lt;array&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$shaped or $scattered"><xsl:text>#include &lt;cmath&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$scenes"><xsl:text>#include &lt;cstddef&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$chase-maps"><xsl:text>#include &lt;functional&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$free-spawns or $once-timers or $walkers or $swarm-paths or $chase-maps"><xsl:text>#include &lt;optional&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$uses-random"><xsl:text>#include &lt;random&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$kept or $pictures or $cell-maps or $ground-maps"><xsl:text>#include &lt;string&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$screens or $sounds or $grids or $pictures or $fired or $cell-maps or $member-lists or $flown or $walkers"><xsl:text>#include &lt;vector&gt;&#10;</xsl:text></xsl:if>
    </xsl:if>
    <xsl:text>&#10;namespace </xsl:text>
    <xsl:call-template name="namespace-name" />
    <xsl:text>
{
	constexpr float windowWidth = </xsl:text>
    <xsl:call-template name="value"><xsl:with-param name="node" select="window/width" /></xsl:call-template>
    <xsl:text>;&#10;&#9;constexpr float windowHeight = </xsl:text>
    <xsl:call-template name="value"><xsl:with-param name="node" select="window/height" /></xsl:call-template>
    <xsl:text>;&#10;</xsl:text>
    <xsl:if test="window/scale">
      <xsl:text>&#9;constexpr float windowScale = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="window/scale" /></xsl:call-template>
      <xsl:text>; // shown this many times as big&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="constants" />
    <xsl:if test="$screens or $sounds">
      <xsl:text>&#10;</xsl:text>
      <xsl:if test="$screens">
        <xsl:text>&#9;enum class Screen { </xsl:text>
        <xsl:for-each select="$states">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text> };&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$sounds">
        <xsl:text>&#9;enum class Sound { </xsl:text>
        <xsl:for-each select="$sounds">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text> };&#10;</xsl:text>
      </xsl:if>
      <xsl:call-template name="room-enum" />
    </xsl:if>
    <xsl:text>
	// Something on the screen: where it is, how it moves, how big it is.
	struct Thing
	{
		sf::Vector2f position;
		sf::Vector2f velocity;
		sf::Vector2f size;
</xsl:text>
    <xsl:call-template name="room-thing-fields" />
    <xsl:text>	};
</xsl:text>
    <xsl:for-each select="$pictures">
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' picture, a row a line: lit where it is not a dot.&#10;&#9;inline const std::vector&lt;std::string&gt; ')" />
      <xsl:call-template name="picture-name" />
      <xsl:text>{</xsl:text>
      <xsl:for-each select="row">
        <xsl:if test="position() &gt; 1">,</xsl:if>
        <xsl:value-of select="concat(' &quot;', normalize-space(.), '&quot;')" />
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="flipped-pictures" />
    <xsl:if test="$cell-maps"><xsl:call-template name="map-constants" /></xsl:if>
    <xsl:call-template name="crowd-constants" />
    <xsl:call-template name="stack-constants" />
    <xsl:call-template name="swarm-constants" />
    <xsl:call-template name="school-constants" />
    <xsl:call-template name="chase-constants" />
    <xsl:call-template name="sky-constants" />
    <xsl:call-template name="ranked-constants" />
    <xsl:call-template name="track-constants" />
    <xsl:for-each select="$squads[generate-id() = $squad-types[not(. = preceding-sibling::s)]/@id]">
      <xsl:call-template name="squad-record" />
    </xsl:for-each>
    <!-- the records the scenes' table names, before it -->
    <xsl:for-each select="$scene-looked"><xsl:call-template name="record" /></xsl:for-each>
    <xsl:call-template name="course-constants" />
    <xsl:call-template name="shape-constants" />
    <xsl:call-template name="drift-constants" />
    <xsl:if test="$crawlers"><xsl:call-template name="crawl-record" /></xsl:if>
    <xsl:if test="$dice-state"><xsl:call-template name="dice-records" /></xsl:if>
    <xsl:if test="$tabled-scenes"><xsl:call-template name="scene-table" /></xsl:if>
    <xsl:for-each select="($records[not(self::member) or not(preceding-sibling::member[count(. | $records) = count($records)])][not(@class = preceding::object[count(. | $classed) = count($classed)]/@class and count(. | $classed) = count($classed))][not(not(@class) and @piece = preceding::object[count(. | $classed) = count($classed)]/@piece and count(. | $classed) = count($classed))] | $grids)[count(. | $scene-looked) != count($scene-looked)]">
      <xsl:choose>
        <xsl:when test="self::group"><xsl:call-template name="grid-record" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="record" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$record-lists">
      <xsl:call-template name="map-list-record" />
    </xsl:for-each>
    <xsl:for-each select="$member-lists">
      <xsl:variable name="type"><xsl:call-template name="cell-type" /></xsl:variable>
      <xsl:if test="$type != 'Thing'"><xsl:call-template name="list-record" /></xsl:if>
    </xsl:for-each>
    <xsl:for-each select="$goers">
      <xsl:call-template name="goer-record" />
    </xsl:for-each>
    <xsl:for-each select="$chain-lists">
      <xsl:call-template name="chain-record" />
    </xsl:for-each>
    <xsl:if test="$undoes"><xsl:call-template name="moment-record" /></xsl:if>
    <xsl:for-each select="$fallers"><xsl:call-template name="faller-record" /></xsl:for-each>
    <xsl:for-each select="$fired[count(. | $fallers) != count($fallers)]">
      <xsl:variable name="type"><xsl:call-template name="fired-type" /></xsl:variable>
      <xsl:if test="$type != 'Thing'">
        <xsl:choose>
          <xsl:when test="@name = //spawn/@object"><xsl:value-of select="concat('&#10;&#9;// A ', @name, ' while it shows.&#10;&#9;struct ', $type, ' : Thing&#10;&#9;{&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('&#10;&#9;// A ', @name, ' in flight.&#10;&#9;struct ', $type, ' : Thing&#10;&#9;{&#10;')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="animation">
          <xsl:text>&#9;&#9;float age{ 0 }; // how long, for the picture it shows&#10;</xsl:text>
        </xsl:if>
        <xsl:if test="//spawn[@object = current()/@name]/acceleration">
          <xsl:text>&#9;&#9;sf::Vector2f acceleration; // how its velocity changes, a second&#10;</xsl:text>
        </xsl:if>
        <xsl:for-each select="timers/timer[after]">
          <xsl:text>&#9;&#9;float </xsl:text>
          <xsl:call-template name="timer-name" />
          <xsl:text>{ </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="after" /><xsl:with-param name="self" select="../.." /></xsl:call-template>
          <xsl:text> }; // till it goes off, once&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;};&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:if test="$uses-pads">
      <xsl:text>
	// A game pad's buttons, named for an Xbox pad's.
	enum class PadButton { A, B, X, Y, LB, RB, Back, Start, Up, Down, Left, Right };
</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#10;&#9;class ', $class, '&#10;&#9;{&#10;&#9;public:&#10;')" />
    <xsl:choose>
      <xsl:when test="$uses-random">
        <xsl:value-of select="concat('&#9;&#9;explicit ', $class, '(unsigned seed = std::random_device{}());&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#9;&#9;', $class, '();&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$kept">
      <xsl:text>
		// What is kept from one game to the next: read from this file, and
		// written to it by keep().
		void keepIn(const std::string&amp; file);
		void keep() const;
</xsl:text>
    </xsl:if>
    <xsl:text>&#10;&#9;&#9;void key(sf::Keyboard::Key key, bool pressed);&#10;</xsl:text>
    <xsl:if test="$uses-pads">
      <xsl:text>&#9;&#9;void pad(unsigned pad, PadButton button, bool pressed);&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$uses-clicks">
      <xsl:text>&#9;&#9;void click(sf::Mouse::Button button, bool pressed);&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$mouse-input">
      <xsl:text>&#9;&#9;void mouse(float x);&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$pointing">
      <xsl:text>&#9;&#9;void mouse(sf::Vector2f at);&#10;</xsl:text>
    </xsl:if>
    <xsl:text>&#9;&#9;void frame(float elapsed);&#10;</xsl:text>
    <xsl:if test="$screens or $sounds or $scenes">
      <xsl:text>&#10;</xsl:text>
      <xsl:if test="$screens"><xsl:text>&#9;&#9;Screen screen() const { return screens.back(); }&#10;</xsl:text></xsl:if>
      <xsl:if test="$tabled-scenes">
        <xsl:value-of select="concat('&#9;&#9;const ', $scene-type, '&amp; ', $scene-one, '() const { return ', $scene-list, '[', $scene-at, ']; }&#10;')" />
      </xsl:if>
      <xsl:if test="$sounds">
        <xsl:text>		// The sounds asked for since the last time.
		std::vector&lt;Sound&gt; takeSounds();
</xsl:text>
        <xsl:for-each select="$looped">
          <xsl:value-of select="concat('&#9;&#9;// Whether the ', @name, ' sounds: a key that plays it held.&#10;&#9;&#9;bool ')" />
          <xsl:call-template name="sounding-name" />
          <xsl:text>() const;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="$rule-looped">
          <xsl:text>&#9;&#9;bool </xsl:text>
          <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' on')" /></xsl:call-template>
          <xsl:value-of select="concat('{ false }; // the ', @name, ' going round, from a rule till silenced&#10;')" />
        </xsl:for-each>
      </xsl:if>
    </xsl:if>
    <xsl:text>&#10;</xsl:text>
    <xsl:if test="$uses-people"><xsl:text>&#9;&#9;int people{ 1 };&#10;</xsl:text></xsl:if>
    <xsl:call-template name="room-public" />
    <xsl:call-template name="light-public" />
    <xsl:for-each select="$everything[count(. | $things | $records) = count($things | $records)] | $grids | $squads | $member-lists">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:choose>
        <xsl:when test="self::group">
          <xsl:text>std::vector&lt;</xsl:text>
          <xsl:call-template name="cell-type" />
          <xsl:text>&gt;</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="type-name" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text> </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>;&#10;</xsl:text>
      <xsl:if test="count(. | $revealed-grids) = count($revealed-grids)">
        <xsl:text>&#9;&#9;std::vector&lt;</xsl:text>
        <xsl:call-template name="cell-type" />
        <xsl:text>&gt; </xsl:text>
        <xsl:call-template name="out-name" />
        <xsl:choose>
          <xsl:when test="waiting"><xsl:value-of select="concat('; // ', @name, ' waiting, a cell at a time, until revealed&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('; // ', @name, ' out of play, until revealed&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
    </xsl:for-each>
    <xsl:call-template name="course-members" />
    <xsl:call-template name="crowd-members" />
    <xsl:call-template name="stack-members" />
    <xsl:call-template name="swarm-members" />
    <xsl:call-template name="school-members" />
    <xsl:call-template name="chase-members" />
    <xsl:call-template name="drift-members" />
    <xsl:if test="$crawlers"><xsl:call-template name="crawl-lists" /></xsl:if>
    <xsl:if test="$dice-state"><xsl:call-template name="dice-members" /></xsl:if>
    <xsl:call-template name="sky-members" />
    <xsl:call-template name="ranked-members" />
    <xsl:call-template name="turn-members" />
    <xsl:call-template name="scattered-members" />
    <xsl:call-template name="map-members" />
    <xsl:for-each select="$fired">
      <xsl:text>&#9;&#9;std::vector&lt;</xsl:text>
      <xsl:call-template name="fired-type" />
      <xsl:text>&gt; </xsl:text>
      <xsl:call-template name="fired-list-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$marching">
      <xsl:text>&#9;&#9;int </xsl:text>
      <xsl:call-template name="cell-name" />
      <xsl:value-of select="concat('Frame{ 0 }; // which of their ', count(animation/frame), ' pictures the ', @name, ' show&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$timed-screens">
      <xsl:text>&#9;&#9;float </xsl:text>
      <xsl:call-template name="screen-time" />
      <xsl:value-of select="concat('{ 0 }; // how long the ', @name, ' screen has been on top&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$once-tests">
      <xsl:variable name="once"><xsl:call-template name="once-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;bool ', $once, 'Held{ false }; // whether its test held last frame&#10;&#9;&#9;bool ', $once, 'Due{ false }; // it has started (or ended) holding, its turn to come&#10;')" />
    </xsl:for-each>
    <xsl:variable name="private">
      <xsl:if test="$screens or $sounds or $kept or $scenes or $state-timers or $marching or $undoes or $animated-squads or $animated-grids or $ground-maps/group/timers">
        <part>
          <xsl:if test="$screens">
            <xsl:text>&#9;&#9;std::vector&lt;Screen&gt; screens{ </xsl:text>
            <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$states[1]/@name" /></xsl:call-template>
            <xsl:text> };&#10;</xsl:text>
          </xsl:if>
          <xsl:if test="$sounds"><xsl:text>&#9;&#9;std::vector&lt;Sound&gt; sounds;&#10;</xsl:text></xsl:if>
          <xsl:if test="$kept"><xsl:text>&#9;&#9;std::string keptFile;&#10;</xsl:text></xsl:if>
          <xsl:if test="$tabled-scenes"><xsl:value-of select="concat('&#9;&#9;std::size_t ', $scene-at, '{ 0 };&#10;')" /></xsl:if>
          <xsl:if test="$undoes"><xsl:text>&#9;&#9;std::vector&lt;Moment&gt; history; // before each move, the last last&#10;</xsl:text></xsl:if>
          <xsl:for-each select="$state-timers">
            <xsl:choose>
              <xsl:when test="after"><xsl:text>&#9;&#9;std::optional&lt;float&gt; </xsl:text></xsl:when>
              <xsl:otherwise><xsl:text>&#9;&#9;float </xsl:text></xsl:otherwise>
            </xsl:choose>
            <xsl:call-template name="timer-name" />
            <xsl:choose>
              <xsl:when test="after"><xsl:text>; // until it goes off, once&#10;</xsl:text></xsl:when>
              <xsl:otherwise><xsl:text>{ 0 };&#10;</xsl:text></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
          <xsl:if test="$scene-once-timers">
            <xsl:value-of select="concat('&#9;&#9;float ', $scene-time, '{ 0 }; // how long the ', $scene-word, ' has gone on&#10;')" />
          </xsl:if>
          <xsl:for-each select="$scene-timers">
            <xsl:text>&#9;&#9;float </xsl:text>
            <xsl:call-template name="timer-name" />
            <xsl:value-of select="concat('{ 0 }; // the ', $scene-word, $quote, 's ', @name, ' timer&#10;')" />
          </xsl:for-each>
          <xsl:call-template name="wall-timer-fields" />
          <xsl:for-each select="$animated-squads | $animated-grids">
            <xsl:text>&#9;&#9;float </xsl:text>
            <xsl:call-template name="squad-picture-timer" />
            <xsl:value-of select="concat('{ 0 }; // until the ', substring(concat(../../@name, $quote, 's '), 1, number(count(. | $scene-squads) = count($scene-squads)) * 99), @name, ' show their next picture&#10;')" />
          </xsl:for-each>
          <xsl:for-each select="$marching">
            <xsl:text>&#9;&#9;float </xsl:text>
            <xsl:call-template name="cell-name" />
            <xsl:value-of select="concat('Time{ 0 }; // since the ', @name, ' last stepped&#10;')" />
          </xsl:for-each>
        </part>
      </xsl:if>
      <xsl:call-template name="room-private" />
      <xsl:call-template name="crowd-private" />
      <xsl:if test="$grounds"><part><xsl:call-template name="ground-private" /></part></xsl:if>
      <xsl:if test="$stacks"><part><xsl:call-template name="stack-private" /></part></xsl:if>
      <xsl:if test="$swarms"><part><xsl:call-template name="swarm-private" /></part></xsl:if>
      <xsl:if test="$schools/actions/action"><part><xsl:call-template name="school-private" /></part></xsl:if>
      <xsl:if test="$chase-maps"><part><xsl:call-template name="chase-private" /></part></xsl:if>
      <xsl:if test="$drift-sizes"><part><xsl:call-template name="drift-private" /></part></xsl:if>
      <xsl:if test="$rollers"><part><xsl:call-template name="flipper-private" /></part></xsl:if>
      <xsl:if test="$fallers/actions/action"><part><xsl:call-template name="faller-private" /></part></xsl:if>
      <xsl:if test="$crawlers"><part><xsl:call-template name="crawl-private" /></part></xsl:if>
      <xsl:if test="$dice-state"><part><xsl:call-template name="dice-private" /></part></xsl:if>
      <xsl:if test="$skies"><part><xsl:call-template name="sky-private" /></part></xsl:if>
      <xsl:if test="//input/rank"><part><xsl:call-template name="ranked-private" /></part></xsl:if>
      <xsl:if test="$alternates or $turn-takers"><part><xsl:call-template name="turn-private" /></part></xsl:if>
      <xsl:call-template name="maze-private" />
      <xsl:if test="$uses-random">
        <part>
          <xsl:text>		std::mt19937 random;&#10;</xsl:text>
          <xsl:if test="$randoms"><xsl:text>		float between(float min, float max);&#10;</xsl:text></xsl:if>
        </part>
      </xsl:if>
      <xsl:if test="$held-buttons">
        <part>
          <xsl:for-each select="$held-keys | $held-pads[not($held-keys)]">
            <xsl:text>&#9;&#9;bool </xsl:text>
            <xsl:call-template name="held-name"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
            <xsl:text>{ false };&#10;</xsl:text>
          </xsl:for-each>
          <xsl:for-each select="$held-pads[$held-keys]">
            <xsl:text>&#9;&#9;bool </xsl:text>
            <xsl:call-template name="held-name"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
            <xsl:text>{ false };&#10;</xsl:text>
          </xsl:for-each>
        </part>
      </xsl:if>
      <xsl:if test="$new-game or $started or $computer or $called or $scenes or $pressed or $holed or $cell-maps">
        <part>
          <xsl:if test="$new-game"><xsl:text>&#9;&#9;void newGame();&#10;</xsl:text></xsl:if>
          <xsl:if test="$tabled-scenes"><xsl:value-of select="concat('&#9;&#9;void ', $scene-start, '(std::size_t at);&#10;')" /></xsl:if>
          <xsl:for-each select="$started">
            <xsl:text>&#9;&#9;void </xsl:text>
            <xsl:call-template name="start-name" />
            <xsl:text>();&#10;</xsl:text>
            <xsl:if test="count(. | $loose-grids | $parted-squads) = count($loose-grids | $parted-squads)">
              <xsl:text>&#9;&#9;void </xsl:text>
              <xsl:call-template name="cell-start-name" />
              <xsl:text>(</xsl:text>
              <xsl:call-template name="cell-type" />
              <xsl:text>&amp; </xsl:text>
              <xsl:call-template name="cell-name" />
              <xsl:text>);&#10;</xsl:text>
            </xsl:if>
            <xsl:if test="count(. | $laned-squads) = count($laned-squads)">
              <xsl:text>&#9;&#9;void </xsl:text>
              <xsl:call-template name="reveal-name" />
              <xsl:text>(</xsl:text>
              <xsl:call-template name="record-name" />
              <xsl:text>::Lane lane);&#10;</xsl:text>
            </xsl:if>
            <xsl:if test="self::group[group][count(. | $squads) != count($squads)]">
              <xsl:text>&#9;&#9;void </xsl:text>
              <xsl:call-template name="add-name" />
              <xsl:text>(</xsl:text>
              <xsl:call-template name="add-parameters" />
              <xsl:text>);&#10;</xsl:text>
            </xsl:if>
          </xsl:for-each>
          <xsl:call-template name="map-declarations" />
          <xsl:if test="$undoes"><xsl:text>&#9;&#9;void undo();&#10;</xsl:text></xsl:if>
          <xsl:for-each select="$called[count(../.. | $classed) != count($classed) or count(../.. | $classed-first) = count($classed-first)]">
            <xsl:text>&#9;&#9;void </xsl:text>
            <xsl:call-template name="action-name"><xsl:with-param name="action" select="@name" /></xsl:call-template>
            <xsl:text>(</xsl:text>
            <xsl:if test="count(../.. | $classed) = count($classed)"><xsl:call-template name="pressed-parameter" /></xsl:if>
            <xsl:text>);&#10;</xsl:text>
          </xsl:for-each>
          <xsl:for-each select="$pressed[count(../.. | $classed) != count($classed) or count(../.. | $classed-first) = count($classed-first)]">
            <xsl:text>&#9;&#9;void </xsl:text>
            <xsl:call-template name="action-name"><xsl:with-param name="action" select="@name" /></xsl:call-template>
            <xsl:text>(</xsl:text>
            <xsl:call-template name="pressed-parameter" />
            <xsl:text>);&#10;</xsl:text>
          </xsl:for-each>
          <xsl:for-each select="$holed">
            <xsl:text>&#9;&#9;void cutHole(</xsl:text>
            <xsl:call-template name="cell-type" />
            <xsl:text>&amp; </xsl:text>
            <xsl:call-template name="cell-name" />
            <xsl:text>, const Thing&amp; other, float radius, float rough);&#10;</xsl:text>
          </xsl:for-each>
          <xsl:if test="$computer and not($dice-state)">
            <xsl:text>&#9;&#9;void computerHolds(</xsl:text>
            <xsl:call-template name="computer-parameters" />
            <xsl:text>) const;&#10;</xsl:text>
          </xsl:if>
        </part>
      </xsl:if>
    </xsl:variable>
    <xsl:if test="exsl:node-set($private)/part">
      <xsl:text>&#10;&#9;private:&#10;</xsl:text>
      <xsl:for-each select="exsl:node-set($private)/part">
        <xsl:if test="position() &gt; 1"><xsl:text>&#10;</xsl:text></xsl:if>
        <xsl:value-of select="." />
      </xsl:for-each>
    </xsl:if>
    <xsl:text>	};
}
</xsl:text>
  </xsl:template>

  <!-- The game's <variables> and the objects' that nothing changes, each a
       constant: those the game reads. -->
  <xsl:template name="constants">
    <xsl:variable name="written">
      <xsl:for-each select="/game/variables/variable">
        <xsl:variable name="named" select="@name" />
        <xsl:variable name="uses" select="//*[not(*[not(self::search)])][normalize-space(.) = $named][count(. | current()) != 1]" />
        <xsl:if test="$uses">
          <!-- a whole number met only by whole numbers of things in tests: an int -->
          <xsl:variable name="unwhole">
            <xsl:for-each select="$uses">
              <xsl:variable name="test" select="parent::condition[@object and @variable][count(current() | atleast | atmost | above | below | equal | unequal) = count(atleast | atmost | above | below | equal | unequal)]" />
              <xsl:variable name="type"><xsl:for-each select="($everything[@name = $test/@object]/variables/variable | $everything[@name = $test/@object]/parent::group/variables/variable)[@name = $test/@variable][1]"><xsl:call-template name="variable-type" /></xsl:for-each></xsl:variable>
              <xsl:if test="$type != 'int'">x</xsl:if>
            </xsl:for-each>
          </xsl:variable>
          <xsl:choose>
            <xsl:when test="$unwhole = '' and floor(number(.)) = number(.)"><xsl:text>&#9;constexpr int </xsl:text></xsl:when>
            <xsl:otherwise><xsl:text>&#9;constexpr float </xsl:text></xsl:otherwise>
          </xsl:choose>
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
          <xsl:text>&#9;constexpr float </xsl:text>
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

  <!-- struct Ball : Thing { int hits{ 0 }; }: a record, its looks and its
       live variables, starting as the file says. -->
  <xsl:template name="record">
    <xsl:variable name="object" select="." />
    <xsl:variable name="looks" select="sprite[@name]" />
    <xsl:text>&#10;&#9;struct </xsl:text>
    <xsl:call-template name="record-name" />
    <xsl:if test="count(. | $things) = count($things) and count(. | $word-things) != count($word-things)"> : Thing</xsl:if>
    <xsl:text>&#10;&#9;{&#10;</xsl:text>
    <xsl:if test="count(. | $thrusters) = count($thrusters)">
<xsl:variable name="beat" select="number(animation/seconds)" />
      <xsl:text>&#9;&#9;bool thrusting{ false }; // its engine firing this frame&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;// its flame, flickering while it thrusts&#10;&#9;&#9;bool flameShows() const { return thrusting &amp;&amp; std::fmod(age, ', 2 * $beat, substring('f', 1, number(2 * $beat != floor(2 * $beat))), ') &lt; ', $beat, substring('f', 1, number($beat != floor($beat))), '; }&#10;')" />
    </xsl:if>
    <xsl:call-template name="runner-fields" />
    <xsl:call-template name="restyle-fields" />
    <xsl:if test="count(sprite) &gt; 1 and count(. | $thrusters) != count($thrusters) and count(. | $runners) != count($runners)">
      <xsl:text>&#9;&#9;enum class Look { </xsl:text>
      <!-- a thing that poses: its first look, then each pose -->
      <xsl:for-each select="sprite[not(count(current() | $posing) = count($posing) and position() &gt; 1)][count(current() | $looping-looks) != count($looping-looks)] | animation[count(current() | $posing | $looping-looks) = count($posing | $looping-looks)]">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;Look look{ Look::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="(animation[count(current() | $looping-looks) = count($looping-looks)] | sprite[count(current() | $looping-looks) != count($looping-looks)])[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $returners) = count($returners) and count(. | $word-things) != count($word-things)">
      <xsl:text>&#9;&#9;sf::Vector2f start;&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $dying) = count($dying) and not($rooms and count(. | $things) = count($things))">
      <xsl:text>&#9;&#9;bool inPlay{ true };&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="room-record-fields" />
    <xsl:call-template name="ground-fields" />
    <xsl:call-template name="light-fields" />
    <xsl:choose>
      <xsl:when test="heading/@update = 'live'">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="worked"><xsl:call-template name="value"><xsl:with-param name="node" select="heading" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
        <xsl:text>&#9;&#9;// degrees clockwise from straight up, worked out from its own numbers&#10;&#9;&#9;float heading() const { return </xsl:text>
        <xsl:call-template name="replace"><xsl:with-param name="text" select="$worked" /><xsl:with-param name="from" select="concat($named, '.')" /><xsl:with-param name="to" select="''" /></xsl:call-template>
        <xsl:text>; }&#10;</xsl:text>
      </xsl:when>
      <xsl:when test="count(. | $turners) = count($turners) and $headings-change">
        <xsl:text>&#9;&#9;float heading{ 0 }; // degrees clockwise from straight up&#10;</xsl:text>
      </xsl:when>
    </xsl:choose>
    <xsl:call-template name="follower-fields" />
    <xsl:call-template name="flipper-fields" />
    <xsl:for-each select="animation[count(. | $timed-looks) = count($timed-looks)]">
      <xsl:text>&#9;&#9;float </xsl:text>
      <xsl:call-template name="timed-look-name" />
      <xsl:value-of select="concat('{ 0 }; // how long the ', @name, ' look has left&#10;')" />
    </xsl:for-each>
    <xsl:if test="timers/timer/aim or (count(. | $classed) = count($classed) and $classed[@class = current()/@class]/timers/timer/aim)">
      <xsl:text>&#9;&#9;sf::Vector2f aim{ 0, -1 }; // the way what it fires goes&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $facers) = count($facers)">
      <xsl:text>&#9;&#9;sf::Vector2f facing{ </xsl:text>
      <xsl:call-template name="facing-way" />
      <xsl:text> }; // the way it last moved, what it fires goes that way&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $fliers) = count($fliers)">
      <xsl:text>&#9;&#9;sf::Vector2f hop; // the hop under way, the whole of it&#10;</xsl:text>
      <xsl:text>&#9;&#9;float airTime{ 0 }; // how long until it lands, touching nothing till then&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $arcing) = count($arcing)">
      <xsl:text>&#9;&#9;float altitude{ 0 }; // how high it is drawn over its way&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $stack-meeters) = count($stack-meeters)">
      <xsl:text>&#9;&#9;sf::Vector2f metAt; // where it last met the pieces under it&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $mirrorers) = count($mirrorers)">
      <xsl:value-of select="concat('&#9;&#9;bool mirrored{ ', normalize-space(mirror) = 'right', ' }; // drawn the other way round, as it last went ', normalize-space(mirror), '&#10;')" />
    </xsl:if>
    <xsl:if test="acceleration">
      <xsl:text>&#9;&#9;sf::Vector2f pull; // how much faster it goes each second, that way&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $footed) = count($footed)">
      <xsl:text>&#9;&#9;bool grounded{ false }; // standing on something&#10;</xsl:text>
      <xsl:text>&#9;&#9;bool jumping{ false }; // in a jump: its way across kept till it lands&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $climbers) = count($climbers)">
      <xsl:text>&#9;&#9;bool climbing{ false }; // on a ladder, nothing pulling it&#10;</xsl:text>
      <xsl:text>&#9;&#9;float climb{ 0 }; // how fast the keys held climb it, down from up&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="altitude">
      <xsl:text>&#9;&#9;float altitude{ 0 }; // how high it is over the ground&#10;</xsl:text>
      <xsl:text>&#9;&#9;float rise{ 0 }; // how fast it goes up&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $aging) = count($aging)">
      <xsl:text>&#9;&#9;float age{ 0 }; // how long, for the picture it shows&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="variables/variable | parent::group/variables/variable">
      <xsl:variable name="kind"><xsl:call-template name="variable-kind" /></xsl:variable>
      <xsl:if test="$kind = 'live'">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:call-template name="variable-type" />
        <xsl:text> </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>{ </xsl:text>
        <xsl:if test="normalize-space(.) = @name and /game/variables/variable[@name = current()/@name]">
          <xsl:call-template name="namespace-name" />
          <xsl:text>::</xsl:text>
        </xsl:if>
        <xsl:choose>
          <xsl:when test=".//random">0</xsl:when>
          <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$object" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
        <xsl:text> };&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:for-each select="timers/timer[not(follow)][not(../../maze)][not(normalize-space(after) = '0' and count(*) = 2 and become[@style][not(@object or @sprite)])]">
      <xsl:text>&#9;&#9;float </xsl:text>
      <xsl:call-template name="timer-name" />
      <xsl:text>{ 0 };&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;};&#10;</xsl:text>
  </xsl:template>

  <!-- int for a count (whole numbers in and whole numbers added), else float. -->
  <xsl:template name="variable-type">
    <xsl:param name="copying" select="true()" />
    <xsl:variable name="owner" select="../.." />
    <xsl:variable name="named" select="@name" />
    <xsl:variable name="changes" select="//*[self::set or self::inc or self::dec][substring-after(@variable, '.') = $named and (substring-before(@variable, '.') = $owner/@name or substring-before(@variable, '.') = $owner/member/@name)]" />
    <!-- given another's number: of that one's type -->
    <xsl:variable name="copied" select="//copy[@into = concat($owner/@name, '.', $named)][1]/@variable" />
    <xsl:variable name="source" select="$everything[@name = substring-before($copied, '.')]/variables/variable[@name = substring-after($copied, '.')]" />
    <xsl:choose>
      <!-- (once: two copied back and forth are each their own) -->
      <xsl:when test="$source and $copying"><xsl:for-each select="$source"><xsl:call-template name="variable-type"><xsl:with-param name="copying" select="false()" /></xsl:call-template></xsl:for-each></xsl:when>
      <!-- read by a heading worked out live, in degrees: a float -->
      <xsl:when test="$owner/heading[@update = 'live']//self[normalize-space(.) = $named]">float</xsl:when>
      <!-- given another of its own: of that one's type -->
      <xsl:when test="$copying and $owner/actions/action/set[@variable = $named][count(*) = 1]/self[$owner/variables/variable/@name = normalize-space(.)]">
        <xsl:for-each select="$owner/variables/variable[@name = normalize-space($owner/actions/action/set[@variable = $named][count(*) = 1]/self)][1]"><xsl:call-template name="variable-type"><xsl:with-param name="copying" select="false()" /></xsl:call-template></xsl:for-each>
      </xsl:when>
      <!-- added to by the time a key is held: a float -->
      <xsl:when test="($changes | $owner/actions/action/*[self::inc or self::dec][@variable = $named])[self::inc or self::dec][ancestor::action[1]/@name = //input[@on = 'hold']/trigger[@object = $owner/@name or @object = $owner/member/@name]/@action]">float</xsl:when>
      <xsl:when test="not(*) and floor(number(.)) = number(.) and not($changes[*[not(self::self)] or (not(*) and normalize-space(.) != '' and floor(number(.)) != number(.) and not(contains($whole-scene-numbers, concat('|', normalize-space(.), '|'))))])">int</xsl:when>
      <!-- changed by sums of whole numbers: fuel.level * 10, the fuel's whole seconds, pod.worth -->
      <xsl:when test="not(*) and floor(number(.)) = number(.) and not($changes[self or (not(*) and normalize-space(.) != '' and string(number(.)) != 'NaN' and floor(number(.)) != number(.) and not(contains($whole-scene-numbers, concat('|', normalize-space(.), '|'))))])">
        <xsl:variable name="unwhole">
          <xsl:for-each select="$changes[* or (normalize-space(.) != '' and string(number(.)) = 'NaN')]">
            <xsl:variable name="whole"><xsl:call-template name="whole-value"><xsl:with-param name="node" select="." /><xsl:with-param name="itself" select="string(@variable)" /></xsl:call-template></xsl:variable>
            <xsl:if test="$whole != 'yes'">x</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="$unwhole = ''">int</xsl:when>
          <xsl:otherwise>float</xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise>float</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- 'yes' when a value is a whole number: a whole number, a scene's
       whole number, an object's timer's whole seconds left, the variable
       itself it is given to, another's whole number only ever changed by
       whole numbers, or a sum, difference, product, smallest or largest of
       them. -->
  <xsl:template name="whole-value">
    <xsl:param name="node" />
    <xsl:param name="itself" select="''" />
    <xsl:variable name="tag" select="$node/*[1]" />
    <xsl:variable name="text" select="normalize-space($node)" />
    <xsl:choose>
      <xsl:when test="not($tag)">
        <xsl:if test="(string(number($text)) != 'NaN' and floor(number($text)) = number($text)) or contains($whole-scene-numbers, concat('|', $text, '|'))
            or $everything[@name = substring-before($text, '.')]/timers/timer[after][@name = substring-after($text, '.')] or ($itself != '' and $text = $itself)
            or $everything[@name = substring-before($text, '.')]/variables/variable[@name = substring-after($text, '.')][not(*) and floor(number(.)) = number(.)][not(//*[self::set or self::inc or self::dec][@variable = $text][* or (normalize-space(.) != '' and floor(number(.)) != number(.))])]">yes</xsl:if>
      </xsl:when>
      <xsl:when test="count($node/*) = 1 and ($tag/self::add or $tag/self::subtract or $tag/self::multiply or $tag/self::smallest or $tag/self::largest)">
        <xsl:variable name="unwhole">
          <xsl:for-each select="$tag/value">
            <xsl:variable name="whole"><xsl:call-template name="whole-value"><xsl:with-param name="node" select="." /><xsl:with-param name="itself" select="$itself" /></xsl:call-template></xsl:variable>
            <xsl:if test="$whole != 'yes'">x</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:if test="$unwhole = '' and (count($tag/value) = 2 or $tag/self::smallest or $tag/self::largest)">yes</xsl:if>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- startBall: where it starts, and starts again. -->
  <xsl:template name="start-name">
    <xsl:param name="object" select="." />
    <xsl:text>start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="concat($object[count(. | $scene-squads) = count($scene-squads)]/../../@name, ' ', $object/@name)" /></xsl:call-template>
  </xsl:template>

  <!-- source/<game>.cpp -->
  <xsl:template name="game-file">
    <xsl:call-template name="header"><xsl:with-param name="file" select="concat($name, '.cpp')" /></xsl:call-template>
    <xsl:value-of select="concat('&#10;#include &quot;', $name, '.h&quot;&#10;')" />
    <xsl:variable name="uses-algorithm" select="$dice-state or $shaped or $fliers or $grid-squads or $fired-touchers[@class = $squads/collisions/collision/@class] or $cell-maps or $deflects or $mouse-input or $unless-grids or $marching or $played/conditions/condition/@total[. != 'count'] or $fired-touchers[@name = $on-fired/@object or collisions/collision[@class = $grids/@class or @class = $grids/@name or @object = $fired/@name or @class = $fired/@class]] or $tables or $crowds or $room-lists or $lights or $seekers or $swarms or $grounds or //clamp or //condition[@distance = $fired/@name]" />
    <xsl:variable name="uses-cmath" select="$dice-state//floor or $pointing or $deflects or $uses-angles or $edge-owners//bounce or $touch-bounces or //ceiling or $once-owners or $steering or $dragged or $knocks or $grippers or $followers or $crowds or $walkers or $lights or $seekers" />
    <xsl:if test="$uses-algorithm or $uses-cmath or $kept or $sounds or $steering or $scenes-round">
      <xsl:text>&#10;</xsl:text>
      <xsl:if test="$uses-algorithm"><xsl:text>#include &lt;algorithm&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$uses-cmath"><xsl:text>#include &lt;cmath&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$judges"><xsl:text>#include &lt;cstddef&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$goers/chain or $map-lists//count/around or $touching"><xsl:text>#include &lt;cstdlib&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$walkers"><xsl:text>#include &lt;deque&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$kept"><xsl:text>#include &lt;fstream&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$judges"><xsl:text>#include &lt;initializer_list&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$scenes-round"><xsl:text>#include &lt;iterator&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$played//condition[@total = 'sum']"><xsl:text>#include &lt;numeric&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="($steering or $crowds) and not($free-spawns or $once-timers or $walkers or $swarm-paths or $chase-maps)"><xsl:text>#include &lt;optional&gt;&#10;</xsl:text></xsl:if>
      <xsl:if test="$sounds"><xsl:text>#include &lt;utility&gt;&#10;</xsl:text></xsl:if>
    </xsl:if>
    <xsl:text>&#10;namespace </xsl:text>
    <xsl:call-template name="namespace-name" />
    <xsl:text>&#10;{&#10;</xsl:text>
    <xsl:call-template name="helpers" />
    <xsl:call-template name="dice-helpers" />
    <xsl:call-template name="constructor" />
    <xsl:if test="$randoms">
      <xsl:value-of select="concat('&#10;&#9;float ', $class, '::between(float min, float max)&#10;&#9;{&#10;&#9;&#9;return std::uniform_real_distribution&lt;float&gt;(min, max)(random);&#10;&#9;}&#10;')" />
    </xsl:if>
    <xsl:if test="$new-game">
      <xsl:call-template name="new-game-function" />
    </xsl:if>
    <xsl:if test="$tabled-scenes"><xsl:call-template name="scene-start-function" /></xsl:if>
    <xsl:call-template name="room-functions" />
    <xsl:call-template name="crowd-functions" />
    <xsl:call-template name="stack-functions" />
    <xsl:call-template name="swarm-functions" />
    <xsl:call-template name="school-functions" />
    <xsl:call-template name="chase-functions" />
    <xsl:call-template name="drift-functions" />
    <xsl:call-template name="flipper-functions" />
    <xsl:call-template name="faller-functions" />
    <xsl:if test="$crawlers"><xsl:call-template name="crawl-functions" /></xsl:if>
    <xsl:if test="$dice-state"><xsl:call-template name="dice-functions" /></xsl:if>
    <xsl:call-template name="sky-functions" />
    <xsl:call-template name="ranked-functions" />
    <xsl:call-template name="turn-functions" />
    <xsl:call-template name="maze-functions" />
    <xsl:call-template name="light-functions" />
    <xsl:for-each select="$started">
      <xsl:choose>
        <xsl:when test="count(. | $squads) = count($squads)"><xsl:call-template name="squad-start-function" /></xsl:when>
        <xsl:when test="count(. | $member-lists) = count($member-lists)"><xsl:call-template name="list-start-function" /></xsl:when>
        <xsl:when test="self::group">
          <xsl:call-template name="grid-start-function" />
          <xsl:if test="count(. | $loose-grids) = count($loose-grids)"><xsl:call-template name="cell-start-function" /></xsl:if>
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="start-function" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:call-template name="map-functions" />
    <xsl:if test="$undoes"><xsl:call-template name="undo-function" /></xsl:if>
    <xsl:if test="$kept">
      <xsl:call-template name="keep-functions" />
    </xsl:if>
    <xsl:if test="$sounds">
      <xsl:value-of select="concat('&#10;&#9;std::vector&lt;Sound&gt; ', $class, '::takeSounds()&#10;&#9;{&#10;&#9;&#9;return std::exchange(sounds, {});&#10;&#9;}&#10;')" />
      <xsl:for-each select="$looped"><xsl:call-template name="sounding-function" /></xsl:for-each>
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
    <xsl:call-template name="ground-functions" />
    <xsl:if test="$computer and not($dice-state)">
      <xsl:call-template name="computer-function" />
    </xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>

  <!-- The small functions the rules are written with, those they use. -->
  <xsl:template name="helpers">
    <xsl:if test="$shaped or $uses-sign or $uses-angles or $touch-owners or $touch-bounces or $fired-touchers or $cell-maps or $steering or $grid-squads or $tables or $grippers or $followers or $seekers or $diagonal-hops or $chase-maps">
      <xsl:text>	namespace
	{
</xsl:text>
      <xsl:variable name="parts">
        <xsl:if test="$uses-angles">
          <part>		constexpr float pi = 3.14159265358979f;

		float sine(float degrees) { return std::sin(degrees * pi / 180); }
		float cosine(float degrees) { return std::cos(degrees * pi / 180); }
</part>
        </xsl:if>
        <xsl:if test="$thrusts or $grippers">
          <part>		// The way a heading points, one long.
		sf::Vector2f pointing(float degrees) { return { sine(degrees), -cosine(degrees) }; }
</part>
        </xsl:if>
        <xsl:if test="$steering">
          <part>		// The way from `thing`'s middle to `other`'s, one long; none when they are at one place.
		std::optional&lt;sf::Vector2f&gt; wayTo(const Thing&amp; thing, const Thing&amp; other)
		{
			const sf::Vector2f apart = (other.position + other.size / 2.0f) - (thing.position + thing.size / 2.0f);
			const float distance = std::hypot(apart.x, apart.y);
			if (distance == 0) { return std::nullopt; }
			return apart / distance;
		}
</part>
        </xsl:if>
        <xsl:if test="$steering[@object = $grids/@name or @object = $grids/@class]">
          <part>		// The way to the nearest of `list`; none when it is empty.
		template &lt;typename List&gt;
		std::optional&lt;sf::Vector2f&gt; wayToNearest(const Thing&amp; thing, const List&amp; list)
		{
			const Thing* nearest = nullptr;
			float closest = 0;
			for (const Thing&amp; one : list)
			{
				const sf::Vector2f apart = (one.position + one.size / 2.0f) - (thing.position + thing.size / 2.0f);
				const float distance = apart.x * apart.x + apart.y * apart.y;
				if (!nearest || distance &lt; closest) { nearest = &amp;one; closest = distance; }
			}
			if (!nearest) { return std::nullopt; }
			return wayTo(thing, *nearest);
		}
</part>
        </xsl:if>
        <xsl:if test="$steered-headings or $followers">
          <part>
            <xsl:if test="not($uses-angles)"><xsl:text>		constexpr float pi = 3.14159265358979f;

</xsl:text></xsl:if>
            <xsl:text>		// The heading a way points: degrees clockwise from straight up.
		float headingOf(sf::Vector2f way) { return std::atan2(way.x, -way.y) * 180 / pi; }
</xsl:text>
          </part>
        </xsl:if>
        <xsl:if test="$uses-sign">
          <part>		float sign(float number) { return number &gt; 0 ? 1.0f : number &lt; 0 ? -1.0f : 0.0f; }
</part>
        </xsl:if>
        <xsl:if test="$cell-maps">
          <part>		bool contains(const std::vector&lt;Spot&gt;&amp; spots, Spot spot)
		{
			return std::find(spots.begin(), spots.end(), spot) != spots.end();
		}
</part>
        </xsl:if>
        <xsl:if test="$touching">
          <part>		// Whether two cells meet, across, down or on a slant.
		bool touching(Spot a, Spot b)
		{
			return !(a == b) &amp;&amp; std::abs(a.column - b.column) &lt;= 1 &amp;&amp; std::abs(a.row - b.row) &lt;= 1;
		}
</part>
        </xsl:if>
        <xsl:if test="$touch-owners[count(. | $shaped) != count($shaped)] or $rollers or $schools or $chase-maps or $fired-touchers or $cell-touchers or $grid-squads or ($table-owners | $ruled-lists)/collisions/collision[not(@edge)][@class = ($member-lists | $scene-lists)[not(sprite/circle)]/@class]">
          <part>		bool touching(const Thing&amp; a, const Thing&amp; b)
		{
			return a.position.x &lt; b.position.x + b.size.x &amp;&amp; b.position.x &lt; a.position.x + a.size.x
				&amp;&amp; a.position.y &lt; b.position.y + b.size.y &amp;&amp; b.position.y &lt; a.position.y + a.size.y;
		}
</part>
        </xsl:if>
        <xsl:if test="$cell-touchers">
          <xsl:variable name="map" select="$map-lists[@class = $cell-classes][1]/.." />
          <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$map" /></xsl:call-template></xsl:variable>
          <part>
            <xsl:value-of select="concat('&#9;&#9;// Whether a thing overlaps a cell of the ', $map/@name, '.&#10;&#9;&#9;bool touching(const Thing&amp; thing, Spot spot)&#10;&#9;&#9;{&#10;')" />
            <xsl:value-of select="concat('&#9;&#9;&#9;const sf::Vector2f corner{ static_cast&lt;float&gt;(spot.column) * ', $named, 'Tile.x, static_cast&lt;float&gt;(spot.row) * ', $named, 'Tile.y };&#10;')" />
            <xsl:value-of select="concat('&#9;&#9;&#9;return touching(thing, { ', $named, 'Position + corner, {}, ', $named, 'Tile });&#10;&#9;&#9;}&#10;')" />
          </part>
        </xsl:if>
        <xsl:if test="$footed">
          <part>		// Coming down onto the top of what it meets (its feet above that
		// before this step, not going up): put on it, its fall stopped.
		bool landOn(Thing&amp; thing, const Thing&amp; onto, float elapsed)
		{
			if (thing.velocity.y &lt; 0 || thing.position.y + thing.size.y - thing.velocity.y * elapsed &gt; onto.position.y + 0.5f) { return false; }
			thing.position.y = onto.position.y - thing.size.y;
			thing.velocity.y = 0;
			return true;
		}
</part>
        </xsl:if>
        <xsl:if test="$climbers[actions/action/climb/@class = $ladder-grids/@class][collisions/collision[land]/@class = $grids/@class]">
          <part>		// Something of `floors` under it within 2 of `feet`, to step off a ladder onto.
		template &lt;typename List&gt;
		bool floorAt(const Thing&amp; climber, const List&amp; floors, float feet)
		{
			return std::any_of(floors.begin(), floors.end(), [&amp;](const Thing&amp; floor)
				{
					return climber.position.x &lt; floor.position.x + floor.size.x &amp;&amp; floor.position.x &lt; climber.position.x + climber.size.x
						&amp;&amp; std::abs(floor.position.y - feet) &lt;= 2;
				});
		}
</part>
        </xsl:if>
        <xsl:if test="$climbers">
          <part>		// At a ladder: its middle across within it, its feet from its top to its bottom.
		bool atLadder(const Thing&amp; climber, const Thing&amp; ladder)
		{
			const float middle = climber.position.x + climber.size.x / 2;
			const float feet = climber.position.y + climber.size.y;
			return middle &gt;= ladder.position.x &amp;&amp; middle &lt;= ladder.position.x + ladder.size.x
				&amp;&amp; feet &gt;= ladder.position.y - 0.5f &amp;&amp; feet &lt;= ladder.position.y + ladder.size.y + 0.5f;
		}
</part>
        </xsl:if>
        <xsl:if test="$evenly-hitboxed">
          <part>		// A thing's box pulled in at the sides by `across` and at the top and bottom by `down`.
		Thing inset(const Thing&amp; thing, float across, float down)
		{
			return { thing.position + sf::Vector2f{ across, down }, thing.velocity, thing.size - sf::Vector2f{ 2 * across, 2 * down } };
		}
</part>
        </xsl:if>
        <xsl:if test="count($hitboxed) &gt; count($evenly-hitboxed) or $fallers/collisions/hitbox">
          <part>		// A thing's box pulled in from each side by so much.
		Thing inset(const Thing&amp; thing, float fromLeft, float fromTop, float fromRight, float fromBottom)
		{
			return { thing.position + sf::Vector2f{ fromLeft, fromTop }, thing.velocity, thing.size - sf::Vector2f{ fromLeft + fromRight, fromTop + fromBottom } };
		}
</part>
        </xsl:if>
        <xsl:if test="$unless-grids or $fired-on-lists or $room-lists">
          <part>		template &lt;typename List&gt;
		bool touchingAny(const Thing&amp; thing, const List&amp; list)
		{
			return std::any_of(list.begin(), list.end(), [&amp;](const Thing&amp; one) { return touching(thing, one); });
		}
</part>
        </xsl:if>
        <xsl:if test="$pixel-touchers">
          <part>		// Whether a lit pixel of `picture`, drawn over `thing`, overlaps `other`.
		bool touchingPixels(const Thing&amp; thing, const std::vector&lt;std::string&gt;&amp; picture, const Thing&amp; other)
		{
			if (!touching(thing, other)) { return false; }
			const sf::Vector2f pixelSize{ thing.size.x / static_cast&lt;float&gt;(picture.front().size()), thing.size.y / static_cast&lt;float&gt;(picture.size()) };
			for (std::size_t row = 0; row &lt; picture.size(); ++row)
			{
				for (std::size_t column = 0; column &lt; picture[row].size(); ++column)
				{
					if (picture[row][column] == '.') { continue; }
					const sf::Vector2f corner{ static_cast&lt;float&gt;(column) * pixelSize.x, static_cast&lt;float&gt;(row) * pixelSize.y };
					if (touching({ thing.position + corner, {}, pixelSize }, other)) { return true; }
				}
			}
			return false;
		}
</part>
        </xsl:if>
        <xsl:if test="$bounce-shares">
          <part>		// Off the side of `other` it hit, if it is going into it: its speed into
		// that side turned round, keeping `share` of it.
		void bounce(Thing&amp; thing, const Thing&amp; other, float share)
		{
			const sf::Vector2f apart = (thing.position + thing.size / 2.0f) - (other.position + other.size / 2.0f);
			const sf::Vector2f reach = (thing.size + other.size) / 2.0f;
			if (reach.x - std::abs(apart.x) &lt; reach.y - std::abs(apart.y))
			{
				if ((apart.x &lt; 0) == (thing.velocity.x &gt; 0)) { thing.velocity.x *= -share; }
			}
			else if ((apart.y &lt; 0) == (thing.velocity.y &gt; 0)) { thing.velocity.y *= -share; }
		}
</part>
        </xsl:if>
        <xsl:if test="$touch-bounces and not($bounce-shares)">
          <part>		// Off the side of `other` it hit: its speed into that side turned round.
		void bounce(Thing&amp; thing, const Thing&amp; other)
		{
			const sf::Vector2f apart = (thing.position + thing.size / 2.0f) - (other.position + other.size / 2.0f);
			const sf::Vector2f reach = (thing.size + other.size) / 2.0f;
			if (reach.x - std::abs(apart.x) &lt; reach.y - std::abs(apart.y))
			{
				thing.velocity.x = apart.x &lt; 0 ? -std::abs(thing.velocity.x) : std::abs(thing.velocity.x);
			}
			else
			{
				thing.velocity.y = apart.y &lt; 0 ? -std::abs(thing.velocity.y) : std::abs(thing.velocity.y);
			}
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
        <xsl:call-template name="room-helpers" />
        <xsl:call-template name="crowd-helpers" />
        <xsl:call-template name="stack-helpers" />
        <xsl:call-template name="seek-helpers" />
        <xsl:call-template name="hop-helpers" />
        <xsl:if test="$deflects">
          <part>		// Off the side of `other` it hit, at the same speed, up to `degrees` off
		// straight out: steeper the further from that side's middle, towards
		// the end it hit nearer to.
		void deflect(Thing&amp; thing, const Thing&amp; other, float degrees)
		{
			const sf::Vector2f middle = thing.position + thing.size / 2.0f;
			const sf::Vector2f otherMiddle = other.position + other.size / 2.0f;
			const sf::Vector2f apart = middle - otherMiddle;
			const sf::Vector2f reach = (thing.size + other.size) / 2.0f;
			const float speed = std::hypot(thing.velocity.x, thing.velocity.y);

			if (reach.x - std::abs(apart.x) &lt; reach.y - std::abs(apart.y))
			{
				// its left or right side
				const float away = apart.x &lt; 0 ? -1.0f : 1.0f;
				const float angle = degrees * std::clamp(apart.y / (other.size.y / 2), -1.0f, 1.0f);
				thing.velocity = { away * speed * cosine(angle), speed * sine(angle) };
				thing.position.x = otherMiddle.x + away * reach.x - thing.size.x / 2;
			}
			else
			{
				// its top or bottom
				const float away = apart.y &lt; 0 ? -1.0f : 1.0f;
				const float angle = degrees * std::clamp(apart.x / (other.size.x / 2), -1.0f, 1.0f);
				thing.velocity = { speed * sine(angle), away * speed * cosine(angle) };
				thing.position.y = otherMiddle.y + away * reach.y - thing.size.y / 2;
			}
		}
</part>
        </xsl:if>
      </xsl:variable>
      <xsl:for-each select="exsl:node-set($parts)/part">
        <xsl:if test="position() &gt; 1"><xsl:text>&#10;</xsl:text></xsl:if>
        <xsl:value-of select="." />
      </xsl:for-each>
      <xsl:text>	}

</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- The constructor: a new game, or each thing where the file puts it. -->
  <xsl:template name="constructor">
    <xsl:choose>
      <xsl:when test="$uses-random">
        <xsl:value-of select="concat('&#9;', $class, '::', $class, '(unsigned seed) : random(seed)&#10;&#9;{&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#9;', $class, '::', $class, '()&#10;&#9;{&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$new-game"><xsl:text>&#9;&#9;newGame();&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:call-template name="starts" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>	}&#10;</xsl:text>
  </xsl:template>

  <!-- Each thing and record that is not kept, as it starts. -->
  <xsl:template name="starts">
    <xsl:for-each select="($things | $records)[not(@name = $kept/@name)][count(. | $taken) != count($taken) or (count(. | $started) != count($started) and count(. | $records) != count($records))] | $grids[count(. | $taken-grids) != count($taken-grids)] | $member-lists">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:choose>
        <xsl:when test="count(. | $started) = count($started)">
          <xsl:call-template name="start-name" />
          <xsl:text>();&#10;</xsl:text>
        </xsl:when>
        <xsl:when test="count(. | $things) != count($things)">
          <xsl:call-template name="object-name" />
          <xsl:text> = {};&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:call-template name="object-name" />
          <xsl:text> = { </xsl:text>
          <xsl:call-template name="pair"><xsl:with-param name="of" select="position | parent::group/position[not(current()/position)]" /></xsl:call-template>
          <xsl:text>, </xsl:text>
          <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity | parent::group/velocity[not(current()/velocity)]" /></xsl:call-template>
          <xsl:text>, </xsl:text>
          <xsl:call-template name="size" />
          <xsl:text> };&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$cell-maps[count(. | $scene-maps) != count($scene-maps)]">
      <xsl:text>&#9;&#9;</xsl:text>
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
    <xsl:if test="$tabled-scenes"><xsl:value-of select="concat('&#9;&#9;', $scene-start, '(0);&#10;')" /></xsl:if>
    <xsl:if test="$undoes"><xsl:text>&#9;&#9;history.clear();&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$fired | $scattered">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="fired-list-name" />
      <xsl:text>.clear();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$state-timers">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:variable name="seconds"><xsl:call-template name="value"><xsl:with-param name="node" select="every | after" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="$seconds" />
      <!-- a whole number into a std::optional<float> as a float: MSVC warns on int -->
      <xsl:if test="after and string(number($seconds)) != 'NaN' and not(contains($seconds, '.'))">.0f</xsl:if>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$marching">
      <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $cell, 'Frame = 0;&#10;&#9;&#9;', $cell, 'Time = 0;&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="new-game-function">
    <xsl:value-of select="concat('&#10;&#9;// A new game: everything as it starts but what is kept, from the first screen.&#10;&#9;void ', $class, '::newGame()&#10;&#9;{&#10;')" />
    <xsl:call-template name="starts" />
    <xsl:call-template name="turn-starts" />
    <xsl:call-template name="room-start" />
    <xsl:for-each select="$rule-looped">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' on')" /></xsl:call-template>
      <xsl:text> = false;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$screens">
      <xsl:text>&#9;&#9;screens = { </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$states[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:text>	}&#10;</xsl:text>
  </xsl:template>

  <!-- { x, y } of a <position> or <velocity>, a member's axis its group's
       when it leaves it out, else 0; {} when there is none. -->
  <xsl:template name="pair">
    <xsl:param name="of" />
    <xsl:param name="self" select="." />
    <xsl:param name="start" select="false()" />
    <xsl:choose>
      <xsl:when test="$of">
        <xsl:variable name="kin" select="$self/parent::group/*[name() = name($of[1])]" />
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="axis-value"><xsl:with-param name="node" select="$of/x | $kin/x[not($of/x)]" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="axis" select="'x'" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="axis-value"><xsl:with-param name="node" select="$of/y | $kin/y[not($of/y)]" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="axis" select="'y'" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:otherwise>{}</xsl:otherwise>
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

  <!-- { width, height } of its rectangle or picture, or its group's, or
       its kinds' when they are all one size. -->
  <xsl:template name="size">
    <xsl:variable name="sprite" select="(sprite | parent::group/sprite | group[1]/sprite)[1]" />
    <xsl:variable name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" />
    <xsl:choose>
      <xsl:when test="$sprite/line or $sprite/drawing"><xsl:call-template name="lines-size" /></xsl:when>
      <xsl:when test="$sprite/polygon"><xsl:call-template name="ground-extent" /></xsl:when>
      <xsl:when test="$sprite/text or not($sprite)">{}</xsl:when>
      <xsl:when test="$bitmap">
        <xsl:variable name="turned" select="count(. | $turners) = count($turners)" />
        <xsl:variable name="x"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'x'" /><xsl:with-param name="turned" select="$turned" /></xsl:call-template></xsl:variable>
        <xsl:variable name="y"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'y'" /><xsl:with-param name="turned" select="$turned" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('{ ', $x, ', ', $y, ' }')" />
      </xsl:when>
      <xsl:when test="$sprite/circle">
        <!-- a circle: the box round it -->
        <xsl:variable name="across"><xsl:call-template name="circle-across"><xsl:with-param name="circle" select="$sprite/circle" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('{ ', $across, ', ', $across, ' }')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$sprite/rectangle/width" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$sprite/rectangle/height" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- startBall(): its numbers drawn at random (drawn again each time),
       then its size, place and way, its live variables and its look. -->
  <xsl:template name="start-function">
    <xsl:variable name="object" select="." />
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:text>&#10;</xsl:text>
    <xsl:if test="@name = $reset-names">
      <xsl:value-of select="concat('&#9;// Where the ', @name, ' starts, and starts again.&#10;')" />
    </xsl:if>
    <xsl:text>&#9;void </xsl:text>
    <xsl:value-of select="concat($class, '::')" />
    <xsl:call-template name="start-name" />
    <xsl:text>()&#10;&#9;{&#10;</xsl:text>
    <xsl:for-each select="variables/variable | parent::group/variables/variable">
      <xsl:variable name="kind"><xsl:call-template name="variable-kind" /></xsl:variable>
      <xsl:if test="$kind = 'start'">
        <xsl:text>&#9;&#9;const float </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$object" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:if test="count(. | $things) = count($things)">
      <xsl:if test="count(. | $word-things) != count($word-things)">
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.size = ')" />
      <xsl:call-template name="size" />
      <xsl:value-of select="concat(';&#10;&#9;&#9;', $thing, '.position = ')" />
      <xsl:call-template name="pair"><xsl:with-param name="of" select="position | parent::group/position[not(current()/position)]" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
      <xsl:if test="count(. | $returners) = count($returners)">
        <xsl:value-of select="concat(';&#10;&#9;&#9;', $thing, '.start = ', $thing, '.position')" />
      </xsl:if>
      <xsl:value-of select="concat(';&#10;&#9;&#9;', $thing, '.velocity = ')" />
      <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity | parent::group/velocity[not(current()/velocity)]" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="count(. | $dying) = count($dying)">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.inPlay = ', string(not(waiting)), ';&#10;')" />
      </xsl:if>
      <xsl:if test="count(. | $carriers) = count($carriers)">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.carried = nullptr;&#10;&#9;&#9;', $thing, '.dropped = nullptr;&#10;')" />
      </xsl:if>
      <xsl:if test="count(. | $turners) = count($turners) and $headings-change and not(heading/@update = 'live')">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.heading = ', normalize-space((heading | parent::group/heading)[last()]), ';&#10;')" />
      </xsl:if>
      <xsl:call-template name="follower-start"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
      <xsl:if test="count(. | $fliers) = count($fliers)">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.airTime = 0;&#10;')" />
      </xsl:if>
      <xsl:if test="count(. | $arcing) = count($arcing)">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.altitude = 0;&#10;')" />
      </xsl:if>
      <xsl:if test="count(. | $mirrorers) = count($mirrorers)">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.mirrored = ', normalize-space(mirror) = 'right', ';&#10;')" />
      </xsl:if>
      <xsl:if test="acceleration">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.pull = ')" />
        <xsl:call-template name="pair"><xsl:with-param name="of" select="acceleration" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="count(. | $footed) = count($footed)">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.grounded = false;&#10;&#9;&#9;', $thing, '.jumping = false;&#10;')" />
      </xsl:if>
      <xsl:if test="count(. | $climbers) = count($climbers)">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.climbing = false;&#10;')" />
      </xsl:if>
      <xsl:call-template name="light-start"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
      <xsl:if test="altitude">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.altitude = ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="altitude/start" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:value-of select="concat(';&#10;&#9;&#9;', $thing, '.rise = ')" />
        <xsl:choose>
          <xsl:when test="altitude/rise"><xsl:call-template name="value"><xsl:with-param name="node" select="altitude/rise" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="count(. | $aging) = count($aging)">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.age = 0;&#10;')" />
      </xsl:if>
    </xsl:if>
    <xsl:if test="count(sprite) &gt; 1 and count(. | $thrusters) != count($thrusters)">
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.look = ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="." /><xsl:with-param name="look" select="(animation[count(current() | $looping-looks) = count($looping-looks)] | sprite[count(current() | $looping-looks) != count($looping-looks)])[1]/@name" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="animation[count(. | $timed-looks) = count($timed-looks)]">
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.')" />
      <xsl:call-template name="timed-look-name" />
      <xsl:text> = 0;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="variables/variable | parent::group/variables/variable">
      <xsl:variable name="kind"><xsl:call-template name="variable-kind" /></xsl:variable>
      <xsl:if test="$kind = 'live'">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$object" /><xsl:with-param name="start" select="true()" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <!-- its colours: its own, or a style's it puts on as it starts -->
    <xsl:if test="count(. | $restyled) = count($restyled)">
      <xsl:variable name="worn" select="timers/timer[normalize-space(after) = '0'][count(*) = 2]/become[@style][not(@object or @sprite)]/@style" />
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.colors = ')" />
      <xsl:call-template name="record-name" />
      <xsl:text>::Colors::</xsl:text>
      <xsl:choose>
        <xsl:when test="$worn"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$worn" /></xsl:call-template></xsl:when>
        <xsl:otherwise>Own</xsl:otherwise>
      </xsl:choose>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="timers/timer[not(follow)][not(../../maze)][not(normalize-space(after) = '0' and count(*) = 2 and become[@style][not(@object or @sprite)])]">
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.')" />
      <xsl:call-template name="timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every | after" /><xsl:with-param name="self" select="$object" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- keepIn() and keep(): each kept object's look and live variables, a
       line each. -->
  <xsl:template name="keep-functions">
    <xsl:variable name="kept-list">
      <xsl:for-each select="$kept">
        <xsl:variable name="object" select="." />
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:if test="count(sprite) &gt; 1">
          <value local="{$thing}Look" member="{$thing}.look" type="int" count="{count(sprite)}">
            <xsl:attribute name="record"><xsl:call-template name="record-name" /></xsl:attribute>
            <xsl:attribute name="words"><xsl:value-of select="concat(@name, &quot;'s look&quot;)" /></xsl:attribute>
          </value>
        </xsl:if>
        <xsl:for-each select="variables/variable | parent::group/variables/variable">
          <xsl:variable name="kind"><xsl:call-template name="variable-kind" /></xsl:variable>
          <xsl:if test="$kind = 'live'">
            <xsl:variable name="camel"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
            <xsl:variable name="local"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($object/@name, ' ', @name)" /></xsl:call-template></xsl:variable>
            <value local="{$local}" member="{$thing}.{$camel}">
              <xsl:attribute name="words">
                <xsl:choose>
                  <xsl:when test="count($object/sprite) &gt; 1 or preceding-sibling::variable"><xsl:value-of select="concat('its ', @name)" /></xsl:when>
                  <xsl:otherwise><xsl:value-of select="concat($object/@name, &quot;'s &quot;, @name)" /></xsl:otherwise>
                </xsl:choose>
              </xsl:attribute>
              <xsl:attribute name="type"><xsl:call-template name="variable-type" /></xsl:attribute>
            </value>
          </xsl:if>
        </xsl:for-each>
      </xsl:for-each>
      <!-- a table of the best: each place's numbers, the first place first -->
      <xsl:for-each select="$ranked[@name = /game/keeps/keep/@object]">
        <xsl:variable name="table" select="." />
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:for-each select="member">
          <xsl:variable name="place" select="position()" />
          <xsl:for-each select="$table/variables/variable">
            <xsl:variable name="camel"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
            <xsl:variable name="local"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($table/@name, ' ', $place, ' ', @name)" /></xsl:call-template></xsl:variable>
            <value local="{$local}" member="{$named}[{$place - 1}].{$camel}">
              <xsl:if test="$place &gt; 1 or position() &gt; 1"><xsl:attribute name="quiet">yes</xsl:attribute></xsl:if>
              <xsl:attribute name="words">
                <xsl:value-of select="concat($table/@name, &quot;'s places, each its &quot;)" />
                <xsl:for-each select="$table/variables/variable">
                  <xsl:if test="position() &gt; 1 and position() = last()"> and </xsl:if>
                  <xsl:if test="position() &gt; 1 and position() != last()">, </xsl:if>
                  <xsl:value-of select="@name" />
                </xsl:for-each>
              </xsl:attribute>
              <xsl:attribute name="type"><xsl:call-template name="variable-type" /></xsl:attribute>
            </value>
          </xsl:for-each>
        </xsl:for-each>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="values" select="exsl:node-set($kept-list)/value" />
    <xsl:text>&#10;&#9;// One line each: </xsl:text>
    <xsl:for-each select="$values[not(@quiet)]">
      <xsl:if test="position() &gt; 1 and position() = last()">, then </xsl:if>
      <xsl:if test="position() &gt; 1 and position() != last()">, </xsl:if>
      <xsl:if test="not(starts-with(@words, 'its '))">the </xsl:if>
      <xsl:value-of select="@words" />
    </xsl:for-each>
    <xsl:text>.&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;void ', $class, '::keepIn(const std::string&amp; file)&#10;&#9;{&#10;&#9;&#9;keptFile = file;&#10;&#9;&#9;std::ifstream in(file);&#10;')" />
    <xsl:for-each select="$values">
      <xsl:value-of select="concat('&#9;&#9;', @type, ' ', @local, ' = 0;&#10;')" />
    </xsl:for-each>
    <xsl:text>&#9;&#9;if (in</xsl:text>
    <xsl:for-each select="$values">
      <xsl:value-of select="concat(' &gt;&gt; ', @local)" />
    </xsl:for-each>
    <xsl:for-each select="$values[@count]">
      <xsl:value-of select="concat(' &amp;&amp; ', @local, ' &gt;= 0 &amp;&amp; ', @local, ' &lt; ', @count)" />
    </xsl:for-each>
    <xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
    <xsl:for-each select="$values">
      <xsl:choose>
        <xsl:when test="@count">
          <xsl:value-of select="concat('&#9;&#9;&#9;', @member, ' = static_cast&lt;', @record, '::Look&gt;(', @local, ');&#10;')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('&#9;&#9;&#9;', @member, ' = ', @local, ';&#10;')" />
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>		}
	}
</xsl:text>
    <xsl:variable name="out" select="substring('outfile', 1 + 3 * number(/game/variables/variable/@name = 'out'), 3 + number(/game/variables/variable/@name = 'out'))" />
    <xsl:value-of select="concat('&#10;&#9;void ', $class, '::keep() const&#10;&#9;{&#10;&#9;&#9;if (keptFile.empty()) { return; }&#10;&#9;&#9;std::ofstream ', $out, '(keptFile);&#10;&#9;&#9;', $out)" />
    <xsl:for-each select="$values">
      <xsl:if test="count($values) &gt; 4 and position() &gt; 1"><xsl:text>&#10;&#9;&#9;&#9;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="@count"><xsl:value-of select="concat(' &lt;&lt; static_cast&lt;int&gt;(', @member, ')')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat(' &lt;&lt; ', @member)" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text> &lt;&lt; '\n'</xsl:text>
    </xsl:for-each>
    <xsl:text>;
	}
</xsl:text>
  </xsl:template>

  <!-- key(): which keys are down, then the presses the screen on top
       answers. -->
  <xsl:template name="key-function">
    <xsl:variable name="keys" select="$held-buttons[not(starts-with(., 'pad'))]" />
    <xsl:variable name="presses">
      <xsl:call-template name="presses"><xsl:with-param name="kind" select="'key'" /></xsl:call-template>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="not($keys) and string($presses) = ''">
        <xsl:value-of select="concat('&#10;&#9;void ', $class, '::key(sf::Keyboard::Key, bool)&#10;&#9;{&#10;&#9;}&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#10;&#9;void ', $class, '::key(sf::Keyboard::Key key, bool pressed)&#10;&#9;{&#10;&#9;&#9;using Key = sf::Keyboard::Key;&#10;')" />
        <xsl:if test="$keys">
          <xsl:text>&#9;&#9;switch (key)&#10;&#9;&#9;{&#10;</xsl:text>
          <xsl:for-each select="$keys">
            <xsl:text>&#9;&#9;case </xsl:text>
            <xsl:call-template name="key-code"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
            <xsl:text>: </xsl:text>
            <xsl:call-template name="held-name"><xsl:with-param name="button" select="string(.)" /></xsl:call-template>
            <xsl:text> = pressed; break;&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>		default: break;
		}
</xsl:text>
        </xsl:if>
        <xsl:variable name="releases">
          <xsl:if test="$inputs[@on = 'release']"><xsl:call-template name="presses"><xsl:with-param name="kind" select="'key'" /><xsl:with-param name="moment" select="'release'" /></xsl:call-template></xsl:if>
        </xsl:variable>
        <xsl:if test="string($releases) != ''">
          <!-- the keys let go: what they do then -->
          <xsl:text>&#9;&#9;if (!pressed)&#10;&#9;&#9;{&#10;&#9;</xsl:text>
          <xsl:call-template name="replace">
            <xsl:with-param name="text" select="substring($releases, 1, string-length($releases) - 1)" />
            <xsl:with-param name="from" select="'&#10;'" />
            <xsl:with-param name="to" select="'&#10;&#9;'" />
          </xsl:call-template>
          <xsl:text>&#10;&#9;&#9;&#9;return;&#10;&#9;&#9;}&#10;&#10;</xsl:text>
        </xsl:if>
        <xsl:if test="string($presses) != ''">
          <xsl:if test="string($releases) = ''"><xsl:text>&#9;&#9;if (!pressed) { return; }&#10;&#10;</xsl:text></xsl:if>
          <xsl:value-of select="$presses" />
        </xsl:if>
        <xsl:text>	}&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- pad(): which pad buttons are down, then the presses. -->
  <xsl:template name="pad-function">
    <xsl:value-of select="concat('&#10;&#9;void ', $class, '::pad(unsigned pad, PadButton button, bool pressed)&#10;&#9;{&#10;')" />
    <xsl:for-each select="$held-buttons[starts-with(., 'pad')]">
      <xsl:text>&#9;&#9;if (</xsl:text>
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
      <xsl:text>&#9;&#9;if (!pressed)&#10;&#9;&#9;{&#10;&#9;</xsl:text>
      <xsl:call-template name="replace">
        <xsl:with-param name="text" select="substring($releases, 1, string-length($releases) - 1)" />
        <xsl:with-param name="from" select="'&#10;'" />
        <xsl:with-param name="to" select="'&#10;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#10;&#9;&#9;&#9;return;&#10;&#9;&#9;}&#10;&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="string($presses) != ''">
      <xsl:if test="string($releases) = ''"><xsl:text>&#9;&#9;if (!pressed) { return; }&#10;&#10;</xsl:text></xsl:if>
      <xsl:value-of select="$presses" />
    </xsl:if>
    <xsl:text>	}&#10;</xsl:text>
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
          <xsl:if test="count(. | $dice-state) = count($dice-state) and $moment = ''"><xsl:call-template name="dice-key-lines"><xsl:with-param name="kind" select="$kind" /></xsl:call-template></xsl:if>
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
                    <xsl:when test="$kind = 'mouse'">
                      <xsl:text>button == sf::Mouse::Button::</xsl:text>
                      <xsl:call-template name="type-word"><xsl:with-param name="name" select="substring-after($button, '.')" /></xsl:call-template>
                    </xsl:when>
                    <xsl:otherwise>
                      <xsl:text>key == </xsl:text>
                      <xsl:call-template name="key-code"><xsl:with-param name="button" select="$button" /></xsl:call-template>
                    </xsl:otherwise>
                  </xsl:choose>
                </xsl:if>
              </xsl:for-each>
            </xsl:variable>
            <xsl:if test="$test != ''">
              <xsl:variable name="parts" select="substring($test, 2)" />
              <line>
                <xsl:text>if (</xsl:text>
                <xsl:variable name="from" select="trigger[@from][1]" />
                <xsl:if test="$from and contains($parts, '|')">(</xsl:if>
                <xsl:call-template name="join-tests"><xsl:with-param name="tests" select="$parts" /><xsl:with-param name="bracket" select="$pads" /></xsl:call-template>
                <xsl:if test="$from and contains($parts, '|')">)</xsl:if>
                <xsl:for-each select="$from">
                  <!-- only from that look -->
                  <xsl:variable name="done" select="$everything[@name = current()/@object]" />
                  <xsl:text> &amp;&amp; </xsl:text>
                  <xsl:call-template name="object-name"><xsl:with-param name="object" select="$done" /></xsl:call-template>
                  <xsl:text>.look == </xsl:text>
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
        <xsl:for-each select="$all/line"><xsl:value-of select="concat('&#9;&#9;', ., '&#10;')" /></xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#9;&#9;switch (screen())&#10;&#9;&#9;{&#10;</xsl:text>
        <xsl:for-each select="$all">
          <xsl:value-of select="concat('&#9;&#9;case ', @screen, ':&#10;')" />
          <xsl:choose>
            <xsl:when test="@before">
              <!-- a move kept, to be taken back -->
              <xsl:value-of select="concat('&#9;&#9;{&#10;&#9;&#9;&#9;', @before, '&#10;')" />
              <xsl:for-each select="line"><xsl:value-of select="concat('&#9;&#9;&#9;', ., '&#10;')" /></xsl:for-each>
              <xsl:value-of select="concat('&#9;&#9;&#9;', @kept, '&#10;&#9;&#9;&#9;break;&#10;&#9;&#9;}&#10;')" />
            </xsl:when>
            <xsl:otherwise>
              <xsl:for-each select="line"><xsl:value-of select="concat('&#9;&#9;&#9;', ., '&#10;')" /></xsl:for-each>
              <xsl:text>&#9;&#9;&#9;break;&#10;</xsl:text>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:if test="count($all) &lt; count($states)">
          <xsl:text>&#9;&#9;default: break;&#10;</xsl:text>
        </xsl:if>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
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
    <xsl:variable name="body"><xsl:call-template name="frame-body" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;void ', $class, '::frame(float')" />
    <xsl:if test="contains($body, 'elapsed')"> elapsed</xsl:if>
    <xsl:value-of select="concat(')&#10;&#9;{&#10;', $body, '&#9;}&#10;')" />
  </xsl:template>

  <xsl:template name="frame-body">
    <xsl:for-each select="$states[count(. | $played) = 2][conditions/condition or count(. | $timed-screens) = count($timed-screens)]">
      <!-- a screen that waits for keys, keeping time or testing as it waits -->
      <xsl:text>&#9;&#9;if (screen() == </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="@name" /></xsl:call-template>
      <xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
      <xsl:if test="count(. | $timed-screens) = count($timed-screens)">
        <xsl:variable name="time"><xsl:call-template name="screen-time" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;&#9;', $time, ' += elapsed;&#10;')" />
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
            <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
          </xsl:call-template>
        </xsl:for-each>
      </xsl:if>
      <!-- what falls while it is on top (Cellar Pests' keeper, dropping) -->
      <xsl:for-each select="objects/object[count(. | $screen-fallers) = count($screen-fallers)]">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;&#9;', $thing, '.velocity += ', $thing, '.pull * elapsed;&#10;&#9;&#9;&#9;', $thing, '.position += ', $thing, '.velocity * elapsed;&#10;')" />
      </xsl:for-each>
      <xsl:if test="conditions/condition">
        <xsl:value-of select="concat('&#9;&#9;&#9;// the ', @name, ' screen', &quot;'s own tests, the first that holds&#10;&quot;)" />
      </xsl:if>
      <xsl:for-each select="conditions/condition">
        <xsl:call-template name="state-condition">
          <xsl:with-param name="before">
            <xsl:if test="position() &gt; 1">else </xsl:if>
          </xsl:with-param>
          <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:text>&#9;&#9;&#9;return;&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$screens">
      <xsl:text>&#9;&#9;if (screen() != </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$played/@name" /></xsl:call-template>
      <xsl:text>) { return; }&#10;&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$dice-state"><xsl:call-template name="dice-frame-lines" /></xsl:if>
    <xsl:if test="$moved">
      <xsl:choose>
        <xsl:when test="$computer">
          <xsl:value-of select="concat('&#9;&#9;// the keys held, seat ', $computer/@seat, &quot;'s by the computer while nobody has it&#10;&quot;)" />
          <xsl:for-each select="$played/inputs/seat[@number = $computer/@seat]/input[trigger]">
            <xsl:text>&#9;&#9;bool </xsl:text>
            <xsl:call-template name="seat-held" />
            <xsl:text> = </xsl:text>
            <xsl:call-template name="held-test" />
            <xsl:text>;&#10;</xsl:text>
          </xsl:for-each>
          <xsl:value-of select="concat('&#9;&#9;if (people &lt; ', $computer/@seat, ') { computerHolds(')" />
          <xsl:call-template name="computer-arguments" />
          <xsl:text>); }&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>&#9;&#9;// the keys held&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:for-each select="$moved">
        <xsl:call-template name="held-moves" />
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$crawlers or $timed or $state-timers or $scene-timers or $scene-once-timers or $timed-cells or $timed-lanes or $once-owners or $animated-squads or $animated-grids or $room-timers or $crowds[timers or group/timers or animation] or $fired-once or $ground-maps/group/timers or $stack-lists[animation] or $swarms or $skies or $chase-maps or $fallers/timers or $timed-looks">
      <xsl:text>&#9;&#9;// the timers: each, as often as the time owes it&#10;</xsl:text>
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
        <xsl:text>&#9;&#9;for (</xsl:text>
        <xsl:call-template name="cell-type" />
        <xsl:value-of select="concat('&amp; ', $cell, ' : ')" />
        <xsl:call-template name="object-name" />
        <xsl:text>)&#10;&#9;&#9;{&#10;&#9;</xsl:text>
        <xsl:call-template name="replace">
          <xsl:with-param name="text" select="substring($lines, 1, string-length($lines) - 1)" />
          <xsl:with-param name="from" select="'&#10;'" />
          <xsl:with-param name="to" select="'&#10;&#9;'" />
        </xsl:call-template>
        <xsl:text>&#10;&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="track-lines" />
    <xsl:call-template name="drag-lines" />
    <xsl:call-template name="seek-lines" />
    <xsl:call-template name="maze-walk-lines" />
    <xsl:variable name="moves" select="$things or $scattered or $moving-grids or $fired or $marching or $timed-grids or $fired[animation/once] or $rolling-lists" />
    <xsl:if test="$moves">
      <xsl:text>		// everything moves
</xsl:text>
    </xsl:if>
    <xsl:call-template name="swarm-move-lines" />
    <xsl:call-template name="school-move-lines" />
    <xsl:call-template name="chase-move-lines" />
    <xsl:call-template name="drift-move-lines" />
    <xsl:call-template name="flipper-move-lines" />
    <xsl:call-template name="sky-move-lines" />
    <xsl:call-template name="crawl-move-lines" />
    <xsl:for-each select="$things[count(. | $put) != count($put)][count(. | $swingers | $rollers | $screen-fallers) != count($swingers | $rollers | $screen-fallers)][not(shadow)][sprite or parent::group/sprite][not((sprite | parent::group/sprite)[1]/text)][not(count(. | $shaped) = count($shaped) and not(velocity or actions or parent::group/actions))]">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:choose>
        <!-- standing on things: off the ground until it lands again; up or down a ladder, nothing pulling it -->
        <xsl:when test="count(. | $footed) = count($footed)">
          <xsl:variable name="lines">
            <xsl:choose>
              <xsl:when test="count(. | $climbers) = count($climbers)">
                <xsl:call-template name="climb-lines" />
                <xsl:value-of select="concat('&#9;&#9;', $thing, '.grounded = false;&#10;')" />
                <xsl:value-of select="concat('&#9;&#9;if (!', $thing, '.climbing) { ', $thing, '.velocity += ', $thing, '.pull * elapsed; }&#10;')" />
              </xsl:when>
              <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $thing, '.grounded = false;&#10;&#9;&#9;', $thing, '.velocity += ', $thing, '.pull * elapsed;&#10;')" /></xsl:otherwise>
            </xsl:choose>
            <xsl:value-of select="concat('&#9;&#9;', $thing, '.position += ', $thing, '.velocity * elapsed;&#10;')" />
          </xsl:variable>
          <xsl:choose>
            <xsl:when test="count(. | $dying) = count($dying)">
              <xsl:call-template name="wrapped">
                <xsl:with-param name="header" select="concat('if (', $thing, '.inPlay)')" />
                <xsl:with-param name="text" select="$lines" />
              </xsl:call-template>
            </xsl:when>
            <xsl:otherwise><xsl:value-of select="$lines" /></xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <!-- pulled, its speed changed by its pull before it moves -->
        <xsl:when test="acceleration and count(. | $dying) = count($dying)">
          <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.inPlay)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $thing, '.velocity += ', $thing, '.pull * elapsed;&#10;&#9;&#9;&#9;', $thing, '.position += ', $thing, '.velocity * elapsed;&#10;&#9;&#9;}&#10;')" />
        </xsl:when>
        <xsl:when test="acceleration">
          <xsl:value-of select="concat('&#9;&#9;', $thing, '.velocity += ', $thing, '.pull * elapsed;&#10;&#9;&#9;', $thing, '.position += ', $thing, '.velocity * elapsed;&#10;')" />
        </xsl:when>
        <!-- a thing with a way of its own goes only while it is in play -->
        <xsl:when test="count(. | $dying) = count($dying) and (velocity or count(. | $moved) = count($moved) or (count(. | $roomed) = count($roomed) and (timers/timer/chase or maze)))">
          <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.inPlay) { ', $thing, '.position += ', $thing, '.velocity * elapsed; }&#10;')" />
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $thing, '.position += ', $thing, '.velocity * elapsed;&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="count(. | $aging) = count($aging)">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.age += elapsed;&#10;')" />
      </xsl:if>
      <xsl:if test="count(. | $fliers) = count($fliers)">
        <xsl:call-template name="flight" />
      </xsl:if>
      <xsl:if test="altitude">
        <xsl:call-template name="rise-and-fall" />
      </xsl:if>
    </xsl:for-each>
    <xsl:call-template name="carried-moves" />
    <xsl:call-template name="crowd-moves" />
    <xsl:call-template name="list-moves" />
    <xsl:call-template name="scattered-moves" />
    <xsl:for-each select="$shadows">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="caster"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = current()/shadow/@object]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.position = ', $caster, '.position + ', $caster, '.size / 2.0f - ', $thing, '.size / 2.0f; // under it on the ground&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$moving-grids">
      <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
      <xsl:text>&#9;&#9;for (</xsl:text>
      <xsl:call-template name="cell-type" />
      <xsl:value-of select="concat('&amp; ', $cell, ' : ')" />
      <xsl:call-template name="object-name" />
      <xsl:value-of select="concat(') { ', $cell, '.position += ', $cell, '.velocity * elapsed; }&#10;')" />
    </xsl:for-each>
    <xsl:call-template name="faller-move-lines" />
    <xsl:for-each select="$fired[count(. | $fallers) != count($fallers)]">
      <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:text>&#9;&#9;for (</xsl:text>
      <xsl:call-template name="fired-type" />
      <xsl:value-of select="concat('&amp; ', $one, ' : ')" />
      <xsl:call-template name="fired-list-name" />
      <xsl:choose>
        <xsl:when test="animation">
          <xsl:value-of select="concat(')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $one, '.position += ', $one, '.velocity * elapsed;&#10;&#9;&#9;&#9;', $one, '.age += elapsed;&#10;&#9;&#9;}&#10;')" />
        </xsl:when>
        <xsl:when test="//spawn[@object = current()/@name]/acceleration">
          <xsl:value-of select="concat(')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $one, '.velocity += ', $one, '.acceleration * elapsed;&#10;&#9;&#9;&#9;', $one, '.position += ', $one, '.velocity * elapsed;&#10;&#9;&#9;}&#10;')" />
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat(') { ', $one, '.position += ', $one, '.velocity * elapsed; }&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$things[position/*/@update = 'live']">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;// the ', @name, ' steered: where it is, worked out anew&#10;')" />
      <xsl:for-each select="position/*[@update = 'live']">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.position.', local-name(), ' = ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="../.." /><xsl:with-param name="axis" select="local-name()" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:for-each select="$fired[position/*/@update = 'live']">
      <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;// the ', @name, ' steered: where it is, worked out anew&#10;&#9;&#9;for (')" />
      <xsl:call-template name="fired-type" />
      <xsl:value-of select="concat('&amp; ', $one, ' : ')" />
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
    <xsl:for-each select="$timed-grids">
      <xsl:call-template name="look-timers" />
    </xsl:for-each>
    <xsl:for-each select="$fired[animation/once]">
      <xsl:call-template name="played-through" />
    </xsl:for-each>
    <xsl:if test="$posing">
      <xsl:text>&#10;&#9;&#9;// a pose played through: back to the first look&#10;</xsl:text>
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
        <xsl:when test="$played/conditions/condition"><xsl:text>&#9;&#9;// the game's own tests, the first that holds&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;// the ', $scene-word, $quote, 's own tests, the first that holds&#10;')" /></xsl:otherwise>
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
      <xsl:value-of select="concat('&#9;&#9;', 'const bool ', $once, 'Holds = ', $test, ';&#10;')" />
      <xsl:choose>
        <xsl:when test="@on = 'start'"><xsl:value-of select="concat('&#9;&#9;', 'if (', $once, 'Holds &amp;&amp; !', $once, 'Held) { ', $once, 'Due = true; }&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', 'if (!', $once, 'Holds &amp;&amp; ', $once, 'Held) { ', $once, 'Due = true; }&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat('&#9;&#9;', $once, 'Held = ', $once, 'Holds;&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- One of the game's own tests and what it does; one holding a
       condition is tested with it (&&), and does what that one does. -->
  <xsl:template name="state-condition">
    <xsl:param name="before" />
    <xsl:param name="tests" select="''" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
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
        <xsl:value-of select="concat($indent, $before, 'if (', $all, ')&#10;', $indent, '{&#10;')" />
        <xsl:for-each select="first/*">
          <xsl:value-of select="$indent" />
          <xsl:text>&#9;</xsl:text>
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
        <xsl:value-of select="concat($indent, $before, 'if (', $test, ')&#10;', $indent, '{&#10;')" />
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

  <!-- A thing's timers, or the screen's: each counts down, and as often as it is done its
       verbs run and it counts again, the time worked out anew. -->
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
        <xsl:value-of select="concat('&#9;&#9;', $left, ' -= elapsed;&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;while (', $left, ' &lt;= 0)&#10;&#9;&#9;{&#10;')" />
        <xsl:call-template name="print-lines">
          <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
          <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
        </xsl:call-template>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:variable>
      <xsl:choose>
        <!-- a timer of words waiting to be shown runs only while they are -->
        <xsl:when test="(count($object | $word-things) = count($word-things) and $object/waiting) or @sprite or ($object and count($object | $roomed) = count($roomed)) or ($object/waiting and count($object | $things) = count($things))">
          <!-- one of a look, only while it shows it; one of a thing in a room, only while that is where the hero is -->
          <xsl:variable name="lasting" select="@sprite and $object and count($object | $dying) != count($dying)" />
          <xsl:text>&#9;&#9;if (</xsl:text>
          <xsl:if test="not($lasting)"><xsl:value-of select="concat($thing, 'inPlay')" /></xsl:if>
          <xsl:if test="@sprite">
            <xsl:if test="not($lasting)"> &amp;&amp; </xsl:if>
            <xsl:value-of select="concat($thing, 'look == ')" />
            <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
          </xsl:if>
          <xsl:text>)&#10;&#9;&#9;{&#10;&#9;</xsl:text>
          <xsl:call-template name="replace">
            <xsl:with-param name="text" select="substring($lines, 1, string-length($lines) - 1)" />
            <xsl:with-param name="from" select="'&#10;'" />
            <xsl:with-param name="to" select="'&#10;&#9;'" />
          </xsl:call-template>
          <xsl:text>&#10;&#9;&#9;}&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="$lines" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- A timer of the played screen that goes off once: while it is still
       to go, it counts down, and at 0 it is done and its verbs run. -->
  <xsl:template name="once-timer-lines">
    <xsl:variable name="until"><xsl:call-template name="timer-name" /></xsl:variable>
    <xsl:variable name="body">
      <line><xsl:value-of select="concat($until, '.reset();')" /></line>
      <xsl:for-each select="*[not(self::after)]">
        <line><xsl:apply-templates select="." mode="do" /></line>
      </xsl:for-each>
    </xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;if (', $until, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;*', $until, ' -= elapsed;&#10;')" />
    <xsl:call-template name="write-block">
      <xsl:with-param name="header" select="concat('if (*', $until, ' &lt;= 0)')" />
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- What is fired with a timer once after a while: each one's goes off
       once, as it runs out. -->
  <xsl:template name="fired-once-timer-lines">
    <xsl:variable name="piece" select="../.." />
    <xsl:variable name="one"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="left"><xsl:value-of select="concat($one, '.')" /><xsl:call-template name="timer-name" /></xsl:variable>
    <xsl:variable name="body">
      <xsl:for-each select="*[not(self::after)]">
        <line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$piece" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates></line>
      </xsl:for-each>
    </xsl:variable>
    <xsl:choose>
      <!-- only taking itself away: gone once its time is up -->
      <xsl:when test="count(*) = 2 and despawn[not(@* or node())]">
        <xsl:text>&#9;&#9;std::erase_if(</xsl:text>
        <xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
        <xsl:text>, [&amp;](</xsl:text>
        <xsl:call-template name="fired-type"><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
        <xsl:value-of select="concat('&amp; ', $one, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $left, ' -= elapsed;&#10;&#9;&#9;&#9;return ', $left, ' &lt;= 0;&#10;&#9;&#9;});&#10;')" />
      </xsl:when>
      <xsl:otherwise>
    <xsl:text>&#9;&#9;for (</xsl:text>
    <xsl:call-template name="fired-type"><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
    <xsl:value-of select="concat('&amp; ', $one, ' : ')" />
    <xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
    <xsl:value-of select="concat(')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (', $left, ' &lt;= 0) { continue; } // gone off already&#10;&#9;&#9;&#9;', $left, ' -= elapsed;&#10;')" />
    <xsl:call-template name="write-block">
      <xsl:with-param name="header" select="concat('if (', $left, ' &lt;= 0)')" />
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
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
    <xsl:value-of select="concat('&#9;&#9;if (', $waits, $left, ' &gt; 0)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $left, ' -= elapsed;&#10;')" />
    <xsl:call-template name="write-block">
      <xsl:with-param name="header" select="concat('if (', $left, ' &lt;= 0)')" />
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- A grid that marches: every so long its cells' next picture comes
       up, with its sound, and they all step on as far as they go in that
       time. -->
  <xsl:template name="march">
    <xsl:variable name="grid" select="." />
    <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="frames" select="animation/frame" />
    <xsl:variable name="beat"><xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;&#9;// the ', @name, ' step on together every ', normalize-space(animation/seconds), ' seconds')" />
    <xsl:if test="$frames/play">, a sound a step</xsl:if>
    <xsl:text>&#10;</xsl:text>
    <xsl:if test="$frames/play">
      <xsl:value-of select="concat('&#9;&#9;constexpr Sound ', $cell, 'Sounds[] = { ')" />
      <xsl:for-each select="$frames">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="sound-name"><xsl:with-param name="sound" select="play/@sound" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#9;&#9;', $cell, 'Time += elapsed;&#10;&#9;&#9;while (', $cell, 'Time &gt;= ', $beat, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;', $cell, 'Time -= ', $beat, ';&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;', $cell, 'Frame = (', $cell, 'Frame + 1) % ', count($frames), ';&#10;')" />
    <xsl:if test="$frames/play">
      <xsl:value-of select="concat('&#9;&#9;&#9;sounds.push_back(', $cell, 'Sounds[', $cell, 'Frame]);&#10;')" />
    </xsl:if>
    <xsl:text>&#9;&#9;&#9;for (</xsl:text>
    <xsl:call-template name="cell-type" />
    <xsl:value-of select="concat('&amp; ', $cell, ' : ')" />
    <xsl:call-template name="object-name" />
    <xsl:value-of select="concat(') { ', $cell, '.position += ', $cell, '.velocity * ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="3" /></xsl:call-template>
    <xsl:text>; }&#10;&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- A grid's looks that last a while: each cell's time in its look,
       and on to the next look when it is up. -->
  <xsl:template name="look-timers">
    <xsl:variable name="grid" select="." />
    <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;&#9;// the ', @name, &quot;'s looks that last a while&#10;&#9;&#9;for (&quot;)" />
    <xsl:call-template name="cell-type" />
    <xsl:value-of select="concat('&amp; ', $cell, ' : ')" />
    <xsl:call-template name="object-name" />
    <xsl:value-of select="concat(')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $cell, '.lookTime += elapsed;&#10;')" />
    <xsl:for-each select="group/timers/timer">
      <xsl:variable name="kind" select="../.." />
      <xsl:variable name="named"><xsl:call-template name="kind-look"><xsl:with-param name="kind" select="$kind" /><xsl:with-param name="sprite" select="$kind/sprite[@name = current()/@sprite]" /></xsl:call-template></xsl:variable>
      <xsl:variable name="header">
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:value-of select="concat('if (', $cell, '.look == ')" />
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
        <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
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
      <line><xsl:value-of select="concat($one, ' = ', $list, '.erase(', $one, ');')" /></line>
    </xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;&#9;// a ', @name, ' played through, then what it does&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (auto ', $one, ' = ', $list, '.begin(); ', $one, ' != ', $list, '.end();)&#10;&#9;&#9;{&#10;')" />
    <xsl:call-template name="write-block">
      <xsl:with-param name="header">
        <xsl:value-of select="concat('if (', $one, '-&gt;age &gt;= ', $length)" />
        <xsl:if test="floor($length) != $length">f</xsl:if>
        <xsl:text>)</xsl:text>
      </xsl:with-param>
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      <xsl:with-param name="otherwise" select="concat('++', $one, ';')" />
    </xsl:call-template>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- What is fired at the window's edges: each in flight in turn; or,
       when it is only taken away there, erased from its list at any. -->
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
    <xsl:text>&#9;&#9;std::erase_if(</xsl:text>
    <xsl:call-template name="fired-list-name" />
    <xsl:text>, [&amp;](const </xsl:text>
    <xsl:call-template name="fired-type" />
    <xsl:value-of select="concat('&amp; ', $one, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:for-each select="$rules">
      <xsl:variable name="body">
        <xsl:for-each select="*[position() &lt; last()]">
          <line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="../../.." /></xsl:apply-templates></line>
        </xsl:for-each>
        <line>return true;</line>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header"><xsl:text>if (</xsl:text><xsl:call-template name="edge-tests"><xsl:with-param name="of" select="concat($one, '.')" /></xsl:call-template><xsl:text>)</xsl:text></xsl:with-param>
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:text>&#9;&#9;&#9;return false;&#10;&#9;&#9;});&#10;</xsl:text>
  </xsl:template>

  <!-- Those past the edges the rules name taken off the list. -->
  <xsl:template name="fired-edges-gone">
    <xsl:param name="one" />
    <xsl:param name="rules" />
    <xsl:text>&#9;&#9;std::erase_if(</xsl:text>
    <xsl:call-template name="fired-list-name" />
    <xsl:text>, [](const </xsl:text>
    <xsl:call-template name="fired-type" />
    <xsl:value-of select="concat('&amp; ', $one, ') { return ')" />
    <xsl:for-each select="$rules">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:call-template name="edge-tests"><xsl:with-param name="of" select="concat($one, '.')" /></xsl:call-template>
    </xsl:for-each>
    <xsl:text>; });&#10;</xsl:text>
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

  <xsl:template name="fired-edges-loop">
    <xsl:param name="one" />
    <xsl:param name="rules" select="collisions/collision[@edge]" />
    <xsl:text>&#9;&#9;for (</xsl:text>
    <xsl:call-template name="fired-type" />
    <xsl:value-of select="concat('&amp; ', $one, ' : ')" />
    <xsl:call-template name="fired-list-name" />
    <xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
    <xsl:for-each select="$rules">
      <xsl:call-template name="edge-rule">
        <xsl:with-param name="of" select="concat($one, '.')" />
        <xsl:with-param name="self" select="../.." />
        <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- What is fired meeting what its rules name, or what names it in its
       own: each in flight in turn, against a thing, the first cell of a grid
       or the first of another piece it touches; both sides' rules, then
       whichever is taken away erased. A pair of pieces is written once,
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
    <!-- taken away only when its rule's tests hold: gone, then erased -->
    <xsl:variable name="maybe-gone" select="boolean($mine[despawn[not(@object)]][condition or any])" />
    <!-- a list with rules of its own on it: the one of it met, as a grid's cell -->
    <xsl:variable name="ruled" select="$kind = 'list' and boolean($theirs)" />
    <xsl:variable name="me">
      <xsl:if test="$gone">*</xsl:if>
      <xsl:value-of select="$one" />
    </xsl:variable>
    <xsl:variable name="other">
      <xsl:choose>
        <xsl:when test="$kind = 'thing'"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$target" /></xsl:call-template></xsl:when>
        <xsl:when test="$kind = 'grid' or $ruled"><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$target" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$target" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="met">
      <xsl:if test="$kind = 'grid' or $kind = 'fired' or $ruled">*</xsl:if>
      <xsl:value-of select="$other" />
    </xsl:variable>
    <!-- what falls meets by its hitbox, but by its picture what it lands on -->
    <xsl:variable name="me-box">
      <xsl:choose>
        <xsl:when test="count($piece | $fallers) = count($fallers)"><xsl:for-each select="$piece"><xsl:call-template name="faller-box"><xsl:with-param name="me" select="$me" /><xsl:with-param name="landing" select="boolean($mine/land | $theirs/land)" /></xsl:call-template></xsl:for-each></xsl:when>
        <xsl:otherwise><xsl:value-of select="$me" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="body">
      <xsl:for-each select="$mine">
        <xsl:call-template name="rule-lines">
          <xsl:with-param name="who" select="$me" />
          <xsl:with-param name="self" select="$piece" />
          <xsl:with-param name="other" select="$met" />
          <xsl:with-param name="skip" select="despawn[not(@object)]" />
          <xsl:with-param name="guard"><xsl:if test="count($piece | $fallers) = count($fallers)"><xsl:call-template name="faller-guard"><xsl:with-param name="rule" select="." /><xsl:with-param name="piece" select="$piece" /><xsl:with-param name="me" select="$me" /><xsl:with-param name="met" select="$met" /></xsl:call-template></xsl:if></xsl:with-param>
          <xsl:with-param name="last"><xsl:if test="$maybe-gone and despawn[not(@object)]">gone = true;</xsl:if></xsl:with-param>
        </xsl:call-template>
      </xsl:for-each>
      <xsl:for-each select="$theirs">
        <xsl:call-template name="rule-lines">
          <xsl:with-param name="who" select="$met" />
          <xsl:with-param name="self" select="$target" />
          <xsl:with-param name="other" select="$me" />
          <xsl:with-param name="skip" select="despawn[not(@object)] | die[$kind = 'grid' or $kind = 'list']" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:if test="$kind = 'grid' and $theirs/die and count($target | $revealed-grids) = count($revealed-grids)">
        <line>
          <xsl:call-template name="out-name"><xsl:with-param name="grid" select="$target" /></xsl:call-template>
          <xsl:value-of select="concat('.push_back(*', $other, ');')" />
        </line>
      </xsl:if>
      <xsl:if test="$kind != 'thing' and $theirs/despawn[not(@object)] | $theirs/die[$kind = 'grid' or $kind = 'list']">
        <line>
          <xsl:choose>
            <xsl:when test="$kind = 'grid' or $kind = 'list'"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$target" /></xsl:call-template></xsl:when>
            <xsl:otherwise><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$target" /></xsl:call-template></xsl:otherwise>
          </xsl:choose>
          <xsl:value-of select="concat('.erase(', $other, ');')" />
        </line>
      </xsl:if>
      <xsl:if test="$gone and not($maybe-gone)">
        <line><xsl:value-of select="concat($one, ' = ', $list, '.erase(', $one, ');')" /></line>
      </xsl:if>
    </xsl:variable>
    <xsl:variable name="test">
      <xsl:choose>
        <xsl:when test="$kind = 'thing'">
          <xsl:if test="count($target | $dying) = count($dying)"><xsl:value-of select="concat($other, '.inPlay &amp;&amp; ')" /></xsl:if>
          <xsl:choose>
            <xsl:when test="count($target | $grounds) = count($grounds)"><xsl:value-of select="concat('touchingGround(', $other, ', ', $me, ')')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('touching(', $me-box, ', ')" /></xsl:otherwise>
          </xsl:choose>
          <xsl:choose>
            <xsl:when test="count($target | $grounds) = count($grounds)" />
            <xsl:when test="count($target | $hitboxed) = count($hitboxed)"><xsl:for-each select="$target"><xsl:call-template name="body"><xsl:with-param name="thing" select="$other" /></xsl:call-template></xsl:for-each></xsl:when>
            <xsl:otherwise><xsl:value-of select="$other" /></xsl:otherwise>
          </xsl:choose>
          <xsl:if test="count($target | $grounds) != count($grounds)">)</xsl:if>
        </xsl:when>
        <!-- any of a list, which has no rules of its own on it -->
        <xsl:when test="$kind = 'list' and not($ruled)"><xsl:value-of select="concat('touchingAny(', $me-box, ', ', $other, ')')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($other, ' != ')" /><xsl:call-template name="pair-list"><xsl:with-param name="target" select="$target" /><xsl:with-param name="kind" select="$kind" /></xsl:call-template><xsl:text>.end()</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="lines" select="exsl:node-set($body)/line[. != '']" />
    <xsl:choose>
      <xsl:when test="$gone">
        <xsl:value-of select="concat('&#9;&#9;for (auto ', $one, ' = ', $list, '.begin(); ', $one, ' != ', $list, '.end();)&#10;&#9;&#9;{&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#9;&#9;for (</xsl:text>
        <xsl:call-template name="fired-type"><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
        <xsl:value-of select="concat('&amp; ', $one, ' : ', $list, ')&#10;&#9;&#9;{&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$kind = 'grid' or $kind = 'fired' or $ruled">
      <xsl:variable name="type">
        <xsl:choose>
          <xsl:when test="$kind = 'grid' or $ruled"><xsl:call-template name="cell-type"><xsl:with-param name="grid" select="$target" /></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:call-template name="fired-type"><xsl:with-param name="piece" select="$target" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="pieces"><xsl:call-template name="pair-list"><xsl:with-param name="target" select="$target" /><xsl:with-param name="kind" select="$kind" /></xsl:call-template></xsl:variable>
      <xsl:choose>
        <!-- a slope's cells overlap: what falls lands on the lowest it touches -->
        <xsl:when test="$kind = 'grid' and count($piece | $fallers) = count($fallers) and ($mine/land or $theirs/land)">
          <xsl:value-of select="concat('&#9;&#9;&#9;auto ', $other, ' = ', $pieces, '.end();&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;for (auto each = ', $pieces, '.begin(); each != ', $pieces, '.end(); ++each)&#10;&#9;&#9;&#9;{&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (touching(', $me-box, ', *each) &amp;&amp; (', $other, ' == ', $pieces, '.end() || each-&gt;position.y &gt; ', $other, '-&gt;position.y)) { ', $other, ' = each; }&#10;&#9;&#9;&#9;}&#10;')" />
        </xsl:when>
        <xsl:otherwise>
      <xsl:value-of select="concat('&#9;&#9;&#9;const auto ', $other, ' = std::find_if(', $pieces, '.begin(), ', $pieces, '.end(), [&amp;](const ', $type, '&amp; each) { return ')" />
      <xsl:choose>
        <xsl:when test="$kind = 'grid' and $target/collisions/type = 'pixel' and count($target | $turning-squads) != count($turning-squads)">
          <xsl:text>touchingPixels(each, </xsl:text>
          <xsl:choose>
            <xsl:when test="$target/collisions/collision/hole">each.picture</xsl:when>
            <xsl:otherwise><xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $target/sprite/bitmap/@from]" /></xsl:call-template></xsl:otherwise>
          </xsl:choose>
          <xsl:value-of select="concat(', ', $me, ')')" />
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('touching(', $me-box, ', each)')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>; });&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="$maybe-gone"><xsl:text>&#9;&#9;&#9;bool gone = false;&#10;</xsl:text></xsl:if>
    <xsl:call-template name="write-block">
      <xsl:with-param name="header" select="concat('if (', $test, ')')" />
      <xsl:with-param name="lines" select="$lines" />
      <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      <xsl:with-param name="otherwise"><xsl:if test="$gone and not($maybe-gone)"><xsl:value-of select="concat('++', $one, ';')" /></xsl:if></xsl:with-param>
    </xsl:call-template>
    <xsl:if test="$maybe-gone"><xsl:value-of select="concat('&#9;&#9;&#9;if (gone) { ', $one, ' = ', $list, '.erase(', $one, '); }&#10;&#9;&#9;&#9;else { ++', $one, '; }&#10;')" /></xsl:if>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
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

  <!-- click(): the mouse's buttons, the presses the screen on top answers. -->
  <xsl:template name="click-function">
    <xsl:value-of select="concat('&#10;&#9;void ', $class, '::click(sf::Mouse::Button button, bool pressed)&#10;&#9;{&#10;&#9;&#9;if (!pressed) { return; }&#10;&#10;')" />
    <xsl:call-template name="presses"><xsl:with-param name="kind" select="'mouse'" /></xsl:call-template>
    <xsl:text>	}&#10;</xsl:text>
  </xsl:template>

  <!-- mouse(at): the piece the mouse points to the cell under it, across
       and down each while the mouse is over its map. -->
  <xsl:template name="pointing-function">
    <xsl:variable name="piece" select="$map-pieces[@name = $pointing[1]/trigger/@object]" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="map"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece/.." /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// The mouse over the ', $piece/../@name, ': the ', $piece/@name, ' to the cell under it, across and down each&#10;&#9;// while the mouse is over the ', $piece/../@name, '.&#10;&#9;void ', $class, '::mouse(sf::Vector2f at)&#10;&#9;{&#10;')" />
    <xsl:if test="$screens">
      <xsl:text>&#9;&#9;if (screen() != </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$pointing[1]/ancestor::state/@name" /></xsl:call-template>
      <xsl:text>) { return; }&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#9;&#9;const int column = static_cast&lt;int&gt;(std::floor((at.x - ', $map, 'Position.x) / ', $map, 'Tile.x));&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const int row = static_cast&lt;int&gt;(std::floor((at.y - ', $map, 'Position.y) / ', $map, 'Tile.y));&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (column &gt;= 0 &amp;&amp; column &lt; ', $map, 'Columns) { ', $named, '.column = column; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (row &gt;= 0 &amp;&amp; row &lt; ', $map, 'Rows) { ', $named, '.row = row; }&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- mouse(): the thing the mouse steers, its middle at the mouse, kept in the window. -->
  <xsl:template name="mouse-function">
    <xsl:variable name="input" select="$mouse-input[1]" />
    <xsl:variable name="object" select="$things[@name = $input/trigger/@object]" />
    <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
    <xsl:text>&#10;&#9;// The mouse</xsl:text>
    <xsl:if test="$stick-input"> (or pad 1's stick)</xsl:if>
    <xsl:value-of select="concat(' across the window: the ', $object/@name, &quot;'s middle follows it, kept inside the window.&#10;&#9;void &quot;, $class, '::mouse(float x)&#10;&#9;{&#10;')" />
    <xsl:if test="$screens">
      <xsl:text>&#9;&#9;if (screen() != </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$input/ancestor::state/@name" /></xsl:call-template>
      <xsl:text>) { return; }&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#9;&#9;', $thing, '.position.x = std::clamp(x - ', $thing, '.size.x / 2, 0.0f, windowWidth - ', $thing, '.size.x);&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- An action a rule runs: faster(), its verbs on the thing it is of. -->
  <xsl:template name="action-function">
    <xsl:variable name="object" select="ancestor::object[1] | ancestor::group[last()][count(. | $kinded-grids) = count($kinded-grids)]" />
    <xsl:value-of select="concat('&#10;&#9;void ', $class, '::')" />
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@name" /></xsl:call-template>
    <!-- one of a class: done to the one it is given, keeper.down -->
    <xsl:variable name="classed-one" select="count($object | $classed) = count($classed)" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
    <xsl:variable name="who"><xsl:if test="$classed-one"><xsl:call-template name="camel"><xsl:with-param name="name" select="$object/@class" /></xsl:call-template></xsl:if></xsl:variable>
    <xsl:text>(</xsl:text>
    <xsl:if test="$classed-one"><xsl:call-template name="pressed-parameter" /></xsl:if>
    <xsl:text>)&#10;&#9;{&#10;</xsl:text>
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
      <xsl:with-param name="indent" select="'&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- if (!duckling.inPlay) { return; }: a thing out of play does nothing. -->
  <xsl:template name="out-of-play">
    <xsl:param name="object" />
    <xsl:param name="who" select="''" />
    <xsl:if test="count($object | $dying) = count($dying)">
      <xsl:text>&#9;&#9;if (!</xsl:text>
      <xsl:choose>
        <xsl:when test="$who != ''"><xsl:value-of select="$who" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text>.inPlay) { return; }&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- Hedgehog&amp; hedgehog: what a pressed action of a group's is done to,
       one of its members; none for an object's own. -->
  <xsl:template name="pressed-parameter">
    <xsl:variable name="group" select="parent::actions/parent::group" />
    <xsl:variable name="owner" select="../.." />
    <xsl:if test="count($owner | $classed) = count($classed)">
      <xsl:call-template name="record-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>
      <xsl:text>&amp; </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="$owner/@class" /></xsl:call-template>
    </xsl:if>
    <xsl:if test="$group">
      <xsl:call-template name="record-name"><xsl:with-param name="object" select="$group/member[1]" /></xsl:call-template>
      <xsl:text>&amp; </xsl:text>
      <xsl:call-template name="loop-name"><xsl:with-param name="group" select="$group" /></xsl:call-template>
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
      <xsl:when test="count($owner | $classed) = count($classed)"><xsl:value-of select="concat('&#10;&#9;// A ', $owner/@class, $quote, 's ', @name, ': ')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#10;&#9;// ', $owner/@name, ' ', @name, ': ')" /></xsl:otherwise>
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
    <xsl:text>.&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;void ', $class, '::')" />
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@name" /></xsl:call-template>
    <xsl:text>(</xsl:text>
    <xsl:call-template name="pressed-parameter" />
    <xsl:text>)&#10;&#9;{&#10;</xsl:text>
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
      <xsl:with-param name="indent" select="'&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- cutHole(): a hole in a cell's own picture, as <hole> cuts one. -->
  <xsl:template name="hole-function">
    <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// A hole in a ', $cell, &quot;'s own picture where `other` struck it: its lit pixels&#10;&quot;)" />
    <xsl:text>	// within `radius` of the lit one nearest the middle of `other`, near enough
	// to be touched by it, each at the edge kept at random by up to `rough`
	// of the radius.
</xsl:text>
    <xsl:value-of select="concat('&#9;void ', $class, '::cutHole(')" />
    <xsl:call-template name="cell-type" />
    <xsl:value-of select="concat('&amp; ', $cell, ', const Thing&amp; other, float radius, float rough)&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;std::vector&lt;std::string&gt;&amp; rows = ', $cell, '.picture;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const sf::Vector2f pixelSize{ ', $cell, '.size.x / static_cast&lt;float&gt;(rows.front().size()), ', $cell, '.size.y / static_cast&lt;float&gt;(rows.size()) };&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const sf::Vector2f from = other.position - ', $cell, '.position;&#10;')" />
    <xsl:text>		const sf::Vector2f middle = from + other.size / 2.0f;
		const auto centre = [&amp;](std::size_t row, std::size_t column) { return sf::Vector2f{ (static_cast&lt;float&gt;(column) + 0.5f) * pixelSize.x, (static_cast&lt;float&gt;(row) + 0.5f) * pixelSize.y }; };

		// where it struck: the lit pixel nearest that middle, within 2 of the other's box
		sf::Vector2f struck = middle;
		float nearest = -1;
		for (std::size_t row = 0; row &lt; rows.size(); ++row)
		{
			for (std::size_t column = 0; column &lt; rows[row].size(); ++column)
			{
				const sf::Vector2f at = centre(row, column);
				if (rows[row][column] == '.' || at.x &lt; from.x - 2 || at.x &gt; from.x + other.size.x + 2 || at.y &lt; from.y - 2 || at.y &gt; from.y + other.size.y + 2) { continue; }
				const sf::Vector2f apart = at - middle;
				const float away = apart.x * apart.x + apart.y * apart.y;
				if (nearest &lt; 0 || away &lt; nearest)
				{
					nearest = away;
					struck = at;
				}
			}
		}

		// each lit pixel within reach of it cleared
		for (std::size_t row = 0; row &lt; rows.size(); ++row)
		{
			for (std::size_t column = 0; column &lt; rows[row].size(); ++column)
			{
				const sf::Vector2f apart = centre(row, column) - struck;
				const float reach = radius * (1 - rough * between(0, 1));
				if (apart.x * apart.x + apart.y * apart.y &lt;= reach * reach) { rows[row][column] = '.'; }
			}
		}
	}
</xsl:text>
  </xsl:template>

  <!-- seat2Up: a held input of the computer's seat, by its first button. -->
  <xsl:template name="seat-held">
    <xsl:param name="input" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name" select="concat('seat ', $input/ancestor::seat/@number, ' ', normalize-space(($input/@button | $input/button)[1]))" />
    </xsl:call-template>
  </xsl:template>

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
    <xsl:value-of select="concat('&#9;&#9;// the ', $object/@name, $quote, 's ', @name, ' look, a while, then ', then/@sprite, '&#10;')" />
    <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($outer)/line" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
  </xsl:template>

  <!-- engineSounding(): whether a sound that loops is played by a key held. -->
  <xsl:template name="sounding-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' sounding')" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="sounding-function">
    <xsl:variable name="sound" select="@name" />
    <xsl:value-of select="concat('&#10;&#9;bool ', $class, '::')" />
    <xsl:call-template name="sounding-name" />
    <xsl:text>() const&#10;&#9;{&#10;&#9;&#9;return </xsl:text>
    <xsl:if test="$screens">
      <xsl:text>screen() == </xsl:text>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="$played/@name" /></xsl:call-template>
      <xsl:text> &amp;&amp; (</xsl:text>
    </xsl:if>
    <xsl:variable name="tests">
      <xsl:for-each select="$played/inputs//input/trigger">
        <xsl:variable name="owner" select="$things[@name = current()/@object]" />
        <xsl:variable name="action" select="($owner/actions/action | $owner/parent::group/actions/action)[@name = current()/@action]" />
        <xsl:if test="$action/play/@sound = $sound">
          <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template></xsl:variable>
          <xsl:variable name="held"><xsl:call-template name="held-test"><xsl:with-param name="input" select=".." /></xsl:call-template></xsl:variable>
          <!-- not while it is out of play, nor out of what it burns -->
          <xsl:variable name="unless">
            <xsl:if test="count($owner | $dying) = count($dying)"><xsl:value-of select="concat(' &amp;&amp; ', $named, '.inPlay')" /></xsl:if>
            <xsl:for-each select="$action/thrust/@burn">
              <xsl:value-of select="concat(' &amp;&amp; ', $named, '.')" />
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
    <xsl:for-each select="exsl:node-set($tests)/t">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="." />
    </xsl:for-each>
    <xsl:if test="$screens">)</xsl:if>
    <xsl:text>;&#10;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- wHeld || pad1UpHeld: any of an input's buttons down. -->
  <xsl:template name="held-test">
    <xsl:param name="input" select="." />
    <xsl:for-each select="$input/@button | $input/button">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:call-template name="held-name"><xsl:with-param name="button"><xsl:call-template name="button-of" /></xsl:with-param></xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- A thing the keys move: still, then each held key's moves. -->
  <!-- Up or down a ladder of its class: a climb held from the ground at
       one puts it on, at its middle; on it, its feet go the climb's way,
       kept between the ladder's top and bottom, and off at either end. -->
  <xsl:template name="climb-lines">
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="ladders" select="$things[@class = current()/actions/action/climb/@class]" />
    <xsl:variable name="ladder-list" select="$ladder-grids[@class = current()/actions/action/climb/@class][1]" />
    <!-- a list of whole ladders, and what it steps off them onto -->
    <xsl:variable name="floors" select="$grids[@class = current()/collisions/collision[land]/@class][1]" />
    <xsl:text>&#9;&#9;const Thing* at = nullptr; // the ladder it is at&#10;</xsl:text>
    <xsl:choose>
      <xsl:when test="$ladder-list">
        <xsl:text>&#9;&#9;for (const Thing&amp; each : </xsl:text>
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$ladder-list" /></xsl:call-template>
        <xsl:value-of select="concat(')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (atLadder(', $thing, ', each)) { at = &amp;each; }&#10;&#9;&#9;}&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#9;&#9;for (const Thing* each : { </xsl:text>
        <xsl:for-each select="$ladders">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:text>static_cast&lt;const Thing*&gt;(&amp;</xsl:text>
          <xsl:call-template name="object-name" />
          <xsl:text>)</xsl:text>
        </xsl:for-each>
        <xsl:text> })&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (</xsl:text>
        <xsl:if test="$ladders[count(. | $dying) = count($dying)]">each-&gt;inPlay &amp;&amp; </xsl:if>
        <xsl:value-of select="concat('atLadder(', $thing, ', *each)) { at = each; }&#10;&#9;&#9;}&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('&#9;&#9;const float feet = ', $thing, '.position.y + ', $thing, '.size.y;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (!at) { ', $thing, '.climbing = false; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;else if (', $thing, '.climbing || (', $thing, '.grounded &amp;&amp; ((', $thing, '.climb &lt; 0 &amp;&amp; feet &gt; at-&gt;position.y + 0.5f) || (', $thing, '.climb &gt; 0 &amp;&amp; feet &lt; at-&gt;position.y + at-&gt;size.y - 0.5f))))&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;if (!', $thing, '.climbing)&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;', $thing, '.climbing = true;&#10;&#9;&#9;&#9;&#9;', $thing, '.jumping = false;&#10;&#9;&#9;&#9;&#9;', $thing, '.position.x = at-&gt;position.x + at-&gt;size.x / 2 - ', $thing, '.size.x / 2;&#10;&#9;&#9;&#9;}&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const float to = std::clamp(feet + ', $thing, '.climb * elapsed, at-&gt;position.y, at-&gt;position.y + at-&gt;size.y);&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;', $thing, '.velocity = { 0, elapsed &gt; 0 ? (to - feet) / elapsed : 0 };&#10;')" />
    <xsl:choose>
      <xsl:when test="$ladder-list and $floors">
        <!-- off at an end only onto something to stand on: it holds at the top of a broken ladder -->
        <xsl:value-of select="concat('&#9;&#9;&#9;if (', $thing, '.climb != 0 &amp;&amp; (to &lt;= at-&gt;position.y || to &gt;= at-&gt;position.y + at-&gt;size.y) &amp;&amp; floorAt(', $thing, ', ')" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$floors" /></xsl:call-template>
        <xsl:value-of select="concat(', to)) { ', $thing, '.climbing = false; }&#10;&#9;&#9;}&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#9;&#9;&#9;if (', $thing, '.climb != 0 &amp;&amp; (to &lt;= at-&gt;position.y || to &gt;= at-&gt;position.y + at-&gt;size.y)) { ', $thing, '.climbing = false; }&#10;&#9;&#9;}&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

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
          <xsl:value-of select="concat('&#9;&#9;', $thing, '.climb = 0;&#10;')" />
        </xsl:if>
        <xsl:value-of select="concat('&#9;&#9;if (!', $thing, '.jumping) { ', $thing, '.velocity.x = 0; }&#10;')" />
      </xsl:when>
      <xsl:when test="not(($object/actions/action | $object/parent::group/actions/action)[thrust or turn]) or ($object/actions/action | $object/parent::group/actions/action)/move">
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.velocity = {};&#10;')" />
      </xsl:when>
    </xsl:choose>
    <!-- a shape whose flame shows while it thrusts: whether a key held thrusts it -->
    <xsl:if test="count($object | $thrusters) = count($thrusters)">
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.thrusting = ')" />
      <xsl:for-each select="$played/inputs//input[not(@axis)][trigger[@object = $object/@name][@action = $object/actions/action[thrust]/@name]]">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:call-template name="held-test" />
      </xsl:for-each>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="$played/inputs//input[not(@axis)][trigger/@object = $object/@name][not(trigger/@action = $pressed/@name)]">
      <xsl:text>&#9;&#9;if (</xsl:text>
      <xsl:variable name="bracketed" select="trigger[@object = $object/@name][@from] and count(@button | button) &gt; 1" />
      <xsl:if test="$bracketed">(</xsl:if>
      <xsl:choose>
        <xsl:when test="$computer and ancestor::seat/@number = $computer/@seat"><xsl:call-template name="seat-held" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="held-test" /></xsl:otherwise>
      </xsl:choose>
      <xsl:for-each select="trigger[@object = $object/@name][@from][1]">
        <!-- only while it shows that look -->
        <xsl:if test="$bracketed">)</xsl:if>
        <xsl:value-of select="concat(' &amp;&amp; ', $thing, '.look == ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@from" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>) {</xsl:text>
      <xsl:for-each select="trigger[@object = $object/@name]">
        <xsl:variable name="action" select="@action" />
        <xsl:variable name="done" select="($object/actions/action[@name = $action] | $object/parent::group/actions/action[@name = $action])[1]" />
        <xsl:if test="not($done)">
          <xsl:message terminate="yes">windows-cpp-shape cannot find the action '<xsl:value-of select="$action" />' of '<xsl:value-of select="$object/@name" />'</xsl:message>
        </xsl:if>
        <!-- a looping sound is main.cpp's, sounding while the key is held -->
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
      <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.velocity != sf::Vector2f{}) { ', $thing, '.facing = ', $thing, '.velocity / std::hypot(', $thing, '.velocity.x, ', $thing, '.velocity.y); }&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- 1, 0: the way a facing names, across and down. -->
  <xsl:template name="facing-way">
    <xsl:variable name="facing" select="normalize-space(facing)" />
    <xsl:choose>
      <xsl:when test="$facing = 'up'">0, -1</xsl:when>
      <xsl:when test="$facing = 'down'">0, 1</xsl:when>
      <xsl:when test="$facing = 'left'">-1, 0</xsl:when>
      <xsl:otherwise>1, 0</xsl:otherwise>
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
        <xsl:text>&#9;&#9;for (</xsl:text>
        <xsl:call-template name="cell-type" />
        <xsl:value-of select="concat('&amp; ', $cell, ' : ')" />
        <xsl:call-template name="object-name" />
        <xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
        <xsl:for-each select="collisions/collision[@edge]">
          <xsl:call-template name="edge-rule">
            <xsl:with-param name="of" select="concat($cell, '.')" />
            <xsl:with-param name="self" select="../.." />
            <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:when test="self::group">
        <xsl:variable name="one"><xsl:call-template name="loop-name"><xsl:with-param name="group" select="." /></xsl:call-template></xsl:variable>
        <xsl:text>&#9;&#9;for (</xsl:text>
        <xsl:call-template name="type-name"><xsl:with-param name="object" select="member[1]" /></xsl:call-template>
        <xsl:value-of select="concat('* ', $one, ' : { ')" />
        <xsl:for-each select="member">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:text>&amp;</xsl:text>
          <xsl:call-template name="object-name" />
        </xsl:for-each>
        <xsl:text> })&#10;&#9;&#9;{&#10;</xsl:text>
        <xsl:for-each select="collisions/collision[@edge]">
          <xsl:call-template name="edge-rule">
            <xsl:with-param name="of" select="concat($one, '-&gt;')" />
            <xsl:with-param name="self" select="../.." />
            <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="rules">
          <xsl:for-each select="collisions/collision[@edge]">
            <xsl:call-template name="edge-rule">
              <xsl:with-param name="of" select="concat($thing, '.')" />
              <xsl:with-param name="self" select="../.." />
              <xsl:with-param name="indent" select="'&#9;&#9;'" />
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
    <xsl:variable name="type"><xsl:call-template name="cell-type" /></xsl:variable>
    <xsl:for-each select="collisions/collision[@edge]">
      <xsl:value-of select="concat('&#9;&#9;// the ', $grid/@name, ' at the window', &quot;'s sides, all together: turned round, back a step and on&#10;&quot;)" />
      <xsl:value-of select="concat('&#9;&#9;if (std::any_of(', $list, '.begin(), ', $list, '.end(), [](const ', $type, '&amp; ', $cell, ') { return ')" />
      <xsl:call-template name="edge-tests"><xsl:with-param name="of" select="concat($cell, '.')" /></xsl:call-template>
      <xsl:text>; }))&#10;&#9;&#9;{&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;for (', $type, '&amp; ', $cell, ' : ', $list, ')&#10;&#9;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $cell, '.velocity.x = -', $cell, '.velocity.x;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $cell, '.position.x += ', $cell, '.velocity.x * ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="$grid/animation/seconds" /><xsl:with-param name="self" select="$grid" /><xsl:with-param name="wrap" select="3" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
      <xsl:for-each select="*[not(self::bounce)]">
        <xsl:text>&#9;&#9;&#9;&#9;</xsl:text>
        <xsl:apply-templates select="." mode="touch"><xsl:with-param name="who" select="$cell" /><xsl:with-param name="self" select="$grid" /></xsl:apply-templates>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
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
       share one loop, in the file's order; a grid's list is looped over
       with its cells' own rules (grids.xsl), even where the thing has none
       for them. -->
  <xsl:template name="meetings">
    <xsl:choose>
      <xsl:when test="self::group">
        <!-- each member in turn, the group's rules on it -->
        <xsl:variable name="one"><xsl:call-template name="loop-name"><xsl:with-param name="group" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="each">
          <xsl:call-template name="object-meetings"><xsl:with-param name="thing" select="concat('*', $one)" /></xsl:call-template>
        </xsl:variable>
        <xsl:text>&#9;&#9;for (</xsl:text>
        <xsl:call-template name="type-name"><xsl:with-param name="object" select="member[1]" /></xsl:call-template>
        <xsl:value-of select="concat('* ', $one, ' : { ')" />
        <xsl:for-each select="member">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:text>&amp;</xsl:text>
          <xsl:call-template name="object-name" />
        </xsl:for-each>
        <xsl:text> })&#10;&#9;&#9;{&#10;&#9;</xsl:text>
        <xsl:call-template name="replace">
          <xsl:with-param name="text" select="substring($each, 1, string-length($each) - 1)" />
          <xsl:with-param name="from" select="'&#10;'" />
          <xsl:with-param name="to" select="'&#10;&#9;'" />
        </xsl:call-template>
        <xsl:text>&#10;&#9;&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="object-meetings" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The meetings of an object, or of a group's member ($thing): while
       it is in play, by its body when it has a hitbox. -->
  <xsl:template name="object-meetings">
    <xsl:param name="thing"><xsl:call-template name="object-name" /></xsl:param>
    <xsl:variable name="object" select="." />
    <xsl:variable name="touches" select="collisions/collision[not(@edge)][count(. | $on-fired) != count($on-fired) or @class = $squads/@class or @class = $loose-grids/@class][not(@class = $map-lists/@class)][not(@class = ($stack-lists | $stack-lists/group)/@class)][not(@class = $swarms/@class)][not(@class = $schools/@class)][not(@by or @hitbox or collision)]" />
    <xsl:variable name="all">
      <xsl:if test="count(. | $boxed) = count($boxed)">
        <xsl:call-template name="boxed-meetings"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
      </xsl:if>
      <xsl:if test="count(. | $hitboxed) = count($hitboxed) and count(. | $boxed) != count($boxed) and ($touches or $grids[(collisions | group/collisions)/collision/@object = $object/@name])">
        <xsl:value-of select="concat('&#9;&#9;const Thing ', $thing, 'Body = ')" />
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

  <!-- A hop through the air going on by this step's share of it, as long
       as it lands inside the window. -->
  <xsl:template name="flight">
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="seconds"><xsl:call-template name="value"><xsl:with-param name="node" select="actions/action/hop/seconds" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.airTime &gt; 0)&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const float share = std::min(elapsed, ', $thing, '.airTime) / ', $seconds, ';&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;', $thing, '.position += ', $thing, '.hop * share;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;', $thing, '.airTime -= elapsed;&#10;')" />
    <xsl:if test="count(. | $arcing) = count($arcing)">
      <xsl:value-of select="concat('&#9;&#9;&#9;const float flown = 1 - std::max(', $thing, '.airTime, 0.0f) / ', $seconds, '; // how far through the hop&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $thing, '.altitude = 4 * ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="actions/action/hop/arc" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text> * flown * (1 - flown);&#10;</xsl:text>
    </xsl:if>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- A thing in the air rises, less each frame by its fall, and bounces
       where it lands, keeping some of its speed; it stays down once that
       is too little to leave the ground. -->
  <xsl:template name="rise-and-fall">
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="fall"><xsl:call-template name="value"><xsl:with-param name="node" select="altitude/fall" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
    <xsl:variable name="bounce"><xsl:call-template name="value"><xsl:with-param name="node" select="altitude/bounce" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;', $thing, '.altitude += (', $thing, '.rise - ', $fall, ' * elapsed / 2) * elapsed;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $thing, '.rise -= ', $fall, ' * elapsed;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.altitude &lt;= 0)&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;', $thing, '.altitude = 0;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const float up = -', $thing, '.rise * ', $bounce, ';&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;', $thing, '.rise = up &gt; ', $fall, ' / 60.0f ? up : 0;&#10;&#9;&#9;}&#10;')" />
  </xsl:template>

  <!-- inset(duckling, 6, 4): the box a thing with a hitbox (the context) touches with. -->
  <xsl:template name="body">
    <xsl:param name="thing" />
    <xsl:variable name="box" select="collisions/hitbox" />
    <xsl:value-of select="concat('inset(', $thing, ', ')" />
    <xsl:choose>
      <xsl:when test="count(. | $evenly-hitboxed) = count($evenly-hitboxed)">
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

  <!-- Lines already written at two tabs, put one deeper in a block:
       header { text }. -->
  <xsl:template name="wrapped">
    <xsl:param name="header" />
    <xsl:param name="text" />
    <xsl:value-of select="concat('&#9;&#9;', $header, '&#10;&#9;&#9;{&#10;&#9;')" />
    <xsl:call-template name="replace">
      <xsl:with-param name="text" select="substring($text, 1, string-length($text) - 1)" />
      <xsl:with-param name="from" select="'&#10;'" />
      <xsl:with-param name="to" select="'&#10;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#10;&#9;&#9;}&#10;</xsl:text>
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
       touchingPixels(*rocket, rocketsPicture, cell). -->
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
          <xsl:when test="starts-with($other, '*')"><xsl:value-of select="$other" /></xsl:when>
          <xsl:otherwise><xsl:call-template name="shape-of"><xsl:with-param name="object" select="$things[@name = $other]" /></xsl:call-template></xsl:otherwise>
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
    <xsl:variable name="one">
      <xsl:choose>
        <xsl:when test="count($others) = 1"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$others" /></xsl:call-template></xsl:when>
        <xsl:when test="$named and $others[1]/parent::group/@name = $named"><xsl:call-template name="loop-name"><xsl:with-param name="group" select="$others[1]/parent::group" /></xsl:call-template></xsl:when>
        <!-- (each of a class named like a number of the game's: eachWall) -->
        <xsl:when test="$class and /game/variables/variable[@name = $class]"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('each ', $class)" /></xsl:call-template></xsl:when>
        <xsl:when test="$class"><xsl:call-template name="camel"><xsl:with-param name="name" select="$class" /></xsl:call-template></xsl:when>
        <xsl:otherwise>other</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="other">
      <xsl:if test="count($others) &gt; 1">*</xsl:if>
      <xsl:value-of select="$one" />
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
          <xsl:with-param name="indent" select="'&#9;&#9;'" />
        </xsl:call-template>
      </xsl:for-each>
      <!-- a crowd, any of it in play -->
      <xsl:for-each select="$crowds[($class and @class = $class) or @name = $named]">
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="type"><xsl:call-template name="crowd-type" /></xsl:variable>
        <xsl:variable name="each"><xsl:call-template name="crowd-one" /></xsl:variable>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="concat('if (std::any_of(', $list, '.begin(), ', $list, '.end(), [&amp;](const ', $type, '&amp; ', $each, ') { return ', $each, '.inPlay &amp;&amp; touching(', $thing, ', ', $each, '); }))')" />
          <xsl:with-param name="lines" select="$lines" />
          <xsl:with-param name="indent" select="'&#9;&#9;'" />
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
                <xsl:value-of select="concat($thing, '.look == ')" />
                <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
                <xsl:text> &amp;&amp; </xsl:text>
              </xsl:for-each>
              <xsl:call-template name="touch-test"><xsl:with-param name="object" select="$object" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="other" select="$other" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:with-param>
            <xsl:with-param name="lines" select="$lines" />
            <xsl:with-param name="indent" select="'&#9;&#9;'" />
          </xsl:call-template>
        </xsl:when>
        <!-- some of them in the air at times, touching nothing then: each by itself -->
        <xsl:when test="$others[count(. | $fliers) = count($fliers)] and count($object | $shaped) != count($shaped) and not($pixel-others) and not($rules/carry)">
          <xsl:for-each select="$others">
            <xsl:variable name="each"><xsl:call-template name="object-name" /></xsl:variable>
            <xsl:variable name="each-body">
              <xsl:for-each select="$rules">
                <xsl:call-template name="rule-lines">
                  <xsl:with-param name="who" select="$thing" />
                  <xsl:with-param name="self" select="$object" />
                  <xsl:with-param name="other" select="$each" />
                </xsl:call-template>
              </xsl:for-each>
            </xsl:variable>
            <xsl:call-template name="write-block">
              <xsl:with-param name="header">
                <xsl:text>if (</xsl:text>
                <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat($each, '.inPlay &amp;&amp; ')" /></xsl:if>
                <xsl:if test="count(. | $fliers) = count($fliers)"><xsl:value-of select="concat($each, '.airTime &lt;= 0 &amp;&amp; ')" /></xsl:if>
                <xsl:call-template name="touch-test"><xsl:with-param name="object" select="$object" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="other" select="$each" /></xsl:call-template>
                <xsl:text>)</xsl:text>
              </xsl:with-param>
              <xsl:with-param name="lines" select="exsl:node-set($each-body)/line" />
              <xsl:with-param name="indent" select="'&#9;&#9;'" />
            </xsl:call-template>
          </xsl:for-each>
        </xsl:when>
        <xsl:when test="$others">
          <!-- their record when they share one, else Thing -->
          <xsl:variable name="first"><xsl:call-template name="type-name"><xsl:with-param name="object" select="$others[1]" /></xsl:call-template></xsl:variable>
          <xsl:variable name="unlike">
            <xsl:for-each select="$others">
              <xsl:variable name="each"><xsl:call-template name="type-name" /></xsl:variable>
              <xsl:if test="$each != $first">x</xsl:if>
            </xsl:for-each>
          </xsl:variable>
          <xsl:variable name="type">
            <xsl:choose>
              <xsl:when test="$unlike = ''"><xsl:value-of select="$first" /></xsl:when>
              <xsl:otherwise>Thing</xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:choose>
            <!-- shapes meeting shapes: their lines -->
            <xsl:when test="count($object | $shaped) = count($shaped) and count($others | $shaped) = count($shaped)">
              <xsl:value-of select="concat('&#9;&#9;for (const std::vector&lt;Line&gt;* ', $one, ' : { ')" />
              <xsl:for-each select="$others">
                <xsl:if test="position() &gt; 1">, </xsl:if>
                <xsl:text>&amp;</xsl:text>
                <xsl:call-template name="shape-of"><xsl:with-param name="object" select="." /></xsl:call-template>
              </xsl:for-each>
            </xsl:when>
            <xsl:otherwise>
              <!-- (what is taken up is held by what takes it) -->
              <xsl:value-of select="concat('&#9;&#9;for (', substring('const ', 1, 6 * number(not($rules/carry))), $type, '* ', $one, ' : ')" />
              <!-- of records of their own, as the things they are -->
              <xsl:if test="$unlike != '' and $others[count(. | $records) = count($records)]">
                <xsl:value-of select="concat('std::initializer_list&lt;', substring('const ', 1, 6 * number(not($rules/carry))), 'Thing*&gt;')" />
              </xsl:if>
              <xsl:text>{ </xsl:text>
              <xsl:for-each select="$others[count(. | $pixel-others) != count($pixel-others)]">
                <xsl:if test="position() &gt; 1">, </xsl:if>
                <xsl:text>&amp;</xsl:text>
                <xsl:call-template name="object-name" />
              </xsl:for-each>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:text> })&#10;&#9;&#9;{&#10;</xsl:text>
          <xsl:call-template name="write-block">
            <xsl:with-param name="header">
              <xsl:text>if (</xsl:text>
              <!-- in rooms, one out of play is touched by nothing -->
              <xsl:if test="$rooms and $others[count(. | $dying) = count($dying)]"><xsl:value-of select="concat($one, '-&gt;inPlay &amp;&amp; ')" /></xsl:if>
              <xsl:call-template name="touch-test"><xsl:with-param name="object" select="$object" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="other" select="$other" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:with-param>
            <xsl:with-param name="lines" select="$lines" />
            <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
          </xsl:call-template>
          <xsl:text>&#9;&#9;}&#10;</xsl:text>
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
              <xsl:with-param name="indent" select="'&#9;&#9;'" />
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

  <!-- A condition's (or <any>'s) test as C++: what it looks at, compared.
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
            <xsl:when test="normalize-space($compare) = '0'">) == 0</xsl:when>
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
              <xsl:text>.empty()</xsl:text>
            </xsl:when>
            <xsl:when test="normalize-space($condition/remaining) = '0' and $dying[@name = $condition/@object]">
              <xsl:value-of select="concat('!', $list, '.inPlay')" />
            </xsl:when>
            <xsl:when test="normalize-space($condition/remaining) = '0' and $squad-lists">
              <!-- none of the class: its squads in this scene, and those of it in flight -->
              <xsl:for-each select="$squad-lists">
                <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
                <xsl:call-template name="object-name" />
                <xsl:text>.empty()</xsl:text>
              </xsl:for-each>
              <xsl:for-each select="$fired[@class = $condition/@class]">
                <xsl:text> &amp;&amp; </xsl:text>
                <xsl:call-template name="fired-list-name" />
                <xsl:text>.empty()</xsl:text>
              </xsl:for-each>
            </xsl:when>
            <xsl:when test="normalize-space($condition/remaining) = '0'"><xsl:value-of select="concat($list, '.empty()')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat($list, '.size() &lt;= ', normalize-space($condition/remaining))" /></xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:when test="$condition/@class and $map-lists[@class = $condition/@class] and ($condition/@total = 'count' or $record-lists[@class = $condition/@class])">
          <!-- of a map's list: how many, a number of theirs added up, any of them or all -->
          <xsl:variable name="list" select="$map-lists[@class = $condition/@class]" />
          <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
          <xsl:variable name="one"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
          <xsl:variable name="type"><xsl:call-template name="record-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
          <xsl:variable name="number"><xsl:call-template name="camel"><xsl:with-param name="name" select="$condition/@variable" /></xsl:call-template></xsl:variable>
          <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal][1]" />
          <xsl:variable name="sign">
            <xsl:choose>
              <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
              <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
              <xsl:when test="$compare/self::above"> &gt; </xsl:when>
              <xsl:when test="$compare/self::below"> &lt; </xsl:when>
              <xsl:when test="$compare/self::equal"> == </xsl:when>
              <xsl:otherwise> != </xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:variable name="against"><xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
          <xsl:choose>
            <xsl:when test="$condition/@total = 'count'"><xsl:value-of select="concat($named, '.size()', $sign, $against)" /></xsl:when>
            <xsl:when test="$condition/@total = 'sum'">
              <xsl:value-of select="concat('std::accumulate(', $named, '.begin(), ', $named, '.end(), 0, [](int sum, const ', $type, '&amp; ', $one, ') { return sum + ', $one, '.', $number, '; })', $sign, $against)" />
            </xsl:when>
            <xsl:otherwise>
              <xsl:choose>
                <xsl:when test="not($condition/@total) or ($condition/@total = 'highest') = boolean($compare/self::atleast or $compare/self::above)">std::any_of(</xsl:when>
                <xsl:otherwise>std::all_of(</xsl:otherwise>
              </xsl:choose>
              <xsl:value-of select="concat($named, '.begin(), ', $named, '.end(), [&amp;](const ', $type, '&amp; ', $one, ') { return ', $one, '.', $number, $sign, $against, '; })')" />
            </xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:when test="$condition/@distance and ($fired[@name = $condition/@distance] or $fired[@class = $condition/@class])">
          <!-- how far a thing is from any one of what is fired, or of a class of it -->
          <xsl:variable name="piece" select="$fired[@name = $condition/@distance] | $fired[@class = $condition/@class][not($condition/@object)]" />
          <xsl:variable name="one"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
          <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
          <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below][1]" />
          <xsl:value-of select="concat('std::any_of(', $list, '.begin(), ', $list, '.end(), [&amp;](const ')" />
          <xsl:call-template name="fired-type"><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
          <xsl:value-of select="concat('&amp; ', $one, ') { return distance(')" />
          <xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $condition/@object or (@name = $condition/@distance and not($condition/@object))]" /></xsl:call-template>
          <xsl:value-of select="concat(', ', $one, ')')" />
          <xsl:choose>
            <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
            <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
            <xsl:when test="$compare/self::above"> &gt; </xsl:when>
            <xsl:otherwise> &lt; </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
          <xsl:text>; })</xsl:text>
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
            <xsl:when test="$some"><xsl:value-of select="concat('!', $named, '.empty()')" /></xsl:when>
            <xsl:when test="$none"><xsl:value-of select="concat($named, '.empty()')" /></xsl:when>
            <xsl:otherwise>
              <xsl:choose>
                <xsl:when test="$thing"><xsl:value-of select="concat('(', $named, '.inPlay ? 1 : 0)')" /></xsl:when>
                <xsl:otherwise><xsl:value-of select="concat('static_cast&lt;int&gt;(', $named, '.size())')" /></xsl:otherwise>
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
          <xsl:text>.size()</xsl:text>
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
          <xsl:text>.look == </xsl:text>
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
              <xsl:value-of select="concat('static_cast&lt;float&gt;(', $list, '.size())', $sign, $against)" />
            </xsl:when>
            <xsl:otherwise>
              <!-- the highest at least so much: any; at most: all; the lowest the other way about -->
              <xsl:variable name="any" select="($condition/@total = 'highest') = boolean($compare/self::atleast or $compare/self::above)" />
              <xsl:variable name="cell"><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
              <xsl:choose>
                <xsl:when test="$any">std::any_of(</xsl:when>
                <xsl:otherwise>std::all_of(</xsl:otherwise>
              </xsl:choose>
              <xsl:value-of select="concat($list, '.begin(), ', $list, '.end(), [&amp;](const ')" />
              <xsl:call-template name="cell-type"><xsl:with-param name="grid" select="$grid" /></xsl:call-template>
              <xsl:value-of select="concat('&amp; ', $cell, ') { return ', $cell, '.position.', $condition/@variable, $sign, $against, '; })')" />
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
              <xsl:when test="$compare/self::equal"> == </xsl:when>
              <xsl:otherwise> != </xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:variable name="against">
            <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
          </xsl:variable>
          <xsl:variable name="looked" select="$things[$condition/@class and (@class | parent::group/@class) = $condition/@class]
              | $everything[@name = $condition/@object] | $self[not($condition/@object or $condition/@class)][count(. | $map-lists) != count($map-lists)][count(. | $grids) != count($grids)]" />
          <xsl:if test="$self[count(. | $grids) = count($grids)] and not($condition/@object or $condition/@class)">
            <!-- a number of a grid's cell, in the loop over them: rock->worth -->
            <xsl:call-template name="loop-name"><xsl:with-param name="group" select="$self" /></xsl:call-template>
            <xsl:text>-&gt;</xsl:text>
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
            <!-- a float against a number of a thing's that is an int: said outright -->
            <xsl:variable name="type"><xsl:for-each select="variables/variable[@name = $condition/@variable]"><xsl:call-template name="variable-type" /></xsl:for-each></xsl:variable>
            <xsl:variable name="int"><xsl:if test="$type = 'float' and string(number($compare)) = 'NaN' and not($compare/*)"><xsl:call-template name="int-value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:if></xsl:variable>
            <xsl:choose>
              <xsl:when test="$int = 'yes'"><xsl:value-of select="concat($sign, 'static_cast&lt;float&gt;(', $against, ')')" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat($sign, $against)" /></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$joined and contains($written, ' || ')"><xsl:value-of select="concat('(', $written, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$written" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- bool& seat2Up, bool& seat2Down: the computer's seat's held inputs. -->
  <xsl:template name="computer-parameters">
    <xsl:for-each select="$played/inputs/seat[@number = $computer/@seat]/input[trigger]">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>bool&amp; </xsl:text>
      <xsl:call-template name="seat-held" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="computer-arguments">
    <xsl:for-each select="$played/inputs/seat[@number = $computer/@seat]/input[trigger]">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="seat-held" />
    </xsl:for-each>
  </xsl:template>

  <!-- computerHolds(): every one of its conditions that holds holds its
       buttons. -->
  <xsl:template name="computer-function">
    <xsl:value-of select="concat('&#10;&#9;// The computer in seat ', $computer/@seat, ': the keys it holds.&#10;&#9;void ', $class, '::computerHolds(')" />
    <xsl:call-template name="computer-parameters" />
    <xsl:text>) const&#10;&#9;{&#10;</xsl:text>
    <xsl:for-each select="$played/inputs/seat[@number = $computer/@seat]/input[trigger]">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="seat-held" />
      <xsl:text> = false;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:variable name="body">
      <xsl:for-each select="$computer/condition">
        <xsl:call-template name="computer-condition" />
      </xsl:for-each>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>	}&#10;</xsl:text>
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
       the header, then the lines one deeper between braces. -->
  <xsl:template name="block-lines">
    <xsl:param name="header" />
    <xsl:param name="lines" />
    <xsl:param name="otherwise" select="''" />
    <xsl:choose>
      <xsl:when test="count($lines) = 1 and not($lines/@depth) and not(contains($lines, '&#10;')) and $otherwise = ''">
        <line><xsl:value-of select="concat($header, ' { ', $lines, ' }')" /></line>
      </xsl:when>
      <xsl:otherwise>
        <line><xsl:value-of select="$header" /></line>
        <line>{</line>
        <xsl:for-each select="$lines">
          <line depth="{1 + number(concat('0', @depth))}"><xsl:value-of select="." /></line>
        </xsl:for-each>
        <line>}</line>
        <xsl:if test="$otherwise != ''">
          <line><xsl:value-of select="concat('else { ', $otherwise, ' }')" /></line>
        </xsl:if>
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
    <xsl:param name="otherwise" select="''" />
    <xsl:variable name="block">
      <xsl:call-template name="block-lines">
        <xsl:with-param name="header" select="$header" />
        <xsl:with-param name="lines" select="$lines" />
        <xsl:with-param name="otherwise" select="$otherwise" />
      </xsl:call-template>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($block)/line" />
      <xsl:with-param name="indent" select="$indent" />
    </xsl:call-template>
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

  <!-- A verb windows-cpp-shape has no words for yet. -->
  <xsl:template match="*" mode="do">
    <xsl:message terminate="yes">windows-cpp-shape cannot write &lt;<xsl:value-of select="local-name()" />&gt; here yet; use windows-engine for this game</xsl:message>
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
    <xsl:message terminate="yes">windows-cpp-shape cannot write &lt;<xsl:value-of select="local-name()" />&gt; in an action yet; use windows-engine for this game</xsl:message>
  </xsl:template>
</xsl:stylesheet>
