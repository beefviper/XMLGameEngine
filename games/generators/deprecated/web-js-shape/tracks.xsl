<?xml version="1.0" encoding="UTF-8"?>
<!-- tracks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 4, 2026 -->

<!-- A track (Speedway): a map of ground, not cells (kinds.xsl,
     $ground-maps), a tile a letter; things with a wheel's <grip>; and
     things that fly a <path> round and round. Written out, the rows are
     the track, the ground under a car is read from them, the walls are a
     list made from them, and a path is a table of legs:

       const p1Ground = groundUnder(p1, { drag: tarmac, grip: hold });
       grip(p1, p1.heading, p1Ground.grip, elapsed);
       follow(cpu1, outerPath, elapsed); -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- the paths things fly -->
  <xsl:variable name="flown" select="/game/paths/path[@name = $followers/timers/timer/follow/@path]" />

  <!-- trackRows, outerPath -->
  <xsl:template name="rows-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' rows')" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="path-name">
    <xsl:param name="path" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($path, ' path')" /></xsl:call-template>
  </xsl:template>

  <!-- The track's rows and size, and the paths. -->
  <xsl:template name="track-constants">
    <xsl:for-each select="$ground-maps">
      <xsl:variable name="map"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', @name, ', a tile a letter:')" />
      <xsl:for-each select="group">
        <xsl:if test="position() &gt; 1">,</xsl:if>
        <xsl:value-of select="concat(' ', @char, ' ', @name)" />
      </xsl:for-each>
      <xsl:text>.&#10;</xsl:text>
      <xsl:value-of select="concat('const ', $map, 'Tile = { x: ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/width" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/height" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text> }; // a tile's size&#10;</xsl:text>
      <xsl:value-of select="concat('const ', $map, 'Position = { x: ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text> }; // its top left&#10;const </xsl:text>
      <xsl:call-template name="rows-name" />
      <xsl:text> = [&#10;</xsl:text>
      <xsl:for-each select="row">
        <xsl:value-of select="concat('&#9;&quot;', normalize-space(.), '&quot;,&#10;')" />
      </xsl:for-each>
      <xsl:text>];&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$flown">
      <xsl:text>
