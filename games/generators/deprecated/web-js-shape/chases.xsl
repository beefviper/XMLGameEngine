<?xml version="1.0" encoding="UTF-8"?>
<!-- chases.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 7, 2026 -->

<!-- A chase (Crumbs' kitchen) written out, as windows-cpp-shape's chases.xsl
     writes it (kinds.xsl says what is one, arcade.xsl covers it): the map
     kept as its rows, the walls drawn from them and the food spread from
     them; the walker and the hunters each keep the way they go and the
     tile they last chose at, and choose in the middle of a tile. What a
     hunter makes for follows from its look and the mode, which switches as
     each wave of the schedule runs out. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="chase-map" select="$chase-maps[1]" />
  <xsl:variable name="chase-hero" select="$chase-heroes[1]" />
  <xsl:variable name="chase-pack" select="$chase-hunters[1]" />
  <xsl:variable name="chase-walls" select="$chase-map//group[@char][(ancestor-or-self::group/@class) = $chase-hero/maze/wall/@class]" />
  <xsl:variable name="chase-slows" select="$chase-map/group[@char][@class = $chase-pack/maze/slow/@class]" />
  <xsl:variable name="chase-food" select="$chase-map/group[not(@char)][count(. | $chase-pack) != count($chase-pack)][not(@class = $chase-hero/maze/wall/@class)]/group[@char]" />
  <xsl:variable name="chase-marks" select="$chase-map/object[not(maze)][count(sprite) = 1][hidden]" />
  <xsl:variable name="chase-pieces" select="$chase-map/object[not(maze)][count(sprite) &gt; 1]" />
  <xsl:variable name="chase-door-looks" select="$chase-pack/maze/wall[@sprite]/@sprite" />
  <xsl:variable name="chase-scared" select="$chase-pack/timers/timer[wander]/@sprite" />

  <!-- names: mazeRows, cats, cat -->
  <xsl:template name="chase-rows-name">
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-map" /></xsl:call-template>
    <xsl:text>Rows</xsl:text>
  </xsl:template>
  <xsl:template name="chase-pack-name">
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$chase-pack" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="chase-pack-one">
    <xsl:call-template name="camel"><xsl:with-param name="name"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$chase-pack/@class" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>
  <!-- { x: -1, y: 0 } for left -->
  <xsl:template name="chase-way">
    <xsl:param name="direction" />
    <xsl:choose>
      <xsl:when test="$direction = 'up'">{ x: 0, y: -1 }</xsl:when>
      <xsl:when test="$direction = 'down'">{ x: 0, y: 1 }</xsl:when>
      <xsl:when test="$direction = 'left'">{ x: -1, y: 0 }</xsl:when>
      <xsl:otherwise>{ x: 1, y: 0 }</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- a piece that starts between two tiles: half a tile on, as placeOf's offset -->
  <xsl:template name="chase-between">
    <xsl:param name="piece" select="." />
    <xsl:if test="$piece/@between = 'right'">, { x: 0.5, y: 0 }</xsl:if>
    <xsl:if test="$piece/@between = 'down'">, { x: 0, y: 0.5 }</xsl:if>
  </xsl:template>
  <!-- the size of a piece by its first look -->
  <xsl:template name="chase-size">
    <xsl:param name="piece" />
    <xsl:variable name="bitmap" select="$pictures[@name = ($piece/sprite[*] | $piece/../sprite[*])[1]/bitmap/@from]" />
    <xsl:choose>
      <xsl:when test="$bitmap">
        <xsl:text>{ x: </xsl:text>
        <xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
        <xsl:text>, y: </xsl:text>
        <xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:for-each select="$piece"><xsl:call-template name="size" /></xsl:for-each></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- a look's test: cat.look === "scared" || ... -->
  <xsl:template name="chase-looks-test">
    <xsl:param name="one" />
    <xsl:param name="looks" />
    <xsl:for-each select="$looks">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="concat($one, '.look === &quot;', ., '&quot;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- The rows, the corners, the paths out, the pieces and the functions. -->
  <xsl:template name="chase-state">
    <xsl:if test="$chase-map">
      <xsl:variable name="rows"><xsl:call-template name="chase-rows-name" /></xsl:variable>
      <xsl:variable name="hero" select="$chase-hero/@name" />
      <xsl:variable name="pack"><xsl:call-template name="chase-pack-name" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
      <xsl:variable name="mode" select="$chase-mode/@name" />
      <xsl:value-of select="concat('&#10;// The ', $chase-map/@name, ', a row a line, a letter a tile:')" />
      <xsl:for-each select="$chase-map//group[@char] | $chase-map/object[@char]">
        <xsl:value-of select="concat(' ', @char, ' ', @name)" />
        <xsl:if test="position() &lt; last()">,</xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat('.&#10;const ', $rows, ' = [&#10;')" />
      <xsl:for-each select="$chase-map/row">
        <xsl:value-of select="concat('&#9;&quot;', ., '&quot;,&#10;')" />
      </xsl:for-each>
      <xsl:text>];&#10;const mazeLeft = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="$chase-map/position/x" /></xsl:call-template>
      <xsl:text>;&#10;const mazeTop = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="$chase-map/position/y" /></xsl:call-template>
      <xsl:text>;&#10;const tileSize = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="$chase-map/tile/width" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
      <xsl:for-each select="$chase-corners/member">
        <xsl:value-of select="concat('const ', @name, ' = { x: ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
        <xsl:text>, y: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
        <xsl:value-of select="concat(' }; // a corner the ', $chase-pack/@name, ' make for&#10;')" />
      </xsl:for-each>
      <xsl:value-of select="concat('&#10;// Each of the ', $chase-pack/@name, $quote, ' ways out of the basket: how fast, then its legs, each so&#10;// far across and down, after going home to where it starts.&#10;const ', $one, 'Paths = {&#10;')" />
      <xsl:for-each select="$chase-pack/group">
        <xsl:variable name="path" select="$chase-paths[@name = current()/actions/action[@name = 'out']/follow/@path]" />
        <xsl:value-of select="concat('&#9;', @name, ': { speed: ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="$path/speed" /></xsl:call-template>
        <xsl:text>, legs: [</xsl:text>
        <xsl:for-each select="$path/step">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:text> { x: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="x" /></xsl:call-template>
          <xsl:text>, y: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="y" /></xsl:call-template>
          <xsl:text> }</xsl:text>
        </xsl:for-each>
        <xsl:if test="$path/step"><xsl:text> </xsl:text></xsl:if>
        <xsl:text>] },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
      <!-- the map -->
      <xsl:value-of select="concat('&#10;// The letter of a tile of the ', $chase-map/@name, ', a space off it.&#10;function letterAt(cell) {&#10;')" />
      <xsl:value-of select="concat('&#9;if (cell.y &lt; 0 || cell.y &gt;= ', $rows, '.length) { return &quot; &quot;; }&#10;&#9;const row = ', $rows, '[cell.y];&#10;')" />
      <xsl:text>	if (cell.x &lt; 0 || cell.x &gt;= row.length) { return " "; }
	return row[cell.x];
}

