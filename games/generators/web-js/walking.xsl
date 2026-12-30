<?xml version="1.0" encoding="UTF-8"?>
<!-- walking.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <map> of tiles, drawn by its rows, and what walks it with a <maze>: in the
     middle of its lanes, choosing its way in the middle of each tile, never into
     what is a wall to it. <go> has it take a way at the first tile it can, <hunt>
     go for something and <wander> take any way. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="objects/map[not(cells)]" mode="knows">
    <xsl:if test="not(tile and (row or $scenes/map[@name = current()/@name]))">with no &lt;tile&gt; or no rows</xsl:if>
  </xsl:template>
  <xsl:template match="group/@map | group/@char | on-tile | on-tile/@*" mode="knows" />

  <xsl:variable name="tiled" select="(/game/states | /game/states/state)/objects/map[not(cells)]" />
  <xsl:variable name="walkers" select="$kinds[maze]" />
  <!-- Whether one may stand between two tiles: put there, or stopped. -->
  <xsl:variable name="between-tiles" select="boolean($walkers[.//on-tile/@between] or $walkers/ancestor-or-self::*[self::object or self::group]//stop)" />

  <!-- x: at.x - 32 / 2, at one of the group's tiles; or the only one of its letter -->
  <xsl:template match="on-tile" mode="operation">
    <xsl:choose>
      <xsl:when test="@map">
        <xsl:text>tilesOf(</xsl:text><xsl:apply-templates select="$tiled[@name = current()/@map]" mode="called" />
        <xsl:value-of select="', '" /><xsl:apply-templates select="@char" mode="letter" /><xsl:value-of select="concat(')[0].', @axis)" />
        <xsl:if test="@between = 'right' and @axis = 'x' or @between = 'down' and @axis = 'y'">
          <xsl:text> + </xsl:text><xsl:apply-templates select="$tiled[@name = current()/@map]" mode="called" /><xsl:value-of select="concat('.tile', substring('Width Height', 1 + 6 * (@axis = 'y'), 5 + (@axis = 'y')), ' / 2')" />
        </xsl:if>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('at.', @axis)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="@char" mode="letter">
    <xsl:text>'</xsl:text><xsl:call-template name="quoted"><xsl:with-param name="text" select="string(.)" /><xsl:with-param name="marks" select="&quot;'\&quot;" /></xsl:call-template><xsl:text>'</xsl:text>
  </xsl:template>
  <!-- tilesOf(garden, '.') -->
  <xsl:template match="group" mode="its-tiles">
    <xsl:text>tilesOf(</xsl:text><xsl:apply-templates select="$tiled[@name = current()/@map]" mode="called" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="@char" mode="letter" /><xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template name="tile-maps">
    <xsl:if test="$tiled">
      <xsl:text>&#10;// A map drawn by its rows, a letter a tile: the things of a letter start on its tiles.&#10;</xsl:text>
      <xsl:for-each select="$tiled">
        <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = {
  x: </xsl:text><xsl:apply-templates select="position/x" mode="value" /><xsl:if test="not(position/x)">0</xsl:if>
        <xsl:text>, y: </xsl:text><xsl:apply-templates select="position/y" mode="value" /><xsl:if test="not(position/y)">0</xsl:if>
        <xsl:text>,
  tileWidth: </xsl:text><xsl:apply-templates select="tile/width" mode="value" />
        <xsl:text>, tileHeight: </xsl:text><xsl:apply-templates select="tile/height" mode="value" />
        <xsl:text>,
</xsl:text>
        <xsl:if test="row"><xsl:text>  rows: [
</xsl:text>
          <xsl:apply-templates select="row" mode="row-of-letters" />
          <xsl:text>  ],
</xsl:text></xsl:if>
        <xsl:text>};
</xsl:text>
      </xsl:for-each>
      <xsl:text>
// The middles of the tiles that have a letter.
function tilesOf({ x, y, tileWidth, tileHeight, rows }, letter) {
  const tiles = [];
  rows.forEach((letters, row) => [...letters].forEach((one, column) => {
    if (one === letter) tiles.push({ x: x + (column + 0.5) * tileWidth, y: y + (row + 0.5) * tileHeight });
  }));
  return tiles;
}

</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- maze.rows = room.maze; -->
  <xsl:template match="map" mode="its-rows">
    <xsl:variable name="name"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:value-of select="concat($name, '.rows = ', $scene-one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
  </xsl:template>

  <!-- What walks. -->
  <xsl:template match="maze/@map | maze/wall | wall/@class | wall/@sprite" mode="knows" />
  <xsl:template match="object/maze | group/maze" mode="knows"><xsl:if test="not(@map = $tiled/@name)">of a map that is not one of tiles</xsl:if></xsl:template>

  <!-- <slow class="tunnel">0.5</slow>: so much of its speed on the tiles of those -->
  <xsl:template match="maze/slow | slow/@class" mode="knows" />
  <xsl:template match="maze/slow[2]" mode="knows" priority="2">a second time</xsl:template>
  <xsl:variable name="slowed" select="$walkers/maze/slow" />

  <!-- Seen from the side: it climbs what is a ladder, stands on some things, and falls
       where nothing holds it up. -->
  <xsl:template match="maze/ladder | maze/stand | maze/falling | ladder/@class | stand/@class" mode="knows" />
  <xsl:template match="maze[not(ladder)][//maze/ladder]" mode="knows" priority="2">seen from above beside one seen from the side</xsl:template>
  <xsl:variable name="upright" select="boolean($walkers/maze/ladder)" />
  <xsl:variable name="stood-on" select="$upright and $walkers/maze/stand" />

  <!-- walls: () => [...hedges, ...gates], or by how it looks -->
  <xsl:template match="object | group" mode="walk-fields">
    <xsl:param name="indent" />
    <xsl:if test="maze">
      <xsl:value-of select="concat($indent, 'map: ')" /><xsl:apply-templates select="$tiled[@name = current()/maze/@map]" mode="called" /><xsl:text>,&#10;</xsl:text>
      <xsl:variable name="one"><xsl:if test="maze/wall/@sprite"><xsl:apply-templates select="." mode="one" /></xsl:if></xsl:variable>
      <xsl:value-of select="concat($indent, 'walls: ', substring('()', 1, 2 * ($one = '')), $one, ' =&gt; ')" />
      <xsl:choose>
        <xsl:when test="$one = ''">
          <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/maze/wall/@class]" /></xsl:call-template>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="plain" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/maze/wall[not(@sprite)]/@class]" />
          <xsl:text>[</xsl:text>
          <xsl:call-template name="listed"><xsl:with-param name="things" select="$plain" /></xsl:call-template>
          <xsl:for-each select="maze/wall[@sprite][not(@class = preceding-sibling::wall/@class)]">
            <xsl:if test="$plain or position() &gt; 1">, </xsl:if>
            <xsl:text>...(</xsl:text>
            <xsl:for-each select="../wall[@sprite][@class = current()/@class]">
              <xsl:if test="position() &gt; 1"> || </xsl:if>
              <xsl:value-of select="concat($one, &quot;.look === '&quot;)" /><xsl:value-of select="concat(@sprite, &quot;'&quot;)" />
            </xsl:for-each>
            <xsl:text> ? </xsl:text>
            <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/@class]" /></xsl:call-template>
            <xsl:text> : [])</xsl:text>
          </xsl:for-each>
          <xsl:text>]</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="maze/ladder">
        <xsl:value-of select="concat(',&#10;', $indent, 'ladders: () =&gt; ')" />
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/maze/ladder/@class]" /></xsl:call-template>
        <xsl:if test="maze/stand">
          <xsl:value-of select="concat(',&#10;', $indent, 'stands: () =&gt; ')" />
          <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/maze/stand/@class]" /></xsl:call-template>
        </xsl:if>
        <xsl:value-of select="concat(',&#10;', $indent, 'falling: ')" /><xsl:apply-templates select="maze/falling" mode="value" />
      </xsl:if>
      <xsl:for-each select="maze/slow">
        <xsl:value-of select="concat(',&#10;', $indent, 'slows: () =&gt; ')" />
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/@class]" /></xsl:call-template>
        <xsl:value-of select="concat(',&#10;', $indent, 'slowed: ')" /><xsl:apply-templates select="." mode="value" />
      </xsl:for-each>
      <xsl:value-of select="concat(',&#10;', $indent, &quot;facing: '&quot;, substring('up', 1, 2 * not(facing)), normalize-space(facing), &quot;',&#10;&quot;, $indent, 'walk: undefined,&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- <go>, <hunt> and <wander> are given to it, and are what it does from then on. -->
  <xsl:template match="action/hunt | timer/hunt | condition/hunt | then/hunt | hunt/@object | hunt/search | search/tiles | hunt/ahead | hunt/with[not(node())] | with/@object | hunt/retreat | retreat/@object | otherwise/hunt" mode="knows">
    <xsl:if test="self::hunt and not(ancestor::*[self::object or self::group][.//maze or rides])">by what walks no map</xsl:if>
  </xsl:template>
  <xsl:template match="action/wander | timer/wander | condition/wander | then/wander | otherwise/wander" mode="knows">
    <xsl:if test="not(ancestor::*[self::object or self::group][.//maze or rides])">by what walks no map</xsl:if>
  </xsl:template>

  <!-- how each looks for its way: only what some game names is written -->
  <xsl:template match="search/@method" mode="knows" />
  <xsl:variable name="breadths" select="//hunt/search[not(@method) or @method = 'breadth'][not(tiles)]" />
  <xsl:variable name="slow-breadths" select="//hunt/search[not(@method) or @method = 'breadth'][tiles]" />
  <xsl:variable name="shareds" select="//hunt/search[@method = 'shared']" />
  <xsl:variable name="dijkstras" select="//hunt/search[@method = 'dijkstra']" />
  <xsl:variable name="astars" select="//hunt/search[@method = 'astar']" />
  <xsl:variable name="searches-differ" select="number(boolean($breadths)) + number(boolean($slow-breadths)) + number(boolean($shareds)) + number(boolean($dijkstras)) + number(boolean($astars)) &gt; 1" />
  <xsl:template match="search" mode="function">
    <xsl:choose><xsl:when test="@method = 'shared'">sharedMap</xsl:when><xsl:when test="@method = 'dijkstra'">dijkstra</xsl:when><xsl:when test="@method = 'astar'">aStar</xsl:when><xsl:when test="tiles">byLastSearch</xsl:when><xsl:otherwise>breadthFirst</xsl:otherwise></xsl:choose>
  </xsl:template>

  <xsl:template match="hunt" mode="do">
    <xsl:param name="it" />
    <xsl:variable name="quarry" select="$objects[@name = current()/@object]" />
    <xsl:value-of select="concat('hunt(', $it, ', ')" />
    <xsl:choose>
      <xsl:when test="$quarry"><xsl:apply-templates select="$quarry" mode="called" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text><xsl:apply-templates select="." mode="lead-value" />
    <xsl:if test="$how and (ahead | with | retreat | search)">
      <xsl:text>, { </xsl:text>
      <xsl:for-each select="ahead | with | retreat | search">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:choose>
          <xsl:when test="self::search and $searches-differ and $walkers"><xsl:text>search: </xsl:text><xsl:apply-templates select="." mode="function" /></xsl:when>
          <xsl:when test="self::search and (//hunt[not(search)] or not($walkers) or not($slow-breadths))">search: true</xsl:when>
          <xsl:when test="self::with"><xsl:text>partner: </xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="called" /></xsl:when>
          <xsl:when test="self::retreat"><xsl:text>corner: </xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="called" /><xsl:text>, within: </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:when>
          <xsl:when test="self::ahead"><xsl:text>ahead: </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:when>
        </xsl:choose>
        <xsl:if test="count(. | $slow-breadths) = count($slow-breadths) and $walkers"><xsl:value-of select="concat(substring(', ', 1, 2 * boolean(//hunt[not(search)] or $searches-differ)), 'tiles: ', normalize-space(tiles))" /></xsl:if>
      </xsl:for-each>
      <xsl:text> }</xsl:text>
    </xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="hunt[@object][not(@object = //objects//*[self::object or self::member]/@name)]" mode="knows" priority="3">of a group</xsl:template>
  <xsl:template match="hunt/with | hunt/retreat" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(@object = $objects/@name)">of what is not one thing</xsl:when>
      <xsl:when test="not($walkers)">along lines</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- what a hunt may say besides -->
  <xsl:variable name="how" select="//hunt/ahead or //hunt/with or //hunt/retreat or //hunt/search and //hunt[not(search)] or ($searches-differ or $slow-breadths) and $walkers" />
  <xsl:variable name="aimed" select="//hunt/with or //hunt/retreat" />
  <xsl:template match="wander" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('wander(', $it, ', ')" /><xsl:apply-templates select="." mode="lead-value" /><xsl:text>);</xsl:text></xsl:template>

  <xsl:template name="walk-go">
    <xsl:text>
