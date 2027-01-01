<?xml version="1.0" encoding="UTF-8"?>
<!-- views.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <view>s of a <map>, and a <switch> from one to another: only how it is drawn.
     Everything is where it is on the flat map, and the page draws it where the
     view puts that: a thing with "stands" upright at its foot, one that "lies" or
     is "tall" as a picture worked out from its own (layOnGround). What has none
     of these stays where it is. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object | group | member" mode="view-fields">
    <xsl:param name="indent" />
    <xsl:variable name="under"><xsl:apply-templates select="." mode="under-view" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$under = 'tall'"><xsl:value-of select="concat($indent, 'tall: ')" /><xsl:apply-templates select="ancestor-or-self::*[tall][1]/tall" mode="value" /><xsl:text>,&#10;</xsl:text></xsl:when>
      <xsl:when test="$under != ''"><xsl:value-of select="concat($indent, $under, ': true,&#10;')" /></xsl:when>
    </xsl:choose>
    <xsl:if test="$viewed and under[@view]">
      <xsl:value-of select="concat($indent, 'seenFrom: {&#10;')" />
      <xsl:for-each select="under[@view]">
        <xsl:value-of select="concat($indent, '  ', @view, ': { ')" />
        <xsl:apply-templates select="sprite/*" mode="looks-like"><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:apply-templates>
        <xsl:for-each select="sprite/*[width and height]"><xsl:text>, width: </xsl:text><xsl:apply-templates select="width" mode="value" /><xsl:text>, height: </xsl:text><xsl:apply-templates select="height" mode="value" /></xsl:for-each>
        <xsl:text> },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat($indent, '},&#10;')" />
    </xsl:if>
  </xsl:template>

  <xsl:template match="switch" mode="do">
    <xsl:text>switchView(</xsl:text>
    <xsl:choose>
      <xsl:when test="next">view.at + 1</xsl:when>
      <xsl:when test="previous">view.at - 1</xsl:when>
      <xsl:otherwise><xsl:value-of select="count($viewed/view[@name = current()/@view]/preceding-sibling::view)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:for-each select="seconds">, <xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>);</xsl:text>
    <xsl:if test="@view"><xsl:value-of select="concat(' // ', @view)" /></xsl:if>
  </xsl:template>

  <xsl:template name="views">
    <xsl:if test="$viewed">
      <xsl:variable name="map"><xsl:apply-templates select="$viewed" mode="called" /></xsl:variable>
      <xsl:text>
// The ways the map is shown: where on the screen a tile across goes, a tile down and
// a pixel of height.
const views = [
</xsl:text>
      <xsl:for-each select="$viewed/view">
        <xsl:value-of select="concat(&quot;  { name: '&quot;, @name, &quot;', across: [&quot;)" /><xsl:apply-templates select="." mode="view-step"><xsl:with-param name="way" select="'across'" /></xsl:apply-templates>
        <xsl:text>], down: [</xsl:text><xsl:apply-templates select="." mode="view-step"><xsl:with-param name="way" select="'down'" /></xsl:apply-templates>
        <xsl:text>], up: [</xsl:text><xsl:apply-templates select="." mode="view-step"><xsl:with-param name="way" select="'up'" /></xsl:apply-templates>
        <xsl:text>]</xsl:text>
        <xsl:for-each select="position"><xsl:text>, corner: [</xsl:text><xsl:apply-templates select="x" mode="value" />, <xsl:apply-templates select="y" mode="value" /><xsl:text>]</xsl:text></xsl:for-each>
        <xsl:text> },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>];
const view = { at: 0</xsl:text><xsl:if test="$switches">, from: undefined, passed: 0, seconds: 0</xsl:if><xsl:text> };
</xsl:text>
      <xsl:if test="$switches"><xsl:text>
// Another view, round to the first after the last, at once or gliding there.
function switchView(to, seconds = 0) {
  const at = (to + views.length) % views.length;
  if (at === view.at) return;
  Object.assign(view, { at, from: seconds > 0 ? groundSeen() : undefined, passed: 0, seconds });
}
</xsl:text></xsl:if>
      <xsl:text>
