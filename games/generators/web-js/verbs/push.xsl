<?xml version="1.0" encoding="UTF-8"?>
<!-- push.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <push state> puts a state over the one played, <pop /> goes back to the one
     below, and <pop state> puts another in its place. The last one left is never popped. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="input/push | conditions//condition/push | conditions//otherwise/push | state/timers/timer/push | push/@state
      | input/pop | conditions//condition/pop | state/timers/timer/pop | pop/@state" mode="knows" />

  <xsl:template match="push | pop" mode="do">
    <xsl:variable name="to" select="$states[@name = current()/@state]" />
    <xsl:choose>
      <xsl:when test="self::push">push(</xsl:when>
      <xsl:when test="@state">replace(</xsl:when>
      <xsl:otherwise>pop(</xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="$to" mode="called" />
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template name="its-timers"><xsl:if test="$watched"><xsl:text>  if (state === </xsl:text><xsl:apply-templates select="$watching" mode="called" /><xsl:text>) watched = {};&#10;</xsl:text></xsl:if><xsl:if test="$states/timers"><xsl:text>  startTimers(state);&#10;</xsl:text></xsl:if>
    <xsl:if test="$music[not(@sound = $loops/@name)]"><xsl:value-of select="concat('  if (state.music', substring(' &amp;&amp; !sounds[state.music].loop', 1, 99 * boolean($music[@sound = $loops/@name])), ') playSound(state.music);&#10;')" /></xsl:if></xsl:template>
  <xsl:template match="push" mode="state-verb">
    <xsl:text>
// Plays another state over this one.
function push(state) {
  change([...stack, state]);
</xsl:text><xsl:call-template name="its-timers" /><xsl:text>}
</xsl:text>
  </xsl:template>
  <xsl:template match="pop" mode="state-verb">
    <xsl:text>
// Back to the state this one was put over.
function pop() {
  if (stack.length &gt; 1) change(stack.slice(0, -1));
}
</xsl:text>
  </xsl:template>
  <xsl:template match="pop[@state]" mode="state-verb">
    <xsl:text>
// Another state in place of this one.
function replace(state) {
  change([...stack.slice(0, -1), state]);
</xsl:text><xsl:call-template name="its-timers" /><xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
