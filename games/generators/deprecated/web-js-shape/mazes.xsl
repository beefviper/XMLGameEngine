<?xml version="1.0" encoding="UTF-8"?>
<!-- mazes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Walkers of a room map's tiles (Dark Manor's rats and moths) written
     out, as windows-cpp-shape's mazes.xsl does. Each keeps to the middle of its lane and, in the middle of a
     tile, takes a way that is open: the one on the shortest way round the
     walls to what it hunts (<hunt><search /></hunt>), or any but back
     (<wander>). Its way is its velocity, so nothing else is kept: one that
     stands still sets off from the middle of its tile. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- what walks a room map, told how once as it starts -->
  <xsl:variable name="walkers" select="$things[maze]" />
  <!-- the map they walk: one -->
  <xsl:variable name="walked" select="$room-maps[@name = $walkers[1]/maze/@map]" />
  <!-- the letters of its tiles that are walls to them -->
  <xsl:variable name="maze-walls" select="$walked//group[@char][(ancestor-or-self::group/@class)[last()] = $walkers[1]/maze/wall/@class]" />

  <!-- covered: walking a map of the rooms, past walls of a class; its way
       told once as it starts, by a <hunt> by the shortest way or a <wander> -->
  <xsl:template match="object/maze" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'map'] or *[not(self::wall)] or wall[@*[local-name() != 'class'] or node()] or not($room-maps[@name = current()/@map])
        or count(../timers/timer) != 1 or ../timers/timer[@* or not(after) or normalize-space(after) != '0' or count(*) != 2 or not(hunt or wander)]
        or ../maze[count(. | current()) != 1] or count(.. | $things) != count($things)
        or $walkers/maze[@map != current()/@map or wall/@class != current()/wall/@class]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;maze&gt; other than of a map of the rooms, its way told once as it starts'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object[maze]/timers/timer" mode="covers" priority="3">
    <xsl:apply-templates select="hunt | wander" mode="covers" />
  </xsl:template>
  <xsl:template match="object[maze]/timers/timer/hunt" mode="covers" priority="2">
    <xsl:if test="*[not(self::search)] or not(search) or not($things[@name = current()/@object]) or string(number(normalize-space(text()))) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hunt&gt; other than of a thing by the shortest way, at a number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object[maze]/timers/timer/wander" mode="covers" priority="2">
    <xsl:if test="@* or * or string(number(.)) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;wander&gt; other than at a number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template name="maze-functions">
    <xsl:if test="$walkers">
      <xsl:variable name="map"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$walked" /></xsl:call-template></xsl:variable>
      <xsl:text>
// Walks `walker` through the halls at `speed`: down the middle of its lane, its way chosen in the middle of each tile.
function walk(walker, speed, hunted, elapsed) {
	const on = tileOf({ x: walker.position.x + walker.size.x / 2, y: walker.position.y + walker.size.y / 2 });
</xsl:text>
      <xsl:value-of select="concat('&#9;const lane = { x: ', $map, 'Position.x + (on.x + 0.5) * ', $map, 'Tile.x, y: ', $map, 'Position.y + (on.y + 0.5) * ', $map, 'Tile.y };&#10;')" />
      <xsl:text>	const now = { x: Math.sign(walker.velocity.x), y: Math.sign(walker.velocity.y) };
	let ahead = 0; // how far on the middle of the tile is
	if (now.x !== 0 || now.y !== 0) {
		if (now.x !== 0) { walker.position.y = lane.y - walker.size.y / 2; }
		else { walker.position.x = lane.x - walker.size.x / 2; }
		ahead = (lane.x - walker.position.x - walker.size.x / 2) * now.x + (lane.y - walker.position.y - walker.size.y / 2) * now.y;
		if (ahead &lt; 0 || ahead &gt;= speed * elapsed) { // not this step
			walker.velocity.x = now.x * speed;
			walker.velocity.y = now.y * speed;
			return;
		}
	}
	const way = wayOn(on, now, hunted);
	if (!way) { // nowhere to go: it stands in the middle
		walker.position.x = lane.x - walker.size.x / 2;
		walker.position.y = lane.y - walker.size.y / 2;
		walker.velocity.x = 0;
		walker.velocity.y = 0;
		return;
	}
	walker.position.x = lane.x - walker.size.x / 2 - way.x * ahead; // round the corner at the middle
	walker.position.y = lane.y - walker.size.y / 2 - way.y * ahead;
	walker.velocity.x = way.x * speed;
	walker.velocity.y = way.y * speed;
}

