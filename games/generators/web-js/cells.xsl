<?xml version="1.0" encoding="UTF-8"?>
<!-- cells.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <map> of <cells />: rows of letters, each letter a thing of the map, which
     stands in a cell and steps from cell to cell. A group of the map is a list
     that grows and shrinks, with a function that makes one more (makeFood). A
     step into a taken cell is a touch, and not made unless the touch takes away
     what was there. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="objects/map[cells] | map/@name | map/tile | tile/width | tile/height | map/position | map/cells[not(* | @*)] | map/row | map[cells]/columns | map[cells]/rows" mode="knows" />
  <xsl:template match="map[cells]/columns[string(number(.)) = 'NaN' or number(.) &gt; 40] | map[cells]/rows[string(number(.)) = 'NaN']" mode="knows" priority="2">worked out</xsl:template>
  <xsl:template match="map/position//centered" mode="knows" priority="2">of a map</xsl:template>
  <xsl:template match="map/row[string-length() != string-length(../row[1])]" mode="knows" priority="2">of another length than the first</xsl:template>
  <xsl:template match="map/object | map/group | map/group/group | map/*/@char | map/group/group/@char | map/group/@number" mode="knows" />
  <xsl:template match="map/object[not(@char)]" mode="knows" priority="2">that stands in no cell</xsl:template>
  <xsl:template match="map/*[not(self::view)]/position | map/*/velocity | map/group/member | map/group/columns | map/group/rows | map/group/padding | map/object/sprite/text" mode="knows" priority="4">in a map's cells</xsl:template>
  <!-- each is told of its map, its cell and how it goes -->
  <xsl:template match="map/*/variables/variable[contains(' map column row links growing direction wait every passes ', concat(' ', @name, ' '))]" mode="knows" priority="3">named as a field of its own</xsl:template>
  <!-- which way it looks at first: nothing written yet asks -->
  <xsl:template match="map/object/facing" mode="knows" />
  <xsl:template match="map/object/chain[@object = ../../group/@name] | map/group/chain[@object = ../@name] | chain/@object" mode="knows" />
  <xsl:template match="map/group/chain[//grow or count(//map//chain) &gt; 1]" mode="knows" priority="2">beside another, or that grows</xsl:template>
  <xsl:variable name="chains" select="$maps//chain" />
  <!-- what its links are: [...heads, ...bodies] -->
  <xsl:template name="chain-kind">
    <xsl:variable name="group" select="$chains[1]/../descendant-or-self::group[@name = $chains[1]/@object]/descendant-or-self::group[not(group)]" />
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$group" /></xsl:call-template>
  </xsl:template>
  <!-- those put back while the game runs -->
  <xsl:variable name="laid-again" select="$maps/*[@name = //reset/@object]" />
  <!-- One a key steps: at once, and on that way until the key is let go. -->
  <xsl:variable name="key-steps" select="$maps//action[move]" />
  <xsl:template match="map//action/move/wait" mode="knows" />
  <xsl:template match="map//action[move]" mode="knows" priority="4"><xsl:if test="*[2] and not(../../shape) or not(@name = $inputs[not(@on)]/trigger/@action)">of a &lt;move&gt; and something else, or by no key</xsl:if></xsl:template>
  <xsl:template match="map//group[not(shape)]/actions/action[move]" mode="knows" priority="5">of a group stepped by a key</xsl:template>
  <!-- another state is played: no key steps it any more -->
  <xsl:template name="steps-end">
    <xsl:if test="$key-steps/ancestor::group[shape]"><xsl:text>  endSteps();&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$key-steps[not(ancestor::group)][generate-id() = generate-id(../action[move][1])]"><xsl:text>  stepNoMore(</xsl:text><xsl:apply-templates select="../.." mode="called" /><xsl:text>);&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <!-- what it leaves in a cell it steps out of -->
  <xsl:template match="map/object/trail | trail/@object[. = ../../../group[not(group)]/@name]" mode="knows" />
  <xsl:variable name="trails" select="$maps//trail" />

  <xsl:variable name="maps" select="(/game/states/objects | /game/states/state/objects)/map[cells]" />
  <!-- <hex />: each row lies half a tile further right than the one above it. -->
  <xsl:template match="map/cells[*][not(@* | *[not(self::hex or self::gap or self::edge)])]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="hex and edge">of hexagons with lines</xsl:when>
      <xsl:when test="$hexes and $maps[not(cells/hex)]">beside a map that has none</xsl:when>
      <xsl:when test="hex and $board-lines">of a board with lines</xsl:when>
      <xsl:when test="(gap | edge)/@char = $maps/*/@char or (gap | edge)/@char = '.'">whose gap is a thing on another map</xsl:when>
      <xsl:when test="$gapped and ($maps[not(cells/gap)]//hop[not(onto)] or $goes)">where things step on another map</xsl:when>
      <xsl:when test="edge and count(.. | $board) != 1">with lines beside the board</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="map/cells/hex | map/cells/gap[not(* or text())] | map/cells/gap/@char | map/cells/edge[count(*) = 1] | map/cells/edge/@char | map/cells/edge/across[not(node())] | map/cells/edge/down[not(node())] | map/cells/edge/falling[not(node())] | map/cells/edge/rising[not(node())]" mode="knows" />
  <!-- <gap char="-" />, <edge char="|">: the letters of the rows where there is no cell -->
  <xsl:variable name="gapped" select="$maps/cells/gap | $maps/cells/edge" />
  <xsl:variable name="hexes" select="boolean($maps/cells/hex)" />
  <xsl:variable name="goes" select="$maps//go | $maps//action/move" />
  <xsl:variable name="asks" select="$maps//hop | $maps//shove | //slide[@class]" />
  <!-- how a step not made ends -->
  <xsl:variable name="refused"><xsl:text>return</xsl:text><xsl:if test="$asks"> false</xsl:if><xsl:text>;</xsl:text></xsl:variable>

  <!-- A group: its list, and what makes one more in it. -->
  <xsl:template match="group" mode="maker">
    <xsl:variable name="list"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:value-of select="concat('&#10;const ', $list, ' = [];&#10;function ')" />
    <xsl:apply-templates select="." mode="maker-name" />
    <!-- words that tell of the one they are of name it -->
    <xsl:variable name="thing"><xsl:choose><xsl:when test="sprite/text"><xsl:apply-templates select="." mode="one" /></xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:value-of select="concat('(', substring('number', 1, 6 * boolean(@number)), substring('look', 1, 4 * boolean(@told)), ') {&#10;  const ', $thing, ' = {&#10;')" />
    <xsl:variable name="met" select="count(. | $met-in-cells) = count($met-in-cells)" />
    <xsl:variable name="outer" select="ancestor-or-self::group[parent::map]" />
    <xsl:if test="$met and //collision[not(@edge)][@object = $outer/@name or @class = $outer/@class]"><xsl:text>    kind: '</xsl:text><xsl:apply-templates select="$outer" mode="kind-name" /><xsl:text>',&#10;</xsl:text></xsl:if>
    <xsl:if test="parent::group"><xsl:value-of select="concat('    list: ', $list, ',&#10;')" /></xsl:if>
    <xsl:apply-templates select="." mode="fields"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:if test="sprite/text or count(. | $resized) = count($resized)"><xsl:value-of select="concat('    place() { putInCell(', $thing, ', ', $thing, '.map, ', $thing, '.column, ', $thing, '.row); },&#10;')" /></xsl:if>
    <xsl:value-of select="concat('  };&#10;  ', $list, '.push(', $thing, ');&#10;', substring('  changed = true;&#10;', 1, 99 * $met), '  return ', $thing, ';&#10;}&#10;')" />
    <xsl:if test="not(following-sibling::group)"><xsl:apply-templates select="parent::group[count(. | $any-of) = count($any-of)]" mode="any-maker" /></xsl:if>
  </xsl:template>
  <!-- One of several kinds, any of them: makeGerm(), and with no list told c: makeHalf. -->
  <xsl:variable name="any-of" select="$maps/group[group][not(group/group)][@char and ..//shape or @name = //spawn[random]/@object]" />
  <xsl:template match="group" mode="any-maker">
    <xsl:text>&#10;// One of these kinds, any of them.&#10;function </xsl:text><xsl:apply-templates select="." mode="maker-name" /><xsl:text>() {&#10;  return [</xsl:text>
    <xsl:for-each select="group"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="maker-name" /></xsl:for-each>
    <xsl:value-of select="concat('][Math.floor(between(0, ', count(group), '))]();&#10;}&#10;')" />
  </xsl:template>
  <!-- stone, or what is no one of several by its name: worm -->
  <xsl:template match="object | group" mode="kind-name">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$one = 'thing'"><xsl:value-of select="@name" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="group" mode="maker-name">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="own-one" /></xsl:variable>
    <xsl:variable name="who">
      <xsl:choose>
        <xsl:when test="$one = 'thing'"><xsl:value-of select="@name" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('make ', $who)" /></xsl:call-template>
  </xsl:template>

  <xsl:template match="map/row" mode="row-of-letters">
    <xsl:param name="indent" select="'    '" />
    <xsl:value-of select="concat($indent, &quot;'&quot;)" />
    <xsl:call-template name="quoted"><xsl:with-param name="text" select="string(.)" /><xsl:with-param name="marks" select="&quot;'\&quot;" /></xsl:call-template>
    <xsl:text>',&#10;</xsl:text>
  </xsl:template>

  <!-- of several kinds, with a list each, that some rule names as one -->
  <xsl:variable name="whole-kinds" select="$maps/group[group[not(group)][2]][not(shape)][@name = //trigger/@object or @class = //trigger/@class or @class = //count/@class or @class = //slide/@class]" />
  <xsl:template match="group" mode="whole-kind">
    <xsl:text>&#10;const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = () => [</xsl:text>
    <xsl:call-template name="listed"><xsl:with-param name="things" select=".//group[not(group)]" /></xsl:call-template>
    <xsl:text>];&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="map" mode="record">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:apply-templates select="$whole-kinds[parent::map[generate-id() = generate-id(current())]]" mode="whole-kind" />
    <xsl:text>&#10;</xsl:text>
    <xsl:if test="generate-id() = generate-id($maps[1])"><xsl:choose>
      <xsl:when test=".//@char"><xsl:text>// A map drawn by its rows, a letter a cell: what each letter stands for, and
