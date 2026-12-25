<?xml version="1.0" encoding="UTF-8"?>
<!-- shift.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- <shift object="swarm"><x>1</x></shift>: some things and the places they go home to,
     so much to a side. One on a path goes on along it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/shift | action/shift | timer/shift | condition/shift | input/shift | shift/x | shift/y" mode="knows" />
  <xsl:template match="shift/@object" mode="knows"><xsl:if test="not($movable[ancestor-or-self::*/@name = current()])">of what is not there</xsl:if></xsl:template>

  <xsl:template match="shift" mode="do">
    <xsl:text>shift(</xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*/@name = current()/@object]" /></xsl:call-template>
    <xsl:text>, </xsl:text><xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if>
    <xsl:text>, </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="shift" mode="function-of">
    <xsl:variable name="its" select="$kinds[ancestor-or-self::*/@name = //shift/@object]" />
    <xsl:variable name="homes" select="$its[count(. | $going-home) = count($going-home)]" />
    <xsl:text>
// So much to a side, each of them</xsl:text><xsl:if test="$homes"> and its home; one on a path goes on along it</xsl:if><xsl:text>.
function shift(things, x, y) {
  for (const thing of things) {
</xsl:text>
    <xsl:if test="$homes"><xsl:text>    </xsl:text><xsl:if test="count($homes) != count($its)">if (thing.home) </xsl:if><xsl:text>thing.home = { x: thing.home.x + x, y: thing.home.y + y };
</xsl:text></xsl:if>
    <xsl:if test="$its[count(. | $followers) = count($followers)]"><xsl:text>    if (thing.onPath) continue;
</xsl:text></xsl:if>
    <xsl:text>    thing.x += x;
    thing.y += y;
  }
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
