<?xml version="1.0" encoding="UTF-8"?>
<!-- cells.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 28, 2026 -->

<!-- A map of cells (Snake's field), as windows-cpp-shape's cells.xsl writes it,
     in JavaScript: its rows of letters kept as they are drawn, each kind of
     piece an array of spots ({ column, row }) read from them, and a piece
     that goes on by itself an object of its own stepping a cell every so
     often or a cell a press. A step into a taken cell is a touch: both
     sides' rules run, and it is refused unless they took what was there
     away or shoved it on. A chain's links follow its head. A list whose
     pieces have looks or numbers is a list of objects ({ spot, look, home });
     a map whose rows each scene gives reads them from the scenes' table; a
     move kept for undo is a copy of what moves change. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- Each map's size, place and rows. -->
  <xsl:template name="map-constants">
    <xsl:for-each select="$cell-maps">
      <xsl:variable name="map"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="(group | object)[@char]">
          <xsl:value-of select="concat('&#10;// The ', @name, ', a cell a letter: ')" />
          <xsl:for-each select="group[@char] | object | group[count(. | $chain-lists) = count($chain-lists)]/group">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:value-of select="concat(@char, ' ', @name)" />
          </xsl:for-each>
          <xsl:text>.&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('&#10;// The ', @name, ', empty as it starts: its ')" />
          <xsl:for-each select="group">
            <xsl:if test="position() &gt; 1"> and </xsl:if>
            <xsl:value-of select="@name" />
          </xsl:for-each>
          <xsl:text> come as the game goes.&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="row">
        <xsl:value-of select="concat('const ', $map, 'Columns = ', string-length(row[1]), ';&#10;')" />
        <xsl:value-of select="concat('const ', $map, 'Rows = ', count(row), ';&#10;')" />
      </xsl:if>
      <xsl:if test="columns and rows">
        <xsl:value-of select="concat('const ', $map, 'Columns = ', normalize-space(columns), ';&#10;')" />
        <xsl:value-of select="concat('const ', $map, 'Rows = ', normalize-space(rows), ';&#10;')" />
      </xsl:if>
      <xsl:value-of select="concat('const ', $map, 'Tile = { x: ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/width" /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/height" /></xsl:call-template>
      <xsl:text> }; // a cell's size&#10;</xsl:text>
      <xsl:value-of select="concat('const ', $map, 'Position = { x: ')" />
      <xsl:call-template name="axis-value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="axis-value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
      <xsl:text> }; // its top left&#10;</xsl:text>
      <xsl:if test="row">
        <xsl:value-of select="concat('const ', $map, 'Map = [&#10;')" />
        <xsl:for-each select="row">
          <xsl:value-of select="concat('&#9;&quot;', ., '&quot;,&#10;')" />
        </xsl:for-each>
        <xsl:text>];&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- The helpers a map's rules use. -->
  <xsl:template name="map-helpers">
    <part>// Whether two spots are the same cell, and whether a list holds that cell.
function same(a, b) { return a.column === b.column &amp;&amp; a.row === b.row; }
function contains(spots, spot) { return spots.some((one) => same(one, spot)); }
</part>
    <xsl:if test="$touching">
      <part>// Whether two cells meet, across, down or on a slant.
