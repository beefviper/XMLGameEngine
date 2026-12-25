<?xml version="1.0" encoding="UTF-8"?>
<!-- land.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <land />: coming down onto the top of what it touches, it stops there. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[not(@edge)]/land" mode="knows" />
  <!-- met by what is drawn of it, it is on that top already -->
  <xsl:variable name="landed-drawn" select="$drawn[ancestor-or-self::*/collisions//land or ancestor-or-self::*[@class][1]/@class = //land/ancestor::collision/@class or ancestor-or-self::*/@name = //land/ancestor::collision/@object]" />

  <xsl:template match="land" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('land(', $it, ', other, side);')" /></xsl:template>

  <xsl:template match="land" mode="function-of">
    <xsl:text>
// Come down onto the top of another, it lies there. A touch of another side does
// nothing.
function land(thing, other, side) {
  if (side !== 'bottom' || thing.velocityY &lt; 0</xsl:text><xsl:if test="//climb"> || thing.climbing</xsl:if><xsl:text>) return;
  </xsl:text><xsl:if test="$landed-drawn">if (!(thing.drawn || other.drawn)) </xsl:if><xsl:text>thing.y = other.y - thing.height;
  thing.velocityY = 0;
</xsl:text>
    <!-- what never jumps is pulled down onto it each frame, so that it falls off the end -->
    <xsl:if test="$footed and $kinds[ancestor-or-self::*/collisions//land][count(. | $footed) != count($footed)]"><xsl:text>  if (!('jumping' in thing)) return;&#10;</xsl:text></xsl:if>
    <xsl:if test="$footed"><xsl:text>  thing.grounded = true;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$walked[not(grip)]">
          <xsl:text>  if (thing.jumping) {
    thing.jumping = false;
    </xsl:text>
          <xsl:choose>
            <xsl:when test="$sliding and count($walked) != count($footed)">if ('wantedX' in thing &amp;&amp; !thing.grip) </xsl:when>
            <xsl:when test="$sliding">if (!thing.grip) </xsl:when>
            <xsl:when test="count($walked) != count($footed)">if ('wantedX' in thing) </xsl:when>
          </xsl:choose>
          <xsl:text>thing.velocityX = thing.wantedX; // as its keys say again
  }
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:text>  thing.jumping = false;&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
