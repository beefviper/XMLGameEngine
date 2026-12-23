<?xml version="1.0" encoding="UTF-8"?>
<!-- timer.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A state's <timer> <after> so many seconds: the state counts how long it has
     been on top, from when it is pushed. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/timers | timers/timer | timer/after" mode="knows" />
  <xsl:template match="state/timers/timer" mode="knows"><xsl:if test="not(after)">that goes off again and again</xsl:if></xsl:template>

  <!-- titleTime -->
  <xsl:template match="state" mode="clock"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>Time</xsl:template>

  <xsl:template match="state" mode="timers">
    <xsl:if test="timers">
      <xsl:variable name="clock"><xsl:apply-templates select="." mode="clock" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;const float before = ', $clock, ';&#10;&#9;&#9;', $clock, ' += elapsed;&#10;')" />
      <xsl:for-each select="timers/timer">
        <xsl:variable name="after"><xsl:apply-templates select="after" mode="value" /></xsl:variable>
        <xsl:call-template name="when">
          <xsl:with-param name="test" select="concat('before &lt;= ', $after, ' &amp;&amp; ', $clock, ' &gt; ', $after)" />
          <xsl:with-param name="commands" select="*[not(self::after)]" />
        </xsl:call-template>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
