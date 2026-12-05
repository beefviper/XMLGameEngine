<?xml version="1.0" encoding="UTF-8"?>
<!-- silence.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 5, 2026 -->

<!-- <silence sound /> of a sound that loops while a key is held (Touchdown's
     engine): nothing to write, as whether it sounds is asked each frame,
     and the thing out of play or out of what it burns is not heard
     (game.xsl, the sounding function). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: of a sound that loops while held, in the played screen's
       tests, where the thing it is of is out of play, out of what it burns
       or leaving the played screen -->
  <xsl:template match="state/conditions/condition/silence[@sound][not(node())]" mode="covers">
    <xsl:if test="@*[local-name() != 'sound'] or not($looped[@name = current()/@sound]) or count(ancestor::state[1] | $played) != 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;silence&gt; other than of a sound that loops while a key is held'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="silence/@sound" mode="covers" />

  <xsl:template match="silence" mode="do" />
</xsl:stylesheet>
