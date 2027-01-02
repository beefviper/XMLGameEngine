<?xml version="1.0" encoding="UTF-8"?>
<!-- rank.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- <rank variable="entry.score" into="table" />: an entry into its place in a table. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="input/rank | condition/rank | timer/rank | action/rank | collision/rank | rank/@variable" mode="knows" />
  <xsl:template match="rank/@into" mode="knows">
    <xsl:variable name="table" select="$kinds/self::group[@name = current()]" />
    <xsl:choose>
      <xsl:when test="not($table/member)">of no members</xsl:when>
      <xsl:when test="not($objects[@name = substring-before(current()/../@variable, '.')]/variables/variable/@name = substring-after(../@variable, '.'))">of a number it does not have</xsl:when>
      <xsl:when test="$table/words and not($objects[@name = substring-before(current()/../@variable, '.')][words or entry or parent::group/words])">of words, for what has none</xsl:when>
      <xsl:when test="//rank[substring-after(@variable, '.') != substring-after(current()/../@variable, '.') or @into != current()]">beside another table</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- rank(entry, table); -->
  <xsl:template match="rank" mode="do">
    <xsl:text>rank(</xsl:text><xsl:apply-templates select="$objects[@name = substring-before(current()/@variable, '.')]" mode="called" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="$kinds[@name = current()/@into]" mode="called" /><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="rank" mode="function-of">
    <xsl:variable name="by"><xsl:call-template name="camel"><xsl:with-param name="name" select="substring-after(@variable, '.')" /></xsl:call-template></xsl:variable>
    <xsl:text>
// An entry into its place in a table, the best first: above the first with less, and
// those move down.
function rank(entry, table) {
  const numbers = table.map(</xsl:text><xsl:apply-templates select="$kinds[@name = current()/@into]" mode="numbers-of" /><xsl:value-of select="concat(');&#10;  const place = numbers.findIndex(one =&gt; one.', $by, ' &lt; entry.', $by, ');&#10;')" />
    <xsl:text>  if (place &lt; 0) return;
  numbers.splice(place, 0, (</xsl:text><xsl:apply-templates select="$kinds[@name = current()/@into]" mode="numbers-of" /><xsl:text>)(entry));
  table.forEach((one, i) =&gt; Object.assign(one, numbers[i]));
}
</xsl:text>
  </xsl:template>
  <!-- ({ first, score }) => ({ first, score }): only the numbers of one of a group -->
  <xsl:template match="group" mode="numbers-of">
    <xsl:variable name="names"><xsl:for-each select="variables/variable"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:for-each><xsl:if test="words">, word</xsl:if></xsl:variable>
    <xsl:value-of select="concat('({ ', $names, ' }) =&gt; ({ ', $names, ' })')" />
  </xsl:template>
</xsl:stylesheet>
