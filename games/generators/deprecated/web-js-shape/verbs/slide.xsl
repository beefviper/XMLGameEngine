<?xml version="1.0" encoding="UTF-8"?>
<!-- slide.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 29, 2026 -->

<!-- <slide class direction /> in an action: every one of a map's list as
     far as it goes that way, the nearest that way first, and the rest of
     the action only when one moved: if (!slideTiles({ column: 0, row: -1 })) { return; }
     A step into one of its own kind is a touch, the list's rule, which
     <merge>s them (cells.xsl writes slideTiles). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: first in a thing's action, of a list alone on its map -->
  <xsl:template match="object/actions/action/slide[@class and not(node())][@direction = 'up' or @direction = 'down' or @direction = 'left' or @direction = 'right']" mode="covers">
    <xsl:variable name="list" select="$slid[@class = current()/@class]" />
    <xsl:if test="preceding-sibling::* or count($list) != 1 or $list/../*[self::group or self::object][count(. | $list) != 1] or @*[not(local-name() = 'class' or local-name() = 'direction')]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;slide&gt; other than first in an action, of a list alone on its map'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="slide" mode="do">
    <xsl:text>if (!</xsl:text>
    <xsl:call-template name="slide-name"><xsl:with-param name="list" select="$slid[@class = current()/@class]" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="@direction = 'up'">({ column: 0, row: -1 })</xsl:when>
      <xsl:when test="@direction = 'down'">({ column: 0, row: 1 })</xsl:when>
      <xsl:when test="@direction = 'left'">({ column: -1, row: 0 })</xsl:when>
      <xsl:otherwise>({ column: 1, row: 0 })</xsl:otherwise>
    </xsl:choose>
    <xsl:text>) { return; }</xsl:text>
  </xsl:template>
</xsl:stylesheet>
