<?xml version="1.0" encoding="UTF-8"?>
<!-- holders.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- What <holds> things of a class has them in a list, the last on top; a pack is a
     group of what is held. <send> takes them from one to another, <order> shuffles,
     and <starts> in a state says what is where as a game begins (dealOut). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="holders" select="$kinds[holds]" />
  <xsl:variable name="packs" select="$grids[@class = $holders/holds/@class]" />
  <xsl:variable name="dealt" select="$states/starts" />

  <xsl:template match="object/holds" mode="knows"><xsl:if test="../sprite">of what is seen</xsl:if></xsl:template>
  <xsl:template match="holds/@class" mode="knows" />
  <xsl:template match="group[columns or rows]/columns/@name | group[columns or rows]/rows/@name" mode="knows" />

  <!-- One of a pack: its numbers, and the row and the column it is of by the names
       they are given. -->
  <xsl:template match="group[not(sprite)][columns or rows]" mode="fields" priority="2">
    <xsl:param name="indent" select="'  '" />
    <xsl:apply-templates select="." mode="pack-numbers"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="variables/variable" mode="number-field"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="group" mode="pack-numbers">
    <xsl:param name="indent" />
    <xsl:for-each select="columns/@name | rows/@name">
      <xsl:value-of select="$indent" /><xsl:call-template name="camel"><xsl:with-param name="name" select="." /></xsl:call-template>
      <xsl:text>: </xsl:text>
      <xsl:choose>
        <xsl:when test="../self::columns"><xsl:value-of select="substring('column + 1', 1 + 9 * not(.. &gt; 1))" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="substring('row + 1', 1 + 6 * not(.. &gt; 1))" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- (topOf(tune).bell ?? 0), 0 of one that holds nothing; and tune.has.length -->
  <xsl:template name="held-number">
    <xsl:param name="it" />
    <xsl:param name="name" />
    <xsl:choose>
      <xsl:when test="starts-with($name, 'top.')">
        <xsl:value-of select="concat('(topOf(', $it, ').')" />
        <xsl:call-template name="field-name"><xsl:with-param name="name" select="substring-after($name, '.')" /></xsl:call-template>
        <xsl:text> ?? 0)</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($it, '.has.length')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What is where as a game begins. -->
  <xsl:template match="state/starts | starts/send | starts/order | order/@group" mode="knows" />
  <xsl:template match="condition/order[random] | action/order[random] | timer/order[random] | otherwise/order[random]" mode="knows"><xsl:if test="not(@group = $holders/@name)">of what holds nothing</xsl:if></xsl:template>
  <xsl:template match="order[random]" mode="do"><xsl:text>shuffle(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@group]" mode="called" /><xsl:text>.has);</xsl:text></xsl:template>
  <xsl:template match="starts[send[@from = following-sibling::send/@from]]" mode="knows" priority="2">that send a pack twice</xsl:template>
  <xsl:template name="dealing">
    <xsl:if test="$holders">
      <xsl:text>&#10;// What each holds as a game begins, the last on top.&#10;function dealOut() {&#10;</xsl:text>
      <xsl:for-each select="$holders">
        <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
        <xsl:variable name="sent" select="$dealt/send[all][@into = current()/@name][@from = $packs/@name]" />
        <xsl:variable name="shuffled" select="$dealt/order[@group = current()/@name][random]" />
        <xsl:value-of select="concat('  ', $it, '.has = [')" />
        <xsl:for-each select="$sent"><xsl:if test="position() &gt; 1">, </xsl:if>...<xsl:apply-templates select="$packs[@name = current()/@from]" mode="called" /></xsl:for-each>
        <xsl:text>]</xsl:text>
        <xsl:if test="$sent and not($shuffled)">.reverse()</xsl:if>
        <xsl:text>;&#10;</xsl:text>
        <xsl:if test="$shuffled"><xsl:value-of select="concat('  shuffle(', $it, '.has);&#10;')" /></xsl:if>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
      <xsl:if test="//order[random]">
        <xsl:text>
// Puts a list in any order.
function shuffle(list) {
  for (let i = list.length; i &gt; 1; --i) {
    const other = Math.min(Math.floor(between(0, i)), i - 1);
    [list[i - 1], list[other]] = [list[other], list[i - 1]];
  }
}
</xsl:text>
      </xsl:if>
      <xsl:if test="//condition[starts-with(@variable, 'top.')] or $holders[//text()[contains(., concat(current()/@name, '.top.'))]]">
        <xsl:text>
// What lies on top of the others, if anything.
function topOf(holder) {
  return holder.has.at(-1) ?? {};
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