function tileOf(point) {
	return { x: Math.floor((point.x - mazeLeft) / tileSize), y: Math.floor((point.y - mazeTop) / tileSize) };
}

function middleOfTile(at) {
	return { x: mazeLeft + (at.x + 0.5) * tileSize, y: mazeTop + (at.y + 0.5) * tileSize };
}

function same(a, b) { return a.x === b.x &amp;&amp; a.y === b.y; }

// Where a piece of that size starts: in the middle of the tile of its
// letter, moved on by `offset` tiles (half a tile for one that starts
// between two).
function placeOf(letter, size, offset = { x: 0, y: 0 }) {
</xsl:text>
      <xsl:value-of select="concat('&#9;for (let row = 0; row &lt; ', $rows, '.length; ++row) {&#10;&#9;&#9;const column = ', $rows, '[row].indexOf(letter);&#10;')" />
      <xsl:text>		if (column &lt; 0) { continue; }
		return { x: mazeLeft + (column + 0.5 + offset.x) * tileSize - size.x / 2, y: mazeTop + (row + 0.5 + offset.y) * tileSize - size.y / 2 };
	}
	return { x: 0, y: 0 };
}

// A thing of that size in the middle of each tile of the letter.
function spread(letter, size) {
	const list = [];
</xsl:text>
      <xsl:value-of select="concat('&#9;for (let row = 0; row &lt; ', $rows, '.length; ++row) {&#10;&#9;&#9;for (let column = 0; column &lt; ', $rows, '[row].length; ++column) {&#10;&#9;&#9;&#9;if (', $rows, '[row][column] !== letter) { continue; }&#10;')" />
      <xsl:text>			const middle = middleOfTile({ x: column, y: row });
			list.push({ position: { x: middle.x - size.x / 2, y: middle.y - size.y / 2 }, velocity: { x: 0, y: 0 }, size: { ...size } });
		}
	}
	return list;
}
</xsl:text>
      <xsl:value-of select="concat('&#10;// Whether it may go that way from a tile: not back if it is moving,&#10;// not onto a wall (the flap too, when doors), and off the ', $chase-map/@name, '&#10;// only straight on.&#10;function open(at, way, going, moving, doors) {&#10;')" />
      <xsl:text>	if (moving &amp;&amp; way.x === -going.x &amp;&amp; way.y === -going.y) { return false; }
	const next = { x: at.x + way.x, y: at.y + way.y };
	const letter = letterAt(next);
</xsl:text>
      <xsl:value-of select="concat('&#9;if (letter === &quot; &quot; &amp;&amp; next.y &gt;= 0 &amp;&amp; next.y &lt; ', $rows, '.length &amp;&amp; (next.x &lt; 0 || next.x &gt;= ', $rows, '[0].length)) { return moving &amp;&amp; same(way, going); }&#10;&#9;return ')" />
      <xsl:for-each select="$chase-walls[not(@class = $chase-pack/maze/wall[@sprite]/@class)]">
        <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
        <xsl:value-of select="concat('letter !== &quot;', @char, '&quot;')" />
      </xsl:for-each>
      <xsl:for-each select="$chase-walls[@class = $chase-pack/maze/wall[@sprite]/@class]">
        <xsl:value-of select="concat(' &amp;&amp; !(doors &amp;&amp; letter === &quot;', @char, '&quot;)')" />
      </xsl:for-each>
      <xsl:text>;
}

