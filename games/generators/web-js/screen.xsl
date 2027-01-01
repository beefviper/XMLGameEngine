<?xml version="1.0" encoding="UTF-8"?>
<!-- screen.xsl
     XML Game Engine
     author: beefviper
     date: Jan 1, 2027 -->
<!-- <screen method="whole|changed|lines">: the page notes what its pen is asked for each
     thing, and then draws the frame from the notes. <most>: so many on a line of pixels. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/screen | screen/@method | screen/most | screen/flicker" mode="knows" />
  <xsl:template match="screen/most[not(@class)]" mode="knows">
    <xsl:if test="$kinds[not(ancestor::map)][(sprite | member/sprite | ancestor::group/sprite)/text][(sprite | member/sprite | ancestor::group/sprite)[not(text)]]">of everything, where one thing is a text at times</xsl:if>
  </xsl:template>
  <xsl:template match="screen/most/@class" mode="knows">
    <xsl:if test="not($kinds/ancestor-or-self::*[@class][1]/@class = current())">of a class nothing has</xsl:if>
  </xsl:template>

  <xsl:variable name="screen" select="/game/screen[@method and @method != 'hardware']" />
  <xsl:variable name="most-on-line" select="$screen/most" />

  <xsl:template name="pen">
    <xsl:choose>
      <xsl:when test="$screen">
        <xsl:text>const screenPen = canvas.getContext('2d');
</xsl:text>
        <xsl:if test="$squared"><xsl:text>screenPen.imageSmoothingEnabled = false;&#10;</xsl:text></xsl:if>
        <xsl:text>
// What everything is drawn with only notes what it is asked for, stroke by stroke,
// and how far that reaches. The frame is drawn from the notes.
const pen = new Proxy(screenPen, {
  get: (real, name) => typeof real[name] !== 'function' ? real[name]
    : name === 'measureText' ? words => real.measureText(words)
    : (...given) => note(name, given),
  set(real, name, value) {
    real[name] = value;
    sketch.strokes.push([name, value]);
    return true;
  },
});

const reaches = {
  fillRect: (x, y, width, height) => [x, y, width, height],
  clearRect: (x, y, width, height) => [x, y, width, height],
  drawImage: (image, ...at) => at.length > 4 ? at.slice(4) : [at[0], at[1], at[2] ?? image.width, at[3] ?? image.height],
  arc: (x, y, radius) => [x - radius, y - radius, 2 * radius, 2 * radius],
  moveTo: (x, y) => [x - screenPen.lineWidth, y - screenPen.lineWidth, 2 * screenPen.lineWidth, 2 * screenPen.lineWidth],
  lineTo: (x, y) => reaches.moveTo(x, y),
  fillText(words, x, y) {
    const ink = screenPen.measureText(words);
    return [x - ink.actualBoundingBoxLeft - 1, y - ink.actualBoundingBoxAscent - 1,
      ink.actualBoundingBoxLeft + ink.actualBoundingBoxRight + 2, ink.actualBoundingBoxAscent + ink.actualBoundingBoxDescent + 2];
  },
};

let sketch;
function note(name, given) {
  sketch.strokes.push([name, ...given]);
  if (['save', 'restore', 'translate', 'rotate', 'scale'].includes(name)) screenPen[name](...given);
  if (!reaches[name]) return;
  const [x, y, width, height] = reaches[name](...given);
  const turned = screenPen.getTransform();
  for (const [across, down] of [[x, y], [x + width, y], [x, y + height], [x + width, y + height]]) {
    const at = turned.transformPoint({ x: across, y: down });
    sketch.left = Math.max(0, Math.min(sketch.left, Math.floor(at.x)));
    sketch.top = Math.max(0, Math.min(sketch.top, Math.floor(at.y)));
    sketch.right = Math.min(windowWidth, Math.max(sketch.right, Math.ceil(at.x)));
    sketch.bottom = Math.min(windowHeight, Math.max(sketch.bottom, Math.ceil(at.y)));
  }
}

// The frame as noted so far, from the back: the background, then each thing that shows.
let sketches = [];
function sketchOf(thing, drawIt) {
  sketch = { thing, strokes: [], left: Infinity, top: Infinity, right: -Infinity, bottom: -Infinity };
  drawIt(thing);
  if (sketch.left &lt; sketch.right &amp;&amp; sketch.top &lt; sketch.bottom) sketches.push(sketch);
}

const overlap = (one, other) => one.left &lt; other.right &amp;&amp; other.left &lt; one.right &amp;&amp; one.top &lt; other.bottom &amp;&amp; other.top &lt; one.bottom;

// Everything again, but only what falls in these parts of the screen.
function redraw(parts) {
  within(parts, () => {
    for (const each of sketches) {
      if (!parts.some(part => overlap(each, part))) continue;
      </xsl:text>
        <xsl:choose>
          <xsl:when test="$most-on-line"><xsl:text>if (each.rows) within(rowsShown(each), () => repeat(each.strokes));
      else repeat(each.strokes);</xsl:text></xsl:when>
          <xsl:otherwise>repeat(each.strokes);</xsl:otherwise>
        </xsl:choose>
        <xsl:text>
    }
  });
}

function within(parts, drawThem) {
  screenPen.save();
  screenPen.beginPath();
  for (const { left, top, right, bottom } of parts) screenPen.rect(left, top, right - left, bottom - top);
  screenPen.clip();
  drawThem();
  screenPen.restore();
}

