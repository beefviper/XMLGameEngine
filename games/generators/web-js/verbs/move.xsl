<?xml version="1.0" encoding="UTF-8"?>
<!-- move.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <move direction>step</move> in an action: so many pixels a second that way
     while its key is held. Both ways held cancel out. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/move | move/@direction" mode="knows" />

  <!-- in a rule: so many pixels that way, once -->
  <xsl:template match="collision/move" mode="knows">
    <xsl:if test="*[self::wait]">that waits</xsl:if>
  </xsl:template>
  <xsl:template match="collision//move" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:value-of select="$it" />
    <xsl:choose>
      <xsl:when test="@direction = 'left'">.x -= </xsl:when>
      <xsl:when test="@direction = 'right'">.x += </xsl:when>
      <xsl:when test="@direction = 'up'">.y -= </xsl:when>
      <xsl:otherwise>.y += </xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="value" /><xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:template match="move" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('move(', $it, &quot;, '&quot;, @direction, &quot;', &quot;)" />
    <xsl:apply-templates select="." mode="value" />
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="move" mode="function-of">
    <xsl:if test="//action/move"><xsl:text>
// Going that way, on top of any other way it is asked to go.
function move(thing, direction, speed) {
  if (direction === 'left') thing.velocityX -= speed;
  if (direction === 'right') thing.velocityX += speed;
  if (direction === 'up') thing.velocityY -= speed;
  if (direction === 'down') thing.velocityY += speed;
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
