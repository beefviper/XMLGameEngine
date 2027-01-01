<?xml version="1.0" encoding="UTF-8"?>
<!-- bodies.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <body>: what stacks, topples and hangs, <tie>, which holds two of them together, and
     <cut>: what a game has of each, for both generators. $bodies is the generator's. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="ties" select="$kinds[tie]" />
  <xsl:variable name="bodied" select="$bodies | $ties" />
  <!-- what the solver does only where a game has it -->
  <xsl:variable name="bouncy-bodies" select="$bodies/body/bounce" />
  <xsl:variable name="upright-bodies" select="$bodies/body/upright" />
  <xsl:variable name="pins" select="$ties/tie/pin" />
  <xsl:variable name="springs" select="$ties/tie/spring" />
  <xsl:variable name="holding-ties" select="$ties/tie/holds" />
  <xsl:variable name="tie-cuts" select="//cut" />
  <xsl:variable name="touched-ties" select="$ties[collisions/collision] | $bodies/collisions//cut" />
  <xsl:variable name="turned-bodies" select="$bodies[(. | ancestor::group)/body/@turns]" />

  <!-- <physics><bodies>: how they are made to agree -->
  <xsl:variable name="body-way" select="/game/physics/bodies" />
  <xsl:variable name="by-rounds" select="$body-way/@method = 'rounds'" />
  <xsl:variable name="by-places" select="$body-way/@method = 'places'" />
  <xsl:variable name="body-steps">
    <xsl:choose>
      <xsl:when test="$body-way/rate"><xsl:value-of select="normalize-space($body-way/rate)" /></xsl:when>
      <xsl:when test="$by-rounds">60</xsl:when>
      <xsl:otherwise>480</xsl:otherwise>
    </xsl:choose>
  </xsl:variable>
  <xsl:template match="physics/bodies | physics/bodies/@method | physics/bodies/rate" mode="knows" />

  <xsl:template match="object/body | group/body | body/@turns | body/upright | body/bounce | bitmap/@drawn-width | bitmap/@drawn-height" mode="knows" />
  <xsl:template match="*[(. | ancestor::group)/body]/friction" mode="knows" priority="2" />
  <xsl:template match="body" mode="knows" priority="1">
    <xsl:variable name="its" select=".. | ../ancestor::group" />
    <xsl:choose>
      <xsl:when test="ancestor::map">of what is in a map</xsl:when>
      <xsl:when test="$felt">beside air, water or a pull of a place</xsl:when>
      <xsl:when test="$its[pivot or sway] or $its/actions/action[swing or turn]">of what turns by itself</xsl:when>
      <xsl:when test="$its/collisions//carry">of what carries others</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object/tie | tie/@from | tie/@to | tie/from | tie/to | tie/holds | tie/from/x | tie/from/y | tie/to/x | tie/to/y
      | tie/pin | tie/rod | tie/spring | tie/rope | tie/*/length | tie/*/thickness | tie/*/color | rope/links | spring/bounces | spring/fade" mode="knows" />
  <xsl:template match="tie" mode="knows" priority="1">
    <xsl:if test="not(($objects | $kinds)[not(ancestor::map)]/@name = @from and ($objects | $kinds)[not(ancestor::map)]/@name = @to)">of what is no one thing, or not there</xsl:if>
  </xsl:template>
  <xsl:template match="cut | cut/@object" mode="knows" />
  <xsl:template match="cut" mode="knows" priority="1"><xsl:if test="*">one that says more</xsl:if></xsl:template>
</xsl:stylesheet>
