<?xml version="1.0" encoding="UTF-8"?>
<!-- bounce.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 24, 2026 -->

<!-- <bounce /> at an edge: back off it, its speed into the edge turned round; on a touch, off the side it met: bounce(ball, brick), written with the game when it is used (game.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, in a rule at an edge -->
  <xsl:template match="collision[@edge]/bounce[not(@* or *)]" mode="covers" />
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
    <xsl:choose>
      <!-- off a wall of a course, or a round thing off a round one, the way out of it -->
      <xsl:when test="$courses[@class = current()/../@class] or count(. | $round-bounces) = count($round-bounces)">
        <xsl:value-of select="concat('bounceOff(', $who, ', awayFrom(', $other, ', ', $who, '), ')" />
        <xsl:choose>
          <xsl:when test="normalize-space(.) != ''"><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:when>
          <xsl:otherwise>1</xsl:otherwise>
        </xsl:choose>
        <xsl:text>);</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('bounce(', $who, ', ', $other)" />
        <xsl:if test="$bounce-shares">
          <xsl:text>, </xsl:text>
          <xsl:choose>
            <xsl:when test="normalize-space(.) != ''"><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:when>
            <xsl:otherwise>1</xsl:otherwise>
          </xsl:choose>
        </xsl:if>
        <xsl:text>);</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="bounce" mode="edge">
    <xsl:param name="of" />
    <xsl:param name="edge" />
    <xsl:param name="self" select="/.." />
    <xsl:choose>
      <!-- keeping a share: turned round only while going out -->
      <xsl:when test="normalize-space(.) != ''">
        <xsl:variable name="share"><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
        <xsl:variable name="axis">
          <xsl:choose>
            <xsl:when test="$edge = 'top' or $edge = 'bottom'">y</xsl:when>
            <xsl:otherwise>x</xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:variable name="out">
          <xsl:choose>
            <xsl:when test="$edge = 'top' or $edge = 'left'"> &lt; 0</xsl:when>
            <xsl:otherwise> &gt; 0</xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:value-of select="concat('if (', $of, 'velocity.', $axis, $out, ') { ', $of, 'velocity.', $axis, ' *= -', $share, '; }')" />
      </xsl:when>
      <xsl:when test="$edge = 'top'"><xsl:value-of select="concat($of, 'velocity.y = Math.abs(', $of, 'velocity.y);')" /></xsl:when>
      <xsl:when test="$edge = 'bottom'"><xsl:value-of select="concat($of, 'velocity.y = -Math.abs(', $of, 'velocity.y);')" /></xsl:when>
      <xsl:when test="$edge = 'left'"><xsl:value-of select="concat($of, 'velocity.x = Math.abs(', $of, 'velocity.x);')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($of, 'velocity.x = -Math.abs(', $of, 'velocity.x);')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
