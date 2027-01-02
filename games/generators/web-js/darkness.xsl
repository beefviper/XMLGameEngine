<?xml version="1.0" encoding="UTF-8"?>
<!-- darkness.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <darkness> over what a state or a scene draws: a small picture of the night, as
     dark as it is, every <light> added to it where it shines, which is multiplied
     onto the page. What is <bright> is drawn after it. Made coarser for method="bands",
     "dither" and "tiles". And <opacity>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="darknesses" select="$states/darkness | $scenes/darkness" />
  <xsl:variable name="dark-way"><xsl:value-of select="$darknesses[1]/@method" /><xsl:if test="not($darknesses[1]/@method)">smooth</xsl:if></xsl:variable>
  <xsl:variable name="faint" select="$kinds[opacity]" />
  <xsl:variable name="beams" select="$kinds/light[angle or past]" />

  <xsl:template match="object/opacity | group/opacity" mode="knows" />
  <xsl:template match="light/angle" mode="knows"><xsl:if test="not(../../heading)">of what has no heading</xsl:if></xsl:template>
  <xsl:template match="light/color | light/flicker" mode="knows" />
  <xsl:template match="state/darkness | scene/darkness" mode="knows">
    <xsl:choose>
      <xsl:when test="$screen">beside a screen method=</xsl:when>
      <xsl:when test="//map/view">beside a view of a map</xsl:when>
      <xsl:when test="string(@method) != string($darknesses[1]/@method) or string(bands) != string($darknesses[1]/bands) or string(dot) != string($darknesses[1]/dot) or string(tile) != string($darknesses[1]/tile)">in another way than the first</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="darkness/@method | darkness/color | darkness/bands | darkness/dot | darkness/tile | darkness/bright | darkness/bright/@class" mode="knows" />
  <xsl:template match="objects//variables/variable[@name = 'light' or @name = 'shade' or @name = 'beam' or @name = 'tint' or @name = 'flicker' or @name = 'opacity']" mode="knows" priority="3"><xsl:if test="$darknesses or $faint and @name = 'opacity'">named as a field of its own</xsl:if></xsl:template>

  <!-- beam: 70, tint: '255, 165, 0', flicker: 0.18, -->
  <xsl:template match="light" mode="glow-fields">
    <xsl:param name="indent" />
    <xsl:if test="angle"><xsl:value-of select="concat($indent, 'beam: ')" /><xsl:apply-templates select="angle" mode="value" /><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:if test="$darknesses">
      <xsl:if test="color"><xsl:value-of select="concat($indent, &quot;tint: '&quot;)" /><xsl:call-template name="rgb"><xsl:with-param name="color" select="color" /></xsl:call-template><xsl:text>',&#10;</xsl:text></xsl:if>
      <xsl:if test="flicker"><xsl:value-of select="concat($indent, 'flicker: ')" /><xsl:apply-templates select="flicker" mode="value" /><xsl:text>,&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- darkness: () => ({ dark: status.dark, color: 'darkblue', bright: [...labels] }) -->
  <xsl:template match="state | scene" mode="darkness-field">
    <xsl:variable name="by-scene" select="boolean(self::state/scenes/scene/darkness)" />
    <xsl:if test="darkness or $by-scene">
      <xsl:text>    darkness: () =&gt; </xsl:text>
      <xsl:if test="$by-scene"><xsl:value-of select="concat($scene-one, '.darkness?.()', substring(' ?? ', 1, 4 * boolean(darkness)))" /></xsl:if>
      <xsl:for-each select="darkness">
        <xsl:if test="not($by-scene)">(</xsl:if>
        <xsl:text>{ dark: </xsl:text><xsl:apply-templates select="." mode="lead-value" />
        <xsl:text>, color: </xsl:text><xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">'black'</xsl:if>
        <xsl:text>, bright: </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/bright/@class] | $particles[@class = current()/bright/@class]" /></xsl:call-template>
        <xsl:text> }</xsl:text>
        <xsl:if test="not($by-scene)">)</xsl:if>
      </xsl:for-each>
      <xsl:text>,&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="drawing-states-dark">
    <xsl:text>  const state = current();&#10;</xsl:text>
    <xsl:if test="$outlines"><xsl:text>  joinWalls([...(state.behind ?? []).flatMap(name =&gt; states[name].things), ...state.things]</xsl:text><xsl:value-of select="$flat" /><xsl:text>);&#10;</xsl:text></xsl:if>
    <xsl:if test="$states/shows/show/@state"><xsl:text>  for (const name of state.behind ?? []) drawInItsDark(states[name]);&#10;</xsl:text></xsl:if>
    <xsl:text>  drawInItsDark(state);&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="darkening">
    <xsl:if test="$faint">
      <xsl:text>
