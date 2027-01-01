<?xml version="1.0" encoding="UTF-8"?>
<!-- pulls.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <sums><pulls>: how what a thing gains in speed is added up over a frame. How much of
     it comes before the move and how much after is all there is to it: half and half
     (exact), all after (euler) or all before (symplectic). With verlet, the usual way, a
     <pull> is looked at again where the move ended, for the second half.
     <speeds method="pixels">: what goes, goes whole pixels a tick. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="sums/pulls | sums/pulls/@class | sums/pulls/@method | sums/speeds/@method" mode="knows" />
  <xsl:template match="sums/speeds" mode="knows" priority="1"><xsl:if test="@method = 'pixels' and $small-steps">in small steps</xsl:if></xsl:template>

  <xsl:variable name="ways-to-pull" select="/game/sums/pulls" />
  <xsl:variable name="usual-pull"><xsl:choose>
    <xsl:when test="$ways-to-pull[not(@class)]"><xsl:value-of select="$ways-to-pull[not(@class)]/@method" /></xsl:when>
    <xsl:otherwise>verlet</xsl:otherwise>
  </xsl:choose></xsl:variable>

  <!-- when a thing gains its speed: in halves, before it moves, after it, or each its own share -->
  <xsl:variable name="gains-when"><xsl:choose>
    <xsl:when test="$ways-to-pull[@class] and $ways-to-pull[@method = 'euler' or @method = 'symplectic']">each</xsl:when>
    <xsl:when test="$usual-pull = 'euler'">after</xsl:when>
    <xsl:when test="$usual-pull = 'symplectic'">before</xsl:when>
    <xsl:otherwise>halves</xsl:otherwise>
  </xsl:choose></xsl:variable>
  <!-- of a function that changes speeds -->
  <xsl:variable name="gained-span"><xsl:choose><xsl:when test="$gains-when = 'each'">whole, before</xsl:when><xsl:otherwise>seconds</xsl:otherwise></xsl:choose></xsl:variable>

  <xsl:template match="object | group | member" mode="pull-way">
    <xsl:variable name="class" select="(ancestor-or-self::*/@class)[last()]" />
    <xsl:choose>
      <xsl:when test="$ways-to-pull[@class = $class]"><xsl:value-of select="$ways-to-pull[@class = $class]/@method" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$usual-pull" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="pulled-twice" select="$pulled and ($usual-pull = 'verlet' or $ways-to-pull/@method = 'verlet')" />

  <!-- early: 0 -->
  <xsl:template name="early-field">
    <xsl:param name="indent" />
    <xsl:if test="$gains-when = 'each'">
      <xsl:variable name="way"><xsl:apply-templates select="." mode="pull-way" /></xsl:variable>
      <xsl:if test="$way = 'euler' or $way = 'symplectic'"><xsl:value-of select="concat($indent, 'early: ', substring('1, // all it gains in speed comes before it moves', 1, 99 * ($way = 'symplectic')), substring('1 / 1024, // what it gains in speed comes after it moves, and only leans on it before', 1, 99 * ($way = 'euler')), '&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- changeSpeeds(seconds / 2); moveAll(seconds); changeSpeeds(seconds / 2); -->
  <xsl:template name="gain-and-move">
    <xsl:param name="verb" />
    <xsl:variable name="again" select="substring('  pullAgain();&#10;', 1, 99 * boolean($pulled-twice))" />
    <xsl:choose>
      <xsl:when test="$gains-when = 'halves'"><xsl:value-of select="concat('  ', $verb, '(seconds / 2);&#10;  moveAll(seconds);&#10;', $again, '  ', $verb, '(seconds / 2);&#10;')" /></xsl:when>
      <xsl:when test="$gains-when = 'each'"><xsl:value-of select="concat('  ', $verb, '(seconds, true);&#10;  moveAll(seconds);&#10;', $again, '  ', $verb, '(seconds, false);&#10;')" /></xsl:when>
      <xsl:when test="$gains-when = 'before'"><xsl:value-of select="concat('  ', $verb, '(seconds);&#10;  moveAll(seconds);&#10;')" /></xsl:when>
      <xsl:when test="$touches"><xsl:value-of select="concat('  ', $verb, '(seconds / 1024); // it only leans that way, so that what stands on something still touches it&#10;  moveAll(seconds);&#10;  ', $verb, '(seconds * 1023 / 1024);&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  moveAll(seconds);&#10;  ', $verb, '(seconds);&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="gain-note">
    <xsl:choose>
      <xsl:when test="$gains-when = 'each'">  // what is gained in speed comes before the move, after it or half and half: each its own way&#10;</xsl:when>
      <xsl:otherwise>  // what is gained in speed comes all <xsl:value-of select="$gains-when" /> the move&#10;</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="adding-up">
    <xsl:if test="$gains-when = 'each' and ($speeding or $aloft)"><xsl:text>