// the lists of what is in it.
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>// A map: its cells, and the lists of what lies in them.&#10;</xsl:text></xsl:otherwise>
    </xsl:choose></xsl:if>
    <xsl:text>const </xsl:text><xsl:value-of select="$it" /><xsl:text> = {
  x: </xsl:text><xsl:apply-templates select="position/x" mode="value" /><xsl:if test="not(position/x)">0</xsl:if>
    <xsl:text>, y: </xsl:text><xsl:apply-templates select="position/y" mode="value" /><xsl:if test="not(position/y)">0</xsl:if>
    <xsl:text>,
  tileWidth: </xsl:text><xsl:apply-templates select="tile/width" mode="value" />
    <xsl:text>, tileHeight: </xsl:text><xsl:apply-templates select="tile/height" mode="value"><xsl:with-param name="wrap" select="3 * boolean(cells/height)" /></xsl:apply-templates><xsl:for-each select="cells/height"><xsl:value-of select="concat(' * ', number(.), ', tall: ', number(.))" /></xsl:for-each>
    <xsl:text>,
  rows: </xsl:text>
    <xsl:choose>
      <xsl:when test="rows"><xsl:value-of select="concat('Array(', number(rows), &quot;).fill('&quot;, substring('........................................', 1, columns), &quot;')&quot;)" /></xsl:when>
      <xsl:otherwise>[<xsl:if test="row"><xsl:text>&#10;</xsl:text><xsl:apply-templates select="row" mode="row-of-letters" /><xsl:text>  </xsl:text></xsl:if>]</xsl:otherwise>
    </xsl:choose>
    <xsl:text>,
</xsl:text>
    <xsl:if test=".//@char"><xsl:text>  letters: {
</xsl:text>
    <xsl:for-each select=".//*[@char][self::group or self::object or parent::*[@told]]">
      <xsl:text>    '</xsl:text>
      <xsl:call-template name="quoted"><xsl:with-param name="text" select="string(@char)" /><xsl:with-param name="marks" select="&quot;'\&quot;" /></xsl:call-template>
      <xsl:text>': </xsl:text>
      <xsl:choose>
        <xsl:when test="self::group"><xsl:apply-templates select="." mode="maker-name" /></xsl:when>
        <xsl:when test="self::sprite"><xsl:text>() =&gt; </xsl:text><xsl:apply-templates select=".." mode="maker-name" /><xsl:value-of select="concat(&quot;('&quot;, @name, &quot;')&quot;)" /></xsl:when>
        <xsl:otherwise><xsl:text>() =&gt; </xsl:text><xsl:apply-templates select="." mode="called" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>  },
</xsl:text></xsl:if>
    <xsl:text>  things: [</xsl:text><xsl:call-template name="listed"><xsl:with-param name="things" select="object | .//group[not(group or shape)] | $piece-blocks[not(current()/group or current()/object)]" /><xsl:with-param name="as-lists" select="true()" /></xsl:call-template><xsl:text>],
};
</xsl:text>
    <xsl:if test="group or object">
    <xsl:text>
// </xsl:text><xsl:choose><xsl:when test=".//@char and not(rows)">Everything in it as the rows have it.</xsl:when><xsl:otherwise>Empty, as it starts.</xsl:otherwise></xsl:choose><xsl:text>
function </xsl:text><xsl:apply-templates select="." mode="begin-name" /><xsl:text>() {
</xsl:text>
    <!-- each scene has rows of its own -->
    <xsl:if test="@in">
      <xsl:value-of select="concat('  ', $it, '.rows = ', $scene-one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:apply-templates select=".//group[not(group)]" mode="emptied" />
    <xsl:if test="*[count(. | $laid-again) = count($laid-again)]"><xsl:value-of select="concat('  layOut(', $it, ');&#10;')" /></xsl:if>
    <xsl:if test=".//@char and not(rows) and not(*[count(. | $laid-again) = count($laid-again)])"><xsl:value-of select="concat('  ', $it, '.rows.forEach((letters, row) =&gt; [...letters].forEach((letter, column) =&gt; {&#10;    const thing = ', $it, '.letters[letter]?.();&#10;    if (thing) putInCell(thing, ', $it, ', column + 1, ', substring('row + 1', 1, 7 * not(cells/height)), substring(concat('Math.floor(row / ', number(cells/height), ') + 1'), 1, 99 * boolean(cells/height)), ');&#10;  }));&#10;')" /></xsl:if>
    <xsl:for-each select="object">
      <xsl:variable name="thing"><xsl:apply-templates select="." mode="called" /></xsl:variable>
      <xsl:if test="sprite[2]"><xsl:value-of select="concat('  ', $thing, &quot;.look = '&quot;, sprite[1]/@name, &quot;';&#10;&quot;)" /></xsl:if>
      <xsl:for-each select="variables/variable[.//random or concat(current()/@name, '.', @name) = //*[self::inc or self::dec or self::set]/@variable or @name = ../..//*[self::inc or self::dec or self::set][@who = 'self']/@variable]">
        <xsl:value-of select="concat('  ', $thing, '.')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="actions/action//go"><xsl:value-of select="concat('  ', $thing, '.direction = undefined;&#10;')" /></xsl:if>
      <xsl:if test="actions/action/move"><xsl:value-of select="concat('  stepNoMore(', $thing, ');&#10;')" /></xsl:if>
      <xsl:if test="chain">
        <xsl:value-of select="concat('  ', $thing, '.links = linksOf(', $thing, ', ')" />
        <xsl:apply-templates select="../group[@name = current()/chain/@object]" mode="called" />
        <xsl:value-of select="concat(');&#10;  ', $thing, '.growing = 0;&#10;')" />
      </xsl:if>
    </xsl:for-each>
    <xsl:text>}&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="*[count(. | $laid-again) = count($laid-again)]">
      <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="begin-name" /><xsl:text>() {&#10;</xsl:text>
      <xsl:apply-templates select="descendant-or-self::group[not(group)]" mode="emptied" />
      <xsl:value-of select="concat('  layOut(', $it, &quot;, '&quot;)" />
      <xsl:for-each select=".//@char | @char"><xsl:value-of select="." /></xsl:for-each>
      <xsl:text>');&#10;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- none of them: stones.length = 0; -->
  <xsl:template match="map//group" mode="emptied">
    <xsl:variable name="list"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$gathered and count(. | $met-in-cells) = count($met-in-cells)"><xsl:value-of select="concat('  despawnAll(', $list, ');&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  ', $list, '.length = 0;&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="map" mode="begin-name">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('start ', $it)" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="map[not(group or object)]" mode="begin" priority="2" />
  <xsl:template match="map" mode="begin"><xsl:apply-templates select="." mode="begin-name" /><xsl:text>();&#10;</xsl:text></xsl:template>

  <xsl:template name="gaps">
    <xsl:if test="$gapped"><xsl:text>
// The letters in the rows of a map that are no cells of it: its gaps</xsl:text><xsl:if test="$gapped/self::edge">, and the lines between
// its cells</xsl:if><xsl:text>.
const noCells = '</xsl:text>
      <xsl:for-each select="$gapped[not(@char = ../../preceding-sibling::map/cells/*/@char)][not(@char = preceding-sibling::*/@char)]"><xsl:value-of select="concat(substring('\', 1, @char = '\'), @char)" /></xsl:for-each>
      <xsl:text>';

function isCell(map, column, row) {
  const letter = map.rows[row - 1]?.[column - 1];
  return letter !== undefined &amp;&amp; !noCells.includes(letter);
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="cells">
    <xsl:if test="$maps">
      <xsl:call-template name="tall-cells" />
      <xsl:variable name="touches" select="$maps//collisions/collision[not(@edge)]" />
      <xsl:variable name="edges" select="$maps//collisions/collision[@edge]" />
      <xsl:variable name="throughs" select="$maps//through" />
      <xsl:variable name="grows" select="$maps//grow" />
      <xsl:variable name="frees" select="//spawn/free" />
      <xsl:text>
// A thing into a cell of a map, in the middle of it. Columns and rows are
// counted from 1.
function putInCell(thing, map, column, row) {
  Object.assign(thing, { map, column, row });
</xsl:text>
      <xsl:choose>
        <xsl:when test="$hexes or $gapped"><xsl:text>  const { x, y } = middleOf(map, column, row);
  thing.x = x - thing.width / 2;
  thing.y = y - thing.height / 2;
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  thing.x = map.x + (column - 0.5) * map.tileWidth - thing.width / 2;
  thing.y = map.y + (row - 0.5) * map.tileHeight - thing.height / 2;
</xsl:text></xsl:otherwise>
      </xsl:choose><xsl:if test="$met-in-cells and $newcomers"><xsl:text>  newcomers.add(thing);&#10;</xsl:text></xsl:if><xsl:text>}
</xsl:text>
      <xsl:if test="$hexes or $gapped"><xsl:text>
// </xsl:text><xsl:choose><xsl:when test="$hexes">The cells are hexagons: each row lies half a tile further right than the one above.</xsl:when><xsl:otherwise>The middle of a cell.</xsl:otherwise></xsl:choose><xsl:text>
function middleOf(map, column, row) {
  return {
    x: map.x + (column - 0.5</xsl:text><xsl:if test="$hexes"> + (row - 1) / 2</xsl:if><xsl:text>) * map.tileWidth,
    y: map.y + (row - 0.5) * map.tileHeight,
  };
}
</xsl:text></xsl:if>
      <xsl:if test="not($board)"><xsl:call-template name="gaps" /></xsl:if>
      <xsl:text>
// What is in a cell, if anything.
function inCell(map, column, row</xsl:text><xsl:if test="$chains and $throughs">, but</xsl:if><xsl:text>) {
  return map.things.flat().find(thing =&gt; </xsl:text><xsl:if test="$pieced">thing.map === map &amp;&amp; </xsl:if><xsl:text>thing.column === column &amp;&amp; thing.row === row</xsl:text><xsl:if test="$chains and $throughs"> &amp;&amp; thing !== but</xsl:if><xsl:text>);
}
</xsl:text>
      <xsl:if test="$laid-again">
        <xsl:text>
// Puts in a map what its rows have, or only what some letters stand for.
function layOut(map, only) {
  map.rows.forEach((letters, row) => [...letters].forEach((letter, column) => {
    if (only &amp;&amp; !only.includes(letter)) return;
    const thing = map.letters[letter]?.();
    if (thing) putInCell(thing, map, column + 1, row + 1);
  }));
}
</xsl:text>
      </xsl:if>
      <xsl:if test="//count/here or //trigger/here">
        <xsl:text>
function sameCell(one, other) {
  return one.column === other.column &amp;&amp; one.row === other.row;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="//count[@class]/beside or //trigger/beside">
        <xsl:text>
// Whether one is in the cell so far across and down from another's.
function isAt(one, other, across, down) {
  return one.column === other.column + across &amp;&amp; one.row === other.row + down;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="//count[not(@class)]/beside">
        <xsl:text>
// What is in the cell so far across and down from a thing's, if anything.
function thingAt(thing, across, down) {
  return inCell(thing.map, thing.column + across, thing.row + down);
}
</xsl:text>
      </xsl:if>
      <xsl:if test="//around/straight">
        <xsl:text>
// Whether one is in the next cell to another's, across or down.
function beside(one, other) {
  return Math.abs(one.column - other.column) + Math.abs(one.row - other.row) === 1;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="//around[not(straight)]">
        <xsl:text>
// Whether one is in a cell next to another's, slanting too.
function around(one, other) {
  return Math.max(Math.abs(one.column - other.column), Math.abs(one.row - other.row)) === 1;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$frees">
        <xsl:text>
// The cells with nothing in them</xsl:text><xsl:if test="not($pieced)">, and that nothing is stepping into</xsl:if><xsl:text>.
function freeCells(map</xsl:text><xsl:if test="$frees/below">, below = 0</xsl:if><xsl:text>) {
  const free = [];
  map.rows.forEach((letters, row) =&gt; [...letters].forEach((letter, column) =&gt; {
    const cell = [column + 1, row + 1];
    if (</xsl:text><xsl:if test="$frees/below">row &gt;= below &amp;&amp; </xsl:if><xsl:text>!inCell(map, ...cell)</xsl:text><xsl:if test="not($pieced)"> &amp;&amp; String(cell) !== String(map.steppingInto)</xsl:if><xsl:text>) free.push(cell);
  }));
  return free;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$chains">
        <xsl:text>
// What follows a thing: of a kind, the one beside it, the one beside that, and
// so on to the last.
function linksOf(thing, kind) {
  const links = [];
  for (let end = thing; end;) {
    const { column, row } = end;
    end = kind.find(each =&gt; </xsl:text><xsl:if test="$chains/parent::group">each !== thing &amp;&amp; </xsl:if><xsl:text>!links.includes(each)
      &amp;&amp; Math.abs(each.column - column) + Math.abs(each.row - row) === 1);
    if (end) links.push(end);
  }
  return links;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$pieced"><xsl:call-template name="shape-steps" /></xsl:if>
      <xsl:if test="($goes or $asks) and not($pieced)">
        <xsl:text>
// How far each way is, across and down.
const ways = { left: [-1, 0], right: [1, 0], up: [0, -1], down: [0, 1] };
</xsl:text>
        <xsl:if test="$touches or $edges">
          <xsl:text>const sides = { left: 'left', right: 'right', up: 'top', down: 'bottom' };&#10;</xsl:text>
          <xsl:if test="$touches and not($movable//collision[not(@edge)])"><xsl:text>const opposite = { left: 'right', right: 'left', top: 'bottom', bottom: 'top' };&#10;</xsl:text></xsl:if>
        </xsl:if>
        <xsl:text>
// A step into the next cell</xsl:text><xsl:if test="$gapped">, over what is no cell</xsl:if><xsl:text>.</xsl:text>
        <xsl:choose>
          <xsl:when test="$touches"> Something in it is touched, and the step is made
// only if that took it away.</xsl:when>
          <xsl:otherwise><xsl:if test="$gapped">&#10;//</xsl:if> It is made only if that is empty.</xsl:otherwise>
        </xsl:choose>
        <xsl:if test="$trails"> One that draws a line leaves some of it behind.</xsl:if>
        <xsl:if test="$chains"> What follows comes after, each into the cell of the
// one ahead, so the last one's cell is as good as empty.</xsl:if>
        <xsl:if test="$throughs">&#10;// One that passes goes in all the same.</xsl:if>
        <xsl:if test="$asks"> Says whether it was.</xsl:if>
        <xsl:text>
function takeStep(thing, direction) {
  const { map, column, row } = thing;
  const [across, down] = ways[direction];
  const next = [column + across, row + down];
</xsl:text>
        <xsl:choose>
          <xsl:when test="$gapped"><xsl:text>  while (map.rows[next[1] - 1]?.[next[0] - 1] &amp;&amp; !isCell(map, ...next)) {
    next[0] += across;
    next[1] += down;
  }
  if (!isCell(map, ...next)) </xsl:text></xsl:when>
          <xsl:when test="$tall">  if (!map.rows[(next[1] - 1) * (map.tall ?? 1)]?.[next[0] - 1]) </xsl:when>
          <xsl:otherwise>  if (!map.rows[next[1] - 1]?.[next[0] - 1]) </xsl:otherwise>
        </xsl:choose>
        <xsl:choose>
          <xsl:when test="$edges"><xsl:text>{
    thing.atEdge?.(thing, sides[direction]);
    </xsl:text><xsl:value-of select="$refused" /><xsl:text>
  }
</xsl:text></xsl:when>
          <xsl:otherwise><xsl:value-of select="$refused" /><xsl:text>&#10;</xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:choose>
          <xsl:when test="$chains">
            <xsl:text>  const { links = [] } = thing;
  const last = </xsl:text><xsl:if test="$grows">!thing.growing &amp;&amp; </xsl:if><xsl:text>links[links.length - 1];
</xsl:text><xsl:choose>
              <xsl:when test="$throughs"><xsl:text>  const inTheWay = () =&gt; inCell(map, ...next, last);&#10;</xsl:text></xsl:when>
              <xsl:otherwise><xsl:text>  const inTheWay = () =&gt; {
    const other = inCell(map, ...next);
    return other === last ? undefined : other;
  };
</xsl:text></xsl:otherwise></xsl:choose>
          </xsl:when>
          <xsl:when test="$touches"><xsl:text>  const inTheWay = () =&gt; inCell(map, ...next);&#10;</xsl:text></xsl:when>
        </xsl:choose>
        <xsl:choose>
          <xsl:when test="$touches">
            <xsl:text>  const other = inTheWay();
  if (other) {
</xsl:text>
            <xsl:if test="$frees"><xsl:text>    map.steppingInto = next;&#10;</xsl:text></xsl:if>
            <xsl:if test="$throughs"><xsl:text>    thing.passes = false;&#10;</xsl:text></xsl:if>
            <xsl:text>    thing.touches?.(thing, other, sides[direction]);
    other.touches?.(other, thing, opposite[sides[direction]]);
</xsl:text>
            <xsl:if test="$frees"><xsl:text>    map.steppingInto = undefined;&#10;</xsl:text></xsl:if>
            <xsl:choose>
              <xsl:when test="$throughs"><xsl:text>    if (</xsl:text><xsl:if test="$met-in-cells">thing.gone || </xsl:if><xsl:text>thing.column !== column || thing.row !== row) </xsl:text><xsl:value-of select="$refused" /><xsl:text>
    if (inTheWay() &amp;&amp; !thing.passes) </xsl:text></xsl:when>
              <xsl:otherwise><xsl:text>    if (inCell(map, column, row) !== thing || inTheWay()) </xsl:text></xsl:otherwise>
            </xsl:choose>
            <xsl:value-of select="$refused" /><xsl:text>
  }
</xsl:text>
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('  if (', substring('inTheWay()', 1, 10 * boolean($chains)), substring('inCell(map, ...next)', 1, 20 * not($chains)), ') ')" /><xsl:value-of select="$refused" /><xsl:text>&#10;</xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:text>  putInCell(thing, map, ...next);
</xsl:text>
        <xsl:if test="$trails"><xsl:text>  if (thing.trail &amp;&amp; !inCell(map, column, row)) putInCell(thing.trail(), map, column, row);&#10;</xsl:text></xsl:if>
        <xsl:if test="$chains">
          <xsl:text>  let left = [column, row];
  for (const link of links) {
    const from = [link.column, link.row];
    putInCell(link, map, ...left);
    left = from;
  }
</xsl:text>
          <xsl:if test="$grows">
            <xsl:text>  if (!thing.growing) return</xsl:text><xsl:if test="$asks"> true</xsl:if><xsl:text>;
  thing.growing -= 1;
</xsl:text>
            <xsl:text>  const link = </xsl:text>
            <xsl:choose>
              <xsl:when test="count($chains) &gt; 1">thing.another()</xsl:when>
              <xsl:otherwise><xsl:apply-templates select="$chains/../../group[@name = $chains/@object]" mode="maker-name" />()</xsl:otherwise>
            </xsl:choose>
            <xsl:text>;
  links.push(link);
  putInCell(link, map, ...left);
</xsl:text>
          </xsl:if>
        </xsl:if>
        <xsl:if test="$asks"><xsl:text>  return true;&#10;</xsl:text></xsl:if>
        <xsl:text>}
</xsl:text>
      </xsl:if>
        <xsl:if test="$goes"><xsl:text>
// Those that go take a step each time their wait is over.
function stepAll(seconds) {
  for (const thing of </xsl:text><xsl:if test="$staged">current().</xsl:if><xsl:text>things.flat()) {
    if (!thing.direction</xsl:text><xsl:if test="$met-in-cells or $pieced"> || thing.gone</xsl:if><xsl:text>) continue;
    thing.wait -= seconds;
    while (thing.direction &amp;&amp; thing.wait &lt; 1e-4) {
      thing.wait += thing.every;
      takeStep(thing, thing.direction);
    }
  }
}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
