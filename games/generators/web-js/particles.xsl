<?xml version="1.0" encoding="UTF-8"?>
<!-- particles.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <particles>: sparks, smoke and rain, thrown by a <burst> or given by a <stream>,
     each kind once by name. They are drawn beside the thing they came from and read by
     nothing. Each flies for itself, or with method="table" a burst is one record. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="particles" select="/game/particles/particle[@name = (//burst | $kinds/stream)/@particle]" />
  <xsl:variable name="by-table" select="/game/particles/@method = 'table'" />
  <xsl:variable name="streams" select="$kinds/stream" />
  <xsl:variable name="in-pieces" select="$particles[pieces]" />
  <!-- what can fly apart -->
  <xsl:variable name="breaking" select="$kinds[ancestor-or-self::*/@name = //burst[@particle = $in-pieces/@name]/@object or ancestor-or-self::*[self::object or self::group][.//burst[not(@object)][@particle = $in-pieces/@name]]]" />

  <xsl:template match="game/particles" mode="knows">
    <xsl:choose>
      <xsl:when test="$screen">beside a screen method=</xsl:when>
      <xsl:when test="//map/view">beside a view of a map</xsl:when>
      <xsl:when test="$breaking//sprite/*[not(self::rectangle or self::circle or self::bitmap or self::animation)] or $breaking//sprite/bitmap[line or polygon or key('picture', @from)[line or polygon]]">in pieces of what is no rectangle, circle or picture in letters</xsl:when>
      <xsl:when test="$streams/@particle = $in-pieces/@name">in pieces, in a stream</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="particle/count" mode="knows" priority="9" />
  <xsl:template match="particles/@method | particles/particle | particle/@name | particle/@class | particle/count | particle/life | particle/speed | particle/spread | particle/acceleration | particle/acceleration/x | particle/acceleration/y
      | particle/drag | particle/color | particle/size | particle/opacity | particle/pieces | particle/most | particle//random | particle//random/min | particle//random/max" mode="knows" />
  <xsl:template match="particle/sprite" mode="knows"><xsl:if test="not(bitmap) or bitmap[line or polygon or key('picture', @from)[line or polygon]]">of no picture in letters</xsl:if></xsl:template>
  <xsl:template match="object/stream | group/stream | stream/@particle | stream/across | stream/under" mode="knows" />
  <xsl:template match="burst | burst/@particle | burst/across | burst/under" mode="knows" priority="1" />
  <xsl:template match="burst[not(@object)][not(ancestor::objects)]" mode="knows" priority="2">by nothing that is there</xsl:template>
  <xsl:template match="burst/@object" mode="knows"><xsl:if test="not($kinds[ancestor-or-self::*/@name = current()] or $objects[@name = current()])">of what is not there</xsl:if></xsl:template>
  <xsl:template match="objects//variables/variable[@name = 'stream' or @name = 'gives' or @name = 'givesAcross' or @name = 'givesUnder' or @name = 'gave']" mode="knows" priority="3"><xsl:if test="$streams">named as a field of its own</xsl:if></xsl:template>

  <!-- particles.spark -->
  <xsl:template match="particle" mode="called"><xsl:text>particles.</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>

  <!-- stream: 20, gives: particles.smoke, -->
  <xsl:template match="stream" mode="fields">
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, 'stream: ')" /><xsl:apply-templates select="." mode="lead-value" />
    <xsl:text>, gives: </xsl:text><xsl:apply-templates select="/game/particles/particle[@name = current()/@particle]" mode="called" />
    <xsl:if test="across">, givesAcross: true</xsl:if>
    <xsl:if test="under">, givesUnder: true</xsl:if>
    <xsl:text>,&#10;</xsl:text>
  </xsl:template>

  <!-- burst(particles.spark, log, { across: true }); -->
  <xsl:template match="burst" mode="do" priority="1">
    <xsl:param name="it" />
    <xsl:variable name="how">
      <xsl:if test="across">, across: true</xsl:if>
      <xsl:if test="under">, under: true</xsl:if>
    </xsl:variable>
    <xsl:variable name="thrown"><xsl:text>burst(</xsl:text><xsl:apply-templates select="/game/particles/particle[@name = current()/@particle]" mode="called" /><xsl:text>, </xsl:text></xsl:variable>
    <xsl:variable name="ends"><xsl:if test="$how != ''"><xsl:value-of select="concat(', { ', substring($how, 3), ' }')" /></xsl:if>);</xsl:variable>
    <xsl:variable name="one" select="$objects[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="not(@object)"><xsl:value-of select="concat($thrown, $it, $ends)" /></xsl:when>
      <xsl:when test="$one[self::object or self::member]">
        <xsl:variable name="name"><xsl:apply-templates select="$one" mode="called" /></xsl:variable>
        <xsl:if test="$hides"><xsl:value-of select="concat('if (', $name, '.visible) ')" /></xsl:if>
        <xsl:value-of select="concat($thrown, $name, $ends)" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>for (const each of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*/@name = current()/@object]" /></xsl:call-template><xsl:text>) </xsl:text>
        <xsl:if test="$hides">if (each.visible) </xsl:if>
        <xsl:value-of select="concat($thrown, 'each', $ends)" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A number, or each particle's own between two: within(0.4, 0.9) -->
  <xsl:template match="*" mode="own-number">
    <xsl:choose>
      <xsl:when test="random and $by-table"><xsl:apply-templates select="random/max" mode="value" /></xsl:when>
      <xsl:when test="random"><xsl:text>() =&gt; within(</xsl:text><xsl:apply-templates select="random/min" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="random/max" mode="value" /><xsl:text>)</xsl:text></xsl:when>
      <xsl:when test="$by-table"><xsl:apply-templates select="." mode="value" /></xsl:when>
      <xsl:otherwise><xsl:text>() =&gt; </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="particle" mode="record">
    <xsl:variable name="line" select="',&#10;    '" />
    <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: {&#10;    life: </xsl:text>
    <xsl:apply-templates select="life" mode="own-number" />
    <xsl:if test="count"><xsl:value-of select="concat($line, 'count: ')" /><xsl:apply-templates select="count" mode="own-number" /></xsl:if>
    <xsl:if test="speed">
      <xsl:value-of select="concat($line, 'speed: ')" /><xsl:apply-templates select="speed" mode="own-number" />
      <xsl:if test="$by-table and speed/random"><xsl:text>, slowest: </xsl:text><xsl:apply-templates select="speed/random/min" mode="value" /></xsl:if>
    </xsl:if>
    <xsl:if test="spread"><xsl:value-of select="concat($line, 'spread: ')" /><xsl:apply-templates select="spread" mode="value" /></xsl:if>
    <xsl:if test="acceleration"><xsl:value-of select="concat($line, 'acceleration: { x: ')" /><xsl:apply-templates select="acceleration/x" mode="value" /><xsl:text>, y: </xsl:text><xsl:apply-templates select="acceleration/y" mode="value" /><xsl:text> }</xsl:text></xsl:if>
    <xsl:if test="drag"><xsl:value-of select="concat($line, 'drag: ')" /><xsl:apply-templates select="drag" mode="value" /><xsl:text>, // in which half its speed goes&#10;    </xsl:text></xsl:if>
    <xsl:if test="not(drag)"><xsl:value-of select="$line" /></xsl:if>
    <xsl:choose>
      <xsl:when test="sprite"><xsl:text>picture: </xsl:text><xsl:apply-templates select="sprite/bitmap" mode="picture-said"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates></xsl:when>
      <xsl:when test="pieces and not(color)"><xsl:value-of select="concat('pieces: ', normalize-space(pieces))" /></xsl:when>
      <xsl:otherwise>
        <xsl:if test="pieces"><xsl:value-of select="concat('pieces: ', normalize-space(pieces), $line)" /></xsl:if>
        <xsl:text>colors: [</xsl:text>
        <xsl:for-each select="color"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="color" /></xsl:for-each>
        <xsl:if test="not(color)">'white'</xsl:if>
        <xsl:text>]</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat($line, 'sizes: [')" />
    <xsl:for-each select="size"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:if test="not(size)"><xsl:choose>
      <xsl:when test="pieces"><xsl:value-of select="normalize-space(pieces)" /></xsl:when>
      <xsl:when test="sprite"><xsl:variable name="from" select="sprite/bitmap | key('picture', sprite/bitmap/@from)" /><xsl:value-of select="string-length(normalize-space($from/row[1])) * sum((sprite/bitmap/scale | $from/scale[not(current()/sprite/bitmap/scale)])[1]) + string-length(normalize-space($from/row[1])) * not($from/scale)" /></xsl:when>
      <xsl:otherwise>3</xsl:otherwise>
    </xsl:choose></xsl:if>
    <xsl:text>]</xsl:text>
    <xsl:if test="opacity">
      <xsl:value-of select="concat($line, 'opacities: [')" />
      <xsl:for-each select="opacity"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="value" /></xsl:for-each>
      <xsl:text>]</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat($line, 'most: ', normalize-space(most), substring('500', 1, 3 * not(most)), ',&#10;  },&#10;')" />
  </xsl:template>

  <!-- Its records: before the things, which name them. -->
  <xsl:template name="particles">
    <xsl:if test="$particles">
      <xsl:text>
