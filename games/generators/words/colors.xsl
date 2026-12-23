<?xml version="1.0" encoding="UTF-8"?>
<!-- colors.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The colours a game names, each as red, green and blue: 230, 180, 30 for
     gold. Some of the names are other colours elsewhere (a browser's gold is
     yellower), so a target writes the numbers. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="colors" select="' black=0,0,0 white=255,255,255 red=255,0,0 green=0,255,0 blue=0,0,255 yellow=255,255,0 magenta=255,0,255 cyan=0,255,255 grey=128,128,128 darkgrey=64,64,64 lightgrey=192,192,192 brown=139,69,19 orange=255,165,0 purple=128,0,128 darkblue=0,0,139 darkgreen=0,100,0 forestgreen=34,139,34 gold=230,180,30 peach=255,214,170 '" />

  <xsl:template name="rgb">
    <xsl:param name="color" />
    <xsl:variable name="numbers" select="substring-before(substring-after($colors, concat(' ', normalize-space($color), '=')), ' ')" />
    <xsl:value-of select="concat(substring-before($numbers, ','), ', ', substring-before(substring-after($numbers, ','), ','), ', ', substring-after(substring-after($numbers, ','), ','))" />
  </xsl:template>
</xsl:stylesheet>
