<?xml version="1.0" encoding="UTF-8"?>
<!-- despawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <despawn>: one of a map's group goes, for good. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/group/collisions/collision/despawn[not(@*)] | map/group/actions/action/despawn[not(@*)]" mode="knows" />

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
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
