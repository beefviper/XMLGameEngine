<?xml version="1.0" encoding="UTF-8"?>
<!-- kinds.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 24, 2026 -->

<!-- What each part of a game is, as a program written by hand sees it,
     whatever language it is written in; web-js-shape reads the game with it too.

     * A thing moves or meets: a rectangle with a velocity, rules, actions or
       variables, or one a rule names by its class. The game holds it, and
       its rules are the frame's.
     * A text, or a rectangle or block of them nothing moves or meets, is
       only drawn: the window draws it where the file puts it.
     * A record is what the game remembers of one: the numbers it changes
       (live variables) and its look, when it has more than one.
     * An object's variable is a constant when nothing changes it, a local of
       its start when it is drawn at random there, and live when changed.
     * A picture is a bitmap a thing is drawn with: its rows of pixels as
       the file writes them.
     * A scene is a row of a table of its numbers; the things it takes are
       the game's, started anew as it starts. What a thing fires is a list.
     * The screens are the states; the one whose things move is played,
       the others wait for keys (and test their own conditions). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    xmlns:math="http://exslt.org/math"
    extension-element-prefixes="exsl math">

  <xsl:variable name="states" select="/game/states/state" />
  <xsl:variable name="screens" select="count($states) &gt; 1" />
  <xsl:variable name="shared" select="/game/states/objects/object" />

  <!-- Pieces: the top-level objects. A scene takes some (its own copy
       each, started anew when the scene is), a thing fires others: a list
       of them in flight. -->
  <xsl:variable name="pieces" select="/game/objects/object" />
  <xsl:variable name="scenes" select="$states/scenes/scene" />
  <xsl:variable name="taken" select="$pieces[@name = $scenes/objects/object/@name]" />
  <xsl:variable name="fired" select="$pieces[@name = //fire/@object or @name = //spawn/@object]" />

  <!-- Squads: a group piece of members every scene takes, each scene giving
       it a picture and a way of its own; its members a list, each its own
       record, taken away when it dies. -->
  <xsl:variable name="taken-squads" select="/game/objects/group[member or group/member][@name = $scenes/objects/group/@name]" />
  <!-- squads in lanes: groups of waiting members, each lane its own place
       and rules, one let in at a time (a record's lane, revealRaider) -->
  <xsl:variable name="laned-squads" select="$taken-squads[group][waiting]" />
  <xsl:variable name="lanes" select="$laned-squads/group" />
  <!-- squads in parts: groups of members a scene makes ready or keeps
       waiting, all alike, each started on its own (startMeteor), as many
       as the scene lets in (wave().meteorsCount) -->
  <xsl:variable name="parted-squads" select="$taken-squads[group][not(waiting)]" />
  <xsl:variable name="parts" select="$parted-squads/group" />
  <!-- and a scene's own group of members, there only in that scene: its
       list named for the scene too (wave2Moths), empty in the others -->
  <xsl:variable name="scene-squads" select="$scenes/objects/group[member][not(@name = /game/objects/group/@name)]" />
  <xsl:variable name="squads" select="$taken-squads | $scene-squads" />

  <!-- squads some scene gives a picture of its own: a look a picture -->
  <xsl:variable name="looked-squads" select="$taken-squads[@name = $scenes/objects/group[sprite]/@name]" />
  <!-- squads drawn by their look: those some scene gives a picture, and
       a scene's own group with more than one -->
  <xsl:variable name="drawn-squads" select="$looked-squads | $scene-squads[count(sprite) &gt; 1]" />
  <!-- a scene's own groups whose pictures go in turn, all together -->
  <xsl:variable name="animated-squads" select="$scene-squads[animation]" />
  <!-- squads some scene gives a way of its own -->
  <xsl:variable name="sped-squads" select="$taken-squads[@name = $scenes/objects/group[velocity]/@name]" />

  <!-- a scene's own things: objects of the first scene that are not
       pieces, in every scene, each later one maybe putting one somewhere
       of its own (Putt Park's cup, and its par shown) -->
  <xsl:variable name="scene-things" select="$scenes[1]/objects/object[not(@from)][not(@name = $pieces/@name)]" />
  <!-- a later scene's own words, there only in it: in play while it is
       (Cellar Pests' clock in the coin rush) -->
  <xsl:variable name="scene-only" select="$scenes[position() &gt; 1]/objects/object[not(@from)][not(@name = $pieces/@name)][not(@name = $scenes[1]/objects/object/@name)][count(sprite) = 1][sprite/text]" />
  <!-- courses: a scene's own thing of lines only, met by its pixels: a
       list of walls, each scene its own (Putt Park's course) -->
  <!-- Things drawn by lines and met by them (Touchdown's ground, pads and
       pod; shapes.xsl), and pieces of lines scattered all at once, each
       member its own way (the scrap). -->
  <xsl:variable name="drawings" select="/game/pictures/drawing" />
  <!-- Words that wait to be shown, a thing only for being in play
       (Touchdown's THE POD IS SCRAP): no place or size of their own. -->
  <xsl:variable name="word-things" select="$things[(sprite | parent::group/sprite)[1]/text]" />
  <xsl:variable name="shaped" select="$things[(sprite | parent::group/sprite)[1][line or drawing]]" />
  <!-- Things whose looks are one box or one disc in colours of their own
       (Pinball's bumpers and lanes): drawn in the colour of their look. -->
  <xsl:variable name="colored-looks" select="$things[count(sprite) &gt; 1][not(animation)][not(sprite[not(rectangle)]) or not(sprite[not(circle)])]
      [not(sprite/*[string(width) != string(../../sprite[1]/*/width) or string(height) != string(../../sprite[1]/*/height) or string(radius) != string(../../sprite[1]/*/radius)])]
      [sprite/*[string(color) != string(../../sprite[1]/*/color)]]" />
  <!-- A table of flippers (Pinball; flippers.xsl): lines hinged at a pivot
       that swing while their keys are held, and the round things of a mass
       that roll among them, a short step at a time. -->
  <xsl:variable name="swingers" select="$shaped[pivot][actions/action/swing]" />
  <xsl:variable name="rollers" select="$things[mass][sprite/circle][$swingers]" />
  <xsl:variable name="scattered" select="/game/objects/group[member][sprite/drawing][@name = //spawn/@object][count(. | $drift-sizes) != count($drift-sizes)]" />
  <!-- Drifts: a field of shards in sizes, each size a group of members
       drawn by lines, wrapping round the edges, one size cracking into
       the next where it is met: a list each, the shapes in turn (Void
       Drift's shards; drifts.xsl). -->
  <xsl:variable name="drift-sizes" select="($states/objects/group | /game/objects/group)[member][sprite/drawing][collisions/collision[@edge = 'all']/wrap][collisions/collision[not(@edge)]/*[self::die or self::despawn]]" />
  <!-- Shapes that show a flame while they thrust: two drawings, the
       first standing, the second with the first in turn while thrusting
       (Void Drift's ship, lines.xsl). -->
  <!-- drawings of shapes in more than one colour: each line its ink -->
  <xsl:variable name="inked-drawings" select="$drawings[@name = $shaped/sprite/drawing/@from][line[normalize-space(color) != normalize-space(../line[1]/color)]]" />
  <xsl:variable name="thrusters" select="$shaped[count(sprite) = 2][poses/thrusting][heading]" />
  <!-- Pictures of lines only drawn (Baseline's court). -->
  <xsl:variable name="line-pictures" select="$states/objects/object[sprite/line][not(collisions)]" />
  <xsl:variable name="courses" select="$scene-things[sprite/line][not(sprite/*[not(self::line)])][collisions/type = 'pixel']" />
  <!-- grounds: a scene's own thing of one polygon, met by its pixels and
       blown into holes: its picture filled from each scene's corners
       (Cannon Hill's hill; grounds.xsl) -->
  <xsl:variable name="grounds" select="$scene-things[count(sprite) = 1][sprite/polygon][count(sprite/*) = 1][collisions/type = 'pixel']" />
  <!-- scene things some later scene puts somewhere of its own: its place a
       number of the scenes' table (hole().cupPosition) -->
  <xsl:variable name="scene-placed" select="$scene-things[@name = $scenes[position() &gt; 1]/objects/object[position]/@name][count(. | $courses) != count($courses)]" />
  <!-- pieces the scenes take by from= under names of their own, as many
       as each likes: a list each, each scene's its own (Putt Park's posts) -->
  <xsl:variable name="scene-lists" select="$pieces[@name = $scenes/objects/object[@from][not(@name = $pieces/@name)]/@from]" />

  <!-- every object and member in the game, the pieces the scenes take and
       the shared ones first, in the file's order; not what is fired -->
  <xsl:variable name="everything" select="($taken | /game/states/objects/object | $states/objects/object | $states/objects/group[count(. | $member-lists | $drift-sizes) != count($member-lists | $drift-sizes)]/member | $scene-things[count(. | $courses) != count($courses)] | $scene-only)[count(. | $chase-parts | $chase-parts/member) != count($chase-parts | $chase-parts/member)][count(. | $dice-parts) != count($dice-parts)]" />
  <!-- A table of dice (Five Dice): a group of dice a cup holds and counts,
       rolled by setting their worth; what judges them, a holder each scored
       by a set of patterns; the columns of boxes a piece taken for each
       player; the players taking turns. What they are is written by
       dice.xsl, not by the rest. -->
  <xsl:variable name="dice-state" select="$states[objects/object/holds[counts]/@class = objects/group/@class][1]" />
  <xsl:variable name="cups" select="$dice-state/objects/object[holds/counts]" />
  <xsl:variable name="dice" select="$dice-state/objects/group[@class = $cups/holds/@class]" />
  <xsl:variable name="judges" select="$dice-state/objects/object[holds/score/@patterns]" />
  <xsl:variable name="box-columns" select="$dice-state/objects/group[rows][@class][not(member)][@class = preceding-sibling::group/@class or @class = following-sibling::group/@class]" />
  <xsl:variable name="dice-players" select="$dice-state/objects/group[turns]" />
  <xsl:variable name="dice-parts" select="$cups | $judges | $dice-players/member" />
  <!-- the groups of records there: the dice, and the columns of boxes (the
       first of each class stands for its record) -->
  <xsl:variable name="dice-groups" select="$dice | $box-columns" />
  <xsl:variable name="dice-records" select="$dice | $box-columns[not(@class = preceding-sibling::group/@class)]" />
  <!-- the objects there with actions or numbers of their own: the card -->
  <xsl:variable name="dice-actions" select="$dice-state/objects/object[count(. | $dice-parts) != count($dice-parts)]/actions/action" />
  <!-- every number worked out live while the dice are on the table -->
  <xsl:variable name="dice-worked" select="($dice-groups/variables/variable | $everything/variables/variable)[@update = 'live']" />

  <!-- groups of members with no names of their own, shapes at places of
       the file's: a list of them (Cue Ball's cushions, pockets and rack) -->
  <xsl:variable name="member-lists" select="$states/objects/group[member][not(member/@name)][(sprite | member/sprite)/*[self::rectangle or self::circle]] | $ground-maps/group[collisions]" />
  <!-- maps each room gives its rows: each group a list the rows make,
       its letters each a box of its own size (Robot Halls' walls) -->
  <xsl:variable name="room-maps" select="$states/objects/map[room]" />
  <xsl:variable name="room-lists" select="$room-maps/group" />
  <!-- crowds: a group piece whose members the rooms take by name, a list
       of the room's, each of a kind its inner group says (Robot Halls'
       robots) -->
  <xsl:variable name="crowds" select="$states/objects/group[.//member/room]" />
  <!-- maps of ground, not cells: a tile a letter, each piece a coloured
       tile that is a surface (its drag and grip) or a wall things meet,
       the walls a list made from the rows (Speedway's track) -->
  <xsl:variable name="ground-maps" select="$states/objects/map[not(cells)][not(room)][group][not(object)][not(group[not(@char) or string-length(@char) != 1 or count(sprite) != 1 or not(sprite/rectangle/color) or group or member or *[not(self::sprite or self::surface or self::collisions or self::velocity or self::timers)] or (surface and collisions) or not(surface or collisions)])]" />
  <!-- maps of pieces that look: each group a list the rows make, a piece
       its own size in the middle of its tile, of looks, kinds by letter
       and rules of its own (Cube Hop's stack) -->
  <xsl:variable name="stacks" select="$states/objects/map[not(cells)][not(room)][group][not(object)][count(. | $ground-maps) != count($ground-maps)]" />
  <xsl:variable name="stack-lists" select="$stacks/group" />
  <!-- swarms: a scene's group of rows, each laid out in columns, its
       members flying the game's paths out and home to their places
       (Swarm Dive's hive) -->
  <xsl:variable name="swarms" select="$scenes/objects/group[group[columns]][not(member)][/game/paths]" />
  <xsl:variable name="swarm-rows" select="$swarms/group" />
  <!-- schools: a group of a class whose kinds are each a group of members
       swimming from places of their own, its rules for them all, each kind
       its own colours and numbers (Dockside's fish; schools.xsl) -->
  <xsl:variable name="schools" select="$states/objects/group[@class][collisions][not(member)][group[member]][not(group[not(member) or member/@name or group])][not(.//rows or .//columns)][sprite/bitmap]" />
  <xsl:variable name="school-kinds" select="$schools/group" />
  <!-- chases: a map of pieces that one object walks by keys and a group of
       kinds hunts (Crumbs' kitchen); beside it on its state, what runs the
       chase: the mode a schedule of waves switches, what holds the waves,
       the nudge and the corners hunted (chases.xsl) -->
  <xsl:variable name="chase-maps" select="$states/objects/map[not(cells or room)][object/maze][group/maze]" />
  <xsl:variable name="chase-heroes" select="$chase-maps/object[maze]" />
  <xsl:variable name="chase-hunters" select="$chase-maps/group[maze]" />
  <xsl:variable name="chase-parts" select="$chase-maps/../object[timers/timer/send or holds or (not(sprite) and timers and not(variables))] | $chase-maps/../group[@class = ../object/holds/@class or (hidden and member)]" />
  <xsl:variable name="chase-mode" select="$chase-parts[timers/timer/send]" />
  <xsl:variable name="chase-waves" select="$chase-parts[self::group][columns]" />
  <xsl:variable name="chase-corners" select="$chase-parts[self::group][member]" />
  <xsl:variable name="chase-paths" select="/game/paths/path[@name = $chase-hunters//follow/@path]" />
  <xsl:variable name="chase-nudges" select="$chase-parts[self::object][not(sprite)][timers][not(timers/timer/send)]" />

  <!-- the sky: a map shared by every state, of motes drifting -->
  <xsl:variable name="skies" select="/game/states/objects/map[group][not(cells or room or object)]" />
  <!-- tables of the best: a shared group of places, best first, that a
       <rank> fills -->
  <xsl:variable name="ranked" select="/game/states/objects/group[member][@name = //rank/@into]" />
  <!-- things that fly a path round and round, facing the way they go -->
  <xsl:variable name="followers" select="$things[timers/timer[every]/follow]" />
  <!-- things with a wheel's grip, and the ground's under them -->
  <xsl:variable name="grippers" select="$things[grip][heading]" />

  <!-- the names commands change: set, inc and dec say a variable, copy into one -->
  <xsl:variable name="written" select="//set/@variable | //inc/@variable | //dec/@variable | //copy/@into" />

  <!-- the classes rules meet -->
  <xsl:variable name="met-classes" select="//collision/@class | //climb/@class" />

  <!-- the objects whose place a command sets: cover for cover.x -->
  <xsl:variable name="placed-list">
    <xsl:for-each select="$written[substring-after(., '.') = 'x' or substring-after(., '.') = 'y']"><n><xsl:value-of select="substring-before(., '.')" /></n></xsl:for-each>
  </xsl:variable>

  <!-- Things: rectangles or pictures that move, meet, count or are put
       somewhere, in the file's order. -->
  <xsl:variable name="things" select="$everything[(sprite | parent::group/sprite)[1][rectangle or bitmap or circle or line or drawing or polygon or (text and (../waiting or ../timers/timer/despawn or count(.. | $scene-only) = count($scene-only)))]]
      [velocity or collisions or actions or variables or timers or shadow or (waiting and @name = //reveal/@object)
       or parent::group[velocity or collisions or actions or variables]
       or (@class | parent::group/@class) = $met-classes
       or @name = //trigger/@object or @name = exsl:node-set($placed-list)/n or @name = //condition/@distance or @name = //tether/@from or @name = //tether/@to]
      | $everything[not(sprite)][timers][room] | $everything[not(sprite)][waiting] | $swarms/../object[not(sprite)][timers]" />

  <!-- what stands on what it lands on and falls off it (Vine Run's Ivy),
       and what climbs a ladder -->
  <xsl:variable name="footed" select="$things[collisions/collision/land]" />
  <xsl:variable name="climbers" select="$things[actions/action/climb]" />
  <!-- what is fired or spawned and falls, landing on what it meets and
       going up or down a ladder when its rule starts a climb (Scaffold's
       tyres and embers): fallers.xsl -->
  <xsl:variable name="fallers" select="$fired[acceleration][collisions/collision/land]" />
  <!-- kinds of one piece of members, each a group from it with pictures and
       rules of its own, let out of a pipe as its scene says and bumped from
       below through a floor (Cellar Pests' beetles, rats and frogs), and
       the things that bump them, easing to their keys and posing as they
       go: bumps.xsl -->
  <xsl:variable name="crawl-pieces" select="/game/objects/group[member][not(@from)][@name = /game/objects/group/@from]" />
  <xsl:variable name="crawlers" select="/game/objects/group[@from = $crawl-pieces/@name]" />
  <xsl:variable name="runners" select="$things[poses][grip][$crawlers]" />
  <!-- things another style's colours are put on: the colours they have on -->
  <xsl:variable name="restyled" select="$things[@name = //become[@style][not(@sprite)]/@object or timers/timer/become[@style][not(@object or @sprite)] or actions/action/become[@style][not(@object or @sprite)]
      or (@class and @class = $things[@name = //become[@style][not(@sprite)]/@object or timers/timer/become[@style][not(@object or @sprite)]]/@class)]" />
  <!-- grids of ladders: each kind one whole ladder, its rows of rungs one
       under another; and grids whose kinds only place them, drawn by the
       grid's one picture (Scaffold's planks, each a count and a slope) -->
  <xsl:variable name="ladder-grids" select="$grids[@class = //climb/@class][group/rows][not(group/columns)]" />
  <xsl:variable name="placed-grids" select="$grids[group][sprite/bitmap/@from][not(group/*[not(self::position or self::columns or self::rows or self::slope)])]" />
  <!-- a look that shows a while, once, then gives way to another (the
       builder's wrench): a time left on the thing -->
  <!-- a sound that loops, started by a rule on a meeting and stopped by a
       <silence> (Scaffold's clatter): sounding while it is on -->
  <xsl:variable name="rule-looped" select="/game/sounds/sound[loop][@name = //collision//play/@sound][@name = //silence/@sound][not(@name = //action/play/@sound)]" />
  <xsl:variable name="timed-looks" select="$things/animation[@name][once][count(frame) = 1][then/@sprite][seconds]" />

  <!-- Grids: a group of cells in rows and columns, in groups of its own
       (one kind of cell each) or not, whose cells meet: a list of them. -->
  <xsl:variable name="grids" select="($states/objects/group[not(member)][count(. | $crowds | $schools) != count($crowds | $schools)] | $taken-grids)[(sprite | group/sprite)/*[self::rectangle or self::bitmap]]
      [collisions or group/collisions or @class = $met-classes or @name = //collision/@object or count(. | $taken-grids) = count($taken-grids)]" />
  <!-- grids that are pieces the scenes take: started anew with each scene -->
  <xsl:variable name="taken-grids" select="/game/objects/group[not(member or group/member)][@name = $scenes/objects/group/@name][count(. | $crawlers) != count($crawlers)]" />

  <!-- Grids that march: their cells all step together as their pictures
       change (<stepped />), turning as one (<lockstep />). Their own
       pictures are the steps of the march; rows by number may give them
       others, a look a row. -->
  <!-- The font the words are drawn in: the styles' own, or one of ours. -->
  <xsl:variable name="font-file">
    <xsl:choose>
      <xsl:when test="/game/styles/style/font"><xsl:value-of select="normalize-space(/game/styles/style/font)" /></xsl:when>
      <xsl:otherwise>assets/tuffy.ttf</xsl:otherwise>
    </xsl:choose>
  </xsl:variable>
  <xsl:variable name="marching" select="$grids[not(group)][animation/stepped and collisions/lockstep]" />

  <!-- Grids whose cells look more than one way: by kind, or by looks of
       a kind's own or of the grid's, or by row as they march; and those
       whose looks last a while, a kind's timer on one of them changing it. -->
  <xsl:variable name="looking-grids" select="$grids[(count(group) &gt; 1 and (group/sprite or group/collisions or group/timers or group/@name = //reveal/@object or count(sprite) &gt; 1)) or group[count(sprite) &gt; 1]
      or (not(group) and count(sprite) &gt; 1 and (not(animation) or collisions/collision/reset[not(@* or node())]))]
      | $marching[row/sprite] | $shimmering" />
  <!-- Grids that shimmer: still cells, their pictures in turn all together,
       odd or even rows a step apart. -->
  <xsl:variable name="shimmering" select="$grids[not(group)][animation[not(stepped)]][not(collisions/collision)]" />
  <xsl:variable name="timed-grids" select="$grids[group/timers/timer[@sprite]]" />
  <!-- Grids whose kinds give only places, ways and rules, the looks the
       grid's own: each cell a look and a kind of its record. -->
  <xsl:variable name="kinded-grids" select="$grids[group][count(sprite) &gt; 1][not(group/sprite)]" />
  <!-- Grids a <reveal> brings cells back to, or a kind of their cells: a
       cell that dies waits out of play on a list of its own (subsOut), and
       comes back where it started. -->
  <xsl:variable name="revealed-grids" select="$grids[@name = //reveal/@object or group/@name = //reveal/@object]" />
  <!-- Grids whose cells each move on their own and start again by
       themselves (a bare <reset /> in a rule of the grid's): each put back
       by its own start (startRock(rock)), its <random>s drawn anew, and
       their pictures in turn all together. -->
  <xsl:variable name="loose-grids" select="$grids[collisions/collision/reset[not(@* or node())]]" />
  <xsl:variable name="animated-grids" select="$loose-grids[animation] | $shimmering" />
  <xsl:template name="out-name">
    <xsl:param name="grid" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($grid/@name, ' out')" /></xsl:call-template>
  </xsl:template>

  <!-- Pictures: bitmaps of the game's things, square pixels a row a line. -->
  <xsl:variable name="pictures" select="/game/pictures/bitmap[@name = ($everything | $fired)/sprite/bitmap/@from or @name = $everything/parent::group/sprite/bitmap/@from
      or @name = $grids/descendant::bitmap/@from or @name = $cell-maps/*/sprite/bitmap/@from
      or @name = $squads/sprite/bitmap/@from or @name = $scenes/objects/group[@name = $squads/@name]/sprite/bitmap/@from
      or @name = $states/objects/group[not(member)][columns or rows][count(. | $grids) != count($grids)]/sprite/bitmap/@from
      or @name = $crowds/sprite/bitmap/@from or @name = $stack-lists/sprite/bitmap/@from
      or @name = $swarms/descendant::group/sprite/bitmap/@from or @name = $schools/sprite/bitmap/@from or @name = $chase-maps//sprite/bitmap/@from
      or @name = ($crawl-pieces | $crawlers)/sprite/bitmap/@from]" />

  <!-- Rows of words: a group of texts, a row's words each. -->
  <xsl:variable name="text-rows" select="$states/objects/group[not(member)][sprite/text or row/sprite/text][count(. | $box-columns) != count($box-columns)]" />

  <!-- The state that is played: its things move, its rules run. -->
  <xsl:variable name="played" select="($states[objects//*[count(. | $things | $grids) = count($things | $grids)] or conditions or computer or .//trigger])[1]" />

  <!-- Pictures shown in turn on a screen that is not played, by how long
       it has been on top. -->
  <xsl:variable name="screen-animated" select="$states[count(. | $played) != 1]/objects/object[animation][count(. | $things) != count($things) or count(. | $screen-fallers) = count($screen-fallers)]" />
  <!-- things of a screen that is not played that only fall while it is on
       top, from where a rule puts them -->
  <xsl:variable name="screen-fallers" select="$states[count(. | $played) != 1]/objects/object[count(. | $things) = count($things)][acceleration][not(collisions or actions)]" />

  <!-- Texts. -->
  <xsl:variable name="texts" select="$everything[(sprite | parent::group/sprite)[1]/text]" />

  <!-- Records: what has looks of its own, or live variables. -->
  <xsl:variable name="looked" select="$everything[count(sprite) &gt; 1]" />

  <xsl:variable name="record-list">
    <xsl:for-each select="$everything">
      <xsl:variable name="has"><xsl:call-template name="has-record" /></xsl:variable>
      <xsl:if test="$has = 'yes'"><name><xsl:value-of select="@name" /></name></xsl:if>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="records" select="$everything[@name = exsl:node-set($record-list)/name]" />
  <!-- Things of one class with the same looks and numbers: one record,
       named for the class (Sparring's two boxers, a Boxer each). -->
  <xsl:variable name="class-signs">
    <xsl:for-each select="$records[self::object][@class or @piece]">
      <r name="{@name}">
        <xsl:attribute name="sign">
          <xsl:value-of select="(@class | @piece[not(../@class)])[1]" />
          <xsl:for-each select="sprite"><xsl:value-of select="concat('|sprite:', @name)" /></xsl:for-each>
          <xsl:for-each select="animation"><xsl:value-of select="concat('|animation:', @name)" /></xsl:for-each>
          <xsl:for-each select="variables/variable"><xsl:value-of select="concat('|variable:', @name)" /></xsl:for-each>
        </xsl:attribute>
      </r>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="classed" select="$records[@name = exsl:node-set($class-signs)/r[@sign = (preceding-sibling::r | following-sibling::r)/@sign]/@name]" />
  <!-- the first of each such class: what is written once for them all -->
  <xsl:variable name="classed-first" select="$classed[@name = exsl:node-set($class-signs)/r[not(@sign = preceding-sibling::r/@sign)]/@name]" />

  <!-- maps of cells (cells.xsl): each kind of piece a list, or one piece
       of its own; those that go -->
  <xsl:variable name="cell-maps" select="$states/objects/map[cells] | $scene-maps" />
  <!-- maps whose rows each scene gives: a row of the scenes' table each -->
  <xsl:variable name="scene-maps" select="/game/objects/map[cells][@name = $scenes/objects/map/@name]" />
  <!-- each kind of piece a list, or one piece of its own; those that go
       by themselves, those that hop a cell a press, those shoved -->
  <xsl:variable name="map-lists" select="$cell-maps/group" />
  <xsl:variable name="map-pieces" select="$cell-maps/object" />
  <xsl:variable name="goers" select="$map-pieces[actions/action/go]" />
  <xsl:variable name="hoppers" select="$map-pieces[actions/action/hop]" />
  <xsl:variable name="steppers" select="$goers | $hoppers" />
  <xsl:variable name="shoved" select="$map-lists[@class = $steppers/collisions/collision[shove]/@class]" />
  <!-- a list whose pieces each have a look or numbers of their own: a
       record each (Crate), not just a cell -->
  <xsl:variable name="record-lists" select="$map-lists[variables or count(sprite) &gt; 1]" />
  <!-- spawned into a free cell: on stepping into one (Snake's food), or by
       the game into a map it names (Doubles' twos) -->
  <xsl:variable name="free-spawns" select="$cell-maps//spawn[free] | $states//spawn[free][@into]" />
  <xsl:variable name="free-map" select="($free-spawns[1]/ancestor::map[1] | $cell-maps[@name = $free-spawns[1]/@into])[1]" />
  <!-- lists slid as far as they go by <slide class> -->
  <xsl:variable name="slid" select="$map-lists[@class = $states//slide/@class]" />
  <!-- lists whose every piece can lead a chain of its own kind: worms,
       each a record of its segments from its head; the kind its heads are
       (the one a trigger names: heads), and its links' kinds -->
  <xsl:variable name="chain-lists" select="$map-lists[chain/@object = @name][group]" />
  <xsl:variable name="chain-heads" select="$chain-lists/group[@name = //trigger/@object]" />
  <xsl:variable name="kept" select="$everything[@name = /game/keeps/keep/@object]" />

  <!-- The picture a scene gives a squad: its own, the scene's it is from=,
       or the squad's. -->
  <xsl:template name="squad-picture">
    <xsl:param name="squad" select="." />
    <xsl:param name="scene" />
    <xsl:variable name="own" select="$scene/objects/group[@name = $squad/@name]/sprite/bitmap/@from" />
    <xsl:choose>
      <xsl:when test="$own"><xsl:value-of select="$own" /></xsl:when>
      <xsl:when test="$scene/@from"><xsl:call-template name="squad-picture"><xsl:with-param name="squad" select="$squad" /><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$squad/sprite/bitmap/@from" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A squad's looks, a <look name picture> each in the file's order: a
       scene's own group's, each of its pictures by its name; a squad the
       scenes take, its own picture, then each a scene gives it that is
       new, named for the picture. With $kin, every squad's of the same
       record (wave1Moths, wave2Moths: Moth), each look once. -->
  <xsl:template name="squad-looks">
    <xsl:param name="squad" select="." />
    <xsl:param name="kin" select="$squad" />
    <xsl:variable name="all">
      <xsl:for-each select="$kin">
        <xsl:variable name="one" select="." />
        <xsl:choose>
          <xsl:when test="count(. | $scene-squads) = count($scene-squads)">
            <xsl:for-each select="sprite">
              <look name="{@name | self::*[not(@name)]/bitmap/@from}" picture="{bitmap/@from}" />
            </xsl:for-each>
          </xsl:when>
          <xsl:otherwise>
            <look name="{sprite/bitmap/@from}" picture="{sprite/bitmap/@from}" />
            <xsl:for-each select="$scenes">
              <xsl:variable name="picture"><xsl:call-template name="squad-picture"><xsl:with-param name="squad" select="$one" /><xsl:with-param name="scene" select="." /></xsl:call-template></xsl:variable>
              <look name="{$picture}" picture="{$picture}" />
            </xsl:for-each>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:variable>
    <xsl:copy-of select="exsl:node-set($all)/look[not(@name = preceding-sibling::look/@name)]" />
  </xsl:template>

  <!-- The scenes' numbers: those of the first, which every scene names. -->
  <xsl:variable name="scene-numbers" select="$scenes[1]/variables/variable" />
  <!-- whether the last scene's way leads round to the first again -->
  <xsl:variable name="scenes-round" select="boolean($scenes[last()]/ways/way[@scene = $scenes[1]/@name][count($scenes) &gt; 1])" />
  <!-- the last scene's ways lead to itself again (Putt Park's last hole) -->
  <xsl:variable name="scenes-again" select="boolean($scenes[last()]/ways/way[@scene = $scenes[last()]/@name][count($scenes) &gt; 1])" />

  <!-- whether the scenes' table holds things of each scene's own -->
  <xsl:variable name="scene-owns" select="boolean($courses or $scene-placed or $scene-lists or $grounds)" />
  <!-- posts: the list of a piece the scenes take by from= -->
  <xsl:template name="scene-list-name">
    <xsl:param name="piece" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($piece/@name, 's')" /></xsl:call-template>
  </xsl:template>
  <!-- A scene's own object by name, or the one of the scene it is from=. -->
  <xsl:template name="scene-own-id">
    <xsl:param name="scene" />
    <xsl:param name="named" />
    <xsl:choose>
      <xsl:when test="$scene/objects/object[@name = $named]"><xsl:value-of select="generate-id($scene/objects/object[@name = $named])" /></xsl:when>
      <xsl:when test="$scene/@from"><xsl:call-template name="scene-own-id"><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /><xsl:with-param name="named" select="$named" /></xsl:call-template></xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- A scene's number, as it says it: its own, or the scene's it is from=. -->
  <xsl:template name="scene-number">
    <xsl:param name="scene" />
    <xsl:param name="named" />
    <xsl:variable name="own" select="$scene/variables/variable[@name = $named]" />
    <xsl:choose>
      <xsl:when test="$own"><xsl:value-of select="normalize-space($own)" /></xsl:when>
      <xsl:when test="$scene/@from"><xsl:call-template name="scene-number"><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /><xsl:with-param name="named" select="$named" /></xsl:call-template></xsl:when>
      <!-- a scene without it: nothing of that scene reads it -->
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Pieces the scenes take each with a look of its own (prepare.xsl
       names each look for the scene that gives it), and the look a scene
       gives one: its own, the scene's it is from=, or the first. -->
  <xsl:variable name="scene-looked" select="$taken[sprite/@name = $scenes/@name]" />
  <xsl:template name="scene-look">
    <xsl:param name="piece" />
    <xsl:param name="scene" />
    <xsl:choose>
      <xsl:when test="$piece/sprite[@name = $scene/@name]"><xsl:value-of select="$scene/@name" /></xsl:when>
      <xsl:when test="$scene/@from"><xsl:call-template name="scene-look"><xsl:with-param name="piece" select="$piece" /><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$piece/sprite[1]/@name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The scenes' timers, each name once: a timer a scene runs while it
       is played, wound up as it starts. -->
  <xsl:variable name="scene-timers" select="$scenes/timers/timer[not(@name = preceding::timer[parent::timers/parent::scene]/@name)][not(after and follow)][not(after and not(every))]" />
  <!-- The scenes' timers that go off once, a while after it starts: by
       how long it has gone on (Cellar Pests' pests let out one by one). -->
  <xsl:variable name="scene-once-timers" select="$scenes/timers/timer[after][not(every or follow)]" />

  <!-- A scene's timer of a name: its own, or the scene's it is from=. -->
  <xsl:template name="scene-timer-id">
    <xsl:param name="scene" />
    <xsl:param name="named" />
    <xsl:variable name="own" select="$scene/timers/timer[@name = $named]" />
    <xsl:choose>
      <xsl:when test="$own"><xsl:value-of select="generate-id($own)" /></xsl:when>
      <xsl:when test="$scene/@from"><xsl:call-template name="scene-timer-id"><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /><xsl:with-param name="named" select="$named" /></xsl:call-template></xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- One of the scenes, as many of them are called: wave for wave1, or
       scene. -->
  <xsl:template name="scene-word">
    <xsl:variable name="word" select="translate($scenes[1]/@name, $digits, '')" />
    <xsl:choose>
      <xsl:when test="$word != '' and $word != $scenes[1]/@name"><xsl:value-of select="$word" /></xsl:when>
      <xsl:otherwise>scene</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A scene's number is whole (int) when it is in every scene and is not
       a speed, a place or a time. -->
  <xsl:template name="scene-number-whole">
    <xsl:param name="named" select="@name" />
    <xsl:variable name="values" select="$scenes/variables/variable[@name = $named]" />
    <xsl:if test="not($values[* or floor(number(.)) != number(.)])
        and not(//*[self::velocity or self::position or self::every or self::move or self::seconds]//text()[normalize-space(.) = $named])
        and not(//set[substring(@variable, string-length(@variable) - 1) = '.x' or substring(@variable, string-length(@variable) - 1) = '.y']//text()[normalize-space(.) = $named])">yes</xsl:if>
  </xsl:template>

  <!-- |wave|upto|: the scenes' whole numbers. -->
  <xsl:variable name="whole-scene-numbers">
    <xsl:text>|</xsl:text>
    <xsl:for-each select="$scene-numbers">
      <xsl:variable name="whole"><xsl:call-template name="scene-number-whole" /></xsl:variable>
      <xsl:if test="$whole = 'yes'"><xsl:value-of select="concat(@name, '|')" /></xsl:if>
    </xsl:for-each>
  </xsl:variable>

  <!-- A scene's conditions, as <c id="" /> each: those of the scene it is
       from= (one of the same name its own instead), then its own others. -->
  <xsl:template name="scene-conditions">
    <xsl:param name="scene" />
    <xsl:variable name="own" select="$scene/conditions/condition" />
    <xsl:variable name="copied">
      <xsl:if test="$scene/@from">
        <xsl:call-template name="scene-conditions"><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /></xsl:call-template>
      </xsl:if>
    </xsl:variable>
    <xsl:for-each select="exsl:node-set($copied)/c">
      <xsl:choose>
        <xsl:when test="@name != '' and $own[@name = current()/@name]"><c id="{generate-id($own[@name = current()/@name])}" name="{@name}" /></xsl:when>
        <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$own[not(@name) or not(@name = exsl:node-set($copied)/c/@name)]">
      <c id="{generate-id()}" name="{@name}" />
    </xsl:for-each>
  </xsl:template>

  <!-- 'live', 'constant' or 'start' for the variable that is the context:
       a variable of an object or of a group. -->
  <xsl:template name="variable-kind">
    <xsl:param name="variable" select="." />
    <xsl:variable name="owner" select="$variable/../.." />
    <xsl:variable name="named" select="$variable/@name" />
    <xsl:choose>
      <!-- worked out from others each time it is read (update="live") -->
      <xsl:when test="$variable/@update = 'live'">worked</xsl:when>
      <xsl:when test="$written[substring-after(., '.') = $named and (substring-before(., '.') = $owner/@name or substring-before(., '.') = $owner/member/@name)]
          or $owner//*[self::set or self::inc or self::dec][@variable = $named] or $owner/actions//count[@into = $named]">live</xsl:when>
      <!-- changed by what meets it (<inc who="other">) -->
      <xsl:when test="//collision//*[self::set or self::inc or self::dec][@who = 'other'][@variable = $named][ancestor::collision[@class or @object][1][@class = ($owner/@class | $owner/parent::group/@class) or @object = $owner/@name]]">live</xsl:when>
      <!-- drawn at random, and read by a rule: kept, drawn again as it starts again -->
      <xsl:when test="$variable//random and ($owner/collisions//self[normalize-space(.) = $named] or $owner/actions//self[normalize-space(.) = $named])">live</xsl:when>
      <!-- read by a heading worked out live: kept on its record -->
      <xsl:when test="$owner/heading[@update = 'live']//self[normalize-space(.) = $named]">live</xsl:when>
      <xsl:when test="$variable//random">start</xsl:when>
      <xsl:otherwise>constant</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Whether the object (or member) that is the context has a record:
       live variables, its own or its group's, looks, timers, or a time out
       of play. -->
  <!-- Things whose hops take a while through the air, touching nothing
       until they land; and things whose pictures go round and round. -->
  <!-- Things that fly over the ground, and the shadows kept under them. -->
  <xsl:variable name="aloft" select="$things[altitude]" />
  <xsl:variable name="shadows" select="$things[shadow]" />
  <xsl:variable name="fliers" select="$things[actions/action/hop[seconds]]" />
  <!-- hops on a diagonal, an <x> across and a <y> down, drawn up off their
       way (<arc>): hop(), and what hunts by them, nearestHop() -->
  <xsl:variable name="diagonal-hops" select="$things/actions/action/hop[x and y and seconds] | $things/timers/timer/hunt/hop" />
  <xsl:variable name="arcing" select="$fliers[actions/action/hop/arc][not(altitude)]" />
  <!-- things drawn the other way round as they go the other way (<mirror>) -->
  <xsl:variable name="mirrorers" select="$things[mirror]" />
  <xsl:variable name="flapping" select="$things[(animation | parent::group/animation)[not(once)]]" />
  <!-- Things that strike poses: looks played through once (a jab, a guard),
       each back to the first look when done, the other pictures only their
       frames. Both count how long their picture has shown. -->
  <xsl:variable name="posing" select="$things[animation[@name]][not(animation[not(@name) or not(once) or then])][not(sprite[position() &gt; 1][@name = ..//become/@sprite])]" />
  <xsl:variable name="aging" select="$flapping | $posing" />
  <!-- Things whose looks are animations that go round, one at a time (Cube
       Hop's egg, then hornet): a look each, its pictures by its age. -->
  <xsl:variable name="looping-looks" select="$things[count(animation[@name]) &gt; 1][not(animation[not(@name) or once or then])]" />
  <!-- Things that face the way their keys last moved them, diagonals too,
       and fire that way (Robot Halls' scout). -->
  <xsl:variable name="facers" select="$things[facing][actions/action/move][actions/action/fire]" />
  <!-- Things whose rules on a touch go by boxes of their own, by name:
       their touches found before anything moves (bouts.xsl). -->
  <xsl:variable name="boxed" select="$things[collisions/collision[not(@edge)][@by or @hitbox or collision]][not($runners) or collisions/collision[not(@edge)][not(@class = $runners/@class)]]" />

  <xsl:template name="has-record">
    <xsl:param name="object" select="." />
    <xsl:variable name="kinds">
      <xsl:for-each select="$object/variables/variable | $object/parent::group/variables/variable">
        <xsl:call-template name="variable-kind" />
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="contains($kinds, 'live') or (count($object/sprite) &gt; 1 and not($object/animation)) or $object/timers/timer[not(../../maze)]
        or $object/waiting or $object/altitude or $object/acceleration or (not(//rooms) and ($object/collisions/collision/die or $object/actions/action/die or $object/@name = //reveal/@object))
        or (($object/heading or $object/parent::group/heading) and $headings-change)
        or count($object | $fliers | $aging | $facers) = count($fliers | $aging | $facers)
        or $object/collisions/collision[@class]/carry or ($object/room and $object/@class = //collision[carry]/@class)
        or $object/light or normalize-space($object/dark) = 'unseen' or $object/sprite/polygon or $object/pivot">yes</xsl:if>
  </xsl:template>

  <!-- The object a name's first part names, or its group: ball, paddle1, paddles. -->
  <xsl:template name="named-owner">
    <xsl:param name="name" />
    <xsl:copy-of select="$everything[@name = $name] | /game/states/objects/group[@name = $name] | $states/objects/group[@name = $name]" />
  </xsl:template>

  <!-- A button as the input it is in means it: pad.up in seat 2 is pad2.up. -->
  <xsl:template name="button-of">
    <xsl:param name="button" select="." />
    <xsl:variable name="text" select="normalize-space($button)" />
    <xsl:variable name="seat" select="$button/ancestor::seat[1]/@number" />
    <xsl:choose>
      <xsl:when test="starts-with($text, 'pad.') and $seat"><xsl:value-of select="concat('pad', $seat, substring($text, 4))" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$text" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The singular of a group's name, for one of its members: paddles a paddle. -->
  <xsl:template name="singular">
    <xsl:param name="name" />
    <xsl:choose>
      <xsl:when test="substring($name, string-length($name)) = 's'"><xsl:value-of select="substring($name, 1, string-length($name) - 1)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($name, '-one')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- One of a class: a class said in the plural (pads) as one (pad); not
       one ending -is, -ss or -us (debris, grass, cactus). -->
  <xsl:template name="one-of-class">
    <xsl:param name="class" />
    <xsl:choose>
      <xsl:when test="substring($class, string-length($class)) = 's' and not(contains('isu', substring($class, string-length($class) - 1, 1)))"><xsl:call-template name="singular"><xsl:with-param name="name" select="$class" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$class" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- More than one: embers, splashes. -->
  <xsl:template name="plural">
    <xsl:param name="name" />
    <xsl:variable name="last" select="substring($name, string-length($name))" />
    <xsl:variable name="two" select="substring($name, string-length($name) - 1)" />
    <xsl:value-of select="$name" />
    <xsl:choose>
      <xsl:when test="$last = 's' or $last = 'x' or $two = 'sh' or $two = 'ch'">es</xsl:when>
      <xsl:otherwise>s</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What else its kinds give of their own, each a 'yes': a way across
       (a lane's speed), a count of columns, a padding across, a picture of
       another size. Shared by the grids of each target. -->
  <xsl:template name="kind-speed">
    <xsl:param name="grid" select="." />
    <xsl:if test="$grid/group/velocity and count($grid | $loose-grids) != count($loose-grids)">yes</xsl:if>
  </xsl:template>
  <xsl:template name="kind-count">
    <xsl:param name="grid" select="." />
    <xsl:if test="$grid/group/columns">yes</xsl:if>
  </xsl:template>
  <!-- each piece of a kind's row so much lower than the one before (a
       sloping plank); each kind a whole ladder of so many rows -->
  <xsl:template name="kind-slope">
    <xsl:param name="grid" select="." />
    <xsl:if test="$grid/group/slope or ($grid/slope and $grid/group)">yes</xsl:if>
  </xsl:template>
  <xsl:template name="kind-rows">
    <xsl:param name="grid" select="." />
    <xsl:if test="count($grid | $ladder-grids) = count($ladder-grids)">yes</xsl:if>
  </xsl:template>
  <xsl:template name="kind-gap">
    <xsl:param name="grid" select="." />
    <xsl:if test="$grid/group/padding/x">yes</xsl:if>
  </xsl:template>
  <xsl:template name="kind-size">
    <xsl:param name="grid" select="." />
    <xsl:variable name="sizes">
      <xsl:for-each select="$grid/group">
        <xsl:call-template name="kind-size-of" />
        <xsl:text>|</xsl:text>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="first"><xsl:for-each select="$grid/group[1]"><xsl:call-template name="kind-size-of" /></xsl:for-each></xsl:variable>
    <xsl:if test="$grid/group[2]">
      <xsl:call-template name="sizes-differ"><xsl:with-param name="sizes" select="$sizes" /><xsl:with-param name="first" select="$first" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template name="sizes-differ">
    <xsl:param name="sizes" />
    <xsl:param name="first" />
    <xsl:choose>
      <xsl:when test="$sizes = ''" />
      <xsl:when test="substring-before($sizes, '|') != $first">yes</xsl:when>
      <xsl:otherwise><xsl:call-template name="sizes-differ"><xsl:with-param name="sizes" select="substring-after($sizes, '|')" /><xsl:with-param name="first" select="$first" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A kind's picture (of the look $sprite, its first by default): its
     own, or the grid's. -->
  <xsl:template name="kind-picture">
    <xsl:param name="kind" select="." />
    <xsl:param name="sprite" select="$kind/sprite[1]" />
    <xsl:value-of select="($sprite/bitmap/@from | $kind/../sprite/bitmap/@from)[last()]" />
  </xsl:template>

  <!-- A kind's picture's scale: its sprite's, its own picture's, else the
       grid's picture's, as a kind's picture takes what it leaves out from
       the grid's. -->
  <xsl:template name="kind-scale">
    <xsl:param name="kind" select="." />
    <xsl:param name="sprite" select="$kind/sprite[1]" />
    <xsl:variable name="named"><xsl:call-template name="kind-picture"><xsl:with-param name="kind" select="$kind" /><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:variable>
    <xsl:variable name="own" select="/game/pictures/bitmap[@name = $named]" />
    <xsl:variable name="base" select="/game/pictures/bitmap[@name = $kind/../sprite/bitmap/@from]" />
    <xsl:choose>
      <xsl:when test="$sprite/bitmap/scale"><xsl:call-template name="worked-out"><xsl:with-param name="node" select="$sprite/bitmap/scale" /></xsl:call-template></xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="picture-scale"><xsl:with-param name="bitmap" select="($own[scale] | $base[not($own/scale)] | $own[not($base)])[1]" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A kind's picture's colours, a letter's own or the rest's: the grid's
       picture's, then its own picture's, then a colour on its sprite. -->
  <xsl:template name="kind-colors">
    <xsl:param name="kind" select="." />
    <xsl:param name="sprite" select="$kind/sprite[1]" />
    <xsl:variable name="named"><xsl:call-template name="kind-picture"><xsl:with-param name="kind" select="$kind" /><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:variable>
    <xsl:variable name="own" select="/game/pictures/bitmap[@name = $named]" />
    <xsl:variable name="base" select="/game/pictures/bitmap[@name = $kind/../sprite/bitmap/@from][count(. | $own) != count($own)]" />
    <xsl:variable name="given" select="$sprite/bitmap/color" />
    <xsl:variable name="rest" select="($given[not(@char)] | $own/color[not(@char)][not($given[not(@char)])] | $base/color[not(@char)][not($own/color[not(@char)] or $given[not(@char)])])[1]" />
    <rest><xsl:value-of select="normalize-space($rest)" /></rest>
    <xsl:for-each select="$base/color[@char][not(@char = $own/color/@char or @char = $given/@char)] | $own/color[@char][not(@char = $given/@char)] | $given[@char]">
      <letter char="{@char}"><xsl:value-of select="normalize-space(.)" /></letter>
    </xsl:for-each>
  </xsl:template>

  <!-- A grid's looks, a <look> each: a kind's, or each of a kind's own
       looks (lilyrow3-up), or with no kinds the grid's own looks. -->
  <xsl:template name="grid-looks">
    <xsl:param name="grid" select="." />
    <xsl:choose>
      <xsl:when test="count($grid | $marching) = count($marching)">
        <!-- a march's: the grid's pictures, then each row's that differ -->
        <xsl:variable name="named">
          <xsl:for-each select="$grid | $grid/row[sprite]">
            <xsl:variable name="look"><xsl:call-template name="march-look" /></xsl:variable>
            <look name="{$look}" row="{generate-id(self::row)}" />
          </xsl:for-each>
        </xsl:variable>
        <xsl:copy-of select="exsl:node-set($named)/look[not(@name = preceding-sibling::look/@name)]" />
      </xsl:when>
      <xsl:when test="$grid/group and count($grid | $kinded-grids) != count($kinded-grids)">
        <xsl:for-each select="$grid/group">
          <xsl:choose>
            <xsl:when test="count(sprite) &gt; 1">
              <xsl:for-each select="sprite">
                <look name="{concat(../@name, '-', @name)}" kind="{generate-id(..)}" sprite="{generate-id()}" />
              </xsl:for-each>
            </xsl:when>
            <xsl:otherwise><look name="{@name}" kind="{generate-id()}" sprite="{generate-id(sprite[1])}" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
      </xsl:when>
      <xsl:when test="count($grid/sprite) &gt; 1">
        <xsl:for-each select="$grid/sprite">
          <look name="{@name}" kind="" sprite="{generate-id()}" />
        </xsl:for-each>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- A look of a march, its first picture's name but for the picture's
       own name at its end: diamond for diamond-a, the picture of a. -->
  <xsl:template name="march-look">
    <xsl:param name="from" select="." />
    <xsl:variable name="first" select="$from/sprite[1]" />
    <xsl:variable name="picture" select="string($first/bitmap/@from)" />
    <xsl:variable name="end" select="concat('-', $first/@name)" />
    <xsl:choose>
      <xsl:when test="substring($picture, string-length($picture) - string-length($end) + 1) = $end"><xsl:value-of select="substring($picture, 1, string-length($picture) - string-length($end))" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$picture" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A kind's rule written so its kind is "kin": the same for every kind
       of a grid whose looks are its own when one rule serves them all. -->
  <xsl:template name="kind-rule-key">
    <xsl:param name="rule" select="." />
    <xsl:value-of select="concat($rule/@object, '|', $rule/@sprite, '|')" />
    <xsl:for-each select="$rule/*">
      <xsl:value-of select="local-name()" />
      <xsl:for-each select="@*">
        <xsl:choose>
          <xsl:when test="local-name() = 'object' and . = $rule/../../@name"> object=kin</xsl:when>
          <xsl:otherwise><xsl:value-of select="concat(' ', local-name(), '=', .)" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:value-of select="concat('[', normalize-space(.), '];')" />
    </xsl:for-each>
  </xsl:template>

  <!-- Floe::Kind::Row1: a kind of a grid whose looks are its own. -->
  <xsl:template name="kind-name">
    <xsl:param name="kind" select="." />
    <xsl:call-template name="record-name"><xsl:with-param name="object" select="$kind/.." /></xsl:call-template>
    <xsl:text>::Kind::</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$kind/@name" /></xsl:call-template>
  </xsl:template>

  <!-- The look a kind's cells start with, or one of its own looks: its
       name in the grid's looks. -->
  <xsl:template name="kind-look">
    <xsl:param name="kind" select="." />
    <xsl:param name="sprite" select="$kind/sprite[1]" />
    <xsl:choose>
      <xsl:when test="count($kind/sprite) &gt; 1"><xsl:value-of select="concat($kind/@name, '-', $sprite/@name)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$kind/@name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Things that turn: their picture drawn turned by their heading, in
       a square every turn of it fits (its diagonal across, as the engine's). -->
  <xsl:variable name="turners" select="$things[heading or parent::group/heading]" />
  <!-- and squads that turn: each its heading, in its record -->
  <xsl:variable name="turning-squads" select="$squads[heading]" />
  <!-- How many of a squad in parts a scene lets in: the members of each
       part it, or the scene it is from=, makes ready, or that none keeps
       waiting. -->
  <xsl:template name="parted-count">
    <xsl:param name="squad" select="." />
    <xsl:param name="scene" />
    <xsl:param name="from" select="1" />
    <xsl:param name="total" select="0" />
    <xsl:choose>
      <xsl:when test="$from &gt; count($squad/group)"><xsl:value-of select="$total" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="part" select="$squad/group[$from]" />
        <xsl:variable name="ready"><xsl:call-template name="part-ready"><xsl:with-param name="part" select="$part" /><xsl:with-param name="scene" select="$scene" /></xsl:call-template></xsl:variable>
        <xsl:call-template name="parted-count">
          <xsl:with-param name="squad" select="$squad" />
          <xsl:with-param name="scene" select="$scene" />
          <xsl:with-param name="from" select="$from + 1" />
          <xsl:with-param name="total" select="$total + number($ready = 'yes') * count($part/member)" />
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="part-ready">
    <xsl:param name="part" />
    <xsl:param name="scene" />
    <xsl:variable name="said" select="$scene/objects/group[@name = $part/@name]/*[self::waiting or self::ready]" />
    <xsl:choose>
      <xsl:when test="$said/self::ready">yes</xsl:when>
      <xsl:when test="$said/self::waiting">no</xsl:when>
      <xsl:when test="$scene/@from"><xsl:call-template name="part-ready"><xsl:with-param name="part" select="$part" /><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /></xsl:call-template></xsl:when>
      <xsl:when test="$part/waiting">no</xsl:when>
      <xsl:otherwise>yes</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- whether any heading changes, set or by a turn to chase or aim: else
       each is the number the file gives -->
  <xsl:variable name="headings-change" select="boolean(//*[self::set or self::inc or self::dec][@variable = 'heading' or substring-after(@variable, '.') = 'heading'] | //*[heading]/timers/timer/*[self::chase or self::aim or self::follow] | //action/turn | //action/swing)" />
  <!-- gun1.heading, or 45 when no heading changes -->
  <xsl:template name="heading-of">
    <xsl:param name="thing" />
    <xsl:param name="named" />
    <xsl:choose>
      <xsl:when test="($thing/heading | $thing/parent::group/heading)[last()]/@update = 'live'"><xsl:value-of select="concat($named, '.heading()')" /></xsl:when>
      <xsl:when test="$headings-change"><xsl:value-of select="concat($named, '.heading')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="normalize-space(($thing/heading | $thing/parent::group/heading)[last()])" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- How wide (x) or high (y) a picture is drawn: the square it turns
       in, for a thing that turns. -->
  <xsl:template name="picture-extent">
    <xsl:param name="bitmap" />
    <xsl:param name="axis" />
    <xsl:param name="turned" select="false()" />
    <xsl:variable name="scale"><xsl:call-template name="picture-scale"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:variable>
    <xsl:variable name="width" select="string-length(normalize-space($bitmap/row[1])) * $scale" />
    <xsl:variable name="height" select="count($bitmap/row) * $scale" />
    <xsl:choose>
      <xsl:when test="$turned"><xsl:value-of select="ceiling(math:sqrt($width * $width + $height * $height))" /></xsl:when>
      <xsl:when test="$axis = 'x'"><xsl:value-of select="$width" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$height" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- How many across a picture's pixel is: its <scale>, its style's, or 1,
       worked out. -->
  <xsl:template name="picture-scale">
    <xsl:param name="bitmap" />
    <xsl:variable name="style" select="/game/styles/style[@name = $bitmap/@style]" />
    <xsl:choose>
      <xsl:when test="$bitmap/scale"><xsl:call-template name="worked-out"><xsl:with-param name="node" select="$bitmap/scale" /></xsl:call-template></xsl:when>
      <xsl:when test="$style/scale"><xsl:call-template name="worked-out"><xsl:with-param name="node" select="$style/scale" /></xsl:call-template></xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A value of numbers and the game's variables, worked out: 4 for
       pixel - 1 when pixel is 5. -->
  <xsl:template name="worked-out">
    <xsl:param name="node" />
    <xsl:variable name="tag" select="$node/*[1]" />
    <xsl:variable name="text" select="normalize-space($node)" />
    <xsl:choose>
      <xsl:when test="not($tag) and string(number($text)) != 'NaN'"><xsl:value-of select="number($text)" /></xsl:when>
      <xsl:when test="not($tag)"><xsl:call-template name="worked-out"><xsl:with-param name="node" select="/game/variables/variable[@name = $text]" /></xsl:call-template></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="first"><xsl:call-template name="worked-out"><xsl:with-param name="node" select="$tag/value[1]" /></xsl:call-template></xsl:variable>
        <xsl:variable name="second"><xsl:call-template name="worked-out"><xsl:with-param name="node" select="$tag/value[2]" /></xsl:call-template></xsl:variable>
        <xsl:choose>
          <xsl:when test="local-name($tag) = 'add'"><xsl:value-of select="$first + $second" /></xsl:when>
          <xsl:when test="local-name($tag) = 'subtract'"><xsl:value-of select="$first - $second" /></xsl:when>
          <xsl:when test="local-name($tag) = 'multiply'"><xsl:value-of select="$first * $second" /></xsl:when>
          <xsl:when test="local-name($tag) = 'divide'"><xsl:value-of select="$first div $second" /></xsl:when>
          <xsl:otherwise>NaN</xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A pitch in hertz: a number as it is, or a note (a letter, a sharp or
       flat, an octave; A4 is 440) to a hundredth. -->
  <xsl:template name="hertz">
    <xsl:param name="pitch" />
    <xsl:choose>
      <xsl:when test="string(number($pitch)) != 'NaN'"><xsl:value-of select="$pitch" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="letter" select="translate(substring($pitch, 1, 1), 'abcdefg', 'ABCDEFG')" />
        <xsl:variable name="accidental" select="substring($pitch, 2, 1)" />
        <xsl:variable name="shift" select="number($accidental = '#') - number($accidental = 'b')" />
        <xsl:variable name="octave" select="number(substring($pitch, 2 + number($shift != 0)))" />
        <xsl:variable name="letter-at" select="string-length(substring-before('A_B_C_D_E_F_G', $letter)) div 2" />
        <xsl:variable name="midi" select="($octave + 1) * 12 + number(substring('09110002040507', 1 + 2 * $letter-at, 2)) + $shift" />
        <xsl:value-of select="format-number(440 * math:power(2, ($midi - 69) div 12), '0.##')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- impColors: a picture's palette, by its name, or by its style's when
       it has none of its own. -->
  <xsl:template name="palette-name">
    <xsl:param name="bitmap" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name">
        <xsl:choose>
          <xsl:when test="$bitmap/color or not($bitmap/@style)">
            <!-- one palette for a picture's frames of the same colours,
                 spark-a and spark-b: sparkColors -->
            <xsl:variable name="name" select="string($bitmap/@name)" />
            <xsl:variable name="stem" select="substring($name, 1, string-length($name) - 2)" />
            <xsl:variable name="key"><xsl:call-template name="palette-key"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:variable>
            <xsl:variable name="same">
              <xsl:if test="substring($name, string-length($name) - 1, 1) = '-'">
                <xsl:for-each select="$colored-pictures[color or not(@style)][@name != $name][substring(@name, 1, string-length(@name) - 2) = $stem][substring(@name, string-length(@name) - 1, 1) = '-']">
                  <xsl:variable name="each"><xsl:call-template name="palette-key"><xsl:with-param name="bitmap" select="." /></xsl:call-template></xsl:variable>
                  <xsl:if test="$each = $key">x</xsl:if>
                </xsl:for-each>
              </xsl:if>
            </xsl:variable>
            <xsl:choose>
              <xsl:when test="$same != ''"><xsl:value-of select="concat($stem, ' colors')" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat($name, ' colors')" /></xsl:otherwise>
            </xsl:choose>
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($bitmap/@style, ' colors')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- What a picture's own colours are, so two the same are one palette. -->
  <xsl:template name="palette-key">
    <xsl:param name="bitmap" />
    <xsl:variable name="style" select="/game/styles/style[@name = $bitmap/@style]" />
    <xsl:for-each select="$bitmap/color | $style/color[not(@char = $bitmap/color/@char)][@char or not($bitmap/color[not(@char)])]">
      <xsl:value-of select="concat(@char, '=', normalize-space(.), ';')" />
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
