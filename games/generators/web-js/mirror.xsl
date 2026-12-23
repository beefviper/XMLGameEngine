<?xml version="1.0" encoding="UTF-8"?>
<!-- mirror.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <mirror>: a thing is drawn the other way round while it goes that way. It goes
     the way of its last leap (hop.xsl):

       mirror: 'left', toward: 'right', -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="mirrored" select="$movable[mirror]" />

  <xsl:template match="object/mirror" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of one of several</xsl:when>
      <xsl:when test="not(..//hop/seconds) or ..//hop[not(seconds)] or ../velocity or ../facing or ..//move">of what does not go by <xsl:text>&lt;hop&gt; with &lt;seconds&gt;</xsl:text> alone</xsl:when>
      <xsl:when test="not(../collisions/hitbox) and ../collisions/type[normalize-space() = 'pixel']">of what is met by its drawing</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="object | group" mode="mirror-fields">
    <xsl:param name="indent" />
    <xsl:if test="mirror"><xsl:value-of select="concat($indent, &quot;mirror: '&quot;, normalize-space(mirror), &quot;',&#10;&quot;, $indent, &quot;toward: 'right',&#10;&quot;)" /></xsl:if>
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
