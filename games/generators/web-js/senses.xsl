<?xml version="1.0" encoding="UTF-8"?>
<!-- senses.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- What a thing notices: whether another is in its <sight>, and that drawn beneath
     it; the <noise> a thing makes, heard once everything has moved by what is near
     enough (<hears>); and one place it has in mind (<remember>), which is a record
     with a place and a size as any thing. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="watchers" select="$kinds[sight]" />
  <xsl:variable name="hearers" select="$kinds[hears]" />

  <xsl:template match="object/sight | group/sight" mode="knows">
    <xsl:if test="not(../heading)">of what has no heading</xsl:if>
  </xsl:template>
  <xsl:template match="sight/angle | sight/reach | sight/past | sight/color" mode="knows" />
  <xsl:template match="sight/past/@class | noise/past/@class" mode="knows"><xsl:if test="$kinds[ancestor-or-self::*[@class][1]/@class = current()][sprite/circle or sprite/text or sprite/bitmap and ancestor-or-self::*[collisions/type][1]/collisions/type = 'pixel']">that are no rectangles</xsl:if></xsl:template>
  <xsl:template match="variables/variable[@name = 'angle' or @name = 'reach']" mode="knows" priority="5"><xsl:if test="ancestor::*/sight">named as a field of its own</xsl:if></xsl:template>
  <xsl:template match="variables/variable[@name = 'looks' or @name = 'tile' or @name = 'shines' or @name = 'shineTile']" mode="knows" priority="5"><xsl:if test="ancestor::*/*[count(. | $tiles-looking | $by-steps) = count($tiles-looking | $by-steps)]">named as a field of its own</xsl:if></xsl:template>
  <xsl:template match="sees/past | seen/past" mode="knows" priority="6"><xsl:if test="$kinds/sight[@method != 'line']">past more than its sight, which is not by a line</xsl:if></xsl:template>
  <xsl:template match="variables/variable[@name = 'blockers' or @name = 'glow' or @name = 'hear' or @name = 'mind']" mode="knows" priority="5"><xsl:if test="$watchers or $hearers or //remember">named as a field of its own</xsl:if></xsl:template>

  <xsl:template match="object | group" mode="sense-fields">
    <xsl:param name="indent" />
    <xsl:for-each select="sight">
      <xsl:value-of select="concat($indent, 'angle: ')" /><xsl:choose><xsl:when test="angle"><xsl:apply-templates select="angle" mode="value" /></xsl:when><xsl:otherwise>360</xsl:otherwise></xsl:choose>
      <xsl:text>, reach: </xsl:text><xsl:choose><xsl:when test="reach"><xsl:apply-templates select="reach" mode="value" /></xsl:when><xsl:otherwise>Infinity</xsl:otherwise></xsl:choose>
      <xsl:value-of select="concat(',&#10;', $indent, 'blockers: () =&gt; ')" />
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/past/@class]" /></xsl:call-template><xsl:text>,&#10;</xsl:text>
      <xsl:call-template name="seeing-fields"><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      <xsl:if test="color"><xsl:value-of select="concat($indent, 'glow: ')" /><xsl:apply-templates select="color" mode="color" /><xsl:text>,&#10;</xsl:text></xsl:if>
    </xsl:for-each>
    <xsl:if test="hears">
      <xsl:variable name="its"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:value-of select="concat($indent, 'hear(', $its, ', noise) {&#10;')" />
      <xsl:if test="hears//*[not(self::remember)]/@who = 'other' or hears//other"><xsl:value-of select="concat($indent, '  const other = noise.maker;&#10;')" /></xsl:if>
      <xsl:for-each select="hears">
        <xsl:variable name="heard" select="$noisy[not(current()/@class) or ancestor-or-self::*[@class][1]/@class = current()/@class][not(current()/@object) or descendant-or-self::*/@name = current()/@object]" />
        <xsl:variable name="tests">
          <xsl:if test="count($heard) != count($noisy)"><xsl:text> &amp;&amp; </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$heard" /></xsl:call-template>.includes(noise.maker)</xsl:if>
          <xsl:if test="@sprite"><xsl:value-of select="concat(' &amp;&amp; ', $its, &quot;.look === '&quot;, @sprite, &quot;'&quot;)" /></xsl:if>
        </xsl:variable>
        <xsl:variable name="in" select="concat($indent, '  ', substring('  ', 1, 2 * ($tests != '')))" />
        <xsl:if test="$tests != ''"><xsl:value-of select="concat($indent, '  if (', substring($tests, 5), ') {&#10;')" /></xsl:if>
        <xsl:call-template name="commands"><xsl:with-param name="things" select="*" /><xsl:with-param name="it" select="$its" /><xsl:with-param name="indent" select="$in" /></xsl:call-template>
        <xsl:if test="$tests != ''"><xsl:value-of select="concat($indent, '  }&#10;')" /></xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat($indent, '},&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- As it starts it sees as it did and has nothing in mind. -->
  <xsl:template match="object | member | group" mode="sense-back">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:variable name="kind" select="self::object | self::group | self::member/parent::group" />
    <xsl:for-each select="$kind/sight/*[self::angle or self::reach][concat($kind/descendant-or-self::*/@name, '.', name()) = //set/@variable or $kind//set[@who = 'self']/@variable = name()]">
      <xsl:value-of select="concat($indent, $it, '.', name(), ' = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$kind//remember"><xsl:value-of select="concat($indent, $it, '.mind = undefined;&#10;')" /></xsl:if>
  </xsl:template>

  <!-- sees(dog, fox), or canSee(owl, moth, hedges) of one with no <sight>, or both -->
  <xsl:template name="one-sees">
    <xsl:param name="one" />
    <xsl:param name="other" />
    <xsl:param name="with-sight" />
    <xsl:if test="$with-sight"><xsl:value-of select="concat('sees(', $one, ', ', $other, ')')" /></xsl:if>
    <xsl:if test="$with-sight and past"> &amp;&amp; </xsl:if>
    <xsl:if test="past or not($with-sight)">
      <xsl:value-of select="concat('canSee(', $one, ', ', $other, ', ')" />
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/past/@class]" /></xsl:call-template>
      <xsl:text>)</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- <condition object="fox"><seen />: one thing, seen by the one whose rule it is -->
  <xsl:template match="condition/seen" mode="knows">
    <xsl:choose>
      <xsl:when test="../@class or ../@who or ../@object and not($objects[not(ancestor::map)]/@name = ../@object) or not(../@object) and not(@object and ancestor::*[self::object or self::group])">of what is no one thing</xsl:when>
      <xsl:when test="not(ancestor::objects) or @class or @who and @who != 'self' or @object and not($objects/@name = @object)">by what is no one thing</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="condition/distance" mode="knows"><xsl:if test="not(remembered and ancestor::objects and not(../@object or ../@class or ../@who))">of what is no one thing</xsl:if></xsl:template>
  <xsl:template match="distance/remembered | chase/remembered" mode="knows" />

  <!-- noise(fox, step, bales) -->
  <xsl:variable name="noisy" select="$kinds[.//noise]" />
  <xsl:template match="noise | noise/past" mode="knows"><xsl:if test="not(ancestor::objects)">of nothing that is there</xsl:if></xsl:template>
  <xsl:template match="noise" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('makeNoise(', $it, ', ')" /><xsl:apply-templates select="." mode="lead-value" />
    <xsl:if test="past"><xsl:text>, </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/past/@class]" /></xsl:call-template></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="noise" mode="function-of">
    <xsl:text>
