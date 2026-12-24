<?xml version="1.0" encoding="UTF-8"?>
<!-- climb.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <climb direction class="ladder">speed</climb>: up or down a ladder while its key is
     held (driving.xsl), or once a rule has sent it, to the end of it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/climb" mode="knows">
    <xsl:choose>
      <xsl:when test="count(. | $sent-climbing) != count($sent-climbing) and ../*[not(self::climb)]">with something else</xsl:when>
      <xsl:when test="../../action/climb/@class != @class">of ladders of several classes</xsl:when>
      <xsl:when test="count(. | $sent-climbing) = count($sent-climbing) and ../../action/climb[count(. | $sent-climbing) != count($sent-climbing)]">by a rule, of what keys take up and down too</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="climb/@direction | climb/@class" mode="knows" />

  <!-- One a rule sends, not a key: tyre.climbs = 90; it goes on until it is off. -->
  <xsl:variable name="sent-climbing" select="//action[not(@name = $inputs/trigger/@action)]/climb" />
  <xsl:template match="climb" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat($it, '.climbs = ')" />
    <xsl:choose>
      <xsl:when test="@direction = 'down'"><xsl:apply-templates select="." mode="value" /></xsl:when>
      <xsl:otherwise>-<xsl:apply-templates select="." mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:text>;</xsl:text>
  </xsl:template>
  <xsl:template name="climb-on">
    <xsl:if test="$sent-climbing">
      <xsl:text>  for (const thing of </xsl:text><xsl:if test="$staged">current().</xsl:if><xsl:text>things</xsl:text><xsl:value-of select="$flat" /><xsl:text>) {
    if (thing.climbs) climb(thing, thing.climbs, seconds);
  }
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- climb(player, climbspeed * (down.down - down.up), seconds); -->
  <xsl:template name="climb-drive">
    <xsl:param name="its" />
    <xsl:param name="one" />
    <xsl:variable name="up" select="$its/climb[@direction = 'up']" />
    <xsl:variable name="down" select="$its/climb[@direction = 'down']" />
    <xsl:if test="$up or $down">
      <xsl:value-of select="concat('  climb(', $one, ', ')" />
      <xsl:choose>
        <xsl:when test="$up and $down and string($up) = string($down)">
          <xsl:apply-templates select="$up" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates>
          <xsl:text> * (down.</xsl:text><xsl:for-each select="$down"><xsl:call-template name="drive-key" /></xsl:for-each>
          <xsl:text> - down.</xsl:text><xsl:for-each select="$up"><xsl:call-template name="drive-key" /></xsl:for-each><xsl:text>)</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:for-each select="$down"><xsl:text>down.</xsl:text><xsl:call-template name="drive-key" /><xsl:text> * </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:for-each>
          <xsl:for-each select="$up"><xsl:value-of select="substring(' - ', 1 + 2 * not($down), 3 - 2 * not($down))" /><xsl:text>down.</xsl:text><xsl:call-template name="drive-key" /><xsl:text> * </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>, seconds);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- climbing: false, its ladders, and what it stands on -->
  <xsl:template match="object | group" mode="climb-fields">
    <xsl:param name="indent" />
    <xsl:variable name="climbs" select="ancestor-or-self::*[self::object or self::group]/actions/action/climb" />
    <xsl:if test="$climbs">
      <xsl:variable name="lands" select="ancestor-or-self::*[self::object or self::group]/collisions//land/ancestor::collision[@class or @object][1]" />
      <xsl:value-of select="concat($indent, 'climbing: false,&#10;')" />
      <xsl:if test="$climbs[count(. | $sent-climbing) = count($sent-climbing)]"><xsl:value-of select="concat($indent, 'climbs: 0, // how fast it was sent down a ladder, or up one&#10;')" /></xsl:if>
      <xsl:value-of select="concat($indent, 'ladders: () =&gt; ')" />
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = $climbs/@class]" /></xsl:call-template>
      <xsl:value-of select="concat(',&#10;', $indent, 'floors: () =&gt; ')" />
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = $lands/@class or ancestor-or-self::*/@name = $lands/@object]" /></xsl:call-template>
      <xsl:text>,&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="climb" mode="function-of">
    <xsl:variable name="ladders" select="$kinds[ancestor-or-self::*[@class][1]/@class = //climb/@class]" />
    <!-- ladders of several pieces, one on another -->
    <xsl:variable name="pieces" select="boolean($ladders[2] or $ladders/self::group)" />
    <xsl:text>