// One that is there only so far lets what is behind it through.
function drawFaintly(thing) {
  pen.globalAlpha = Math.min(1, Math.max(0, thing.opacity));
  drawThing({ ...thing, opacity: undefined });
  pen.globalAlpha = 1;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$darknesses">
      <xsl:text>
// The dark over the page is a smaller picture, a dot of it so many pixels of the game.
const nightCell = </xsl:text>
      <xsl:choose>
        <xsl:when test="$dark-way = 'bands'">1</xsl:when>
        <xsl:when test="$dark-way = 'dither'"><xsl:value-of select="$darknesses[1]/dot" /><xsl:if test="not($darknesses[1]/dot)">1</xsl:if></xsl:when>
        <xsl:when test="$dark-way = 'tiles'"><xsl:value-of select="$darknesses[1]/tile" /><xsl:if test="not($darknesses[1]/tile)">20</xsl:if></xsl:when>
        <xsl:otherwise>2</xsl:otherwise>
      </xsl:choose>
      <xsl:text>;
const night = document.createElement('canvas');
night.width = Math.ceil(windowWidth / nightCell);
night.height = Math.ceil(windowHeight / nightCell);
const nightPen = night.getContext('2d'</xsl:text><xsl:if test="$dark-way = 'bands' or $dark-way = 'dither'">, { willReadFrequently: true }</xsl:if><xsl:text>);

// What is there, then the dark over it, then what the dark leaves bright.
function drawInItsDark(</xsl:text><xsl:choose><xsl:when test="$particles">state) {&#10;  const { things<xsl:if test="$flat != ''">: lists</xsl:if>, darkness } = state;&#10;</xsl:when><xsl:otherwise>{ things<xsl:if test="$flat != ''">: lists</xsl:if>, darkness }) {&#10;</xsl:otherwise></xsl:choose>
      <xsl:if test="$flat != ''"><xsl:value-of select="concat('  const things = lists', $flat, ';&#10;')" /></xsl:if>
      <xsl:text>  const { dark, color, bright } = darkness?.() ?? { dark: 0 };
  if (dark &lt;= 0) {
    </xsl:text><xsl:choose><xsl:when test="$particles">drawWithParticles(things, state)</xsl:when><xsl:otherwise>things.forEach(drawThing)</xsl:otherwise></xsl:choose><xsl:text>;
    return;
  }
  </xsl:text><xsl:choose><xsl:when test="$particles">drawWithParticles(things, state, it =&gt; !bright.includes(it))</xsl:when><xsl:otherwise>things.filter(thing =&gt; !bright.includes(thing)).forEach(drawThing)</xsl:otherwise></xsl:choose><xsl:text>;
  fallDark(Math.min(1, dark), color, things</xsl:text><xsl:if test="$hides">.filter(thing =&gt; thing.visible)</xsl:if><xsl:text>);
  </xsl:text><xsl:choose><xsl:when test="$particles">drawWithParticles(things, state, it =&gt; bright.includes(it))</xsl:when><xsl:otherwise>things.filter(thing =&gt; bright.includes(thing)).forEach(drawThing)</xsl:otherwise></xsl:choose><xsl:text>;
}

function fallDark(dark, color, things) {
  nightPen.globalCompositeOperation = 'source-over';
  nightPen.fillStyle = 'white';
  nightPen.fillRect(0, 0, night.width, night.height);
  nightPen.globalAlpha = dark;
  nightPen.fillStyle = color;
  nightPen.fillRect(0, 0, night.width, night.height);
  nightPen.globalAlpha = 1;
</xsl:text>
      <xsl:if test="$kinds/light">
        <xsl:text>  nightPen.globalCompositeOperation = 'lighter';
  nightPen.setTransform(1 / nightCell, 0, 0, 1 / nightCell, 0, 0);
  things.forEach((thing</xsl:text><xsl:if test="$kinds/light/flicker">, place</xsl:if><xsl:text>) =&gt; {
    if (thing.light &gt; 0) shine(thing, thing.light</xsl:text><xsl:if test="$kinds/light/flicker"> * (1 - (thing.flicker ?? 0) * flickerNow(place))</xsl:if><xsl:text>);
  });
  nightPen.resetTransform();
</xsl:text>
      </xsl:if>
      <xsl:if test="$dark-way = 'bands' or $dark-way = 'dither'"><xsl:text>  coarsen();&#10;</xsl:text></xsl:if>
      <xsl:text>  pen.save();
  pen.globalCompositeOperation = 'multiply';
  pen.imageSmoothingEnabled = </xsl:text><xsl:value-of select="$dark-way = 'smooth'" /><xsl:text>;
  pen.drawImage(night, 0, 0, night.width * nightCell, night.height * nightCell);
  pen.restore();
}
</xsl:text>
      <xsl:if test="$kinds/light">
        <xsl:text>
// A light is brightest at its middle and fades to nothing where it ends.
function shine(thing, reach) {
  const x = thing.x + thing.width / 2;
  const y = thing.y + thing.height / 2;
  const glow = nightPen.createRadialGradient(x, y, 0, x, y, reach);
  for (let step = 0; step &lt;= 10; ++step) {
    const left = 1 - (step / 10) ** 2;
    glow.addColorStop(step / 10, `rgba(${thing.tint ?? '255, 255, 255'}, ${left * left})`);
  }
  nightPen.fillStyle = glow;
</xsl:text>
        <xsl:choose>
          <xsl:when test="$beams"><xsl:text>  if (thing.beam || thing.shade) nightPen.fill(beamOf(thing, x, y, reach));
  else nightPen.fillRect(x - reach, y - reach, 2 * reach, 2 * reach);
}
</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>  nightPen.fillRect(x - reach, y - reach, 2 * reach, 2 * reach);
}
</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:if test="$beams">
        <xsl:text>
