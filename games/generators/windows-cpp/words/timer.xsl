<?xml version="1.0" encoding="UTF-8"?>
<!-- timer.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A state's <timer>, <after> so many seconds or <every> so many: what is left of
     its wait, less each frame while the state is on top, and whole again when the
     state is pushed. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/timers | timers/timer | timer/@name | timer/after | timer/every" mode="knows" />
  <xsl:template match="timer/every[number(.) &lt;= 0]" mode="knows" priority="1">of no time</xsl:template>

  <!-- titleTimer, or titleTimer2 of several -->
  <xsl:template match="timer" mode="clock">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="ancestor::state/@name" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="@name"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:when>
      <xsl:otherwise>Timer<xsl:if test="../timer[2]"><xsl:value-of select="count(preceding-sibling::timer) + 1" /></xsl:if></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- titleTimer = 10; -->
  <xsl:template match="timer" mode="set-off">
    <xsl:apply-templates select="." mode="clock" /><xsl:text> = </xsl:text><xsl:apply-templates select="after | every" mode="value" /><xsl:text>;</xsl:text>
  </xsl:template>

  <!-- All of them, before anything moves: a screen one of them brings up plays
       what is left of the frame. -->
  <xsl:variable name="timed" select="$states[timers/timer]" />
  <xsl:template name="timers-name">
    <xsl:if test="$timed">&#9;&#9;void runTimers(float elapsed);&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="timers-function">
    <xsl:if test="$timed">
      <xsl:text>
	// The waits of the screen on top.
	void Game::runTimers(float elapsed)
	{
</xsl:text>
      <xsl:choose>
        <xsl:when test="$screens">
          <xsl:for-each select="$timed">
            <xsl:text>&#9;&#9;</xsl:text><xsl:if test="position() &gt; 1">else </xsl:if>
            <xsl:text>if (screen() == </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
            <xsl:apply-templates select="timers/timer" mode="run"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
            <xsl:text>&#9;&#9;}&#10;</xsl:text>
          </xsl:for-each>
        </xsl:when>
        <xsl:otherwise><xsl:apply-templates select="$timed/timers/timer" mode="run"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="timer" mode="run">
    <xsl:param name="indent" />
    <xsl:variable name="clock"><xsl:apply-templates select="." mode="clock" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="after">
        <xsl:call-template name="when">
          <xsl:with-param name="test" select="concat('runsOut(', $clock, ', elapsed)')" />
          <xsl:with-param name="commands" select="*[not(self::after)]" />
          <xsl:with-param name="indent" select="$indent" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat($indent, $clock, ' -= elapsed;&#10;', $indent, 'while (', $clock, ' &lt;= slack)&#10;', $indent, '{&#10;', $indent, '&#9;', $clock, ' += ')" />
        <xsl:apply-templates select="every" mode="value" /><xsl:text>;&#10;</xsl:text>
        <xsl:call-template name="when"><xsl:with-param name="test" select="''" /><xsl:with-param name="commands" select="*[not(self::every)]" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:call-template>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="timers" mode="verb">
// A timer this near its end is over: frames do not add up exactly.
constexpr float slack = 0.0001f;
<xsl:if test="//state/timers/timer/after">
// Takes a frame from what is left of a wait: true in the frame it is over.
inline bool runsOut(float&amp; left, float elapsed)
{
	const bool waiting = left > slack;
	left -= elapsed;
	return waiting &amp;&amp; left &lt;= slack;
}
</xsl:if></xsl:template>
</xsl:stylesheet>
