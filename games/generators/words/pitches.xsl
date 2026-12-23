<?xml version="1.0" encoding="UTF-8"?>
<!-- pitches.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A note's pitch in hertz: a number as it is, a name and octave (C4, F#3,
     Bb5) worked out from A4, which is 440. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- The notes of octave 4. -->
  <xsl:variable name="octave" select="' C=261.6256 C#=277.1826 Db=277.1826 D=293.6648 D#=311.1270 Eb=311.1270 E=329.6276 E#=349.2282 Fb=329.6276 F=349.2282 F#=369.9944 Gb=369.9944 G=391.9954 G#=415.3047 Ab=415.3047 A=440 A#=466.1638 Bb=466.1638 B=493.8833 B#=523.2511 Cb=246.9417 '" />

  <xsl:template name="hertz">
    <xsl:param name="pitch" />
    <xsl:choose>
      <xsl:when test="string(number($pitch)) != 'NaN'"><xsl:value-of select="number($pitch)" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="number" select="translate($pitch, 'ABCDEFGb#', '')" />
        <xsl:variable name="middle" select="number(substring-before(substring-after($octave, concat(' ', substring-before($pitch, $number), '=')), ' '))" />
        <xsl:variable name="hertz">
          <xsl:call-template name="octaves"><xsl:with-param name="hertz" select="$middle" /><xsl:with-param name="up" select="$number - 4" /></xsl:call-template>
        </xsl:variable>
        <xsl:value-of select="round($hertz * 100) div 100" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="octaves">
    <xsl:param name="hertz" />
    <xsl:param name="up" />
    <xsl:choose>
      <xsl:when test="$up &gt; 0"><xsl:call-template name="octaves"><xsl:with-param name="hertz" select="$hertz * 2" /><xsl:with-param name="up" select="$up - 1" /></xsl:call-template></xsl:when>
      <xsl:when test="$up &lt; 0"><xsl:call-template name="octaves"><xsl:with-param name="hertz" select="$hertz div 2" /><xsl:with-param name="up" select="$up + 1" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$hertz" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
