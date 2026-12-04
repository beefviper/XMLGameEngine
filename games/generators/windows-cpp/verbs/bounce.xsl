<?xml version="1.0" encoding="UTF-8"?>
<!-- bounce.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 13, 2026 -->

<!-- <bounce /> at an edge: back off it, its speed into the edge turned round; on a touch, off the side it met: bounce(ball, *brick), written with the game when it is used (game.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, in a rule at an edge -->
  <xsl:template match="collision[@edge]/bounce[not(@* or node())]" mode="covers" />
  <!-- and in an object's rule on a touch, bare or keeping a share of its speed -->
  <xsl:template match="object/collisions/collision[not(@edge)]/bounce[not(@* or *)]" mode="covers" />
  <!-- and bare, in a list's rule on a touch, or of named members on a table -->
  <xsl:template match="group[member]/collisions/collision[not(@edge)]/bounce[not(@* or node())]" mode="covers">
    <xsl:if test="count(../../.. | $member-lists) != count($member-lists) and not(../../../member[count(. | $table-owners) = count($table-owners)])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;bounce&gt; in &lt;collision&gt;'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="bounce" mode="touch">
    <xsl:param name="who" />
    <xsl:param name="other" />
    <xsl:param name="self" />
    <xsl:value-of select="concat('bounce(', $who, ', ', $other)" />
    <xsl:if test="$bounce-shares">
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="normalize-space(.) != ''"><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:when>
        <xsl:otherwise>1</xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="bounce" mode="edge">
    <xsl:param name="of" />
    <xsl:param name="edge" />
    <xsl:choose>
      <xsl:when test="$edge = 'top'"><xsl:value-of select="concat($of, 'velocity.y = std::abs(', $of, 'velocity.y);')" /></xsl:when>
      <xsl:when test="$edge = 'bottom'"><xsl:value-of select="concat($of, 'velocity.y = -std::abs(', $of, 'velocity.y);')" /></xsl:when>
      <xsl:when test="$edge = 'left'"><xsl:value-of select="concat($of, 'velocity.x = std::abs(', $of, 'velocity.x);')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($of, 'velocity.x = -std::abs(', $of, 'velocity.x);')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
