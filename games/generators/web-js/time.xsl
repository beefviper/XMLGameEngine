<?xml version="1.0" encoding="UTF-8"?>
<!-- time.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <time>: a game that moves in ticks of one length. frame() hands the time that passed
     on to advance() in ticks, or one a frame at most; with <between /> what is drawn is
     part way from one tick to the next. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/time | time/@method | time/rate | time/between" mode="knows" />

  <xsl:variable name="whole-speeds" select="/game/sums/speeds/@method = 'pixels'" />
  <xsl:variable name="in-ticks" select="/game/time[@method != 'passed'] or $whole-speeds" />
  <xsl:variable name="part-way" select="boolean(/game/time[@method != 'passed']/between)" />

  <xsl:template name="a-tick">
    <xsl:text>1 / </xsl:text>
    <xsl:choose>
      <xsl:when test="/game/time/rate"><xsl:apply-templates select="/game/time/rate" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>60</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="ticks">
    <xsl:variable name="tick"><xsl:call-template name="a-tick" /></xsl:variable>
    <xsl:variable name="due"><xsl:choose><xsl:when test="$part-way">0.999</xsl:when><xsl:otherwise>0.75</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="list"><xsl:choose><xsl:when test="$staged">current().things</xsl:when><xsl:otherwise>things</xsl:otherwise></xsl:choose><xsl:value-of select="$flat" /></xsl:variable>
    <xsl:variable name="indent" select="substring('    ', 1, 4 - 2 * (/game/time/@method = 'frames'))" />
    <xsl:variable name="one">
      <xsl:if test="$whole-speeds"><xsl:value-of select="concat($indent, '++ticks;&#10;')" /></xsl:if>
      <xsl:if test="$part-way"><xsl:value-of select="concat($indent, 'for (const thing of ', $list, ') {&#10;', $indent, '  thing.wasX = thing.x;&#10;', $indent, '  thing.wasY = thing.y;&#10;', $indent, '}&#10;')" /></xsl:if>
      <xsl:choose>
        <xsl:when test="$demo"><xsl:value-of select="concat($indent, 'if (demoPlaying) playDemo(tick);&#10;', $indent, 'else advance(tick);&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($indent, 'advance(tick);&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="/game/time/@method = 'frames'"><xsl:text>
// One tick of the game a frame, and none when the frames come faster: a slow machine
// slows the game down.</xsl:text><xsl:if test="not($part-way)"> A frame seldom lasts a tick exactly, so one comes up to a
// quarter early.</xsl:if><xsl:text>
let unplayed = 0;
function frame(seconds) {
  const tick = </xsl:text><xsl:value-of select="$tick" /><xsl:text>;
  unplayed += seconds;
  if (unplayed &lt; tick * </xsl:text><xsl:value-of select="$due" /><xsl:text>) return;
  unplayed = Math.min(unplayed - tick, tick / 4);
</xsl:text><xsl:value-of select="$one" /><xsl:text>}
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>
// The time that passed, in ticks of one length, as many as it holds.</xsl:text><xsl:if test="not($part-way)"> A frame seldom
// lasts a tick exactly, so one comes up to a quarter early.</xsl:if><xsl:text>
let unplayed = 0;
function frame(seconds) {
  unplayed += seconds;
  for (let tick = </xsl:text><xsl:value-of select="$tick" /><xsl:text>; unplayed &gt;= tick * </xsl:text><xsl:value-of select="$due" /><xsl:text>; tick = </xsl:text><xsl:value-of select="$tick" /><xsl:text>) {
    unplayed -= tick;
</xsl:text><xsl:value-of select="$one" /><xsl:text>  }
}
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$part-way"><xsl:text>
// Draws each thing part way from where the last tick found it to where it left it. What
// was put somewhere further off than it goes in a tick did not go there, and is drawn there.
function drawPartWay() {
  const tick = </xsl:text><xsl:value-of select="$tick" /><xsl:text>;
  const back = 1 - Math.min(unplayed / tick, 1);
  const places = [];
  for (const thing of </xsl:text><xsl:value-of select="$list" /><xsl:text>) {
    const { x, y } = thing;
    const went = Math.hypot(x - thing.wasX, y - thing.wasY);
    const goes = Math.hypot(</xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template>, <xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>);
    if (!(went &gt; 0 &amp;&amp; went &lt;= goes * tick * 1.5 + 1)) continue;
    places.push({ thing, x, y });
    thing.x -= (x - thing.wasX) * back;
    thing.y -= (y - thing.wasY) * back;
  }
  draw();
  for (const { thing, x, y } of places) Object.assign(thing, { x, y });
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