// Goes a way at a speed, from the first tile where it can.
function go(walker, way, speed) {
  walker.walk = { speed, wish: way };
}
</xsl:text>
  </xsl:template>
  <xsl:template match="hunt" mode="function-of">
    <xsl:text>
// Goes for another thing: </xsl:text><xsl:choose><xsl:when test="$walkers">at each tile</xsl:when><xsl:otherwise>where lines meet</xsl:otherwise></xsl:choose><xsl:text> it takes the way that </xsl:text>
    <xsl:choose>
      <xsl:when test="not($walkers)">is the shortest to it</xsl:when>
      <xsl:when test="not(//hunt[not(search)])">is the shortest to it</xsl:when>
      <xsl:otherwise>
        <xsl:text>brings it nearest</xsl:text>
        <xsl:if test="//hunt/ahead">
// to it, or to so many tiles ahead of it</xsl:if>
        <xsl:if test="//hunt/with">
// (with a partner, to as far beyond that as the partner is on the other side)</xsl:if>
        <xsl:if test="//hunt/retreat">
// (within so many tiles of it, to a corner instead)</xsl:if>
        <xsl:if test="//hunt/search">,
// or with `search` the shortest one there</xsl:if>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>.
function hunt(walker, quarry, speed</xsl:text><xsl:if test="$how">, how</xsl:if><xsl:text>) {
  walker.walk = { speed, quarry</xsl:text><xsl:if test="$how">, ...how</xsl:if><xsl:text> };
}
</xsl:text>
  </xsl:template>
  <xsl:template match="wander" mode="function-of">
    <xsl:text>
