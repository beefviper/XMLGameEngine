<?xml version="1.0" encoding="UTF-8"?>
<!-- crowds.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Room maps and crowds (Robot Halls) written out, as windows-cpp-shape's
     crowds.xsl does: a room map is a list of boxes, the rows of the room
     the hero goes into read into it (startWalls()); a crowd is a list of
     plain objects, each with its kind (its inner group, "orange") and its
     timers, those of the room put in on going in (startRobots()). Each
     action is a function of the one it runs for, and its rules on meeting
     are run for each in play, those out of play swept away after. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- robot: one of a crowd -->
  <xsl:template name="crowd-one">
    <xsl:param name="crowd" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$crowd/@class" /></xsl:call-template></xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <!-- untilShoot: a crowd's timer, by the action it runs or its verb -->
  <xsl:template name="crowd-timer-name">
    <xsl:call-template name="camel">
      <xsl:with-param name="name">
        <xsl:text>until </xsl:text>
        <xsl:choose>
          <xsl:when test="*[not(self::every)][1][self::trigger]"><xsl:value-of select="trigger/@action" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="local-name(*[not(self::every)][1])" /></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <!-- the timers of a crowd's kinds, each once (the kinds' are alike) -->
  <xsl:template name="kind-timers">
    <xsl:param name="crowd" select="." />
    <xsl:copy-of select="$crowd/group[timers][1]/timers/timer" />
  </xsl:template>
  <!-- the actions of a crowd and its kinds, each once by name -->
  <xsl:template name="crowd-actions">
    <xsl:param name="crowd" select="." />
    <xsl:copy-of select="($crowd/actions/action | $crowd/group/actions/action)[not(@name = preceding::action[ancestor::group[count(. | $crowd) = 1]]/@name)]" />
  </xsl:template>
  <!-- "orange" -->
  <xsl:template name="crowd-kind">
    <xsl:param name="kind" select="." />
    <xsl:value-of select="concat('&quot;', $kind/@name, '&quot;')" />
  </xsl:template>

  <!-- robot.kind !== "quiet": of the kinds that have it, or none when all do -->
  <xsl:template name="kind-test">
    <xsl:param name="crowd" />
    <xsl:param name="kinds" />
    <xsl:param name="one" />
    <xsl:variable name="others" select="$crowd/group[count(. | $kinds) != count($kinds)]" />
    <xsl:choose>
      <xsl:when test="not($others)" />
      <xsl:when test="count($others) &lt; count($kinds)">
        <xsl:for-each select="$others">
          <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
          <xsl:value-of select="concat($one, '.kind !== ')" />
          <xsl:call-template name="crowd-kind" />
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$kinds">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:value-of select="concat($one, '.kind === ')" />
          <xsl:call-template name="crowd-kind" />
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- what a crowd sees past -->
  <xsl:variable name="crowd-sights" select="$crowds//action/condition/sees" />

  <!-- Before goTo(): each room map's tile, place and rows, its list; each crowd's list, and the time its pictures have taken turns. -->
  <xsl:template name="crowd-state">
    <xsl:for-each select="$room-maps">
      <xsl:variable name="map" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', @name, ', a tile a letter: ')" />
      <xsl:for-each select="group/descendant-or-self::group[@char]">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat(@char, ' ', @name)" />
      </xsl:for-each>
      <xsl:text>; each room its own rows.&#10;</xsl:text>
      <xsl:value-of select="concat('const ', $named, 'Tile = { x: ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/width" /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/height" /></xsl:call-template>
      <xsl:text> }; // a tile's size&#10;</xsl:text>
      <xsl:value-of select="concat('const ', $named, 'Position = { x: ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
      <xsl:text> }; // its top left&#10;</xsl:text>
      <xsl:value-of select="concat('const ', $named, 'Rows = {&#10;')" />
      <xsl:for-each select="$rooms">
        <xsl:variable name="room" select="@name" />
        <xsl:value-of select="concat('&#9;', $room, ': [&#10;')" />
        <xsl:for-each select="$map/room[@name = $room]/row">
          <xsl:value-of select="concat('&#9;&#9;&quot;', ., '&quot;,&#10;')" />
        </xsl:for-each>
        <xsl:text>&#9;],&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
      <xsl:for-each select="group">
        <xsl:text>let </xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text> = []; // the room's, from its rows&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:for-each select="$crowds">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;// The room', $quote, 's ', @name, ', while in play: ')" />
      <xsl:if test="group">each its kind, and </xsl:if>
      <xsl:text>how long until each of its timers goes off.&#10;</xsl:text>
      <xsl:value-of select="concat('let ', $named, ' = [];&#10;')" />
      <xsl:if test="animation">
        <xsl:value-of select="concat('let ', $named, 'Time = 0; // how long their pictures have taken turns&#10;')" />
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- in the helpers -->
  <xsl:template name="crowd-helpers">
    <xsl:if test="$crowds//action/condition/aim[lined]">
      <part>// The way from a thing's middle to another's when it is lined up with it, across, up or down or on a diagonal, within `within`; none when it is not.