// A walker's step: in the middle of its lane; in the middle of a tile it
// chooses its way, and stops where it may go none. Standing, it sets off
// from the middle of its tile, or from where it is if that is along the way.
function walk(walker, speed, elapsed, choose) {
	const middle = { x: walker.position.x + walker.size.x / 2, y: walker.position.y + walker.size.y / 2 };
	const at = tileOf(middle);
	const lane = middleOfTile(at);
</xsl:text>
      <xsl:value-of select="concat('&#9;const onMaze = letterAt(at) !== &quot; &quot; || (at.x &gt;= 0 &amp;&amp; at.x &lt; ', $rows, '[0].length);&#10;')" />
      <xsl:text>	if (walker.going.x === 0 &amp;&amp; walker.going.y === 0) {
		if (!onMaze) { return; }
		const way = choose(at, false);
		const along = way !== null &amp;&amp; (way.x !== 0 ? middle.y === lane.y : middle.x === lane.x);
		if (!along) { walker.position = { x: lane.x - walker.size.x / 2, y: lane.y - walker.size.y / 2 }; }
		if (way === null) { return; }
		walker.going = way;
		walker.facing = way;
		walker.chosenAt = along ? { x: -1, y: -1 } : at;
	} else {
		// in the middle of its lane
		if (walker.going.x !== 0) { walker.position.y = lane.y - walker.size.y / 2; }
		else { walker.position.x = lane.x - walker.size.x / 2; }
		const reach = speed * elapsed;
		const ahead = (lane.x - middle.x) * walker.going.x + (lane.y - middle.y) * walker.going.y;
		if (onMaze &amp;&amp; !same(walker.chosenAt, at) &amp;&amp; ahead &gt;= -0.01 &amp;&amp; ahead &lt; reach - 0.01) {
			walker.chosenAt = at;
			const way = choose(at, true);
			if (way === null) {
				walker.position = { x: lane.x - walker.size.x / 2, y: lane.y - walker.size.y / 2 };
				walker.going = { x: 0, y: 0 };
				walker.velocity = { x: 0, y: 0 };
				return;
			}
			// round the corner at the middle: the step below goes on from there along the new way
			walker.position = { x: lane.x - walker.size.x / 2 - way.x * ahead, y: lane.y - walker.size.y / 2 - way.y * ahead };
			walker.going = way;
			walker.facing = way;
		}
	}
	walker.velocity = { x: walker.going.x * speed, y: walker.going.y * speed };
	walker.position.x += walker.velocity.x * elapsed;
	walker.position.y += walker.velocity.y * elapsed;
}
</xsl:text>
      <!-- the walker -->
      <xsl:variable name="hero-size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="$chase-hero" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;function start', translate(substring($hero, 1, 1), $lower, $upper), substring($hero, 2), '() {&#10;&#9;const size = ', $hero-size, ';&#10;')" />
      <xsl:value-of select="concat('&#9;return { position: placeOf(&quot;', $chase-hero/@char, '&quot;, size')" />
      <xsl:call-template name="chase-between"><xsl:with-param name="piece" select="$chase-hero" /></xsl:call-template>
      <xsl:text>), velocity: { x: 0, y: 0 }, size, going: { x: 0, y: 0 }, facing: </xsl:text>
      <xsl:call-template name="chase-way"><xsl:with-param name="direction" select="normalize-space($chase-hero/facing)" /></xsl:call-template>
      <xsl:text>, chosenAt: { x: -1, y: -1 }, wish: { x: 0, y: 0 }, speed: 0, inPlay: true };&#10;}&#10;</xsl:text>
      <xsl:value-of select="concat('&#10;// The ', $hero, $quote, 's keys: that way at the first gap there is; back at once.&#10;function go(way, speed) {&#10;')" />
      <xsl:value-of select="concat('&#9;', $hero, '.wish = way;&#10;&#9;', $hero, '.speed = speed;&#10;')" />
      <xsl:value-of select="concat('&#9;if (way.x === -', $hero, '.going.x &amp;&amp; way.y === -', $hero, '.going.y) {&#10;&#9;&#9;', $hero, '.going = way;&#10;&#9;&#9;', $hero, '.facing = way;&#10;&#9;&#9;', $hero, '.chosenAt = { x: -1, y: -1 };&#10;&#9;}&#10;}&#10;')" />
      <!-- the pack -->
      <xsl:variable name="pack-size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="$chase-pack" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// One of the ', $chase-pack/@name, ' at its letter: its mood, where it starts, its way out while it&#10;// takes it, and how long until its own timer lets it out, if it has one.&#10;')" />
      <xsl:value-of select="concat('function new', translate(substring($one, 1, 1), $lower, $upper), substring($one, 2), '(name, letter, untilOut) {&#10;&#9;const size = ', $pack-size, ';&#10;&#9;const position = placeOf(letter, size);&#10;')" />
      <xsl:value-of select="concat('&#9;return { name, look: &quot;', $chase-pack/sprite[1]/@name, '&quot;, lookTime: 0, position, velocity: { x: 0, y: 0 }, size, going: { x: 0, y: 0 }, facing: { x: 0, y: 0 }, chosenAt: { x: -1, y: -1 },&#10;')" />
      <xsl:text>		start: { ...position }, path: null, leg: 0, legStarted: false, legLeft: { x: 0, y: 0 }, untilOut };
}
</xsl:text>
      <xsl:value-of select="concat('&#10;function start', translate(substring($pack, 1, 1), $lower, $upper), substring($pack, 2), '() {&#10;&#9;return [&#10;')" />
      <xsl:for-each select="$chase-pack/group">
        <xsl:value-of select="concat('&#9;&#9;new', translate(substring($one, 1, 1), $lower, $upper), substring($one, 2), '(&quot;', @name, '&quot;, &quot;', @char, '&quot;, ')" />
        <xsl:choose>
          <xsl:when test="timers/timer[trigger/@action = 'out']"><xsl:call-template name="value"><xsl:with-param name="node" select="timers/timer[trigger/@action = 'out']/after" /></xsl:call-template></xsl:when>
          <xsl:otherwise>-1</xsl:otherwise>
        </xsl:choose>
        <xsl:text>),&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>	];&#10;}&#10;</xsl:text>
      <!-- the pack's way -->
      <xsl:value-of select="concat('&#10;// Its way from a tile: at random while it is ', $chase-scared, ', else the way whose&#10;// next tile is nearest what it makes for, the first of up, left, down and&#10;// right on a tie; back only at a dead end.&#10;function wayOf(', $one, ', at, moving) {&#10;&#9;const doors = ')" />
      <xsl:call-template name="chase-looks-test"><xsl:with-param name="one" select="$one" /><xsl:with-param name="looks" select="$chase-door-looks" /></xsl:call-template>
      <xsl:text>;
	const choices = [{ x: 0, y: -1 }, { x: -1, y: 0 }, { x: 0, y: 1 }, { x: 1, y: 0 }]</xsl:text>
      <xsl:value-of select="concat('.filter(way =&gt; open(at, way, ', $one, '.going, moving, doors));&#10;')" />
      <xsl:value-of select="concat('&#9;if (choices.length === 0) {&#10;&#9;&#9;const back = { x: -', $one, '.going.x, y: -', $one, '.going.y };&#10;&#9;&#9;return moving &amp;&amp; open(at, back, ', $one, '.going, false, doors) ? back : null;&#10;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;if (', $one, '.look === &quot;', $chase-scared, '&quot;) { return choices[Math.floor(Math.random() * choices.length)]; }&#10;')" />
      <xsl:value-of select="concat('&#9;const target = targetOf(', $one, ');&#10;&#9;if (target === null) {&#10;&#9;&#9;return choices.find(way =&gt; moving &amp;&amp; same(way, ', $one, '.going)) ?? choices[0];&#10;&#9;}&#10;')" />
      <!-- a look that hunts with <search />: the fewest steps round the walls -->
      <xsl:for-each select="$chase-pack/timers/timer[hunt/search]">
        <xsl:value-of select="concat('&#9;if (', $one, '.look === &quot;', @sprite, '&quot;) {&#10;')" />
        <xsl:text>		const steps = stepsTo(tileOf(target), doors);
		let fewest = null;
		let least = 0;
		for (const way of choices) {
			const next = { x: at.x + way.x, y: at.y + way.y };
			if (next.x &lt; 0 || next.y &lt; 0 || next.y &gt;= mazeRows.length || next.x &gt;= mazeRows[0].length) { continue; }
			const count = steps[next.y * mazeRows[0].length + next.x];
			if (count &gt;= 0 &amp;&amp; (fewest === null || count &lt; least)) {
				fewest = way;
				least = count;
			}
		}
		if (fewest !== null) { return fewest; }
	}
</xsl:text>
      </xsl:for-each>
      <xsl:text>	let choice = null;
	let nearest = 0;
	for (const way of choices) {
		const next = middleOfTile({ x: at.x + way.x, y: at.y + way.y });
		const distance = (next.x - target.x) ** 2 + (next.y - target.y) ** 2;
		if (choice === null || distance &lt; nearest) {
			choice = way;
			nearest = distance;
		}
	}
	return choice;
}
</xsl:text>
      <xsl:if test="$chase-pack/timers/timer[hunt/search]">
        <xsl:text>
