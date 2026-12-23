<?xml version="1.0" encoding="UTF-8"?>
<!-- reset.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <reset /> in an object's rule puts it back where it started and leaves its
     numbers; <reset object> starts one again whole. Both are functions written
     with its record (objects.xsl). In a key or a state's condition <reset /> is a
     new game (states.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/collisions/collision/reset[not(@*)]" mode="knows" />
  <xsl:template match="object/actions/action/reset[not(@*)] | object/timers/timer/reset[not(@*)]" mode="knows" />
  <!-- of a group, each member has its own way back -->
  <xsl:template match="group/collisions/collision/reset[not(@*)] | group/actions/action/reset[not(@*)] | group/timers/timer/reset[not(@*)]" mode="knows">
    <xsl:if test="../../../descendant-or-self::group[@copies]">of a thing made while the game runs</xsl:if>
  </xsl:template>
  <xsl:template match="input/reset[not(@*)] | conditions//condition/reset[not(@*)]" mode="knows" />
  <xsl:template match="collision/reset[@object] | action/reset[@object] | input/reset[@object] | condition/reset[@object] | timer/reset[@object] | then/reset[@object] | reset/@object | otherwise/reset[@object]" mode="knows" />

  <xsl:template match="group/collisions/collision/reset[not(@*)] | group/actions/action/reset[not(@*)] | group/timers/timer/reset[not(@*)]" mode="do" priority="1"><xsl:param name="it" /><xsl:value-of select="concat($it, '.reset(', substring($it, 1, 99 * boolean(../../../descendant-or-self::group[@many or columns or rows])), ');')" /></xsl:template>
  <xsl:template match="reset" mode="do">
    <xsl:apply-templates select="ancestor::object" mode="start-name" /><xsl:text>();</xsl:text>
  </xsl:template>
  <xsl:template match="input/reset[not(@*)] | conditions//condition/reset[not(@*)]" mode="do" priority="2">newGame();</xsl:template>
  <xsl:template match="reset[@object]" mode="do" priority="2">
    <xsl:for-each select="$placed[ancestor-or-self::*[self::object or self::group or self::member]/@name = current()/@object] | $begun-groups[@name = current()/@object]">
      <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
      <xsl:apply-templates select="." mode="begin-name" /><xsl:text>();</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
