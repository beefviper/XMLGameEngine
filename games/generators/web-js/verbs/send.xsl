<?xml version="1.0" encoding="UTF-8"?>
<!-- send.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <send from="tune" into="heard">1</send>: so many of what one holds onto another,
     the top first, or <all />. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="condition/send | action/send | timer/send | otherwise/send | input/send | then/send | collision/send" mode="knows">
    <xsl:if test="@object">of a piece, from map to map</xsl:if>
    <xsl:if test="not(@object) and not(@from = $holders/@name or all and @from = $seen-packs/@name)">from what holds nothing</xsl:if>
    <xsl:if test="not(@object) and not(@into = $holders/@name)">into what holds nothing</xsl:if>
  </xsl:template>
  <xsl:template match="send/@from | send/@into | send/all" mode="knows" />

  <xsl:template match="send[@from]/@sprite" mode="knows"><xsl:if test="not(. = $seen-packs/sprite/@name)">that they do not have</xsl:if></xsl:template>

  <!-- wherever they are -->
  <xsl:template match="send[@from = //group[columns and rows]/@name]" mode="do" priority="2">
    <xsl:text>gather(</xsl:text><xsl:apply-templates select="$seen-packs[@name = current()/@from]" mode="called" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="called" /><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="send" mode="asked">
    <xsl:text>send(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@from]" mode="called" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="called" />
    <xsl:if test="not(all)"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:if>
    <xsl:if test="@sprite"><xsl:if test="all">, undefined</xsl:if><xsl:value-of select="concat(&quot;, '&quot;, @sprite, &quot;'&quot;)" /></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="send" mode="function-of">
    <xsl:if test="$seen-holders and //send[@from = $holders/@name]"><xsl:text>
// So many of what one holds, or all of it, onto another, the top one first. Whether
// there was anything.
function send(from, into, count = from.has.length</xsl:text><xsl:if test="//send/@sprite">, look = undefined</xsl:if><xsl:text>) {
  const sent = from.has.splice(-Math.min(count, from.has.length)).reverse();
  lay(sent, into</xsl:text><xsl:if test="//send/@sprite">, look</xsl:if><xsl:text>);
  layOut(from);
  return sent.length &gt; 0;
}
</xsl:text></xsl:if>
    <xsl:if test="not($seen-holders) and //send[not(@object)]"><xsl:text>
// So many of what one holds, or all of it, onto another, the top one first. Whether
// there was anything.
function send(from, into, count = from.has.length) {
  const sent = from.has.splice(-Math.min(count, from.has.length)).reverse();
  into.has.push(...sent);
  return sent.length > 0;
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
