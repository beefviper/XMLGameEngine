<?xml version="1.0" encoding="UTF-8"?>
<!-- undo.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 29, 2026 -->

<!-- <undo /> on a key of the played screen: the last move taken back, and
     nothing else that press: undo(); return; Each press of that screen that
     moves a piece of a map keeps the game as it was before it (a Moment)
     first (game.xsl, cells.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: alone on a key of the played screen, with maps of cells -->
  <xsl:template match="input/undo[not(@* or node())]" mode="covers">
    <xsl:if test="count(ancestor::state[1] | $played) != 1 or not($cell-maps) or ../*[not(self::button or self::undo)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;undo /&gt; other than alone on a key of the played screen'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="undo" mode="do">undo(); return;</xsl:template>
</xsl:stylesheet>
