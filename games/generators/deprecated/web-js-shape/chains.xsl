<?xml version="1.0" encoding="UTF-8"?>
<!-- chains.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 1, 2026 -->

<!-- A list of chains on a map of cells (Moss Worm's worms), as windows-cpp-shape's
     chains.xsl writes it, in JavaScript: every piece of it can lead a chain
     of its own kind, so each chain is an object of its own ({ segments,
     look, way, going, every, wait }), its segments from the head back. Its
     heads go a cell every so often, its rules on stepping into a piece or
     off the map compiled to tests on the class, side and look; one cut
     where it is hit (<split />) leaves the segments behind a chain of their
     own. And how the things that move by pixels touch the pieces of a map:
     by the cell each piece is in. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- Worm (in function names), worm. -->
  <xsl:template name="chain-type">
    <xsl:param name="list" select="." />
    <xsl:call-template name="type-word">
      <xsl:with-param name="name"><xsl:call-template name="chain-one"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <xsl:template name="chain-one">
    <xsl:param name="list" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name">
        <xsl:choose>
          <xsl:when test="$list/@class"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$list/@class" /></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:value-of select="$list/@name" /></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- The look a chain's links show. -->
  <xsl:template name="chain-links-look">
    <xsl:param name="list" select="." />
    <xsl:value-of select="$list/group[count(. | $chain-heads) != count($chain-heads)][1]/sprite[1]/@name" />
  </xsl:template>

  <!-- The functions. -->
  <xsl:template name="chain-functions">
    <xsl:variable name="shots" select="collisions//collision[*[not(self::collision)]][ancestor-or-self::collision/@class = $fired/@class]" />
    <xsl:call-template name="chain-start-function" />
    <xsl:call-template name="chain-look-function" />
    <xsl:call-template name="chain-go-function" />
    <xsl:call-template name="chain-step-function" />
    <xsl:call-template name="chain-at-function" />
    <xsl:if test="$things/collisions/collision/@class = @class or $fired/collisions/collision/@class = @class">
      <xsl:call-template name="chain-touching-function" />
    </xsl:if>
    <xsl:if test="$shots">
      <xsl:call-template name="chain-hit-function"><xsl:with-param name="shots" select="$shots" /></xsl:call-template>
    </xsl:if>
    <xsl:if test="$shots/split"><xsl:call-template name="chain-cut-function" /></xsl:if>
    <xsl:if test="$shots/despawn"><xsl:call-template name="chain-remove-function" /></xsl:if>
  </xsl:template>

  <!-- startWorms(): one from each head on the map, its segments the ones
       beside it in turn. -->
  <xsl:template name="chain-start-function">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="map"><xsl:call-template name="object-name"><xsl:with-param name="object" select=".." /></xsl:call-template></xsl:variable>
    <xsl:variable name="heads" select="group[count(. | $chain-heads) = count($chain-heads)]" />
    <xsl:variable name="rows" select="concat($map, 'Map')" />
    <xsl:value-of select="concat('&#10;// The ', $all, ' as the ', ../@name, $quote, 's map draws them: one from each head, its segments the ones&#10;')" />
    <xsl:value-of select="concat('// beside it in turn. A ', $one, ' is its segments from its head back, its look (its head', $quote, 's),&#10;')" />
    <xsl:text>// and the way it goes on by itself, a cell every so often.&#10;function start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$all" /></xsl:call-template>
    <xsl:value-of select="concat('() {&#10;&#9;', $all, ' = [];&#10;&#9;const links = [];&#10;')" />
    <xsl:value-of select="concat('&#9;for (let row = 0; row &lt; ', $rows, '.length; ++row) {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (let column = 0; column &lt; ', $rows, '[row].length; ++column) {&#10;')" />
    <xsl:text>&#9;&#9;&#9;const spot = { column, row };&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;if (', $rows, '[row][column] === &quot;', $heads/@char, '&quot;) {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $all, '.push({ segments: [spot], look: ')" />
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="." /><xsl:with-param name="look" select="$heads/sprite[1]/@name" /></xsl:call-template>
    <xsl:text>, way: { column: 0, row: 0 }, going: false, every: 0, wait: 0 });&#10;&#9;&#9;&#9;}&#10;</xsl:text>
    <xsl:text>&#9;&#9;&#9;else if (</xsl:text>
    <xsl:for-each select="group[count(. | $chain-heads) != count($chain-heads)]">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="concat($rows, '[row][column] === &quot;', @char, '&quot;')" />
    </xsl:for-each>
    <xsl:text>) { links.push(spot); }&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $all, ') {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (let last = ', $one, '.segments[0]; ;) {&#10;')" />
    <xsl:text>&#9;&#9;&#9;const next = links.findIndex((link) =&gt; Math.abs(link.column - last.column) + Math.abs(link.row - last.row) === 1);&#10;</xsl:text>
    <xsl:text>&#9;&#9;&#9;if (next &lt; 0) { break; }&#10;&#9;&#9;&#9;last = links[next];&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.segments.push(last);&#10;&#9;&#9;&#9;links.splice(next, 1);&#10;&#9;&#9;}&#10;&#9;}&#10;}&#10;')" />
  </xsl:template>

  <!-- segmentLook(): the head's is the chain's, the rest its links'. -->
  <xsl:template name="chain-look-function">
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="links-look"><xsl:call-template name="chain-links-look" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// A segment', $quote, 's look: the head', $quote, 's is the ', $one, $quote, 's, the rest the ', $links-look, ' look.&#10;')" />
    <xsl:value-of select="concat('function segmentLook(', $one, ', segment) { return segment === 0 ? ', $one, '.look : ')" />
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="." /><xsl:with-param name="look" select="$links-look" /></xsl:call-template>
    <xsl:text>; }&#10;</xsl:text>
  </xsl:template>

  <!-- goWorm(): off on its way, never straight back into its first link. -->
  <xsl:template name="chain-go-function">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// A ', $one, ' off on its way, speed cells a second, never straight back into itself.&#10;function go', $type, '(', $one, ', way, speed) {&#10;')" />
    <xsl:value-of select="concat('&#9;const segments = ', $one, '.segments;&#10;')" />
    <xsl:text>&#9;if (segments.length &gt; 1 &amp;&amp; same(segments[1], { column: segments[0].column + way.column, row: segments[0].row + way.row })) { return; }&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;', $one, '.every = 1 / speed;&#10;')" />
    <xsl:value-of select="concat('&#9;if (!', $one, '.going || ', $one, '.wait &gt; ', $one, '.every) { ', $one, '.wait = ', $one, '.every; }&#10;')" />
    <xsl:value-of select="concat('&#9;', $one, '.going = true;&#10;&#9;', $one, '.way = way;&#10;}&#10;')" />
  </xsl:template>

  <!-- stepWorm(): its head a cell that way, its rules on what it steps
       into or off. -->
  <xsl:template name="chain-step-function">
    <xsl:variable name="list" select="." />
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="map" select=".." />
    <xsl:variable name="tested" select="boolean(collisions//collision/@sprite)" />
    <xsl:value-of select="concat('&#10;// A ', $one, $quote, 's head a cell that way, its segments after it. A step off the ', $map/@name, ' or into a&#10;')" />
    <xsl:text>// piece is a touch: the rules of both run, and it is refused unless they let it through.&#10;</xsl:text>
    <xsl:value-of select="concat('// A rule that moved the ', $one, ' has made its own step.&#10;function step', $type, '(', $one, ', way) {&#10;')" />
    <xsl:value-of select="concat('&#9;const head = ', $one, '.segments[0];&#10;')" />
    <xsl:text>&#9;const next = { column: head.column + way.column, row: head.row + way.row };&#10;</xsl:text>
    <xsl:if test="$tested">
      <xsl:value-of select="concat('&#9;const look = ', $one, '.look;&#10;')" />
    </xsl:if>
    <!-- off the map: each edge's rules -->
    <xsl:variable name="edges">
      <xsl:for-each select="exsl:node-set($chain-edges)/e">
        <xsl:variable name="edge" select="string(.)" />
        <xsl:variable name="body">
          <xsl:call-template name="chain-touch-lines">
            <xsl:with-param name="list" select="$list" />
            <xsl:with-param name="edge" select="$edge" />
            <xsl:with-param name="who" select="$one" />
          </xsl:call-template>
        </xsl:variable>
        <e name="{$edge}" test="{@test}" key="{string(exsl:node-set($body))}"><xsl:copy-of select="exsl:node-set($body)/line" /></e>
      </xsl:for-each>
    </xsl:variable>
    <xsl:for-each select="exsl:node-set($edges)/e">
      <xsl:variable name="test">
        <xsl:value-of select="@test" />
        <xsl:if test="following-sibling::e[1][@key = current()/@key] and (position() mod 2 = 1)"><xsl:value-of select="concat(' || ', following-sibling::e[1]/@test)" /></xsl:if>
      </xsl:variable>
      <xsl:if test="not(position() mod 2 = 0 and preceding-sibling::e[1]/@key = @key)">
        <xsl:variable name="lines">
          <xsl:copy-of select="line" />
          <line>return;</line>
        </xsl:variable>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="concat('if (', $test, ')')" />
          <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
          <xsl:with-param name="indent" select="'&#9;'" />
        </xsl:call-template>
      </xsl:if>
    </xsl:for-each>
    <!-- into a piece: each list of the map, its rules and the mover's -->
    <xsl:text>&#9;let blocked = false;&#10;</xsl:text>
    <xsl:if test="$map/group[count(. | $list) = 1]">
      <xsl:value-of select="concat('&#9;const met = ', $one, 'At(next, ', $one, ');&#10;')" />
    </xsl:if>
    <xsl:for-each select="$map/group | $map/object">
      <xsl:variable name="met" select="." />
      <xsl:variable name="mine">
        <xsl:call-template name="chain-touch-lines">
          <xsl:with-param name="list" select="$list" />
          <xsl:with-param name="class" select="string($met/@class)" />
          <xsl:with-param name="who" select="$one" />
        </xsl:call-template>
      </xsl:variable>
      <xsl:variable name="theirs">
        <xsl:if test="count($met | $list) = 1">
          <xsl:call-template name="chain-touch-lines">
            <xsl:with-param name="list" select="$list" />
            <xsl:with-param name="class" select="string($list/@class)" />
            <xsl:with-param name="who" select="'other'" />
            <xsl:with-param name="look" select="'otherLook'" />
            <xsl:with-param name="met" select="true()" />
          </xsl:call-template>
        </xsl:if>
      </xsl:variable>
      <xsl:variable name="header">
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:choose>
          <xsl:when test="count($met | $list) = 1">if (met)</xsl:when>
          <xsl:otherwise>
            <xsl:text>if (</xsl:text>
            <xsl:call-template name="spot-test" />
            <xsl:text>)</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="all-lines">
        <line>blocked = true;</line>
        <xsl:copy-of select="exsl:node-set($mine)/line" />
        <xsl:if test="exsl:node-set($theirs)/line">
          <line>const other = met.<xsl:value-of select="$one" />;</line>
          <xsl:if test="$tested">
            <line>const otherLook = segmentLook(other, met.segment);</line>
          </xsl:if>
          <xsl:copy-of select="exsl:node-set($theirs)/line" />
        </xsl:if>
      </xsl:variable>
      <!-- a rule letting it through says so once -->
      <xsl:variable name="lines" select="exsl:node-set($all-lines)/line[not(. = preceding-sibling::line and contains(., 'blocked = false'))]" />
      <xsl:call-template name="write-block">
        <xsl:with-param name="header" select="$header" />
        <xsl:with-param name="lines" select="$lines" />
        <xsl:with-param name="indent" select="'&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;if (blocked || ', $one, '.segments[0] !== head) { return; }&#10;')" />
    <xsl:value-of select="concat('&#10;&#9;// the segments after it, each into the cell of the one ahead&#10;&#9;', $one, '.segments.unshift(next);&#10;&#9;', $one, '.segments.pop();&#10;}&#10;')" />
  </xsl:template>

  <!-- The map's four edges, and when the cell stepped into is past each. -->
  <xsl:variable name="chain-edges-map"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chain-lists[1]/.." /></xsl:call-template></xsl:variable>
  <xsl:variable name="chain-edges">
    <e test="next.column &lt; 0">left</e>
    <e test="next.column &gt;= {$chain-edges-map}Columns">right</e>
    <e test="next.row &lt; 0">top</e>
    <e test="next.row &gt;= {$chain-edges-map}Rows">bottom</e>
  </xsl:variable>

  <!-- The rules of a list of chains on one touch, in the file's order: off
       the map at $edge, or stepping into a piece of $class; as the one
       met ($met), touched on the other side. Each its tests on the side
       and look, then what it does to $who. -->
  <xsl:template name="chain-touch-lines">
    <xsl:param name="list" />
    <xsl:param name="edge" select="''" />
    <xsl:param name="class" select="''" />
    <xsl:param name="who" />
    <xsl:param name="look" select="'look'" />
    <xsl:param name="met" select="false()" />
    <xsl:variable name="type"><xsl:call-template name="chain-type"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="$list/collisions//collision[*[not(self::collision)]]">
      <xsl:variable name="rule" select="ancestor-or-self::collision" />
      <xsl:variable name="at" select="string($rule/@edge)" />
      <xsl:variable name="matches" select="($edge != '' and ($at = $edge or $at = 'all' or ($at = 'horizontal' and ($edge = 'left' or $edge = 'right')) or ($at = 'vertical' and ($edge = 'top' or $edge = 'bottom'))))
          or ($class != '' and string($rule/@class) = $class)" />
      <xsl:if test="$matches">
        <xsl:variable name="tests">
          <xsl:if test="$rule/@side">
            <t><xsl:call-template name="side-test"><xsl:with-param name="side" select="string($rule/@side)" /><xsl:with-param name="met" select="$met" /></xsl:call-template></t>
          </xsl:if>
          <xsl:if test="$rule/@sprite">
            <t><xsl:value-of select="concat($look, ' === ')" /><xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="$rule/@sprite" /></xsl:call-template></t>
          </xsl:if>
        </xsl:variable>
        <xsl:variable name="commands">
          <xsl:for-each select="*">
            <line><xsl:apply-templates select="." mode="chain"><xsl:with-param name="who" select="$who" /><xsl:with-param name="type" select="$type" /></xsl:apply-templates></line>
          </xsl:for-each>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="exsl:node-set($tests)/t">
            <xsl:variable name="header">
              <xsl:text>if (</xsl:text>
              <xsl:for-each select="exsl:node-set($tests)/t">
                <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
                <xsl:value-of select="." />
              </xsl:for-each>
              <xsl:text>)</xsl:text>
            </xsl:variable>
            <xsl:call-template name="block-lines">
              <xsl:with-param name="header" select="$header" />
              <xsl:with-param name="lines" select="exsl:node-set($commands)/line" />
            </xsl:call-template>
          </xsl:when>
          <xsl:otherwise><xsl:copy-of select="exsl:node-set($commands)/line" /></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- A side the mover is touched on, by the way it steps; the one met is
       touched on the other side. -->
  <xsl:template name="side-test">
    <xsl:param name="side" />
    <xsl:param name="met" />
    <xsl:choose>
      <xsl:when test="$side = 'horizontal'">way.column !== 0</xsl:when>
      <xsl:when test="$side = 'vertical'">way.row !== 0</xsl:when>
      <xsl:when test="($side = 'top' and not($met)) or ($side = 'bottom' and $met)">way.row &lt; 0</xsl:when>
      <xsl:when test="$side = 'top' or $side = 'bottom'">way.row &gt; 0</xsl:when>
      <xsl:when test="($side = 'left' and not($met)) or ($side = 'right' and $met)">way.column &lt; 0</xsl:when>
      <xsl:otherwise>way.column &gt; 0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What a chain's rule does, to $who. -->
  <xsl:template match="trigger" mode="chain">
    <xsl:param name="who" />
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
    <xsl:value-of select="concat('(', $who, ');')" />
  </xsl:template>
  <xsl:template match="through" mode="chain">blocked = false;</xsl:template>
  <xsl:template match="become" mode="chain">
    <xsl:param name="who" />
    <xsl:value-of select="concat($who, '.look = ')" />
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="ancestor::group[1]" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
    <xsl:text>;</xsl:text>
  </xsl:template>
  <xsl:template match="hop" mode="chain">
    <xsl:param name="who" />
    <xsl:param name="type" />
    <xsl:value-of select="concat('step', $type, '(', $who, ', ')" />
    <xsl:call-template name="chain-way"><xsl:with-param name="direction" select="@direction" /></xsl:call-template>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="*" mode="chain">
    <xsl:apply-templates select="." mode="do" />
  </xsl:template>

  <!-- { column: 0, row: -1 } for up. -->
  <xsl:template name="chain-way">
    <xsl:param name="direction" />
    <xsl:choose>
      <xsl:when test="$direction = 'up'">{ column: 0, row: -1 }</xsl:when>
      <xsl:when test="$direction = 'down'">{ column: 0, row: 1 }</xsl:when>
      <xsl:when test="$direction = 'left'">{ column: -1, row: 0 }</xsl:when>
      <xsl:otherwise>{ column: 1, row: 0 }</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A chain's actions: start(worm), what one does when told. -->
  <xsl:template match="map/group/actions/action/go" mode="cell" priority="3">
    <xsl:param name="who" />
    <xsl:variable name="type"><xsl:call-template name="chain-type"><xsl:with-param name="list" select="ancestor::group[1]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('go', $type, '(', $who, ', ')" />
    <xsl:call-template name="chain-way"><xsl:with-param name="direction" select="@direction" /></xsl:call-template>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="map/group/actions/action/reverse" mode="cell" priority="3">
    <xsl:param name="who" />
    <xsl:value-of select="concat($who, '.way = { column: -', $who, '.way.column, row: -', $who, '.way.row };')" />
  </xsl:template>
  <xsl:template match="map/group/actions/action/hop" mode="cell" priority="3">
    <xsl:param name="who" />
    <xsl:variable name="type"><xsl:call-template name="chain-type"><xsl:with-param name="list" select="ancestor::group[1]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('step', $type, '(', $who, ', ')" />
    <xsl:call-template name="chain-way"><xsl:with-param name="direction" select="@direction" /></xsl:call-template>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- wormAt(): the segment in a cell. -->
  <xsl:template name="chain-at-function">
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// The ', $one, ' segment in a cell, the first found, or null; not the tail of the ', $one, '&#10;// stepping, which moves on as its head comes.&#10;')" />
    <xsl:value-of select="concat('function ', $one, 'At(spot, stepping) {&#10;')" />
    <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $all, ') {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const segments = ', $one, '.segments;&#10;')" />
    <xsl:text>&#9;&#9;for (let segment = 0; segment &lt; segments.length; ++segment) {&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;const passing = ', $one, ' === stepping &amp;&amp; segment + 1 === segments.length;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;if (same(segments[segment], spot) &amp;&amp; !passing) { return { ', $one, ', segment }; }&#10;')" />
    <xsl:text>&#9;&#9;}&#10;&#9;}&#10;&#9;return null;&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- wormTouching(): the segment a thing touches. -->
  <xsl:template name="chain-touching-function">
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// The ', $one, ' segment a thing touches, the first found, or null.&#10;')" />
    <xsl:value-of select="concat('function ', $one, 'Touching(thing) {&#10;')" />
    <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $all, ') {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const segments = ', $one, '.segments;&#10;')" />
    <xsl:text>&#9;&#9;for (let segment = 0; segment &lt; segments.length; ++segment) {&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;if (touchingCell(thing, segments[segment])) { return { ', $one, ', segment }; }&#10;')" />
    <xsl:text>&#9;&#9;}&#10;&#9;}&#10;&#9;return null;&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- hitWorm(): its rules on what is fired touching one of its segments. -->
  <xsl:template name="chain-hit-function">
    <xsl:param name="shots" />
    <xsl:variable name="list" select="." />
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// A ', $one, ' hit by what is fired, at one of its segments.&#10;function hit', $type, '(at) {&#10;')" />
    <xsl:if test="$shots/spawn">
      <xsl:value-of select="concat('&#9;const spot = at.', $one, '.segments[at.segment];&#10;')" />
    </xsl:if>
    <xsl:if test="$shots/ancestor-or-self::collision/@sprite">
      <xsl:value-of select="concat('&#9;const look = segmentLook(at.', $one, ', at.segment);&#10;')" />
    </xsl:if>
    <xsl:variable name="body">
      <xsl:for-each select="$shots">
        <xsl:variable name="rule" select="ancestor-or-self::collision" />
        <xsl:variable name="commands">
          <xsl:for-each select="*">
            <line><xsl:apply-templates select="." mode="hit"><xsl:with-param name="list" select="$list" /><xsl:with-param name="type" select="$type" /></xsl:apply-templates></line>
          </xsl:for-each>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="$rule/@sprite">
            <xsl:variable name="header">
              <xsl:text>if (look === </xsl:text>
              <xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="$rule/@sprite" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:variable>
            <xsl:call-template name="block-lines">
              <xsl:with-param name="header" select="$header" />
              <xsl:with-param name="lines" select="exsl:node-set($commands)/line" />
            </xsl:call-template>
          </xsl:when>
          <xsl:otherwise><xsl:copy-of select="exsl:node-set($commands)/line" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;'" />
    </xsl:call-template>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="split" mode="hit">
    <xsl:param name="type" />
    <xsl:value-of select="concat('cut', $type, '(at);')" />
  </xsl:template>
  <xsl:template match="despawn" mode="hit">removeSegment(at);</xsl:template>
  <xsl:template match="spawn" mode="hit">
    <xsl:param name="list" />
    <xsl:variable name="spawned" select="$list/../group[@name = current()/@object]" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$spawned" /></xsl:call-template>
    <xsl:text>.push(</xsl:text>
    <xsl:choose>
      <xsl:when test="count($spawned | $record-lists) = count($record-lists)"><xsl:for-each select="$spawned"><xsl:call-template name="map-list-start" /></xsl:for-each></xsl:when>
      <xsl:otherwise>spot</xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="*" mode="hit">
    <xsl:apply-templates select="." mode="do" />
  </xsl:template>

  <!-- cutWorm(): the segments behind one a chain of their own. -->
  <xsl:template name="chain-cut-function">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// A ', $one, ' cut at a segment: those behind it a ', $one, ' of their own, led by the first of them,&#10;')" />
    <xsl:value-of select="concat('// going on toward the cut when it lies across, else the ', $one, $quote, 's way, with its look.&#10;')" />
    <xsl:value-of select="concat('function cut', $type, '(at) {&#10;')" />
    <xsl:value-of select="concat('&#9;const ', $one, ' = at.', $one, ';&#10;')" />
    <xsl:value-of select="concat('&#9;if (at.segment + 1 &gt;= ', $one, '.segments.length) { return; }&#10;')" />
    <xsl:value-of select="concat('&#9;const behind = { ...', $one, ', segments: ', $one, '.segments.slice(at.segment + 1) };&#10;')" />
    <xsl:value-of select="concat('&#9;const across = ', $one, '.segments[at.segment].column - behind.segments[0].column;&#10;')" />
    <xsl:text>&#9;if (across !== 0) { behind.way = { column: across, row: 0 }; }&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;', $one, '.segments.length = at.segment + 1;&#10;&#9;', $all, '.push(behind);&#10;}&#10;')" />
  </xsl:template>

  <!-- removeSegment(): one taken away. -->
  <xsl:template name="chain-remove-function">
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// A segment taken away; a ', $one, ' with none left is gone.&#10;function removeSegment(at) {&#10;')" />
    <xsl:value-of select="concat('&#9;at.', $one, '.segments.splice(at.segment, 1);&#10;')" />
    <xsl:value-of select="concat('&#9;if (at.', $one, '.segments.length === 0) { ', $all, '.splice(', $all, '.indexOf(at.', $one, '), 1); }&#10;}&#10;')" />
  </xsl:template>

  <!-- In frame(): each chain that goes, as often as its time owes a step. -->
  <xsl:template name="chain-steps">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#9;// each ', $one, ' goes on, a cell every so often&#10;')" />
    <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $all, ') {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (!', $one, '.going) { continue; }&#10;&#9;&#9;', $one, '.wait -= elapsed;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;while (', $one, '.wait &lt;= 0) {&#10;&#9;&#9;&#9;', $one, '.wait += ', $one, '.every;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;step', $type, '(', $one, ', ', $one, '.way);&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- The drawing of a chain: drawWorm(worm). -->
  <xsl:template name="chain-draw-function">
    <xsl:variable name="list" select="." />
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="map"><xsl:call-template name="type-word"><xsl:with-param name="name" select="../@name" /></xsl:call-template></xsl:variable>
    <xsl:variable name="heads" select="group[count(. | $chain-heads) = count($chain-heads)]" />
    <xsl:value-of select="concat('&#10;// A ', $one, ', each segment as its look draws it, in the middle of its cell.&#10;function draw', $type, '(', $one, ') {&#10;')" />
    <xsl:value-of select="concat('&#9;for (let segment = 0; segment &lt; ', $one, '.segments.length; ++segment) {&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const spot = ', $one, '.segments[segment];&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;switch (segmentLook(', $one, ', segment)) {&#10;')" />
    <xsl:for-each select="$heads/sprite">
      <xsl:text>&#9;&#9;case </xsl:text>
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
      <xsl:value-of select="concat(': discOn', $map, '(spot, ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="circle/radius" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(circle/color)" /></xsl:call-template>
      <xsl:text>); break;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;&#9;}&#10;&#9;}&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- Things meeting the pieces of a map, by the cell each piece is in. -->
  <xsl:variable name="cell-classes" select="$map-lists/@class" />
  <xsl:variable name="cell-touchers" select="$things[collisions/collision[not(@edge)]/@class = $cell-classes]
      | $fired[collisions/collision[not(@edge)]/@class = $cell-classes or @class = $map-lists/collisions/collision/@class]" />

  <!-- Whether $thing touches any of a list: stones.some(...). -->
  <xsl:template name="list-touch-test">
    <xsl:param name="list" />
    <xsl:param name="thing" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="count($list | $chain-lists) = count($chain-lists)">
        <xsl:call-template name="chain-one"><xsl:with-param name="list" select="$list" /></xsl:call-template>
        <xsl:value-of select="concat('Touching(', $thing, ')')" />
      </xsl:when>
      <xsl:when test="count($list | $record-lists) = count($record-lists)">
        <xsl:variable name="one"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat($named, '.some((', $one, ') =&gt; touchingCell(', $thing, ', ', $one, '.spot))')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($named, '.some((spot) =&gt; touchingCell(', $thing, ', spot))')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- In frame(): what meets the pieces of a map. -->
  <xsl:template name="cell-meetings">
    <xsl:for-each select="$cell-touchers">
      <xsl:choose>
        <xsl:when test="count(. | $fired) = count($fired)"><xsl:call-template name="fired-cell-meetings" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="thing-cell-meetings" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- A thing: held back by some (stick), its rules on others. -->
  <xsl:template name="thing-cell-meetings">
    <xsl:variable name="object" select="." />
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="in-play">
      <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat($thing, '.inPlay &amp;&amp; ')" /></xsl:if>
    </xsl:variable>
    <xsl:variable name="sticks" select="collisions/collision[not(@edge)][@class = $cell-classes][stick]" />
    <xsl:if test="$sticks">
      <xsl:value-of select="concat('&#9;// the ', @name, ' held back by the ')" />
      <xsl:for-each select="$map-lists[@class = $sticks/@class]">
        <xsl:if test="position() &gt; 1"> and the </xsl:if>
        <xsl:value-of select="@name" />
      </xsl:for-each>
      <xsl:text>: back the way it came&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;if (', $in-play)" />
      <xsl:if test="$in-play != '' and count($map-lists[@class = $sticks/@class]) &gt; 1">(</xsl:if>
      <xsl:for-each select="$map-lists[@class = $sticks/@class]">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:call-template name="list-touch-test"><xsl:with-param name="list" select="." /><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
      </xsl:for-each>
      <xsl:if test="$in-play != '' and count($map-lists[@class = $sticks/@class]) &gt; 1">)</xsl:if>
      <xsl:value-of select="concat(') {&#10;&#9;&#9;', $thing, '.position.x -= ', $thing, '.velocity.x * elapsed;&#10;&#9;&#9;', $thing, '.position.y -= ', $thing, '.velocity.y * elapsed;&#10;&#9;}&#10;')" />
    </xsl:if>
    <xsl:for-each select="collisions/collision[not(@edge)][@class = $cell-classes][not(stick)]">
      <xsl:variable name="body">
        <xsl:call-template name="rule-lines">
          <xsl:with-param name="who" select="$thing" />
          <xsl:with-param name="self" select="$object" />
        </xsl:call-template>
      </xsl:variable>
      <xsl:variable name="header">
        <xsl:value-of select="concat('if (', $in-play)" />
        <xsl:call-template name="list-touch-test"><xsl:with-param name="list" select="$map-lists[@class = current()/@class]" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header" select="$header" />
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- What is fired: each one against the lists it meets, the first it
       touches; taken away when its rule says so. -->
  <xsl:template name="fired-cell-meetings">
    <xsl:variable name="piece" select="." />
    <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="list-name"><xsl:call-template name="fired-list-name" /></xsl:variable>
    <xsl:variable name="met" select="$map-lists[@class = $piece/collisions/collision[not(@edge)]/@class or collisions/collision/@class = $piece/@class]" />
    <xsl:variable name="gone" select="boolean($piece/collisions/collision[not(@edge)][@class = $met/@class]/despawn)" />
    <xsl:value-of select="concat('&#9;// a ', @name, ' meets the ')" />
    <xsl:for-each select="$met">
      <xsl:if test="position() &gt; 1"> and the </xsl:if>
      <xsl:value-of select="@name" />
    </xsl:for-each>
    <xsl:value-of select="concat(', the first it touches&#10;&#9;for (const ', $one, ' of ')" />
    <xsl:choose>
      <xsl:when test="$gone"><xsl:value-of select="concat('[...', $list-name, ']')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$list-name" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>) {&#10;</xsl:text>
    <xsl:for-each select="$met">
      <xsl:variable name="list" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="mine" select="$piece/collisions/collision[not(@edge)][@class = $list/@class]" />
      <xsl:variable name="found">
        <xsl:choose>
          <xsl:when test="count(. | $chain-lists) = count($chain-lists)">at</xsl:when>
          <xsl:when test="count(. | $record-lists) = count($record-lists)"><xsl:call-template name="map-one-name" /></xsl:when>
          <xsl:otherwise>spot</xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;const ', $found, ' = ')" />
      <xsl:choose>
        <xsl:when test="count(. | $chain-lists) = count($chain-lists)">
          <xsl:call-template name="chain-one" />
          <xsl:value-of select="concat('Touching(', $one, ');&#10;')" />
        </xsl:when>
        <xsl:when test="count(. | $record-lists) = count($record-lists)">
          <xsl:value-of select="concat($named, '.find((each) =&gt; touchingCell(', $one, ', each.spot));&#10;')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat($named, '.find((each) =&gt; touchingCell(', $one, ', each));&#10;')" />
        </xsl:otherwise>
      </xsl:choose>
      <xsl:variable name="body">
        <xsl:call-template name="list-shot-lines"><xsl:with-param name="list" select="$list" /><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
        <xsl:for-each select="$mine/*[not(self::despawn)]">
          <line><xsl:apply-templates select="." mode="touch"><xsl:with-param name="who" select="$one" /><xsl:with-param name="self" select="$piece" /></xsl:apply-templates></line>
        </xsl:for-each>
        <xsl:if test="$mine/despawn">
          <line><xsl:value-of select="concat($list-name, '.splice(', $list-name, '.indexOf(', $one, '), 1);')" /></line>
        </xsl:if>
        <!-- the first it touches: the rest are not looked at -->
        <xsl:if test="position() != last()"><line>continue;</line></xsl:if>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header" select="concat('if (', $found, ')')" />
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- A list's rules on a piece that is fired touching one of it: a chain
       its hit; others by the look of the one touched, the first that holds. -->
  <xsl:template name="list-shot-lines">
    <xsl:param name="list" />
    <xsl:param name="piece" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:variable name="each"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="count($list | $chain-lists) = count($chain-lists)">
        <xsl:if test="$list/collisions//collision[ancestor-or-self::collision/@class = $piece/@class]">
          <line>
            <xsl:text>hit</xsl:text>
            <xsl:call-template name="chain-type"><xsl:with-param name="list" select="$list" /></xsl:call-template>
            <xsl:text>(at);</xsl:text>
          </line>
        </xsl:if>
      </xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$list/collisions/collision[@class = $piece/@class]/collision">
          <xsl:variable name="commands">
            <xsl:for-each select="*">
              <line>
                <xsl:choose>
                  <xsl:when test="self::despawn"><xsl:value-of select="concat($named, '.splice(', $named, '.indexOf(', $each, '), 1);')" /></xsl:when>
                  <xsl:when test="self::become">
                    <xsl:value-of select="concat($each, '.look = ')" />
                    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
                    <xsl:text>;</xsl:text>
                  </xsl:when>
                  <xsl:otherwise><xsl:apply-templates select="." mode="do" /></xsl:otherwise>
                </xsl:choose>
              </line>
            </xsl:for-each>
          </xsl:variable>
          <xsl:variable name="header">
            <xsl:if test="position() &gt; 1">else </xsl:if>
            <xsl:value-of select="concat('if (', $each, '.look === ')" />
            <xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
            <xsl:text>)</xsl:text>
          </xsl:variable>
          <xsl:call-template name="block-lines">
            <xsl:with-param name="header" select="$header" />
            <xsl:with-param name="lines" select="exsl:node-set($commands)/line" />
          </xsl:call-template>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
