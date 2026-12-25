<?xml version="1.0" encoding="UTF-8"?>
<!-- mirror.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <mirror>: a thing is drawn the other way round while it goes that way. It goes
     the way of its last leap (hop.xsl), or the way its keys ask or its speed takes it:

       mirror: 'left', toward: 'right', -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="mirrored" select="$movable[mirror]" />

  <!-- what does not go by leaps alone -->
  <xsl:variable name="going-mirrored" select="$mirrored[not(ancestor-or-self::*/actions//hop/seconds)]" />

  <xsl:template match="object/mirror | group/mirror" mode="knows">
    <xsl:variable name="box" select="ancestor::*[collisions/hitbox][1]/collisions/hitbox" />
    <xsl:choose>
      <xsl:when test="ancestor::map">of one of several</xsl:when>
      <xsl:when test="../ancestor-or-self::*/actions//hop[seconds] and (../ancestor-or-self::*/actions//*[self::hop[not(seconds)] or self::move] or ../velocity or ../facing)">of what leaps and goes some other way too</xsl:when>
      <xsl:when test="normalize-space(.) != 'left' and normalize-space(.) != 'right'">that is no side</xsl:when>
      <xsl:when test="$box/left or $box/right">of what is met by one side more than by the other</xsl:when>
      <xsl:when test="not(../collisions/hitbox) and ../collisions/type[normalize-space() = 'pixel']">of what is met by its drawing</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="object | group" mode="mirror-fields">
    <xsl:param name="indent" />
    <xsl:if test="mirror"><xsl:value-of select="concat($indent, &quot;mirror: '&quot;, normalize-space(mirror), &quot;',&#10;&quot;, $indent, &quot;toward: '&quot;)" /><xsl:apply-templates select="." mode="first-way" /><xsl:text>',&#10;</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template match="object | group" mode="first-way"><xsl:choose><xsl:when test="normalize-space(facing) = 'left'">left</xsl:when><xsl:otherwise>right</xsl:otherwise></xsl:choose></xsl:template>
  <xsl:template name="turning-to-go">
    <xsl:if test="$going-mirrored"><xsl:text>
// What is drawn the other way round one way: which way it goes now.
function turnToGo() {
  for (const thing of </xsl:text><xsl:if test="$staged">current().</xsl:if><xsl:text>things</xsl:text><xsl:value-of select="$flat" /><xsl:text>) {
    const way = </xsl:text><xsl:if test="$walked">thing.wantedX || </xsl:if><xsl:text>thing.velocityX;
    if (thing.mirror &amp;&amp; way</xsl:text><xsl:if test="$hides"> &amp;&amp; thing.visible</xsl:if><xsl:text>) thing.toward = way &lt; 0 ? 'left' : 'right';
  }
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="mirroring">
    <xsl:if test="$mirrored"><xsl:text>
// The other way round while it goes the way it says it is for.
function drawMirrored(thing) {
  const plain = { ...thing, mirror: undefined };
  if (thing.toward !== thing.mirror) {
    drawThing(plain);
    return;
  }
  pen.save();
  pen.translate(2 * thing.x + thing.width, 0);
  pen.scale(-1, 1);
  drawThing(plain);
  pen.restore();
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