// A thing is heard so far off</xsl:text><xsl:if test="//noise/past">, but through none of the walls</xsl:if><xsl:text>.
let noises = [];

function makeNoise(maker, reach</xsl:text><xsl:if test="//noise/past">, walls = []</xsl:if><xsl:text>) {
  const { x, y, width, height } = maker;
  noises.push({ maker, x, y, width, height, reach</xsl:text><xsl:if test="//noise/past">, walls: walls.filter(wall =&gt; wall !== maker)</xsl:if><xsl:text> });
}
</xsl:text>
  </xsl:template>

  <!-- remember(dog, fox): where that is now; in <hears>, of who="other", where the noise is -->
  <xsl:template match="object//remember | group//remember | remember/@object | hears//remember/@who[. = 'other'] | object//forget | group//forget" mode="knows" />
  <xsl:template match="remember[@object]" mode="knows" priority="2"><xsl:if test="not($kinds/descendant-or-self::*/@name = @object)">of what is not there</xsl:if></xsl:template>
  <xsl:template match="remember" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('remember(', $it, ', ')" />
    <xsl:choose>
      <xsl:when test="@who = 'other'">noise</xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="remember" mode="function-of">
    <xsl:text>
// A thing keeps in mind where another is now.
function remember(thing, other) {
  if (other) thing.mind = { x: other.x, y: other.y, width: other.width, height: other.height };
}
</xsl:text>
  </xsl:template>
  <xsl:template match="forget" mode="do"><xsl:param name="it" /><xsl:value-of select="concat($it, '.mind = undefined;')" /></xsl:template>

  <xsl:template match="hears/remember | hears/forget | hears/play | hears/condition | hears/become | hears/set | hears/inc | hears/dec | object/hears | group/hears | hears/@class | hears/@object | hears/@sprite" mode="knows" />

  <xsl:template name="sensing">
    <xsl:if test="$watchers and (//seen or //sees)">
      <xsl:text>