// Sparks, smoke and rain: what is drawn and never touched, so that the game goes the
// same without. Each draws its own numbers</xsl:text><xsl:if test="$by-table">, but for those of a burst, which goes by a table</xsl:if><xsl:text>.
const particles = {
</xsl:text>
      <xsl:apply-templates select="$particles" mode="record" />
      <xsl:text>};
// Those there are now: of one kind, from one thing.
let flying = [];
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:variable name="there-now"><xsl:choose><xsl:when test="$staged">current().things</xsl:when><xsl:otherwise>things</xsl:otherwise></xsl:choose><xsl:value-of select="$flat" /></xsl:variable>

  <xsl:template name="particles-fly">
    <xsl:if test="$particles">
      <xsl:if test="not($by-table)"><xsl:text>
function within(low, high) {
  return low + Math.random() * (high - low);
}
</xsl:text></xsl:if>
      <xsl:text>
// Where those go that this thing makes now, and room among them: past the most, the
// oldest go.
function cloudOf(kind, thing, under, coming) {
  const alike = flying.filter(cloud =&gt; cloud.kind === kind);
  let over = alike.reduce((many, { dots }) =&gt; many + </xsl:text><xsl:value-of select="concat(substring('howMany(dots)', 1, 13 * $by-table), substring('dots.length', 1, 11 * not($by-table)))" /><xsl:text>, coming - kind.most);
  while (over &gt; 0) {
    const { dots } = alike.filter(({ dots }) =&gt; dots.length).reduce((one, other) =&gt; (other.dots[0].age &gt; one.dots[0].age ? other : one));
</xsl:text>
      <xsl:choose>
        <xsl:when test="$by-table"><xsl:text>    const gone = Math.min(over, dots[0].count ?? 1);
    if (gone === (dots[0].count ?? 1)) dots.shift();
    else dots[0].count -= gone;
    over -= gone;
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    dots.shift();
    over -= 1;
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  }
  let cloud = alike.find(each =&gt; each.thing === thing &amp;&amp; each.under === under</xsl:text><xsl:if test="$staged"> &amp;&amp; each.state === current()</xsl:if><xsl:text>);
  if (!cloud) flying.push(cloud = { kind, thing, under, </xsl:text><xsl:if test="$staged">state: current(), </xsl:if><xsl:text>dots: [] });
  return cloud.dots;
}

