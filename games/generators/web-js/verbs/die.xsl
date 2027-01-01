<?xml version="1.0" encoding="UTF-8"?>
<!-- die.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <die />: out of play until it is started again, not drawn, moved or touched. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/die | action/die | then/die[ancestor::objects] | timer/die[ancestor::objects] | condition/die[ancestor::objects][ancestor::action or ancestor::timer or ancestor::collision]" mode="knows" />

  <xsl:template match="die" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('die(', $it, ');')" /></xsl:template>

  <xsl:template match="die" mode="function-of"><xsl:call-template name="die-function" /></xsl:template>
  <xsl:template name="die-function">
    <xsl:text>
// Out of play until it is started again: what is not visible is not touched.
function die(thing) {
  thing.visible = false;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