// Up a ladder, or down it, so many pixels a second. One that stands at a ladder gets
// on, in line with it, and at an end gets off where there is something to stand on.
function climb(thing, speed, seconds) {
  const middle = thing.x + thing.width / 2;
  const feet = thing.y + thing.height;
  const ladder = thing.ladders().find(({ </xsl:text><xsl:if test="$hides">visible, </xsl:if><xsl:text>x, y, width, height }) =></xsl:text>
    <xsl:if test="$hides"><xsl:text> visible &amp;&amp;</xsl:text></xsl:if><xsl:text>
    middle >= x &amp;&amp; middle &lt;= x + width &amp;&amp; feet >= y - 0.5 &amp;&amp; feet &lt;= y + height + 0.5);
  if (!ladder) {
    thing.climbing = false;
    return;
  }
</xsl:text>
    <xsl:choose>
      <xsl:when test="$pieces"><xsl:text>  const { top, bottom } = wholeLadder(ladder, thing.ladders());&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  const top = ladder.y;&#10;  const bottom = ladder.y + ladder.height;&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>  const was = thing.climbing;
  if (!was) {
    const canGo = speed &lt; 0 &amp;&amp; feet > top + 0.5 || speed > 0 &amp;&amp; feet &lt; bottom - 0.5;
    if (!canGo || !thing.grounded) return;
    thing.climbing = true;
    thing.jumping = false;
    thing.x = ladder.x + ladder.width / 2 - thing.width / 2;
  }
  const to = Math.min(Math.max(feet + speed * seconds, top), bottom);
  thing.velocityX = 0;
  thing.velocityY = (to - feet) / seconds;
  const atEnd = speed &lt; 0 &amp;&amp; to === top || speed > 0 &amp;&amp; to === bottom;
  if (atEnd &amp;&amp; (!was || </xsl:text><xsl:if test="$sent-climbing">thing.climbs || </xsl:if><xsl:text>hasFloorAt(thing, to))) {
    thing.climbing = false;
</xsl:text><xsl:if test="$sent-climbing"><xsl:text>    thing.climbs = 0;
</xsl:text></xsl:if><xsl:text>    thing.velocityX = thing.wantedX;
  }
}
</xsl:text>
    <xsl:if test="$pieces">
      <xsl:text>
// The ends of a ladder with the pieces that carry it on, above it and below.
function wholeLadder(ladder, pieces) {
  let top = ladder.y;
  let bottom = ladder.y + ladder.height;
  for (let grew = true; grew;) {
    grew = false;
    for (const piece of pieces) {
      if (</xsl:text><xsl:if test="$hides">!piece.visible || </xsl:if><xsl:text>Math.abs(piece.x - ladder.x) > 0.5 || Math.abs(piece.width - ladder.width) > 0.5) continue;
      if (Math.abs(piece.y - bottom) &lt;= 0.5) bottom += piece.height;
      else if (Math.abs(piece.y + piece.height - top) &lt;= 0.5) top -= piece.height;
      else continue;
      grew = true;
    }
  }
  return { top, bottom };
}
</xsl:text>
    </xsl:if>
    <xsl:text>
// Whether something it can stand on is under it there.
function hasFloorAt(thing, feet) {
  return thing.floors().some(({ </xsl:text><xsl:if test="$hides">visible, </xsl:if><xsl:text>x, y, width }) =></xsl:text>
    <xsl:if test="$hides"><xsl:text> visible &amp;&amp;</xsl:text></xsl:if><xsl:text>
    thing.x &lt; x + width &amp;&amp; x &lt; thing.x + thing.width &amp;&amp; Math.abs(y - feet) &lt;= 2);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
