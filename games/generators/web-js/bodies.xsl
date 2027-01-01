<?xml version="1.0" encoding="UTF-8"?>
<!-- bodies.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <body> and <tie>: the fields of each, the solver that pushes, turns and ties them, and
     where a frame calls it. They meet all else as any thing does. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="bodies" select="$kinds[(. | ancestor::group)/body]" />
  <!-- the states they are in -->
  <xsl:variable name="bodied-states" select="$states[objects//body]" />

  <!-- body: { corners: boxOf(44, 28), struck: 0, resting: 0 }, -->
  <xsl:template match="*" mode="body-fields">
    <xsl:param name="indent" />
    <xsl:variable name="body" select="(. | ancestor::group)/body" />
    <xsl:if test="$body">
      <xsl:variable name="look" select="sprite[1]/* | sprite[1]/animation/frame[1]/bitmap" />
      <xsl:variable name="bitmap" select="$look/self::bitmap" />
      <xsl:variable name="polygon" select="$bitmap/polygon[count(../polygon) = 1]" />
      <xsl:value-of select="concat($indent, 'body: { ')" />
      <xsl:choose>
        <xsl:when test="$look/self::circle">radius: <xsl:apply-templates select="$look/self::circle/radius" mode="value" /></xsl:when>
        <xsl:otherwise>
          <xsl:text>corners: </xsl:text><xsl:value-of select="concat(substring('cornersFrom(', 1, 12 * boolean($polygon)), substring('boxOf(', 1, 6 * not($polygon)))" />
          <xsl:choose>
            <xsl:when test="$bitmap/@drawn-width"><xsl:value-of select="concat($bitmap/@drawn-width, ', ', $bitmap/@drawn-height)" /></xsl:when>
            <xsl:otherwise><xsl:apply-templates select="$look[width][1]/width" mode="value" />, <xsl:apply-templates select="$look[width][1]/height" mode="value" /></xsl:otherwise>
          </xsl:choose>
          <xsl:if test="$polygon"><xsl:text>, [</xsl:text><xsl:for-each select="$polygon/point"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>{ x: </xsl:text><xsl:apply-templates select="x" mode="value" /><xsl:text>, y: </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:text> }</xsl:text></xsl:for-each><xsl:text>]</xsl:text></xsl:if>
          <xsl:text>)</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$body/upright">, upright: true, walks: 0</xsl:if>
      <xsl:for-each select="$body/bounce">, bounce: <xsl:apply-templates select="." mode="value" /></xsl:for-each>
      <xsl:text>, struck: 0, resting: 0 },&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- its <position> is where its picture lies upright, in the middle of its square -->
  <xsl:template name="square-margin">
    <xsl:param name="axis" />
    <xsl:param name="half" />
    <xsl:variable name="bitmap" select="(sprite[1] | parent::group[current()/self::member]/sprite[1])//bitmap[@drawn-width]" />
    <xsl:if test="$bitmap and $half and not($half/centered)">
      <xsl:variable name="margin" select="($bitmap[1]/width - $bitmap[1]/@drawn-width) div 2 * ($axis = 'x') + ($bitmap[1]/height - $bitmap[1]/@drawn-height) div 2 * ($axis = 'y')" />
      <xsl:if test="$margin != 0"><xsl:value-of select="concat(' - ', $margin)" /></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- what holds two together is seen where it lies -->
  <xsl:template match="object[tie]" mode="fields" priority="3">
    <xsl:variable name="tie" select="tie" />
    <xsl:variable name="kind" select="tie/pin | tie/rod | tie/spring | tie/rope" />
    <xsl:text>  visible: true,&#10;  color: </xsl:text><xsl:apply-templates select="$kind/color" mode="color" /><xsl:if test="not($kind/color)">'white'</xsl:if><xsl:text>,&#10;</xsl:text>
    <xsl:for-each select="mass"><xsl:text>  mass: </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="acceleration/*"><xsl:value-of select="concat('  acceleration', translate(name(), 'xy', 'XY'), ': ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
    <xsl:value-of select="concat('  tie: {&#10;    kind: ', $quote, name($kind), $quote)" />
    <xsl:if test="$kind/self::rope"><xsl:text>, links: </xsl:text><xsl:apply-templates select="$kind/links" mode="value" /><xsl:if test="not($kind/links)">10</xsl:if></xsl:if>
    <xsl:for-each select="$kind/length | $kind/bounces | tie/holds"><xsl:value-of select="concat(', ', name(), ': ')" /><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <!-- when a twentieth of it is left -->
    <xsl:if test="$kind/bounces"><xsl:text>, damping: </xsl:text><xsl:choose><xsl:when test="$kind/fade"><xsl:text>3 / (2 * Math.PI * </xsl:text><xsl:apply-templates select="$kind/bounces" mode="value"><xsl:with-param name="wrap" select="2" /></xsl:apply-templates> * <xsl:apply-templates select="$kind/fade" mode="value"><xsl:with-param name="wrap" select="2" /></xsl:apply-templates>)</xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose></xsl:if>
    <xsl:text>, thickness: </xsl:text><xsl:apply-templates select="$kind/thickness" mode="value" /><xsl:if test="not($kind/thickness)">1</xsl:if><xsl:text>,&#10;</xsl:text>
    <xsl:for-each select="tie/from | tie/to">
      <xsl:value-of select="concat('    on', translate(substring(name(), 1, 1), 'ft', 'FT'), substring(name(), 2), ': { x: ')" /><xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if><xsl:text>, y: </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if><xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>    tied: 0, pull: 0, strands: [],&#10;  },&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="object[tie]/*[self::tie or self::collisions or self::mass or self::acceleration]" mode="knows" priority="5">
    <xsl:if test="self::tie and not(($objects | $kinds | $families)[not(ancestor::map)]/@name = @from and ($objects | $kinds | $families)[not(ancestor::map)]/@name = @to)">of what is no one thing, or not there</xsl:if>
  </xsl:template>

  <!-- plank.heading = 17.2; plank.body.fresh = true; -->
  <xsl:template match="object | member" mode="body-back" />
  <xsl:template match="*[(. | ancestor::group)/body][(. | ancestor::group)/mass]" mode="body-back">
    <xsl:param name="it" />
    <xsl:for-each select="(. | ancestor::group)/heading[1]"><xsl:value-of select="concat('  ', $it, '.heading = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    <xsl:value-of select="concat('  ', $it, '.body.fresh = true;&#10;')" />
  </xsl:template>
  <!-- a <reset /> of its own ties it again, wherever it stands -->
  <xsl:template match="object[tie]/actions/action//condition//reset[not(@*)]" mode="knows" priority="3" />
  <xsl:template match="object[tie]/actions/action//condition//reset[not(@*)]" mode="do" priority="3"><xsl:text>tieAgain(</xsl:text><xsl:apply-templates select="ancestor::object[1]" mode="called" /><xsl:text>);</xsl:text></xsl:template>
  <xsl:template match="object[tie]" mode="back" priority="2"><xsl:text>  tieAgain(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>);&#10;</xsl:text></xsl:template>

  <xsl:template match="cut" mode="do">
    <xsl:param name="it" />
    <xsl:text>cut(</xsl:text>
    <xsl:choose>
      <xsl:when test="@object"><xsl:apply-templates select="$ties[@name = current()/@object]" mode="called" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$it" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- as moveAll() begins, and ends -->
  <xsl:template name="bodies-go">
    <xsl:param name="list" />
    <xsl:if test="$bodies">
      <xsl:variable name="indent" select="substring('    ', 1, 2 + 2 * $staged)" />
      <xsl:if test="$staged">
        <xsl:text>  const withBodies = </xsl:text>
        <xsl:for-each select="$bodied-states"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat('current() === states.', @name)" /></xsl:for-each>
        <xsl:text>;&#10;  if (withBodies) {&#10;</xsl:text>
      </xsl:if>
      <xsl:value-of select="concat($indent, 'bodies.take(', $list, ', seconds);&#10;')" />
      <xsl:for-each select="$ties">
        <xsl:value-of select="$indent" />
        <xsl:if test="$bodied-states[2]"><xsl:value-of select="concat('if (current() === states.', ancestor::state/@name, ') ')" /></xsl:if>
        <xsl:text>bodies.hang(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>, </xsl:text>
        <xsl:for-each select="tie/@from | tie/@to"><xsl:sort select="name()" /><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>[</xsl:text><xsl:call-template name="listed"><xsl:with-param name="things" select="$objects[@name = current()] | ($kinds | $families/descendant::*)[self::group][not(group)][ancestor-or-self::group/@name = current()]" /></xsl:call-template><xsl:text>]</xsl:text></xsl:for-each>
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat($indent, 'bodies.play(seconds); // the move takes each to where that left it&#10;')" />
      <xsl:if test="$staged"><xsl:text>  }&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="bodies-settle">
    <xsl:if test="$bodies"><xsl:value-of select="concat('  ', substring('if (withBodies) ', 1, 99 * $staged), 'bodies.settle();&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template name="draw-tie">
    <xsl:if test="$ties"><xsl:text>
// What holds two together, where it lies now.
function drawTie({ tie: { strands, thickness }, color }) {
  pen.strokeStyle = color;
  pen.lineWidth = thickness;
  pen.beginPath();
  for (const { from, to } of strands) {
    pen.moveTo(from.x, from.y);
    pen.lineTo(to.x, to.y);
  }
  pen.stroke();
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="body-shapes">
    <xsl:if test="$bodies">
      <xsl:text>
// The corners of a box of that size from its middle, clockwise.
function boxOf(width, height) {
  return [{ x: -width / 2, y: -height / 2 }, { x: width / 2, y: -height / 2 }, { x: width / 2, y: height / 2 }, { x: -width / 2, y: height / 2 }];
}
</xsl:text>
      <xsl:if test="$bodies//polygon"><xsl:text>
// Those corners from the middle of a picture of that size, clockwise.
function cornersFrom(width, height, corners) {
  const area = corners.reduce((sum, { x, y }, index) => {
    const next = corners[(index + 1) % corners.length];
    return sum + x * next.y - y * next.x;
  }, 0);
  const placed = corners.map(({ x, y }) => ({ x: x - width / 2, y: y - height / 2 }));
  return area &lt; 0 ? placed.reverse() : placed;
}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="solver">
    <xsl:if test="$bodies">
// Things that stack, topple<xsl:if test="$ties"> and hang</xsl:if>: shapes and balls that push each other, and
// turn. All that touch<xsl:if test="$ties"> or are tied</xsl:if> are gone over in turn, each pushing its two until
// neither goes into the other, in many small steps a frame; what overlaps a little is
// pushed out softly, so that a pile does not shake.
const bodies = (() => {
  // Two this near are looked at, and kept from going into each other before they have.
  const closeBy = 4;
  // As near as this over one another they lie flush, whatever is beside them: what
  // slides along a row of boxes does not catch on their sides.
  const flush = 0.5;
  // Two may overlap by this much, so that what lies on another keeps touching it.
  const mayOverlap = 0.1;
  // What overlaps more is pushed out no faster than this.
  const pushOutSpeed = 300;
<xsl:if test="$ties">  // Nor is what was pulled from its tie drawn back faster than this.
  const pullInSpeed = 3000;
</xsl:if>  // Slower than this for half a second, all that lies together comes to rest.
  const still = 4;
  const soonAtRest = 0.5;
  // Of two that say nothing of it.
  const usualFriction = 0.5;
<xsl:if test="$by-rounds">  // What is firm needs more room to lie in.
  const firmlyOverlaps = 0.5;
  // How much of what it is out by comes back in a step.
  const shareBack = 0.2;
  const rounds = 20;
</xsl:if><xsl:if test="$by-places">  // How often everything is gone over in a step.
  const sweeps = 5;
<xsl:if test="$ties">  // How much of what it is out by a tie takes back in one. All at once it would pull as
  // hard as one that holds ever may, for a tenth of a pixel.
  const tieShare = 0.1;
</xsl:if></xsl:if>  const stepsASecond = <xsl:value-of select="$body-steps" />;
  const degree = Math.PI / 180;

  let solids = [];
  let touches = [];
<xsl:if test="$ties">  let laidTies = [];
</xsl:if>  let strikes = [];
  let heaps = 0;
  let lastStep = 0;
  let backward = false;

  const dot = (one, other) => one.x * other.x + one.y * other.y;
  const cross = (one, other) => one.x * other.y - one.y * other.x;
  const lengthOf = ({ x, y }) => Math.hypot(x, y);
  const less = (one, other) => ({ x: one.x - other.x, y: one.y - other.y });
  const times = ({ x, y }, by) => ({ x: x * by, y: y * by });
  const clamp = (value, low, high) => Math.min(Math.max(value, low), high);
  const middleOf = thing => ({ x: thing.x + thing.width / 2, y: thing.y + thing.height / 2 });

  function turned({ x, y }, angle) {
    const across = Math.cos(angle);
    const down = Math.sin(angle);
    return { x: x * across - y * down, y: x * down + y * across };
  }

  function place(solid, on) {
    const arm = turned(on, solid.angle);
    return { x: solid.x + arm.x, y: solid.y + arm.y };
  }

  // How fast the second goes from the first, each at its arm.
  function parting(first, firstArm, second, secondArm) {
    return {
      x: second.speedX - secondArm.y * second.spin - first.speedX + firstArm.y * first.spin,
      y: second.speedY + secondArm.x * second.spin - first.speedY - firstArm.x * first.spin,
    };
  }

  // How much speed a push of one that way gives the two between them.
  function give(first, firstArm, second, secondArm, way) {
    const of = (solid, arm) => solid.asleep ? 0 : solid.lightness + solid.turnability * cross(arm, way) ** 2;
    return of(first, firstArm) + of(second, secondArm);
  }

  // A push on the second, and as much back on the first.
  function pushApart(first, firstArm, second, secondArm, by) {
    if (!first.asleep) {
      first.speedX -= by.x * first.lightness;
      first.speedY -= by.y * first.lightness;
      first.spin -= first.turnability * cross(firstArm, by);
    }
    if (!second.asleep) {
      second.speedX += by.x * second.lightness;
      second.speedY += by.y * second.lightness;
      second.spin += second.turnability * cross(secondArm, by);
    }
  }

  // A push that gives way like a spring, so many times a second.
  function softness(bounces, damping, step) {
    const rate = 2 * Math.PI * bounces;
    const stiff = 2 * damping + step * rate;
    const gives = step * rate * stiff;
    return { speed: rate / stiff, mass: gives / (1 + gives), lag: 1 / (1 + gives) };
  }
  const hard = { speed: 0, mass: 1, lag: 0 };

  function newSolid(thing) {
    return { thing, link: false, corners: [], radius: 0, reach: 0, centre: { x: 0, y: 0 }, lightness: 0, turnability: 0,
      x: 0, y: 0, angle: 0, speedX: 0, speedY: 0, spin: 0, pull: { x: 0, y: 0 }<xsl:choose><xsl:when test="$flowing">, flow: { x: 0, y: 0 }</xsl:when><xsl:otherwise><xsl:if test="$upright-bodies">, flow: { x: 0, y: 0 }</xsl:if></xsl:otherwise></xsl:choose>,
      there: true, known: false, disturbed: true, placed: true, asleep: false, quiet: 0, heap: 0 };
  }

  function solidOf(thing) {
    let solid = solids.find(({ thing: one, link }) => one === thing &amp;&amp; !link);
    if (solid) return solid;
    solid = newSolid(thing);
    solids.push(solid);
    shape(solid);
    put(solid);
    return solid;
  }

  // Its corners round its centre of mass, and how hard it is to move and to turn.
  function shape(solid) {
    const { thing, thing: { body } } = solid;
    solid.radius = solid.reach = body.radius ?? 0;
    let turning = solid.radius ** 2 / 2;
    if (body.corners) {
      // in triangles from its middle
      let area = 0;
      turning = 0;
      body.corners.forEach((a, index) => {
        const b = body.corners[(index + 1) % body.corners.length];
        const twice = cross(a, b);
        area += twice / 2;
        solid.centre.x += (a.x + b.x) * twice / 6;
        solid.centre.y += (a.y + b.y) * twice / 6;
        turning += twice * (dot(a, a) + dot(a, b) + dot(b, b)) / 12;
      });
      solid.centre = times(solid.centre, 1 / area);
      turning = turning / area - dot(solid.centre, solid.centre);
      solid.corners = body.corners.map(corner => less(corner, solid.centre));
      solid.reach = Math.max(...solid.corners.map(lengthOf));
    }
    solid.lightness = thing.mass > 0 ? 1 / thing.mass : 0;
    solid.turnability = <xsl:if test="$upright-bodies">body.upright ? 0 : </xsl:if>solid.lightness / turning;
  }

  function put(solid) {
    solid.angle = (solid.thing.heading ?? 0) * degree;
    const middle = middleOf(solid.thing);
    const centre = turned(solid.centre, solid.angle);
    solid.x = middle.x + centre.x;
    solid.y = middle.y + centre.y;
  }

  // Takes the bodies among these as they are now, before they are gone on with.
  function take(things, seconds) {
    strikes = [];
    for (const solid of solids) solid.there = solid.link;
    for (const thing of things) {
      if (!thing.body<xsl:if test="$hides"> || !thing.visible</xsl:if>) continue;
      const solid = solidOf(thing);
      const known = solid.known &amp;&amp; !thing.body.fresh;
      thing.body.fresh = false;
      solid.known = solid.there = true;
<xsl:choose><xsl:when test="$flowing">      solid.flow = { x: thing.flowX ?? 0, y: thing.flowY ?? 0 };
</xsl:when><xsl:otherwise><xsl:if test="$upright-bodies">      solid.flow = { x: 0, y: 0 };
</xsl:if></xsl:otherwise></xsl:choose>      if (solid.lightness === 0) {
        // it goes its own way, and what it touches feels how
        const { x, y, angle } = solid;
        put(solid);
        solid.speedX = thing.velocityX;
        solid.speedY = thing.velocityY;
<xsl:if test="$swinging">        solid.spin = (thing.spin ?? 0) * degree;
</xsl:if>        solid.disturbed = Math.hypot(solid.x - x, solid.y - y) > 0.01 || solid.angle !== angle
          || solid.speedX !== 0 || solid.speedY !== 0<xsl:if test="$flowing"> || solid.flow.x !== 0 || solid.flow.y !== 0</xsl:if>;
        continue;
      }

      if (!known) solid.spin = 0;
      solid.placed = !known || thing.x !== solid.left || thing.y !== solid.top || solid.turnability > 0 &amp;&amp; thing.heading !== solid.heading;
      solid.disturbed = solid.placed;
      if (solid.placed) put(solid);
<xsl:if test="$upright-bodies">      const walks = thing.body.walks ?? 0;
      solid.flow.x -= walks; // it pushes off what it stands on
      solid.disturbed ||= walks !== 0;
</xsl:if>      if (!known || thing.velocityX !== solid.leftX || thing.velocityY !== solid.leftY) {
        solid.speedX = thing.velocityX;
        solid.speedY = thing.velocityY;
        solid.disturbed = true;
      }
<xsl:if test="$upright-bodies">      if (thing.body.upright &amp;&amp; !thing.body.stands) solid.speedX = walks;
</xsl:if>      solid.pull = { x: thing.accelerationX ?? 0, y: thing.accelerationY ?? 0 };
<xsl:if test="$dragged">      const halfLife = <xsl:if test="$surfaces">thing.under?.drag ?? </xsl:if>thing.drag;
      if (halfLife > 0 &amp;&amp; (!solid.asleep || solid.disturbed)) {
        const rate = Math.LN2 / halfLife * seconds;
        const keeps = Math.exp(-rate);
        solid.speedX *= keeps;
        solid.speedY *= keeps;
        solid.spin *= keeps;
        solid.pull = times(solid.pull, (1 - keeps) / rate);
      }
</xsl:if>    }

    // what lay on or hung from one that left falls
    const left = solid => solid &amp;&amp; !solid.there;
    for (const { first, second } of touches) {
      if (left(first) || first.disturbed) wake(second);
      if (left(second) || second.disturbed) wake(first);
    }
    for (const solid of solids) if (solid.disturbed) wake(solid);
    touches = touches.filter(({ first, second }) => !left(first) &amp;&amp; !left(second) &amp;&amp; !first.placed &amp;&amp; !second.placed);
<xsl:if test="$ties">    for (const laid of laidTies) {
      if (!left(laid.first) &amp;&amp; !left(laid.second)) continue;
      for (const each of [laid.first, laid.second]) if (each?.there) wake(each);
      laid.parted = laid.tie.parted = true;
      laid.tie.tied = laid.tie.pull = 0;
      laid.bonds = laid.bonds.filter(({ first, second }) => !left(first) &amp;&amp; !left(second));
      if (left(laid.first)) laid.first = undefined;
      if (left(laid.second)) laid.second = undefined;
    }
</xsl:if>    solids = solids.filter(({ there }) => there);
  }

  // With all that lies or hangs together with it.
  function wake(sleeper) {
    if (!sleeper.asleep) return;
    for (const solid of solids) {
      if (!solid.asleep || solid.heap !== sleeper.heap || solid === sleeper) continue;
      solid.asleep = false;
      solid.quiet = 0;
    }
    sleeper.asleep = false;
    sleeper.quiet = 0;
  }
<xsl:if test="$ties">
  // Ties the first of the one and the nearest to it of the other, unless it is tied or
  // has parted.
  function hang(rope, from, to) {
    const { tie } = rope;
    const laid = laidTies.find(each => each.tie === tie);
<xsl:if test="$touched-ties">    tie.touchedAt = undefined;
</xsl:if>    if (tie.parted) {
      if (laid) part(laid);
      return;
    }
    if (laid &amp;&amp; tie.tied &amp;&amp; !putApart(laid)) return;
    const there = ({ visible, gone }) => visible !== false &amp;&amp; !gone;
    const first = from.find(there);
    const middle = first &amp;&amp; middleOf(first);
    const far = other => lengthOf(less(middleOf(other), middle));
    const others = first ? to.filter(other => other !== first &amp;&amp; there(other)) : [];
    if (laid) {
      stir(laid);
      touches = touches.filter(touch => touch.first.thing !== rope &amp;&amp; touch.second.thing !== rope);
      solids = solids.filter(({ thing }) => thing !== rope);
      laidTies = laidTies.filter(each => each !== laid);
    }
    tie.strands = [];
    if (others.length === 0) return;
    const second = others.reduce((nearest, other) => far(other) &lt; far(nearest) ? other : nearest);
    const fresh = { rope, tie, first: solidOf(first), second: solidOf(second), links: [], bonds: [], parted: false };
    laidTies.push(fresh);
    lay(fresh);
    stir(fresh);
    tie.tied = 1;
  }

  // The two are tied anew, or no longer: what slept so wakes.
  function stir({ first, second }) {
    if (first) wake(first);
    if (second) wake(second);
  }

  // Whether an end was put somewhere else, off the links.
  function putApart({ first, second, onFirst, onSecond, links, bonds }) {
    if (links.length === 0) return false;
    const start = lengthOf(less(place(first, onFirst), links[0]));
    const end = lengthOf(less(place(second, onSecond), links.at(-1)));
    return Math.max(start, end) > 2 * bonds.at(-1).length + 20;
  }

  // From the one to the other as they are now: a pin at one point of both, the rest as
  // long as they are apart unless it has a length, and a rope longer than that bent in
  // between.
  function lay(laid) {
    const { rope, tie, first, second } = laid;
    const zero = { x: 0, y: 0 };
    laid.onFirst = less(tie.onFrom ?? zero, first.centre);
    laid.onSecond = less(tie.onTo ?? zero, second.centre);
    const start = place(first, laid.onFirst);
    const end = place(second, laid.onSecond);
    const far = lengthOf(less(end, start));
    const length = tie.length || far;
    const bond = (one, other, onOne, onOther, kind, far) => ({ kind, first: one, second: other, onFirst: onOne, onSecond: onOther, length: far, given: zero, pulling: 0 });
    const whole = bond(first, second, laid.onFirst, laid.onSecond, tie.kind, length);
    laid.bonds = [whole];
<xsl:if test="$pins">    if (tie.kind === 'pin') {
      // where one is written the other is held there
      if (!tie.onFrom) whole.onFirst = turned(less(end, first), -first.angle);
      else if (!tie.onTo) whole.onSecond = turned(less(start, second), -second.angle);
    }
</xsl:if>    if (tie.kind !== 'rope' || tie.links &lt; 2) return;

    // the two no further apart than all of it, however heavy, and links that weigh next
    // to nothing beside what hangs on them, unless they say
    whole.whole = true;
    const heavier = (second.thing.mass ?? 0) >= (first.thing.mass ?? 0) ? second.thing : first.thing;
    const weighs = <xsl:if test="$ties/mass">rope.mass ? rope.mass / tie.links : </xsl:if>heavier.mass ? heavier.mass / 50 : 1;
    const pulled = <xsl:if test="$ties/acceleration">rope.accelerationX || rope.accelerationY ? rope : </xsl:if>heavier;
    const pull = { x: pulled.accelerationX ?? 0, y: pulled.accelerationY ?? 0 };
    const down = lengthOf(pull) > 0 ? times(pull, 1 / lengthOf(pull)) : { x: 0, y: 1 };
    const sag = Math.sqrt(Math.max(0, length ** 2 - far ** 2) / 4);
    const bend = { x: (start.x + end.x) / 2 + down.x * sag, y: (start.y + end.y) / 2 + down.y * sag };
    const between = (from, to, share) => from + (to - from) * share;
    for (let number = 1; number &lt; tie.links; ++number) {
      const along = 2 * number / tie.links;
      const link = Object.assign(newSolid(rope), { link: true, radius: tie.thickness / 2, reach: tie.thickness / 2, lightness: 1 / weighs, pull });
      link.x = along &lt; 1 ? between(start.x, bend.x, along) : between(bend.x, end.x, along - 1);
      link.y = along &lt; 1 ? between(start.y, bend.y, along) : between(bend.y, end.y, along - 1);
      link.speedX = between(first.speedX, second.speedX, along / 2);
      link.speedY = between(first.speedY, second.speedY, along / 2);
      solids.push(link);
      laid.links.push(link);
    }
    const all = [first, ...laid.links, second];
    for (let number = 1; number &lt; all.length; ++number) {
      laid.bonds.push(bond(all[number - 1], all[number], number === 1 ? laid.onFirst : zero, number === tie.links ? laid.onSecond : zero, 'rope', length / tie.links));
    }
  }

  // Takes the piece where it was cut out of a rope, or the middle one; what else ties
  // lets go whole.
  function part(laid) {
    if (laid.parted) return;
    laid.parted = true;
    stir(laid);
    const pieces = laid.bonds.filter(({ whole }) => !whole);
    let gap = pieces[Math.floor((pieces.length - 1) / 2)];
<xsl:if test="$touched-ties">    const at = laid.tie.cutAt;
    if (at) {
      const far = bond => {
        const from = place(bond.first, bond.onFirst);
        const to = place(bond.second, bond.onSecond);
        return Math.hypot((from.x + to.x) / 2 - at.x, (from.y + to.y) / 2 - at.y);
      };
      gap = pieces.reduce((nearest, bond) => far(bond) &lt; far(nearest) ? bond : nearest);
    }
</xsl:if>    laid.bonds = laid.links.length ? pieces.filter(bond => bond !== gap) : [];
  }

  // Where the ties lie now, and how hard they are pulled.
  function readTies() {
    for (const { rope, tie, links, bonds } of laidTies) {
      tie.strands = bonds.filter(({ whole, kind }) => !whole &amp;&amp; kind !== 'pin')
        .map(bond => ({ from: place(bond.first, bond.onFirst), to: place(bond.second, bond.onSecond) }));
      if (tie.parted) continue;
      tie.pull = bonds[0].pulling + (links.length ? Math.min(bonds[1].pulling, bonds.at(-1).pulling) : 0);
<xsl:if test="$holding-ties">      if (tie.holds &amp;&amp; tie.pull > tie.holds) cut(rope);
</xsl:if>    }
  }
</xsl:if>
  // Straight out of an edge of a shape.
  function edgeOut(shape, from) {
    const edge = less(shape[(from + 1) % shape.length], shape[from]);
    const length = lengthOf(edge);
    return { x: edge.y / length, y: -edge.x / length };
  }

  // The edge that the other is furthest out of; but one across the way they are pulled,
  // that it lies flush with.
  function furthest(shape, other, down) {
    let best = { from: 0, out: -Infinity };
    let lies;
    for (let from = 0; from &lt; shape.length; ++from) {
      const out = edgeOut(shape, from);
      const least = Math.min(...other.map(corner => dot(less(corner, shape[from]), out)));
      if (least > best.out) best = { from, out: least };
      if (Math.abs(least) &lt; flush &amp;&amp; Math.abs(dot(out, down)) > 0.7) lies = { from, out: least };
    }
    return lies ?? best;
  }

  // How two touch, or are about to: the way out of the first, and one or two points of
  // it. A point is kept on each one unturned, from its centre.
  function touchOf(first, second) {
    const touch = { first, second, out: undefined, points: [], touched: false };
    const add = (corner, onFirst, onSecond) => touch.points.push({
      corner, // which met, to know it again
      onFirst: turned(less(onFirst, first), -first.angle),
      onSecond: turned(less(onSecond, second), -second.angle),
      push: 0, rub: 0, // given across the touch, and along it
      closing: 0, fresh: true,
    });
    const cornersOf = solid => solid.corners.map(corner => place(solid, corner));

    if (!first.corners.length &amp;&amp; !second.corners.length) {
      const apart = less(second, first);
      const far = lengthOf(apart);
      if (far - first.radius - second.radius > closeBy) return undefined;
      const out = far > 0 ? times(apart, 1 / far) : { x: 0, y: -1 };
      touch.out = out;
      add(0, { x: first.x + out.x * first.radius, y: first.y + out.y * first.radius }, { x: second.x - out.x * second.radius, y: second.y - out.y * second.radius });
      return touch;
    }
    if (!first.corners.length || !second.corners.length) {
      const ballFirst = !first.corners.length;
      const ball = ballFirst ? first : second;
      const shape = cornersOf(ballFirst ? second : first);
      const edge = furthest(shape, [ball], { x: 0, y: 0 });
      const from = shape[edge.from];
      const along = less(shape[(edge.from + 1) % shape.length], from);
      const share = clamp(dot(less(ball, from), along) / dot(along, along), 0, 1);
      const nearest = { x: from.x + along.x * share, y: from.y + along.y * share };
      const apart = less(ball, nearest);
      const far = lengthOf(apart);
      const inside = edge.out &lt;= 0 || far === 0;
      if (edge.out - ball.radius > closeBy || !inside &amp;&amp; far - ball.radius > closeBy) return undefined;
      const out = inside ? edgeOut(shape, edge.from) : times(apart, 1 / far);
      const rim = less(ball, times(out, ball.radius));
      touch.out = ballFirst ? times(out, -1) : out;
      if (ballFirst) add(0, rim, nearest);
      else add(0, nearest, rim);
      return touch;
    }

    const pull = first.lightness > 0 ? first.pull : second.pull;
    const down = lengthOf(pull) > 0 ? times(pull, 1 / lengthOf(pull)) : pull;
    const one = cornersOf(first);
    const other = cornersOf(second);
    const ofFirst = furthest(one, other, down);
    if (ofFirst.out > closeBy) return undefined;
    const ofSecond = furthest(other, one, down);
    if (ofSecond.out > closeBy) return undefined;

    // that of the first unless the second's is clearly better, so that two lying flat do
    // not change over from step to step
    const bySecond = ofSecond.out > ofFirst.out + 0.01;
    const flat = bySecond ? other : one;
    const met = bySecond ? one : other;
    const edge = (bySecond ? ofSecond : ofFirst).from;
    const from = flat[edge];
    const whole = less(flat[(edge + 1) % flat.length], from);
    const length = lengthOf(whole);
    const along = times(whole, 1 / length);
    const out = edgeOut(flat, edge);
    touch.out = bySecond ? times(out, -1) : out;

    // the edge of the other that faces it most, cut to what lies over it
    const facings = met.map((_, index) => dot(edgeOut(met, index), out));
    const facing = facings.indexOf(Math.min(...facings));
    const a = met[facing];
    const b = met[(facing + 1) % met.length];
    const startsAt = dot(less(a, from), along);
    const endsAt = dot(less(b, from), along);
    if (Math.max(startsAt, endsAt) &lt; 0 || Math.min(startsAt, endsAt) > length) return undefined;
    const corner = 2 * (edge * 64 + facing) + (bySecond ? 8192 : 0);
    [startsAt, endsAt].forEach((where, end) => {
      const share = startsAt === endsAt ? 0 : clamp((clamp(where, 0, length) - startsAt) / (endsAt - startsAt), 0, 1);
      const at = { x: a.x + (b.x - a.x) * share, y: a.y + (b.y - a.y) * share };
      const over = dot(less(at, from), out);
      if (over > closeBy) return;
      const under = less(at, times(out, over));
      if (bySecond) add(corner + end, at, under);
      else add(corner + end, under, at);
    });
    return touch.points.length ? touch : undefined;
  }
<xsl:if test="$ties">
  // What is pinned together overlaps, and a rope does not touch its own two.
  function areTied(one, other) {
    return laidTies.some(({ rope, tie, first, second, parted }) => {
      const isEnd = solid => solid === first || solid === second;
      if (isEnd(one) &amp;&amp; isEnd(other)) return tie.kind === 'pin' &amp;&amp; !parted;
      return isEnd(one) &amp;&amp; other.thing === rope || isEnd(other) &amp;&amp; one.thing === rope;
    });
  }
</xsl:if>
  // Every two near enough to touch, a point that met in the last step going on from the
  // push it had.
  function findTouches() {
    const earlier = touches;
    touches = [];
    const stays = ({ lightness, asleep }) => lightness === 0 || asleep;
    solids.forEach((first, index) => {
      for (let next = index + 1; next &lt; solids.length; ++next) {
        const second = solids[next];
        const reach = first.reach + second.reach + closeBy;
        if (Math.abs(second.x - first.x) > reach || Math.abs(second.y - first.y) > reach) continue;
        const was = earlier.find(touch => touch.first === first &amp;&amp; touch.second === second);
        if (stays(first) &amp;&amp; stays(second)) {
          if (was) touches.push(was); // for when they wake
          continue;
        }
<xsl:if test="$untouched">        if (first.thing.touchable === false || second.thing.touchable === false) continue;
</xsl:if><xsl:if test="$ties">        if (first.link &amp;&amp; second.link || areTied(first, second)) continue;
</xsl:if>        const met = touchOf(first, second);
        if (!met) continue;
        met.friction = first.thing.friction === undefined || second.thing.friction === undefined
          ? first.thing.friction ?? second.thing.friction ?? usualFriction
          : Math.min(first.thing.friction, second.thing.friction);
        met.bounce = <xsl:choose><xsl:when test="$bouncy-bodies">Math.max(first.thing.body?.bounce ?? 0, second.thing.body?.bounce ?? 0)</xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose>;
        met.settles = Math.max(lengthOf(first.pull), lengthOf(second.pull)) * 4 / 60; // closing slower than this it does not bounce
<xsl:if test="$upright-bodies">        for (const walker of [first, second]) {
          // a walker does not cling to a wall it walks against
          if (walker.thing.body?.upright &amp;&amp; Math.abs(dot(met.out, walker.pull)) &lt; lengthOf(walker.pull) / 2) met.friction = 0;
        }
</xsl:if>        if (was) {
          met.touched = was.touched;
          for (const point of met.points) {
            const old = was.points.find(({ corner }) => corner === point.corner);
            if (!old) continue;
            point.push = old.push;
            point.rub = old.rub;
            point.fresh = old.fresh &amp;&amp; old.push === 0;
          }
        }
        touches.push(met);
      }
    });
  }

  // Each begins with the push it ended the last step with: a pile that stood is nearly
  // right at once.
  function startAgain() {
<xsl:if test="$ties and not($by-places)">    for (const { bonds } of laidTies) {
      for (const bond of bonds) {
        const { first, second, onFirst, onSecond } = bond;
        const apart = less(place(second, onSecond), place(first, onFirst));
        const far = lengthOf(apart);
        // along the way the two lie now, not as they lay
        if (<xsl:if test="$pins">bond.kind !== 'pin' &amp;&amp; </xsl:if>far > 1e-9) bond.given = times(apart, dot(bond.given, apart) / (far * far));
        pushApart(first, turned(onFirst, first.angle), second, turned(onSecond, second.angle), bond.given);
      }
    }
</xsl:if>    for (const { first, second, out, points } of touches) {
      for (const point of points) {
        point.firstArm = turned(point.onFirst, first.angle);
        point.secondArm = turned(point.onSecond, second.angle);
        point.closing = -dot(parting(first, point.firstArm, second, point.secondArm), out);
      }
    }
<xsl:if test="not($by-places)">    for (const { first, second, out, points } of touches) {
      for (const { firstArm, secondArm, push, rub } of points) {
        pushApart(first, firstArm, second, secondArm, { x: out.x * push - out.y * rub, y: out.y * push + out.x * rub });
      }
    }
</xsl:if>  }

<xsl:choose><xsl:when test="$by-places"><xsl:if test="$springs">  // A spring by its pull alone, once a step: places know no softness.
  function pullSprings(step) {
    for (const { tie, bonds } of laidTies) {
      for (const bond of bonds) {
        const { first, second } = bond;
        if (bond.kind !== 'spring') continue;
        const firstArm = turned(bond.onFirst, first.angle);
        const secondArm = turned(bond.onSecond, second.angle);
        const apart = { x: second.x + secondArm.x - first.x - firstArm.x, y: second.y + secondArm.y - first.y - firstArm.y };
        const far = lengthOf(apart);
        const way = times(apart, 1 / Math.max(far, 1e-9));
        const gives = give(first, firstArm, second, secondArm, way);
        if (gives &lt;= 0) continue;
        const soft = softness(tie.bounces, tie.damping, step);
        bond.given = times(way, -soft.mass * (dot(parting(first, firstArm, second, secondArm), way) + soft.speed * (far - bond.length)) / gives);
        pushApart(first, firstArm, second, secondArm, bond.given);
      }
    }
  }

</xsl:if>  // Moves the second, and the first as much back.
  function shift(first, firstArm, second, secondArm, by) {
    if (!first.asleep) {
      first.x -= by.x * first.lightness;
      first.y -= by.y * first.lightness;
      first.angle -= first.turnability * cross(firstArm, by);
    }
    if (!second.asleep) {
      second.x += by.x * second.lightness;
      second.y += by.y * second.lightness;
      second.angle += second.turnability * cross(secondArm, by);
    }
  }

  // Moved out of each other, and back along each other by as much as friction holds. What
  // it gave is kept as the push that would have done it.
  function holdTouch({ first, second, out, friction, points }, step) {
    const along = { x: -out.y, y: out.x };
    const went = (solid, on) => {
      const now = place(solid, on);
      const was = turned(on, solid.stepAngle);
      return { x: now.x - solid.stepX - was.x<xsl:if test="$flowing or $upright-bodies"> + solid.flow.x * step</xsl:if>, y: now.y - solid.stepY - was.y<xsl:if test="$flowing or $upright-bodies"> + solid.flow.y * step</xsl:if> };
    };
    for (const point of backward ? points.toReversed() : points) {
      const firstArm = turned(point.onFirst, first.angle);
      const secondArm = turned(point.onSecond, second.angle);
      const gives = give(first, firstArm, second, secondArm, out);
      const apart = (second.x + secondArm.x - first.x - firstArm.x) * out.x + (second.y + secondArm.y - first.y - firstArm.y) * out.y;
      if (gives &lt;= 0 || apart >= 0) continue;
      const by = Math.min(-apart, pushOutSpeed * step) / gives;
      shift(first, firstArm, second, secondArm, times(out, by));
      point.push += by / step;

      const slid = dot(less(went(second, point.onSecond), went(first, point.onFirst)), along);
      const most = friction * point.push;
      const rubbed = point.rub;
      point.rub = clamp(rubbed - slid / give(first, firstArm, second, secondArm, along) / step, -most, most);
      shift(first, firstArm, second, secondArm, times(along, (point.rub - rubbed) * step));
    }
  }

  // Two that were moved apart do not fly apart for it.
  function keepTogether() {
    for (const { first, second, out, points } of touches) {
      for (const { onFirst, onSecond, push } of points) {
        if (push &lt;= 0) continue;
        const firstArm = turned(onFirst, first.angle);
        const secondArm = turned(onSecond, second.angle);
        const gives = give(first, firstArm, second, secondArm, out);
        const parts = dot(parting(first, firstArm, second, secondArm), out);
        if (gives > 0 &amp;&amp; parts > 0) pushApart(first, firstArm, second, secondArm, times(out, -parts / gives));
      }
    }
  }
<xsl:if test="$ties">
  // The two as their tie has them.
  function holdBond(bond, step) {
    const { kind, first, second } = bond;
<xsl:if test="$springs">    if (kind === 'spring') return;
</xsl:if>    const firstArm = turned(bond.onFirst, first.angle);
    const secondArm = turned(bond.onSecond, second.angle);
    const apart = { x: second.x + secondArm.x - first.x - firstArm.x, y: second.y + secondArm.y - first.y - firstArm.y };
    const far = lengthOf(apart);
    const wrong = <xsl:if test="$pins">kind === 'pin' ? far : </xsl:if>far - bond.length;
    if (far &lt; 1e-9 || kind === 'rope' &amp;&amp; wrong &lt; 0) return;
    const way = times(apart, 1 / far);
    const gives = give(first, firstArm, second, secondArm, way);
    if (gives &lt;= 0) return;
    const by = times(way, -tieShare * clamp(wrong, -pullInSpeed * step, pullInSpeed * step) / gives);
    bond.given = { x: bond.given.x + by.x / step, y: bond.given.y + by.y / step };
    shift(first, firstArm, second, secondArm, by);
  }
</xsl:if><xsl:text>
</xsl:text></xsl:when><xsl:otherwise>  // Out of each other, and slowed along each other by friction. With pushOut what
  // overlaps is brought apart softly; without, the speed that gave it is taken off again.
  function holdTouch({ first, second, out, friction, points }, step, pushOut) {
    const along = { x: -out.y, y: out.x };
    for (const point of points) {
      const firstArm = turned(point.onFirst, first.angle);
      const secondArm = turned(point.onSecond, second.angle);
      const gives = give(first, firstArm, second, secondArm, out);
      if (gives &lt;= 0) return;
      const apart = (second.x + secondArm.x - first.x - firstArm.x) * out.x + (second.y + secondArm.y - first.y - firstArm.y) * out.y;
      let soft = hard;
      let speed = 0;
      if (apart > 0) {
        speed = apart / step;
      } else if (pushOut) {
        soft = <xsl:choose><xsl:when test="$by-rounds">{ ...hard, speed: shareBack / step }</xsl:when><xsl:otherwise>softness(Math.min(60, 0.25 / step), 10, step)</xsl:otherwise></xsl:choose>;
        speed = Math.max(soft.speed * Math.min(0, apart + <xsl:choose><xsl:when test="$by-rounds">firmlyOverlaps</xsl:when><xsl:otherwise>mayOverlap</xsl:otherwise></xsl:choose>), -pushOutSpeed);
      }
      const closing = dot(parting(first, firstArm, second, secondArm), out);
      const had = point.push;
      point.push = Math.max(0, had - soft.mass * (closing + speed) / gives - soft.lag * had);
      pushApart(first, firstArm, second, secondArm, times(out, point.push - had));

      const slides = dot(parting(first, firstArm, second, secondArm), along)<xsl:if test="$flowing or $upright-bodies"> + dot(less(second.flow, first.flow), along)</xsl:if>;
      const rubbed = point.rub;
      const most = friction * point.push;
      point.rub = clamp(rubbed - slides / give(first, firstArm, second, secondArm, along), -most, most);
      pushApart(first, firstArm, second, secondArm, times(along, point.rub - rubbed));
    }
  }
<xsl:if test="$ties">
  // The two as their tie has them.
  function holdBond(bond, step, pushOut) {
    const { kind, first, second, given } = bond;
    const firstArm = turned(bond.onFirst, first.angle);
    const secondArm = turned(bond.onSecond, second.angle);
    const apart = { x: second.x + secondArm.x - first.x - firstArm.x, y: second.y + secondArm.y - first.y - firstArm.y };
    const speeds = parting(first, firstArm, second, secondArm);
    const tied = <xsl:choose><xsl:when test="$by-rounds">{ ...hard, speed: shareBack / step }</xsl:when><xsl:otherwise>softness(Math.min(60, 0.25 / step), 2, step)</xsl:otherwise></xsl:choose>;
<xsl:if test="$pins">    if (kind === 'pin') {
      // across and down at once: each gives some of the other, by the turning
      const a = give(first, firstArm, second, secondArm, { x: 1, y: 0 });
      const d = give(first, firstArm, second, secondArm, { x: 0, y: 1 });
      const b = (give(first, firstArm, second, secondArm, { x: 1, y: 1 }) - a - d) / 2;
      const whole = a * d - b * b;
      if (whole &lt;= 0) return;
      const soft = pushOut ? tied : hard;
      const back = times(apart, soft.speed);
      const most = Math.min(1, pullInSpeed / Math.max(lengthOf(back), 1e-9));
      const wrong = { x: speeds.x + back.x * most, y: speeds.y + back.y * most };
      const by = {
        x: (b * wrong.y - d * wrong.x) * soft.mass / whole - given.x * soft.lag,
        y: (b * wrong.x - a * wrong.y) * soft.mass / whole - given.y * soft.lag,
      };
      bond.given = { x: given.x + by.x, y: given.y + by.y };
      pushApart(first, firstArm, second, secondArm, by);
      return;
    }
</xsl:if>    const far = lengthOf(apart);
    if (far &lt; 1e-9) return;
    const way = times(apart, 1 / far);
    const gives = give(first, firstArm, second, secondArm, way);
    if (gives &lt;= 0) return;
    const wrong = far - bond.length;
    const had = dot(given, way);
    let now = had;
<xsl:if test="$springs">    if (kind === 'spring') {
      if (!pushOut) return; // it is soft all the time
      now -= bond.soft.mass * (dot(speeds, way) + bond.soft.speed * wrong) / gives + bond.soft.lag * had;
      bond.given = times(way, now);
      pushApart(first, firstArm, second, secondArm, times(way, now - had));
      return;
    }
</xsl:if>    const hangs = kind === 'rope' &amp;&amp; wrong &lt; 0;
    const soft = pushOut &amp;&amp; !hangs ? tied : hard;
    const speed = hangs ? wrong / step : clamp(soft.speed * wrong, -pullInSpeed, pullInSpeed);
    now -= soft.mass * (dot(speeds, way) + speed) / gives + soft.lag * had;
    if (kind === 'rope') now = Math.min(now, 0); // it draws, and does not push
    bond.given = times(way, now);
    pushApart(first, firstArm, second, secondArm, times(way, now - had));
  }
</xsl:if><xsl:text>
</xsl:text></xsl:otherwise></xsl:choose>  // All of them once, the other way round each time so that a pile does not lean the way
  // it is gone over.
  function holdAll(step<xsl:if test="not($by-places)">, pushOut</xsl:if>) {
    const inTurn = list => backward ? list.toReversed() : list;
<xsl:if test="$ties">    for (const { bonds } of laidTies) for (const bond of inTurn(bonds)) holdBond(bond, step<xsl:if test="not($by-places)">, pushOut</xsl:if>);
</xsl:if>    for (const touch of inTurn(touches)) holdTouch(touch, step<xsl:if test="not($by-places)">, pushOut</xsl:if>);
  }

  // What struck in this step is kept to be told, and sent back by its bounce.
  function bounceOff() {
    for (const touch of touches) {
      const { first, second, out } = touch;
      for (const point of touch.points) {
        if (point.push &lt;= 0) continue;
        const lands = point.fresh;
        const begins = !touch.touched;
        point.fresh = false;
        touch.touched = true;
        if (!lands || !begins &amp;&amp; point.closing &lt;= touch.settles) continue;

        const told = strikes.find(({ one, other }) => one === first.thing &amp;&amp; other === second.thing);
        if (told) told.speed = Math.max(told.speed, point.closing);
        else strikes.push({ one: first.thing, other: second.thing, out, speed: Math.max(0, point.closing) });
        const firstArm = turned(point.onFirst, first.angle);
        const secondArm = turned(point.onSecond, second.angle);
<xsl:if test="$touched-ties">        for (const { link, thing } of [first, second]) if (link) thing.tie.touchedAt = { x: second.x + secondArm.x, y: second.y + secondArm.y };
</xsl:if>        if (touch.bounce &lt;= 0 || point.closing &lt;= touch.settles) continue;
        const now = -dot(parting(first, firstArm, second, secondArm), out);
        const more = Math.max(-point.push, (now + touch.bounce * point.closing) / give(first, firstArm, second, secondArm, out));
        pushApart(first, firstArm, second, secondArm, times(out, more));
        point.push = point.rub = 0; // it flies off
      }
    }
  }

  const presses = ({ points }) => points.some(({ push }) => push > 0);

  // All that touch or are tied lie together, and come to rest once every one of them has
  // been still for a while. What nothing moves joins no two.
  function sleep(seconds) {
    const under = new Map();
    const rootOf = solid => {
      while (under.has(solid)) solid = under.get(solid);
      return solid;
    };
    const join = ({ first, second }) => {
      if (first.lightness === 0 || second.lightness === 0) return;
      const one = rootOf(first);
      const other = rootOf(second);
      if (one !== other) under.set(other, one);
    };
    touches.filter(presses).forEach(join);
<xsl:if test="$ties">    for (const { bonds } of laidTies) bonds.forEach(join);
</xsl:if>    const quiet = new Map();
    const movable = solids.filter(({ lightness }) => lightness > 0);
    for (const solid of movable) {
      const isStill = Math.hypot(solid.speedX, solid.speedY) &lt; still &amp;&amp; Math.abs(solid.spin) * solid.reach &lt; still;
      solid.quiet = isStill ? solid.quiet + seconds : 0;
      const root = rootOf(solid);
      quiet.set(root, Math.min(quiet.get(root) ?? Infinity, solid.quiet));
    }
    const heapOf = new Map();
    for (const solid of movable) {
      const root = rootOf(solid);
      if (solid.asleep || quiet.get(root) &lt; soonAtRest) continue;
      if (!heapOf.has(root)) heapOf.set(root, ++heaps);
      Object.assign(solid, { asleep: true, heap: heapOf.get(root), speedX: 0, speedY: 0, spin: 0 });
    }
  }

  // Goes on so long, and gives each the speed that takes it in this frame to where it
  // then is.
  function play(seconds) {
    const steps = Math.max(1, Math.ceil(stepsASecond * seconds - 1e-6));
    const step = seconds / steps;
    if (step &lt;= 0) return;
    const share = lastStep > 0 ? step / lastStep : 1; // a push is for so long a step
    lastStep = step;
    for (const touch of touches) {
      touch.touched = presses(touch);
      for (const point of touch.points) {
        point.push *= share;
        point.rub *= share;
      }
    }
<xsl:if test="$ties">    for (const { tie, links, bonds } of laidTies) {
      for (const bond of bonds) {
        bond.given = times(bond.given, share);
        bond.pulling = 0;
<xsl:if test="$springs">        if (bond.kind === 'spring') bond.soft = softness(tie.bounces, tie.damping, step);
</xsl:if>      }
      // left alone, a rope comes to hang still
      for (const link of links) {
        link.speedX *= Math.exp(-3 * seconds);
        link.speedY *= Math.exp(-3 * seconds);
      }
    }
</xsl:if>
    for (let number = 0; number &lt; steps; ++number) {
      findTouches();
      for (const { first, second, out, points } of touches) {
        // one that is hit wakes
        const goes = solid => !solid.asleep &amp;&amp; (solid.lightness > 0 || solid.speedX !== 0 || solid.speedY !== 0 || solid.spin !== 0);
        const pressed = ({ onFirst, onSecond }) => dot(less(place(second, onSecond), place(first, onFirst)), out) &lt; mayOverlap;
        if (first.asleep === second.asleep || !points.some(pressed)) continue;
        if (goes(first)) wake(second);
        if (goes(second)) wake(first);
      }
      for (const solid of solids) {
        if (solid.asleep) continue;
        solid.speedX += solid.pull.x * step;
        solid.speedY += solid.pull.y * step;
      }
<xsl:if test="$by-places">      const atRest = ({ asleep, lightness }) => asleep || lightness === 0;
<xsl:if test="$ties">      for (const { bonds } of laidTies) {
        for (const bond of bonds) {
          // between two at rest it pulls as it did
          if (!atRest(bond.first) || !atRest(bond.second)) bond.given = { x: 0, y: 0 };
        }
      }
</xsl:if><xsl:if test="$springs">      pullSprings(step);
</xsl:if>      for (const { first, second, points } of touches) {
        if (atRest(first) &amp;&amp; atRest(second)) continue;
        for (const point of points) point.push = point.rub = 0;
      }
</xsl:if>      startAgain();
<xsl:if test="$by-rounds">      for (let round = 0; round &lt; rounds; ++round) {
        holdAll(step, true);
        backward = !backward;
      }
</xsl:if><xsl:if test="not($by-rounds or $by-places)">      holdAll(step, true);
      backward = !backward;
</xsl:if>      for (const solid of solids) {
<xsl:if test="$by-places">        Object.assign(solid, { stepX: solid.x, stepY: solid.y, stepAngle: solid.angle });
</xsl:if>        if (solid.asleep) continue;
        solid.x += solid.speedX * step;
        solid.y += solid.speedY * step;
        solid.angle += solid.spin * step;
      }
<xsl:if test="$by-places">      for (let sweep = 0; sweep &lt; sweeps; ++sweep) {
        holdAll(step);
        backward = !backward;
      }
      for (const solid of solids) {
        if (solid.asleep || solid.lightness === 0) continue;
        solid.speedX = (solid.x - solid.stepX) / step;
        solid.speedY = (solid.y - solid.stepY) / step;
        solid.spin = (solid.angle - solid.stepAngle) / step;
      }
      keepTogether();
</xsl:if><xsl:if test="not($by-rounds or $by-places)">      holdAll(step, false);
      if (number % 2 === 1) backward = !backward;
</xsl:if>      bounceOff();
<xsl:if test="$ties">      for (const { bonds } of laidTies) for (const bond of bonds) bond.pulling += lengthOf(bond.given) / step / steps;
</xsl:if>    }
<xsl:if test="$by-places">    // two that lie on each other need not be apart by the last step: they touch all the same
    for (const { touched, points } of touches) if (touched &amp;&amp; points[0].push === 0) points[0].push = 1e-9;
</xsl:if>    sleep(seconds);
<xsl:if test="$ties">    readTies();
</xsl:if>
    for (const solid of solids) {
      solid.disturbed = solid.placed = false;
      if (solid.lightness === 0 || solid.link) continue;
      const { thing, thing: { body } } = solid;
<xsl:if test="$upright-bodies">      body.stands = touches.some(touch => {
        const up = dot(touch.out, solid.pull) * (touch.first === solid ? 1 : touch.second === solid ? -1 : 0);
        return presses(touch) &amp;&amp; up > lengthOf(solid.pull) / 2;
      });
</xsl:if>      const centre = turned(solid.centre, solid.angle);
      solid.left = solid.x - centre.x - thing.width / 2;
      solid.top = solid.y - centre.y - thing.height / 2;
      solid.leftX = solid.speedX;
      solid.leftY = solid.speedY;
      solid.goesX = thing.velocityX = (solid.left - thing.x) / seconds;
      solid.goesY = thing.velocityY = (solid.top - thing.y) / seconds;
      if (solid.turnability > 0) solid.heading = thing.heading = (solid.angle / degree % 360 + 360) % 360;
      body.justRested = solid.asleep &amp;&amp; !body.resting;
      body.resting = solid.asleep ? 1 : 0;
    }
  }

  // After the move: each exactly there, at the speed it has, unless a rule had it
  // otherwise; and then the rules of each two that struck each other.
  function settle() {
    for (const solid of solids) {
      const { thing } = solid;
      if (solid.lightness === 0 || solid.link || thing.velocityX !== solid.goesX || thing.velocityY !== solid.goesY) continue;
      thing.velocityX = solid.leftX;
      thing.velocityY = solid.leftY;
      if (Math.hypot(thing.x - solid.left, thing.y - solid.top) &lt; 0.01) {
        thing.x = solid.left;
        thing.y = solid.top;
      }
    }
    for (const { one, other, speed } of strikes) {
      for (const { body } of [one, other]) if (body) body.struck = speed;
    }
<xsl:if test="$touches">    for (const { one, other, out } of strikes) {
      if ([one, other].some(({ visible, gone }) => visible === false || gone)) continue;
      const side = Math.abs(out.y) >= Math.abs(out.x) ? (out.y &lt; 0 ? 'top' : 'bottom') : out.x &lt; 0 ? 'left' : 'right';
      one.touches?.(one, other, side);
      other.touches?.(other, one, opposite[side]);
    }
</xsl:if>  }

  return { take, <xsl:if test="$ties">hang, </xsl:if>play, settle };
})();
<xsl:if test="$ties"><xsl:if test="$tie-cuts or $holding-ties">
// Parts a tie: a rope where it was touched, or in the middle.
function cut({ tie }) {
  if (tie.parted) return;
  tie.parted = true;
  tie.tied = tie.pull = 0;
<xsl:if test="$touched-ties">  tie.cutAt = tie.touchedAt;
</xsl:if>}
</xsl:if>
// To be tied again, from where its two are then.
function tieAgain({ tie }) {
  tie.tied = 0;
  tie.parted = false;
}
</xsl:if><xsl:text>
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
