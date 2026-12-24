<?xml version="1.0" encoding="UTF-8"?>
<!-- split.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <split />: a chain cut in two at one of its links (../cells.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map//collision/split | map//action/split" mode="knows">
    <xsl:choose>
      <xsl:when test="not(ancestor::group/chain)">of what no chain is made of</xsl:when>
      <xsl:when test="ancestor::group/variables">of things with numbers of their own</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="split" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('split(', $it, ');')" /></xsl:template>

  <xsl:template match="split" mode="function-of">
    <xsl:variable name="looks" select="boolean(ancestor::group[parent::map]//sprite[2])" />
    <xsl:text>
// Cuts a chain in two at one of its links. What came behind it has a head of its
// own, the first of them, which goes on toward the cut</xsl:text><xsl:if test="$looks">, with the look of the old one</xsl:if><xsl:text>.
function split(thing) {
  const head = </xsl:text><xsl:call-template name="chain-kind" /><xsl:text>.find(each => each.links &amp;&amp; (each === thing || each.links.includes(thing)));
  if (!head) return;
  const [next, ...behind] = head.links.slice(head.links.indexOf(thing) + 1);
  head.links.length = Math.max(head.links.indexOf(thing), 0);
  if (!next) return;
  const { direction, every, wait } = head;
  const toCut = Math.sign(thing.column - next.column);
  Object.assign(next, { links: behind, direction: { 1: 'right', [-1]: 'left' }[toCut] ?? direction, every, wait });
</xsl:text>
    <xsl:if test="$looks"><xsl:choose>
      <xsl:when test="$resized or $animations or $look-timed"><xsl:text>  become(next, head.look);&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  next.look = head.look;&#10;</xsl:text></xsl:otherwise>
    </xsl:choose></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