</xsl:text><xsl:if test="$by-table"><xsl:text>function howMany(dots) {
  return dots.reduce((many, { count }) =&gt; many + (count ?? 1), 0);
}

</xsl:text></xsl:if><xsl:text>function wayOf(degrees) {
  const turned = degrees * Math.PI / 180;
  return { x: Math.sin(turned), y: -Math.cos(turned) };
}
</xsl:text>
      <xsl:if test="$kinds/heading | $kinds/facing">
        <xsl:text>
// The way a thing is turned or faces, in degrees clockwise from up.
function facedBy(thing) {
  return </xsl:text>
      <xsl:if test="$kinds/heading">thing.heading ?? </xsl:if>
      <xsl:if test="$kinds/facing">{ right: 90, down: 180, left: 270 }[thing.facing] ?? </xsl:if>
        <xsl:text>0;
}
</xsl:text>
      </xsl:if>
      <xsl:variable name="faced"><xsl:choose><xsl:when test="$kinds/heading | $kinds/facing">facedBy(thing)</xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="raised"><xsl:if test="$aloft"> - (thing.altitude ?? 0)</xsl:if></xsl:variable>
      <xsl:choose>
        <xsl:when test="$by-table">
          <xsl:text>
// A burst is one record, whatever it throws: where each of them is follows from its
// number. What comes one at a time goes the next of the sixteen ways.
let given = 0;
function throwSome(kind, thing, count, { across, under = false } = {}, { x, y } = thing) {
  const { width, height } = across ? thing : { width: 0, height: 0 };
  count = Math.min(count, kind.most);
  cloudOf(kind, thing, under, count).push({
    x: x + (thing.width - width) / 2,
    y: y</xsl:text><xsl:value-of select="$raised" /><xsl:text> + (thing.height - height) / 2,
    width, height, heading: </xsl:text><xsl:value-of select="$faced" /><xsl:text>, age: 0, first: count === 1 ? given : 0, count,
  });
  given += count;
}
</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>
function throwSome(kind, thing, count, { across, under = false } = {}, { x, y } = thing) {
  count = Math.min(count, kind.most);
  const dots = cloudOf(kind, thing, under, count);
  for (let i = 0; i &lt; count; ++i) {
    const way = wayOf(</xsl:text><xsl:if test="$faced != '0'"><xsl:value-of select="concat($faced, ' + ')" /></xsl:if><xsl:text>within(-0.5, 0.5) * (kind.spread ?? 360));
    const speed = kind.speed?.() ?? 0;
    dots.push({
      x: x + thing.width * (across ? Math.random() : 0.5),
      y: y</xsl:text><xsl:value-of select="$raised" /><xsl:text> + thing.height * (across ? Math.random() : 0.5),
      velocityX: way.x * speed,
      velocityY: way.y * speed,
      life: kind.life(),
      age: 0,
    });
  }
}
</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="//burst">
        <xsl:text>