// The way on from tile `from` of those open, never back unless it must: the first on the shortest way to what it hunts, or any.
function wayOn(from, now, hunted) {
	const still = now.x === 0 &amp;&amp; now.y === 0;
	const back = { x: -now.x, y: -now.y };
	// up, left, down, right: a tie goes to the first
	const open = [{ x: 0, y: -1 }, { x: -1, y: 0 }, { x: 0, y: 1 }, { x: 1, y: 0 }]
		.filter(way =&gt; (still || way.x !== back.x || way.y !== back.y) &amp;&amp; !wallAt({ x: from.x + way.x, y: from.y + way.y }));
	if (open.length === 0) {
		if (still || wallAt({ x: from.x + back.x, y: from.y + back.y })) { return null; }
		open.push(back); // a dead end: it turns round
	}
	if (!hunted) { return open[Math.floor(between(0, open.length))]; }
	const steps = stepsTo(tileOf({ x: hunted.position.x + hunted.size.x / 2, y: hunted.position.y + hunted.size.y / 2 }));
	let chosen = open[0];
	let fewest = -1;
	for (const way of open) {
		const count = steps[from.y + way.y][from.x + way.x];
		if (count &gt;= 0 &amp;&amp; (fewest &lt; 0 || count &lt; fewest)) {
			chosen = way;
			fewest = count;
		}
	}
	return chosen;
}

// How many steps each tile of the room is from `to`, going round the walls; -1 for one it cannot reach.
function stepsTo(to) {
</xsl:text>
      <xsl:value-of select="concat('&#9;const rows = ', $map, 'Rows[room];&#10;')" />
      <xsl:text>	const steps = rows.map(row =&gt; Array(row.length).fill(-1));
	steps[to.y][to.x] = 0;
	const next = [to];
	for (let first = 0; first &lt; next.length; ++first) {
		const at = next[first];
		for (const way of [{ x: 0, y: -1 }, { x: -1, y: 0 }, { x: 0, y: 1 }, { x: 1, y: 0 }]) {
			const on = { x: at.x + way.x, y: at.y + way.y };
			if (wallAt(on) || steps[on.y][on.x] &gt;= 0) { continue; }
			steps[on.y][on.x] = steps[at.y][at.x] + 1;
			next.push(on);
		}
	}
	return steps;
}

// Whether tile `at` of the room is a wall to a walker, or off the map.
function wallAt(at) {
</xsl:text>
      <xsl:value-of select="concat('&#9;const rows = ', $map, 'Rows[room];&#10;')" />
      <xsl:text>	if (at.x &lt; 0 || at.y &lt; 0 || at.y &gt;= rows.length || at.x &gt;= rows[0].length) { return true; }
	return </xsl:text>
      <xsl:value-of select="'&quot;'" />
      <xsl:for-each select="$maze-walls"><xsl:value-of select="@char" /></xsl:for-each>
      <xsl:text>".includes(rows[at.y][at.x]);
}

// The tile of the room `point` is on.
function tileOf(point) {
</xsl:text>
      <xsl:value-of select="concat('&#9;return { x: Math.floor((point.x - ', $map, 'Position.x) / ', $map, 'Tile.x), y: Math.floor((point.y - ', $map, 'Position.y) / ', $map, 'Tile.y) };&#10;}&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- in the frame, before anything moves: each walker in play, its way -->
  <xsl:template name="maze-walk-lines">
    <xsl:if test="$walkers">
      <xsl:text>	// through the halls
</xsl:text>
      <xsl:for-each select="$walkers">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="steer" select="timers/timer/*[self::hunt or self::wander]" />
        <xsl:value-of select="concat('&#9;if (', $named, '.inPlay) { walk(', $named, ', ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="$steer/text()[normalize-space()]" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:choose>
          <xsl:when test="$steer/self::hunt">
            <xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $steer/@object]" /></xsl:call-template>
          </xsl:when>
          <xsl:otherwise>null</xsl:otherwise>
        </xsl:choose>
        <xsl:text>, elapsed); }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
