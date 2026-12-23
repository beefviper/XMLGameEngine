<?xml version="1.0" encoding="UTF-8"?>
<!-- hop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <hop>: a step into the next cell of its map, at once (takeStep, cells.xsl), or
     with <seconds> a leap: so far through the air, touching nothing until it lands. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/object/actions/action/hop[not(node())]" mode="knows" />
  <xsl:template match="hop/@direction" mode="knows">
    <xsl:if test="contains(., '-')">to a cell that is slanting</xsl:if>
  </xsl:template>

  <xsl:template match="action/hop[seconds] | timer/hop[seconds] | condition/hop[seconds] | otherwise/hop[seconds] | hop[seconds]/seconds" mode="knows">
    <xsl:if test="ancestor-or-self::hop/*[not(self::seconds)]">with something other than <xsl:text>&lt;seconds&gt;</xsl:text></xsl:if>
    <xsl:if test="ancestor-or-self::hop[not(text()[normalize-space()])]">of no distance</xsl:if>
  </xsl:template>
  <xsl:variable name="leaping" select="$kinds[ancestor-or-self::*[self::object or self::group][.//hop/seconds]]" />

  <!-- leap(mouse, 0, drop, 0.3) -->
  <xsl:template match="hop[seconds]" mode="asked" priority="2">
    <xsl:param name="it" />
    <xsl:variable name="far"><xsl:apply-templates select="." mode="lead-value" /></xsl:variable>
    <xsl:value-of select="concat('leap(', $it, ', ')" />
    <xsl:choose>
      <xsl:when test="@direction = 'left'"><xsl:value-of select="concat('-', $far, ', 0')" /></xsl:when>
      <xsl:when test="@direction = 'right'"><xsl:value-of select="concat($far, ', 0')" /></xsl:when>
      <xsl:when test="@direction = 'up'"><xsl:value-of select="concat('0, -', $far)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('0, ', $far)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text><xsl:apply-templates select="seconds" mode="value" /><xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template name="leaping">
    <xsl:if test="$leaping">
      <xsl:text>
// Off through the air, so far in so many seconds. Not when it is in the air
// already, nor out of the window.
function leap(thing, across, down, seconds) {
  const x = thing.x + across;
  const y = thing.y + down;
  const inside = x >= 0 &amp;&amp; x + thing.width &lt;= windowWidth &amp;&amp; y >= 0 &amp;&amp; y + thing.height &lt;= windowHeight;
  if (thing.leap || !inside) return false;
  thing.leap = { across, down, seconds, flown: 0 };
  return true;
}

// Those in the air go on. One that lands may touch what it lands on.
function leapAll(seconds) {
  for (const thing of </xsl:text><xsl:call-template name="all-there" /><xsl:text>) {
    const { leap } = thing;
    if (!leap</xsl:text><xsl:if test="$hides"> || !thing.visible</xsl:if><xsl:text>) continue;
    const step = Math.min(seconds, leap.seconds - leap.flown);
    thing.x += leap.across * step / leap.seconds;
    thing.y += leap.down * step / leap.seconds;
    leap.flown += step;
    if (leap.flown &lt; leap.seconds - 1e-4) continue;
    thing.leap = undefined;
</xsl:text>
      <xsl:if test="$newcomers"><xsl:text>    newcomers.add(thing);&#10;</xsl:text></xsl:if>
      <xsl:text>  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- What moves in the state that is played. -->
  <xsl:template name="all-there">
    <xsl:choose>
      <xsl:when test="$copied">current().movers</xsl:when>
      <xsl:when test="$staged"><xsl:text>current().</xsl:text><xsl:if test="$some-still">moving</xsl:if><xsl:if test="not($some-still)">things</xsl:if><xsl:value-of select="$flat" /></xsl:when>
      <xsl:otherwise>things</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="hop" mode="asked"><xsl:param name="it" /><xsl:value-of select="concat('takeStep(', $it, &quot;, '&quot;, @direction, &quot;')&quot;)" /></xsl:template>
</xsl:stylesheet>
