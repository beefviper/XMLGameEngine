<?xml version="1.0" encoding="UTF-8"?>
<!-- outlines.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- An <outline>: a wall that draws itself (../words/outlines.xsl has it whole). How
     each looks is told once; as the game is drawn, a tile of one is painted by the
     others of it that are beside it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="outlines" select="//objects//sprite/outline" />
  <xsl:variable name="outline-patterns" select="$outlines/bitmap" />
  <xsl:variable name="outline-shapes" select="$outlines/*/bitmap" />

  <xsl:template match="outline/margin | outline/radius | outline/band | band/thickness | band/color | outline/gap | outline/bitmap | outline/width | outline/height
      | outline/alone | outline/end | outline/straight | outline/bend | outline/tee | outline/cross | outline/corner | outline/side | outline/middle
      | outline/*/bitmap" mode="knows" priority="1" />
  <xsl:template match="sprite/outline" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::*[self::object or self::group]/collisions/type">of what is touched where it is drawn</xsl:when>
      <xsl:when test="../../sprite[2]">among other looks</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- outline: outlines.hedges -->
  <xsl:template match="outline" mode="called">
    <xsl:text>outlines.</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="ancestor::*[self::object or self::group][1]/@name" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="outline" mode="looks-like">
    <xsl:text>outline: </xsl:text><xsl:apply-templates select="." mode="called" />
  </xsl:template>

  <xsl:template name="outlines">
    <xsl:if test="$outlines">
      <xsl:text>
// The walls that draw themselves: how far in from the edge of its tiles each is, how
// round, and its bands from there inward, the last with no thickness for the rest.
const outlines = {
</xsl:text>
      <xsl:for-each select="$outlines">
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="ancestor::*[self::object or self::group][1]/@name" /></xsl:call-template>
        <xsl:text>: {&#10;    margin: </xsl:text><xsl:apply-templates select="margin" mode="value" /><xsl:if test="not(margin)">0</xsl:if>
        <xsl:text>,&#10;    radius: </xsl:text><xsl:apply-templates select="radius" mode="value" /><xsl:if test="not(radius)">0</xsl:if>
        <xsl:text>,&#10;    bands: [</xsl:text>
        <xsl:for-each select="band | gap | bitmap">
          <xsl:text>&#10;      { </xsl:text>
          <xsl:choose>
            <xsl:when test="self::gap"><xsl:text>thickness: </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:when>
            <xsl:when test="self::bitmap"><xsl:value-of select="concat('thickness: ', height, ', pattern: ')" /><xsl:apply-templates select="." mode="picture-said"><xsl:with-param name="indent" select="'      '" /></xsl:apply-templates></xsl:when>
            <xsl:otherwise>
              <xsl:if test="thickness"><xsl:text>thickness: </xsl:text><xsl:apply-templates select="thickness" mode="value" /><xsl:text>, </xsl:text></xsl:if>
              <xsl:text>color: </xsl:text><xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">'white'</xsl:if>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:text> },</xsl:text>
        </xsl:for-each>
        <xsl:if test="band | gap | bitmap"><xsl:text>&#10;    </xsl:text></xsl:if><xsl:text>],&#10;</xsl:text>
        <xsl:if test="$outline-shapes">
          <xsl:text>    shapes: {</xsl:text>
          <xsl:for-each select="*/bitmap"><xsl:value-of select="concat('&#10;      ', name(..), ': ')" /><xsl:apply-templates select="." mode="picture-said"><xsl:with-param name="indent" select="'      '" /></xsl:apply-templates>,</xsl:for-each>
          <xsl:if test="*/bitmap"><xsl:text>&#10;    </xsl:text></xsl:if><xsl:text>},&#10;</xsl:text>
        </xsl:if>
        <xsl:text>  },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="outline-drawing">
    <xsl:if test="$outlines">
      <xsl:text>
// The walls in play that draw themselves, and which of the eight tiles round each are
// the same wall: found again only when a wall comes, goes or moves.
let standing = [];
const goesOnFrom = new Map();

