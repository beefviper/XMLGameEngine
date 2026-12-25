<?xml version="1.0" encoding="UTF-8"?>
<!-- blinking.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- `blink`: for so many seconds a thing is seen and gone by turns. It counts down
     by itself. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:key name="blinks" match="set[not(@who)]" use="substring-before(concat(@variable, ' '), '.blink ')" />
  <xsl:variable name="blinking" select="$movable[(. | member | ancestor::group | ancestor::group/object)[key('blinks', @name)]][not(ancestor-or-self::*/variables/variable/@name = 'blink')]" />

  <xsl:template match="object | group" mode="blink-field">
    <xsl:param name="indent" />
    <xsl:if test="count(. | $blinking) = count($blinking)"><xsl:value-of select="concat($indent, 'blink: 0,&#10;')" /></xsl:if>
  </xsl:template>

  <!-- it blinks no more, and has its own colors again -->
  <xsl:template match="object | group" mode="plain-again">
    <xsl:param name="it" />
    <xsl:if test="count(. | $blinking) = count($blinking)"><xsl:value-of select="concat($it, '.blink = 0;&#10;')" /></xsl:if>
    <xsl:if test="count(. | $repainted) = count($repainted)"><xsl:value-of select="concat($it, '.palette = undefined;&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template name="blinking">
    <xsl:if test="$blinking">
      <xsl:text>
// What blinks is not seen every other fifteenth of a second, until its time is up.
function blinkAll(seconds) {
  for (const thing of </xsl:text><xsl:if test="$staged">current().</xsl:if><xsl:text>things</xsl:text><xsl:value-of select="$flat" /><xsl:text>) {
    if (thing.blink) thing.blink = Math.max(0, thing.blink - seconds);
  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