// How many steps each tile is from `to`, row by row, round the walls; -1 where none.
function stepsTo(to, doors) {
	const columns = mazeRows[0].length;
	const rows = mazeRows.length;
	const steps = new Array(columns * rows).fill(-1);
	if (to.x &lt; 0 || to.y &lt; 0 || to.x &gt;= columns || to.y &gt;= rows) { return steps; }
	const next = [to];
	steps[to.y * columns + to.x] = 0;
	for (let i = 0; i &lt; next.length; ++i) {
		const at = next[i];
		for (const way of [{ x: 0, y: -1 }, { x: -1, y: 0 }, { x: 0, y: 1 }, { x: 1, y: 0 }]) {
			const there = { x: at.x + way.x, y: at.y + way.y };
			if (there.x &lt; 0 || there.y &lt; 0 || there.x &gt;= columns || there.y &gt;= rows || steps[there.y * columns + there.x] &gt;= 0 || !open(at, way, way, false, doors)) { continue; }
			steps[there.y * columns + there.x] = steps[at.y * columns + at.x] + 1;
			next.push(there);
		}
	}
	return steps;
}
</xsl:text>
      </xsl:if>
      <xsl:call-template name="chase-target-function" />
      <!-- speed -->
      <xsl:value-of select="concat('&#10;// How fast it goes by its look, slower on ', $chase-slows[1]/@name, ' ground.&#10;function speedOf(', $one, ') {&#10;&#9;let speed = ')" />
      <xsl:for-each select="$chase-pack/timers/timer[@sprite][hunt or wander]">
        <xsl:value-of select="concat($one, '.look === &quot;', @sprite, '&quot; ? ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="hunt | wander" /></xsl:call-template>
        <xsl:text> : </xsl:text>
      </xsl:for-each>
      <xsl:call-template name="value"><xsl:with-param name="node" select="$chase-pack/group[1]/actions/action[@name = 'chase']/hunt" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
      <xsl:for-each select="$chase-pack/maze/slow">
        <xsl:value-of select="concat('&#9;if (letterAt(tileOf({ x: ', $one, '.position.x + ', $one, '.size.x / 2, y: ', $one, '.position.y + ', $one, '.size.y / 2 })) === &quot;', $chase-slows[@class = current()/@class]/@char, '&quot;) { speed *= ', normalize-space(.), '; }&#10;')" />
      </xsl:for-each>
      <xsl:text>	return speed;&#10;}&#10;</xsl:text>
      <!-- out -->
      <xsl:value-of select="concat('&#10;// Off on its way out, unless it takes it already.&#10;function letOut(', $one, ') {&#10;&#9;if (', $one, '.path !== null) { return; }&#10;')" />
      <xsl:value-of select="concat('&#9;', $one, '.path = ', $one, 'Paths[', $one, '.name];&#10;&#9;', $one, '.leg = 0;&#10;&#9;', $one, '.legStarted = false;&#10;&#9;', $one, '.untilOut = -1;&#10;}&#10;')" />
      <xsl:value-of select="concat('&#10;// Along its way out at the path', $quote, 's speed: home first, then each leg; at its&#10;// end it stands, to set off again from where it is.&#10;function takePath(', $one, ', elapsed) {&#10;')" />
      <xsl:value-of select="concat('&#9;let budget = ', $one, '.path.speed * elapsed;&#10;&#9;while (', $one, '.path !== null) {&#10;&#9;&#9;const home = ', $one, '.leg === 0;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (!home &amp;&amp; !', $one, '.legStarted) {&#10;&#9;&#9;&#9;', $one, '.legStarted = true;&#10;&#9;&#9;&#9;', $one, '.legLeft = { ...', $one, '.path.legs[', $one, '.leg - 1] };&#10;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const toGo = home ? { x: ', $one, '.start.x - ', $one, '.position.x, y: ', $one, '.start.y - ', $one, '.position.y } : ', $one, '.legLeft;&#10;')" />
      <xsl:text>		const distance = Math.hypot(toGo.x, toGo.y);
		if (distance &lt;= budget) {
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.position.x += toGo.x;&#10;&#9;&#9;&#9;', $one, '.position.y += toGo.y;&#10;&#9;&#9;&#9;budget -= distance;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.leg === ', $one, '.path.legs.length) {&#10;&#9;&#9;&#9;&#9;', $one, '.path = null;&#10;&#9;&#9;&#9;&#9;', $one, '.going = { x: 0, y: 0 };&#10;&#9;&#9;&#9;&#9;', $one, '.velocity = { x: 0, y: 0 };&#10;&#9;&#9;&#9;&#9;return;&#10;&#9;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;++', $one, '.leg;&#10;&#9;&#9;&#9;', $one, '.legStarted = false;&#10;&#9;&#9;&#9;continue;&#10;&#9;&#9;}&#10;')" />
      <xsl:text>		const stride = { x: toGo.x * budget / distance, y: toGo.y * budget / distance };
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;', $one, '.position.x += stride.x;&#10;&#9;&#9;', $one, '.position.y += stride.y;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (!home) {&#10;&#9;&#9;&#9;', $one, '.legLeft.x -= stride.x;&#10;&#9;&#9;&#9;', $one, '.legLeft.y -= stride.y;&#10;&#9;&#9;}&#10;&#9;&#9;return;&#10;&#9;}&#10;}&#10;')" />
      <xsl:value-of select="concat('&#10;function turnRound(', $one, ') {&#10;&#9;', $one, '.going = { x: -', $one, '.going.x, y: -', $one, '.going.y };&#10;&#9;', $one, '.facing = ', $one, '.going;&#10;&#9;', $one, '.chosenAt = { x: -1, y: -1 };&#10;}&#10;')" />
      <xsl:value-of select="concat('&#10;// Fright: every one of the ', $chase-pack/@name, ' not chased off is ', $chase-scared, ' anew, and turns round.&#10;function scare() {&#10;&#9;for (const ', $one, ' of ', $pack, ') {&#10;&#9;&#9;if (')" />
      <xsl:call-template name="chase-looks-test"><xsl:with-param name="one" select="$one" /><xsl:with-param name="looks" select="$chase-door-looks" /></xsl:call-template>
      <xsl:value-of select="concat(') {&#10;&#9;&#9;&#9;', $one, '.look = &quot;', $chase-scared, '&quot;;&#10;&#9;&#9;&#9;', $one, '.lookTime = 0;&#10;&#9;&#9;&#9;turnRound(', $one, ');&#10;&#9;&#9;}&#10;&#9;}&#10;}&#10;')" />
      <xsl:value-of select="concat('&#10;// A wave ends: the next one', $quote, 's, the ', $chase-pack/sprite[1]/@name, ' ', $chase-pack/@name, ' turned round. With none left it stays.&#10;function switchMode() {&#10;')" />
      <xsl:value-of select="concat('&#9;if (schedule.length === 0) { return; }&#10;&#9;schedule.shift();&#10;&#9;', $mode, ' = ', $mode, ' === &quot;', $chase-mode/sprite[1]/@name, '&quot; ? &quot;', $chase-mode/sprite[2]/@name, '&quot; : &quot;', $chase-mode/sprite[1]/@name, '&quot;;&#10;&#9;', $mode, 'Time = 0;&#10;')" />
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $pack, ') {&#10;&#9;&#9;if (', $one, '.look === &quot;', $chase-pack/sprite[1]/@name, '&quot;) { turnRound(', $one, '); }&#10;&#9;}&#10;}&#10;')" />
      <!-- what there is -->
      <xsl:value-of select="concat('&#10;let ', $hero, ' = start', translate(substring($hero, 1, 1), $lower, $upper), substring($hero, 2), '();&#10;')" />
      <xsl:value-of select="concat('let ', $pack, ' = start', translate(substring($pack, 1, 1), $lower, $upper), substring($pack, 2), '();&#10;')" />
      <xsl:for-each select="$chase-food">
        <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
        <xsl:text>let </xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:value-of select="concat(' = spread(&quot;', @char, '&quot;, ', $size, ');&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$chase-marks">
        <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
        <xsl:text>let </xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:value-of select="concat(' = { position: placeOf(&quot;', @char, '&quot;, ', $size)" />
        <xsl:call-template name="chase-between" />
        <xsl:value-of select="concat('), velocity: { x: 0, y: 0 }, size: ', $size, ' };&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$chase-pieces">
        <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
        <xsl:text>let </xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:value-of select="concat(' = { position: placeOf(&quot;', @char, '&quot;, ', $size)" />
        <xsl:call-template name="chase-between" />
        <xsl:value-of select="concat('), velocity: { x: 0, y: 0 }, size: ', $size, ', look: &quot;', sprite[1]/@name, '&quot;, shown: 0 };&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$chase-food[animation]">
        <xsl:text>let </xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>Time = 0; // for its pictures in turn&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('let ', $hero, 'Time = 0; // for its pictures in turn&#10;')" />
      <xsl:value-of select="concat('let ', $mode, ' = &quot;', $chase-mode/sprite[1]/@name, '&quot;;&#10;let ', $mode, 'Time = 0; // how long it has been so&#10;')" />
      <xsl:text>let schedule = [</xsl:text>
      <xsl:call-template name="chase-schedule" />
      <xsl:text>]; // how long each wave to come lasts, the next first&#10;</xsl:text>
      <xsl:for-each select="$chase-nudges">
        <xsl:value-of select="concat('let until', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2), ' = ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="timers/timer/every" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- 7, 20, 7, ...: each wave's seconds, its own or the waves' -->
  <xsl:template name="chase-schedule">
    <xsl:for-each select="$chase-waves">
      <xsl:call-template name="chase-wave-list">
        <xsl:with-param name="waves" select="." />
        <xsl:with-param name="at" select="1" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="chase-wave-list">
    <xsl:param name="waves" />
    <xsl:param name="at" />
    <xsl:if test="$at &lt;= number($waves/columns)">
      <xsl:if test="$at &gt; 1">, </xsl:if>
      <xsl:variable name="own" select="$waves/column[number = $at]/variables/variable" />
      <xsl:choose>
        <xsl:when test="$own"><xsl:value-of select="normalize-space($own)" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="normalize-space($waves/variables/variable)" /></xsl:otherwise>
      </xsl:choose>
      <xsl:call-template name="chase-wave-list">
        <xsl:with-param name="waves" select="$waves" />
        <xsl:with-param name="at" select="$at + 1" />
      </xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- in newGame(): everything in its place, the schedule full -->
  <xsl:template name="chase-starts">
    <xsl:if test="$chase-map">
      <xsl:variable name="hero" select="$chase-hero/@name" />
      <xsl:variable name="pack"><xsl:call-template name="chase-pack-name" /></xsl:variable>
      <xsl:variable name="mode" select="$chase-mode/@name" />
      <xsl:value-of select="concat('&#9;', $hero, ' = start', translate(substring($hero, 1, 1), $lower, $upper), substring($hero, 2), '();&#10;')" />
      <xsl:value-of select="concat('&#9;', $pack, ' = start', translate(substring($pack, 1, 1), $lower, $upper), substring($pack, 2), '();&#10;')" />
      <xsl:for-each select="$chase-food">
        <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:value-of select="concat(' = spread(&quot;', @char, '&quot;, ', $size, ');&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$chase-pieces">
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:value-of select="concat('.look = &quot;', sprite[1]/@name, '&quot;;&#10;')" />
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;', $mode, ' = &quot;', $chase-mode/sprite[1]/@name, '&quot;;&#10;&#9;', $mode, 'Time = 0;&#10;&#9;schedule = [')" />
      <xsl:call-template name="chase-schedule" />
      <xsl:text>];&#10;</xsl:text>
      <xsl:for-each select="$chase-nudges">
        <xsl:value-of select="concat('&#9;until', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2), ' = ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="timers/timer/every" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- what a hunter does: an action of its own, or the pack's -->
  <xsl:template name="chase-pack-do">
    <xsl:param name="commands" />
    <xsl:param name="one" />
    <xsl:param name="indent" />
    <xsl:for-each select="$commands">
      <xsl:value-of select="$indent" />
      <xsl:choose>
        <xsl:when test="self::become[not(@object)]">
          <xsl:value-of select="concat($one, '.look = &quot;', @sprite, '&quot;;&#10;', $indent, $one, '.lookTime = 0;')" />
        </xsl:when>
        <xsl:when test="self::trigger[@action = 'out']"><xsl:value-of select="concat('letOut(', $one, ');')" /></xsl:when>
        <xsl:when test="self::trigger[@object = $chase-hero/@name]">
          <xsl:value-of select="concat($chase-hero/@name, '.inPlay = false;')" />
        </xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="do" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- targetOf(): what a hunter makes for by its look and the mode -->
  <xsl:template name="chase-target-function">
    <xsl:variable name="hero" select="$chase-hero/@name" />
    <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
    <xsl:variable name="pack"><xsl:call-template name="chase-pack-name" /></xsl:variable>
    <xsl:variable name="mode" select="$chase-mode/@name" />
    <xsl:value-of select="concat('&#10;// What it makes for: home while it is ', $chase-pack/timers/timer[hunt]/@sprite, '; else, by the mode, its corner&#10;// or its own chase of the ', $hero, ' (none while the ', $hero, ' is out of play).&#10;function targetOf(', $one, ') {&#10;')" />
    <xsl:for-each select="$chase-pack/timers/timer[hunt]">
      <xsl:value-of select="concat('&#9;if (', $one, '.look === &quot;', @sprite, '&quot;) { return { x: ', hunt/@object, '.position.x + ', hunt/@object, '.size.x / 2, y: ', hunt/@object, '.position.y + ', hunt/@object, '.size.y / 2 }; }&#10;')" />
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;const there = { x: ', $hero, '.position.x + ', $hero, '.size.x / 2, y: ', $hero, '.position.y + ', $hero, '.size.y / 2 };&#10;')" />
    <xsl:value-of select="concat('&#9;const ahead = ', $hero, '.facing;&#10;&#9;switch (', $one, '.name) {&#10;')" />
    <xsl:for-each select="$chase-pack/group">
      <xsl:variable name="scatter" select="actions/action[@name = 'scatter']/hunt" />
      <xsl:variable name="chase" select="actions/action[@name = 'chase']/hunt" />
      <xsl:value-of select="concat('&#9;case &quot;', @name, '&quot;:&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $mode, ' === &quot;scatter&quot;) { return ', $scatter/@object, '; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (!', $hero, '.inPlay) { return null; }&#10;')" />
      <xsl:for-each select="$chase/retreat">
        <xsl:value-of select="concat('&#9;&#9;if (Math.hypot(there.x - (', $one, '.position.x + ', $one, '.size.x / 2), there.y - (', $one, '.position.y + ', $one, '.size.y / 2)) &lt; ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
        <xsl:value-of select="concat(' * tileSize) { return ', @object, '; }&#10;')" />
      </xsl:for-each>
      <xsl:choose>
        <xsl:when test="$chase/with">
          <xsl:variable name="reach" select="concat(normalize-space($chase/ahead), ' * tileSize')" />
          <xsl:value-of select="concat('&#9;&#9;{&#10;&#9;&#9;&#9;const spot = { x: there.x + ahead.x * ', $reach, ', y: there.y + ahead.y * ', $reach, ' };&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;const other = ', $pack, '.find(each =&gt; each.name === &quot;', $chase/with/@object, '&quot;);&#10;')" />
          <xsl:text>			if (other === undefined) { return spot; }
			return { x: spot.x * 2 - (other.position.x + other.size.x / 2), y: spot.y * 2 - (other.position.y + other.size.y / 2) };
		}
