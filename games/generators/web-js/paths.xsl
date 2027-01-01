<?xml version="1.0" encoding="UTF-8"?>
<!-- paths.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <paths>, and <follow path="outer">: a thing goes along a path, its steps one after
     the other, and stops at the end of it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/paths | paths/path | path/@name | path/speed | path/start | path/start/x | path/start/y | path/step | step/x | step/y | step/bend | step/stand | path/again | path/home[not(node())]" mode="knows" />
  <xsl:template match="step/tiles" mode="knows">of no one size</xsl:template>
  <xsl:template match="path/step//self" mode="knows">
    <xsl:variable name="its" select="$kinds[ancestor-or-self::*/@name = //follow[@path = current()/ancestor::path/@name]/@object or (. | ancestor::group)//follow[not(@object)]/@path = current()/ancestor::path/@name]" />
    <xsl:if test="not(contains(' x y width height ', concat(' ', normalize-space(.), ' '))) and $its[not(ancestor-or-self::*/variables/variable/@name = normalize-space(current()))]">of a number not all that fly there have</xsl:if>
  </xsl:template>
  <!-- what is done as a step begins, by the one that flies it -->
  <xsl:template match="step/play | step/fire | step/spawn | step/inc | step/dec | step/set | step/trigger[@object]" mode="knows" priority="2" />
  <xsl:template match="step/*/@who[. = 'self']" mode="knows" priority="2" />
  <xsl:template match="follow[@path] | follow/@path" mode="knows" />
  <xsl:template match="follow[@object]/@object" mode="knows"><xsl:if test="not($kinds[ancestor-or-self::*/@name = current()])">of what is not there</xsl:if></xsl:template>
  <xsl:template match="follow/stagger | follow/nearest" mode="knows"><xsl:if test="not(../@object)">of its own</xsl:if></xsl:template>

  <xsl:variable name="followers" select="$kinds[(. | ancestor::group)/*[self::timers or self::actions or self::collisions]//follow[@path][not(@object)] or ancestor-or-self::*/@name = //follow[@path]/@object]" />
  <xsl:variable name="flown" select="/game/paths/path[@name = //follow/@path]" />
  <!-- Those that go home at some time: where that is is kept on each. -->
  <xsl:variable name="going-home" select="$followers[(. | ancestor::group)/*[self::timers or self::actions or self::collisions]//follow[not(@object)]/@path = $flown[home]/@name or ancestor-or-self::*/@name = //follow[@path = $flown[home]/@name]/@object]" />
  <!-- steps as far as something is by then, or with something to do as they start -->
  <xsl:variable name="live-steps" select="$flown/step[(x | y)//self or (x | y)//*[not(*)][contains(., '.') and string(number(.)) = 'NaN']]" />
  <xsl:variable name="busy-steps" select="$flown/step[*[not(self::x or self::y or self::bend or self::stand)]]" />
  <xsl:variable name="over-again" select="$flown/again" />

  <xsl:template match="path//self" mode="operation" priority="2">
    <xsl:text>one.</xsl:text><xsl:call-template name="field-name"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template>
  </xsl:template>

  <xsl:template name="paths">
    <xsl:if test="$flown">
      <xsl:text>
// The ways to go: how fast, and each step across and down</xsl:text>
      <xsl:if test="$flown/step/bend">, round a bend of so many
// degrees</xsl:if>
      <xsl:if test="$flown/home">, or home from wherever it is</xsl:if><xsl:if test="$flown/step/stand">, or a stand of so many