// Takes any way </xsl:text><xsl:choose><xsl:when test="$walkers">at each tile</xsl:when><xsl:otherwise>where lines meet</xsl:otherwise></xsl:choose><xsl:if test="not($upright)">, but never back</xsl:if><xsl:text>.
function wander(walker, speed) {
  walker.walk = { speed };
}
</xsl:text>
  </xsl:template>

  <xsl:template name="walking">
    <xsl:if test="$walkers">
      <xsl:variable name="hunts" select="$walkers/ancestor-or-self::*[self::object or self::group]//hunt" />
      <xsl:variable name="wanders" select="$walkers/ancestor-or-self::*[self::object or self::group]//wander" />
      <xsl:variable name="walls-walk" select="$walkers[ancestor-or-self::*[@class][1]/@class = $walkers/maze/wall/@class]" />
      <xsl:variable name="planned" select="$upright and $untouched and $hunts[search]" />
      <xsl:variable name="searches" select="$hunts[search]" />
      <xsl:variable name="nears" select="$hunts[not(search)]" />
      <xsl:text>
// Walking a map: a step each way, by columns and rows. Of ways as good as each
// other the first is taken.
const ways = { up: [0, -1], left: [-1, 0], down: [0, 1], right: [1, 0] };
</xsl:text>
      <xsl:if test="$walkers/heading"><xsl:text>const headings = { up: 0, right: 90, down: 180, left: 270 };&#10;</xsl:text></xsl:if>
      <xsl:text>const back = { up: 'down', left: 'right', down: 'up', right: 'left' };