// Whether a thing has another in sight: near enough, no further to a side than its
// sight is wide, and behind nothing that is in the way.
function sees(thing, other) {
  if (!other) return false;
</xsl:text>
      <xsl:if test="$tiles-looking[self::sight]"><xsl:text>  if (</xsl:text>
        <xsl:for-each select="($by-walks[self::sight])[1] | ($by-shadows[self::sight])[1]"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat(&quot;thing.looks === '&quot;, @method, &quot;'&quot;)" /></xsl:for-each>
        <xsl:text>) {
    const outlook = outlookOf(thing, thing.blockers(), thing.looks, thing.tile, thing.reach);
    return seesTile(thing, outlook, tileOf(outlook, other.x + other.width / 2, other.y + other.height / 2));
  }
</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$tiles-looking[self::sight] or $by-steps[self::sight]"><xsl:text>  const { x, y, distance } = wayTo(thing, other);
  if (!isInSight(thing, x * distance, y * distance)) return false;
</xsl:text><xsl:if test="$by-steps[self::sight]"><xsl:text>  if (thing.looks === 'steps') {
    const walls = thing.blockers().filter(wall =&gt; </xsl:text><xsl:if test="$hides">wall.visible &amp;&amp; </xsl:if><xsl:text>wall !== thing &amp;&amp; wall !== other);
    return isClearByJumps(thing.x + thing.width / 2, thing.y + thing.height / 2, x * distance, y * distance, walls);
  }
</xsl:text></xsl:if><xsl:text>  return canSee(thing, other, thing.blockers());
}

// Whether what is so far across and down is in a thing's sight: near enough, and no
// further to a side than that is wide.
function isInSight(thing, across, down) {
  const distance = Math.hypot(across, down);
  const aside = Math.abs((headingOf(across, down) - thing.heading + 540) % 360 - 180);
  return distance &lt;= thing.reach &amp;&amp; (distance === 0 || aside &lt;= thing.angle / 2);
}
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  const { x, y, distance } = wayTo(thing, other);
  const aside = Math.abs((headingOf(x, y) - thing.heading + 540) % 360 - 180);
  return distance &lt;= thing.reach &amp;&amp; (distance === 0 || aside &lt;= thing.angle / 2) &amp;&amp; canSee(thing, other, thing.blockers());
}
</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="$hearers and $noisy">
      <xsl:text>
// The noises since the last frame, for each that is near enough.
function hearAll() {
  const made = noises;
  noises = [];
  for (const noise of made) {
    for (const thing of </xsl:text><xsl:if test="$staged">current().</xsl:if><xsl:text>things</xsl:text><xsl:value-of select="$flat" /><xsl:text>) {
      if (!thing.hear || thing === noise.maker</xsl:text><xsl:if test="$hides"> || !thing.visible</xsl:if><xsl:text>) continue;
      if (wayTo(thing, noise).distance &lt;= noise.reach</xsl:text><xsl:if test="//noise/past"> &amp;&amp; canSee(noise, thing, noise.walls)</xsl:if><xsl:text>) thing.hear(thing, noise);
    }
  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:variable name="glowing" select="$watchers[sight/color]" />
  <xsl:template name="sight-drawing">
    <xsl:if test="$glowing">
      <xsl:text>
// What a thing sees, lying beneath it: lines side by side from its middle, each as
// long as what is in the way leaves it.
function drawSight(thing) {
</xsl:text><xsl:if test="$tiles-looking[self::sight][color]"><xsl:text>  if (thing.looks === 'tiles' || thing.looks === 'shadows') {
    drawTiles(thing);
    return;
  }
</xsl:text></xsl:if><xsl:text>  const x = thing.x + thing.width / 2;
  const y = thing.y + thing.height / 2;
  const reach = Math.min(thing.reach, windowWidth + windowHeight);
  const walls = thing.blockers()</xsl:text><xsl:if test="$hides">.filter(wall =&gt; wall.visible)</xsl:if><xsl:text>;
  const lines = Math.ceil(thing.angle * Math.PI / 180 * reach / 1.5);
  pen.beginPath();
  if (thing.angle &lt; 360) pen.moveTo(x, y);
  for (let line = 0; line &lt;= lines; ++line) {
    const turned = (thing.heading + thing.angle * (line / lines - 0.5)) * Math.PI / 180;
    const across = Math.sin(turned) * reach;
    const down = -Math.cos(turned) * reach;
    const free = Math.min(1, ...walls.map(wall =&gt; freeUntil(wall, x, y, across, down)));
    pen.lineTo(x + across * free, y + down * free);
  }
  pen.globalAlpha = 0.28;
  pen.fillStyle = thing.glow;
  pen.fill();
  pen.globalAlpha = 1;
}

// How much of the way from a place, so far across and down, a wall leaves free.
function freeUntil(wall, x, y, across, down) {
  const [inX, outX] = stretch(x, across, wall.x, wall.x + wall.width);
  const [inY, outY] = stretch(y, down, wall.y, wall.y + wall.height);
  return Math.max(inX, inY) &lt; Math.min(outX, outY) ? Math.max(inX, inY) : 1;
}
</xsl:text>
      <xsl:call-template name="tiles-drawing" />
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
