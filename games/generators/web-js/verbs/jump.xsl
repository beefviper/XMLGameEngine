<?xml version="1.0" encoding="UTF-8"?>
<!-- jump.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <jump>height</jump>: up off the ground, as fast as rises that high against the
     pull. On the way its keys do not turn it; coming down (land.xsl) they do. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- What stands on the ground: whatever jumps or climbs. -->
  <xsl:variable name="footed" select="$movable[ancestor-or-self::*[self::object or self::group]/actions/action[jump or climb]]" />

  <!-- those that keys walk about: no key says how fast a frog goes -->
  <xsl:variable name="walked" select="$footed[ancestor-or-self::*[self::object or self::group]/actions/action[move or climb]]" />

  <xsl:template match="action/jump" mode="knows">
    <xsl:if test="../../../descendant-or-self::*[@copies]">of what is made while the game runs</xsl:if>
  </xsl:template>

  <!-- grounded: false, jumping: false, wantedX: 0 -->
  <xsl:template match="object | group" mode="foot-fields">
    <xsl:param name="indent" />
    <xsl:if test="count(. | $footed) = count($footed)">
      <xsl:value-of select="concat($indent, 'grounded: false, jumping: false,', substring(' wantedX: 0,', 1, 12 * (count(. | $walked) = count($walked))), '&#10;')" />
      <xsl:apply-templates select="." mode="climb-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    </xsl:if>
  </xsl:template>

  <!-- As one starts again it stands nowhere yet, and one in the air is as high up
       as at first. -->
  <xsl:template match="object | member | group" mode="foot-back">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="kind" select="self::object | self::group | self::member/parent::group" />
    <xsl:if test="count($kind | $footed) = count($footed)">
      <xsl:value-of select="concat($indent, $it, '.grounded = false;&#10;', $indent, $it, '.jumping = false;&#10;')" />
      <xsl:if test="$kind/ancestor-or-self::*/actions/action/climb"><xsl:value-of select="concat($indent, $it, '.climbing = false;&#10;')" /></xsl:if>
    </xsl:if>
    <xsl:for-each select="$kind/altitude">
      <xsl:value-of select="concat($indent, $it, '.altitude = ')" /><xsl:call-template name="aloft"><xsl:with-param name="part" select="start" /></xsl:call-template>
      <xsl:value-of select="concat(';&#10;', $indent, $it, '.rise = ')" /><xsl:call-template name="aloft"><xsl:with-param name="part" select="rise" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- Before the move of a frame: what it lands on says so again, and pulls it no
       more in that frame. -->
  <xsl:template name="off-ground">
    <xsl:if test="$footed">
      <xsl:choose>
        <xsl:when test="count($footed) = 1 and $footed/self::object"><xsl:text>  </xsl:text><xsl:apply-templates select="$footed" mode="called" /></xsl:when>
        <xsl:otherwise><xsl:text>  for (const thing of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$footed" /></xsl:call-template><xsl:text>) thing</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>.grounded = false; // until it lands again&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="jump" mode="asked">
    <xsl:param name="it" />
    <xsl:value-of select="concat('jump(', $it, ', ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="jump" mode="function-of">
    <xsl:text>
// Up off the ground, as fast as rises that high against the pull. Whether it did.
function jump(thing, height) {
  if (!thing.grounded</xsl:text><xsl:if test="//climb"> || thing.climbing</xsl:if><xsl:text>) return false;
  thing.velocityY = -Math.sqrt(2 * thing.accelerationY * height);
  thing.grounded = false;
  thing.jumping = true;
  return true;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
