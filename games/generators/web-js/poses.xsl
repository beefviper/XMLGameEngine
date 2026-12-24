<?xml version="1.0" encoding="UTF-8"?>
<!-- poses.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <poses>: which of its looks a thing takes for how it moves, picked at the end of
     each frame, while it shows one of them:

       poses: { standing: 'coasting', thrusting: 'burning' }, -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="posed" select="$movable[poses]" />
  <xsl:variable name="poses" select="$posed/poses/*" />

  <xsl:template match="object/poses | group/poses | poses/* | poses/*/@sprite" mode="knows" />
  <xsl:template match="poses[not(standing)]" mode="knows" priority="2">of a thing that never stands</xsl:template>

  <xsl:template match="object | group" mode="pose-fields">
    <xsl:param name="indent" />
    <xsl:if test="poses">
      <xsl:value-of select="concat($indent, 'poses: { ')" />
      <xsl:for-each select="poses/*"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat(name(), &quot;: '&quot;, @sprite, &quot;'&quot;)" /></xsl:for-each>
      <xsl:text> },&#10;</xsl:text>
      <xsl:if test="poses/thrusting"><xsl:value-of select="concat($indent, 'thrusting: false,&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="posing">
    <xsl:if test="$posed">
      <xsl:variable name="goes" select="$poses[self::walking or self::skidding]" />
      <xsl:variable name="flies" select="$poses[self::rising or self::falling]" />
      <xsl:text>
// The look of a thing for how it moves.
function poseOf(thing) {
  const { poses } = thing;
</xsl:text>
      <xsl:if test="$poses[self::thrusting]"><xsl:text>  if (thing.thrusting &amp;&amp; poses.thrusting) return poses.thrusting;&#10;</xsl:text></xsl:if>
      <xsl:if test="$flies">
        <xsl:text>  if (!thing.grounded) return </xsl:text>
        <xsl:if test="$poses[self::rising]">(thing.velocityY &lt; 0 &amp;&amp; poses.rising) || </xsl:if>
        <xsl:text>poses.falling || poses.standing;&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$goes">
        <xsl:text>  if (thing.velocityX === 0) return poses.standing;&#10;</xsl:text>
        <xsl:if test="$poses[self::skidding]"><xsl:text>  if (Math.sign(thing.wantedX) !== Math.sign(thing.velocityX) &amp;&amp; poses.skidding) return poses.skidding;&#10;</xsl:text></xsl:if>
      </xsl:if>
      <xsl:text>  return </xsl:text><xsl:if test="$goes">poses.walking || </xsl:if><xsl:text>poses.standing;
}

// What shows one of its poses shows the one for how it moves now.
function poseAll() {
  for (const thing of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$posed" /></xsl:call-template><xsl:text>) {
    if (</xsl:text><xsl:if test="$hides">!thing.visible || </xsl:if><xsl:text>!Object.values(thing.poses).includes(thing.look)) continue;
    const look = poseOf(thing);
    if (look !== thing.look) </xsl:text>
      <xsl:choose>
        <xsl:when test="$resized or $animations or $look-timed">become(thing, look);</xsl:when>
        <xsl:otherwise>thing.look = look;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>
  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