// A path flown round and round: its speed, and its legs, each so far
// across and down from where the leg began.
</xsl:text>
      <xsl:for-each select="$flown">
        <xsl:text>const </xsl:text>
        <xsl:call-template name="path-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:text> = { speed: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="speed" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, legs: [</xsl:text>
        <xsl:for-each select="step">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:text> { x: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="x" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:text>, y: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="y" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:text> }</xsl:text>
        </xsl:for-each>
        <xsl:text> ] };&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- A follower's place on its path, as it starts. -->
  <xsl:template name="follower-start">
    <xsl:if test="count(. | $followers) = count($followers)">
      <xsl:text>&#9;&#9;leg: 0, // the leg of its path it is on&#10;&#9;&#9;legLeft: { ...</xsl:text>
      <xsl:call-template name="path-name"><xsl:with-param name="path" select="timers/timer/follow/@path" /></xsl:call-template>
      <xsl:text>.legs[0] }, // how far it has still to go on that leg&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- startBarriers(): a wall of the track for each of its letter. -->
  <xsl:template name="ground-walls-start">
    <xsl:variable name="map"><xsl:call-template name="camel"><xsl:with-param name="name" select="../@name" /></xsl:call-template></xsl:variable>
    <xsl:variable name="rows"><xsl:for-each select=".."><xsl:call-template name="rows-name" /></xsl:for-each></xsl:variable>
    <xsl:value-of select="concat('&#10;// The ', @name, ', a tile each where the ', ../@name, ' has a ', $quote, @char, $quote, '.&#10;function ')" />
    <xsl:call-template name="start-name" />
    <xsl:text>() {&#10;&#9;const walls = [];&#10;</xsl:text>
    <xsl:if test="velocity">
      <xsl:text>&#9;const size = </xsl:text>
      <xsl:call-template name="size" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#9;for (let row = 0; row &lt; ', $rows, '.length; ++row) {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (let column = 0; column &lt; ', $rows, '[row].length; ++column) {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;if (', $rows, '[row][column] !== &quot;', @char, '&quot;) { continue; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const position = { x: ', $map, 'Position.x + column * ', $map, 'Tile.x, y: ', $map, 'Position.y + row * ', $map, 'Tile.y };&#10;')" />
    <xsl:choose>
      <!-- moving: its own size in the middle of its tile -->
      <xsl:when test="velocity">
        <xsl:value-of select="concat('&#9;&#9;&#9;position.x += (', $map, 'Tile.x - size.x) / 2;&#10;&#9;&#9;&#9;position.y += (', $map, 'Tile.y - size.y) / 2;&#10;')" />
        <xsl:text>&#9;&#9;&#9;walls.push({ position, velocity: </xsl:text>
        <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, size: { ...size } });&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#9;&#9;&#9;walls.push({ position, velocity: { x: 0, y: 0 }, size: { ...', $map, 'Tile } });&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    <xsl:for-each select="timers/timer">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="wall-timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select=".." /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;return walls;&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- Walls of a map that turn round together, every so long. -->
  <xsl:template name="wall-timer-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until ', ../../@name, ' ', local-name(*[not(self::every)][1]))" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="wall-timer-fields">
    <xsl:for-each select="$ground-maps/group/timers/timer">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="wall-timer-name" />
      <xsl:value-of select="concat(' = 0; // until the ', ../../@name, ' turn round&#10;')" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="wall-timer-lines">
    <xsl:for-each select="$ground-maps/group/timers/timer">
      <xsl:variable name="timer"><xsl:call-template name="wall-timer-name" /></xsl:variable>
      <xsl:variable name="list"><xsl:for-each select="../.."><xsl:call-template name="object-name" /></xsl:for-each></xsl:variable>
      <xsl:variable name="one" select="../../@class" />
      <xsl:value-of select="concat('&#9;', $timer, ' -= elapsed;&#10;&#9;while (', $timer, ' &lt;= 0) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;for (const ', $one, ' of ', $list, ') { ', $one, '.velocity = { x: -', $one, '.velocity.x, y: -', $one, '.velocity.y }; }&#10;&#9;&#9;', $timer, ' += ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="../.." /></xsl:call-template>
      <xsl:text>;&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The frame's share for gripping things and followers: the ground's
       drag and grip, or the way along the path. -->
  <xsl:template name="track-lines">
    <xsl:if test="$grippers">
      <xsl:text>&#9;// the ground under each: its drag and grip there, else its own&#10;</xsl:text>
      <xsl:for-each select="$grippers">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;const ', $thing, 'Ground = ')" />
        <xsl:if test="$ground-maps/group/surface"><xsl:value-of select="concat('groundUnder(', $thing, ', ')" /></xsl:if>
        <xsl:text>{ drag: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="drag" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, grip: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="grip" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> }</xsl:text>
        <xsl:if test="$ground-maps/group/surface">)</xsl:if>
        <xsl:text>;&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;const ', $thing, 'Kept = Math.pow(0.5, elapsed / ', $thing, 'Ground.drag);&#10;')" />
        <xsl:value-of select="concat('&#9;', $thing, '.velocity.x *= ', $thing, 'Kept;&#10;&#9;', $thing, '.velocity.y *= ', $thing, 'Kept;&#10;')" />
        <xsl:value-of select="concat('&#9;grip(', $thing, ', ', $thing, '.heading, ', $thing, 'Ground.grip, elapsed);&#10;')" />
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$followers">
      <xsl:text>&#9;// round their paths, facing the way they go&#10;</xsl:text>
      <xsl:for-each select="$followers">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;follow(', $thing, ', ')" />
        <xsl:call-template name="path-name"><xsl:with-param name="path" select="timers/timer/follow/@path" /></xsl:call-template>
        <xsl:text>, elapsed);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- The helpers the track needs, as parts of the helpers. -->
  <xsl:template name="track-helpers">
    <xsl:for-each select="$ground-maps[group/surface]">
      <xsl:variable name="map"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:variable name="rows"><xsl:call-template name="rows-name" /></xsl:variable>
      <part>
        <xsl:value-of select="concat('// The ground of the ', @name, ' under a thing', $quote, 's middle, its drag and grip;&#10;// `own` off it, or where it is none.&#10;function groundUnder(thing, own) {&#10;')" />
        <xsl:value-of select="concat('&#9;const x = thing.position.x + thing.size.x / 2 - ', $map, 'Position.x;&#10;')" />
        <xsl:value-of select="concat('&#9;const y = thing.position.y + thing.size.y / 2 - ', $map, 'Position.y;&#10;')" />
        <xsl:value-of select="concat('&#9;const row = ', $rows, '[Math.floor(y / ', $map, 'Tile.y)] ?? &quot;&quot;;&#10;')" />
        <xsl:value-of select="concat('&#9;switch (row[Math.floor(x / ', $map, 'Tile.x)]) {&#10;')" />
        <xsl:for-each select="group[surface]">
          <xsl:value-of select="concat('&#9;case &quot;', @char, '&quot;: return { drag: ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="surface/drag" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:text>, grip: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="surface/grip" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:value-of select="concat(' }; // ', @name, '&#10;')" />
        </xsl:for-each>
        <xsl:text>	default: return own;
	}
}
</xsl:text>
      </part>
    </xsl:for-each>
    <xsl:if test="$grippers">
      <part>// A wheel's grip: its speed across the way it points halved in