function touching(a, b) { return !same(a, b) &amp;&amp; Math.abs(a.column - b.column) &lt;= 1 &amp;&amp; Math.abs(a.row - b.row) &lt;= 1; }
</part>
    </xsl:if>
  </xsl:template>

  <!-- One of a list of pieces with looks or numbers, as it starts on a
       spot: { spot, look: "crate", home: 0 } -->
  <xsl:template name="map-list-start">
    <xsl:variable name="list" select="." />
    <xsl:text>{ spot</xsl:text>
    <xsl:if test="count(sprite) &gt; 1">
      <xsl:text>, look: </xsl:text>
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="." /><xsl:with-param name="look" select="sprite[1]/@name" /></xsl:call-template>
    </xsl:if>
    <xsl:for-each select="variables/variable">
      <xsl:text>, </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$list" /></xsl:call-template>
    </xsl:for-each>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <!-- What a list's piece is called in a loop or a function: crate. -->
  <xsl:template name="map-one-name">
    <xsl:param name="list" select="." />
    <xsl:choose>
      <xsl:when test="count($list | $chain-lists) = count($chain-lists)"><xsl:call-template name="chain-one"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$list" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="shove-name">
    <xsl:param name="list" select="." />
    <xsl:text>shove</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>
  <xsl:template name="slide-name">
    <xsl:param name="list" select="." />
    <xsl:text>slide</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$list/@name" /></xsl:call-template>
  </xsl:template>

  <!-- What a move changes, kept so it can be taken back: the played
       screen's numbers and the pieces that move. -->
  <xsl:variable name="undoes" select="$played/inputs//input[undo]" />
  <xsl:variable name="moment-parts" select="$records[count(.. | $played/objects) = 1] | $steppers | $shoved" />

  <!-- First in a press: const before = structuredClone({ status, crates, worker }); -->
  <xsl:template name="moment-before">
    <xsl:text>const before = structuredClone({ </xsl:text>
    <xsl:for-each select="$moment-parts">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="object-name" />
    </xsl:for-each>
    <xsl:text> });</xsl:text>
  </xsl:template>
  <!-- Last in a press: kept when a piece moved. -->
  <xsl:template name="moment-kept">
    <xsl:variable name="now">
      <xsl:for-each select="$moment-parts[ancestor::map]">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="object-name" />
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="then">
      <xsl:for-each select="$moment-parts[ancestor::map]">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:text>before.</xsl:text>
        <xsl:call-template name="object-name" />
      </xsl:for-each>
    </xsl:variable>
    <xsl:value-of select="concat('if (JSON.stringify([', $now, ']) !== JSON.stringify([', $then, '])) { history.push(before); }')" />
  </xsl:template>

  <!-- undo(): the last move taken back. -->
  <xsl:template name="undo-function">
    <xsl:text>&#10;// The last move taken back: everything as it was before it.&#10;function undo() {&#10;&#9;if (history.length === 0) { return; }&#10;&#9;({ </xsl:text>
    <xsl:for-each select="$moment-parts">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="object-name" />
    </xsl:for-each>
    <xsl:text> } = history.pop());&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- The lists and pieces of each map, as they are before it starts. -->
  <xsl:template name="map-lets">
    <xsl:for-each select="$cell-maps/group | $cell-maps/object">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:choose>
        <xsl:when test="self::group"> = [];&#10;</xsl:when>
        <xsl:when test="count(. | $goers) = count($goers)"><xsl:text> = </xsl:text><xsl:call-template name="goer-start" /><xsl:text>;&#10;</xsl:text></xsl:when>
        <xsl:otherwise> = { column: 0, row: 0 };&#10;</xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$cell-maps">
      <xsl:call-template name="map-start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- A piece that goes, before it is placed: its cell, the way it goes on
       by itself (a cell up, down, left or right), every so many seconds. -->
  <xsl:template name="goer-start">
    <xsl:text>{ spot: { column: 0, row: 0 }, way: { column: 0, row: 0 }, going: false, every: 0, wait: 0</xsl:text>
    <xsl:if test="collisions/collision/grow">, growing: 0</xsl:if>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <xsl:template name="go-name">
    <xsl:param name="goer" select="." />
    <xsl:text>go</xsl:text>
    <xsl:if test="count($goers) &gt; 1"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$goer/@name" /></xsl:call-template></xsl:if>
  </xsl:template>
  <xsl:template name="step-name">
    <xsl:param name="piece" select="." />
    <xsl:text>step</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$piece/@name" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="chain-test-name">
    <xsl:param name="goer" select="." />
    <xsl:text>in</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$goer/chain/@object" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="map-start-name">
    <xsl:text>start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
  </xsl:template>

  <!-- The functions. -->
  <xsl:template name="map-functions">
    <xsl:for-each select="$cell-maps">
      <xsl:call-template name="map-start-function" />
    </xsl:for-each>
    <xsl:for-each select="$chain-lists">
      <xsl:call-template name="chain-functions" />
    </xsl:for-each>
    <xsl:for-each select="$goers">
      <xsl:call-template name="go-function" />
      <xsl:call-template name="step-function" />
      <xsl:if test="chain"><xsl:call-template name="chain-test-function" /></xsl:if>
    </xsl:for-each>
    <xsl:for-each select="$hoppers">
      <xsl:call-template name="step-function" />
    </xsl:for-each>
    <xsl:for-each select="$shoved">
      <xsl:call-template name="shove-function" />
    </xsl:for-each>
    <xsl:for-each select="$slid">
      <xsl:call-template name="slide-function" />
    </xsl:for-each>
    <xsl:for-each select="$map-lists/actions/action">
      <xsl:call-template name="map-action-function" />
    </xsl:for-each>
    <xsl:if test="$undoes"><xsl:call-template name="undo-function" /></xsl:if>
    <xsl:if test="$free-spawns">
      <xsl:call-template name="free-spot-function" />
    </xsl:if>
  </xsl:template>

  <!-- startField(): every piece where its letter is. -->
  <xsl:template name="map-start-function">
    <xsl:variable name="map"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="drawn" select="row or count(. | $scene-maps) = count($scene-maps)" />
    <xsl:choose>
      <xsl:when test="$drawn"><xsl:value-of select="concat('&#10;// The ', @name, ' as its map draws it, a cell a letter.&#10;function ')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#10;// The ', @name, ' empty, as it starts.&#10;function ')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="map-start-name" />
    <xsl:text>() {&#10;</xsl:text>
    <xsl:for-each select="(group | object)[count(. | $chain-lists) != count($chain-lists)]">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:choose>
        <xsl:when test="self::group"> = [];&#10;</xsl:when>
        <xsl:when test="count(. | $goers) = count($goers)"><xsl:text> = </xsl:text><xsl:call-template name="goer-start" /><xsl:text>;&#10;</xsl:text></xsl:when>
        <xsl:otherwise> = { column: 0, row: 0 };&#10;</xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="$drawn">
    <!-- its rows: its own, or the scene's -->
    <xsl:variable name="rows">
      <xsl:choose>
        <xsl:when test="row"><xsl:value-of select="concat($map, 'Map')" /></xsl:when>
        <xsl:otherwise>rows</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="not(row)">
      <xsl:value-of select="concat('&#9;const rows = ', $scene-one, '().', $map, ';&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat('&#9;for (let row = 0; row &lt; ', $rows, '.length; ++row) {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (let column = 0; column &lt; ', $rows, '[row].length; ++column) {&#10;')" />
    <xsl:text>&#9;&#9;&#9;const spot = { column, row };&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;switch (', $rows, '[row][column]) {&#10;')" />
    <xsl:for-each select="(group | object)[count(. | $chain-lists) != count($chain-lists)]">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;&#9;case &quot;', @char, '&quot;: ')" />
      <xsl:choose>
        <xsl:when test="count(. | $record-lists) = count($record-lists)">
          <xsl:value-of select="concat($named, '.push(')" />
          <xsl:call-template name="map-list-start" />
          <xsl:text>); break;&#10;</xsl:text>
        </xsl:when>
        <xsl:when test="self::group"><xsl:value-of select="concat($named, '.push(spot); break;&#10;')" /></xsl:when>
        <xsl:when test="count(. | $goers) = count($goers)"><xsl:value-of select="concat($named, '.spot = spot; break;&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($named, ' = spot; break;&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="object[chain]">
      <xsl:variable name="head"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="links"><xsl:call-template name="object-name"><xsl:with-param name="object" select="../group[@name = current()/chain/@object]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// the ', $links, ' in order from the ', $head, ', each link the one beside the last&#10;')" />
      <xsl:text>&#9;const links = [];&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;for (let last = ', $head, '.spot; ;) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const next = ', $links, '.findIndex((link) =&gt; Math.abs(link.column - last.column) + Math.abs(link.row - last.row) === 1);&#10;')" />
      <xsl:text>&#9;&#9;if (next &lt; 0) { break; }&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;last = ', $links, '[next];&#10;&#9;&#9;links.push(last);&#10;&#9;&#9;', $links, '.splice(next, 1);&#10;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;', $links, ' = links;&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="group[count(. | $chain-lists) = count($chain-lists)]">
      <xsl:text>&#9;start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="object-name" /></xsl:with-param></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- go(): off on its way, `speed` cells a second. -->
  <xsl:template name="go-function">
    <xsl:variable name="goer"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// The ', $goer, ' off on its way, speed cells a second')" />
    <xsl:if test="chain">, never straight back into its <xsl:value-of select="chain/@object" /></xsl:if>
    <xsl:text>.&#10;function </xsl:text>
    <xsl:call-template name="go-name" />
    <xsl:text>(way, speed) {&#10;</xsl:text>
    <xsl:if test="chain">
      <xsl:variable name="links"><xsl:call-template name="object-name"><xsl:with-param name="object" select="../group[@name = current()/chain/@object]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;if (', $links, '.length &gt; 0 &amp;&amp; same(', $links, '[0], { column: ', $goer, '.spot.column + way.column, row: ', $goer, '.spot.row + way.row })) { return; }&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat('&#9;', $goer, '.every = 1 / speed;&#10;')" />
    <xsl:value-of select="concat('&#9;if (!', $goer, '.going || ', $goer, '.wait &gt; ', $goer, '.every) { ', $goer, '.wait = ', $goer, '.every; }&#10;')" />
    <xsl:value-of select="concat('&#9;', $goer, '.going = true;&#10;&#9;', $goer, '.way = way;&#10;}&#10;')" />
  </xsl:template>

  <!-- stepHead(): a cell on its way, a touch for each kind of piece it
       steps into; refused unless the touch took the piece away. A piece
       that hops, stepWorker(way): a cell that way, true when it went, the
       piece it steps into shoved on by its rule if it can be. -->
  <xsl:template name="step-function">
    <xsl:variable name="goer-node" select="." />
    <xsl:variable name="goer"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="hops" select="count(. | $hoppers) = count($hoppers)" />
    <xsl:variable name="map" select=".." />
    <xsl:variable name="map-name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$map" /></xsl:call-template></xsl:variable>
    <xsl:variable name="chained" select="$map/group[@name = current()/chain/@object]" />
    <xsl:variable name="refused">
      <xsl:choose>
        <xsl:when test="$hops">return false;</xsl:when>
        <xsl:otherwise>return;</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$hops">
        <xsl:value-of select="concat('&#10;// The ', $goer, ' a cell that way, and whether it went. A step into another piece is a&#10;// touch, and is refused unless the touch moves that piece out of the way.&#10;function ')" />
        <xsl:call-template name="step-name" />
        <xsl:text>(way) {&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;const next = { column: ', $goer, '.column + way.column, row: ', $goer, '.row + way.row };&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#10;// The ', $goer, ' a cell on its way. A step into another piece is a touch, and is&#10;// refused unless the touch takes that piece away.&#10;function ')" />
        <xsl:call-template name="step-name" />
        <xsl:text>() {&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;const next = { column: ', $goer, '.spot.column + ', $goer, '.way.column, row: ', $goer, '.spot.row + ', $goer, '.way.row };&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="walled"><xsl:call-template name="map-walled"><xsl:with-param name="map" select="$map" /></xsl:call-template></xsl:variable>
    <xsl:if test="$walled != 'yes'">
      <xsl:value-of select="concat('&#9;if (next.column &lt; 0 || next.row &lt; 0 || next.column &gt;= ', $map-name, 'Columns || next.row &gt;= ', $map-name, 'Rows) { ', $refused, ' }&#10;')" />
    </xsl:if>
    <!-- the lists and pieces nobody's rules name: a plain refusal -->
    <xsl:variable name="quiet" select="($map/group | $map/object[count(. | $goer-node) != 1])
        [not(@class = $goer-node/collisions/collision/@class) and not(collisions/collision/@class = $goer-node/@class)]" />
    <xsl:if test="$quiet">
      <xsl:text>&#9;if (</xsl:text>
      <xsl:for-each select="$quiet">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:call-template name="spot-test"><xsl:with-param name="goer" select="$goer-node" /></xsl:call-template>
      </xsl:for-each>
      <xsl:value-of select="concat(') { ', $refused, ' }&#10;')" />
    </xsl:if>
    <xsl:for-each select="($map/group | $map/object[count(. | $goer-node) != 1])[count(. | $quiet) != count($quiet)]">
      <xsl:variable name="met" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
      <xsl:variable name="record" select="count(. | $record-lists) = count($record-lists)" />
      <xsl:variable name="taken" select="boolean(collisions/collision[@class = $goer-node/@class]/despawn[not(@* or node())])" />
      <xsl:variable name="mine" select="$goer-node/collisions/collision[@class = current()/@class]" />
      <xsl:variable name="shoves" select="boolean($mine/shove)" />
      <xsl:variable name="who">
        <xsl:if test="$record"><xsl:value-of select="$one" /></xsl:if>
      </xsl:variable>
      <xsl:variable name="body">
        <xsl:for-each select="$mine[shove]">
          <!-- a shove that cannot go ends its rule there -->
          <xsl:variable name="rest">
            <xsl:for-each select="shove/following-sibling::*">
              <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$goer-node" /></xsl:apply-templates></line>
            </xsl:for-each>
          </xsl:variable>
          <xsl:variable name="header">
            <xsl:text>if (</xsl:text>
            <xsl:call-template name="shove-name"><xsl:with-param name="list" select="$met" /></xsl:call-template>
            <xsl:value-of select="concat('(', $who, ', way))')" />
          </xsl:variable>
          <xsl:call-template name="block-lines">
            <xsl:with-param name="header" select="$header" />
            <xsl:with-param name="lines" select="exsl:node-set($rest)/line" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:for-each select="$mine[not(shove)]/*">
          <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$goer-node" /></xsl:apply-templates></line>
        </xsl:for-each>
        <xsl:for-each select="collisions/collision[@class = $goer-node/@class]/*">
          <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$met" /><xsl:with-param name="who" select="$who" /></xsl:apply-templates></line>
        </xsl:for-each>
        <xsl:choose>
          <xsl:when test="$taken" />
          <xsl:when test="$shoves and $record"><line><xsl:value-of select="concat('if (same(', $one, '.spot, next)) { ', $refused, ' }')" /></line></xsl:when>
          <xsl:when test="$shoves">
            <line>
              <xsl:text>if (</xsl:text>
              <xsl:call-template name="spot-test"><xsl:with-param name="goer" select="$goer-node" /></xsl:call-template>
              <xsl:value-of select="concat(') { ', $refused, ' }')" />
            </line>
          </xsl:when>
          <xsl:otherwise><line><xsl:value-of select="$refused" /></line></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:if test="$record">
        <xsl:value-of select="concat('&#9;const ', $one, ' = ', $named, '.find((one) =&gt; same(one.spot, next));&#10;')" />
      </xsl:if>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header">
          <xsl:choose>
            <xsl:when test="$record"><xsl:value-of select="concat('if (', $one, ')')" /></xsl:when>
            <xsl:otherwise>
              <xsl:text>if (</xsl:text>
              <xsl:call-template name="spot-test"><xsl:with-param name="goer" select="$goer-node" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:with-param>
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:choose>
      <xsl:when test="$chained">
        <xsl:variable name="links"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chained" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#10;&#9;// the ', $links, ' after it, each link into the cell of the one ahead&#10;')" />
        <xsl:value-of select="concat('&#9;', $links, '.unshift(', $goer, '.spot);&#10;')" />
        <xsl:choose>
          <xsl:when test="collisions/collision/grow">
            <xsl:value-of select="concat('&#9;if (', $goer, '.growing &gt; 0) { ', $goer, '.growing -= 1; }&#10;&#9;else { ', $links, '.pop(); }&#10;')" />
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('&#9;', $links, '.pop();&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise><xsl:text>&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$hops"><xsl:value-of select="concat('&#9;', $goer, ' = next;&#10;&#9;return true;&#10;}&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;', $goer, '.spot = next;&#10;}&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Whether every row of a map, its own or each scene's, is closed by
       pieces at its ends, and the first and last rows by pieces all along:
       nothing steps off it. -->
  <xsl:template name="map-walled">
    <xsl:param name="map" />
    <xsl:variable name="all">
      <xsl:for-each select="$map/group | $map/object"><xsl:value-of select="@char" /></xsl:for-each>
    </xsl:variable>
    <xsl:variable name="sets">
      <xsl:choose>
        <xsl:when test="$map/row"><set><xsl:copy-of select="$map/row" /></set></xsl:when>
        <xsl:otherwise>
          <xsl:for-each select="$scenes/objects/map[@name = $map/@name]"><set><xsl:copy-of select="row" /></set></xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="open">
      <xsl:for-each select="exsl:node-set($sets)/set">
        <xsl:if test="translate(row[1], $all, '') != '' or translate(row[last()], $all, '') != ''">x</xsl:if>
        <xsl:for-each select="row">
          <xsl:if test="translate(substring(., 1, 1), $all, '') != '' or translate(substring(., string-length(.)), $all, '') != ''">x</xsl:if>
        </xsl:for-each>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="$open = ''">yes</xsl:if>
  </xsl:template>

  <!-- shoveCrate(): one of a list a cell on, when nothing of its map is
       in that cell. -->
  <xsl:template name="shove-function">
    <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
    <xsl:variable name="spot">
      <xsl:choose>
        <xsl:when test="count(. | $record-lists) = count($record-lists)"><xsl:value-of select="concat($one, '.spot')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:value-of select="concat('&#10;// A ', $one, ' shoved a cell that way, when nothing is in that cell.&#10;function ')" />
    <xsl:call-template name="shove-name" />
    <xsl:value-of select="concat('(', $one, ', way) {&#10;&#9;const next = { column: ', $spot, '.column + way.column, row: ', $spot, '.row + way.row };&#10;&#9;if (')" />
    <xsl:for-each select="../group | ../object">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:call-template name="spot-test" />
    </xsl:for-each>
    <xsl:value-of select="concat(') { return false; }&#10;&#9;', $spot, ' = next;&#10;&#9;return true;&#10;}&#10;')" />
  </xsl:template>

  <!-- slideTiles(way): every one of a list as far as it goes that way, the
       nearest that way first so the rest come up behind it; one meeting
       its own kind runs the list's rule, whose <merge> takes the one met
       away and leaves the mover the sum, each once a slide. Whether any
       moved. -->
  <xsl:template name="slide-function">
    <xsl:variable name="list" select="." />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
    <xsl:variable name="map-name"><xsl:call-template name="object-name"><xsl:with-param name="object" select=".." /></xsl:call-template></xsl:variable>
    <xsl:variable name="rule" select="collisions/collision[@class = current()/@class]" />
    <xsl:variable name="number"><xsl:call-template name="camel"><xsl:with-param name="name" select="$rule/merge/@variable" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;// Every one of the ', @name, ' as far as it goes that way, the nearest that way first so the&#10;// rest come up behind it. One meeting its like takes it in, once a slide. Whether any moved.&#10;function ')" />
    <xsl:call-template name="slide-name" />
    <xsl:text>(way) {&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;', $named, '.sort((a, b) =&gt; (b.spot.column - a.spot.column) * way.column + (b.spot.row - a.spot.row) * way.row);&#10;')" />
    <xsl:text>&#9;const made = []; // where one took another in this slide&#10;</xsl:text>
    <xsl:text>&#9;let moved = false;&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $named, ') {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (', $one, '.', $number, ' === 0) { continue; } // taken in already&#10;')" />
    <xsl:text>&#9;&#9;for (;;) {&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;const next = { column: ', $one, '.spot.column + way.column, row: ', $one, '.spot.row + way.row };&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;if (next.column &lt; 0 || next.row &lt; 0 || next.column &gt;= ', $map-name, 'Columns || next.row &gt;= ', $map-name, 'Rows) { break; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const met = ', $named, '.find((other) =&gt; same(other.spot, next) &amp;&amp; other.', $number, ' !== 0);&#10;')" />
    <xsl:text>&#9;&#9;&#9;if (met) {&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (met.', $number, ' !== ', $one, '.', $number, ' || contains(made, next) || contains(made, ', $one, '.spot)) { break; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.', $number, ' += met.', $number, ';&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;met.', $number, ' = 0; // taken away below&#10;')" />
    <xsl:text>&#9;&#9;&#9;&#9;made.push(next);&#10;</xsl:text>
    <xsl:for-each select="$rule/merge/following-sibling::*">
      <xsl:text>&#9;&#9;&#9;&#9;</xsl:text>
      <xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$list" /></xsl:apply-templates>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.spot = next;&#10;&#9;&#9;&#9;moved = true;&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
    <xsl:value-of select="concat('&#9;', $named, ' = ', $named, '.filter((', $one, ') =&gt; ', $one, '.', $number, ' !== 0);&#10;')" />
    <xsl:text>&#9;return moved;&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- look(crate): an action of one of a list, its verbs on that one. -->
  <xsl:template name="map-action-function">
    <xsl:variable name="list" select="../.." />
    <xsl:variable name="one"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="count($list | $chain-lists) = count($chain-lists)"><xsl:value-of select="concat('&#10;// ', @name, ': what a ', $one, ' does when told.&#10;function ')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#10;// ', @name, ': what one of the ', $list/@name, ' does when told.&#10;function ')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@name" /></xsl:call-template>
    <xsl:value-of select="concat('(', $one, ') {&#10;')" />
    <xsl:variable name="body">
      <xsl:for-each select="*">
        <xsl:choose>
          <xsl:when test="self::condition">
            <xsl:variable name="inner">
              <xsl:for-each select="*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal)]">
                <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$list" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates></line>
              </xsl:for-each>
            </xsl:variable>
            <xsl:variable name="test"><xsl:call-template name="test"><xsl:with-param name="self" select="$list" /></xsl:call-template></xsl:variable>
            <xsl:call-template name="block-lines">
              <xsl:with-param name="header" select="concat('if (', $test, ')')" />
              <xsl:with-param name="lines" select="exsl:node-set($inner)/line" />
            </xsl:call-template>
          </xsl:when>
          <xsl:otherwise>
            <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$list" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates></line>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;'" />
    </xsl:call-template>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- Whether the cell stepped into holds this list or piece. -->
  <xsl:template name="spot-test">
    <xsl:param name="goer" select="/.." />
    <xsl:param name="spot" select="'next'" />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="@name = $goer/chain/@object"><xsl:call-template name="chain-test-name"><xsl:with-param name="goer" select="$goer" /></xsl:call-template><xsl:value-of select="concat('(', $spot, ')')" /></xsl:when>
      <xsl:when test="count(. | $record-lists) = count($record-lists)"><xsl:value-of select="concat($named, '.some((one) =&gt; same(one.spot, ', $spot, '))')" /></xsl:when>
      <xsl:when test="self::group"><xsl:value-of select="concat('contains(', $named, ', ', $spot, ')')" /></xsl:when>
      <xsl:when test="count(. | $goers) = count($goers)"><xsl:value-of select="concat('same(', $spot, ', ', $named, '.spot)')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('same(', $spot, ', ', $named, ')')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- inBody(): the links but the tail, which moves on as the head comes
       unless it grows. -->
  <xsl:template name="chain-test-function">
    <xsl:variable name="goer"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="links"><xsl:call-template name="object-name"><xsl:with-param name="object" select="../group[@name = current()/chain/@object]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;// Whether the ', $links, ' is in that cell; its tail moves on as the ', $goer, ' comes')" />
    <xsl:if test="collisions/collision/grow">, unless it grows</xsl:if>
    <xsl:text>.&#10;function </xsl:text>
    <xsl:call-template name="chain-test-name" />
    <xsl:text>(spot) {&#10;</xsl:text>
    <xsl:choose>
      <xsl:when test="collisions/collision/grow">
        <xsl:value-of select="concat('&#9;const end = ', $goer, '.growing &gt; 0 ? ', $links, '.length : ', $links, '.length - 1;&#10;')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;const end = ', $links, '.length - 1;&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('&#9;return contains(', $links, '.slice(0, end), spot);&#10;}&#10;')" />
  </xsl:template>

  <!-- freeSpot(): a cell at random that nothing is in; nor the cell a
       piece steps into, when it comes of a step (Snake's food). -->
  <xsl:variable name="free-stepping" select="boolean($cell-maps//spawn[free])" />
  <xsl:template name="free-spot-function">
    <xsl:variable name="map" select="$free-map" />
    <xsl:variable name="map-name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$map" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;// A cell of the ', $map/@name, ' at random that nothing is in')" />
    <xsl:if test="$free-stepping">, nor stepping into</xsl:if>
    <xsl:text>; null when it is full.&#10;function freeSpot(</xsl:text>
    <xsl:if test="$free-stepping">stepping</xsl:if>
    <xsl:text>) {&#10;&#9;const free = [];&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;for (let row = 0; row &lt; ', $map-name, 'Rows; ++row) {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (let column = 0; column &lt; ', $map-name, 'Columns; ++column) {&#10;')" />
    <xsl:text>&#9;&#9;&#9;const spot = { column, row };&#10;&#9;&#9;&#9;if (</xsl:text>
    <xsl:if test="$free-stepping">same(spot, stepping) || </xsl:if>
    <xsl:for-each select="$map/group | $map/object">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:call-template name="spot-test"><xsl:with-param name="spot" select="'spot'" /></xsl:call-template>
    </xsl:for-each>
    <xsl:text>) { continue; }&#10;&#9;&#9;&#9;free.push(spot);&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    <xsl:text>&#9;if (free.length === 0) { return null; }&#10;</xsl:text>
    <xsl:text>&#9;return free[Math.floor(Math.random() * free.length)];&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- In frame(): each piece that goes, as often as its time owes a step. -->
  <xsl:template name="map-steps">
    <xsl:param name="after" select="true()" />
    <xsl:for-each select="$goers">
      <xsl:variable name="goer"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:if test="$after or position() &gt; 1"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:value-of select="concat('&#9;// the ', $goer, ' goes on, a cell every so often&#10;')" />
      <xsl:value-of select="concat('&#9;if (', $goer, '.going) {&#10;&#9;&#9;', $goer, '.wait -= elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;while (', $goer, '.wait &lt;= 0) {&#10;&#9;&#9;&#9;', $goer, '.wait += ', $goer, '.every;&#10;&#9;&#9;&#9;')" />
      <xsl:call-template name="step-name" />
      <xsl:text>();&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$chain-lists">
      <xsl:if test="$after or $goers or position() &gt; 1"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:call-template name="chain-steps" />
    </xsl:for-each>
  </xsl:template>

  <!-- A verb on stepping into a cell is written as anywhere else, but
       for those that take or add pieces. -->
  <xsl:template match="*" mode="cell">
    <xsl:param name="self" />
    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
  </xsl:template>

  <!-- Lists whose looks differ in more than colour: drawn by a function each. -->
  <xsl:variable name="looked-lists" select="$map-lists[not(hidden)][sprite[2]][sprite[not(rectangle)] or sprite/rectangle[normalize-space(width) != normalize-space(../../sprite[1]/rectangle/width) or normalize-space(height) != normalize-space(../../sprite[1]/rectangle/height)]]" />

  <!-- The drawing helpers: a box or a disc in the middle of a cell. -->
  <xsl:template name="map-draw-helpers">
    <!-- the maps with something drawn on them -->
    <xsl:for-each select="$cell-maps[group[not(hidden)] | object]">
      <xsl:variable name="map"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// A box that big in the middle of a cell of the ', @name, '.&#10;function boxOn', $type, '(spot, width, height, color) {&#10;')" />
      <xsl:value-of select="concat('&#9;box(', $map, 'Position.x + (spot.column + 0.5) * ', $map, 'Tile.x - width / 2, ', $map, 'Position.y + (spot.row + 0.5) * ', $map, 'Tile.y - height / 2, width, height, color);&#10;}&#10;')" />
      <xsl:if test="object/sprite/bitmap">
        <xsl:value-of select="concat('&#10;// A picture that big in the middle of a cell of the ', @name, '.&#10;function pixelsOn', $type, '(spot, rows, width, height, color) {&#10;')" />
        <xsl:value-of select="concat('&#9;pixels(rows, ', $map, 'Position.x + (spot.column + 0.5) * ', $map, 'Tile.x - width / 2, ', $map, 'Position.y + (spot.row + 0.5) * ', $map, 'Tile.y - height / 2, width, height, color);&#10;}&#10;')" />
      </xsl:if>
      <xsl:if test="group/sprite/text">
        <xsl:value-of select="concat('&#10;// Words in the middle of a cell of the ', @name, '.&#10;function textOn', $type, '(spot, words, style) {&#10;&#9;const size = measure(words, style);&#10;')" />
        <xsl:value-of select="concat('&#9;text(words, style, ', $map, 'Position.x + (spot.column + 0.5) * ', $map, 'Tile.x - size.x / 2, ', $map, 'Position.y + (spot.row + 0.5) * ', $map, 'Tile.y - size.y / 2);&#10;}&#10;')" />
      </xsl:if>
      <xsl:if test=".//circle">
        <xsl:value-of select="concat('&#10;// A disc in the middle of a cell of the ', @name, '.&#10;function discOn', $type, '(spot, radius, color) {&#10;&#9;context.fillStyle = color;&#10;&#9;context.beginPath();&#10;')" />
        <xsl:value-of select="concat('&#9;context.arc(', $map, 'Position.x + (spot.column + 0.5) * ', $map, 'Tile.x, ', $map, 'Position.y + (spot.row + 0.5) * ', $map, 'Tile.y, radius, 0, 2 * Math.PI);&#10;&#9;context.fill();&#10;}&#10;')" />
      </xsl:if>
    </xsl:for-each>
    <xsl:for-each select="$chain-lists">
      <xsl:call-template name="chain-draw-function" />
    </xsl:for-each>
    <!-- drawSquare(): one of a list as its look draws it -->
    <xsl:for-each select="$looked-lists">
      <xsl:variable name="list" select="." />
      <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$one" /></xsl:call-template></xsl:variable>
      <xsl:variable name="map"><xsl:call-template name="type-word"><xsl:with-param name="name" select="../@name" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// One of the ', @name, ' as its look draws it, in the middle of its cell.&#10;function draw', $type, '(', $one, ') {&#10;&#9;switch (', $one, '.look) {&#10;')" />
      <xsl:for-each select="sprite">
        <xsl:text>&#9;case </xsl:text>
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
        <xsl:text>: </xsl:text>
        <xsl:choose>
          <xsl:when test="text">
            <xsl:variable name="style"><xsl:call-template name="style-name"><xsl:with-param name="style" select="text/@style" /></xsl:call-template></xsl:variable>
            <xsl:value-of select="concat('textOn', $map, '(', $one, '.spot, ')" />
            <xsl:call-template name="string"><xsl:with-param name="text" select="text/content" /></xsl:call-template>
            <xsl:value-of select="concat(', ', $style, ');')" />
          </xsl:when>
          <xsl:when test="circle">
            <xsl:value-of select="concat('discOn', $map, '(', $one, '.spot, ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="circle/radius" /></xsl:call-template>
            <xsl:text>, </xsl:text>
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(circle/color)" /></xsl:call-template>
            <xsl:text>);</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('boxOn', $map, '(', $one, '.spot, ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="rectangle/width" /></xsl:call-template>
            <xsl:text>, </xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="rectangle/height" /></xsl:call-template>
            <xsl:text>, </xsl:text>
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(rectangle/color)" /></xsl:call-template>
            <xsl:text>);</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:text> break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The drawing of a map's pieces, each in the middle of its cell. -->
  <xsl:template name="map-draw-lines">
    <xsl:variable name="type"><xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="group[not(hidden)] | object">
      <xsl:choose>
      <xsl:when test="count(. | $chain-lists) = count($chain-lists)">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
        <xsl:variable name="chain"><xsl:call-template name="chain-type" /></xsl:variable>
        <line><xsl:value-of select="concat('for (const ', $one, ' of ', $named, ') { draw', $chain, '(', $one, '); }')" /></line>
      </xsl:when>
      <xsl:otherwise>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="record" select="count(. | $record-lists) = count($record-lists)" />
      <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
      <xsl:variable name="spot">
        <xsl:choose>
          <xsl:when test="$record"><xsl:value-of select="concat($one, '.spot')" /></xsl:when>
          <xsl:when test="self::group">spot</xsl:when>
          <xsl:when test="count(. | $goers) = count($goers)"><xsl:value-of select="concat($named, '.spot')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$named" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="shape">
        <xsl:choose>
          <xsl:when test="count(. | $looked-lists) = count($looked-lists)">
            <xsl:text>draw</xsl:text>
            <xsl:call-template name="type-word"><xsl:with-param name="name" select="$one" /></xsl:call-template>
            <xsl:value-of select="concat('(', $one, ');')" />
          </xsl:when>
          <xsl:when test="sprite/bitmap">
            <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = current()/sprite/bitmap/@from]" />
            <xsl:variable name="style" select="/game/styles/style[@name = $bitmap/@style]" />
            <xsl:variable name="scale" select="normalize-space(($bitmap/scale | $style/scale)[1])" />
            <xsl:value-of select="concat('pixelsOn', $type, '(', $spot, ', ')" />
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
            <xsl:value-of select="concat(', ', string-length(normalize-space($bitmap/row[1])) * $scale, ', ', count($bitmap/row) * $scale)" />
            <xsl:if test="($bitmap/color | $style/color)[not(@char)]">
              <xsl:text>, </xsl:text>
              <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(($bitmap/color[not(@char)] | $style/color)[1])" /></xsl:call-template>
            </xsl:if>
            <xsl:text>);</xsl:text>
          </xsl:when>
          <xsl:when test="sprite/text">
            <!-- its own number, in the middle of its cell -->
            <xsl:variable name="style"><xsl:call-template name="style-name"><xsl:with-param name="style" select="sprite/text/@style" /></xsl:call-template></xsl:variable>
            <xsl:variable name="number"><xsl:call-template name="camel"><xsl:with-param name="name" select="sprite/text/number/self" /></xsl:call-template></xsl:variable>
            <xsl:value-of select="concat('textOn', $type, '(', $spot, ', String(', $one, '.', $number, '), ', $style, ');')" />
          </xsl:when>
          <xsl:when test="sprite/circle">
            <xsl:value-of select="concat('discOn', $type, '(', $spot, ', ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="sprite/circle/radius" /></xsl:call-template>
            <xsl:text>, </xsl:text>
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/circle/color)" /></xsl:call-template>
            <xsl:text>);</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('boxOn', $type, '(', $spot, ', ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="sprite[1]/rectangle/width" /></xsl:call-template>
            <xsl:text>, </xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="sprite[1]/rectangle/height" /></xsl:call-template>
            <xsl:text>, </xsl:text>
            <xsl:call-template name="map-look-color"><xsl:with-param name="one" select="$one" /></xsl:call-template>
            <xsl:text>);</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <line>
        <xsl:choose>
          <xsl:when test="$record"><xsl:value-of select="concat('for (const ', $one, ' of ', $named, ') { ', $shape, ' }')" /></xsl:when>
          <xsl:when test="self::group"><xsl:value-of select="concat('for (const spot of ', $named, ') { ', $shape, ' }')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$shape" /></xsl:otherwise>
        </xsl:choose>
      </line>
      </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- A rectangle's colour, by its look when its looks differ only in
       colour: crate.look === "home" ? gold : peach. -->
  <xsl:template name="map-look-color">
    <xsl:param name="one" />
    <xsl:variable name="piece" select="." />
    <xsl:choose>
      <xsl:when test="count(sprite) &gt; 1">
        <xsl:for-each select="sprite[position() &gt; 1]">
          <xsl:sort select="position()" data-type="number" order="descending" />
          <xsl:value-of select="concat($one, '.look === ')" />
          <xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
          <xsl:text> ? </xsl:text>
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(rectangle/color)" /></xsl:call-template>
          <xsl:text> : </xsl:text>
        </xsl:for-each>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite[1]/rectangle/color)" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