function repeat(strokes) {
  for (const [name, ...given] of strokes) {
    if (typeof screenPen[name] === 'function') screenPen[name](...given);
    else screenPen[name] = given[0];
  }
}
</xsl:text>
        <xsl:if test="$most-on-line"><xsl:call-template name="most-on-line" /></xsl:if>
        <xsl:apply-templates select="$screen" mode="show-frame" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>const pen = canvas.getContext('2d');
</xsl:text>
        <xsl:if test="$squared"><xsl:text>pen.imageSmoothingEnabled = false;&#10;</xsl:text></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="most-on-line">
    <xsl:text>
// So many of these are drawn on any one line of pixels: one past that is left off the
// line, and is back on the next with room.
const limits = [
</xsl:text>
    <xsl:for-each select="$most-on-line[not(@class)] | $most-on-line[@class]">
      <xsl:sort select="boolean(@class)" />
      <xsl:text>  { most: () => </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>, things: () => </xsl:text>
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[current()/@class and ancestor-or-self::*[@class][1]/@class = current()/@class
          or not(current()/@class) and not(ancestor::map) and (sprite | member/sprite | ancestor::group/sprite)[not(text)]]" /></xsl:call-template>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>];
</xsl:text>
    <xsl:if test="$screen/flicker"><xsl:text>
// Those left out take turns: the one longest without all its lines is first to have them.
const shownWhole = new WeakMap();
let showings = 0;
</xsl:text></xsl:if>
    <xsl:text>
function leaveOut() {
  const limitOf = new Map(limits.flatMap(limit => limit.things().map(thing => [thing, limit])));
  const onLine = new Map(limits.map(limit => [limit, new Array(windowHeight).fill(0)]));
  const most = new Map(limits.map(limit => [limit, limit.most()]));
  const counted = sketches.filter(each => limitOf.has(each.thing));
</xsl:text>
    <xsl:if test="$screen/flicker"><xsl:text>  counted.sort((a, b) => (shownWhole.get(a.thing) ?? 0) - (shownWhole.get(b.thing) ?? 0));&#10;</xsl:text></xsl:if>
    <xsl:text>  for (const each of counted) {
    const limit = limitOf.get(each.thing);
    const lines = onLine.get(limit);
    each.rows = [];
    for (let y = each.top; y &lt; each.bottom; y++) {
      const hasRoom = lines[y] &lt; most.get(limit);
      if (hasRoom) lines[y]++;
      each.rows.push(hasRoom);
    }
</xsl:text>
    <xsl:if test="$screen/flicker"><xsl:text>    if (each.rows.every(Boolean)) shownWhole.set(each.thing, ++showings);&#10;</xsl:text></xsl:if>
    <xsl:text>  }
}

const rowsShown = ({ rows, left, top, right }) => rows.flatMap((isShown, row) => isShown ? [{ left, top: top + row, right, bottom: top + row + 1 }] : []);
</xsl:text>
  </xsl:template>

  <xsl:template name="leaving-out"><xsl:if test="$most-on-line"><xsl:text>  leaveOut();&#10;</xsl:text></xsl:if></xsl:template>

  <xsl:template match="screen[@method = 'whole']" mode="show-frame">
    <xsl:text>
// The whole screen is drawn again.
function showFrame() {
</xsl:text>
    <xsl:call-template name="leaving-out" />
    <xsl:text>  redraw([{ left: 0, top: 0, right: windowWidth, bottom: windowHeight }]);
  sketches = [];
}
</xsl:text>
  </xsl:template>

  <xsl:template match="screen[@method = 'lines']" mode="show-frame">
    <xsl:text>
// From the top, a line of the screen at a time.
function showFrame() {
</xsl:text>
    <xsl:call-template name="leaving-out" />
    <xsl:text>  for (let top = 0; top &lt; windowHeight; top++) redraw([{ left: 0, top, right: windowWidth, bottom: top + 1 }]);
  sketches = [];
}
</xsl:text>
  </xsl:template>

  <xsl:template match="screen[@method = 'changed']" mode="show-frame">
    <xsl:text>
// The frame before is still there: only where something came, went, moved or looks
// different is drawn again.
let sketchesBefore = [];
function showFrame() {
</xsl:text>
    <xsl:call-template name="leaving-out" />
    <xsl:text>  const changed = changesSince(sketchesBefore);
  if (changed.length) redraw(changed);
  sketchesBefore = sketches;
  sketches = [];
}

function changesSince(before) {
  const gone = new Map(before.map((each, place) => [each.thing, { each, place }]));
  const changed = [];
  let furthest = 0;
  for (const now of sketches) {
    const found = gone.get(now.thing);
    gone.delete(now.thing);
    if (found &amp;&amp; found.place >= furthest &amp;&amp; looksSame(found.each, now)) furthest = found.place;
    else changed.push(now, ...(found ? [found.each] : []));
  }
  return [...changed, ...[...gone.values()].map(({ each }) => each)];
}

const isSame = (some, others) => some.length === others.length &amp;&amp; some.every((each, index) => each === others[index]);
const looksSame = (one, other) => one.strokes.length === other.strokes.length &amp;&amp; one.strokes.every((stroke, index) => isSame(stroke, other.strokes[index]))</xsl:text>
    <xsl:if test="$most-on-line"><xsl:text>
  &amp;&amp; isSame(one.rows ?? [], other.rows ?? [])</xsl:text></xsl:if>
    <xsl:text>;
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
