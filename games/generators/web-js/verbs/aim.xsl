<?xml version="1.0" encoding="UTF-8"?>
<!-- aim.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <aim>: what a thing fires from now on goes straight at where the nearest of some
     things is. One with a heading is turned that way. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/aim | timer/aim | collision/aim | then/aim | aim/@object" mode="knows">
    <xsl:if test="not(ancestor::*[self::object or self::group])">by nothing that is there</xsl:if>
  </xsl:template>
  <xsl:template match="aim[ancestor::*[self::object or self::group][1][facing and .//fire]]" mode="knows" priority="3">by a thing that fires the way it faces</xsl:template>

  <xsl:variable name="aimers" select="$kinds[.//aim]" />
  <!-- Those whose heading something changes. -->
  <xsl:variable name="turned" select="$kinds[heading][ancestor-or-self::*[seek] or .//aim or .//chase or maze or ancestor-or-self::*[self::object or self::group]/actions/action/turn] | $kinds[heading][ancestor-or-self::*[self::object or self::group]//set[@who = 'self']/@variable = 'heading' or concat(descendant-or-self::*/@name, '.heading') = //set/@variable]" />

  <xsl:template match="aim" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('aim(', $it, ', ')" /><xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>);</xsl:text>
  </xsl:template>

  <!-- sight, or nearest(meteor, hamlets) -->
  <xsl:template match="aim | chase | hunt | pull | seek" mode="target">
    <xsl:param name="it" />
    <xsl:variable name="named" select="$kinds[ancestor-or-self::*[self::object or self::group]/@name = current()/@object] | $objects[self::member][@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="count($named) = 1 and $named[self::object or self::member] and count(($named/self::object | $named/parent::group) | $dying) != count($dying)"><xsl:apply-templates select="$named" mode="called" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('nearest(', $it, ', ')" />
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$named" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="aim" mode="function-of">
    <xsl:text>
// Aims a thing at another: what it fires goes that way</xsl:text><xsl:if test="$aimers/heading">, and it is turned that way</xsl:if><xsl:text>.
function aim(thing, other) {
  if (!other) return;
  const { x, y, distance } = wayTo(thing, other);
  if (distance === 0) return;
  thing.aim = { x, y };
</xsl:text>
    <xsl:if test="$aimers/heading"><xsl:value-of select="concat('  ', substring(&quot;if ('heading' in thing) &quot;, 1, 99 * boolean($aimers[not(heading)])), 'thing.heading = headingOf(x, y);&#10;')" /></xsl:if>
    <xsl:text>}
</xsl:text>
    <xsl:call-template name="aiming" />
  </xsl:template>

  <xsl:template name="aiming">
    <xsl:text>
// The way from the middle of a thing to that of another, one long, and how far it is.
function wayTo(thing, other) {
  const across = other.x + other.width / 2 - thing.x - thing.width / 2;
  const down = other.y + other.height / 2 - thing.y - thing.height / 2;
  const distance = Math.hypot(across, down);
  return { x: distance &amp;&amp; across / distance, y: distance &amp;&amp; down / distance, distance };
}

// The nearest of some things to a thing, of those that are there.
function nearest(thing, things) {
  let best;
  let least = Infinity;
  for (const other of things) {
</xsl:text>
    <xsl:text>    if (other === thing</xsl:text><xsl:if test="$hides"> || !other.visible</xsl:if><xsl:text>) continue;&#10;</xsl:text>
    <xsl:text>    const { distance } = wayTo(thing, other);
    if (distance &gt;= least) continue;
    best = other;
    least = distance;
  }
  return best;
}
</xsl:text>
    <xsl:if test="$turned">
      <xsl:text>
// The heading of something that goes that way, in degrees clockwise from up.
function headingOf(x, y) {
  return (Math.atan2(x, -y) * 180 / Math.PI + 360) % 360;
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- As a thing starts it is turned as it was, and aimed at nothing. -->
  <xsl:template match="object | member | group" mode="turned-back">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="kind" select="self::object | self::group | self::member/parent::group" />
    <xsl:if test="count($kind | $turned) = count($turned)"><xsl:value-of select="concat($indent, $it, '.heading = ')" /><xsl:apply-templates select="$kind/heading" mode="value" /><xsl:text>;&#10;</xsl:text></xsl:if>
    <xsl:if test="count($kind | $aimers) = count($aimers)"><xsl:value-of select="concat($indent, $it, '.aim = undefined;&#10;')" /></xsl:if>
    <xsl:if test="count($kind | $facing-ahead) = count($facing-ahead)"><xsl:value-of select="concat($indent, $it, '.aim = ')" /><xsl:apply-templates select="$kind/facing" mode="as-aim" /><xsl:text>;&#10;</xsl:text></xsl:if>
    <xsl:if test="count($kind | $leaping) = count($leaping)"><xsl:value-of select="concat($indent, $it, '.leap = undefined;&#10;')" /></xsl:if>
  </xsl:template>
  <!-- Started whole, one that walks a map stands still too, facing as it did, and one
       in the air is as high up as at first. -->
  <xsl:template match="object | member | group" mode="walk-back">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="kind" select="self::object | self::group | self::member/parent::group" />
    <xsl:for-each select="$kind/altitude">
      <xsl:value-of select="concat($indent, $it, '.altitude = ')" /><xsl:call-template name="aloft"><xsl:with-param name="part" select="start" /></xsl:call-template>
      <xsl:value-of select="concat(';&#10;', $indent, $it, '.rise = ')" /><xsl:call-template name="aloft"><xsl:with-param name="part" select="rise" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$kind/maze"><xsl:value-of select="concat($indent, $it, &quot;.facing = '&quot;, substring('up', 1, 2 * not($kind/facing)), normalize-space($kind/facing), &quot;';&#10;&quot;, $indent, $it, '.walk = undefined;&#10;')" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
