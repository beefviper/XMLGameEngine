<?xml version="1.0" encoding="UTF-8"?>
<!-- ride.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <ride />: taken along by what it touches, for as long as it does. Whatever asks how
     fast a thing goes then asks goesX and goesY. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[not(@edge)]/ride" mode="knows" />
  <xsl:variable name="riders" select="//collision/ride | //collision/carry" />

  <xsl:template match="ride" mode="do"><xsl:param name="it" /><xsl:value-of select="concat($it, '.riding = other;')" /></xsl:template>

  <!-- thing.velocityX, or goesX(thing) -->
  <xsl:template name="goes">
    <xsl:param name="it" select="'thing'" />
    <xsl:param name="axis" />
    <xsl:choose>
      <xsl:when test="$riders or $stepping"><xsl:value-of select="concat('goes', $axis, '(', $it, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($it, '.velocity', $axis)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="riding">
    <xsl:if test="$riders and not($stepping)">
      <xsl:text>
// How fast a thing goes, with what takes it along.
function goesX({ velocityX, riding }) {
  return velocityX + (riding?.velocityX ?? 0);
}

function goesY({ velocityY, riding }) {
  return velocityY + (riding?.velocityY ?? 0);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$stepping">
      <xsl:variable name="rides"><xsl:if test="$riders">, riding</xsl:if></xsl:variable>
      <xsl:text>
// How fast a thing goes this frame</xsl:text><xsl:if test="$riders">, with what takes it along</xsl:if><xsl:text>: what is stepped, only as it steps.
function goesX({ velocityX, stride = 1</xsl:text><xsl:value-of select="$rides" /><xsl:text> }) {
  return velocityX * stride</xsl:text><xsl:if test="$riders"> + (riding?.velocityX ?? 0)</xsl:if><xsl:text>;
}

function goesY({ velocityY, stride = 1</xsl:text><xsl:value-of select="$rides" /><xsl:text> }) {
  return velocityY * stride</xsl:text><xsl:if test="$riders"> + (riding?.velocityY ?? 0)</xsl:if><xsl:text>;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
