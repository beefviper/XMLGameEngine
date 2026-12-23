<?xml version="1.0" encoding="UTF-8"?>
<!-- facing.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <facing> of what keys move: it is aimed the way it last went, across the
     corner too when it goes both ways, and what it fires goes there (verbs/fire.xsl).
     The page has one function for it:

       function faceAhead(thing) -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="facing-ahead" select="$kinds[facing][not(maze)][.//fire][actions/action[move]/@name = $held/@action]" />

  <!-- { x: 1, y: 0 } -->
  <xsl:template match="facing" mode="as-aim">
    <xsl:variable name="way" select="normalize-space(.)" />
    <xsl:value-of select="concat('{ x: ', ($way = 'right') - ($way = 'left'), ', y: ', ($way = 'down') - ($way = 'up'), ' }')" />
  </xsl:template>

  <xsl:template name="face-ahead">
    <xsl:param name="among" />
    <xsl:for-each select="$objects[count((self::object | parent::group) | $facing-ahead) = count($facing-ahead)][@name = $among/@object]">
      <xsl:variable name="its" select="$among[@object = current()/@name]" />
      <xsl:variable name="moves" select="(. | parent::group)/actions/action/move" />
      <xsl:text>  faceAhead(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>, {&#10;</xsl:text>
      <xsl:for-each select="$moves[not(@direction = ../preceding-sibling::action/move/@direction)]">
        <xsl:value-of select="concat('    ', @direction, ': anyDown(')" />
        <xsl:call-template name="key-list"><xsl:with-param name="triggers" select="$its[@action = $moves[@direction = current()/@direction]/../@name]" /></xsl:call-template>
        <xsl:text>),&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>  });&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="facing">
    <xsl:if test="$facing-ahead">
      <xsl:text>
// A thing faces the way its keys send it, and with none down the way it last did.
function faceAhead(thing, { left = false, right = false, up = false, down = false }) {
  const x = right - left;
  const y = down - up;
  const far = Math.hypot(x, y);
  if (far) thing.aim = { x: x / far, y: y / far };
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