function linedUp(thing, other, within) {
	const x = other.position.x + other.size.x / 2 - (thing.position.x + thing.size.x / 2);
	const y = other.position.y + other.size.y / 2 - (thing.position.y + thing.size.y / 2);
	const across = Math.abs(x);
	const upDown = Math.abs(y);
	const signs = { x: x &lt; 0 ? -1 : 1, y: y &lt; 0 ? -1 : 1 };
	if (upDown &lt;= within) { return { x: signs.x, y: 0 }; }
	if (across &lt;= within) { return { x: 0, y: signs.y }; }
	if (Math.abs(across - upDown) &lt;= within) { return { x: signs.x / Math.SQRT2, y: signs.y / Math.SQRT2 }; }
	return null;
}
</part>
    </xsl:if>
    <xsl:if test="$crowd-sights or $light-past">
      <part>// Whether the line from `from` to `to` crosses `box`.
function crosses(from, to, box) {
	const starts = [from.x, from.y];
	const ways = [to.x - from.x, to.y - from.y];
	const lows = [box.position.x, box.position.y];
	const highs = [box.position.x + box.size.x, box.position.y + box.size.y];
	let enters = 0;
	let leaves = 1;
	for (let axis = 0; axis &lt; 2; ++axis) {
		if (ways[axis] === 0) {
			if (starts[axis] &lt; lows[axis] || starts[axis] &gt; highs[axis]) { return false; }
			continue;
		}
		const first = (lows[axis] - starts[axis]) / ways[axis];
		const last = (highs[axis] - starts[axis]) / ways[axis];
		enters = Math.max(enters, Math.min(first, last));
		leaves = Math.min(leaves, Math.max(first, last));
		if (enters &gt; leaves) { return false; }
	}
	return true;
}
</part>
    </xsl:if>
  </xsl:template>

  <!-- Lines of a test on each of some things: `test` with @ the thing,
       while it is in play, and `then` when it holds. -->
  <xsl:template name="thing-lines">
    <xsl:param name="things" />
    <xsl:param name="one" />
    <xsl:param name="test" />
    <xsl:param name="then" />
    <xsl:choose>
      <xsl:when test="count($things) = 1">
        <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things" /></xsl:call-template></xsl:variable>
        <line>
          <xsl:text>if (</xsl:text>
          <xsl:if test="count($things | $dying) = count($dying)"><xsl:value-of select="concat($named, '.inPlay &amp;&amp; ')" /></xsl:if>
          <xsl:call-template name="replace"><xsl:with-param name="text" select="$test" /><xsl:with-param name="from" select="'@'" /><xsl:with-param name="to" select="$named" /></xsl:call-template>
          <xsl:value-of select="concat(') { ', $then, ' }')" />
        </line>
      </xsl:when>
      <xsl:when test="$things">
        <line>
          <xsl:value-of select="concat('for (const ', $one, ' of [')" />
          <xsl:for-each select="$things">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:call-template name="object-name" />
          </xsl:for-each>
          <xsl:text>]) {</xsl:text>
        </line>
        <line depth="1">
          <xsl:text>if (</xsl:text>
          <xsl:if test="$things[count(. | $dying) = count($dying)]"><xsl:value-of select="concat($one, '.inPlay &amp;&amp; ')" /></xsl:if>
          <xsl:call-template name="replace"><xsl:with-param name="text" select="$test" /><xsl:with-param name="from" select="'@'" /><xsl:with-param name="to" select="$one" /></xsl:call-template>
          <xsl:value-of select="concat(') { ', $then, ' }')" />
        </line>
        <line>}</line>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- After goTo(): each list started from the rows of the room, each
       crowd from its members in it, each crowd's actions, and what it sees. -->
  <xsl:template name="crowd-functions">
    <xsl:for-each select="$room-lists">
      <xsl:variable name="list" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="map"><xsl:call-template name="object-name"><xsl:with-param name="object" select=".." /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', ../@name, $quote, 's ', @name, ' in the room the hero is in, each a box in the middle of its tile.&#10;function start')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>() {&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;', $named, ' = [];&#10;&#9;const rows = ', $map, 'Rows[room];&#10;')" />
      <xsl:text>	for (let row = 0; row &lt; rows.length; ++row) {
		for (let column = 0; column &lt; rows[row].length; ++column) {
			let size;
			switch (rows[row][column]) {
</xsl:text>
      <xsl:for-each select="descendant-or-self::group[@char]">
        <xsl:value-of select="concat('&#9;&#9;&#9;case &quot;', @char, '&quot;: size = { x: ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="(sprite/rectangle/width | $list/sprite/rectangle/width)[last()]" /></xsl:call-template>
        <xsl:text>, y: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="(sprite/rectangle/height | $list/sprite/rectangle/height)[last()]" /></xsl:call-template>
        <xsl:text> }; break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>			default: continue; // nothing, or a piece of its own
			}
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $named, '.push({&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;position: { x: ', $map, 'Position.x + (column + 0.5) * ', $map, 'Tile.x - size.x / 2, y: ', $map, 'Position.y + (row + 0.5) * ', $map, 'Tile.y - size.y / 2 },&#10;')" />
      <xsl:text>				velocity: { x: 0, y: 0 },
				size,
			});
		}
	}
}
</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$crowds">
      <xsl:variable name="crowd" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
      <xsl:variable name="kind-timers"><xsl:call-template name="kind-timers" /></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', @name, ' of the room the hero is in, as they start.&#10;function start')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>() {&#10;&#9;const starts = [&#10;</xsl:text>
      <xsl:for-each select="$rooms">
        <xsl:variable name="room" select="@name" />
        <xsl:for-each select="$crowd//member[room/@name = $room]">
          <xsl:text>&#9;&#9;{ room: </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="$room" /></xsl:call-template>
          <xsl:if test="$crowd/group">
            <xsl:text>, kind: </xsl:text>
            <xsl:call-template name="crowd-kind"><xsl:with-param name="kind" select="ancestor::group[parent::group[count(. | $crowd) = 1]]" /></xsl:call-template>
          </xsl:if>
          <xsl:text>, at: { x: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
          <xsl:text>, y: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
          <xsl:text> } },&#10;</xsl:text>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text>&#9;];&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;', $named, ' = [];&#10;&#9;for (const start of starts) {&#10;&#9;&#9;if (start.room !== room) { continue; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const ', $one, ' = {&#10;&#9;&#9;&#9;position: { ...start.at },&#10;&#9;&#9;&#9;velocity: { x: 0, y: 0 },&#10;&#9;&#9;&#9;size: ')" />
      <xsl:call-template name="size" />
      <xsl:text>,&#10;&#9;&#9;&#9;inPlay: true,&#10;</xsl:text>
      <xsl:if test="group"><xsl:text>&#9;&#9;&#9;kind: start.kind,&#10;</xsl:text></xsl:if>
      <xsl:for-each select="timers/timer">
        <xsl:text>&#9;&#9;&#9;</xsl:text>
        <xsl:call-template name="crowd-timer-name" />
        <xsl:text>: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$crowd" /></xsl:call-template>
        <xsl:text>,&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="exsl:node-set($kind-timers)/timer">
        <xsl:text>&#9;&#9;&#9;</xsl:text>
        <xsl:call-template name="crowd-timer-name" />
        <xsl:text>: 0,&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;};&#10;</xsl:text>
      <xsl:for-each select="exsl:node-set($kind-timers)/timer">
        <xsl:variable name="test"><xsl:call-template name="kind-test"><xsl:with-param name="crowd" select="$crowd" /><xsl:with-param name="kinds" select="$crowd/group[timers]" /><xsl:with-param name="one" select="$one" /></xsl:call-template></xsl:variable>
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:if test="$test != ''"><xsl:value-of select="concat('if (', $test, ') { ')" /></xsl:if>
        <xsl:value-of select="concat($one, '.')" />
        <xsl:call-template name="crowd-timer-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$crowd" /></xsl:call-template>
        <xsl:text>;</xsl:text>
        <xsl:if test="$test != ''"> }</xsl:if>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;', $named, '.push(', $one, ');&#10;&#9;}&#10;')" />
      <xsl:if test="animation"><xsl:value-of select="concat('&#9;', $named, 'Time = 0;&#10;')" /></xsl:if>
      <xsl:text>}&#10;</xsl:text>
      <!-- each action, a function of the one it is run for -->
      <xsl:variable name="actions"><xsl:call-template name="crowd-actions" /></xsl:variable>
      <xsl:for-each select="exsl:node-set($actions)/action">
        <xsl:value-of select="concat('&#10;// A', substring('n', 1, number(contains('aeiou', substring($one, 1, 1)))), ' ', $one, $quote, 's ', @name)" />
        <xsl:if test="condition/sees">
          <xsl:value-of select="concat(': only when it sees the ', condition/sees/@object, ' past the ', condition/sees/past/@class, 's')" />
          <xsl:if test="condition/aim[lined]">, lined up with it</xsl:if>
        </xsl:if>
        <xsl:text>.&#10;function </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $one, ') {&#10;')" />
        <xsl:variable name="lines">
          <xsl:apply-templates select="*" mode="crowd-action">
            <xsl:with-param name="crowd" select="$crowd" />
            <xsl:with-param name="one" select="$one" />
          </xsl:apply-templates>
        </xsl:variable>
        <xsl:variable name="all" select="exsl:node-set($lines)/line" />
        <xsl:choose>
          <!-- a test first: it holds only for one in play -->
          <xsl:when test="$all[1]/@test">
            <xsl:value-of select="concat('&#9;if (!', $one, '.inPlay || ', substring-after(substring-before($all[1], ') { return; }'), 'if ('), ') { return; }&#10;')" />
            <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="$all[position() &gt; 1]" /><xsl:with-param name="indent" select="'&#9;'" /></xsl:call-template>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('&#9;if (!', $one, '.inPlay) { return; }&#10;')" />
            <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="$all" /><xsl:with-param name="indent" select="'&#9;'" /></xsl:call-template>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:for-each select="$crowd-sights[1]">
      <xsl:variable name="past" select="past/@class" />
      <xsl:value-of select="concat('&#10;// Whether a thing sees another: the line between their middles crosses no ', $past, ' in play.&#10;function sees(thing, other) {&#10;')" />
      <xsl:text>	const from = { x: thing.position.x + thing.size.x / 2, y: thing.position.y + thing.size.y / 2 };
	const to = { x: other.position.x + other.size.x / 2, y: other.position.y + other.size.y / 2 };
