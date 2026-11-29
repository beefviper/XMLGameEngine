<?xml version="1.0" encoding="UTF-8"?>
<!-- shove.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 29, 2026 -->

<!-- <shove /> in the rule of a piece that hops, on stepping into one of a
     list: that one a cell on the same way, if its cell is free, and the
     rest of the rule only then: if (shoveCrate(*crate, way)) { ... }
     (cells.xsl writes it). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: first in a rule of a piece that hops, on a list of its map
       that meets nothing else by rules of its own -->
  <xsl:template match="map/object/collisions/collision/shove[not(@* or node())]" mode="covers">
    <xsl:variable name="list" select="ancestor::map[1]/group[@class = current()/../@class]" />
    <xsl:if test="preceding-sibling::* or count(ancestor::object[1] | $hoppers) != count($hoppers) or count($list) != 1
        or $list/collisions/collision[@class != ancestor::object[1]/@class] or ancestor::map[1]/*[collisions/collision/@class = $list/@class][count(. | ancestor::object[1]) != 1]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;shove /&gt; other than first in a rule of a piece that hops, on a list only it meets'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