function joinWalls(things) {
  const walls = things.filter(({ outline, visible = true }) => outline &amp;&amp; visible);
  const isSame = ({ thing, x, y }, wall) => thing === wall &amp;&amp; x === wall.x &amp;&amp; y === wall.y;
  if (walls.length === standing.length &amp;&amp; standing.every((was, i) => isSame(was, walls[i]))) return;
  standing = walls.map(thing => ({ thing, x: thing.x, y: thing.y }));

  const placeOf = (x, y) => `${Math.round(x)} ${Math.round(y)}`;
  const wallAt = new Map(walls.map(({ outline }) => [outline, new Set()]));
  for (const { outline, x, y } of walls) wallAt.get(outline).add(placeOf(x, y));
  goesOnFrom.clear();
  for (const wall of walls) {
    const { outline, x, y, width, height } = wall;
    goesOnFrom.set(wall, waysRound.map(([across, down]) => wallAt.get(outline).has(placeOf(x + across * width, y + down * height))));
  }
}

// The eight ways round a tile, clockwise from the right.
const waysRound = [[1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1], [0, -1], [1, -1]];

function drawWall(wall) {
  const { outline, x, y, width, height } = wall;
  const goesOn = goesOnFrom.get(wall);
</xsl:text>
      <xsl:if test="$outline-shapes"><xsl:text>  const { picture, quarters } = pictureFor(outline, goesOn);
  if (picture) {
    const painted = picture.painted ??= paint(picture);
    pen.save();
    pen.translate(x + width / 2, y + height / 2);
    pen.rotate(quarters * Math.PI / 2);
    pen.drawImage(painted, -painted.width / 2, -painted.height / 2);
    pen.restore();
    return;
  }
</xsl:text></xsl:if>
      <xsl:text>  const tiles = outline.painted ??= new Map();
  const look = goesOn.join();
  if (!tiles.has(look)) tiles.set(look, paintTile(outline, goesOn, width, height));
  pen.drawImage(tiles.get(look), x, y);
}
</xsl:text>
      <xsl:if test="$outline-shapes"><xsl:text>
// The picture for a tile that goes on so, and the quarters it is turned: each is drawn
// going on to the right, then down, then left. A block's is the thin one's when it has
// none of its own.
function pictureFor({ shapes }, goesOn) {
  const count = [0, 2, 4, 6].filter(way => goesOn[way]).length;
  const opposite = count === 2 &amp;&amp; goesOn[0] === goesOn[4];
  let quarters = 0;
  if (opposite) quarters = goesOn[0] ? 0 : 1;
  else if (count > 0 &amp;&amp; count &lt; 4) quarters = [0, 1, 2, 3].find(turn => goesOn[2 * turn] &amp;&amp; !goesOn[(2 * turn + 6) % 8]);

  const thick = count > 1 &amp;&amp; !opposite &amp;&amp; [0, 2, 4, 6].every(way => goesOn[way + 1] || !goesOn[way] || !goesOn[(way + 2) % 8]);
  const thin = ['alone', 'end', opposite ? 'straight' : 'bend', 'tee', 'cross'][count];
  const block = ['alone', 'end', 'corner', 'side', 'middle'][count];
  return { picture: thick &amp;&amp; shapes[block] || shapes[thin], quarters };
}
</xsl:text></xsl:if>
      <xsl:text>
// A tile of a wall, painted once for each way of going on: four times as big, and then
// shrunk, so that a curve is smooth.
function paintTile(outline, goesOn, width, height) {
  const canvasOf = scale => Object.assign(document.createElement('canvas'), { width: width * scale, height: height * scale });
  const inwardAt = inwardIn(outline, goesOn, width, height);
  const large = canvasOf(4);
  const brush = large.getContext('2d');
  for (let y = 0; y &lt; large.height; ++y) {
    const colorOn = x => colorAt(outline, inwardAt((x + 0.5) / 4, (y + 0.5) / 4));
    for (let x = 0, next = 0; x &lt; large.width; x = next) {
      const color = colorOn(x);
      do ++next; while (next &lt; large.width &amp;&amp; colorOn(next) === color);
      if (!color) continue;
      brush.fillStyle = color;
      brush.fillRect(x, y, next - x, 1);
    }
  }
  const painted = canvasOf(1);
  const shrinking = painted.getContext('2d');
  shrinking.imageSmoothingQuality = 'high';
  shrinking.drawImage(large, 0, 0, width, height);
  return painted;
}