</xsl:text>
      <xsl:variable name="one"><xsl:call-template name="camel"><xsl:with-param name="name" select="$past" /></xsl:call-template></xsl:variable>
      <xsl:variable name="lines">
        <xsl:for-each select="$room-lists[@class = $past]">
          <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
          <line><xsl:value-of select="concat('if (', $list, '.some(', $one, ' =&gt; crosses(from, to, ', $one, '))) { return false; }')" /></line>
        </xsl:for-each>
        <xsl:call-template name="thing-lines">
          <xsl:with-param name="things" select="$things[(@class | parent::group/@class) = $past]" />
          <xsl:with-param name="one" select="$one" />
          <xsl:with-param name="test" select="'crosses(from, to, @)'" />
          <xsl:with-param name="then" select="'return false;'" />
        </xsl:call-template>
      </xsl:variable>
      <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($lines)/line" /><xsl:with-param name="indent" select="'&#9;'" /></xsl:call-template>
      <xsl:text>&#9;return true;&#10;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- A crowd's action's verbs, for the one it is run for. -->
  <xsl:template match="die" mode="crowd-action">
    <xsl:param name="one" />
    <line><xsl:value-of select="concat($one, '.inPlay = false;')" /></line>
  </xsl:template>
  <!-- a test: what it sees, and where it aims, each turning it back when it does not hold -->
  <xsl:template match="condition" mode="crowd-action">
    <xsl:param name="crowd" />
    <xsl:param name="one" />
    <xsl:for-each select="sees">
      <xsl:variable name="other"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = current()/@object]" /></xsl:call-template></xsl:variable>
      <line test="yes"><xsl:value-of select="concat('if (!sees(', $one, ', ', $other, ')) { return; }')" /></line>
    </xsl:for-each>
    <xsl:for-each select="aim">
      <xsl:variable name="other"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = current()/@object]" /></xsl:call-template></xsl:variable>
      <line>
        <xsl:value-of select="concat('const aim = linedUp(', $one, ', ', $other, ', ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="lined" /><xsl:with-param name="self" select="$crowd" /></xsl:call-template>
        <xsl:text>);</xsl:text>
      </line>
      <line>if (!aim) { return; }</line>
    </xsl:for-each>
    <xsl:for-each select="*[not(self::sees or self::aim)]">
      <line>
        <xsl:apply-templates select="." mode="do">
          <xsl:with-param name="self" select="$crowd" />
          <xsl:with-param name="who" select="$one" />
        </xsl:apply-templates>
      </line>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="*" mode="crowd-action">
    <xsl:param name="crowd" />
    <xsl:param name="one" />
    <line>
      <xsl:apply-templates select="." mode="do">
        <xsl:with-param name="self" select="$crowd" />
        <xsl:with-param name="who" select="$one" />
      </xsl:apply-templates>
    </line>
  </xsl:template>

  <!-- in goTo(): the room's lists and crowds, as they start -->
  <xsl:template name="crowd-going">
    <xsl:for-each select="$room-lists | $crowds">
      <xsl:text>&#9;start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- Each of a crowd's timers, and its kinds', for each of it; and the time its pictures take turns. -->
  <xsl:template name="crowd-timer-lines">
    <xsl:for-each select="$crowds[timers or group/timers]">
      <xsl:variable name="crowd" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
      <xsl:variable name="kind-timers"><xsl:call-template name="kind-timers" /></xsl:variable>
      <xsl:variable name="lines">
        <xsl:for-each select="timers/timer | exsl:node-set($kind-timers)/timer">
          <xsl:variable name="left"><xsl:value-of select="concat($one, '.')" /><xsl:call-template name="crowd-timer-name" /></xsl:variable>
          <xsl:variable name="test">
            <xsl:if test="not(ancestor::group[count(. | $crowd) = 1])">
              <xsl:call-template name="kind-test"><xsl:with-param name="crowd" select="$crowd" /><xsl:with-param name="kinds" select="$crowd/group[timers]" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
            </xsl:if>
          </xsl:variable>
          <xsl:variable name="timer">
            <line><xsl:value-of select="concat($left, ' -= elapsed;')" /></line>
            <line><xsl:value-of select="concat('while (', $left, ' &lt;= 0) {')" /></line>
            <xsl:for-each select="*[not(self::every)]">
              <line depth="1">
                <xsl:choose>
                  <xsl:when test="self::trigger">
                    <xsl:call-template name="camel"><xsl:with-param name="name" select="@action" /></xsl:call-template>
                    <xsl:value-of select="concat('(', $one, ');')" />
                  </xsl:when>
                  <xsl:otherwise>
                    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$crowd" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates>
                  </xsl:otherwise>
                </xsl:choose>
              </line>
            </xsl:for-each>
            <line depth="1">
              <xsl:value-of select="concat($left, ' += ')" />
              <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$crowd" /></xsl:call-template>
              <xsl:text>;</xsl:text>
            </line>
            <line>}</line>
          </xsl:variable>
          <xsl:choose>
            <xsl:when test="$test != ''">
              <xsl:call-template name="block-lines">
                <xsl:with-param name="header" select="concat('if (', $test, ')')" />
                <xsl:with-param name="lines" select="exsl:node-set($timer)/line" />
              </xsl:call-template>
            </xsl:when>
            <xsl:otherwise><xsl:copy-of select="$timer" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
      </xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $named, ') {&#10;')" />
      <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($lines)/line" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$crowds[animation]">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>Time += elapsed;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="crowd-moves">
    <xsl:for-each select="$crowds">
      <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ')" />
      <xsl:call-template name="object-name" />
      <xsl:value-of select="concat(') {&#10;&#9;&#9;', $one, '.position.x += ', $one, '.velocity.x * elapsed;&#10;&#9;&#9;', $one, '.position.y += ', $one, '.velocity.y * elapsed;&#10;&#9;}&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- Each of a crowd in play, its rules on what it meets; then those out of play swept away. -->
  <xsl:template name="crowd-meetings">
    <xsl:for-each select="$crowds">
      <xsl:variable name="crowd" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
      <xsl:variable name="lines">
        <xsl:for-each select="collisions/collision">
          <xsl:variable name="rule" select="." />
          <xsl:variable name="mine"><xsl:apply-templates select="*" mode="crowd-rule"><xsl:with-param name="one" select="$one" /></xsl:apply-templates></xsl:variable>
          <xsl:variable name="then"><xsl:for-each select="exsl:node-set($mine)/line[. != '']"><xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if><xsl:value-of select="." /></xsl:for-each></xsl:variable>
          <xsl:choose>
            <!-- one another: the rule for each of the two -->
            <xsl:when test="@class = $crowd/@class">
              <xsl:variable name="theirs"><xsl:apply-templates select="*" mode="crowd-rule"><xsl:with-param name="one" select="'other'" /></xsl:apply-templates></xsl:variable>
              <line><xsl:value-of select="concat('for (const other of ', $named, ') {')" /></line>
              <line depth="1">
                <xsl:value-of select="concat('if (other !== ', $one, ' &amp;&amp; other.inPlay &amp;&amp; touching(', $one, ', other)) { ', $then)" />
                <xsl:for-each select="exsl:node-set($theirs)/line[. != '']"><xsl:value-of select="concat(' ', .)" /></xsl:for-each>
                <xsl:text> }</xsl:text>
              </line>
              <line>}</line>
            </xsl:when>
            <!-- what is fired: each of it, taken away when the rule does -->
            <xsl:when test="$fired[@name = $rule/@object or ($rule/@class and @class = $rule/@class)]">
              <xsl:for-each select="$fired[@name = $rule/@object or ($rule/@class and @class = $rule/@class)]">
                <xsl:variable name="shot"><xsl:call-template name="object-name" /></xsl:variable>
                <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
                <xsl:choose>
                  <xsl:when test="$rule/despawn/@object = @name">
                    <line><xsl:value-of select="concat('const ', $shot, 'At = ', $list, '.findIndex(', $shot, ' =&gt; touching(', $one, ', ', $shot, '));')" /></line>
                    <line><xsl:value-of select="concat('if (', $shot, 'At !== -1) {')" /></line>
                    <xsl:for-each select="exsl:node-set($mine)/line[. != '']"><line depth="1"><xsl:value-of select="." /></line></xsl:for-each>
                    <line depth="1"><xsl:value-of select="concat($list, '.splice(', $shot, 'At, 1);')" /></line>
                    <line>}</line>
                  </xsl:when>
                  <xsl:otherwise>
                    <line><xsl:value-of select="concat('if (', $list, '.some(', $shot, ' =&gt; touching(', $one, ', ', $shot, '))) { ', $then, ' }')" /></line>
                  </xsl:otherwise>
                </xsl:choose>
              </xsl:for-each>
            </xsl:when>
            <xsl:otherwise>
              <xsl:for-each select="$room-lists[@class = $rule/@class]">
                <line>
                  <xsl:value-of select="concat('if (touchingAny(', $one, ', ')" />
                  <xsl:call-template name="object-name" />
                  <xsl:value-of select="concat(')) { ', $then, ' }')" />
                </line>
              </xsl:for-each>
              <xsl:call-template name="thing-lines">
                <xsl:with-param name="things" select="$things[(@name | parent::group/@name) = $rule/@object or ($rule/@class and (@class | parent::group/@class) = $rule/@class)]" />
                <xsl:with-param name="one">
                  <xsl:call-template name="camel"><xsl:with-param name="name" select="($rule/@class | $rule/@object)[1]" /></xsl:call-template>
                </xsl:with-param>
                <xsl:with-param name="test" select="concat('touching(', $one, ', @)')" />
                <xsl:with-param name="then" select="$then" />
              </xsl:call-template>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
      </xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $named, ') {&#10;&#9;&#9;if (!', $one, '.inPlay) { continue; }&#10;')" />
      <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($lines)/line" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
      <xsl:text>&#9;}&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;', $named, ' = ', $named, '.filter(', $one, ' =&gt; ', $one, '.inPlay);&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- A verb of a crowd's rule on meeting, for the one it is of. -->
  <xsl:template match="trigger" mode="crowd-rule">
    <xsl:param name="one" />
    <line>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@action" /></xsl:call-template>
      <xsl:value-of select="concat('(', $one, ');')" />
    </line>
  </xsl:template>
  <xsl:template match="reverse" mode="crowd-rule">
    <xsl:param name="one" />
    <line><xsl:value-of select="concat($one, '.velocity = { x: -', $one, '.velocity.x, y: -', $one, '.velocity.y };')" /></line>
  </xsl:template>
  <!-- (taking away what is fired is the rule's own lines') -->
  <xsl:template match="despawn" mode="crowd-rule" />

  <!-- drawing: each room map's list, and each crowd in its kind's colours, its picture by the time they take turns -->
  <xsl:template name="room-map-draw-lines">
    <xsl:for-each select="group">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="singular"><xsl:with-param name="name" select="$named" /></xsl:call-template></xsl:variable>
      <xsl:variable name="color">
        <!-- a colour each room gives it of its own: that there -->
        <xsl:for-each select="room">
          <xsl:text>room === </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="@name" /></xsl:call-template>
          <xsl:text> ? </xsl:text>
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(color)" /></xsl:call-template>
          <xsl:text> : </xsl:text>
        </xsl:for-each>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template>
      </xsl:variable>
      <xsl:variable name="hue">
        <xsl:choose>
          <xsl:when test="room"><xsl:value-of select="concat($one, 'Color')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$color" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:if test="room">
        <line><xsl:value-of select="concat('const ', $hue, ' = ', $color, ';')" /></line>
      </xsl:if>
      <xsl:variable name="box" select="concat('box(', $one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y, ', $hue, ');')" />
      <xsl:choose>
        <xsl:when test="normalize-space(dark) = 'unlit'">
          <line><xsl:value-of select="concat('for (const ', $one, ' of ', $named, ') {')" /></line>
          <line depth="1"><xsl:value-of select="concat('if (lit(', $one, ')) { ', $box, ' }')" /></line>
          <line>}</line>
        </xsl:when>
        <xsl:otherwise>
          <line><xsl:value-of select="concat('for (const ', $one, ' of ', $named, ') { ', $box, ' }')" /></line>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="crowd-palettes-name">
    <xsl:call-template name="crowd-one" />
    <xsl:text>Colors</xsl:text>
  </xsl:template>

  <!-- const robotColors = { quiet: ... }: a kind's colours -->
  <xsl:template name="crowd-palettes">
    <xsl:for-each select="$crowds">
      <xsl:variable name="crowd" select="." />
      <xsl:variable name="bitmap" select="$pictures[@name = $crowd/sprite[1]/bitmap/@from]" />
      <xsl:text>const </xsl:text>
      <xsl:call-template name="crowd-palettes-name" />
      <xsl:text> = </xsl:text>
      <xsl:choose>
        <xsl:when test="group">
          <xsl:text>{ // a kind's&#10;</xsl:text>
          <xsl:for-each select="group">
            <xsl:value-of select="concat('&#9;', @name, ': { rest: ')" />
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space((sprite[1]/bitmap/color | $bitmap/color[not(@char)])[1])" /></xsl:call-template>
            <xsl:text>, letters: { } },&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>};&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>{ rest: </xsl:text>
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($bitmap/color[not(@char)])" /></xsl:call-template>
          <xsl:text>, letters: { } };&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="crowd-draw-lines">
    <xsl:variable name="crowd" select="." />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
    <xsl:variable name="palette"><xsl:call-template name="crowd-palettes-name" /></xsl:variable>
    <xsl:variable name="frames" select="animation/frame" />
    <xsl:variable name="look">
      <xsl:choose>
        <xsl:when test="$frames">
          <xsl:for-each select="$frames[position() &gt; 1]">
            <xsl:value-of select="concat($one, 'Frame === ', position(), ' ? ')" />
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $crowd/sprite[@name = current()/@sprite]/bitmap/@from]" /></xsl:call-template>
            <xsl:text> : </xsl:text>
          </xsl:for-each>
          <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $crowd/sprite[@name = $frames[1]/@sprite]/bitmap/@from]" /></xsl:call-template>
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $crowd/sprite[1]/bitmap/@from]" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$frames">
      <line><xsl:value-of select="concat('const ', $one, 'Frame = Math.floor(', $named, 'Time / ', normalize-space(animation/seconds), ') % ', count($frames), ';')" /></line>
    </xsl:if>
    <line>
      <xsl:value-of select="concat('for (const ', $one, ' of ', $named, ') { pixels(', $look, ', ', $one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y, ', $palette)" />
      <xsl:if test="group"><xsl:value-of select="concat('[', $one, '.kind]')" /></xsl:if>
      <xsl:text>); }</xsl:text>
    </line>
  </xsl:template>
</xsl:stylesheet>
