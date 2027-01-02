<?xml version="1.0" encoding="UTF-8"?>
<!-- menus.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- A <menu> said more plainly, as the engine reads it: a <marked style=> is a second
     look, and a choice's number, or the signs that there are others beside it, are
     words of its own. Mode "menus" is done after the pieces are written out. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="@* | node()" mode="menus">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="menus" /></xsl:copy>
  </xsl:template>

  <xsl:template match="group[menu/marked/@style]/sprite | group[menu/marked/@style]/*[self::row or self::column or self::cell or self::member]/sprite" mode="menus">
    <sprite name="plain"><xsl:apply-templates select="@* | node()" mode="menus" /></sprite>
    <sprite name="marked"><xsl:apply-templates select="@* | node()" mode="menus-marked" /></sprite>
  </xsl:template>
  <xsl:template match="menu/marked/@style" mode="menus"><xsl:attribute name="sprite">marked</xsl:attribute></xsl:template>

  <xsl:template match="node()" mode="menus-marked"><xsl:apply-templates select="." mode="menus" /></xsl:template>
  <xsl:template match="@*" mode="menus-marked"><xsl:copy /></xsl:template>
  <xsl:template match="sprite/*" mode="menus-marked">
    <xsl:variable name="of-group" select="parent::sprite/parent::group" />
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:if test="@style or $of-group or not(ancestor::group[1]/sprite)"><xsl:attribute name="style"><xsl:value-of select="ancestor::group[1]/menu/marked/@style" /></xsl:attribute></xsl:if>
      <xsl:call-template name="choice-words" />
    </xsl:copy>
  </xsl:template>

  <xsl:template match="group[menu[@method = 'numbered' or @method = 'turned']]//sprite/text" mode="menus">
    <xsl:copy><xsl:copy-of select="@*" /><xsl:call-template name="choice-words" /></xsl:copy>
  </xsl:template>
  <xsl:template name="choice-words">
    <xsl:variable name="method" select="ancestor::group[1]/menu/@method" />
    <xsl:variable name="words" select="content | number | choose | place | word" />
    <xsl:variable name="choice" select="ancestor::*[self::row or self::member][1]" />
    <xsl:variable name="number" select="$choice/self::row/@number | $choice/self::row/number" />
    <xsl:variable name="which"><xsl:choose><xsl:when test="$choice/self::member"><xsl:value-of select="count($choice/preceding-sibling::member) + 1" /></xsl:when><xsl:otherwise><xsl:value-of select="$number" /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:if test="self::text and $words and $method = 'numbered' and $which &lt;= 10"><content><xsl:value-of select="concat($which mod 10, ':')" /></content></xsl:if>
    <xsl:if test="self::text and $words and $method = 'turned'"><content>&lt;</content></xsl:if>
    <xsl:apply-templates select="$words" mode="menus" />
    <xsl:if test="self::text and $words and $method = 'turned'"><content>&gt;</content></xsl:if>
    <xsl:apply-templates select="node()[not(self::content or self::number or self::choose or self::place or self::word)]" mode="menus" />
  </xsl:template>
</xsl:stylesheet>