</xsl:text>
        </xsl:when>
        <xsl:when test="$chase/ahead">
          <xsl:variable name="reach" select="concat(normalize-space($chase/ahead), ' * tileSize')" />
          <xsl:value-of select="concat('&#9;&#9;return { x: there.x + ahead.x * ', $reach, ', y: there.y + ahead.y * ', $reach, ' };&#10;')" />
        </xsl:when>
        <xsl:otherwise><xsl:text>&#9;&#9;return there;&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>	}
	return null;
}
</xsl:text>
  </xsl:template>

  <!-- the timers: the mode's waves, the nudge, the pack's looks, a piece's look -->
  <xsl:template name="chase-timer-lines">
    <xsl:if test="$chase-map">
      <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
      <xsl:variable name="pack"><xsl:call-template name="chase-pack-name" /></xsl:variable>
      <xsl:variable name="mode" select="$chase-mode/@name" />
      <xsl:value-of select="concat('&#9;', $mode, 'Time += elapsed;&#10;&#9;if (schedule.length &gt; 0 &amp;&amp; ', $mode, 'Time &gt;= schedule[0]) { switchMode(); }&#10;')" />
      <xsl:for-each select="$chase-nudges">
        <xsl:variable name="until" select="concat('until', translate(substring(@name, 1, 1), $lower, $upper), substring(@name, 2))" />
        <xsl:value-of select="concat('&#9;', $until, ' -= elapsed;&#10;&#9;if (', $until, ' &lt;= 0) {&#10;&#9;&#9;', $until, ' += ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="timers/timer/every" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
        <xsl:for-each select="timers/timer/*[not(self::every)]">
          <xsl:text>&#9;&#9;</xsl:text>
          <xsl:apply-templates select="." mode="do" />
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $pack, ') {&#10;&#9;&#9;', $one, '.lookTime += elapsed;&#10;')" />
      <xsl:for-each select="$chase-pack/timers/timer[@sprite][become]">
        <xsl:value-of select="concat('&#9;&#9;if (', $one, '.look === &quot;', @sprite, '&quot; &amp;&amp; ', $one, '.lookTime &gt;= ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="after | every" /></xsl:call-template>
        <xsl:text>) {&#10;</xsl:text>
        <xsl:call-template name="chase-pack-do"><xsl:with-param name="commands" select="*[not(self::after or self::every)]" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.untilOut &gt; 0) {&#10;&#9;&#9;&#9;', $one, '.untilOut -= elapsed;&#10;&#9;&#9;&#9;if (', $one, '.untilOut &lt;= 0) { letOut(', $one, '); }&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
      <xsl:for-each select="$chase-pieces[animation/once]">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;if (', $named, '.look !== &quot;', animation/then/@sprite, '&quot;) {&#10;&#9;&#9;', $named, '.shown += elapsed;&#10;&#9;&#9;if (', $named, '.shown &gt;= ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /></xsl:call-template>
        <xsl:value-of select="concat(') { ', $named, '.look = &quot;', animation/then/@sprite, '&quot;; }&#10;&#9;}&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$chase-food[animation]">
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>Time += elapsed;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;', $chase-hero/@name, 'Time += elapsed;&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- the keys held, the moves: the walker, the pack (along the way out, or walking), round at the window's sides -->
  <xsl:template name="chase-move-lines">
    <xsl:if test="$chase-map">
      <xsl:variable name="hero" select="$chase-hero/@name" />
      <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
      <xsl:variable name="pack"><xsl:call-template name="chase-pack-name" /></xsl:variable>
      <xsl:for-each select="$played/inputs//input[trigger/@object = $hero]">
        <xsl:text>&#9;if (</xsl:text>
        <xsl:call-template name="held-test" />
        <xsl:text>) { </xsl:text>
        <xsl:apply-templates select="trigger" mode="do" />
        <xsl:text> }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;if (', $hero, '.inPlay) {&#10;&#9;&#9;walk(', $hero, ', ', $hero, '.speed, elapsed, (at, moving) =&gt; {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $hero, '.wish.x === 0 &amp;&amp; ', $hero, '.wish.y === 0) { return null; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (open(at, ', $hero, '.wish, ', $hero, '.going, moving, true)) { return ', $hero, '.wish; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (moving &amp;&amp; open(at, ', $hero, '.going, ', $hero, '.going, moving, true)) { return ', $hero, '.going; }&#10;')" />
      <xsl:text>			return null;
		});
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;if (', $hero, '.position.x + ', $hero, '.size.x &lt; 0) { ', $hero, '.position.x = windowWidth; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;else if (', $hero, '.position.x &gt; windowWidth) { ', $hero, '.position.x = -', $hero, '.size.x; }&#10;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $pack, ') {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.path !== null) {&#10;&#9;&#9;&#9;takePath(', $one, ', elapsed);&#10;&#9;&#9;&#9;continue;&#10;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;walk(', $one, ', speedOf(', $one, '), elapsed, (at, moving) =&gt; wayOf(', $one, ', at, moving));&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.position.x + ', $one, '.size.x &lt; 0) { ', $one, '.position.x = windowWidth; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;else if (', $one, '.position.x &gt; windowWidth) { ', $one, '.position.x = -', $one, '.size.x; }&#10;&#9;}&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- the box a piece touches with: its hitbox -->
  <xsl:template name="chase-body">
    <xsl:param name="piece" />
    <xsl:param name="named" />
    <xsl:variable name="hitbox" select="$piece/collisions/hitbox" />
    <xsl:choose>
      <xsl:when test="$hitbox/left">
        <xsl:value-of select="concat('{ position: { x: ', $named, '.position.x + ', number($hitbox/left), ', y: ', $named, '.position.y + ', number($hitbox/top), ' }, size: { x: ', $named, '.size.x - ', number($hitbox/left) + number($hitbox/right), ', y: ', $named, '.size.y - ', number($hitbox/top) + number($hitbox/bottom), ' } }')" />
      </xsl:when>
      <xsl:when test="$hitbox">
        <xsl:value-of select="concat('{ position: { x: ', $named, '.position.x + ', normalize-space($hitbox/position/x), ', y: ', $named, '.position.y + ', normalize-space($hitbox/position/y), ' }, size: { x: ', normalize-space($hitbox/rectangle/width), ', y: ', normalize-space($hitbox/rectangle/height), ' } }')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$named" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- what meets the walker: the food, a piece in a look, the pack; the pack meeting a mark -->
  <xsl:template name="chase-meetings">
    <xsl:if test="$chase-map">
      <xsl:variable name="hero" select="$chase-hero/@name" />
      <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
      <xsl:variable name="pack"><xsl:call-template name="chase-pack-name" /></xsl:variable>
      <xsl:variable name="hero-body"><xsl:call-template name="chase-body"><xsl:with-param name="piece" select="$chase-hero" /><xsl:with-param name="named" select="$hero" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;const ', $hero, 'Body = ', $hero-body, ';&#10;')" />
      <xsl:for-each select="$chase-food">
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="rule" select="collisions/collision[@object = $hero]" />
        <xsl:value-of select="concat('&#9;for (let at = ', $list, '.length - 1; at &gt;= 0; --at) {&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;if (!', $hero, '.inPlay || !touching(', $list, '[at], ', $hero, 'Body)) { continue; }&#10;')" />
        <xsl:for-each select="$rule/*[not(self::die)][not(self::become[@object = $chase-pack/@name][preceding-sibling::become[@object = $chase-pack/@name]])]">
          <xsl:text>&#9;&#9;</xsl:text>
          <xsl:choose>
            <xsl:when test="self::become[@object = $chase-pack/@name]">scare();</xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="do" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:value-of select="concat('&#9;&#9;', $list, '.splice(at, 1);&#10;&#9;}&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$chase-pieces[collisions/collision[@object = $hero]]">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="rule" select="collisions/collision[@object = $hero]" />
        <xsl:variable name="look" select="(sprite[@name = $rule/@sprite] | animation[@name = $rule/@sprite]/frame)[1]/@sprite | sprite[@name = $rule/@sprite]/@name" />
        <xsl:value-of select="concat('&#9;if (', $hero, '.inPlay &amp;&amp; ', $named, '.look === &quot;', $look, '&quot; &amp;&amp; touching(', $named, ', ', $hero, 'Body)) {&#10;')" />
        <xsl:for-each select="$rule/*">
          <xsl:text>&#9;&#9;</xsl:text>
          <xsl:choose>
            <xsl:when test="self::become[not(@object)]"><xsl:value-of select="concat($named, '.look = &quot;', @sprite, '&quot;;')" /></xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="do" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:variable name="pack-body"><xsl:call-template name="chase-body"><xsl:with-param name="piece" select="$chase-pack" /><xsl:with-param name="named" select="$one" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $pack, ') {&#10;')" />
      <xsl:for-each select="$chase-pack/collisions/collision[@object]">
        <xsl:choose>
          <xsl:when test="collision">
            <xsl:value-of select="concat('&#9;&#9;if (', $hero, '.inPlay &amp;&amp; touching(', $pack-body, ', ', $hero, 'Body)) {&#10;')" />
            <xsl:for-each select="collision">
              <xsl:value-of select="concat('&#9;&#9;&#9;', substring('} else ', 1, 7 * number(position() &gt; 1)), 'if (', $one, '.look === &quot;', @sprite, '&quot;) {&#10;')" />
              <xsl:call-template name="chase-pack-do"><xsl:with-param name="commands" select="*" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
            </xsl:for-each>
            <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('&#9;&#9;if (', $one, '.look === &quot;', @sprite, '&quot; &amp;&amp; touching(', $pack-body, ', ', @object, ')) {&#10;')" />
            <xsl:call-template name="chase-pack-do"><xsl:with-param name="commands" select="*" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
            <xsl:text>&#9;&#9;}&#10;</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- the chase's pieces by name, in other rules -->
  <xsl:template match="reset[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/object[maze]/@name]" mode="do" priority="7">
    <xsl:value-of select="concat(@object, ' = start', translate(substring(@object, 1, 1), $lower, $upper), substring(@object, 2), '();')" />
  </xsl:template>
  <xsl:template match="reset[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/group[maze]/@name]" mode="do" priority="7">
    <xsl:variable name="pack"><xsl:call-template name="chase-pack-name" /></xsl:variable>
    <xsl:value-of select="concat($pack, ' = start', translate(substring($pack, 1, 1), $lower, $upper), substring($pack, 2), '();')" />
  </xsl:template>
  <xsl:template match="reset[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/group[not(maze)]/@name]" mode="do" priority="7">
    <xsl:for-each select="$chase-map/group[@name = current()/@object]/group[@char = $chase-food/@char]">
      <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
      <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
      <xsl:call-template name="object-name" />
      <xsl:value-of select="concat(' = spread(&quot;', @char, '&quot;, ', $size, ');')" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="reset[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/../object[timers/timer/send]/@name]" mode="do" priority="7">
    <xsl:value-of select="concat(@object, ' = &quot;', $chase-mode/sprite[1]/@name, '&quot;; ', @object, 'Time = 0;')" />
  </xsl:template>
  <xsl:template match="reset[@object = /game/states//objects[map[not(cells or room)][object/maze][group/maze]]/object[not(sprite)][timers][not(timers/timer/send)]/@name]" mode="do" priority="7">
    <xsl:variable name="nudge" select="$chase-nudges[@name = current()/@object]" />
    <xsl:value-of select="concat('until', translate(substring(@object, 1, 1), $lower, $upper), substring(@object, 2), ' = ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="$nudge/timers/timer/every" /></xsl:call-template>
    <xsl:text>;</xsl:text>
  </xsl:template>
  <xsl:template match="become[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/object[not(maze)][count(sprite) &gt; 1]/@name]" mode="do" priority="7">
    <xsl:variable name="piece" select="$chase-pieces[@name = current()/@object]" />
    <xsl:variable name="look" select="$piece/sprite[@name = current()/@sprite]/@name | $piece/animation[@name = current()/@sprite]/frame[1]/@sprite" />
    <xsl:value-of select="concat(@object, '.look = &quot;', $look, '&quot;; ', @object, '.shown = 0;')" />
  </xsl:template>
  <xsl:template match="trigger[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/object[maze]/@name]" mode="do" priority="7">
    <xsl:variable name="go" select="$chase-hero/actions/action[@name = current()/@action]/go" />
    <xsl:choose>
      <xsl:when test="$go">
        <xsl:text>go(</xsl:text>
        <xsl:call-template name="chase-way"><xsl:with-param name="direction" select="$go/@direction" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$go" /></xsl:call-template>
        <xsl:text>);</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($chase-hero/@name, '.inPlay = false;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="trigger[@object = /game/states//objects/map[not(cells or room)][object/maze][group/maze]/group[maze]/group/@name]" mode="do" priority="7">
    <xsl:variable name="pack"><xsl:call-template name="chase-pack-name" /></xsl:variable>
    <xsl:value-of select="concat('letOut(', $pack, '[', count($chase-pack/group[@name = current()/@object]/preceding-sibling::group), ']);')" />
  </xsl:template>
  <!-- how many of a list's class are left: crumbs.length + cheese.length -->
  <xsl:template name="chase-count">
    <xsl:param name="class" />
    <xsl:for-each select="$chase-map/group[@class = $class]/group[@char = $chase-food/@char]">
      <xsl:if test="position() &gt; 1"> + </xsl:if>
      <xsl:call-template name="object-name" />
      <xsl:text>.length</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- a picture's palette, or none for one of no colours -->
  <xsl:template name="chase-palette">
    <xsl:param name="bitmap" />
    <xsl:choose>
      <xsl:when test="count($bitmap | $colored-pictures) = count($colored-pictures)"><xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:when>
      <xsl:otherwise>undefined</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- drawn: the walls from the rows, the food, the pieces, the walker turned, the pack -->
  <xsl:template name="chase-draw-lines">
    <xsl:variable name="rows"><xsl:call-template name="chase-rows-name" /></xsl:variable>
    <xsl:variable name="hero" select="$chase-hero/@name" />
    <xsl:variable name="one"><xsl:call-template name="chase-pack-one" /></xsl:variable>
    <xsl:variable name="pack"><xsl:call-template name="chase-pack-name" /></xsl:variable>
    <line><xsl:value-of select="concat('for (let row = 0; row &lt; ', $rows, '.length; ++row) {')" /></line>
    <line depth="1"><xsl:value-of select="concat('for (let column = 0; column &lt; ', $rows, '[row].length; ++column) {')" /></line>
    <line depth="2">const x = mazeLeft + column * tileSize;</line>
    <line depth="2">const y = mazeTop + row * tileSize;</line>
    <xsl:for-each select="$chase-walls">
      <xsl:variable name="size"><xsl:call-template name="chase-size"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
      <xsl:variable name="width" select="normalize-space(substring-before(substring-after($size, 'x: '), ','))" />
      <xsl:variable name="height" select="normalize-space(substring-before(substring-after($size, 'y: '), '}'))" />
      <line depth="2">
        <xsl:value-of select="concat('if (', $rows, '[row][column] === &quot;', @char, '&quot;) { ')" />
        <xsl:choose>
          <xsl:when test="sprite/bitmap">
            <xsl:text>pixels(</xsl:text>
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = current()/sprite/bitmap/@from]" /></xsl:call-template>
            <xsl:value-of select="concat(', x, y, ', $width, ', ', $height, ', ')" />
            <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = current()/sprite/bitmap/@from]" /></xsl:call-template>
            <xsl:text>); }</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('box(x, y + (tileSize - ', $height, ') / 2, ', $width, ', ', $height, ', ')" />
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template>
            <xsl:text>); }</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </line>
    </xsl:for-each>
    <line depth="1">}</line>
    <line>}</line>
    <xsl:for-each select="$chase-food">
      <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="animation">
          <xsl:variable name="frames" select="animation/frame" />
          <xsl:variable name="first" select="/game/pictures/bitmap[@name = current()/sprite[@name = $frames[1]/@sprite]/bitmap/@from]" />
          <xsl:variable name="second" select="/game/pictures/bitmap[@name = current()/sprite[@name = $frames[2]/@sprite]/bitmap/@from]" />
          <line><xsl:value-of select="concat('const ', $list, 'Lit = Math.floor(', $list, 'Time / ', normalize-space(animation/seconds), ') % ', count($frames), ' === 0;')" /></line>
          <line>
            <xsl:value-of select="concat('for (const each of ', $list, ') { pixels(', $list, 'Lit ? ')" />
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$first" /></xsl:call-template>
            <xsl:text> : </xsl:text>
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$second" /></xsl:call-template>
            <xsl:value-of select="concat(', each.position.x, each.position.y, each.size.x, each.size.y, ', $list, 'Lit ? ')" />
            <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="$first" /></xsl:call-template>
            <xsl:text> : </xsl:text>
            <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="$second" /></xsl:call-template>
            <xsl:text>); }</xsl:text>
          </line>
        </xsl:when>
        <xsl:otherwise>
          <line>
            <xsl:value-of select="concat('for (const each of ', $list, ') { box(each.position.x, each.position.y, each.size.x, each.size.y, ')" />
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template>
            <xsl:text>); }</xsl:text>
          </line>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$chase-pieces">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:for-each select="sprite[bitmap]">
        <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = current()/bitmap/@from]" />
        <line>
          <xsl:value-of select="concat('if (', $named, '.look === &quot;', @name, '&quot;) { pixels(')" />
          <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          <xsl:value-of select="concat(', ', $named, '.position.x, ', $named, '.position.y, ', $named, '.size.x, ', $named, '.size.y, ')" />
          <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          <xsl:text>); }</xsl:text>
        </line>
      </xsl:for-each>
    </xsl:for-each>
    <!-- the walker, its pictures in turn, turned the way it faces -->
    <xsl:variable name="frames" select="$chase-hero/animation/frame" />
    <line><xsl:value-of select="concat('if (', $hero, '.inPlay) {')" /></line>
    <line depth="1"><xsl:value-of select="concat('const frame = Math.floor(', $hero, 'Time / ', normalize-space($chase-hero/animation/seconds), ') % ', count($frames), ';')" /></line>
    <line depth="1">
      <xsl:text>const look = </xsl:text>
      <xsl:for-each select="$frames[position() &gt; 1]">
        <xsl:value-of select="concat('frame === ', position(), ' ? ')" />
        <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = $chase-hero/sprite[@name = current()/@sprite]/bitmap/@from]" /></xsl:call-template>
        <xsl:text> : </xsl:text>
      </xsl:for-each>
      <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = $chase-hero/sprite[@name = $frames[1]/@sprite]/bitmap/@from]" /></xsl:call-template>
      <xsl:text>;</xsl:text>
    </line>
    <line depth="1"><xsl:value-of select="concat('const heading = Math.atan2(', $hero, '.facing.x, -', $hero, '.facing.y) * 180 / Math.PI;')" /></line>
    <line depth="1">
      <xsl:value-of select="concat('turned(look, ', $hero, '.position.x + ', $hero, '.size.x / 2, ', $hero, '.position.y + ', $hero, '.size.y / 2, ', $hero, '.size.x, ', $hero, '.size.y, heading, ')" />
      <xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = $chase-hero/sprite[1]/bitmap/@from]" /></xsl:call-template>
      <xsl:text>);</xsl:text>
    </line>
    <line>}</line>
    <!-- the pack, each its look, its own colour while it shows the first -->
    <line><xsl:value-of select="concat('for (const ', $one, ' of ', $pack, ') {')" /></line>
    <xsl:for-each select="$chase-pack/sprite">
      <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = current()/bitmap/@from]" />
      <line depth="1">
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:value-of select="concat('if (', $one, '.look === &quot;', @name, '&quot;) { pixels(')" />
        <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
        <xsl:value-of select="concat(', ', $one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y, ')" />
        <xsl:choose>
          <xsl:when test="position() = 1"><xsl:value-of select="concat($one, 'Colors[', $one, '.name]')" /></xsl:when>
          <xsl:otherwise><xsl:call-template name="chase-palette"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
        <xsl:text>); }</xsl:text>
      </line>
    </xsl:for-each>
    <line>}</line>
  </xsl:template>

  <!-- const catColors = { ginger: ... }: each kind's colours in its first look -->
  <xsl:template name="chase-palettes">
    <xsl:if test="$chase-map">
      <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = $chase-pack/sprite[1]/bitmap/@from]" />
      <xsl:text>const </xsl:text>
      <xsl:call-template name="chase-pack-one" />
      <xsl:text>Colors = { // a kind's&#10;</xsl:text>
      <xsl:for-each select="$chase-pack/group">
        <xsl:value-of select="concat('&#9;', @name, ': { rest: ')" />
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space((sprite/bitmap/color | $bitmap/color[not(@char)])[1])" /></xsl:call-template>
        <xsl:text>, letters: {</xsl:text>
        <xsl:for-each select="$bitmap/color[@char]">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:call-template name="letter-key" />
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(.)" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text> } },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