// Those that walk go along the middle of its lanes and choose their way in the
// middle of each tile.</xsl:text>
      <xsl:if test="$upright"><xsl:text> Seen from the side: what nothing holds up falls, told to
// walk or not.</xsl:text></xsl:if>
      <xsl:text>
function walkAll(seconds) {
  for (const walker of </xsl:text>
      <xsl:choose>
        <xsl:when test="$gathered">current().movers</xsl:when>
        <xsl:when test="$some-still">current().moving ?? current().things</xsl:when>
        <xsl:otherwise>current().things</xsl:otherwise>
      </xsl:choose>
      <xsl:text>) {
</xsl:text>
      <xsl:choose>
        <xsl:when test="$upright"><xsl:text>    if (walker.falling</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    if (walker.walk</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$hides"> &amp;&amp; walker.visible</xsl:if><xsl:if test="$walkers[count(. | $leaping) = count($leaping)]"> &amp;&amp; !walker.leap</xsl:if><xsl:if test="$walkers[count(. | $followers) = count($followers)]"> &amp;&amp; !walker.onPath</xsl:if><xsl:text>) walk(walker, seconds);
  }
}

function walk(walker, seconds) {
</xsl:text><xsl:if test="$slow-breadths"><xsl:text>  if (walker.walk</xsl:text><xsl:if test="$upright">?</xsl:if><xsl:text>.tiles) searchOn(walker, seconds);
</xsl:text></xsl:if><xsl:text>  const { map, facing } = walker;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$upright"><xsl:text>  const tile = tileUnder(map, walker);
  const onMap = isTile(map, tile);
  const held = !onMap || isHeld(walker, tile, shutTiles(walker));
  const falls = !held || walker.velocityY &gt; 0 &amp;&amp; !isLadder(walker, tile) &amp;&amp; !isLadder(walker, nextTile(tile, 'down'));
  const { wish } = walker.walk ?? {};
  const speed = walker.walk &amp;&amp; !falls ? walker.walk.speed : walker.falling;
</xsl:text></xsl:when>
        <xsl:when test="$slowed"><xsl:text>  const { wish } = walker.walk;
  const tile = tileUnder(map, walker);
  const onMap = isTile(map, tile);
  const speed = walker.walk.speed * shareOf(walker, tile);
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  const { speed, wish } = walker.walk;
  const tile = tileUnder(map, walker);
  const onMap = isTile(map, tile);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  // where it is in the middle of its tile
  const x = map.x + (tile[0] + 0.5) * map.tileWidth - walker.width / 2;
  const y = map.y + (tile[1] + 0.5) * map.tileHeight - walker.height / 2;
  if (!isMoving(walker)) {
    if (!onMap</xsl:text><xsl:if test="$upright"> || held &amp;&amp; !walker.walk</xsl:if><xsl:text>) return;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$between-tiles"><xsl:text>    const way = chooseWay(walker, tile);
    const [across, down] = ways[way] ?? [0, 0];
    // one between two tiles goes on along that way from there
    if (!(across &amp;&amp; walker.y === y || down &amp;&amp; walker.x === x)) {
      walker.x = x;
      walker.y = y;
    }
    setOff(walker, way, speed);
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    walker.x = x;
    walker.y = y;
    setOff(walker, chooseWay(walker, tile), speed);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>    return;
  }
  const [across, down] = ways[facing];
  if (across) walker.y = y;
  else walker.x = x;
</xsl:text>
      <xsl:if test="$upright"><xsl:text>  // it turns at once, but not in a fall&#10;</xsl:text></xsl:if>
      <xsl:text>  if (wish === back[facing]</xsl:text><xsl:if test="$upright"> &amp;&amp; (across || isLadder(walker, tile))</xsl:if><xsl:text>) {
    setOff(walker, wish, speed);
    return;
  }
  const ahead = (x - walker.x) * across + (y - walker.y) * down;
  if (!onMap || ahead &lt; -0.01 || ahead >= speed * seconds - 0.01) {
    setOff(walker, facing, speed);
    return;
  }
  // round the corner exactly in the middle: as far before it on the new way as
  // it was on the old one
  const way = chooseWay(walker, tile);
  const [nextAcross, nextDown] = ways[way] ?? [0, 0];
  walker.x = x - nextAcross * ahead;
  walker.y = y - nextDown * ahead;
  setOff(walker, way, speed);
}

// Sends it a way, or nowhere.
function setOff(walker, way, speed) {
  const [across, down] = ways[way] ?? [0, 0];
  walker.velocityX = across * speed;
  walker.velocityY = down * speed;
  walker.facing = way ?? walker.facing;
</xsl:text>
      <xsl:if test="$walkers/heading"><xsl:text>  if ('heading' in walker) walker.heading = headings[way] ?? walker.heading;
</xsl:text></xsl:if>
      <xsl:text>}

function isMoving(thing) {
  return thing.velocityX !== 0 || thing.velocityY !== 0;
}

// The tile the middle of a thing is on: its column and its row, from 0.
function tileUnder(map, thing) {
  return [
    Math.floor((thing.x + thing.width / 2 - map.x) / map.tileWidth),
    Math.floor((thing.y + thing.height / 2 - map.y) / map.tileHeight),
  ];
}

function isTile(map, [column, row]) {
  return map.rows[row]?.[column] !== undefined;
}

function nextTile([column, row], way) {
  return [column + ways[way][0], row + ways[way][1]];
}

</xsl:text>
      <xsl:if test="$slowed"><xsl:text>// How much of its speed it has on a tile.
function shareOf(walker, tile) {
  const slow = walker.slows</xsl:text><xsl:if test="$walkers/maze[not(slow)]">?.</xsl:if><xsl:text>().some(one =&gt; `${tileUnder(walker.map, one)}` === `${tile}`);
  return slow ? walker.slowed : 1;
}

</xsl:text></xsl:if>
      <xsl:text>// The tiles that are shut to it: '3,4' of each where there is a wall</xsl:text>
      <xsl:if test="$untouched"> that can be
// touched<xsl:if test="$planned">, or as it plans of any</xsl:if></xsl:if>
      <xsl:if test="$walls-walk">; one on the
// move is none</xsl:if>
      <xsl:text>.
function shutTiles(walker</xsl:text><xsl:if test="$planned">, planning = false</xsl:if><xsl:text>) {
  const walls = walker.walls(</xsl:text><xsl:if test="$walkers/maze/wall/@sprite">walker</xsl:if><xsl:text>)</xsl:text>
      <xsl:variable name="open">
        <xsl:if test="$hides"> &amp;&amp; wall.visible</xsl:if>
        <xsl:if test="$untouched"> &amp;&amp; <xsl:if test="$planned">(planning || </xsl:if>wall.touchable !== false<xsl:if test="$planned">)</xsl:if></xsl:if>
        <xsl:if test="$walls-walk"> &amp;&amp; !isMoving(wall)</xsl:if>
      </xsl:variable>
      <xsl:if test="$open != ''">.filter(wall => <xsl:value-of select="substring($open, 5)" />)</xsl:if>
      <xsl:text>;
  return new Set(walls.map(wall => `${tileUnder(walker.map, wall)}`));
}

</xsl:text>
      <xsl:if test="$upright">
        <xsl:text>// Whether there is a ladder on a tile.
function isLadder(walker, tile) {
  return walker.ladders().some(ladder => </xsl:text><xsl:if test="$hides">ladder.visible &amp;&amp; </xsl:if><xsl:text>`${tileUnder(walker.map, ladder)}` === `${tile}`);
}

// Held up on a tile: by a ladder there, or by the bottom of the map, a wall</xsl:text>
        <xsl:choose><xsl:when test="$stood-on">,
// a ladder or what it stands on under it.</xsl:when><xsl:otherwise> or
// a ladder under it.</xsl:otherwise></xsl:choose>
        <xsl:text>
function isHeld(walker, tile, shut) {
  const under = nextTile(tile, 'down');
  if (isLadder(walker, tile) || !isTile(walker.map, under) || shut.has(`${under}`) || isLadder(walker, under)) return true;
  return </xsl:text>
        <xsl:choose>
          <xsl:when test="$stood-on"><xsl:text>walker.stands</xsl:text><xsl:if test="$walkers/maze[not(stand)]">?.</xsl:if><xsl:text>().some(one => one !== walker</xsl:text><xsl:if test="$hides"> &amp;&amp; one.visible</xsl:if><xsl:text> &amp;&amp; `${tileUnder(walker.map, one)}` === `${under}`)</xsl:text></xsl:when>
          <xsl:otherwise>false</xsl:otherwise>
        </xsl:choose>
        <xsl:text>;
}

// Whether it may step a way from a tile: not into a wall, only down where nothing
// holds it up, up a ladder only, and down one or onto one.
function canStep(walker, tile, way, shut) {
  const next = nextTile(tile, way);
  if (!isTile(walker.map, next) || shut.has(`${next}`)) return false;
  if (!isHeld(walker, tile, shut)) return way === 'down';
  if (way === 'up') return isLadder(walker, tile);
  if (way === 'down') return isLadder(walker, tile) || isLadder(walker, next);
  return true;
}

</xsl:text>
      </xsl:if>
      <xsl:text>// The way it takes from a tile; none when it can go nowhere.
function chooseWay(walker, tile) {
  const { map, facing } = walker;
  const { wish</xsl:text><xsl:if test="$hunts">, quarry</xsl:if><xsl:text> } = walker.walk</xsl:text><xsl:if test="$upright"> ?? {}</xsl:if><xsl:text>;
  const shut = shutTiles(walker);
  const moving = isMoving(walker);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$upright"><xsl:text>  const isOpen = way => canStep(walker, tile, way, shut);
  if (!isHeld(walker, tile, shut)) return isOpen('down') ? 'down' : undefined;
  if (!walker.walk) return undefined;
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  const isOpen = way => {
    const next = nextTile(tile, way);
    return isTile(map, next) ? !shut.has(`${next}`) : moving &amp;&amp; way === facing;
  };
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  if (wish) return [wish, moving &amp;&amp; facing].find(way => way &amp;&amp; isOpen(way));
</xsl:text>
      <xsl:if test="$hunts or $wanders">
        <xsl:choose>
          <xsl:when test="$upright"><xsl:text>  const open = Object.keys(ways).filter(isOpen);
  if (!open.length) return undefined;
</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>  const open = Object.keys(ways).filter(way => isOpen(way) &amp;&amp; !(moving &amp;&amp; way === back[facing]));
  if (!open.length) return moving &amp;&amp; isOpen(back[facing]) ? back[facing] : undefined;
</xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="$wanders">
          <xsl:text>  </xsl:text><xsl:if test="$hunts">if (!quarry) </xsl:if><xsl:text>return open[Math.floor(</xsl:text><xsl:value-of select="substring('Math.', 1, 5 * not($demo))" /><xsl:text>random() * open.length)];
</xsl:text>
        </xsl:if>
        <xsl:if test="$hunts">
          <xsl:if test="$hides"><xsl:text>  if (!quarry.visible) return moving &amp;&amp; open.includes(facing) ? facing : open[0];&#10;</xsl:text></xsl:if>
          <xsl:if test="$searches">
            <xsl:variable name="planning"><xsl:choose><xsl:when test="$planned">shutTiles(walker, true)</xsl:when><xsl:otherwise>shut</xsl:otherwise></xsl:choose></xsl:variable>
            <xsl:text>  const shortest = </xsl:text>
            <xsl:choose>
              <xsl:when test="$searches-differ">walker.walk.search<xsl:if test="$nears">?.</xsl:if></xsl:when>
              <xsl:otherwise><xsl:if test="$nears">walker.walk.search &amp;&amp; </xsl:if><xsl:apply-templates select="$searches[1]/search" mode="function" /></xsl:otherwise>
            </xsl:choose>
            <xsl:value-of select="concat('(walker, tile, tileUnder(map, quarry), open, ', $planning, ');&#10;')" />
            <xsl:text>  if (shortest) return shortest;&#10;</xsl:text>
          </xsl:if>
          <xsl:text>  const [column, row] = tile;
  const [toX, toY] = </xsl:text>
          <xsl:choose>
            <xsl:when test="$aimed">goalOf(walker)</xsl:when>
            <xsl:when test="$hunts/ahead">aheadOf(quarry, walker.walk.ahead)</xsl:when>
            <xsl:otherwise>[quarry.x + quarry.width / 2, quarry.y + quarry.height / 2]</xsl:otherwise>
          </xsl:choose>
          <xsl:text>;
  return leastOf(open, way => Math.hypot(
    map.x + (column + ways[way][0] + 0.5) * map.tileWidth - toX,
    map.y + (row + ways[way][1] + 0.5) * map.tileHeight - toY,
  ));
</xsl:text>
        </xsl:if>
      </xsl:if>
      <xsl:text>}
</xsl:text>
      <xsl:if test="$hunts">
        <xsl:text>
// The first of some for which a number is the least.
function leastOf(some, numberOf) {
  return some.reduce((best, one) => numberOf(one) &lt; numberOf(best) ? one : best);
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$aimed">
        <xsl:text>
// Where one that hunts is making for.
function goalOf(walker) {
  const middleOf = thing =&gt; [thing.x + thing.width / 2, thing.y + thing.height / 2];
  const { quarry, ahead = 0</xsl:text><xsl:if test="$hunts/with">, partner</xsl:if><xsl:if test="$hunts/retreat">, corner, within</xsl:if><xsl:text> } = walker.walk;
  const { tileWidth } = walker.map;
  let [x, y] = middleOf(quarry);
</xsl:text>
        <xsl:if test="$hunts/retreat"><xsl:text>  const [ownX, ownY] = middleOf(walker);
  if (corner &amp;&amp; Math.hypot(x - ownX, y - ownY) &lt; within * tileWidth) return middleOf(corner);
</xsl:text></xsl:if>
        <xsl:text>  const [across, down] = ways[quarry.facing] ?? [0, 0];
  x += across * ahead * tileWidth;
  y += down * ahead * tileWidth;
</xsl:text>
        <xsl:choose>
          <xsl:when test="$hunts/with"><xsl:text>  if (!partner</xsl:text><xsl:if test="$hides"> || !partner.visible</xsl:if><xsl:text>) return [x, y];
  const [otherX, otherY] = middleOf(partner);
  return [2 * x - otherX, 2 * y - otherY];
</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>  return [x, y];
</xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:text>}
</xsl:text>
      </xsl:if>
      <xsl:if test="$hunts/ahead and not($aimed)">
        <xsl:text>
// So many tiles in front of the middle of a thing.
function aheadOf(thing, tiles = 0) {
  const [across, down] = ways[thing.facing] ?? [0, 0];
  const { tileWidth } = thing.map;
  return [
    thing.x + thing.width / 2 + across * tiles * tileWidth,
    thing.y + thing.height / 2 + down * tiles * tileWidth,
  ];
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$searches"><xsl:call-template name="searches"><xsl:with-param name="from-in"><xsl:text>
      const from = nextTile(tile, back[way]);
      if (!isTile(map, from) || shut.has(`${from}`)</xsl:text><xsl:if test="$upright"> || !canStep(walker, from, way, shut)</xsl:if><xsl:text>) continue;
</xsl:text></xsl:with-param></xsl:call-template></xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="searches">
    <xsl:param name="from-in" /><!-- each tile whose step leads onto this one -->
    <xsl:if test="$slow-breadths">
      <xsl:text>
// Looks at so many tiles a tick (a sixtieth of a second), out from the quarry a step at
// a time. Once it has been over them all, what it found is what the walker goes by, and
// the next search begins.
function searchOn(walker, seconds) {
  const { map, walk } = walker;
</xsl:text><xsl:if test="$hides"><xsl:text>  if (!walk.quarry.visible) return;&#10;</xsl:text></xsl:if><xsl:text>  const shut = shutTiles(walker</xsl:text><xsl:if test="$upright and $untouched">, true</xsl:if><xsl:text>);
  const begin = () => {
    const to = tileUnder(map, walk.quarry);
    walk.steps = new Map([[`${to}`, 0]]);
    walk.reached = [to];
  };
  if (!walk.reached) begin();
  walk.owed = (walk.owed ?? 0) + seconds * 60;
  const ticks = Math.floor(walk.owed + 1e-4);
  walk.owed -= ticks;
  for (let left = ticks * walk.tiles; left > 0; --left) {
    const { steps, reached } = walk;
    const tile = reached.shift();
    if (!tile) {
      walk.found = steps;
      begin();
      break;
    }
    for (const way of Object.keys(ways)) {</xsl:text><xsl:value-of select="$from-in" /><xsl:text>      if (steps.has(`${from}`)) continue;
      steps.set(`${from}`, steps.get(`${tile}`) + 1);
      reached.push(from);
    }
  }
}

// The first step of the shortest way to a tile, by the last search that was finished.
function byLastSearch(walker, tile, to, open) {
  return walker.walk.found &amp;&amp; fewestSteps(walker.walk.found, tile, open);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$breadths | $shareds">
      <xsl:text>
// How many steps it is to a tile from every one that leads there: out from it, a
// step at a time</xsl:text><xsl:if test="$upright">, by the ways the walker may go</xsl:if><xsl:text>.
function stepsTo(</xsl:text><xsl:if test="$upright">walker, </xsl:if><xsl:text>map, to, shut) {
  const steps = new Map([[`${to}`, 0]]);
  const reached = [to];
  for (const tile of reached) {
    for (const way of Object.keys(ways)) {</xsl:text><xsl:value-of select="$from-in" /><xsl:text>      if (steps.has(`${from}`)) continue;
      steps.set(`${from}`, steps.get(`${tile}`) + 1);
      reached.push(from);
    }
  }
  return steps;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$breadths | $shareds | $slow-breadths">
      <xsl:text>
// The way of some onto the tile with the fewest steps still to go; none when none
// leads there.
function fewestSteps(steps, tile, open) {
  const stepsBy = way => steps.get(`${nextTile(tile, way)}`) ?? Infinity;
  const way = leastOf(open, stepsBy);
  return stepsBy(way) &lt; Infinity ? way : undefined;
}
</xsl:text>
    </xsl:if>
    <xsl:variable name="steps-given"><xsl:if test="$upright">walker, </xsl:if>map, to, shut</xsl:variable>
    <xsl:if test="$breadths">
      <xsl:text>
// The first step of the shortest way to a tile, looked for out from it over the
// whole map.
function breadthFirst(walker, tile, to, open, shut) {
  </xsl:text><xsl:if test="$upright">const { map } = walker;
  </xsl:if><xsl:text>return fewestSteps(stepsTo(</xsl:text><xsl:choose><xsl:when test="$upright">walker, map</xsl:when><xsl:otherwise>walker.map</xsl:otherwise></xsl:choose><xsl:text>, to, shut), tile, open);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$shareds">
      <xsl:text>
// The same by one map of steps, kept for whoever goes for the same tile while the
// maze is as it was.
const keptSteps = new Map();
function sharedMap(walker, tile, to, open, shut) {
  const { map } = walker;
  const looks = [map.x, map.y, map.rows.length, to, ...shut</xsl:text>
      <xsl:if test="$upright">
        <xsl:text>, 'held by', ...walker.ladders()</xsl:text>
        <xsl:if test="$stood-on"><xsl:text>, ...walker.stands</xsl:text><xsl:if test="$walkers/maze[not(stand)]">?.</xsl:if><xsl:text>().filter(one => one !== walker)</xsl:text><xsl:if test="$walkers/maze[not(stand)]"> ?? []</xsl:if></xsl:if>
      </xsl:if>
      <xsl:text>]</xsl:text>
      <xsl:if test="$upright"><xsl:text>
    .filter(one => !(one.visible === false))
    .map(one => one.width === undefined ? one : tileUnder(map, one))</xsl:text></xsl:if>
      <xsl:text>.join(' ');
  if (!keptSteps.has(looks)) {
    if (keptSteps.size === 8) keptSteps.delete(keptSteps.keys().next().value);
    keptSteps.set(looks, stepsTo(</xsl:text><xsl:value-of select="$steps-given" /><xsl:text>));
  }
  return fewestSteps(keptSteps.get(looks), tile, open);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$dijkstras | $astars">
      <xsl:text>
// The first step of the way that costs least to a tile: out from it, the tile
// first by which a way promises to cost least, until none could lead to a better one.
function cheapestWay(walker, here, to, open, shut, stepCost, toGo) {
  const { map } = walker;
  if (!isTile(map, to)) return undefined;
  const costs = new Map([[`${to}`, 0]]);
  const costBy = way => {
    const next = nextTile(here, way);
    return costs.has(`${next}`) ? costs.get(`${next}`) + stepCost(here, next) : Infinity;
  };
  const promiseOf = tile => costs.get(`${tile}`) + toGo(tile);
  const reached = [to];
  while (reached.length) {
    const tile = leastOf(reached, promiseOf);
    if (promiseOf(tile) > costBy(leastOf(open, costBy))) break;
    reached.splice(reached.indexOf(tile), 1);
    for (const way of Object.keys(ways)) {</xsl:text><xsl:value-of select="$from-in" /><xsl:text>      const cost = costs.get(`${tile}`) + stepCost(from, tile);
      if (cost >= (costs.get(`${from}`) ?? Infinity)) continue;
      costs.set(`${from}`, cost);
      reached.push(from);
    }
  }
  const best = leastOf(open, costBy);
  return costBy(best) &lt; Infinity ? best : undefined;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$dijkstras">
      <xsl:text>
// Dijkstra's: every tile by what it costs to come so far</xsl:text><xsl:if test="$slowed">, more where the walker is
// slowed</xsl:if><xsl:text>.
function dijkstra(walker, tile, to, open, shut) {
</xsl:text>
      <xsl:choose>
        <xsl:when test="$slowed"><xsl:text>  const slow = new Set((walker.slows</xsl:text><xsl:if test="$walkers/maze[not(slow)]">?.</xsl:if><xsl:text>()</xsl:text><xsl:if test="$walkers/maze[not(slow)]"> ?? []</xsl:if><xsl:text>).map(one => `${tileUnder(walker.map, one)}`));
  const half = on => slow.has(`${on}`) ? Math.floor(128 / Math.max(walker.slowed, 0.01)) : 128;
  return cheapestWay(walker, tile, to, open, shut, (from, onto) => half(from) + half(onto), () => 0);
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  return cheapestWay(walker, tile, to, open, shut, () => 1, () => 0);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>}
</xsl:text>
    </xsl:if>
    <xsl:if test="$astars">
      <xsl:text>
// A*: the tiles that lead toward the hunter first, by the steps still to go if
// nothing were in the way.
function aStar(walker, tile, to, open, shut) {
  const toGo = from => Math.abs(from[0] - tile[0]) + Math.abs(from[1] - tile[1]);
  return cheapestWay(walker, tile, to, open, shut, () => 1, toGo);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