// The ground as a view shows it: how far a pixel of it goes on the screen, each way,
// and where its middle is.
const grounds = views.map(({ across, down, up, corner }) => {
  const { x, y, tileWidth, tileHeight, rows } = </xsl:text><xsl:value-of select="$map" /><xsl:text>;
  const [columns, lines] = [rows[0].length, rows.length];
  const ground = {
    across: across.map(far => far / tileWidth), down: down.map(far => far / tileHeight), up,
    middle: [x + columns * tileWidth / 2, y + lines * tileHeight / 2],
  };
  ground.shown = corner ? corner.map((at, axis) => at + (Math.abs(across[axis]) * columns + Math.abs(down[axis]) * lines) / 2) : ground.middle;
  // turned tiles meet at whole pixels, so no line shows between them
  if (across[1] || down[0]) {
    const at = onScreen(ground, x, y);
    ground.shown = ground.shown.map((middle, axis) => middle + Math.round(at[axis]) - at[axis]);
  }
  return ground;
});

</xsl:text>
      <xsl:choose>
        <xsl:when test="$switches"><xsl:text>function groundSeen() {
  const there = grounds[view.at];
  if (!view.from || view.passed >= view.seconds) return there;
  const way = view.passed / view.seconds;
  const share = way * way * (3 - 2 * way); // gently off and gently to a stop
  const between = key => there[key].map((to, axis) => view.from[key][axis] + (to - view.from[key][axis]) * share);
  return { across: between('across'), down: between('down'), up: between('up'), middle: there.middle, shown: between('shown') };
}
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>const groundSeen = () => grounds[view.at];
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>
function onScreen({ across, down, up, middle, shown }, x, y, height = 0) {
  return shown.map((at, axis) => at + across[axis] * (x - middle[0]) + down[axis] * (y - middle[1]) + (up[axis] || (axis &amp;&amp; !up[0] ? -1 : 0)) * height);
}
</xsl:text>
      <xsl:if test="$pointed"><xsl:text>
// The place on the flat map that is seen there.
function onGround({ across, down, middle, shown }, x, y) {
  const [right, below] = [x - shown[0], y - shown[1]];
  const area = across[0] * down[1] - across[1] * down[0];
  return { x: middle[0] + (right * down[1] - below * down[0]) / area, y: middle[1] + (across[0] * below - across[1] * right) / area };
}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- drawing them, beside drawThing -->
  <xsl:template name="drawing-views">
    <xsl:if test="$viewed">
      <xsl:text>
// What is on the map goes where the view puts its place. What lies on the ground is
// under all that stands there, and of that the nearer covers the further.
function drawSeen(things) {
  const isOnMap = ({ lies, tall, stands }) => lies || tall || stands;
  const first = things.findIndex(isOnMap);
  if (first &lt; 0) {
    things.forEach(drawThing);
    return;
  }
  const ground = groundSeen();
  const isFlat = ground.up.every(far => !far);
  const nearness = ({ x, y, width, height }) => {
    const at = onScreen(ground, x + width / 2, y + height / 2);
    return at[1] - at[0] * ground.up[0] / 1024;
  };
  things.slice(0, first).forEach(drawThing);
  const onMap = things.slice(first).filter(isOnMap);
  const standing = onMap.filter(({ lies }) => !lies);
  if (!isFlat) standing.sort((a, b) => nearness(a) - nearness(b));
</xsl:text>
      <xsl:if test="$laid-down[self::lies]"><xsl:text>  for (const thing of onMap) if (thing.lies) layOnGround(thing, ground);&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$laid-down[self::tall]"><xsl:text>  for (const thing of standing) {
    if (thing.tall) layOnGround(thing, ground);
    else standOnGround(thing, ground);
  }
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  for (const thing of standing) standOnGround(thing, ground);&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  things.slice(first).filter(thing => !isOnMap(thing)).forEach(drawThing);
}

