<?xml version="1.0" encoding="UTF-8"?>
<!-- drop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- <drop /> in an action of a thing that carries: what it carries put
     down where it is, not taken up again until it has been walked off:
     hero.dropped = hero.carried; hero.carried = nullptr; -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, in an action of a thing that carries -->
  <xsl:template match="object/actions/action/drop[not(@* or node())]" mode="covers">
    <xsl:if test="count(ancestor::object[1] | $carriers) != count($carriers)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;drop /&gt; of a thing that carries nothing'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="drop" mode="do">
    <xsl:param name="self" />
    <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat($thing, '.dropped = ', $thing, '.carried;&#10;', $thing, '.carried = nullptr;')" />
  </xsl:template>
</xsl:stylesheet>
