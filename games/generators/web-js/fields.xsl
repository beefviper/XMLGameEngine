<?xml version="1.0" encoding="UTF-8"?>
<!-- fields.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A <field>: open at first, claimed a part at a time by lines drawn across it. What
     <rides> it keeps to its lines, by the keys held or going by itself, and with
     <draws /> goes off them into the open part, drawing one. A line closed at the
     edge cuts the open part in two; the side with less in it is claimed. What is
     loose in it, with a rule for it, is kept inside the open part. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="fields" select="$kinds[field]" />
  <xsl:variable name="line-riders" select="$kinds[rides]" />
  <xsl:variable name="line-steered" select="$line-riders[actions/action/move]" />
  <xsl:variable name="line-goers" select="$line-riders[.//hunt or .//wander]" />
  <xsl:variable name="fuses" select="$line-riders[rides/fuse]" />

  <xsl:template match="object/field" mode="knows">
    <xsl:choose>
      <xsl:when test="not(../sprite/rectangle) or ../sprite[2]">of what is no rectangle</xsl:when>
      <xsl:when test="../collisions">of a thing with rules of its own for what it meets</xsl:when>
      <xsl:when test="not($line-riders[rides/@object = current()/../@name]/rides/draws)">that nothing draws in</xsl:when>
      <xsl:when test="$maps">beside a map of cells</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="field/claimed | field/lines | field/drawing | field/fuse" mode="knows" />
  <xsl:template match="object/rides" mode="knows">
    <xsl:choose>
      <xsl:when test="not(@object = $fields/@name)">of a field that is not there</xsl:when>
      <xsl:when test="../maze">of what walks a map</xsl:when>
      <xsl:when test="..//go">of what is told to &lt;go&gt;</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="rides/@object | rides/draws | rides/fuse" mode="knows" />
  <xsl:template match="object[field or rides]/variables/variable[contains(' open parts claimed colors riders loose rides line lineAt going walk wants corner owed burnt fused fuse drawing ', concat(' ', @name, ' '))]" mode="knows" priority="2">that the page has another use for</xsl:template>

  <!-- the numbers of theirs a rule can ask for -->
  <xsl:template match="condition/@variable[. = 'claimed' or . = 'drawing' or . = 'fused']" mode="of-lines">
    <xsl:variable name="whose" select="$kinds[@name = current()/../@object] | (current()/ancestor::object)[not(current()/../@object)][1]" />
    <xsl:value-of select="boolean(. = 'claimed' and $whose/field or . = 'drawing' and $whose/rides/draws or . = 'fused' and $whose/rides/fuse)" />
  </xsl:template>

  <xsl:template match="object | group" mode="line-fields">
    <xsl:param name="indent" />
    <xsl:if test="field">
      <xsl:value-of select="concat($indent, 'open: [], // the corners of the part still open, in pixels from its top left&#10;')" />
      <xsl:value-of select="concat($indent, 'parts: [], // and of each part claimed&#10;', $indent, 'claimed: 0, // in hundredths&#10;')" />
      <xsl:value-of select="concat($indent, 'colors: { claimed: ')" /><xsl:apply-templates select="field/claimed" mode="color" />
      <xsl:text>, lines: </xsl:text><xsl:apply-templates select="field/lines" mode="color" />
      <xsl:text>, drawing: </xsl:text><xsl:apply-templates select="(field/lines | field/drawing)[last()]" mode="color" />
      <xsl:if test="$fuses"><xsl:text>, fuse: </xsl:text><xsl:apply-templates select="(field/lines | field/drawing | field/fuse)[last()]" mode="color" /></xsl:if>
      <xsl:value-of select="concat(' },&#10;', $indent, 'riders: () =&gt; ')" />
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$line-riders[rides/@object = current()/@name]" /></xsl:call-template>
      <xsl:value-of select="concat(',&#10;', $indent, 'drawers: () =&gt; ')" />
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$line-riders[rides/draws][rides/@object = current()/@name]" /></xsl:call-template>
      <xsl:value-of select="concat(',&#10;', $indent, 'loose: () =&gt; ')" />
      <xsl:variable name="class" select="ancestor-or-self::*[@class][1]/@class" />
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[not(rides or field)][ancestor-or-self::*/collisions//collision[@object = current()/@name or @class = $class]]" /></xsl:call-template>
      <xsl:text>,&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="rides">
      <xsl:if test="actions/action/move"><xsl:value-of select="concat($indent, 'wants: {}, // how fast the keys send it, by the way&#10;')" /></xsl:if>
      <xsl:if test=".//hunt or .//wander"><xsl:value-of select="concat($indent, 'walk: undefined,&#10;')" /></xsl:if>
    </xsl:if>
    <xsl:if test="rides/draws">
      <xsl:value-of select="concat($indent, 'line: [], // the corners of the one it is drawing, up to where it is&#10;')" />
      <xsl:value-of select="concat($indent, 'get drawing() { return Number(this.line.length > 0); },&#10;')" />
      <xsl:if test="rides/fuse"><xsl:value-of select="concat($indent, 'fuse: ')" /><xsl:apply-templates select="rides/fuse" mode="value" /><xsl:text>, burnt: 0, fused: 0,&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template match="object | member | group" mode="line-back">
    <xsl:param name="it" />
    <xsl:if test="field"><xsl:value-of select="concat('  layOut(', $it, ');&#10;')" /></xsl:if>
    <xsl:if test="rides"><xsl:value-of select="concat(substring(concat('  stopDrawing(', $it, ');&#10;'), 1, 100 * boolean(rides/draws)), '  ', $it, '.going = undefined;&#10;')" /></xsl:if>
    <xsl:if test="rides and actions/action/move"><xsl:value-of select="concat('  ', $it, '.wants = {};&#10;  ', $it, '.corner = undefined;&#10;')" /></xsl:if>
    <xsl:if test="rides and (.//hunt or .//wander)"><xsl:value-of select="concat('  ', $it, '.walk = undefined;&#10;')" /></xsl:if>
  </xsl:template>

  <!-- if (['KeyA', ...].includes(key)) { marker.wants = {}; if (held.has('KeyA')) markerLeft(marker); ... } -->
  <xsl:template match="object[rides]" mode="steer" priority="2">
    <xsl:param name="among" />
    <xsl:param name="one-way" />
    <xsl:variable name="it" select="." />
    <xsl:variable name="triggers" select="$among[@object = $it/@name][@action = $it/actions/action[move]/@name]" />
    <xsl:if test="$triggers and $one-way = 'left'">
      <xsl:variable name="called"><xsl:apply-templates select="." mode="called" /></xsl:variable>
      <xsl:text>  if ([</xsl:text><xsl:call-template name="key-list"><xsl:with-param name="triggers" select="$triggers" /></xsl:call-template>
      <xsl:value-of select="concat('].includes(key)) {&#10;    ', $called, '.wants = {};&#10;')" />
      <xsl:for-each select="$triggers">
        <xsl:text>    if (</xsl:text>
        <xsl:for-each select="../@button | ../button">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:text>held.has('</xsl:text><xsl:apply-templates select="." mode="key-code" /><xsl:text>')</xsl:text>
        </xsl:for-each>
        <xsl:text>) </xsl:text><xsl:apply-templates select="." mode="do"><xsl:with-param name="object" select="$it" /><xsl:with-param name="steering" select="true()" /></xsl:apply-templates><xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>  }&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object[rides]/actions/action/move" mode="do" priority="3">
    <xsl:param name="it" />
    <xsl:value-of select="concat($it, '.wants.', @direction, ' = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:template name="fields">
    <xsl:if test="$fields">
      <xsl:text>
// Fields: a line goes across or down, from corner to corner, as the box of the places
// on it; all are counted in pixels from the field's top left.
</xsl:text>
      <xsl:if test="not($walkers)">
        <xsl:text>const ways = { up: [0, -1], left: [-1, 0], down: [0, 1], right: [1, 0] };
const back = { up: 'down', left: 'right', down: 'up', right: 'left' };
</xsl:text>
        <xsl:if test="$line-riders/heading"><xsl:text>const headings = { up: 0, right: 90, down: 180, left: 270 };&#10;</xsl:text></xsl:if>
      </xsl:if>
      <xsl:text>
function lineBetween(from, to) {
  return {
    left: Math.min(from.x, to.x),
    right: Math.max(from.x, to.x),
    top: Math.min(from.y, to.y),
    bottom: Math.max(from.y, to.y),
  };
}

// The lines all round a part.
function edgeOf(corners) {
  return corners.map((corner, index) => lineBetween(corner, corners[(index + 1) % corners.length]));
}

// Every line of a field, those of the parts claimed too.
function linesOf(field) {
  return [field.open, ...field.parts].flatMap(edgeOf);
}

// The line a rider is drawing, up to where it is.
function drawnBy({ line, lineAt }) {
  return line.map((corner, index) => lineBetween(corner, line[index + 1] ?? lineAt));
}

function isOnLine(line, { x, y }) {
  return x >= line.left &amp;&amp; x &lt;= line.right &amp;&amp; y >= line.top &amp;&amp; y &lt;= line.bottom;
}

function isOnAny(lines, at) {
  return lines.some(line => isOnLine(line, at));
}

function stepped({ x, y }, way, far) {
  const [across, down] = ways[way];
  return { x: x + across * far, y: y + down * far };
}

function rounded({ x, y }) {
  return { x: Math.round(x), y: Math.round(y) };
}

function farApart(from, to) {
  return Math.abs(to.x - from.x) + Math.abs(to.y - from.y);
}

// The place on any of the lines that is nearest to another.
function nearestOn(lines, at) {
  const places = lines.map(line => ({
    x: Math.max(line.left, Math.min(line.right, at.x)),
    y: Math.max(line.top, Math.min(line.bottom, at.y)),
  }));
  return places.reduce((best, place) => farApart(place, at) &lt; farApart(best, at) ? place : best);
}

// Whether a line goes on that way from a place.
function goesOn(lines, at, way) {
  return isOnAny(lines, stepped(at, way, 0.01));
}

// How far it is that way to where a line next ends or meets another.
function toNextEnd(lines, { x, y }, way) {
  const [across, down] = ways[way];
  const found = lines.flatMap(line => {
    if (across) return y >= line.top &amp;&amp; y &lt;= line.bottom ? [(line.left - x) * across, (line.right - x) * across] : [];
    return x >= line.left &amp;&amp; x &lt;= line.right ? [(line.top - y) * down, (line.bottom - y) * down] : [];
  });
  return Math.min(...found.filter(far => far > 0.0001));
}

// The whole of a field open, as at first.
function layOut(field) {
  const right = field.width - 1;
  const bottom = field.height - 1;
  field.open = [{ x: 0, y: 0 }, { x: right, y: 0 }, { x: right, y: bottom }, { x: 0, y: bottom }];
  field.parts = [];
  field.claimed = 0;
  field.drawers().forEach(stopDrawing);
}

function stopDrawing(rider) {
  rider.line = [];
  rider.owed = 0;
</xsl:text>
      <xsl:if test="$fuses"><xsl:text>  rider.burnt = 0;
  rider.fused = 0;
</xsl:text></xsl:if>
      <xsl:text>}

// Where the middle of a thing is in a field.
function placeIn(field, thing) {
  return {
    x: thing.x + thing.width / 2 - field.x - 0.5,
    y: thing.y + thing.height / 2 - field.y - 0.5,
  };
}

// Those that ride each field go on along its lines, or draw one; who closes a line
// touches the field.
function rideAll(seconds) {
  for (const field of </xsl:text><xsl:if test="$staged">current().</xsl:if>things<xsl:value-of select="$flat" /><xsl:text>.filter(thing => thing.riders)) {
    const closed = field.riders().filter(rider => </xsl:text><xsl:if test="$hides">rider.visible &amp;&amp; </xsl:if><xsl:text>rideOn(rider, field, seconds));
    for (const rider of closed) rider.touches?.(rider, field, 'bottom');
  }
}

// One goes on; true when it closed the line it was drawing.
function rideOn(rider, field, seconds) {
  const middle = placeIn(field, rider);
  if (rider.line?.length) {
    // unless something else has moved it
    if (farApart(middle, rider.lineAt) &lt;= 1.5) return drawOn(rider, field, seconds);
    stopDrawing(rider);
  }
  const lines = linesOf(field);
  const here = nearestOn(lines, middle);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$line-goers and $line-steered"><xsl:text>  if (rider.walk) goByItself(rider, field, lines, here, seconds);
  else if (rider.wants) return goByKeys(rider, field, lines, here, seconds);
  else sendTo(rider, field, here, 'up', 0, seconds);
  return false;
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  if (rider.wants) return goByKeys(rider, field, lines, here, seconds);
  sendTo(rider, field, here, 'up', 0, seconds);
  return false;
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>}

// It is to be at a place on the lines when the frame is over, having gone so far that
// way last.
function sendTo(rider, field, at, way, far, seconds) {
  const [across, down] = ways[way];
  rider.x = field.x + 0.5 + at.x - rider.width / 2 - across * far;
  rider.y = field.y + 0.5 + at.y - rider.height / 2 - down * far;
  rider.velocityX = across * far / seconds;
  rider.velocityY = down * far / seconds;
</xsl:text>
      <xsl:if test="$line-riders/heading"><xsl:text>  if (far &amp;&amp; 'heading' in rider) rider.heading = headings[way];
</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
      <xsl:if test="$line-steered"><xsl:call-template name="by-keys" /></xsl:if>
      <xsl:if test="$line-goers"><xsl:call-template name="by-itself" /></xsl:if>
      <xsl:call-template name="closing-lines" />
      <xsl:call-template name="kept-in" />
      <xsl:call-template name="field-drawing" />
      <xsl:text>&#10;</xsl:text>
      <xsl:for-each select="$fields"><xsl:text>layOut(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>);&#10;</xsl:text></xsl:for-each>
    </xsl:if>
  </xsl:template>

  <xsl:template name="by-keys">
    <xsl:text>
// Along a line the way a key is held, straight on where lines meet, as far as it goes;
// or, held on from there, off it into the open part, drawing.
function goByKeys(rider, field, lines, here, seconds) {
  const asked = Object.keys(ways).filter(way => rider.wants[way]);
  if (!asked.includes(rider.corner)) rider.corner = undefined;
  const along = asked.find(way => goesOn(lines, here, way));
  if (along) {
    let at = here;
    let left = Math.max(...asked.map(way => rider.wants[way])) * seconds;
    let far = 0;
    while (left > 0 &amp;&amp; goesOn(lines, at, along)) {
      const next = toNextEnd(lines, at, along);
      const step = next - left > 0.02 ? left : next;
      at = stepped(at, along, step);
      if (step === next) at = rounded(at);
      far += step;
      left -= step;
    }
    // it stops at a corner until the key is let go
    rider.corner = goesOn(lines, at, along) ? undefined : along;
    sendTo(rider, field, at, along, far, seconds);
    return false;
  }
</xsl:text>
    <xsl:text>  const from = rounded(here);
  const off = asked.find(way => {
    const ahead = stepped(from, way, 0.5);
    return way !== rider.corner &amp;&amp; isOnAny(lines, from) &amp;&amp; !isOnAny(lines, ahead) &amp;&amp; isInside(field.open, ahead);
  });
  if (off</xsl:text><xsl:if test="$line-steered[not(rides/draws)]"> &amp;&amp; rider.line</xsl:if><xsl:text>) {
    rider.line = [from];
    rider.lineAt = from;
    rider.going = off;
    rider.owed = 0;
    return drawOn(rider, field, seconds);
  }
  sendTo(rider, field, here, 'up', 0, seconds);
  return false;
}

// Out drawing: a pixel at a time the way a key is held, never straight back and never
// onto its own line. At the edge of the open part the line is closed.
function drawOn(rider, field, seconds) {
  const { wants, going } = rider;
  const way = wants[going] ? going : Object.keys(ways).find(one => one !== back[going] &amp;&amp; wants[one]);
  if (!way) {
    rider.owed = 0;
</xsl:text>
    <xsl:if test="$fuses"><xsl:text>    burnFuse(rider, seconds);&#10;</xsl:text></xsl:if>
    <xsl:text>    sendTo(rider, field, rider.lineAt, going, 0, seconds);
    return false;
  }
  if (way !== going) {
    if (farApart(rider.line.at(-1), rider.lineAt)) rider.line.push(rider.lineAt);
    rider.going = way;
  }
  rider.owed += wants[way] * seconds;
  let far = 0;
  let stuck = false;
  while (rider.owed &gt; 0.999) { // many small steps add up to a little under a pixel
    const next = stepped(rider.lineAt, way, 1);
    if (isOnAny(drawnBy(rider), next)) {
      rider.owed = 0;
      stuck = !far;
      break;
    }
    ++far;
    if (isOnAny(edgeOf(field.open), next)) {
      closeLine(rider, field, next);
      sendTo(rider, field, next, way, far, seconds);
      return true;
    }
    rider.lineAt = next;
    --rider.owed;
  }
</xsl:text>
    <xsl:if test="$fuses"><xsl:text>  if (stuck) burnFuse(rider, seconds);
  else if (!rider.fused) rider.burnt = 0;
</xsl:text></xsl:if>
    <xsl:text>  sendTo(rider, field, rider.lineAt, way, far, seconds);
  return false;
}
</xsl:text>
    <xsl:if test="$fuses">
      <xsl:text>
// Standing still it burns along the line, from the start of it to who draws it.
function burnFuse(rider, seconds) {
  const long = drawnBy(rider).reduce((sum, { left, right, top, bottom }) => sum + right - left + bottom - top, 0);
  rider.burnt = Math.min(rider.burnt + rider.fuse * seconds, long);
  if (rider.burnt === long) rider.fused = 1;
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="by-itself">
    <xsl:text>
// On its way by itself, choosing where lines end or meet.
function goByItself(rider, field, lines, here, seconds) {
  if (!rider.going || !goesOn(lines, here, rider.going)) rider.going = chooseLine(rider, field, lines, here);
  let at = here;
  let left = rider.walk.speed * seconds;
  let far = 0;
  while (left > 0) {
    const next = toNextEnd(lines, at, rider.going);
    if (next - left > 0.02) {
      at = stepped(at, rider.going, left);
      far = left;
      break;
    }
    at = rounded(stepped(at, rider.going, next));
    left -= next;
    rider.going = chooseLine(rider, field, lines, at, back[rider.going]);
  }
  sendTo(rider, field, at, rider.going, far, seconds);
}

// Its way from a place on the lines, but not back where it came from.
function chooseLine(rider, field, lines, at, from) {
  const open = Object.keys(ways).filter(way => way !== from &amp;&amp; goesOn(lines, at, way));
</xsl:text>
    <xsl:variable name="hunts" select="$line-goers//hunt" />
    <xsl:if test="$line-goers//wander">
      <xsl:text>  </xsl:text><xsl:if test="$hunts">if (!rider.walk.quarry) </xsl:if><xsl:text>return open[Math.floor(</xsl:text><xsl:value-of select="substring('Math.', 1, 5 * not($demo))" /><xsl:text>random() * open.length)];
</xsl:text>
    </xsl:if>
    <xsl:if test="$hunts">
      <xsl:text>  const { quarry } = rider.walk;
</xsl:text>
      <xsl:if test="$hides"><xsl:text>  if (!quarry.visible) return open.includes(rider.going) ? rider.going : open[0];&#10;</xsl:text></xsl:if>
      <xsl:text>  const pixels = pixelsTo(lines, placeIn(field, quarry));
  const pixelsBy = way => pixels.get(nameOf(stepped(rounded(at), way, 1))) ?? Infinity;
  return open.reduce((best, way) => pixelsBy(way) &lt; pixelsBy(best) ? way : best);
}

function nameOf({ x, y }) {
  return `${x},${y}`;
}

// How many pixels along the lines it is to a place from every other on them: out from
// it, a pixel at a time.
function pixelsTo(lines, to) {
  const start = rounded(nearestOn(lines, to));
  const pixels = new Map([[nameOf(start), 0]]);
  const reached = [start];
  for (const at of reached) {
    for (const way of Object.keys(ways)) {
      const next = stepped(at, way, 1);
      if (pixels.has(nameOf(next)) || !goesOn(lines, at, way)) continue;
      pixels.set(nameOf(next), pixels.get(nameOf(at)) + 1);
      reached.push(next);
    }
  }
  return pixels;
</xsl:text>
    </xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>

  <xsl:template name="closing-lines">
    <xsl:text>
// A line drawn from edge to edge cuts the open part in two: the side with more of what
// is loose stays open, or else the larger, and the other is claimed.
function closeLine(rider, field, end) {
  const [start, ...turns] = rider.line;
  const parts = [
    straightened([start, ...cornersBetween(field.open, start, end), end, ...[...turns].reverse()]),
    straightened([end, ...cornersBetween(field.open, end, start), start, ...turns]),
  ];
  const [loose, otherLoose] = parts.map(part => field.loose().filter(thing =>
    </xsl:text><xsl:if test="$hides">thing.visible &amp;&amp; </xsl:if><xsl:text>isInside(part, placeIn(field, thing))).length);
  const keepsFirst = loose === otherLoose ? areaOf(parts[0]) >= areaOf(parts[1]) : loose > otherLoose;
  if (!keepsFirst) parts.reverse();
  field.open = parts[0];
  field.parts.push(parts[1]);
  const whole = (field.width - 1) * (field.height - 1);
  field.claimed = Math.floor((whole - areaOf(field.open)) / whole * 100 + 0.0001);
  stopDrawing(rider);
}

// The corners passed going round a part, clockwise, from one place on its edge to
// another.
function cornersBetween(corners, from, to) {
  const count = corners.length;
  const sides = edgeOf(corners);
  // a corner is on the side that starts there
  const sideWith = at => sides.findIndex((side, index) => isOnLine(side, at) &amp;&amp; farApart(corners[(index + 1) % count], at));
  const first = sideWith(from);
  const last = sideWith(to);
  let passed = (last - first + count) % count;
  if (!passed &amp;&amp; farApart(corners[last], to) &lt; farApart(corners[first], from)) passed = count;
  return Array.from({ length: passed }, (_, index) => corners[(first + 1 + index) % count]);
}

// With no corner in the middle of a straight line.
function straightened(corners) {
  const spare = corners.findIndex((corner, index) => {
    const before = corners.at(index - 1);
    const after = corners[(index + 1) % corners.length];
    return before.x === corner.x &amp;&amp; corner.x === after.x || before.y === corner.y &amp;&amp; corner.y === after.y;
  });
  return spare &lt; 0 ? corners : straightened(corners.filter((corner, index) => index !== spare));
}

function areaOf(corners) {
  return corners.reduce((sum, corner, index) => {
    const next = corners[(index + 1) % corners.length];
    return sum + corner.x * next.y - next.x * corner.y;
  }, 0) / 2;
}

// Whether a place is in a part and not on its edge: an odd number of its upright sides
// are to the right of it.
function isInside(corners, at) {
  const sides = edgeOf(corners);
  if (isOnAny(sides, at)) return false;
  return sides.filter(({ left, right, top, bottom }) => left === right &amp;&amp; left > at.x &amp;&amp; at.y >= top &amp;&amp; at.y &lt; bottom).length % 2 === 1;
}
</xsl:text>
  </xsl:template>

  <xsl:template name="kept-in">
    <xsl:text>
// The pixels of a line in the window.
function boxOf(field, { left, right, top, bottom }) {
  return { x: field.x + left, y: field.y + top, width: right - left + 1, height: bottom - top + 1 };
}

// What is loose in a field is put back off each line of the open part's edge that it is
// on, and touches it once across and once down; on a line being drawn it touches who
// draws it.
function keepIn() {
  const met = [];
  for (const field of </xsl:text><xsl:if test="$staged">current().</xsl:if>things<xsl:value-of select="$flat" /><xsl:text>.filter(thing => thing.riders)) {
    for (const thing of field.loose()) {
</xsl:text>
    <xsl:if test="$hides"><xsl:text>      if (!thing.visible) continue;&#10;</xsl:text></xsl:if>
    <xsl:text>      const { x, y } = placeIn(field, thing);
      if (x &lt; 0 || y &lt; 0 || x > field.width || y > field.height) continue;
      const isOnBox = box => thing.x &lt; box.x + box.width &amp;&amp; thing.x + thing.width > box.x
        &amp;&amp; thing.y &lt; box.y + box.height &amp;&amp; thing.y + thing.height > box.y;
      const sides = new Set();
      for (const line of edgeOf(field.open)) {
        const box = boxOf(field, line);
        if (!isOnBox(box)) continue;
        if (line.left === line.right) {
          const side = x > line.left || x === line.left &amp;&amp; thing.velocityX &lt;= 0 ? 'left' : 'right';
          thing.x = side === 'left' ? box.x + 1 : box.x - thing.width;
          if (!sides.has('left') &amp;&amp; !sides.has('right')) sides.add(side);
        } else {
          const side = y > line.top || y === line.top &amp;&amp; thing.velocityY &lt;= 0 ? 'top' : 'bottom';
          thing.y = side === 'top' ? box.y + 1 : box.y - thing.height;
          if (!sides.has('top') &amp;&amp; !sides.has('bottom')) sides.add(side);
        }
      }
      sides.forEach(side => met.push({ thing, other: field, side }));
      for (const rider of field.drawers()) {
        if (drawnBy(rider).some(line => isOnBox(boxOf(field, line)))) met.push({ thing, other: rider, side: 'bottom' });
      }
    }
  }
  for (const { thing, other, side } of met) {
    thing.touches?.(thing, other, side);
    other.touches?.(other, thing, opposite[side]);
  }
}
</xsl:text>
  </xsl:template>

  <xsl:template name="field-drawing">
    <xsl:text>
function drawField(field) {
  const { x, y, width, height, color, open, parts, colors } = field;
  pen.fillStyle = colors.claimed;
  pen.fillRect(x, y, width, height);
  pen.fillStyle = color;
  pen.beginPath();
  for (const corner of open) pen.lineTo(x + corner.x, y + corner.y);
  pen.fill();
  drawLinesOf(field, linesOf(field), colors.lines);
  for (const rider of field.drawers()) {
    drawLinesOf(field, drawnBy(rider), colors.drawing);
</xsl:text>
    <xsl:if test="$fuses"><xsl:text>    if (rider.burnt) drawLinesOf(field, burntOf(rider), colors.fuse);&#10;</xsl:text></xsl:if>
    <xsl:text>  }
}

function drawLinesOf(field, lines, color) {
  pen.fillStyle = color;
  for (const line of lines) {
    const { x, y, width, height } = boxOf(field, line);
    pen.fillRect(x, y, width, height);
  }
}
</xsl:text>
    <xsl:if test="$fuses">
      <xsl:text>
// As much of the line a rider draws as has burnt, and a spark at the end of that.
function burntOf({ line, lineAt, burnt }) {
  const lines = [];
  let left = burnt;
  for (const [index, from] of line.entries()) {
    const to = line[index + 1] ?? lineAt;
    const long = farApart(from, to);
    const share = Math.min(left, long) / long;
    const head = rounded({ x: from.x + (to.x - from.x) * share, y: from.y + (to.y - from.y) * share });
    lines.push(lineBetween(from, head));
    left -= long;
    if (left > 0) continue;
    lines.push(lineBetween(stepped(head, 'left', 2), stepped(head, 'right', 2)));
    lines.push(lineBetween(stepped(head, 'up', 2), stepped(head, 'down', 2)));
    break;
  }
  return lines;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
