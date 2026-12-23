<?xml version="1.0" encoding="UTF-8"?>
<!-- despawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <despawn>: one of a map's group goes, for good. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/group/collisions/collision/despawn[not(@*)] | map/group/actions/action/despawn[not(@*)]" mode="knows" />
  <xsl:template match="group[@copies]//despawn[not(@*)] | condition/despawn[@object] | collision/despawn[@object] | action/despawn[@object] | timer/despawn[@object] | input/despawn[@object]" mode="knows" />
  <xsl:template match="despawn/@object" mode="knows"><xsl:if test="not(. = $copied/@name)">that is not made while the game runs</xsl:if></xsl:template>

  <xsl:template match="despawn[@object]" mode="do" priority="2">
    <xsl:text>despawnAll(</xsl:text><xsl:apply-templates select="$copied[@name = current()/@object]" mode="called" /><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="despawn" mode="do">
    <xsl:param name="it" />
    <xsl:text>despawn(</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="called" /><xsl:value-of select="concat(', ', $it, ');')" />
  </xsl:template>

  <xsl:template match="despawn" mode="function-of">
    <xsl:text>
// Takes a thing out of its list.
function despawn(list, thing) {
  const at = list.indexOf(thing);
  if (at &gt;= 0) list.splice(at, 1);
</xsl:text>
    <xsl:if test="$copied"><xsl:text>  thing.gone = true;
  changed = true;
</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
    <xsl:if test="$copied"><xsl:text>
function despawnAll(list) {
  for (const thing of [...list]) despawn(list, thing);
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