// Round what a light falls on: lines side by side from its middle, each into the
// first thing in its way and no further than through that.
function beamOf(thing, x, y, reach) {
  const beam = new Path2D();
</xsl:text>
        <xsl:if test="$tiles-looking[self::light]">
          <xsl:text>  if (thing.shines === 'tiles' || thing.shines === 'shadows') {
    const outlook = outlookOf(thing, thing.shade(), thing.shines, thing.shineTile, reach);
    const { tile, rows, columns } = outlook;
    for (let row = Math.max(0, Math.floor((y - reach) / tile)); row &lt; rows &amp;&amp; row * tile &lt; y + reach; ++row) {
      for (let column = Math.max(0, Math.floor((x - reach) / tile)); column &lt; columns &amp;&amp; column * tile &lt; x + reach; ++column) {
        if (</xsl:text><xsl:if test="$kinds/light/angle">isInBeam(thing, (column + 0.5) * tile - x, (row + 0.5) * tile - y) &amp;&amp; </xsl:if><xsl:text>isTileClear(outlook, { column, row })) beam.rect(column * tile, row * tile, tile, tile);
      }
    }
    return beam;
  }
</xsl:text>
        </xsl:if>
        <xsl:text>  const wide = thing.beam ?? 360;
  const walls = (thing.shade?.() ?? []).filter(wall =&gt; </xsl:text><xsl:if test="$hides">wall.visible &amp;&amp; </xsl:if><xsl:text>wall !== thing);
  const lines = Math.ceil(wide * Math.PI / 180 * reach / 1.5);
  if (wide &lt; 360) beam.moveTo(x, y);
  for (let line = 0; line &lt;= lines; ++line) {
    const turned = ((thing.heading ?? 0) + wide * (line / lines - 0.5)) * Math.PI / 180;
    const across = Math.sin(turned) * reach;
    const down = -Math.cos(turned) * reach;
    let met = 1;
    let far = 1;
    for (const wall of walls) {
      const [inX, outX] = stretch(x, across, wall.x, wall.x + wall.width);
      const [inY, outY] = stretch(y, down, wall.y, wall.y + wall.height);
      if (Math.max(inX, inY) &gt;= Math.min(outX, outY, met)) continue;
      met = Math.max(inX, inY);
      far = Math.min(outX, outY);
    }
    beam.lineTo(x + across * far, y + down * far);
  }
  return beam;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$kinds/light/flicker">
        <xsl:text>
// How much of a flame's reach is gone now, each in its own time.
let burning = 0;
function flickerNow(place) {
  return 0.5 + 0.25 * Math.sin(burning * 9 + place * 1.7) + 0.25 * Math.sin(burning * 23 + place * 3.4);
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$dark-way = 'bands'">
        <xsl:text>
// Each color only so bright, in steps.
function coarsen() {
  const dots = nightPen.getImageData(0, 0, night.width, night.height);
  const bands = </xsl:text><xsl:value-of select="$darknesses[1]/bands" /><xsl:if test="not($darknesses[1]/bands)">4</xsl:if><xsl:text>;
  for (let i = 0; i &lt; dots.data.length; ++i) dots.data[i] = Math.round(dots.data[i] / 255 * bands) / bands * 255;
  nightPen.putImageData(dots, 0, 0);
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$dark-way = 'dither'">
        <xsl:text>
// Each color on or off, dot by dot: the brighter, the more of every sixteen are on,
// these first.
const dotOrder = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
function coarsen() {
  const dots = nightPen.getImageData(0, 0, night.width, night.height);
  for (let row = 0, i = 0; row &lt; night.height; ++row) {
    for (let column = 0; column &lt; night.width; ++column, i += 4) {
      const least = (dotOrder[row % 4 * 4 + column % 4] + 0.5) / 16 * 255;
      for (let color = i; color &lt; i + 3; ++color) dots.data[color] = dots.data[color] &gt; least ? 255 : 0;
    }
  }
  nightPen.putImageData(dots, 0, 0);
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- whether a way from a light is in its beam -->
  <xsl:template name="beam-test">
    <xsl:if test="$kinds/light/angle and ($dark or $darknesses and $tiles-looking[self::light])">
      <xsl:text>
function isInBeam(light, across, down) {
  if (!light.beam || across === 0 &amp;&amp; down === 0) return true;
  return Math.abs((headingOf(across, down) - light.heading + 540) % 360 - 180) &lt;= light.beam / 2;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
