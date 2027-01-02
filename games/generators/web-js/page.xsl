<?xml version="1.0" encoding="UTF-8"?>
<!-- page.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The page itself: the canvas, the game's numbers, then each part of the game
     in turn, one frame(), drawing, and the browser's loop. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/window | game/window/@name | game/window/width | game/window/height" mode="knows" />
  <xsl:template match="game/physics | physics/@method | physics/rate | physics/nearby | physics/nearby/@method | physics/nearby/cell | physics/fraction | physics/nearby/row" mode="knows" />
  <!-- the most frames a second: a browser shows as many as the screen does -->
  <xsl:template match="window/framerate" mode="knows"><xsl:if test="number(.) &lt; 60">below 60</xsl:if></xsl:template>
  <!-- so many pixels of the screen to one of the game -->
  <xsl:template match="window/scale" mode="knows"><xsl:if test="string(number(.) * number(../width)) = 'NaN'">worked out</xsl:if></xsl:template>
  <xsl:template match="game/variables | game/variables/variable | variable/@name | game/variables/variable/@update[. = 'live']" mode="knows" />

  <xsl:template match="game" mode="page">
    <xsl:variable name="title">
      <xsl:call-template name="escaped"><xsl:with-param name="text" select="window/@name" /></xsl:call-template>
    </xsl:variable>
    <xsl:text>&lt;!DOCTYPE html&gt;
