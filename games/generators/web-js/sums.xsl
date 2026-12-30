<?xml version="1.0" encoding="UTF-8"?>
<!-- sums.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 30, 2026 -->

<!-- <sums>: how the hard sums are done. With a table of angles there are so many ways to
     face, and the sine of each is looked up; a rough distance is the longer side and half
     the shorter. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/sums | sums/angles | sums/angles/@method | angles/directions | sums/distances | sums/distances/@method" mode="knows" />

  <xsl:variable name="tabled" select="/game/sums/angles/@method = 'table'" />
  <xsl:variable name="rough" select="/game/sums/distances/@method = 'rough'" />
  <!-- how far it is so far across and so far down -->
  <xsl:variable name="how-far"><xsl:choose><xsl:when test="$rough">roughly</xsl:when><xsl:otherwise>Math.hypot</xsl:otherwise></xsl:choose></xsl:variable>
  <!-- of what swings or is held, which is at any angle -->
  <!-- which way a thing is drawn, and so touched -->
  <xsl:variable name="seen-heading"><xsl:choose><xsl:when test="$tabled">directionOf(thing.heading) * 360 / directions</xsl:when><xsl:otherwise>thing.heading</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:variable name="exact-sine"><xsl:choose><xsl:when test="$tabled">exactSine</xsl:when><xsl:otherwise>sine</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:variable name="exact-cosine"><xsl:choose><xsl:when test="$tabled">exactCosine</xsl:when><xsl:otherwise>cosine</xsl:otherwise></xsl:choose></xsl:variable>

  <xsl:template name="rough-distance">
    <xsl:if test="$rough"><xsl:text>
// How far it is so far across and so far down, near enough: the longer of the two and
// half the shorter.
function roughly(across, down) {
  const wide = Math.abs(across);
  const high = Math.abs(down);
  return Math.max(wide, high) + Math.min(wide, high) / 2;
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="table-of-sines">
    <xsl:text>
// So many ways to face, by number from straight up, clockwise: the sine of each, and
// between each two up to the side how far across it is for one up.
const directions = </xsl:text><xsl:value-of select="normalize-space(/game/sums/angles/directions)" /><xsl:if test="not(/game/sums/angles/directions)">32</xsl:if><xsl:text>;
const sines = Array.from({ length: directions }, (_, way) => Math.sin(2 * Math.PI * way / directions));
const halfway = Array.from({ length: directions / 4 }, (_, way) => Math.tan(2 * Math.PI * (way + 0.5) / directions));

// The way to face nearest to an angle in degrees.
function directionOf(degrees) {
  return (Math.round(degrees * directions / 360) % directions + directions) % directions;
}

// The one nearest to so far across and so far down, found by comparing.
function directionOver(across, down) {
  const past = halfway.findIndex(slope => Math.abs(across) &lt;= Math.abs(down) * slope);
  const turns = past &lt; 0 ? directions / 4 : past;
  const fromUp = down > 0 ? directions / 2 - turns : turns;
  return across &lt; 0 &amp;&amp; fromUp > 0 ? directions - fromUp : fromUp;
}

function sineOf(direction) {
  return sines[direction % directions];
}

function cosineOf(direction) {
  return sineOf(direction + directions / 4);
}

// Of an angle in degrees: of the way to face nearest to it.
function sine(degrees) {
  return sineOf(directionOf(degrees));
}

function cosine(degrees) {
  return cosineOf(directionOf(degrees));
}
</xsl:text>
    <xsl:if test="//heading | //sway | //stroke | //swing | $carriers/pivot"><xsl:text>
// What swings or is held there goes through every angle, and a picture is turned in full.
function exactSine(degrees) {
  return Math.sin(degrees * Math.PI / 180);
}

function exactCosine(degrees) {
  return Math.cos(degrees * Math.PI / 180);
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
