<?xml version="1.0" encoding="UTF-8"?>
<!-- swinging.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <swing>: a stroke round a hinge while a key is held, and back when it is let go;
     what it meets on the way is met as it turns, and goes off at the speed it has
     there. <pivot>: that hinge, the point of its picture a thing turns about, and
     whose place its <position> is. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="hinged" select="$movable[pivot]" />
  <xsl:variable name="swinging" select="$movable[actions/action/swing]" />

  <xsl:template match="object/pivot | pivot/x | pivot/y" mode="knows" />
  <xsl:template match="object/pivot" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="ancestor::map">of one of several</xsl:when>
      <xsl:when test="not(../heading) or ../sprite[2] or not(../sprite/bitmap[count(. | $lined) = count($lined)])">of what is not drawn with lines and turned</xsl:when>
      <xsl:when test="*[string(number(.)) = 'NaN'] or ../position//centered">worked out</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="action/swing | swing/@direction | swing/degrees | swing/seconds" mode="knows" />
  <xsl:template match="action/swing" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="count(.. | $driving) != count($driving)">that no key goes on with</xsl:when>
      <xsl:when test="not(ancestor::object/pivot)">of what has no <xsl:text>&lt;pivot&gt;</xsl:text></xsl:when>
      <xsl:when test="../*[2] or ancestor::actions//turn or ancestor::actions/action[swing][2]">beside something else a key does</xsl:when>
      <xsl:when test="$riders or $copied">where things ride others, or are made while the game runs</xsl:when>
      <xsl:when test="not($by-drawing) or $boxed">of what is touched by a box</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- pivot: { x: -35, y: 0 }, from the middle of its picture -->
  <xsl:template match="object" mode="swing-fields">
    <xsl:param name="indent" select="'  '" />
    <xsl:if test="pivot">
      <xsl:variable name="lines" select="(sprite/bitmap | key('picture', sprite/bitmap/@from))/line" />
      <xsl:value-of select="concat($indent, 'pivot: { x: ')" />
      <xsl:call-template name="off-middle"><xsl:with-param name="at" select="pivot/x" /><xsl:with-param name="ends" select="$lines/*/x" /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="off-middle"><xsl:with-param name="at" select="pivot/y" /><xsl:with-param name="ends" select="$lines/*/y" /></xsl:call-template>
      <xsl:text> }, // what it turns about, from the middle of its picture&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="actions/action/swing"><xsl:value-of select="concat($indent, 'stroke: 0, spin: 0,&#10;')" /></xsl:if>
  </xsl:template>
  <xsl:template name="off-middle">
    <xsl:param name="at" />
    <xsl:param name="ends" />
    <xsl:variable name="least"><xsl:for-each select="$ends"><xsl:sort select="." data-type="number" /><xsl:if test="position() = 1"><xsl:value-of select="." /></xsl:if></xsl:for-each></xsl:variable>
    <xsl:variable name="most"><xsl:for-each select="$ends"><xsl:sort select="." data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="." /></xsl:if></xsl:for-each></xsl:variable>
    <xsl:value-of select="sum($at) - ($least + $most) div 2" />
  </xsl:template>

  <!-- hang(leftflipper, 141, 539); once it is turned as it starts -->
  <xsl:template match="object[pivot]" mode="hang-again">
    <xsl:param name="it" />
    <xsl:value-of select="concat('  ', $it, '.heading = ')" /><xsl:apply-templates select="heading" mode="value" /><xsl:text>;&#10;</xsl:text>
    <xsl:if test="actions/action/swing"><xsl:value-of select="concat('  ', $it, '.stroke = 0;&#10;')" /></xsl:if>
    <xsl:value-of select="concat('  hang(', $it, ', ')" />
    <xsl:apply-templates select="position/x" mode="value" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="position/y" mode="value" /><xsl:text>);&#10;</xsl:text>
  </xsl:template>

  <!-- swing(leftflipper, down.flip, 30, -60, 0.1, seconds); -->
  <xsl:template match="swing" mode="drive">
    <xsl:param name="it" />
    <xsl:value-of select="concat('  swing(', $it, ', down.')" /><xsl:call-template name="drive-key" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="ancestor::object/heading" mode="value" />
    <xsl:text>, </xsl:text><xsl:if test="@direction = 'counterclockwise'">-</xsl:if>
    <xsl:apply-templates select="degrees" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates>
    <xsl:text>, </xsl:text><xsl:apply-templates select="seconds" mode="value" />
    <xsl:text>, seconds);&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="swing" mode="function-of">
    <xsl:text>