// `halfLife` seconds, so it goes where it points and slides when the grip
// is long.
function grip(thing, heading, halfLife, elapsed) {
	const way = { x: sine(heading), y: -cosine(heading) };
	const along = thing.velocity.x * way.x + thing.velocity.y * way.y;
	const kept = Math.pow(0.5, elapsed / halfLife);
	thing.velocity.x = way.x * along + (thing.velocity.x - way.x * along) * kept;
	thing.velocity.y = way.y * along + (thing.velocity.y - way.y * along) * kept;
}
</part>
    </xsl:if>
    <xsl:if test="$followers">
      <part>// Along a path at its speed: a corner reached in this step is passed,
// the thing put on it and the rest of the step along the next leg, round
// again after the last.
function follow(thing, path, elapsed) {
	let step = path.speed * elapsed;
	while (Math.hypot(thing.legLeft.x, thing.legLeft.y) &lt;= step) {
		step -= Math.hypot(thing.legLeft.x, thing.legLeft.y);
		thing.position.x += thing.legLeft.x;
		thing.position.y += thing.legLeft.y;
		thing.leg = (thing.leg + 1) % path.legs.length;
		thing.legLeft = { ...path.legs[thing.leg] };
	}
	const length = Math.hypot(thing.legLeft.x, thing.legLeft.y);
	const way = { x: thing.legLeft.x / length, y: thing.legLeft.y / length };
	thing.legLeft.x -= way.x * step;
	thing.legLeft.y -= way.y * step;
	const speed = elapsed &gt; 0 ? step / elapsed : 0;
	thing.velocity = { x: way.x * speed, y: way.y * speed };
	thing.heading = headingOf(way);
}
</part>
    </xsl:if>
  </xsl:template>

  <!-- drawTrack(): the track, a tile at a time in its ground's colour. -->
  <xsl:template name="track-drawings">
    <xsl:for-each select="$ground-maps[not(group/velocity)]">
      <xsl:variable name="map"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:variable name="rows"><xsl:call-template name="rows-name" /></xsl:variable>
      <xsl:variable name="draw"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('draw ', @name)" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', @name, ', a tile at a time in its ground', $quote, 's colour.&#10;function ', $draw, '() {&#10;')" />
      <xsl:value-of select="concat('&#9;for (let row = 0; row &lt; ', $rows, '.length; ++row) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;for (let column = 0; column &lt; ', $rows, '[row].length; ++column) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;const x = ', $map, 'Position.x + column * ', $map, 'Tile.x;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;const y = ', $map, 'Position.y + row * ', $map, 'Tile.y;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;switch (', $rows, '[row][column]) {&#10;')" />
      <xsl:for-each select="group">
        <xsl:value-of select="concat('&#9;&#9;&#9;case &quot;', @char, '&quot;: box(x, y, ', $map, 'Tile.x, ', $map, 'Tile.y, ')" />
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template>
        <xsl:text>); break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;}&#10;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