// The share of what a thing gains in speed that comes before it moves, or after it.
function shareOfGain({ early = 0.5 }, before) {
  return before ? early : 1 - early;
}
</xsl:text></xsl:if>
    <xsl:if test="$pulled-twice"><xsl:text>
// The pulls again from where the move ended, for the second half of what is gained: so
// what goes round another stays on its way round.
function pullAgain() {
  for (const thing of </xsl:text><xsl:call-template name="drawn-list" /><xsl:text>) {
    if (!thing.pulledBy) continue;
    const { other, push, x, y } = thing.pulledBy;
    const now = wayTo(thing, other);
    thing.accelerationX += (now.x - x) * push;
    thing.accelerationY += (now.y - y) * push;
    thing.pulledBy = undefined;
  }
}
</xsl:text></xsl:if>
    <xsl:if test="$whole-speeds"><xsl:text>
// So far in a tick, in whole pixels: what goes less than one goes one every few ticks.
// In the others it only leans that way, so that what stands on something still touches it.
let ticks = 0;
function wholePixels(distance) {
  const far = Math.abs(distance);
  if (far &gt;= 1) return Math.sign(distance) * Math.round(far + 0.001); // the faster when right between two
  return far &gt;= 0.0001 &amp;&amp; ticks % Math.round(1 / far - 0.001) === 0 ? Math.sign(distance) : distance * 1e-6;
}

// How fast each goes in the next so many seconds of a tick; of one that is on its way,
// only when a touch has sent it another.
function setPaces(movers, seconds, onWay) {
  if (seconds &lt;= 0) return;
  for (const thing of movers) {
    const { velocityX, velocityY</xsl:text><xsl:if test="$striding">, stride = 1</xsl:if><xsl:if test="$riders">, riding</xsl:if><xsl:text> } = thing;
    const goesX = velocityX</xsl:text><xsl:call-template name="all-it-goes"><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>;
    const goesY = velocityY</xsl:text><xsl:call-template name="all-it-goes"><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>;
    if (onWay &amp;&amp; thing.pacedX === goesX &amp;&amp; thing.pacedY === goesY) continue;
    thing.pacedX = goesX;
    thing.pacedY = goesY;
    thing.paceX = </xsl:text><xsl:call-template name="a-pace"><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>;
    thing.paceY = </xsl:text><xsl:call-template name="a-pace"><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>;
  }
}
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="all-it-goes">
    <xsl:param name="axis" />
    <xsl:if test="$striding"> * stride</xsl:if>
    <xsl:if test="$riders"><xsl:value-of select="concat(' + (riding?.velocity', $axis, ' ?? 0)')" /></xsl:if>
  </xsl:template>
  <xsl:template name="a-pace">
    <xsl:param name="axis" />
    <xsl:if test="$riders">(</xsl:if>
    <xsl:value-of select="concat('wholePixels(velocity', $axis, substring(' * stride', 1, 9 * boolean($striding)), ' * seconds)')" />
    <xsl:if test="$riders"><xsl:value-of select="concat(' + wholePixels((riding?.velocity', $axis, ' ?? 0) * seconds))')" /></xsl:if>
    <xsl:text> / seconds</xsl:text>
  </xsl:template>
</xsl:stylesheet>
