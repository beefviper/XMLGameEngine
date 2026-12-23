<?xml version="1.0" encoding="UTF-8"?>
<!-- reset.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <reset /> in an object's rule: it starts again, by the function written with
     its record (objects.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/collisions/collision/reset[not(@*)]" mode="knows" />

  <xsl:template match="reset" mode="do">
    <xsl:apply-templates select="ancestor::object" mode="start-name" /><xsl:text>();</xsl:text>
  </xsl:template>
</xsl:stylesheet>