&lt;html lang="en"&gt;
&lt;head&gt;
&lt;meta charset="utf-8"&gt;
&lt;title&gt;</xsl:text><xsl:value-of select="$title" /><xsl:text>&lt;/title&gt;
&lt;style&gt;
  body { margin: 0; height: 100vh; display: flex; background: #222; }
  canvas { margin: auto; max-width: 100%; max-height: 100%; background: black; </xsl:text><xsl:if test="window/scale"><xsl:value-of select="concat('width: ', window/scale * window/width, 'px; object-fit: contain; image-rendering: pixelated; ')" /></xsl:if><xsl:text>}
  canvas:fullscreen { width: 100%; height: 100%; object-fit: contain; }
&lt;/style&gt;
&lt;/head&gt;
&lt;body&gt;
&lt;canvas&gt;&lt;/canvas&gt;</xsl:text>
    <xsl:call-template name="drawing-files" />
    <xsl:text>
&lt;script&gt;
'use strict';

const windowWidth = </xsl:text><xsl:apply-templates select="window/width" mode="value" /><xsl:text>;
const windowHeight = </xsl:text><xsl:apply-templates select="window/height" mode="value" /><xsl:text>;
</xsl:text>
    <xsl:if test="variables/variable">
      <xsl:text>&#10;// The game's numbers.&#10;</xsl:text>
      <xsl:for-each select="variables/variable">
        <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = </xsl:text>
        <xsl:if test="@update = 'live'">() =&gt; </xsl:if><xsl:apply-templates select="." mode="value" />
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
    <xsl:if test="$people-shown or $thinking"><xsl:call-template name="people-count" /></xsl:if>
    <xsl:call-template name="styles" />
    <xsl:call-template name="letters-entered" />
    <xsl:call-template name="value-functions" />
    <xsl:call-template name="word-lists" />
    <xsl:call-template name="pictures" />
    <xsl:call-template name="outlines" />
    <xsl:call-template name="sheets" />
    <xsl:call-template name="body-shapes" />
    <xsl:call-template name="particles" />
    <xsl:call-template name="objects" />
    <xsl:call-template name="paths" />
    <xsl:call-template name="sounds" />
    <xsl:call-template name="boards" />
    <xsl:call-template name="hop-onto" />
    <xsl:call-template name="picking" />
    <xsl:call-template name="taking" />
    <xsl:call-template name="marks" />
    <xsl:call-template name="verbs" />
    <xsl:call-template name="cells" />
    <xsl:call-template name="rules" />
    <xsl:call-template name="actions" />
    <xsl:call-template name="conditions" />
    <xsl:call-template name="seats" />
    <xsl:call-template name="turns" />
    <xsl:call-template name="alternating" />
    <xsl:call-template name="choosing" />
    <xsl:call-template name="thinking" />
    <xsl:call-template name="ways-of-keys" />
    <xsl:call-template name="entering" />
    <xsl:call-template name="showing" />
    <xsl:call-template name="menus" />
    <xsl:call-template name="talks" />
    <xsl:call-template name="keys" />
    <xsl:call-template name="driving" />
    <xsl:call-template name="facing" />
    <xsl:call-template name="states" />
    <xsl:call-template name="dealing" />
    <xsl:call-template name="timers" />
    <xsl:call-template name="marching" />
    <xsl:if test="$moving"><xsl:call-template name="moving" /></xsl:if>
    <xsl:call-template name="walking" />
    <xsl:call-template name="fields" />
    <xsl:call-template name="hopping" />
    <xsl:call-template name="leaping" />
    <xsl:call-template name="gathering" />
    <xsl:call-template name="follow-all" />
    <xsl:call-template name="lighting" />
    <xsl:call-template name="blinking" />
    <xsl:call-template name="turning-to-go" />
    <xsl:call-template name="posing" />
    <xsl:call-template name="carrying" />
    <xsl:call-template name="pulling" />
    <xsl:call-template name="rising" />
    <xsl:call-template name="views" />
    <xsl:call-template name="along-paths" />
    <xsl:call-template name="gripping" />
    <xsl:call-template name="feeling" />
    <xsl:call-template name="adding-up" />
    <xsl:call-template name="dragging" />
    <xsl:call-template name="settling" />
    <xsl:call-template name="solver" />
    <xsl:call-template name="swinging" />
    <xsl:call-template name="particles-fly" />
    <xsl:call-template name="demo" />
    <xsl:text>
// One frame: </xsl:text>
    <xsl:choose>
      <xsl:when test="$staged">the time passes, everything moves and meets, then the state's conditions.</xsl:when>
      <xsl:otherwise>everything moves and meets.</xsl:otherwise>
    </xsl:choose>
    <xsl:text>
function </xsl:text>
    <xsl:choose>
      <xsl:when test="$demo or $in-ticks">advance</xsl:when>
      <xsl:otherwise>frame</xsl:otherwise>
    </xsl:choose>
    <xsl:text>(seconds) {
</xsl:text>
    <xsl:if test="$computers"><xsl:value-of select="concat('  computerPlays(', substring('seconds', 1, 7 * boolean($paced or $thinks)), ');&#10;')" /></xsl:if>
    <xsl:if test="$thinking"><xsl:value-of select="concat('  ', $computer-steps, '(seconds);&#10;')" /></xsl:if>
    <xsl:if test="$while-down"><xsl:text>  current().whileDown?.(</xsl:text><xsl:if test="$adding or $while-down[inc or dec]">seconds</xsl:if><xsl:text>);&#10;</xsl:text></xsl:if>
    <xsl:if test="$particles"><xsl:text>  ageParticles(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$gathered"><xsl:text>  gather();&#10;</xsl:text></xsl:if>
    <xsl:if test="$blinking"><xsl:text>  blinkAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$ticking"><xsl:text>  passTime(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$states/timers"><xsl:text>  countTimers(current(), seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$scenes/timers"><xsl:text>  if (current() === </xsl:text><xsl:apply-templates select="$states[scenes]" mode="called" /><xsl:value-of select="concat(') countTimers(', $scene-one, ', seconds);&#10;')" /></xsl:if>
    <xsl:if test="$followers"><xsl:text>  goAlongPaths(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$goes"><xsl:text>  stepAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$walkers"><xsl:text>  walkAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$fields"><xsl:text>  rideAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$leaping"><xsl:text>  leapAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:call-template name="climb-on" />
    <xsl:if test="$felt"><xsl:text>  feelAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$gripping"><xsl:if test="$grounds"><xsl:text>  findGround();&#10;</xsl:text></xsl:if><xsl:text>  gripAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$sliding"><xsl:text>  slideAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$driven">
      <xsl:if test="$hummed"><xsl:text>  humming.clear();&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$staged"><xsl:text>  current().drive?.(seconds);&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  driveAll(seconds);&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="$swaying"><xsl:text>  swayAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$pulled | $seeking"><xsl:text>  drawAllTo(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$aloft"><xsl:text>  riseAll(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$switches/seconds"><xsl:text>  view.passed += seconds;&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$ripples"><xsl:text>  rippleOn(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>, seconds);&#10;</xsl:text></xsl:for-each>
    <xsl:choose>
      <xsl:when test="$speeding">
        <xsl:variable name="speeds">
          <xsl:choose>
            <xsl:when test="$felt">changeSpeeds</xsl:when>
            <xsl:when test="not($thrusting | $accelerating)">slowDown</xsl:when>
            <xsl:when test="not($dragged)">speedUp</xsl:when>
            <xsl:otherwise>changeSpeeds</xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="$gains-when != 'halves'"><xsl:call-template name="gain-note" /></xsl:when>
          <xsl:when test="$speeds = 'slowDown'"><xsl:text>  // half the slowing before the move and half after, so that a thing rolls as far
  // whatever a frame's length
</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>  // half the change of speed before the move and half after, so that a thing goes as
  // far whatever a frame's length
</xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="off-ground" />
        <xsl:call-template name="gain-and-move"><xsl:with-param name="verb" select="$speeds" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$moving"><xsl:text>  moveAll(seconds);&#10;</xsl:text></xsl:when>
    </xsl:choose>
    <xsl:if test="$fields"><xsl:text>  keepIn();&#10;</xsl:text></xsl:if>
    <xsl:if test="$carriers"><xsl:text>  holdAll();&#10;</xsl:text></xsl:if>
    <xsl:if test="$live"><xsl:text>  followAll();&#10;</xsl:text></xsl:if>
    <xsl:if test="$dark"><xsl:text>  lightAll();&#10;</xsl:text></xsl:if>
    <xsl:if test="$streams"><xsl:text>  runStreams(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$entries"><xsl:text>  passAsking(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$paged"><xsl:text>  turnPages(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$bars"><xsl:text>  fillBars();&#10;</xsl:text></xsl:if>
    <xsl:if test="$talks"><xsl:text>  passTalk();&#10;</xsl:text></xsl:if>
    <xsl:if test="$showing"><xsl:text>  showThings();&#10;</xsl:text></xsl:if>
    <xsl:if test="$menus"><xsl:text>  passMenus(seconds);&#10;</xsl:text></xsl:if>
    <xsl:if test="$menus[menu/@method = 'turned' or menu/pointer or menu/marked/@sprite]"><xsl:text>  showMenus();&#10;</xsl:text></xsl:if>
    <xsl:if test="$darknesses and $kinds/light/flicker"><xsl:text>  burning += seconds;&#10;</xsl:text></xsl:if>
    <xsl:if test="$going-mirrored"><xsl:text>  turnToGo();&#10;</xsl:text></xsl:if>
    <xsl:if test="$posed"><xsl:text>  poseAll();&#10;</xsl:text></xsl:if>
    <xsl:if test="$marks"><xsl:value-of select="concat('  if (current() === states.', $board/ancestor::state/@name, ') showMarks();&#10;')" /></xsl:if>
    <xsl:for-each select="$maps[cells/height]"><xsl:text>  pileUp(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>);&#10;</xsl:text></xsl:for-each>
    <xsl:if test="$states/conditions or $scenes/conditions"><xsl:text>  current().conditions?.();&#10;</xsl:text></xsl:if>
    <xsl:if test="$hearers and $noisy"><xsl:text>  hearAll();&#10;</xsl:text></xsl:if>
    <xsl:call-template name="shapes-seen" />
    <xsl:if test="(//play or $let-out/@sound) and $sounds/pan/follow"><xsl:text>  panSounds();&#10;</xsl:text></xsl:if>
    <xsl:if test="$loops"><xsl:text>  loopSounds();&#10;</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
    <xsl:if test="$in-ticks"><xsl:call-template name="ticks" /></xsl:if>
    <xsl:if test="$demo and not($in-ticks)">
      <xsl:text>
function frame(seconds) {
  if (demoPlaying) playDemo(seconds);
  else advance(seconds);
}
</xsl:text>
    </xsl:if>
    <xsl:text>
const canvas = document.querySelector('canvas');
canvas.width = windowWidth;
canvas.height = windowHeight;
</xsl:text>
    <xsl:call-template name="pen" />
    <xsl:call-template name="painting" />
    <xsl:call-template name="writing" />
    <xsl:call-template name="reading" />
    <xsl:call-template name="filling" />
    <xsl:call-template name="drawing" />
    <xsl:call-template name="particles-drawn" />
    <xsl:call-template name="mirroring" />
    <xsl:call-template name="pointer" />
    <xsl:call-template name="entering-drawn" />
    <xsl:call-template name="pointing" />
    <xsl:text>
// The browser calls this for each picture it shows. A page left and come back
// to carries on from where it was.
let last;
function play(now) {
  if (last !== undefined) {
    </xsl:text><xsl:if test="$pads"><xsl:text>readPads();
    </xsl:text></xsl:if><xsl:text>frame(Math.min((now - last) / 1000, 0.1));
  }
  last = now;
  </xsl:text><xsl:choose><xsl:when test="$part-way">drawPartWay</xsl:when><xsl:otherwise>draw</xsl:otherwise></xsl:choose><xsl:text>();
  requestAnimationFrame(play);
}
</xsl:text>
    <xsl:call-template name="starting" />
    <xsl:choose>
      <xsl:when test="$drawings">
        <xsl:text>Promise.allSettled([</xsl:text>
        <xsl:choose><xsl:when test="$fonts[2]">...[...document.fonts].map(font => font.load()), </xsl:when><xsl:when test="$texts">document.fonts.load('48px Letters'), </xsl:when></xsl:choose>
        <xsl:text>...Object.values(drawings).map(drawing => drawing.decode())]).finally(() => requestAnimationFrame(play));</xsl:text>
      </xsl:when>
      <xsl:when test="$fonts[2]">Promise.allSettled([...document.fonts].map(font => font.load())).finally(() => requestAnimationFrame(play));</xsl:when>
      <xsl:when test="$texts">document.fonts.load('48px Letters').finally(() => requestAnimationFrame(play));</xsl:when>
      <xsl:otherwise>requestAnimationFrame(play);</xsl:otherwise>
    </xsl:choose>
    <xsl:text>
&lt;/script&gt;</xsl:text>
    <xsl:call-template name="font" />
    <xsl:call-template name="image-files" />
    <xsl:call-template name="recordings" />
    <xsl:if test="not($texts)"><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:text>&lt;/body&gt;
&lt;/html&gt;
</xsl:text>
  </xsl:template>

  <xsl:variable name="shapes" select="//objects//rectangle | //objects//circle" />
  <xsl:variable name="circles" select="//objects//circle" />
  <!-- one that is round whatever it looks like -->
  <xsl:variable name="round-looks" select="$circles[parent::sprite/../sprite[2]][not($mixed-round)]" />
  <!-- the groups of a map are lists that grow and shrink, so a state lists the lists -->
  <xsl:variable name="flat"><xsl:if test="$maps or $gathered or $seen-holders">.flat()</xsl:if></xsl:variable>

  <xsl:variable name="drawing-picture">
    <xsl:choose>
      <xsl:when test="$lined and $squared">if (picture.lines) drawLines(thing, picture);
    else </xsl:when>
      <xsl:when test="$lined">drawLines(thing, picture);</xsl:when>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="not($squared)" />
      <xsl:when test="$palettes and $kinds/heading">drawPicture(thing, paintedIn(picture, thing.palette));</xsl:when>
      <xsl:when test="$palettes">pen.drawImage(paintedIn(picture, thing.palette), thing.x, thing.y);</xsl:when>
      <xsl:when test="$kinds/heading">drawPicture(thing, picture.painted ??= paint(picture));</xsl:when>
      <xsl:otherwise>pen.drawImage(picture.painted ??= paint(picture), thing.x, thing.y);</xsl:otherwise>
    </xsl:choose>
  </xsl:variable>

  <xsl:template name="drawing">
    <xsl:text>&#10;function draw() {&#10;</xsl:text>
    <xsl:if test="$screen"><xsl:text>  sketchOf('background', () => {&#10;</xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="window/background">
        <xsl:text>  pen.fillStyle = </xsl:text><xsl:apply-templates select="window/background" mode="color" /><xsl:text>;
  pen.fillRect(0, 0, windowWidth, windowHeight);
</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:text>  pen.clearRect(0, 0, windowWidth, windowHeight);&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="not($colored)"><xsl:text>  pen.fillStyle = 'white';&#10;</xsl:text></xsl:if>
    <xsl:if test="$screen"><xsl:text>  });&#10;</xsl:text></xsl:if>
    <xsl:variable name="each"><xsl:choose><xsl:when test="$screen">thing => sketchOf(thing, drawThing)</xsl:when><xsl:otherwise>drawThing</xsl:otherwise></xsl:choose></xsl:variable>
    <!-- all in their order, or on a map where its view puts them -->
    <xsl:variable name="all-of"><xsl:if test="$viewed">drawSeen(</xsl:if><xsl:if test="$particles">drawWithParticles(</xsl:if></xsl:variable>
    <xsl:variable name="to-each"><xsl:if test="$particles and $staged">, current()</xsl:if><xsl:if test="not($viewed or $particles)"><xsl:value-of select="concat('.forEach(', $each)" /></xsl:if></xsl:variable>
    <xsl:choose>
      <xsl:when test="not($staged) and not($colored) and not($screen) and not($faint) and not($bars) and not($menus) and not($particles)">
        <xsl:text>  for (const thing of things) {
    </xsl:text><xsl:if test="$hides">if (thing.visible) </xsl:if><xsl:text>pen.fillRect(thing.x, thing.y, thing.width, thing.height);
  }
}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:choose>
          <xsl:when test="$darknesses"><xsl:call-template name="drawing-states-dark" /></xsl:when>
          <xsl:when test="$outlines">
            <xsl:choose>
              <xsl:when test="$states/shows/show/@state"><xsl:text>  const state = current();
  const shown = [...(state.behind ?? []).flatMap(name => states[name].things), ...state.things]</xsl:text></xsl:when>
              <xsl:when test="$staged"><xsl:text>  const shown = current().things</xsl:text></xsl:when>
              <xsl:otherwise><xsl:text>  const shown = things</xsl:text></xsl:otherwise>
            </xsl:choose>
            <xsl:value-of select="$flat" /><xsl:text>;
  joinWalls(shown);
  </xsl:text><xsl:choose><xsl:when test="$particles">drawWithParticles(shown<xsl:if test="$staged">, current()</xsl:if></xsl:when><xsl:otherwise>shown.forEach(<xsl:value-of select="$each" /></xsl:otherwise></xsl:choose><xsl:text>);
</xsl:text>
          </xsl:when>
          <xsl:when test="$states/shows/show/@state">
            <xsl:text>  const state = current();
  for (const name of state.behind ?? []) </xsl:text><xsl:value-of select="concat($all-of, 'states[name].things', $flat, substring(', states[name]', 1, 14 * boolean($particles)), substring($to-each, 1 + 11 * boolean($particles)), ');&#10;  ', $all-of, 'state.things', $flat, $to-each, ');')" /><xsl:text>
</xsl:text>
          </xsl:when>
          <xsl:when test="$staged"><xsl:value-of select="concat('  ', $all-of, 'current().things', $flat, $to-each, ');&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('  ', $all-of, 'things', $flat, $to-each, ');&#10;')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="$entries"><xsl:text>  </xsl:text><xsl:choose><xsl:when test="$screen">sketchOf('the word', drawAsking)</xsl:when><xsl:otherwise>drawAsking()</xsl:otherwise></xsl:choose><xsl:text>;&#10;</xsl:text></xsl:if>
        <xsl:if test="$screen"><xsl:text>  showFrame();&#10;</xsl:text></xsl:if>
        <xsl:text>}

function drawThing(thing) {
</xsl:text>
        <xsl:if test="$things-seen"><xsl:text>  if (thing.lies &amp;&amp; thing.visible</xsl:text><xsl:if test="$showing/sprite/text"> &amp;&amp; thing.word === undefined</xsl:if><xsl:text>) {
    const { lies } = thing;
    drawThing({ ...thing, lies: undefined });
    drawThing({ ...lies, x: thing.x + (thing.width - lies.width) / 2, y: thing.y + (thing.height - lies.height) / 2, visible: true });
    return;
  }
</xsl:text></xsl:if>
        <xsl:if test="$aloft"><xsl:text>  if (thing.altitude) {
    drawThing({ ...thing, y: thing.y - thing.altitude, altitude: 0 });
    return;
  }
</xsl:text></xsl:if>
        <xsl:if test="$arched"><xsl:text>  if (thing.lift) {
    drawThing({ ...thing, y: thing.y - thing.lift, lift: 0 });
    return;
  }
</xsl:text></xsl:if>
        <xsl:if test="$mirrored"><xsl:text>  if (thing.mirror) {
    drawMirrored(thing);
    return;
  }
</xsl:text></xsl:if>
        <xsl:if test="$hides"><xsl:text>  if (!thing.visible</xsl:text><xsl:if test="$unseen"> || thing.unseen</xsl:if><xsl:if test="$dark"> || thing.dark &amp;&amp; !thing.lit</xsl:if><xsl:text>) return;&#10;</xsl:text></xsl:if>
        <xsl:if test="$menus-turned or $menu-pointers"><xsl:text>  if (thing.aside) return;&#10;</xsl:text></xsl:if>
        <xsl:if test="$blinking"><xsl:text>  if (Math.floor((thing.blink ?? 0) * 15) % 2 === 1) return;&#10;</xsl:text></xsl:if>
        <xsl:if test="$dark and not($hides)"><xsl:text>  if (thing.dark &amp;&amp; !thing.lit) return;&#10;</xsl:text></xsl:if>
        <xsl:if test="$glowing"><xsl:text>  if (thing.glow) drawSight(thing);&#10;</xsl:text></xsl:if>
        <xsl:if test="$faint"><xsl:text>  if (thing.opacity !== undefined) {
    drawFaintly(thing);
    return;
  }
</xsl:text></xsl:if>
        <xsl:if test="$bars"><xsl:text>  if (thing.filled !== undefined) {
    drawBar(thing);
    return;
  }
</xsl:text></xsl:if>
        <xsl:if test="$fields"><xsl:text>  if (thing.riders) {
    drawField(thing);
    return;
  }
</xsl:text></xsl:if>
        <xsl:if test="$colored">
          <xsl:text>  const { </xsl:text>
          <xsl:variable name="fields">
            <xsl:if test="$shapes or $tethers">, color</xsl:if>
            <xsl:if test="$circles and not($round-looks)">, round</xsl:if>
            <xsl:if test="$shown-pictures and not($animations)">, picture</xsl:if>
            <xsl:if test="$outlines">, outline</xsl:if>
            <xsl:if test="$images">, image</xsl:if>
            <xsl:if test="$cuts">, sheet, cell</xsl:if>
            <xsl:if test="$texts">, words, style</xsl:if>
            <xsl:if test="$paged">, paper</xsl:if>
            <xsl:if test="$tethers">, ends, thickness</xsl:if>
          </xsl:variable>
          <xsl:value-of select="substring($fields, 3)" />
          <xsl:text> } = </xsl:text>
          <xsl:choose>
            <xsl:when test="//objects//sprite[2]">thing.looks?.[thing.look] ?? thing</xsl:when>
            <xsl:otherwise>thing</xsl:otherwise>
          </xsl:choose>
          <xsl:text>;&#10;</xsl:text>
          <xsl:if test="$animations"><xsl:text>  const picture = pictureOf(thing);&#10;</xsl:text></xsl:if>
          <xsl:if test="$paged"><xsl:text>  if (paper) {
    writePage(thing);
    return;
  }
</xsl:text></xsl:if>
        </xsl:if>
        <xsl:choose>
          <xsl:when test="$texts and not($shapes or $shown-pictures or $outlines or $images or $cuts or $tethers)"><xsl:text>  write(thing, words(</xsl:text><xsl:if test="$lettered">thing</xsl:if><xsl:text>), style);&#10;</xsl:text></xsl:when>
          <xsl:otherwise>
            <xsl:if test="//objects//sprite[@name][not(*)] or $kinds[timers][not(sprite or member/sprite or ancestor::group/sprite)]">
              <xsl:text>  if (!(</xsl:text>
              <xsl:variable name="ways"><xsl:if test="$shapes"> || color</xsl:if><xsl:if test="$shown-pictures"> || picture</xsl:if><xsl:if test="$outlines"> || outline</xsl:if><xsl:if test="$texts"> || words</xsl:if><xsl:if test="$images"> || image</xsl:if><xsl:if test="$cuts"> || sheet</xsl:if></xsl:variable>
              <xsl:value-of select="substring($ways, 5)" /><xsl:text>)) return;&#10;</xsl:text>
            </xsl:if>
            <xsl:if test="$texts">
              <xsl:text>  if (words) {
    write(thing, words(</xsl:text><xsl:if test="$lettered">thing</xsl:if><xsl:text>), style);
    return;
  }
</xsl:text>
            </xsl:if>
            <xsl:if test="$outlines">
              <xsl:text>  if (outline) {
    drawWall(thing);
    return;
  }
</xsl:text>
            </xsl:if>
            <xsl:call-template name="drawing-images" />
            <xsl:if test="$ties">
              <xsl:text>  if (thing.tie) {
    drawTie(thing);
    return;
  }
</xsl:text>
            </xsl:if>
            <xsl:if test="$tethers">
              <xsl:text>  if (ends) {
    drawLine(ends(), thickness, color);
    return;
  }
</xsl:text>
            </xsl:if>
            <xsl:choose>
              <xsl:when test="$shown-pictures and $shapes">
                <xsl:text>  if (picture) {
    </xsl:text><xsl:value-of select="$drawing-picture" /><xsl:text>
    return;
  }
</xsl:text>
              </xsl:when>
              <xsl:when test="$shown-pictures"><xsl:value-of select="concat('  ', $drawing-picture, '&#10;')" /></xsl:when>
            </xsl:choose>
            <xsl:if test="$colored and $shapes"><xsl:text>  pen.fillStyle = color;&#10;</xsl:text></xsl:if>
            <xsl:if test="$circles">
              <xsl:text>  if (</xsl:text><xsl:if test="$round-looks">thing.</xsl:if><xsl:text>round) {
    pen.beginPath();
    pen.arc(thing.x + thing.width / 2, thing.y + thing.height / 2, thing.width / 2, 0, 2 * Math.PI);
    pen.fill();
    return;
  }
</xsl:text>
            </xsl:if>
            <xsl:if test="$shapes"><xsl:text>  pen.fillRect(thing.x, thing.y, thing.width, thing.height);&#10;</xsl:text></xsl:if>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:text>}&#10;</xsl:text>
        <xsl:call-template name="lines" />
        <xsl:call-template name="draw-tie" />
        <xsl:call-template name="drawing-views" />
        <xsl:call-template name="sight-drawing" />
        <xsl:call-template name="darkening" />
        <xsl:call-template name="cell-drawing" />
        <xsl:call-template name="outline-drawing" />
        <xsl:if test="$kinds/heading and $squared">
          <xsl:text>
// One with a heading is turned about its middle, clockwise.
function drawPicture(thing, painted) {
  if (!('heading' in thing)) {
    pen.drawImage(painted, thing.x, thing.y);
    return;
  }
  pen.save();
  pen.translate(thing.x + thing.width / 2, thing.y + thing.height / 2);
  pen.rotate(</xsl:text><xsl:choose><xsl:when test="$tabled">directionOf(thing.heading) * 2 * Math.PI / directions</xsl:when><xsl:otherwise>thing.heading * Math.PI / 180</xsl:otherwise></xsl:choose><xsl:text>);
  pen.drawImage(painted, -painted.width / 2, -painted.height / 2);
  pen.restore();
}
</xsl:text>
        </xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Text safe in HTML. -->
  <xsl:template name="escaped">
    <xsl:param name="text" />
    <xsl:choose>
      <xsl:when test="$text = ''" />
      <xsl:otherwise>
        <xsl:variable name="first" select="substring($text, 1, 1)" />
        <xsl:choose>
          <xsl:when test="$first = '&lt;'">&amp;lt;</xsl:when>
          <xsl:when test="$first = '&amp;'">&amp;amp;</xsl:when>
          <xsl:otherwise><xsl:value-of select="$first" /></xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="escaped"><xsl:with-param name="text" select="substring($text, 2)" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