// Upright, its foot where the view puts it.
function standOnGround(thing, ground) {
  const { x, y, width, height } = thing;
  const [footX, footY] = onScreen(ground, x + width / 2, y + height / 2</xsl:text>
      <xsl:if test="$aloft or $arched">, <xsl:if test="$aloft">(thing.altitude ?? 0)</xsl:if><xsl:if test="$aloft and $arched"> + </xsl:if><xsl:if test="$arched">(thing.lift ?? 0)</xsl:if></xsl:if>
      <xsl:text>);
  const shown = { ...thing</xsl:text><xsl:if test="$under-view">, ...thing.seenFrom?.[views[view.at].name]</xsl:if><xsl:if test="$aloft">, altitude: 0</xsl:if><xsl:if test="$arched">, lift: 0</xsl:if><xsl:text> };
  drawThing({ ...shown, x: footX - shown.width / 2, y: footY + height / 2 * ground.down[1] - shown.height });
}
</xsl:text>
      <xsl:if test="$laid-down">
        <xsl:text>
// A picture on the ground, or stood up so many pixels with the picture as its top and
// its sides darker. Each is worked out once for a view and a place within a pixel.
const flatPictures = new Map();
function layOnGround(thing, ground) {
</xsl:text>
        <xsl:if test="$hides"><xsl:text>  if (!thing.visible</xsl:text><xsl:if test="$unseen"> || thing.unseen</xsl:if><xsl:text>) return;&#10;</xsl:text></xsl:if>
        <xsl:text>  const { width, height, tall = 0 } = thing;
  const looks = </xsl:text><xsl:choose><xsl:when test="$shown-pictures">thing.picture ?? `${thing.color} ${thing.round} ${width} ${height}`</xsl:when><xsl:otherwise>`${thing.color} ${thing.round} ${width} ${height}`</xsl:otherwise></xsl:choose><xsl:text>;
  if (!flatPictures.has(looks)) flatPictures.set(looks, { pixels: pixelsOf(thing), laid: new Map() });
  const flat = flatPictures.get(looks);
  if (flat.ground !== ground) Object.assign(flat, { ground, laid: new Map() });

  const at = onScreen(ground, thing.x, thing.y</xsl:text><xsl:if test="$aloft">, thing.altitude</xsl:if><xsl:text>);
  const parts = at.map(place => Math.round((place - Math.floor(place)) * 8) / 8);
  const key = `${parts} ${tall}`;
  if (!flat.laid.has(key)) flat.laid.set(key, layPicture(flat.pixels, width, height, tall, parts, ground));
  const { picture, corner } = flat.laid.get(key);
  pen.drawImage(picture, Math.floor(at[0]) + corner[0], Math.floor(at[1]) + corner[1]);
}

function pixelsOf({ </xsl:text><xsl:if test="$shown-pictures">picture, </xsl:if><xsl:text>color, round, width, height }) {
  const flat = </xsl:text><xsl:if test="$shown-pictures">picture ? paint(picture) : </xsl:if><xsl:text>Object.assign(document.createElement('canvas'), { width, height });
  const brush = flat.getContext('2d');
  if (</xsl:text><xsl:if test="$shown-pictures">!picture</xsl:if><xsl:if test="not($shown-pictures)">color</xsl:if><xsl:text>) {
    brush.fillStyle = color;
    if (round) {
      brush.arc(width / 2, height / 2, width / 2, 0, 2 * Math.PI);
      brush.fill();
    } else {
      brush.fillRect(0, 0, width, height);
    }
  }
  return brush.getImageData(0, 0, flat.width, flat.height);
}

