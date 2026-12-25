<?xml version="1.0" encoding="UTF-8"?>
<!-- blink.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- tam.blink: so many seconds of blinking left, one of its numbers. While there are
     any it is drawn every other moment only. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="blinking" select="$objects[concat(@name, '.blink') = //*[self::set or self::inc]/@variable]" />

  <xsl:template name="blink-field"><xsl:if test="$blinking">&#9;float blink = 0; // the seconds it goes on blinking&#10;</xsl:if></xsl:template>
  <xsl:template name="blink-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:if test="count(. | $blinking) = count($blinking)"><xsl:value-of select="concat($indent, $thing, '.blink = 0;&#10;')" /></xsl:if>
  </xsl:template>
  <xsl:template name="blink-verb">
    <xsl:if test="$blinking">
// The time that what blinks has been at it.
inline void blinkOn(const std::vector&lt;Thing*&gt;&amp; things, float elapsed)
{
	for (Thing* thing : things) { thing->blink = std::max(0.0f, thing->blink - elapsed); }
}

// Gone for this moment, fifteen of them a second.
inline bool blinkedOut(const Thing&amp; thing) { return thing.blink > 0 &amp;&amp; static_cast&lt;int&gt;(thing.blink * 15) % 2 == 1; }
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
