<?xml version="1.0" encoding="UTF-8"?>
<!-- reset.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <reset /> in a rule of an object: it starts again (things.xsl writes how). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- the objects a rule starts again -->
  <xsl:variable name="restarted" select="$objects[collisions/collision/reset]" />

  <xsl:template match="object/collisions/collision/reset[not(@*)]" mode="knows" />
  <xsl:template match="reset" mode="statement">
    <xsl:text>start</xsl:text>
    <xsl:apply-templates select="ancestor::object" mode="title" />
    <xsl:text>();</xsl:text>
  </xsl:template>
</xsl:stylesheet>