// seconds</xsl:if><xsl:if test="$over-again">; again, one goes round for ever</xsl:if><xsl:text>.
const paths = {
</xsl:text>
      <xsl:for-each select="$flown">
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>: {&#10;    speed: </xsl:text><xsl:apply-templates select="speed" mode="value" /><xsl:text>,&#10;</xsl:text>
        <xsl:for-each select="start"><xsl:text>    start: </xsl:text><xsl:call-template name="across-and-down" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
        <xsl:text>    steps: [&#10;</xsl:text>
        <xsl:for-each select="step | home">
          <xsl:text>      </xsl:text>
          <xsl:choose>
            <xsl:when test="self::home">{ home: true }</xsl:when>
            <xsl:when test="stand and count(. | $busy-steps) != count($busy-steps)"><xsl:text>{ x: 0, y: 0, stand: </xsl:text><xsl:apply-templates select="stand" mode="value" /><xsl:text> }</xsl:text></xsl:when>
            <xsl:when test="count(. | $live-steps | $busy-steps) != count($live-steps | $busy-steps)"><xsl:call-template name="across-and-down" /></xsl:when>
            <xsl:otherwise>
              <xsl:text>{</xsl:text>
              <xsl:choose>
                <xsl:when test="count(. | $live-steps) = count($live-steps)"><xsl:text>&#10;        by: one =&gt; (</xsl:text><xsl:call-template name="across-and-down" /><xsl:text>),&#10;</xsl:text></xsl:when>
                <xsl:otherwise><xsl:text>&#10;        by: () =&gt; (</xsl:text><xsl:call-template name="across-and-down" /><xsl:text>),&#10;</xsl:text></xsl:otherwise>
              </xsl:choose>
              <xsl:for-each select="stand"><xsl:text>        stand: </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
              <xsl:if test="count(. | $busy-steps) = count($busy-steps)">
                <xsl:text>        does(one) {&#10;</xsl:text>
                <xsl:call-template name="commands"><xsl:with-param name="things" select="*[not(self::x or self::y or self::bend or self::stand)]" /><xsl:with-param name="it" select="'one'" /><xsl:with-param name="indent" select="'          '" /></xsl:call-template>
                <xsl:text>        },&#10;</xsl:text>
              </xsl:if>
              <xsl:text>      }</xsl:text>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:text>,&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>    ],&#10;</xsl:text><xsl:if test="again"><xsl:text>    again: true,&#10;</xsl:text></xsl:if><xsl:text>  },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- { x: -140, y: 0, bend: 180 } -->
  <xsl:template name="across-and-down">
    <xsl:text>{ x: </xsl:text><xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if>
    <xsl:text>, y: </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if>
    <xsl:for-each select="bend"><xsl:text>, bend: </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <!-- followPath(cpu1, paths.outer); -->
  <xsl:template match="follow[@path]" mode="do">
    <xsl:param name="it" />
    <xsl:choose>
      <xsl:when test="@object">
        <xsl:variable name="its"><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*/@name = current()/@object]" /></xsl:call-template></xsl:variable>
        <xsl:text>sendAlong(</xsl:text>
        <xsl:choose>
          <xsl:when test="nearest"><xsl:value-of select="concat('nearestTo(', $it, ', ', $its, '.filter(isFree), ')" /><xsl:apply-templates select="nearest" mode="value" /><xsl:text>)</xsl:text></xsl:when>
          <xsl:otherwise><xsl:value-of select="$its" /></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('followPath(', $it)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>, paths.</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@path" /></xsl:call-template>
    <xsl:for-each select="stagger"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="follow[@path]" mode="function-of">
    <xsl:variable name="waits" select="//follow/stagger" />
    <xsl:text>
// Sets off along a path</xsl:text><xsl:if test="$flown/start">, from its start</xsl:if><xsl:if test="$waits"> and after a wait</xsl:if><xsl:text>; one on its way already goes on.
function followPath(thing, path</xsl:text><xsl:if test="$waits">, wait = 0</xsl:if><xsl:text>) {
</xsl:text>
    <xsl:text>  if (thing.onPath) return;
  thing.onPath = { path, step: 0</xsl:text><xsl:if test="$waits">, wait</xsl:if><xsl:text> };
  thing.velocityX = 0;
  thing.velocityY = 0;
</xsl:text>
    <xsl:if test="$flown/start"><xsl:text>  Object.assign(thing, path.start);
</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
    <xsl:if test="//follow[@path][@object]">
      <xsl:text>
// Sends every one that is there and on no path along one</xsl:text><xsl:if test="$waits">, each so long after the
// one before</xsl:if><xsl:text>.
const isFree = one =&gt; </xsl:text><xsl:if test="$hides">one.visible &amp;&amp; </xsl:if><xsl:text>!one.onPath;
function sendAlong(things, path</xsl:text><xsl:if test="$waits">, apart = 0</xsl:if><xsl:text>) {
  things.filter(isFree).forEach((one</xsl:text><xsl:if test="$waits">, index</xsl:if><xsl:text>) =&gt; followPath(one, path</xsl:text><xsl:if test="$waits">, index * apart</xsl:if><xsl:text>));
}
</xsl:text>
    </xsl:if>
    <xsl:if test="//follow/nearest">
      <xsl:text>
// So many of them, those nearest to a thing.
function nearestTo(thing, things, count) {
  const distance = one =&gt; Math.hypot(
    one.x + one.width / 2 - thing.x - thing.width / 2,
    one.y + one.height / 2 - thing.y - thing.height / 2);
  return things.sort((one, other) =&gt; distance(one) - distance(other)).slice(0, count);
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- What is on a path goes so fast that this frame takes it as far as it should. -->
  <xsl:template name="along-paths">
    <xsl:if test="$followers">
      <xsl:variable name="bends" select="$flown/step/bend" />
      <xsl:text>
// What is on a path goes so fast that this frame takes it as far along as it
// should: past the corners it reaches, and on from there.
function goAlongPaths(seconds) {
  for (const thing of </xsl:text><xsl:call-template name="all-there" /><xsl:text>) {
    const { onPath } = thing;
    if (!onPath</xsl:text><xsl:if test="$hides"> || !thing.visible</xsl:if><xsl:text>) continue;
    thing.velocityX = 0;
    thing.velocityY = 0;
</xsl:text>
      <xsl:if test="//follow/stagger"><xsl:text>    if (onPath.wait &gt; 0.00001) {
      onPath.wait -= seconds;
      continue;
    }
</xsl:text></xsl:if>
      <xsl:text>    const { steps, speed</xsl:text><xsl:if test="$over-again">, again</xsl:if><xsl:text> } = onPath.path;
    let further = speed * seconds;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$over-again"><xsl:text>    for (let begunAgain = false; ; onPath.step += 1, onPath.left = undefined) {
      if (onPath.step === steps.length) {
        if (!again || begunAgain) break; // once a frame: it may go nowhere
        begunAgain = true;
        onPath.step = 0;
      }
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    for (; onPath.step &lt; steps.length; onPath.step += 1, onPath.left = undefined) {
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>      const step = steps[onPath.step];
</xsl:text>
      <xsl:choose>
        <xsl:when test="$live-steps | $busy-steps">
          <xsl:text>      if (!onPath.left) {
        onPath.left = step.by?.(thing) ?? { ...step };
</xsl:text>
          <xsl:if test="$busy-steps"><xsl:text>        step.does?.(thing);
        if (!thing.onPath) break;
</xsl:text></xsl:if>
          <xsl:text>      }
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:text>      onPath.left ??= { ...step };
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$flown/step/stand"><xsl:text>      if (step.stand) {
        onPath.stand ??= step.stand;
        const stood = Math.min(onPath.stand, further / speed);
        onPath.stand -= stood;
        further -= stood * speed;
        if (onPath.stand &gt; 0.00001) break;
        onPath.stand = undefined;
      }
</xsl:text></xsl:if>
      <xsl:if test="$going-home"><xsl:text>      if (step.home) onPath.left = { x: thing.home.x - thing.x, y: thing.home.y - thing.y };
</xsl:text></xsl:if>
      <xsl:value-of select="concat('      const { x, y', substring(', bend = 0', 1, 10 * boolean($bends)), ' } = onPath.left;&#10;')" />
      <xsl:value-of select="concat('      const distance = ', substring('Math.hypot(x, y)', 1, 16 * not($bends)), substring('lengthOf(x, y, bend)', 1, 20 * boolean($bends)), ';&#10;')" />
      <xsl:text>      if (distance &lt; 0.001) continue;
      if (distance &lt;= further &amp;&amp; (</xsl:text><xsl:if test="$going-home">step.home || </xsl:if><xsl:text>onPath.step &lt; steps.length - 1</xsl:text><xsl:if test="$over-again"> || again</xsl:if><xsl:text>)) {
        thing.x += x;
        thing.y += y;
        further -= distance;
        continue;
      }
      const part = Math.min(further / distance, 1);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$bends"><xsl:text>      const [across, down] = alongBend(x, y, bend, part);
      thing.velocityX = across / seconds;
      thing.velocityY = down / seconds;
      onPath.left = { x: x - across, y: y - down, bend: bend * (1 - part) };
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>      thing.velocityX = x * part / seconds;
      thing.velocityY = y * part / seconds;
      onPath.left = { x: x * (1 - part), y: y * (1 - part) };
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$followers/heading"><xsl:value-of select="concat('      ', substring(&quot;if ('heading' in thing) &quot;, 1, 99 * boolean($followers[not(heading)])), 'thing.heading = headingOf(thing.velocityX, thing.velocityY);&#10;')" /></xsl:if>
      <xsl:text>      break;
    }
    if (onPath.step === steps.length</xsl:text><xsl:if test="$over-again"> &amp;&amp; !again</xsl:if><xsl:text>) thing.onPath = undefined; // at its end
  }
}
</xsl:text>
      <xsl:if test="$bends"><xsl:text>
// A step round a bend is a part of a circle: how long it is, and where so great a
// part of the way along it is.
function lengthOf(x, y, bend) {
  const half = bend * Math.PI / 360;
  return Math.hypot(x, y) * (half === 0 ? 1 : half / Math.sin(half));
}
function alongBend(x, y, bend, part) {
  if (bend === 0) return [x * part, y * part];
  const half = bend * Math.PI / 360;
  const shorter = Math.sin(half * part) / Math.sin(half);
  const turn = half * (part - 1);
  return [
    shorter * (x * Math.cos(turn) - y * Math.sin(turn)),
    shorter * (x * Math.sin(turn) + y * Math.cos(turn)),
  ];
}
</xsl:text></xsl:if>
      <xsl:if test="$followers/heading and not(//aim or //chase or //flock or $seeking)"><xsl:call-template name="heading-of" /></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
