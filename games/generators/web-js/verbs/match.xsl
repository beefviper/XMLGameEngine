<?xml version="1.0" encoding="UTF-8"?>
<!-- match.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <match group with variable into>: how many numbers two groups have alike, one's
     first with the other's first and so on, or <anywhere />. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/match | collision/match | condition/match | input/match | timer/match | otherwise/match | match/anywhere | match/@into" mode="knows" />
  <xsl:template match="match/@group | match/@with" mode="knows">
    <xsl:if test="not($grids[not(@copies)][@name = current()])">of what is no group of columns and rows</xsl:if>
  </xsl:template>
  <xsl:template match="match/@variable" mode="knows">
    <xsl:variable name="its" select="$grids[@name = current()/../@group or @name = current()/../@with]" />
    <xsl:if test="$its[not(variables/variable/@name = current() or columns/@name = current() or rows/@name = current())]">of a number they do not have</xsl:if>
  </xsl:template>

  <!-- status.right = matches(dials, setting, 'hue'); -->
  <xsl:template match="match" mode="do">
    <xsl:call-template name="live"><xsl:with-param name="text" select="@into" /></xsl:call-template>
    <xsl:value-of select="concat(' = ', substring('sharedBy', 1, 8 * boolean(anywhere)), substring('matches', 1, 7 * not(anywhere)), '(')" />
    <xsl:apply-templates select="$grids[@name = current()/@group]" mode="called" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="$grids[@name = current()/@with]" mode="called" /><xsl:text>, '</xsl:text>
    <xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template><xsl:text>');</xsl:text>
  </xsl:template>

  <xsl:template match="match" mode="function-of">
    <xsl:if test="//match[not(@variable)]"><xsl:call-template name="mark-function" /></xsl:if>
    <xsl:if test="//match[@variable][not(anywhere)]"><xsl:text>
// How many of some have the same number as the other in their place.
function matches(some, others, name) {
  return some.filter((thing, index) =&gt; thing[name] === others[index]?.[name]).length;
}
</xsl:text></xsl:if>
    <xsl:if test="//match/anywhere"><xsl:text>
// How many numbers two lists share wherever they are, each counted once.
function sharedBy(some, others, name) {
  const left = others.map(thing =&gt; thing[name]);
  return some.filter(thing =&gt; {
    const at = left.indexOf(thing[name]);
    if (at &lt; 0) return false;
    left.splice(at, 1);
    return true;
  }).length;
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
