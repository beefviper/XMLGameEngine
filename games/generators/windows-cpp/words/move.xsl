<?xml version="1.0" encoding="UTF-8"?>
<!-- move.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <move direction="up">step</move> in an action: a velocity while its key is
     held. An action is a bool of its record, on while a key of its is down, and
     steerX and steerY make the velocity of those held. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/actions | group/actions | action | action/move/@direction" mode="knows" />
  <xsl:template match="action/@name" mode="knows">
    <xsl:if test="../../../variables/variable/@name = string(.)">an action and a variable both called <xsl:value-of select="." /></xsl:if>
  </xsl:template>
  <xsl:template match="action/move" mode="knows">
    <xsl:if test="wait">a &lt;move&gt; from cell to cell</xsl:if>
    <xsl:if test="count(ancestor::actions/action/move[@direction = current()/@direction]) &gt; 1">two actions that move the same way</xsl:if>
  </xsl:template>

  <xsl:template match="action" mode="held">
    <xsl:text>&#9;&#9;bool </xsl:text><xsl:call-template name="member-name" /><xsl:text> = false;&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="object | group" mode="steer">
    <xsl:call-template name="steer-axis">
      <xsl:with-param name="axis" select="'x'" />
      <xsl:with-param name="on" select="actions/action/move[@direction = 'right']" /><xsl:with-param name="back" select="actions/action/move[@direction = 'left']" />
    </xsl:call-template>
    <xsl:call-template name="steer-axis">
      <xsl:with-param name="axis" select="'y'" />
      <xsl:with-param name="on" select="actions/action/move[@direction = 'down']" /><xsl:with-param name="back" select="actions/action/move[@direction = 'up']" />
    </xsl:call-template>
  </xsl:template>

  <xsl:template name="steer-axis">
    <xsl:param name="axis" />
    <xsl:param name="on" />
    <xsl:param name="back" />
    <xsl:if test="$on | $back">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;&#9;// The way its keys held move it.&#10;&#9;static void steer</xsl:text>
      <xsl:value-of select="translate($axis, 'xy', 'XY')" />
      <xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one, ')&#10;&#9;{&#10;&#9;&#9;', $one, '.velocity.', $axis, ' = ')" />
      <xsl:if test="$on"><xsl:apply-templates select="$on" mode="steer"><xsl:with-param name="one" select="$one" /><xsl:with-param name="alone" select="not($back)" /></xsl:apply-templates></xsl:if>
      <xsl:if test="$back">
        <xsl:choose>
          <xsl:when test="$on"><xsl:text> - </xsl:text></xsl:when>
          <xsl:otherwise>-</xsl:otherwise>
        </xsl:choose>
        <xsl:apply-templates select="$back" mode="steer"><xsl:with-param name="one" select="$one" /></xsl:apply-templates>
      </xsl:if>
      <xsl:text>;&#10;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="move" mode="steer">
    <xsl:param name="one" />
    <xsl:param name="alone" select="false()" />
    <xsl:if test="not($alone)">(</xsl:if>
    <xsl:value-of select="concat($one, '.')" />
    <xsl:for-each select=".."><xsl:call-template name="member-name" /></xsl:for-each>
    <xsl:text> ? </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text> : 0.0f</xsl:text>
    <xsl:if test="not($alone)">)</xsl:if>
  </xsl:template>
</xsl:stylesheet>
