<?xml version="1.0" encoding="UTF-8"?>
<!-- shapes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A group whose members are each a <shape>: pieces of several cells. The shapes
     are rows of letters, and a piece has the places it takes, from its top left cell,
     and the block in each. The blocks are what the letters of the map stand for, in
     the lists of the map as any other. A piece answers to keys and timers only on its
     own map: on another it waits, and is only seen.

     A step, a turn or a way in is made only if there is room for all of it. One
     refused is a touch of what is in the way. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="pieced" select="$maps/group[shape]" />
  <!-- what its cells are, in the lists of its map -->
  <xsl:variable name="piece-blocks" select="$pieced/..//group[not(group or shape)]" />
  <xsl:variable name="shape-list"><xsl:apply-templates select="$pieced" mode="called" /></xsl:variable>
  <xsl:variable name="shape-one"><xsl:apply-templates select="$pieced" mode="one" /></xsl:variable>
  <xsl:variable name="shape-home"><xsl:apply-templates select="$pieced/.." mode="called" /></xsl:variable>
  <!-- const piecesInPlay = ... -->
  <xsl:variable name="in-play"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($shape-list, ' in play')" /></xsl:call-template></xsl:variable>

  <xsl:template match="map/group/shape | shape/@name | shape/row | map/group/@told | map/group/@any | map/group/sprite/@char" mode="knows" />
  <xsl:template match="map/group[shape]" mode="knows" priority="4">
    <xsl:choose>
      <xsl:when test="count($pieced) &gt; 1">beside another</xsl:when>
      <xsl:when test="sprite or chain or @char">with a look, a letter or a chain of its own</xsl:when>
      <xsl:when test="..//collisions//collision[not(@edge)]//*[self::despawn or self::through or self::shove or self::merge]">where a touch takes away or moves what is in the way</xsl:when>
      <xsl:when test="..//*[self::group or self::object][not(shape)]/collisions">of what has rules of its own for a touch</xsl:when>
      <xsl:when test="($goes | $asks)[not(ancestor::group[shape])]">beside other things that step</xsl:when>
      <xsl:when test="$laid-again or $trails">on a map that is laid again or has trails</xsl:when>
      <xsl:when test="shape/row[translate(., '.', '') != '' and string-length(translate(normalize-space(.), concat('.', $shape-letters), '')) &gt; 0]">of a letter that nothing is</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="shape-letters"><xsl:for-each select="$pieced/..//@char"><xsl:value-of select="." /></xsl:for-each></xsl:variable>
  <xsl:template match="map/group[shape]/variables/variable[contains(' home places size quarter blocks ', concat(' ', @name, ' '))]" mode="knows" priority="4">named as a field of its own</xsl:template>

  <!-- const shapes = { rod: ['o', 'o', 'o'] }; and what makes one of them -->
  <xsl:template match="map/group[shape]" mode="maker" priority="3">
    <xsl:text>&#10;// The shapes, a letter for each cell of theirs.&#10;const shapes = {&#10;</xsl:text>
    <xsl:for-each select="shape">
      <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: [</xsl:text>
      <xsl:for-each select="row"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select='concat("&apos;", normalize-space(.), "&apos;")' /></xsl:for-each>
      <xsl:text>],&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat('};&#10;&#10;const ', $shape-list, ' = [];&#10;function ')" /><xsl:apply-templates select="." mode="maker-name" />
    <xsl:text>(rows) {&#10;  return {&#10;</xsl:text>
    <xsl:value-of select="concat('    home: ', $shape-home, ',&#10;')" />
    <xsl:text>    // each of its cells: how far across and down from its top left one
    places: rows.flatMap((letters, down) =&gt; [...letters].map((letter, across) =&gt; ({ across, down, letter })))
      .filter(({ letter }) =&gt; letter !== '.'),
    blocks: [],
</xsl:text>
    <xsl:if test="$quarter-turns"><xsl:text>    // it turns in a square of this size, so many quarters by now&#10;    size: Math.max(rows.length, rows[0].length),&#10;    quarter: 0,&#10;</xsl:text></xsl:if>
    <xsl:apply-templates select="variables/variable" mode="number-field"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:apply-templates select="timers" mode="record"><xsl:with-param name="indent" select="'    '" /><xsl:with-param name="it" select="$shape-one" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="record-rules"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:text>  };&#10;}&#10;</xsl:text>
    <xsl:value-of select="concat('&#10;// Those that are where they fall. One that waits on another map does nothing.&#10;function ', $in-play, '() {&#10;  return ', $shape-list, '.filter(', $shape-one, ' =&gt; ', $shape-one, '.map === ', $shape-home, ');&#10;}&#10;')" />
  </xsl:template>

  <!-- What a letter stands for that several share: any of them. -->
  <xsl:template match="map/group[group][@char]" mode="maker-name" priority="2"><xsl:call-template name="camel"><xsl:with-param name="name"><xsl:text>make </xsl:text><xsl:apply-templates select="." mode="own-one" /></xsl:with-param></xsl:call-template></xsl:template>

  <xsl:template name="shape-steps">
    <xsl:variable name="edges" select="$pieced/collisions/collision[@edge]" />
    <xsl:variable name="touches" select="$pieced/collisions/collision[not(@edge)]" />
    <xsl:text>
