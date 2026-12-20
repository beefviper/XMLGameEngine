<?xml version="1.0" encoding="UTF-8"?>
<!-- jump.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- <jump>height</jump> in an action: from the ground, not on a ladder,
     up at the speed its pull takes that high, v * v = 2 * pull * height;
     else nothing, and nothing after it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: first in an action of a thing that lands -->
  <xsl:template match="object/actions/action/jump[not(@*)][not(preceding-sibling::*)]" mode="covers">
    <xsl:if test="count(ancestor::object[1] | $footed) != count($footed)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;jump&gt; other than first, of a thing that lands'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="node()" mode="covers" />
  </xsl:template>

  <xsl:template match="jump" mode="do">
    <xsl:param name="self" />
    <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:variable>
    <xsl:variable name="climbs" select="count($self | $climbers) = count($climbers)" />
    <xsl:value-of select="concat('if (!', $thing, '.grounded')" />
    <xsl:if test="$climbs"><xsl:value-of select="concat(' || ', $thing, '.climbing')" /></xsl:if>
    <xsl:text>) { return; }&#10;</xsl:text>
    <xsl:value-of select="concat($thing, '.velocity.y = -std::sqrt(2 * ', $thing, '.pull.y * ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="2" /></xsl:call-template>
    <xsl:value-of select="concat(');&#10;', $thing, '.grounded = false;&#10;', $thing, '.jumping = true;')" />
  </xsl:template>
</xsl:stylesheet>
