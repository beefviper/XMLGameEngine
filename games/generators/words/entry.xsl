<?xml version="1.0" encoding="UTF-8"?>
<!-- entry.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- How high the letters of an entry's keyboard on the screen are, when that is not
     as high as its text: a keyboard that was given no style of its own fits in the
     window, and covers no more than half of it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object" mode="keys-size">
    <xsl:variable name="text" select="sprite/text" />
    <xsl:variable name="size" select="number(($text/size | /game/styles/style[@name = $text/@style][not($text/size)]/size)[1])" />
    <xsl:variable name="count" select="2 + 10 * boolean(entry/digits) + 26 * boolean(entry/letters or entry/capitals) + boolean(entry/letters) + boolean(entry/spaces)" />
    <xsl:variable name="across" select="/game/window/width div 26" />
    <xsl:variable name="down" select="/game/window/height div 2 div (1.75 * ceiling($count div 10) + 1)" />
    <xsl:variable name="room" select="floor($across * ($across &lt;= $down) + $down * ($down &lt; $across))" />
    <xsl:variable name="eights" select="8 * boolean($size mod 8 = 0) + boolean($size mod 8 != 0)" />
    <xsl:variable name="fits" select="$room - $room mod $eights" />
    <xsl:if test="not(entry/keyboard/@style) and $size &gt; $fits and $size &gt; 8">
      <xsl:value-of select="$fits * ($fits &gt;= 8) + 8 * ($fits &lt; 8)" />
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
