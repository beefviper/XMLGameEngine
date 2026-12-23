<?xml version="1.0" encoding="UTF-8"?>
<!-- fire.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <fire>: sends one more of what is made while the game runs, from the thing
     that fires it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/fire | timer/fire | collision/fire | action//condition/fire | timer//condition/fire" mode="knows">
    <xsl:if test="not(ancestor::objects)">by nothing that is there</xsl:if>
    <xsl:if test="ancestor::*[self::object or self::group][1]/heading">along a heading</xsl:if>
  </xsl:template>
  <xsl:template match="fire/@object" mode="knows"><xsl:if test="not(. = $copied/@name)">that is not made while the game runs</xsl:if></xsl:template>

  <xsl:template match="fire" mode="asked">
    <xsl:param name="it" />
    <xsl:text>fire(</xsl:text><xsl:apply-templates select="$copied[@name = current()/@object]" mode="maker-name" /><xsl:value-of select="concat('(), ', $it, ')')" />
  </xsl:template>

  <xsl:template match="fire" mode="function-of">
    <xsl:variable name="shooters" select="$kinds[.//fire]" />
    <xsl:variable name="says"><xsl:if test="//fire[following-sibling::*]"> false</xsl:if></xsl:variable>
    <xsl:text>
// Sends a shot from the middle of </xsl:text>
    <xsl:choose>
      <xsl:when test="$shooters[facing] and $shooters[not(facing)]">the side the thing faces, that way at its own
// speed; from one that faces no way, from its top, as the shot goes by itself</xsl:when>
      <xsl:when test="$shooters[facing]">the side the thing faces, that way at its own
// speed</xsl:when>
      <xsl:otherwise>the top of the thing</xsl:otherwise>
    </xsl:choose>
    <xsl:text>. None may be left to send.
function fire(shot, thing) {
  if (!shot) return</xsl:text><xsl:value-of select="$says" /><xsl:text>;
</xsl:text>
    <xsl:variable name="from-top">
      <xsl:text>  shot.x = thing.x + thing.width / 2 - shot.width / 2;
  shot.y = thing.y;
</xsl:text>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$shooters[facing]">
        <xsl:if test="$shooters[not(facing)]">
          <xsl:text>  if (!thing.facing) {
    shot.x = thing.x + thing.width / 2 - shot.width / 2;
    shot.y = thing.y;
    return</xsl:text><xsl:if test="$says != ''"> true</xsl:if><xsl:text>;
  }
</xsl:text>
        </xsl:if>
        <xsl:text>  const [across, down] = { left: [-1, 0], right: [1, 0], up: [0, -1], down: [0, 1] }[thing.facing];
  const speed = Math.hypot(shot.velocityX, shot.velocityY);
  shot.x = thing.x + thing.width / 2 + across * (thing.width + shot.width) / 2 - shot.width / 2;
  shot.y = thing.y + thing.height / 2 + down * (thing.height + shot.height) / 2 - shot.height / 2;
  shot.velocityX = across * speed;
  shot.velocityY = down * speed;
</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$from-top" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$says != ''"><xsl:text>  return true;&#10;</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