// For each pixel of the screen, the line that goes up through the ground there: the
// highest place where it is in the picture is what is seen.
function layPicture({ width: columns, height: lines, data }, width, height, tall, [partX, partY], { across, down, up }) {
  const corners = [0, width].flatMap(x => [0, height].flatMap(y => [0, tall].map(high =>
    [0, 1].map(axis => [partX, partY][axis] + across[axis] * x + down[axis] * y + up[axis] * high))));
  const corner = [0, 1].map(axis => Math.floor(Math.min(...corners.map(at => at[axis]))));
  const [wide, deep] = [0, 1].map(axis => Math.max(1, Math.ceil(Math.max(...corners.map(at => at[axis]))) - corner[axis]));
  const picture = Object.assign(document.createElement('canvas'), { width: wide, height: deep });
  const brush = picture.getContext('2d');
  const made = brush.createImageData(wide, deep);

  // how far on the picture a pixel across the screen goes, one down it, and one of height
  // at the same place of the screen
  const area = (across[0] * down[1] - across[1] * down[0]) || Infinity;
  const [rightX, belowX] = [down[1] / area * columns / width, -down[0] / area * columns / width];
  const [rightY, belowY] = [-across[1] / area * lines / height, across[0] / area * lines / height];
  const top = up.some(Boolean) ? tall : 0;
  const risingX = -(rightX * up[0] + belowX * up[1]);
  const risingY = -(rightY * up[0] + belowY * up[1]);
  const step = 0.5 / Math.max(0.5, Math.abs(risingX), Math.abs(risingY));
  const [overX, overY] = [columns / width / 16, lines / height / 16]; // so that tiles leave no gap
  const isThere = (x, y) => x >= 0 &amp;&amp; y >= 0 &amp;&amp; x &lt; columns &amp;&amp; y &lt; lines &amp;&amp; data[4 * (y * columns + x) + 3] > 127;
  // how much higher the line leaves the picture that way
  const toEdge = (speed, place, x, y, aside, ahead) => {
    if (Math.abs(speed) &lt; 0.0001) return Infinity;
    const way = Math.sign(speed);
    for (let away = 1; away &lt;= 4; ++away) {
      if (!isThere(x + aside * way * away, y + ahead * way * away)) return ((speed > 0 ? 1 - place : place) + away - 1) / Math.abs(speed);
    }
    return Infinity;
  };
  for (let row = 0, to = 0; row &lt; deep; ++row) {
    for (let column = 0; column &lt; wide; ++column, to += 4) {
      const [right, below] = [corner[0] + column + 0.5 - partX, corner[1] + row + 0.5 - partY];
      const startX = rightX * right + belowX * below;
      const startY = rightY * right + belowY * below;
      let lowest = 0;
      let highest = top;
      if (Math.abs(risingX) > 0.0001) {
        const one = (-overX - startX) / risingX;
        const other = (columns + overX - startX) / risingX;
        lowest = Math.max(lowest, Math.min(one, other));
        highest = Math.min(highest, Math.max(one, other));
      } else if (startX &lt; -overX || startX >= columns + overX) continue;
      if (Math.abs(risingY) > 0.0001) {
        const one = (-overY - startY) / risingY;
        const other = (lines + overY - startY) / risingY;
        lowest = Math.max(lowest, Math.min(one, other));
        highest = Math.min(highest, Math.max(one, other));
      } else if (startY &lt; -overY || startY >= lines + overY) continue;

      for (let high = highest; high >= lowest; high = high > lowest ? Math.max(high - step, lowest) : -1) {
        const placeX = Math.min(Math.max(startX + risingX * high, 0), columns - 0.0001);
        const placeY = Math.min(Math.max(startY + risingY * high, 0), lines - 0.0001);
        const x = Math.floor(placeX);
        const y = Math.floor(placeY);
        if (!isThere(x, y)) continue;
        const isFront = high &lt; top &amp;&amp; toEdge(risingY, placeY - y, x, y, 0, 1) &lt;= toEdge(risingX, placeX - x, x, y, 1, 0);
        const light = high >= top ? 1 : isFront ? 0.5625 : 0.40625;
        const from = 4 * (y * columns + x);
        for (let channel = 0; channel &lt; 3; ++channel) made.data[to + channel] = data[from + channel] * light;
        made.data[to + 3] = data[from + 3];
        break;
      }
    }
  }
  brush.putImageData(made, 0, 0);
  return { picture, corner };
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