function burst(kind, thing, how) {
</xsl:text>
        <xsl:if test="$in-pieces"><xsl:text>  if (kind.pieces) breakUp(kind, thing, how);
  else </xsl:text></xsl:if><xsl:if test="not($in-pieces)"><xsl:text>  </xsl:text></xsl:if>
        <xsl:choose>
          <xsl:when test="$by-table">throwSome(kind, thing, Math.round(kind.count ?? 1), how);</xsl:when>
          <xsl:otherwise>throwSome(kind, thing, Math.round(kind.count?.() ?? 1), how);</xsl:otherwise>
        </xsl:choose>
        <xsl:text>
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$in-pieces"><xsl:call-template name="break-up"><xsl:with-param name="raised" select="$raised" /></xsl:call-template></xsl:if>
      <xsl:text>
// They move while what they came from is played, or the place it was in, and wait
// while another state is put over that.
function ageParticles(seconds) {
</xsl:text>
      <xsl:choose>
        <xsl:when test="$staged"><xsl:text>  const things = </xsl:text><xsl:value-of select="$there-now" /><xsl:text>;
  flying = flying.filter(({ state }) =&gt; stack.includes(state));
  for (const cloud of flying) {
    if (cloud.state !== current() &amp;&amp; !things.includes(cloud.thing)) continue;
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  for (const cloud of flying) {
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>    for (const dot of cloud.dots) dot.age += seconds;
    cloud.dots = cloud.dots.filter(({ age</xsl:text><xsl:if test="not($by-table)">, life</xsl:if><xsl:text> }) =&gt; age &lt; </xsl:text><xsl:if test="$by-table">cloud.kind.</xsl:if><xsl:text>life);
  }
  flying = flying.filter(({ dots }) =&gt; dots.length);
}
</xsl:text>
      <xsl:if test="$streams">
        <xsl:text>
// What a thing gives all the while it is there, each where it was when that was due.
function runStreams(seconds) {
  for (const thing of </xsl:text><xsl:value-of select="$there-now" /><xsl:text>) {
    if (!thing.gives) continue;
</xsl:text>
        <xsl:if test="$hides"><xsl:text>    if (!thing.visible) {
      thing.gave = undefined;
      continue;
    }
</xsl:text></xsl:if>
        <xsl:text>    const { x, y, owed } = { x: thing.x, y: thing.y, owed: 0, ...thing.gave };
    const coming = Math.max(0, thing.stream) * seconds;
    let owing = owed + Math.min(coming, thing.gives.most);
    for (let i = 1; owing &gt;= 1; ++i, --owing) {
      const share = Math.min(1, Math.max(0, (i - owed) / coming));
      const how = { across: thing.givesAcross, under: thing.givesUnder };
      throwSome(thing.gives, thing, 1, how, { x: x + (thing.x - x) * share, y: y + (thing.y - y) * share });
    }
    thing.gave = { x: thing.x, y: thing.y, owed: owing };
  }
}
</xsl:text>
      </xsl:if>
      <xsl:text>
// The number a list goes through evenly, a share of the way.
function along(numbers, share) {
  const place = share * (numbers.length - 1);
  const from = Math.min(Math.floor(place), numbers.length - 1);
  const to = Math.min(from + 1, numbers.length - 1);
  return numbers[from] + (numbers[to] - numbers[from]) * (place - from);
}

// Where one is by now, worked out from where it started.
function wentTo({ acceleration = { x: 0, y: 0 }, drag }, { x, y, velocityX, velocityY, age }) {
</xsl:text>
      <xsl:if test="$particles/drag"><xsl:text>  if (drag) {
    const loss = Math.LN2 / drag;
    const gone = (1 - Math.exp(-loss * age)) / loss;
    return { x: x + velocityX * gone + acceleration.x * (age - gone) / loss, y: y + velocityY * gone + acceleration.y * (age - gone) / loss };
  }
</xsl:text></xsl:if>
      <xsl:text>  return { x: x + velocityX * age + acceleration.x * age * age / 2, y: y + velocityY * age + acceleration.y * age * age / 2 };
}
</xsl:text>
      <xsl:if test="$by-table">
        <xsl:text>
// The dots of a burst: sixteen ways round, or over its spread, the first sixteen the
// slowest.
function dotsOf(kind, burst) {
  const rings = Math.ceil(Math.round(kind.count ?? 1) / 16);
  return Array.from({ length: burst.count }, (_, i) =&gt; {
    const number = burst.first + i;
    const turn = number % 16;
    const spread = kind.spread ?? 360;
    const way = wayOf(spread &gt;= 360 ? turn * 360 / 16 : burst.heading - spread / 2 + spread * turn / 15);
    const slowest = kind.slowest ?? kind.speed ?? 0;
    const speed = slowest + ((kind.speed ?? 0) - slowest) * (Math.floor(number / 16) % rings + 1) / rings;
    return {
      x: burst.x + burst.width * (number * 0.618034 % 1),
      y: burst.y + burst.height * (number * 0.754878 % 1),
      velocityX: way.x * speed,
      velocityY: way.y * speed,
      age: burst.age,
    };
  });
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- A thing's own picture, cut up. -->
  <xsl:template name="break-up">
    <xsl:param name="raised" />
    <xsl:variable name="turned" select="$breaking/heading" />
    <xsl:variable name="flipped" select="$mirrored and $breaking/mirror" />
    <xsl:text>
// The thing itself flies apart: its picture is cut into squares, each of the
// color in its middle, which go away from the middle of it.
function breakUp(kind, thing, { under = false } = {}) {
  const side = kind.pieces;
  const middle = { x: thing.width / 2, y: thing.height / 2 };
  const dots = [];
  for (let top = 0; top &lt; thing.height; top += side) {
    for (let left = 0; left &lt; thing.width; left += side) {
      const color = colorIn(thing, Math.min(left + side / 2, thing.width - 0.5), Math.min(top + side / 2, thing.height - 0.5));
      if (!color) continue;
      const across = left + side / 2 - middle.x;
      const down = top + side / 2 - middle.y;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$by-table"><xsl:text>      const way = wayOf(Math.round(Math.atan2(across, -down) / Math.PI * 8) * 360 / 16);
      const speed = kind.speed ?? 0;
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>      const way = wayOf(Math.atan2(across, -down) * 180 / Math.PI);
      const speed = kind.speed?.() ?? 0;
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>      dots.push({
        x: thing.x + middle.x + across,
        y: thing.y</xsl:text><xsl:value-of select="$raised" /><xsl:text> + middle.y + down,
        velocityX: way.x * speed,
        velocityY: way.y * speed,
</xsl:text><xsl:if test="not($by-table)"><xsl:text>        life: kind.life(),
</xsl:text></xsl:if><xsl:text>        age: 0,
        color,
      });
    }
  }
  dots.splice(kind.most);
  if (dots.length) cloudOf(kind, thing, under, dots.length).push(...dots);
}

// The color of a thing there, counted from its corner; none where it is clear.
function colorIn(thing, x, y) {
  const look = </xsl:text><xsl:if test="$breaking/sprite[2]">thing.looks?.[thing.look] ?? </xsl:if><xsl:text>thing;
</xsl:text>
    <xsl:variable name="pictured" select="$breaking//sprite/bitmap | $breaking//sprite/animation" />
    <xsl:if test="$pictured">
      <xsl:value-of select="concat('  const picture = ', substring('pictureOf(thing)', 1, 16 * boolean($animations)), substring('look.picture', 1, 12 * not($animations)), ';&#10;')" />
      <xsl:text>  if (picture) {&#10;</xsl:text>
      <xsl:variable name="rows"><xsl:call-template name="read-rows"><xsl:with-param name="also" select="', colors'" /></xsl:call-template></xsl:variable>
      <xsl:for-each select="$pictured[1]"><xsl:call-template name="indented-rows"><xsl:with-param name="text" select="$rows" /></xsl:call-template></xsl:for-each>
      <xsl:if test="$turned"><xsl:text>    if (thing.heading !== undefined) {
      const { x: right, y: up } = wayOf(-thing.heading);
      const across = x - thing.width / 2;
      const down = y - thing.height / 2;
      x = across * -up - down * right + rows[0].length * scale / 2;
      y = across * right + down * -up + rows.length * scale / 2;
    }
</xsl:text></xsl:if>
      <xsl:if test="$flipped"><xsl:text>    if (thing.mirror &amp;&amp; thing.toward === thing.mirror) x = thing.width - x;
</xsl:text></xsl:if>
      <xsl:value-of select="concat('    return ', substring('{ ...colors, ...thing.palette }', 1, 32 * boolean($palettes)), substring('colors', 1, 6 * not($palettes)), &quot;[rows[Math.floor(y / scale)]?.[Math.floor(x / scale)]];&#10;  }&#10;&quot;)" />
    </xsl:if>
    <xsl:if test="$breaking//sprite/circle"><xsl:text>  if (</xsl:text>
      <xsl:choose><xsl:when test="$breaking//sprite/*[not(self::circle)] and not($round-looks)">look.round &amp;&amp; </xsl:when></xsl:choose>
      <xsl:text>Math.hypot(x - thing.width / 2, y - thing.height / 2) &gt; thing.width / 2) return undefined;
</xsl:text></xsl:if>
    <xsl:text>  return look.color;
}
</xsl:text>
  </xsl:template>
  <!-- two more spaces before each line -->
  <xsl:template name="indented-rows">
    <xsl:param name="text" />
    <xsl:if test="contains($text, '&#10;')">
      <xsl:value-of select="concat('  ', substring-before($text, '&#10;'), '&#10;')" />
      <xsl:call-template name="indented-rows"><xsl:with-param name="text" select="substring-after($text, '&#10;')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- A state's things in their order, each between what flies under it and over it. -->
  <xsl:template name="particles-drawn">
    <xsl:if test="$particles">
      <xsl:text>
// All of these, each between the particles under it and those over it, then those whose
// thing is gone.
function drawWithParticles(things</xsl:text><xsl:if test="$staged">, state</xsl:if><xsl:if test="$darknesses">, isSeen = () =&gt; true</xsl:if><xsl:text>) {
  const clouds = flying</xsl:text><xsl:if test="$darknesses">.filter(({ kind }) =&gt; isSeen(kind))</xsl:if><xsl:text>;
  for (const thing of things) {
    const its = clouds.filter(cloud =&gt; cloud.thing === thing);
    for (const cloud of its) if (cloud.under) drawCloud(cloud);
    </xsl:text><xsl:if test="$darknesses">if (isSeen(thing)) </xsl:if><xsl:text>drawThing(thing);
    for (const cloud of its) if (!cloud.under) drawCloud(cloud);
  }
  for (const cloud of clouds) if (</xsl:text><xsl:if test="$staged">cloud.state === state &amp;&amp; </xsl:if><xsl:text>!things.includes(cloud.thing)) drawCloud(cloud);
}

function drawCloud({ kind, dots }) {
  for (const dot of </xsl:text><xsl:choose><xsl:when test="$by-table">dots.flatMap(each =&gt; ('count' in each ? dotsOf(kind, each) : each))</xsl:when><xsl:otherwise>dots</xsl:otherwise></xsl:choose><xsl:text>) {
    const { x, y } = wentTo(kind, dot);
    const share = dot.age / </xsl:text><xsl:if test="$by-table">kind.life</xsl:if><xsl:if test="not($by-table)">dot.life</xsl:if><xsl:text>;
    const size = along(kind.sizes, share);
</xsl:text>
      <xsl:if test="$particles/opacity"><xsl:text>    pen.globalAlpha = along(kind.opacities ?? [1], share);&#10;</xsl:text></xsl:if>
      <xsl:if test="$particles/sprite"><xsl:text>    if (kind.picture) {
      const painted = </xsl:text><xsl:choose><xsl:when test="$palettes">paintedIn(kind.picture)</xsl:when><xsl:otherwise>kind.picture.painted ??= paint(kind.picture)</xsl:otherwise></xsl:choose><xsl:text>;
      const height = size * painted.height / painted.width;
      pen.drawImage(painted, Math.round(x - size / 2), Math.round(y - height / 2), size, height);
      continue;
    }
</xsl:text></xsl:if>
      <xsl:text>    const wide = Math.max(1, Math.round(size));
    pen.fillStyle = </xsl:text>
      <xsl:if test="$in-pieces[not(color)]">dot.color ?? </xsl:if>
      <xsl:choose>
        <xsl:when test="$particles/color[2]">kind.colors[Math.min(Math.floor(share * kind.colors.length), kind.colors.length - 1)]</xsl:when>
        <xsl:otherwise>kind.colors[0]</xsl:otherwise>
      </xsl:choose>
      <xsl:text>;
    pen.fillRect(Math.round(x - size / 2), Math.round(y - size / 2), wide, wide);
  }
</xsl:text>
      <xsl:if test="$particles/opacity"><xsl:text>  pen.globalAlpha = 1;&#10;</xsl:text></xsl:if>
      <xsl:if test="not($colored)"><xsl:text>  pen.fillStyle = 'white';&#10;</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
