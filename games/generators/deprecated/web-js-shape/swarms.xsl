<?xml version="1.0" encoding="UTF-8"?>
<!-- swarms.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- A swarm (Swarm Dive's hive) written out, as windows-cpp-shape's swarms.xsl
     writes it (arcade.xsl covers it): one array of its members, each its
     row, its place in the swarm (home, which a <shift> moves), its
     numbers, its own timer, and the name of the path it flies, if any.
     The paths are a table by name (speed, start, legs, then home); a path
     whose legs do something or aim as they set off has a function for
     that (diveLeg). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- hornet.row === "drones1" || ... -->
  <xsl:template name="row-test">
    <xsl:param name="rows" />
    <xsl:param name="one" />
    <xsl:for-each select="$rows">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="concat($one, '.row === &quot;', @name, '&quot;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- The paths, the swarm and its sending, and their functions. -->
  <xsl:template name="swarm-state">
    <xsl:if test="$swarm-paths">
      <xsl:text>
// The paths flown out and home, by name: how fast, where each puts the one
// flying it as it sets off if anywhere, and its legs, each so far across and
// down from where the leg began; then home to its place.
const paths = {
</xsl:text>
      <xsl:for-each select="$swarm-paths">
        <xsl:variable name="live" select="count(. | $leg-paths) = count($leg-paths)" />
        <xsl:value-of select="concat('&#9;', @name, ': { speed: ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="speed" /></xsl:call-template>
        <xsl:text>, start: </xsl:text>
        <xsl:choose>
          <xsl:when test="start">
            <xsl:text>{ x: </xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="start/x" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
            <xsl:text>, y: </xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="start/y" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
            <xsl:text> }</xsl:text>
          </xsl:when>
          <xsl:otherwise>null</xsl:otherwise>
        </xsl:choose>
        <xsl:text>, legs: [</xsl:text>
        <xsl:for-each select="step">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:text>{ </xsl:text>
          <xsl:for-each select="x | y">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:value-of select="concat(local-name(), ': ')" />
            <xsl:choose>
              <!-- worked out as the leg sets off -->
              <xsl:when test=".//self or .//value[contains(., '.') and string(number(.)) = 'NaN']">0</xsl:when>
              <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
          <xsl:text> }</xsl:text>
        </xsl:for-each>
        <xsl:text>] },</xsl:text>
        <xsl:if test="$live">
          <xsl:text> // some legs worked out as they set off (</xsl:text>
          <xsl:call-template name="leg-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:if>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="$swarms">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', @name, ': each its row, its place in the ', @name, ' (home), its numbers,&#10;// and the path it flies, if any.&#10;let ', $named, ' = [];&#10;')" />
      <xsl:if test="../../timers/timer[after][follow]">
        <xsl:text>let </xsl:text>
        <xsl:call-template name="sending-name" />
        <xsl:value-of select="concat(' = 0; // until the ', @name, ' is sent in&#10;')" />
      </xsl:if>
    </xsl:for-each>
    <xsl:call-template name="swarm-functions" />
    <xsl:variable name="starts"><xsl:call-template name="swarm-starts" /></xsl:variable>
    <xsl:value-of select="translate($starts, '&#9;', '')" />
  </xsl:template>

  <!-- in newGame(): each swarm in its places -->
  <xsl:template name="swarm-starts">
    <xsl:for-each select="$swarms">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;start', translate(substring($named, 1, 1), $lower, $upper), substring($named, 2), '();&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- what a swarm's rows say, written as one of them, a line each: hornet.pays = hornet.diving; -->
  <xsl:template name="swarm-do">
    <xsl:param name="commands" />
    <xsl:param name="row" />
    <xsl:param name="one" />
    <xsl:for-each select="$commands">
      <line>
        <xsl:choose>
          <xsl:when test="self::set[@who = 'self']">
            <xsl:value-of select="concat($one, '.')" />
            <xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template>
            <xsl:text> = </xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$row" /></xsl:call-template>
            <xsl:text>;</xsl:text>
          </xsl:when>
          <xsl:when test="self::inc">
            <xsl:call-template name="variable-target"><xsl:with-param name="path" select="@variable" /><xsl:with-param name="self" select="/.." /></xsl:call-template>
            <xsl:text> += </xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$row" /></xsl:call-template>
            <xsl:text>;</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$row" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates>
          </xsl:otherwise>
        </xsl:choose>
      </line>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="swarm-functions">
    <xsl:for-each select="$swarms">
      <xsl:variable name="swarm" select="." />
      <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="Named" select="concat(translate(substring($named, 1, 1), $lower, $upper), substring($named, 2))" />
      <!-- start: each row in its columns -->
      <xsl:value-of select="concat('&#10;// The ', @name, ' in its places, each row in its columns.&#10;function start', $Named, '() {&#10;&#9;', $named, ' = [];&#10;')" />
      <xsl:for-each select="group">
        <xsl:variable name="row" select="." />
        <xsl:variable name="size"><xsl:call-template name="size" /></xsl:variable>
        <xsl:variable name="rows" select="normalize-space(rows)" />
        <xsl:variable name="tabs"><xsl:if test="$rows != '' and $rows != '1'">&#9;</xsl:if></xsl:variable>
        <xsl:if test="$tabs != ''">
          <xsl:value-of select="concat('&#9;for (let line = 0; line &lt; ', $rows, '; ++line) {&#10;')" />
        </xsl:if>
        <xsl:value-of select="concat('&#9;', $tabs, 'for (let column = 0; column &lt; ', normalize-space(columns), '; ++column) {&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', $tabs, 'const size = ', $size, ';&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', $tabs, 'const position = { x: ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="$row" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
        <xsl:text> + column * (size.x</xsl:text>
        <xsl:if test="padding/x"><xsl:text> + </xsl:text><xsl:call-template name="value"><xsl:with-param name="node" select="padding/x" /><xsl:with-param name="self" select="$row" /><xsl:with-param name="wrap" select="2" /></xsl:call-template></xsl:if>
        <xsl:text>), y: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="$row" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
        <xsl:if test="$tabs != ''">
          <xsl:text> + line * (size.y</xsl:text>
          <xsl:if test="padding/y"><xsl:text> + </xsl:text><xsl:call-template name="value"><xsl:with-param name="node" select="padding/y" /><xsl:with-param name="self" select="$row" /><xsl:with-param name="wrap" select="2" /></xsl:call-template></xsl:if>
          <xsl:text>)</xsl:text>
        </xsl:if>
        <xsl:text> };&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;', $tabs, $named, '.push({&#10;')" />
        <xsl:variable name="in" select="concat('&#9;&#9;&#9;', $tabs)" />
        <xsl:value-of select="concat($in, 'row: &quot;', @name, '&quot;,&#10;')" />
        <xsl:value-of select="concat($in, 'position,&#10;', $in, 'velocity: { x: 0, y: 0 },&#10;', $in, 'size,&#10;')" />
        <xsl:value-of select="concat($in, 'home: { ...position }, // its place in the ', $swarm/@name, '&#10;')" />
        <xsl:for-each select="variables/variable">
          <xsl:value-of select="$in" />
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$row" /></xsl:call-template>
          <xsl:text>,&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="$swarm/timers/timer">
          <xsl:value-of select="$in" />
          <xsl:call-template name="swarm-timer-name" />
          <xsl:text>: </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$row" /></xsl:call-template>
          <xsl:text>,&#10;</xsl:text>
        </xsl:for-each>
        <xsl:value-of select="concat($in, 'path: null, // the name of the path it flies, if any&#10;')" />
        <xsl:value-of select="concat($in, 'leg: 0, // the leg of it it is on, home after the last&#10;')" />
        <xsl:value-of select="concat($in, 'legStarted: false, // whether that leg has set off&#10;')" />
        <xsl:value-of select="concat($in, 'legLeft: { x: 0, y: 0 }, // how far it has still to go on that leg&#10;')" />
        <xsl:value-of select="concat($in, 'wait: 0, // how long until it sets off&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', $tabs, '});&#10;&#9;', $tabs, '}&#10;')" />
        <xsl:if test="$tabs != ''"><xsl:text>&#9;}&#10;</xsl:text></xsl:if>
      </xsl:for-each>
      <xsl:for-each select="../../timers/timer[after][follow]">
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="sending-name"><xsl:with-param name="swarm" select="$swarm" /></xsl:call-template>
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="after" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
      <!-- send: the scene's follows -->
      <xsl:for-each select="../../timers/timer[after][follow]">
        <xsl:value-of select="concat('&#10;// The ', $swarm/@name, ' sent in, row by row, each waiting its turn where its path starts.&#10;function send', $Named, '() {&#10;')" />
        <xsl:call-template name="swarm-follows"><xsl:with-param name="follows" select="follow" /><xsl:with-param name="swarm" select="$swarm" /><xsl:with-param name="indent" select="'&#9;'" /></xsl:call-template>
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
      <!-- follow -->
      <xsl:value-of select="concat('&#10;// Sets off along the path after waiting so long, unless it flies one&#10;// already: put where the path starts, if it says.&#10;function follow(', $one, ', path, wait = 0) {&#10;')" />
      <xsl:value-of select="concat('&#9;if (', $one, '.path) { return; }&#10;')" />
      <xsl:value-of select="concat('&#9;', $one, '.path = path;&#10;')" />
      <xsl:value-of select="concat('&#9;', $one, '.leg = 0;&#10;')" />
      <xsl:value-of select="concat('&#9;', $one, '.legStarted = false;&#10;')" />
      <xsl:value-of select="concat('&#9;', $one, '.wait = wait;&#10;')" />
      <xsl:value-of select="concat('&#9;', $one, '.velocity = { x: 0, y: 0 };&#10;')" />
      <xsl:value-of select="concat('&#9;const start = paths[path].start;&#10;&#9;if (start) { ', $one, '.position = { ...start }; }&#10;}&#10;')" />
      <!-- fly -->
      <xsl:value-of select="concat('&#10;// Along its path at the path', $quote, 's speed: a corner reached on the way is&#10;// passed, the rest of the step along the next leg; home is its place,&#10;// where the path ends.&#10;function fly(', $one, ', elapsed) {&#10;')" />
      <xsl:value-of select="concat('&#9;if (', $one, '.wait &gt; 0) {&#10;&#9;&#9;', $one, '.wait -= elapsed;&#10;&#9;&#9;', $one, '.velocity = { x: 0, y: 0 };&#10;&#9;&#9;return;&#10;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;let budget = paths[', $one, '.path].speed * elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;while (', $one, '.path) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const legs = paths[', $one, '.path].legs;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const home = ', $one, '.leg === legs.length;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (!home &amp;&amp; !', $one, '.legStarted) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.legStarted = true;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.legLeft = { ...legs[', $one, '.leg] };&#10;')" />
      <xsl:for-each select="$leg-paths">
        <xsl:text>&#9;&#9;&#9;</xsl:text>
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:value-of select="concat('if (', $one, '.path === &quot;', @name, '&quot;) { ')" />
        <xsl:call-template name="leg-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $one, '); }&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;const toGo = home ? { x: ', $one, '.home.x - ', $one, '.position.x, y: ', $one, '.home.y - ', $one, '.position.y } : ', $one, '.legLeft;&#10;')" />
      <xsl:text>		const distance = Math.hypot(toGo.x, toGo.y);
		if (distance &lt;= budget) {
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.position = { x: ', $one, '.position.x + toGo.x, y: ', $one, '.position.y + toGo.y };&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.velocity = { x: 0, y: 0 };&#10;&#9;&#9;&#9;budget -= distance;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (home) { ', $one, '.path = null; } // at rest in its place&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;++', $one, '.leg;&#10;&#9;&#9;&#9;', $one, '.legStarted = false;&#10;&#9;&#9;&#9;continue;&#10;&#9;&#9;}&#10;')" />
      <xsl:text>		const stride = { x: toGo.x * budget / distance, y: toGo.y * budget / distance };
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;', $one, '.velocity = { x: stride.x / elapsed, y: stride.y / elapsed };&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (!home) { ', $one, '.legLeft = { x: ', $one, '.legLeft.x - stride.x, y: ', $one, '.legLeft.y - stride.y }; }&#10;&#9;&#9;return;&#10;&#9;}&#10;}&#10;')" />
      <!-- each path's legs that do something or aim as they set off -->
      <xsl:for-each select="$leg-paths">
        <xsl:value-of select="concat('&#10;// The ', @name, $quote, 's legs as they set off: what each does, and where it aims.&#10;function ')" />
        <xsl:call-template name="leg-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $one, ') {&#10;&#9;switch (', $one, '.leg) {&#10;')" />
        <xsl:for-each select="step">
          <xsl:variable name="aims" select="*[self::x or self::y][.//self or .//value[contains(., '.') and string(number(.)) = 'NaN']]" />
          <xsl:if test="$aims or *[not(self::x or self::y)]">
            <xsl:value-of select="concat('&#9;case ', position() - 1, ':&#10;')" />
            <xsl:for-each select="$aims">
              <xsl:value-of select="concat('&#9;&#9;', $one, '.legLeft.', local-name(), ' = ')" />
              <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$swarm/group[1]" /></xsl:call-template>
              <xsl:text>;&#10;</xsl:text>
            </xsl:for-each>
            <xsl:variable name="done"><xsl:call-template name="swarm-do"><xsl:with-param name="commands" select="*[not(self::x or self::y)]" /><xsl:with-param name="row" select="$swarm/group[1]" /><xsl:with-param name="one" select="$one" /></xsl:call-template></xsl:variable>
            <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($done)/line" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
            <xsl:text>&#9;&#9;break;&#10;</xsl:text>
          </xsl:if>
        </xsl:for-each>
        <xsl:text>	}
}
</xsl:text>
      </xsl:for-each>
      <!-- actions: a row's own, or the swarm's -->
      <xsl:for-each select="actions/action">
        <xsl:variable name="action" select="." />
        <xsl:text>&#10;function </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $one, ') {&#10;')" />
        <xsl:for-each select="$swarm/group[actions/action/@name = $action/@name]">
          <xsl:text>&#9;if (</xsl:text>
          <xsl:call-template name="row-test"><xsl:with-param name="rows" select="." /><xsl:with-param name="one" select="$one" /></xsl:call-template>
          <xsl:text>) {&#10;</xsl:text>
          <xsl:call-template name="swarm-follows"><xsl:with-param name="follows" select="actions/action[@name = $action/@name]/follow" /><xsl:with-param name="swarm" select="$swarm" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
          <xsl:text>&#9;&#9;return;&#10;&#9;}&#10;</xsl:text>
        </xsl:for-each>
        <xsl:call-template name="swarm-follows"><xsl:with-param name="follows" select="follow" /><xsl:with-param name="swarm" select="$swarm" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;'" /></xsl:call-template>
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- Follows written out: one's own, a row's (or a holder's) in turn, or
       the nearest so many of a row to the one sending them. -->
  <xsl:template name="swarm-follows">
    <xsl:param name="follows" />
    <xsl:param name="swarm" />
    <xsl:param name="one" select="''" />
    <xsl:param name="indent" />
    <xsl:variable name="each"><xsl:call-template name="swarm-one"><xsl:with-param name="swarm" select="$swarm" /></xsl:call-template></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$swarm" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="$follows">
      <xsl:variable name="path" select="concat('&quot;', @path, '&quot;')" />
      <xsl:variable name="rows" select="$swarm/group[@name = current()/@object or within/@name = current()/@object]" />
      <xsl:choose>
        <xsl:when test="not(@object)">
          <xsl:value-of select="concat($indent, 'follow(', $one, ', ', $path, ');&#10;')" />
        </xsl:when>
        <xsl:when test="nearest">
          <xsl:variable name="many"><xsl:call-template name="value"><xsl:with-param name="node" select="nearest" /></xsl:call-template></xsl:variable>
          <xsl:value-of select="concat($indent, '// the ', $many, ' of the ', @object, ' nearest, that fly nothing yet&#10;')" />
          <xsl:value-of select="concat($indent, 'const near = ', $named, '.filter(other =&gt; other !== ', $one, ' &amp;&amp; !other.path &amp;&amp; (')" />
          <xsl:call-template name="row-test"><xsl:with-param name="rows" select="$rows" /><xsl:with-param name="one" select="'other'" /></xsl:call-template>
          <xsl:text>));&#10;</xsl:text>
          <xsl:value-of select="concat($indent, 'const away = other =&gt; (other.position.x + other.size.x / 2 - ', $one, '.position.x - ', $one, '.size.x / 2) ** 2 + (other.position.y + other.size.y / 2 - ', $one, '.position.y - ', $one, '.size.y / 2) ** 2;&#10;')" />
          <xsl:value-of select="concat($indent, 'near.sort((a, b) =&gt; away(a) - away(b));&#10;')" />
          <xsl:value-of select="concat($indent, 'for (const other of near.slice(0, ', $many, ')) { follow(other, ', $path, '); }&#10;')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="waits">
            <xsl:choose>
              <xsl:when test="stagger"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@object, ' wait')" /></xsl:call-template></xsl:when>
              <xsl:otherwise>0</xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:if test="stagger"><xsl:value-of select="concat($indent, 'let ', $waits, ' = 0;&#10;')" /></xsl:if>
          <xsl:value-of select="concat($indent, 'for (const ', $each, ' of ', $named, ') {&#10;')" />
          <xsl:value-of select="concat($indent, '&#9;if (', $each, '.path || !(')" />
          <xsl:call-template name="row-test"><xsl:with-param name="rows" select="$rows" /><xsl:with-param name="one" select="$each" /></xsl:call-template>
          <xsl:value-of select="concat(')) { continue; }&#10;', $indent, '&#9;follow(', $each, ', ', $path, ', ', $waits, ');&#10;')" />
          <xsl:if test="stagger">
            <xsl:value-of select="concat($indent, '&#9;', $waits, ' += ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="stagger" /></xsl:call-template>
            <xsl:text>;&#10;</xsl:text>
          </xsl:if>
          <xsl:value-of select="concat($indent, '}&#10;')" />
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- the timers: each one's own, and the scene's sending -->
  <xsl:template name="swarm-timer-lines">
    <xsl:for-each select="$swarms">
      <xsl:variable name="swarm" select="." />
      <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="Named" select="concat(translate(substring($named, 1, 1), $lower, $upper), substring($named, 2))" />
      <xsl:if test="timers/timer">
        <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $named, ') {&#10;')" />
        <xsl:for-each select="timers/timer">
          <xsl:variable name="timer"><xsl:call-template name="swarm-timer-name" /></xsl:variable>
          <xsl:value-of select="concat('&#9;&#9;', $one, '.', $timer, ' -= elapsed;&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;if (', $one, '.', $timer, ' &lt;= 0) {&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.', $timer, ' += ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$swarm" /></xsl:call-template>
          <xsl:text>;&#10;&#9;&#9;&#9;</xsl:text>
          <xsl:call-template name="camel"><xsl:with-param name="name" select="trigger/@action" /></xsl:call-template>
          <xsl:value-of select="concat('(', $one, ');&#10;&#9;&#9;}&#10;')" />
        </xsl:for-each>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="../../timers/timer[after][follow]">
        <xsl:variable name="sending"><xsl:call-template name="sending-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;if (', $sending, ' &gt; 0) {&#10;&#9;&#9;', $sending, ' -= elapsed;&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;if (', $sending, ' &lt;= 0) { send', $Named, '(); }&#10;&#9;}&#10;')" />
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- the moves: along their paths, then at the bottom back in at the top -->
  <xsl:template name="swarm-move-lines">
    <xsl:for-each select="$swarms">
      <xsl:variable name="swarm" select="." />
      <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $named, ') {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.path) { fly(', $one, ', elapsed); }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.position.x += ', $one, '.velocity.x * elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.position.y += ', $one, '.velocity.y * elapsed;&#10;')" />
      <xsl:for-each select="collisions/collision[@edge = 'bottom']">
        <xsl:value-of select="concat('&#9;&#9;if (', $one, '.velocity.y &gt; 0 &amp;&amp; ', $one, '.position.y &gt;= windowHeight) {&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.position.y -= windowHeight + ', $one, '.size.y;&#10;')" />
        <xsl:variable name="done"><xsl:call-template name="swarm-do"><xsl:with-param name="commands" select="*[not(self::wrap)]" /><xsl:with-param name="row" select="$swarm/group[1]" /><xsl:with-param name="one" select="$one" /></xsl:call-template></xsl:variable>
        <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($done)/line" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- what meets a swarm: what is fired, and things; the last first, so
       one gone leaves the rest where they were -->
  <xsl:template name="swarm-meetings">
    <xsl:for-each select="$swarms">
      <xsl:variable name="swarm" select="." />
      <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (let at = ', $named, '.length - 1; at &gt;= 0; --at) {&#10;&#9;&#9;const ', $one, ' = ', $named, '[at];&#10;')" />
      <xsl:for-each select="collisions/collision[not(@edge)]">
        <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
        <xsl:variable name="thing" select="$things[@name = current()/@object]" />
        <xsl:variable name="other-rule" select="($piece | $thing)/collisions/collision[@class = $swarm/@class]" />
        <xsl:variable name="lines">
          <xsl:choose>
            <xsl:when test="$piece">
              <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
              <xsl:if test="$other-rule/despawn">
                <line><xsl:value-of select="concat($list, '.splice(', $list, 'At, 1);')" /></line>
              </xsl:if>
            </xsl:when>
            <xsl:otherwise>
              <xsl:for-each select="$other-rule/*">
                <line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></line>
              </xsl:for-each>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="swarm-do"><xsl:with-param name="commands" select="*[not(self::die)]" /><xsl:with-param name="row" select="$swarm/group[1]" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
          <line><xsl:value-of select="concat($named, '.splice(at, 1);')" /></line>
          <line>continue;</line>
        </xsl:variable>
        <xsl:variable name="header">
          <xsl:choose>
            <xsl:when test="$piece">
              <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
              <xsl:value-of select="concat('&#9;&#9;const ', $list, 'At = ', $list, '.findIndex(each =&gt; touching(', $one, ', each));&#10;')" />
              <xsl:value-of select="concat('if (', $list, 'At !== -1)')" />
            </xsl:when>
            <xsl:otherwise>
              <xsl:variable name="other"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$thing" /></xsl:call-template></xsl:variable>
              <xsl:variable name="body">
                <xsl:choose>
                  <xsl:when test="$thing/collisions/hitbox"><xsl:for-each select="$thing"><xsl:call-template name="body"><xsl:with-param name="thing" select="$other" /></xsl:call-template></xsl:for-each></xsl:when>
                  <xsl:otherwise><xsl:value-of select="$other" /></xsl:otherwise>
                </xsl:choose>
              </xsl:variable>
              <xsl:value-of select="concat('if (', $other, '.inPlay &amp;&amp; touching(', $body, ', ', $one, '))')" />
            </xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <!-- a line before the test, where it has one -->
        <xsl:if test="contains($header, '&#10;')"><xsl:value-of select="substring-before($header, '&#10;')" /><xsl:text>&#10;</xsl:text></xsl:if>
        <xsl:variable name="test">
          <xsl:choose>
            <xsl:when test="contains($header, '&#10;')"><xsl:value-of select="substring-after($header, '&#10;')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="$header" /></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:variable name="block">
          <xsl:call-template name="block-lines">
            <xsl:with-param name="header" select="$test" />
            <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
          </xsl:call-template>
        </xsl:variable>
        <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($block)/line" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drawn: each its row's picture -->
  <xsl:template name="swarm-draw-lines">
    <xsl:variable name="swarm" select="." />
    <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="bitmaps" select="$pictures[@name = $swarm/group/sprite/bitmap/@from]" />
    <line>
      <xsl:value-of select="concat('for (const ', $one, ' of ', $named, ') { pixels(')" />
      <xsl:for-each select="$bitmaps">
        <xsl:variable name="bitmap" select="." />
        <xsl:if test="position() &lt; last()">
          <xsl:call-template name="row-test"><xsl:with-param name="rows" select="$swarm/group[sprite/bitmap/@from = $bitmap/@name]" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
          <xsl:text> ? </xsl:text>
        </xsl:if>
        <xsl:call-template name="picture-name" />
        <xsl:if test="position() &lt; last()"> : </xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat(', ', $one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y')" />
      <xsl:if test="$bitmaps/color">
        <xsl:text>, </xsl:text>
        <xsl:for-each select="$bitmaps">
          <xsl:variable name="bitmap" select="." />
          <xsl:if test="position() &lt; last()">
            <xsl:call-template name="row-test"><xsl:with-param name="rows" select="$swarm/group[sprite/bitmap/@from = $bitmap/@name]" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
            <xsl:text> ? </xsl:text>
          </xsl:if>
          <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="." /></xsl:call-template>
          <xsl:if test="position() &lt; last()"> : </xsl:if>
        </xsl:for-each>
      </xsl:if>
      <xsl:text>); }</xsl:text>
    </line>
  </xsl:template>
</xsl:stylesheet>
