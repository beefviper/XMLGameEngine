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
    <xsl:if test="not(@object) and not(@from = $holders/@name)">from what holds nothing</xsl:if>
    <xsl:if test="not(@object) and not(@into = $holders/@name)">into what holds nothing</xsl:if>
  </xsl:template>
  <xsl:template match="send/@from | send/@into | send/all" mode="knows" />

  <xsl:template match="send" mode="asked">
    <xsl:text>send(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@from]" mode="called" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="called" />
    <xsl:if test="not(all)"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="send" mode="function-of">
    <xsl:if test="//send[not(@object)]"><xsl:text>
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
