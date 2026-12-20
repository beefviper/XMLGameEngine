<?xml version="1.0" encoding="UTF-8"?>
<!-- merge.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 29, 2026 -->

<!-- <merge variable /> first in the rule of a slid list on meeting its own
     kind: when their numbers are equal and neither has been made this
     slide, the one met is taken away and the mover holds the sum, and the
     rest of the rule follows; otherwise the step is refused (cells.xsl
     writes it in slideTiles). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: first in that rule, by a number of the list's own -->
  <xsl:template match="map/group/collisions/collision/merge[@variable and not(node())]" mode="covers">
    <xsl:if test="preceding-sibling::* or not(ancestor::group[1]/variables/variable[@name = current()/@variable]) or @*[local-name() != 'variable']">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;merge&gt; other than first in the rule of a slid list, by a number of its own'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="merge/@variable" mode="covers" />
</xsl:stylesheet>