// What stops a shape from being in these places, counted from a cell of a map: the
// edge, or the first thing there that is not one of its own blocks.
function inTheWay(places, map, column, row, own = []) {
  for (const { across, down } of places) {
    const cell = [column + across, row + down];
    if (!map.rows[cell[1] - 1]?.[cell[0] - 1]) return 'edge';
    const other = inCell(map, ...cell);
    if (other &amp;&amp; !own.includes(other)) return other;
  }
  return undefined;
}

// A shape into a map, its top left cell there and each of its blocks in its place.
function putShape(thing, map, column, row) {
  Object.assign(thing, { map, column, row });
  thing.places.forEach(({ across, down }, i) =&gt; putInCell(thing.blocks[i], map, column + across, row + down));
}

// One more of a shape, its blocks as its letters say, if there is room for it.
function spawnShape(rows, map, column, row) {
</xsl:text>
    <xsl:variable name="drawing" select="$demo and $chances" />
    <xsl:if test="$drawing and $pieced[count(shape) = 1]"><xsl:text>  if (demoPlaying) random(); // one was drawn here as the demo was played&#10;</xsl:text></xsl:if>
    <xsl:value-of select="concat('  const ', $shape-one, ' = ')" /><xsl:apply-templates select="$pieced" mode="maker-name" />
    <xsl:value-of select="concat('(rows);&#10;  if (inTheWay(', $shape-one, '.places, map, column, row)) return false;&#10;  ', $shape-list, '.push(', $shape-one, ');&#10;  ', $shape-one, '.blocks = ', $shape-one, '.places.map(({ letter }) =&gt; ')" />
    <xsl:choose>
      <xsl:when test="$drawing and not($piece-blocks[@any or count(ancestor::group | $any-of) &lt; count(ancestor::group) + count($any-of)])"><xsl:value-of select="concat('{&#10;    if (demoPlaying) random(); // and one here for each&#10;    return ', $shape-home, '.letters[letter]();&#10;  });&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($shape-home, '.letters[letter]());&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('  for (const block of ', $shape-one, '.blocks) ')" />
    <xsl:choose>
      <xsl:when test="$joined"><xsl:value-of select="concat('Object.assign(block, { shape: ', $shape-one, ', mates: ', $shape-one, '.blocks });&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('block.shape = ', $shape-one, ';&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('  putShape(', $shape-one, ', map, column, row);&#10;  return true;&#10;}&#10;')" />
    <xsl:if test="//send[@object = $pieced/@name]">
      <xsl:value-of select="concat('&#10;// The first ', $shape-one, ' of one map onto another, if there is room for it there.&#10;function sendShape(from, into, column, row) {&#10;  const ', $shape-one, ' = ', $shape-list, '.find(each =&gt; each.map === from);&#10;  if (!', $shape-one, ' || inTheWay(', $shape-one, '.places, into, column, row)) return false;&#10;')" />
      <xsl:if test="$goes"><xsl:value-of select="concat('  ', $shape-one, '.direction = undefined;&#10;')" /></xsl:if>
      <xsl:value-of select="concat('  putShape(', $shape-one, ', into, column, row);&#10;  return true;&#10;}&#10;')" />
    </xsl:if>
    <xsl:text>
// How far each way is, across and down.
const ways = { left: [-1, 0], right: [1, 0], up: [0, -1], down: [0, 1] };
</xsl:text>
    <xsl:if test="$edges | $touches"><xsl:text>const sides = { left: 'left', right: 'right', up: 'top', down: 'bottom' };&#10;</xsl:text></xsl:if>
    <xsl:text>
// A step of a whole shape. One that something is in the way of is a touch, and not
// made. Says whether it was.
function takeStep(thing, direction) {
</xsl:text>
    <xsl:if test="$pieced/ancestor-or-self::group/actions/action[slide[not(@class)]/following-sibling::*[self::hop or self::slide]] and //settle"><xsl:text>  if (thing.gone) return false; // it settled at the step before
</xsl:text></xsl:if>
    <xsl:text>  const [across, down] = ways[direction];
  const next = [thing.column + across, thing.row + down];
  const other = inTheWay(thing.places, thing.map, ...next, thing.blocks);
  if (!other) putShape(thing, thing.map, ...next);
</xsl:text>
    <xsl:if test="$edges"><xsl:text>  else if (other === 'edge') thing.atEdge?.(thing, sides[direction]);&#10;</xsl:text></xsl:if>
    <xsl:if test="$touches"><xsl:text>  else </xsl:text><xsl:if test="not($edges)">if (other !== 'edge') </xsl:if><xsl:text>thing.touches?.(thing, other, sides[direction]);&#10;</xsl:text></xsl:if>
    <xsl:text>  return !other;
}
</xsl:text>
    <xsl:call-template name="seeing-shapes" />
  </xsl:template>

  <!-- <spawn object="pieces"><random /><column>4</column><row>1</row></spawn> -->
  <xsl:template match="spawn[@object = //map/group[shape]/@name]" mode="knows" priority="6">
    <xsl:choose>
      <xsl:when test="*[not(self::random or self::member or self::column or self::row)]">with something other than which and where</xsl:when>
      <xsl:when test="not(random or member) or random/*">of no shape</xsl:when>
      <xsl:when test="@into and not(@into = $maps/@name) or not(@into or column)">into what is no map of cells</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="spawn[@object = //map/group[shape]/@name]/@object | spawn[@object = //map/group[shape]/@name]/@into | spawn[@object = //map/group[shape]/@name]/member" mode="knows" priority="6" />
  <!-- spawnShape(shapes.rod, board, 4, 1) -->
  <xsl:template match="spawn[@object = //map/group[shape]/@name]" mode="asked" priority="6">
    <xsl:text>spawnShape(</xsl:text>
    <xsl:choose>
      <xsl:when test="member"><xsl:text>Object.values(shapes)[</xsl:text><xsl:apply-templates select="member" mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:text> - 1]</xsl:text></xsl:when>
      <xsl:when test="$pieced/shape[2]"><xsl:value-of select="concat('Object.values(shapes)[Math.floor(between(0, ', count($pieced/shape), '))]')" /></xsl:when>
      <xsl:otherwise><xsl:text>shapes.</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="$pieced/shape/@name" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:apply-templates select="$maps[@name = current()/@into] | $pieced[not(current()/@into)]/.." mode="called" />
    <xsl:choose>
      <xsl:when test="column"><xsl:apply-templates select="column" mode="told" /><xsl:apply-templates select="row" mode="told" /></xsl:when>
      <xsl:otherwise>, 1, 1</xsl:otherwise>
    </xsl:choose>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="spawn[@object = //map/group[shape]/@name]" mode="do" priority="6"><xsl:apply-templates select="." mode="asked" /><xsl:text>;</xsl:text></xsl:template>

  <!-- sendShape(next, board, 4, 1) -->
  <xsl:template match="send[@object]" mode="knows" priority="6">
    <xsl:choose>
      <xsl:when test="not(@object = $pieced/@name)">of a piece, from map to map</xsl:when>
      <xsl:when test="not(@from = $maps/@name and @into = $maps/@name)">of a shape, but not from map to map</xsl:when>
      <xsl:when test="not(column and row)">into a cell without its column and its row</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="send/@object | send/column | send/row" mode="knows" />
  <xsl:template match="send[@object]" mode="asked" priority="2">
    <xsl:text>sendShape(</xsl:text><xsl:apply-templates select="$maps[@name = current()/@from]" mode="called" /><xsl:text>, </xsl:text><xsl:apply-templates select="$maps[@name = current()/@into]" mode="called" />
    <xsl:for-each select="column | row"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <!-- <marks><landing object="ghost" class="falling" /></marks>: where a shape would
       come down, a mark in each of those cells. -->
  <xsl:template match="object/marks | marks/landing | landing/@object | landing/@class" mode="knows" />
  <xsl:template match="object/marks[*[not(self::landing)] or landing[2]]" mode="knows" priority="2">of more than where a shape lands</xsl:template>
  <xsl:template match="marks/landing" mode="knows" priority="2">
    <xsl:if test="@*[name() != 'object' and name() != 'class']">at some times only</xsl:if>
    <xsl:if test="not(@class = $pieced/@class and @object = $maps/group/@name)">of what is no shape</xsl:if>
  </xsl:template>
  <!-- <joins>: a block looks the way the next of its shape lies. -->
  <xsl:template match="map/group/joins | joins/*[@sprite] | joins/*/@sprite" mode="knows" />
  <xsl:template match="map/group/joins" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(alone and left and right and up and down)">with not a look for each way</xsl:when>
      <xsl:when test="$joined[sprite[not(@name = current()/*/@sprite)]]">of what has other looks besides</xsl:when>
      <xsl:when test="count($joined/ancestor-or-self::group/joins) &gt; 1">beside others</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- Each frame, once all is done. -->
  <xsl:variable name="landing" select="$pieced/ancestor::objects/object/marks/landing" />
  <xsl:template name="shapes-seen">
    <xsl:if test="$landing"><xsl:value-of select="concat('  if (current() === states.', $landing/ancestor::state/@name, ') showLanding();&#10;')" /></xsl:if>
    <xsl:if test="$joined"><xsl:text>  showJoins();&#10;</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="seeing-shapes">
    <xsl:if test="$landing">
      <xsl:variable name="mark" select="$maps/group[@name = $landing/@object]" />
      <xsl:variable name="list"><xsl:apply-templates select="$mark" mode="called" /></xsl:variable>
      <xsl:value-of select="concat('&#10;// Where a ', $shape-one, ' would come down now, a mark in each of the cells.&#10;function showLanding() {&#10;  ', $list, '.length = 0;&#10;  for (const { places, blocks, map, column, row } of ', $in-play, '()) {&#10;    let lowest = row;&#10;    while (!inTheWay(places, map, column, lowest + 1, blocks)) lowest += 1;&#10;    for (const { across, down } of places) putInCell(')" /><xsl:apply-templates select="$mark" mode="maker-name" /><xsl:text>(), </xsl:text><xsl:apply-templates select="$mark/.." mode="called" />
      <xsl:text>, column + across, lowest + down);
  }
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$joined">
      <xsl:variable name="looks" select="$joined/ancestor-or-self::group/joins" />
      <xsl:variable name="one"><xsl:apply-templates select="$looks/.." mode="own-one" /></xsl:variable>
      <xsl:text>
// Each looks the way the one it is joined to lies.
function showJoins() {
  for (const thing of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$joined" /></xsl:call-template><xsl:text>) {
    const { column, row, mates } = thing;
    const mate = mates.find(each =&gt; Math.abs(each.column - column) + Math.abs(each.row - row) === 1);
</xsl:text>
      <xsl:value-of select="concat(&quot;    if (!mate) thing.look = '&quot;, $looks/alone/@sprite, &quot;';&#10;    else if (mate.row === row) thing.look = mate.column &lt; column ? '&quot;, $looks/left/@sprite, &quot;' : '&quot;, $looks/right/@sprite, &quot;';&#10;    else thing.look = mate.row &lt; row ? '&quot;, $looks/up/@sprite, &quot;' : '&quot;, $looks/down/@sprite, &quot;';&#10;  }&#10;}&#10;&quot;)" />
    </xsl:if>
  </xsl:template>

  <!-- <cycle>: the blocks change places in turn. -->
  <xsl:template match="action/cycle | cycle/@direction" mode="knows"><xsl:if test="not($pieced)">of no shape</xsl:if></xsl:template>
  <xsl:template match="cycle" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('cycle(', $it, substring(&quot;, 'backward'&quot;, 1, 12 * (@direction = 'backward')), ');')" /></xsl:template>
  <xsl:template match="cycle" mode="function-of">
    <xsl:variable name="back" select="boolean(//cycle[@direction = 'backward'])" />
    <xsl:text>
// Each block of a shape goes to the place of the next one, the last to the first's</xsl:text><xsl:if test="$back">, or
// all of them the other way</xsl:if><xsl:text>.
function cycle(thing</xsl:text><xsl:if test="$back">, direction</xsl:if><xsl:text>) {
  const { blocks } = thing;
</xsl:text>
    <xsl:if test="$back"><xsl:text>  if (direction === 'backward') blocks.push(blocks.shift());&#10;  else </xsl:text></xsl:if><xsl:if test="not($back)"><xsl:text>  </xsl:text></xsl:if>
    <xsl:text>blocks.unshift(blocks.pop());
  putShape(thing, thing.map, thing.column, thing.row);
}
</xsl:text>
  </xsl:template>

  <!-- <slide> of its own: slideOn(piece, 'down') -->
  <xsl:template match="map/group/actions/action/slide[not(@class)] | map/group/actions/action//slide[not(@class)]" mode="knows"><xsl:if test="not($pieced)">of no shape</xsl:if></xsl:template>
  <xsl:template match="slide[not(@class)]" mode="do" priority="2"><xsl:param name="it" /><xsl:value-of select="concat('while (takeStep(', $it, &quot;, '&quot;, @direction, &quot;'));&quot;)" /></xsl:template>
  <xsl:template match="slide[not(@class)]" mode="function-of" priority="2" />

  <!-- <turn> with nothing in it: a quarter. -->
  <xsl:variable name="quarter-turns" select="$pieced//turn[not(node())]" />
  <xsl:template match="map/group[shape]/actions/action/turn[not(node())]" mode="knows" priority="4"><xsl:if test="$driving">beside what goes on while a key is held</xsl:if></xsl:template>
  <xsl:template match="turn[not(node())]" mode="asked"><xsl:param name="it" /><xsl:value-of select="concat('turn(', $it, &quot;, '&quot;, @direction, &quot;')&quot;)" /></xsl:template>
  <xsl:template match="turn[not(node())]" mode="do" priority="2"><xsl:param name="it" /><xsl:apply-templates select="." mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>;</xsl:text></xsl:template>
  <xsl:template match="turn[not(node())]" mode="function-of" priority="2">
    <xsl:variable name="threes" select="$pieced/shape[row[3] and string-length(normalize-space(row[1])) &lt; 4 or string-length(normalize-space(row[1])) = 3 and not(row[4])]" />
    <xsl:variable name="fours" select="$pieced/shape[row[4] or string-length(normalize-space(row[1])) = 4]" />
    <!-- two cells beside one another -->
    <xsl:variable name="pairs" select="$pieced/shape[string-length(translate(normalize-space(.), '. ', '')) = 2 and count(row) &lt; 3 and string-length(normalize-space(row[1])) &lt; 3]" />
    <xsl:if test="$threes | $fours">
      <xsl:text>
// Where a shape goes as it turns clockwise, by its size and how many quarters it is
// turned already: the first of these that has room, so far across and down.
const kicks = {
</xsl:text>
      <xsl:if test="$threes"><xsl:text>  3: [
    [[0, 0], [-1, 0], [-1, -1], [0, 2], [-1, 2]],
    [[0, 0], [1, 0], [1, 1], [0, -2], [1, -2]],
    [[0, 0], [1, 0], [1, -1], [0, 2], [1, 2]],
    [[0, 0], [-1, 0], [-1, 1], [0, -2], [-1, -2]],
  ],
</xsl:text></xsl:if>
      <xsl:if test="$fours"><xsl:text>  4: [
    [[0, 0], [-2, 0], [1, 0], [-2, 1], [1, -2]],
    [[0, 0], [-1, 0], [2, 0], [-1, -2], [2, 1]],
    [[0, 0], [2, 0], [-1, 0], [2, -1], [-1, 2]],
    [[0, 0], [1, 0], [-2, 0], [1, 2], [-2, -1]],
  ],
</xsl:text></xsl:if>
      <xsl:text>};
</xsl:text>
    </xsl:if>
    <xsl:if test="$pairs">
      <xsl:text>
// Where a pair goes as it turns, by how many quarters it is turned already: about its
// left or bottom block, and one further where there is no room.
const pairKicks = {
  clockwise: [[[-1, -1], [-1, 0]], [[1, 0], [0, 0]], [[0, 0], [0, 1]], [[0, 1], [-1, 1]]],
  counterclockwise: [[[0, -1], [0, 0]], [[1, 1], [0, 1]], [[-1, 0], [-1, 1]], [[0, 0], [-1, 0]]],
};
</xsl:text>
    </xsl:if>
    <xsl:text>
// A shape a quarter round in its square, where it is or, with no room there, a little
// further. Says whether it did.
function turn(thing, direction) {
  const { map, size, quarter, places, blocks } = thing;
  const clockwise = direction === 'clockwise';
  const turned = places.map(({ across, down }) =&gt; (clockwise
    ? { across: size - 1 - down, down: across }
    : { across: down, down: size - 1 - across }));
</xsl:text>
    <xsl:choose>
      <xsl:when test="$pairs and not($threes | $fours)"><xsl:text>  for (const [across, down] of pairKicks[direction][quarter]) {&#10;</xsl:text></xsl:when>
      <xsl:otherwise>
        <xsl:text>  let tries = [[0, 0]];
</xsl:text>
        <xsl:if test="$pairs"><xsl:text>  if (blocks.length === 2 &amp;&amp; size === 2) tries = pairKicks[direction][quarter];&#10;</xsl:text></xsl:if>
        <xsl:text>  if (kicks[size]) {
    // the other way round is the way back
    tries = clockwise ? kicks[size][quarter] : kicks[size][(quarter + 3) % 4].map(([across, down]) =&gt; [-across, -down]);
  }
  for (const [across, down] of tries) {
</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>    const cell = [thing.column + across, thing.row + down];
    if (inTheWay(turned, map, ...cell, blocks)) continue;
    thing.places = turned;
    thing.quarter = (quarter + (clockwise ? 1 : 3)) % 4;
    putShape(thing, map, ...cell);
    return true;
  }
  return false;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