// How far in from the wall's edge a place in a tile is</xsl:text><xsl:if test="$outline-patterns">, and where along it</xsl:if><xsl:text>.
// A corner where the wall ends both ways is round about a middle inside it; one where it
// goes on both ways and not between them, about one outside, so that a bend keeps its
// bands together.
function inwardIn({ margin, radius, bands }, goesOn, width, height) {
  const [right, downRight, down, downLeft, left, upLeft, up, upRight] = goesOn;

  // as round as there is room for, and rounder than the bands are deep
  const deep = bands.reduce((sum, { thickness = 0 }) => sum + thickness, 1);
  const room = Math.min(left || right ? width : width / 2, up || down ? height : height / 2) - margin;
  const outer = radius &amp;&amp; Math.min(Math.max(radius, deep), room);
  const inner = Math.min(radius, margin);
  const corners = [
    { across: left, along: up, between: upLeft },
    { across: right, along: up, between: upRight, fromRight: true },
    { across: right, along: down, between: downRight, fromRight: true, fromBottom: true },
    { across: left, along: down, between: downLeft, fromBottom: true },
  ].filter(({ across, along, between }) => across === along &amp;&amp; !(across &amp;&amp; between))
    .map(corner => corner.across ? { ...corner, round: inner, middle: margin - inner } : { ...corner, round: outer, middle: margin + outer });

  return (x, y) => {
    let found = { depth: Infinity</xsl:text><xsl:if test="$outline-patterns">, along: 0</xsl:if><xsl:text> };
    const look = (depth</xsl:text><xsl:if test="$outline-patterns">, along</xsl:if><xsl:text>) => { if (depth &lt; found.depth) found = { depth</xsl:text><xsl:if test="$outline-patterns">, along</xsl:if><xsl:text> }; };
</xsl:text>
      <xsl:choose>
        <xsl:when test="$outline-patterns"><xsl:text>    if (!up) look(y - margin, x);
    if (!down) look(height - margin - y, x);
    if (!left) look(x - margin, y);
    if (!right) look(width - margin - x, y);
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    if (!up) look(y - margin);
    if (!down) look(height - margin - y);
    if (!left) look(x - margin);
    if (!right) look(width - margin - x);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>
    for (const { across, fromRight, fromBottom, round, middle } of corners) {
      const u = (fromRight ? width - x : x) - middle;
      const v = (fromBottom ? height - y : y) - middle;
      const turning = across ? u > 0 &amp;&amp; v > 0 : u &lt; 0 &amp;&amp; v &lt; 0;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$outline-patterns"><xsl:text>      if (turning) {
        const turned = round * Math.atan2(Math.min(Math.abs(u), Math.abs(v)), Math.max(Math.abs(u), Math.abs(v)));
        const from = middle + (across ? turned : -turned);
        const depth = across ? Math.hypot(u, v) - round : round - Math.hypot(u, v);
        look(depth, Math.abs(v) > Math.abs(u) ? x + (from - middle - u) * (fromRight ? -1 : 1) : y + (from - middle - v) * (fromBottom ? -1 : 1));
      } else if (across) {
        look(Math.max(u, v) - round, v > u ? x : y);
      }
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>      if (turning) look(across ? Math.hypot(u, v) - round : round - Math.hypot(u, v));
      else if (across) look(Math.max(u, v) - round);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>    }
    return found;
  };
}

function colorAt({ bands }, { depth</xsl:text><xsl:if test="$outline-patterns">, along</xsl:if><xsl:text> }) {
  if (depth &lt; 0) return undefined;
  let reached = 0;
  for (const { thickness, color</xsl:text><xsl:if test="$outline-patterns">, pattern</xsl:if><xsl:text> } of bands) {
</xsl:text>
      <xsl:if test="$outline-patterns"><xsl:text>    if (!thickness || depth &lt; reached + thickness) {
      if (!pattern) return color;
      const row = pattern.rows[Math.floor((depth - reached) / pattern.scale)];
      const at = Math.floor(along / pattern.scale) % row.length;
      return pattern.colors[row.at(at)];
    }
</xsl:text></xsl:if>
      <xsl:if test="not($outline-patterns)"><xsl:text>    if (!thickness || depth &lt; reached + thickness) return color;&#10;</xsl:text></xsl:if>
      <xsl:text>    reached += thickness;
  }
  return undefined;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