// So much of a stroke of `degrees`, that lasts so many seconds, as this frame lets it:
// on while held, and back again. It is still at both ends and fastest half way.
function swing(thing, isHeld, from, degrees, lasts, seconds) {
  const stroke = Math.max(0, Math.min(1, thing.stroke + (isHeld ? seconds : -seconds) / lasts));
  thing.spin = 0;
  if (stroke === thing.stroke) return;
  thing.stroke = stroke;
  const turned = degrees * (1 - cosine(180 * stroke)) / 2;
  thing.spin = (from + turned - thing.heading) / seconds;
}
</xsl:text>
  </xsl:template>

  <xsl:template name="swinging">
    <xsl:if test="$hinged">
      <xsl:text>
// Where on the screen the point is that a thing turns about.
function hingeOf({ x, y, width, height, heading, pivot }) {
  return {
    x: x + width / 2 + pivot.x * cosine(heading) - pivot.y * sine(heading),
    y: y + height / 2 + pivot.x * sine(heading) + pivot.y * cosine(heading),
  };
}

// Put so that the point it turns about is there.
function hang(thing, x, y) {
  const hinge = hingeOf(thing);
  thing.x += x - hinge.x;
  thing.y += y - hinge.y;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$swinging">
      <xsl:text>
// On for so many seconds: along the way it goes, and round.
function moveOn(thing, seconds) {
  thing.x += thing.velocityX * seconds;
  thing.y += thing.velocityY * seconds;
  if (!thing.spin) return;
  const hinge = hingeOf(thing);
  thing.heading += thing.spin * seconds;
  hang(thing, hinge.x, hinge.y);
}

// How fast a thing goes at that point of it: when it swings, the faster the further
// out the point is.
function speedAt(thing, point) {
  const { velocityX, velocityY, spin } = thing;
  if (!spin) return { x: velocityX, y: velocityY };
  const hinge = hingeOf(thing);
  const turning = spin * Math.PI / 180;
  return { x: velocityX - (point.y - hinge.y) * turning, y: velocityY + (point.x - hinge.x) * turning };
}

function middleOfBox({ x, y, width, height }) {
  return { x: x + width / 2, y: y + height / 2 };
}

// As touching, of two of which one swings: looked for at every half pixel of what goes
// furthest, and from there closer and closer.
function turningMeeting(thing, other, seconds) {
  const after = (one, time) => {
    const later = { ...one };
    moveOn(later, time);
    return later;
  };
  const touch = time => areOver(after(thing, time), after(other, time));
  const speed = speedAt(thing, middleOfBox(other));
  const otherSpeed = speedAt(other, middleOfBox(thing));
  const across = speed.x - otherSpeed.x;
  const down = speed.y - otherSpeed.y;
  const side = Math.abs(across) > Math.abs(down)
    ? (across > 0 ? 'right' : 'left')
    : (down > 0 ? 'bottom' : 'top');
  if (touch(0)) return { time: 0, side };

  // how far the tip of what swings goes in a second
  const tipSpeed = ({ spin, width, height, pivot }) =>
    spin ? Math.abs(spin) * Math.PI / 180 * (Math.hypot(width, height) / 2 + Math.hypot(pivot.x, pivot.y)) : 0;
  const goes = Math.hypot(thing.velocityX - other.velocityX, thing.velocityY - other.velocityY);
  const looks = Math.max(1, Math.ceil(2 * (goes + tipSpeed(thing) + tipSpeed(other)) * seconds));
  for (let look = 1; look &lt;= looks; ++look) {
    let time = seconds * look / looks;
    if (!touch(time)) continue;
    let before = seconds * (look - 1) / looks;
    for (let closer = 0; closer &lt; 8; ++closer) {
      const half = (before + time) / 2;
      if (touch(half)) time = half;
      else before = half;
    }
    return { time, side };
  }
  return undefined;
}

// Whether what is drawn of the one is over what is drawn of the other.
function areOver(thing, other) {
  const over = (its, that) =>
    its.x &lt; that.x + that.width &amp;&amp; that.x &lt; its.x + its.width
    &amp;&amp; its.y &lt; that.y + that.height &amp;&amp; that.y &lt; its.y + its.height;
  if (!over(thing, other)) return false;
  const otherParts = solidParts(other</xsl:text><xsl:if test="$discs">, thing.drawn</xsl:if><xsl:text>);
  return solidParts(thing</xsl:text><xsl:if test="$discs">, other.drawn</xsl:if><xsl:text>).some(part => otherParts.some(otherPart => over(part, otherPart)));
}

// How far the one has to go that way for what is drawn of the two not to overlap.
function howDeep(thing, other, way) {
  const isClear = far => !areOver({ ...thing, x: thing.x + way.x * far, y: thing.y + way.y * far }, other);
  let far = 0;
  while (!isClear(far) &amp;&amp; far &lt; thing.width + thing.height) far += 0.5;
  let near = Math.max(0, far - 0.5);
  for (let closer = 0; closer &lt; 6 &amp;&amp; far > 0; ++closer) {
    const half = (near + far) / 2;
    if (isClear(half)) far = half;
    else near = half;
  }
  return far;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
