<?xml version="1.0" encoding="UTF-8"?>
<!-- drag.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <drag>: how many seconds a thing takes to lose half its speed. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/drag | group/drag" mode="knows" />

  <xsl:variable name="dragged" select="$movable[drag]" />

  <xsl:template name="dragging">
    <xsl:if test="$dragged">
      <xsl:text>
// What drags loses half its speed every `drag` seconds.
function slowDown(seconds) {
  for (const thing of </xsl:text>
      <xsl:choose>
        <xsl:when test="$staged and $some-still">current().moving ?? current().things</xsl:when>
        <xsl:when test="$staged">current().things</xsl:when>
        <xsl:when test="$some-still">moving</xsl:when>
        <xsl:otherwise>things</xsl:otherwise>
      </xsl:choose>
      <xsl:text>) {
    if (thing.drag === undefined) continue;
    const kept = 0.5 ** (seconds / thing.drag);
    thing.velocityX *= kept;
    thing.velocityY *= kept;
  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
