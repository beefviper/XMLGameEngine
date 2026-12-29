<?xml version="1.0" encoding="UTF-8"?>
<!-- forces.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- What moves a thing from outside it: an <air> or a <water> it is in, a <gravity> of
     a place, and a <throw>. Each moves what has a <mass>, the heavier the less. How a
     thing's own stuff flows is two numbers of its own, flowX and flowY
     (../words/places.xsl); that of ground goes with what it carries (verbs/ride.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="fluids" select="$kinds[air or water]" />
  <xsl:variable name="zones" select="$kinds[gravity]" />
  <xsl:variable name="felt" select="$movable[mass][$fluids or $zones]" />
  <xsl:variable name="floating" select="$felt[density][$fluids/water]" />

  <xsl:template match="object/air | object/water | object/gravity | object/density | group/air | group/water | group/gravity | group/density
      | air/flow | water/flow | surface/flow | flow/x | flow/y | air/drag | water/drag | gravity/x | gravity/y" mode="knows" />

  <xsl:template match="variables/variable[contains(' around density halfLife isWater gravityX gravityY ', concat(' ', @name, ' '))]" mode="knows" priority="5"><xsl:if test="$fluids or $zones">named as a field of its own</xsl:if></xsl:template>

  <!-- halfLife: 0.2, floats: true -->
  <xsl:template match="object | group" mode="force-fields">
    <xsl:param name="indent" />
    <xsl:for-each select="air | water">
      <xsl:value-of select="concat($indent, 'halfLife: ')" />
      <xsl:choose>
        <xsl:when test="drag"><xsl:apply-templates select="drag" mode="value" /></xsl:when>
        <xsl:when test="self::water">0.2</xsl:when>
        <xsl:otherwise>0.3</xsl:otherwise>
      </xsl:choose>
      <xsl:if test="self::water and $floating and $fluids/air">, isWater: true</xsl:if><xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="gravity">
      <xsl:value-of select="concat($indent, 'gravityX: ')" /><xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if>
      <xsl:text>, gravityY: </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if><xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="density[$floating]"><xsl:value-of select="concat($indent, 'density: ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
  </xsl:template>

  <xsl:template name="feeling">
    <xsl:if test="$felt">
      <xsl:text>
// What each with a mass is in, asked of where it is halfway through the frame.</xsl:text>
      <xsl:if test="$fluids"><xsl:text>
// Air and water bring it to their own speed, half of the way every `halfLife` seconds
// for a mass of 1 that is all in it</xsl:text><xsl:if test="$floating">, and water holds up what has a density</xsl:if>.</xsl:if>
      <xsl:if test="$zones"><xsl:text>
// Where there is a gravity it is pulled by that and not by its own.</xsl:text></xsl:if>
      <xsl:text>
function feelAll(seconds) {
</xsl:text>
      <xsl:if test="$fluids"><xsl:text>  const fluids = </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$fluids" /></xsl:call-template><xsl:if test="$hides">.filter(fluid =&gt; fluid.visible)</xsl:if><xsl:text>;&#10;</xsl:text></xsl:if>
      <xsl:if test="$zones"><xsl:text>  const zones = </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$zones" /></xsl:call-template><xsl:if test="$hides">.filter(zone =&gt; zone.visible)</xsl:if><xsl:text>;&#10;</xsl:text></xsl:if>
      <xsl:text>  for (const thing of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$felt" /></xsl:call-template><xsl:text>) {
    const x = thing.x + thing.velocityX * seconds / 2;
    const y = thing.y + thing.velocityY * seconds / 2;
    thing.around = { </xsl:text><xsl:if test="$fluids">rate: 0, pushX: 0, pushY: 0<xsl:if test="$floating">, lift: 0</xsl:if></xsl:if><xsl:text> };
</xsl:text>
      <xsl:if test="$fluids"><xsl:text>    for (const fluid of fluids) {
      const across = Math.min(x + thing.width, fluid.x + fluid.width) - Math.max(x, fluid.x);
      const down = Math.min(y + thing.height, fluid.y + fluid.height) - Math.max(y, fluid.y);
      if (across &lt;= 0 || down &lt;= 0) continue;
      const share = across * down / (thing.width * thing.height);
      const rate = Math.LN2 / fluid.halfLife * share / thing.mass;
      thing.around.rate += rate;
      thing.around.pushX += (fluid.flowX ?? 0) * rate;
      thing.around.pushY += (fluid.flowY ?? 0) * rate;
</xsl:text>
        <xsl:if test="$floating"><xsl:text>      if (</xsl:text><xsl:if test="$fluids/air">fluid.isWater &amp;&amp; </xsl:if><xsl:text>thing.density) thing.around.lift = Math.min(thing.around.lift + share, 1);&#10;</xsl:text></xsl:if>
        <xsl:text>    }&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$zones"><xsl:text>    const zone = zones.findLast(({ x: left, y: top, width, height }) =&gt;
      x + thing.width / 2 &gt;= left &amp;&amp; x + thing.width / 2 &lt; left + width &amp;&amp; y + thing.height / 2 &gt;= top &amp;&amp; y + thing.height / 2 &lt; top + height);
    if (zone) thing.around.gravity = zone;
</xsl:text></xsl:if>
      <xsl:text>  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in changeSpeeds: what pulls it, less what holds it up, and what slows it -->
  <xsl:template name="felt-speeds">
    <xsl:text>    const { around = {}, </xsl:text>
    <xsl:if test="not($gripping and $grounds)">drag, </xsl:if>
    <xsl:text>accelerationX = 0, accelerationY = 0 } = thing;
</xsl:text>
    <xsl:if test="$gripping and $grounds"><xsl:text>    const { drag } = thing.under ?? thing;&#10;</xsl:text></xsl:if>
    <xsl:if test="$floating"><xsl:text>    const falls = thing.density &amp;&amp; around.lift ? 1 - around.lift / thing.density : 1;&#10;</xsl:text></xsl:if>
    <xsl:call-template name="felt-push"><xsl:with-param name="axis" select="'X'" /></xsl:call-template>
    <xsl:call-template name="felt-push"><xsl:with-param name="axis" select="'Y'" /></xsl:call-template>
    <xsl:text>    const rate = </xsl:text><xsl:if test="$fluids">(around.rate ?? 0) + </xsl:if><xsl:text>(drag ? Math.LN2 / drag : 0);
    if (rate === 0) {
      thing.velocityX += pushX * seconds;
      thing.velocityY += pushY * seconds;
      continue;
    }
    const felt = -Math.expm1(-rate * seconds) / rate; // those seconds, fewer as it nears that speed
    thing.velocityX += (pushX - rate * thing.velocityX) * felt;
    thing.velocityY += (pushY - rate * thing.velocityY) * felt;
</xsl:text>
  </xsl:template>
  <!-- const pushY = (around.gravity?.gravityY ?? accelerationY) * falls + (around.pushY ?? 0); -->
  <xsl:template name="felt-push">
    <xsl:param name="axis" />
    <xsl:value-of select="concat('    const push', $axis, ' = ')" />
    <xsl:choose>
      <xsl:when test="$zones"><xsl:value-of select="concat('(around.gravity?.gravity', $axis, ' ?? acceleration', $axis, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('acceleration', $axis)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$floating"> * falls</xsl:if>
    <xsl:if test="$fluids"><xsl:value-of select="concat(' + (around.push', $axis, ' ?? 0)')" /></xsl:if>
    <xsl:text>;&#10;</xsl:text>
  </xsl:template>

  <!-- throwOff(banger, other, blast, reach) -->
  <xsl:template match="found/throw" mode="knows"><xsl:if test="not(@who = 'other')">of another than is found</xsl:if></xsl:template>
  <xsl:template match="throw/fade" mode="knows" />
  <xsl:template match="throw[not(parent::found)]" mode="knows"><xsl:if test="not($objects[mass or parent::group/mass]/@name = @object)">of what is no one thing with a mass</xsl:if></xsl:template>
  <xsl:template match="throw/@object | throw/@who" mode="knows" />
  <xsl:template match="throw" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('throwOff(', $it, ', ')" />
    <xsl:choose>
      <xsl:when test="@object"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="called" /></xsl:when>
      <xsl:otherwise>other</xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text><xsl:apply-templates select="." mode="lead-value" />
    <xsl:for-each select="fade"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="throw" mode="function-of">
    <xsl:variable name="fades" select="boolean(//throw/fade)" />
    <xsl:text>
// Sends another straight away from a thing, the heavier the slower</xsl:text><xsl:if test="$fades">; with a `fade`, the
// slower the further off it is, and not at all from there on</xsl:if><xsl:text>.
function throwOff(thing, other, speed</xsl:text><xsl:if test="$fades">, fade = Infinity</xsl:if><xsl:text>) {
  if (!other.mass</xsl:text><xsl:if test="$hides"> || !other.visible</xsl:if><xsl:text>) return;
  const { x, y, distance } = wayTo(thing, other);
  const gained = speed</xsl:text><xsl:if test="$fades"> * Math.max(0, 1 - distance / fade)</xsl:if><xsl:text> / other.mass;
  other.velocityX += x * gained;
  other.velocityY += (distance ? y : -1) * gained;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
