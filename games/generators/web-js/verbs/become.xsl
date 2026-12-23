<?xml version="1.0" encoding="UTF-8"?>
<!-- become.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <become sprite> shows another of a thing's looks, its own or, with object=,
     another's. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="input/become[@object] | condition/become[@object] | timer/become[@object] | collision/become | action/become | become/@object | become/@sprite" mode="knows" />

  <xsl:template match="become" mode="do">
    <xsl:param name="it" />
    <xsl:variable name="named" select="($kinds | $objects)[@name = current()/@object]" />
    <xsl:variable name="one"><xsl:apply-templates select="$named" mode="one" /></xsl:variable>
    <xsl:variable name="who">
      <xsl:choose>
        <xsl:when test="$named/self::group"><xsl:value-of select="$one" /></xsl:when>
        <xsl:when test="$named"><xsl:apply-templates select="$named" mode="called" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$it" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$named/self::group">
      <xsl:value-of select="concat('for (const ', $one, ' of ')" /><xsl:apply-templates select="$named" mode="called" /><xsl:text>) </xsl:text>
    </xsl:if>
    <xsl:value-of select="concat($who, &quot;.look = '&quot;, @sprite, &quot;';&quot;)" />
  </xsl:template>
</xsl:stylesheet>
