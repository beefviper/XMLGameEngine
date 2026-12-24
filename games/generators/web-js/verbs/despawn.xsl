<?xml version="1.0" encoding="UTF-8"?>
<!-- despawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <despawn>: one of a map's group goes, for good. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map//group//despawn[not(@*)]" mode="knows" />
  <xsl:template match="group[@copies or group/@copies]//despawn[not(@*)] | condition/despawn[@object] | collision/despawn[@object] | action/despawn[@object] | timer/despawn[@object] | then/despawn[@object] | input/despawn[@object] | otherwise/despawn[@object]" mode="knows" />
  <xsl:template match="despawn/@object" mode="knows"><xsl:if test="not(. = $copied/ancestor-or-self::group/@name or . = $maps/group[not(group) or not(group/group)]/@name)">that is not made while the game runs</xsl:if></xsl:template>

  <!-- shapes go with their blocks -->
  <xsl:template match="despawn[@object = //map/group[shape]/@name]/@object" mode="knows" priority="2"><xsl:if test="$piece-blocks[ancestor-or-self::group/@char or sprite/@char][not(ancestor-or-self::group/@name = current()/../../despawn/@object)]">of shapes, and not of all that is there</xsl:if></xsl:template>
  <xsl:template match="despawn[@object]" mode="do" priority="2">
    <xsl:for-each select="$maps//group[not(group)][ancestor-or-self::group/@name = current()/@object]"><xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if><xsl:choose><xsl:when test="$gathered">despawnAll(<xsl:apply-templates select="." mode="called" />);</xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="called" /><xsl:text>.length = 0;</xsl:text></xsl:otherwise></xsl:choose></xsl:for-each>
    <xsl:for-each select="$copied[ancestor-or-self::group/@name = current()/@object]">
      <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
      <xsl:text>despawnAll(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>);</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="despawn" mode="do">
    <xsl:param name="it" />
    <xsl:text>despawn(</xsl:text>
    <xsl:choose>
      <xsl:when test="ancestor::group[1]/group or ancestor::group[2]"><xsl:value-of select="concat($it, '.list')" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="ancestor::group[1]" mode="called" /></xsl:otherwise>
    </xsl:choose><xsl:value-of select="concat(', ', $it, ');')" />
  </xsl:template>

  <xsl:template match="despawn" mode="function-of">
    <xsl:if test="//despawn[not(@object) or @object = $copied/ancestor-or-self::group/@name]"><xsl:text>
// Takes a thing out of its list.
function despawn(list, thing) {
  const at = list.indexOf(thing);
  if (at &gt;= 0) list.splice(at, 1);
</xsl:text>
    <xsl:if test="$gathered"><xsl:text>  thing.gone = true;
  changed = true;
</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text></xsl:if>
    <xsl:if test="$gathered"><xsl:text>
function despawnAll(list) {
  for (const thing of [...list]) despawn(list, thing);
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
