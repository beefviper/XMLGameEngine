<?xml version="1.0" encoding="UTF-8"?>
<!-- names.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A name in the game file as a name in a program: its words, split at
     anything that is not a letter or a digit, run together. row_gap is rowGap
     ("camel") or RowGap ("capital"); one that would start with a digit has an
     n put before it. Which names a language keeps for itself is the target's
     own to know. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="lower" select="'abcdefghijklmnopqrstuvwxyz'" />
  <xsl:variable name="upper" select="'ABCDEFGHIJKLMNOPQRSTUVWXYZ'" />
  <xsl:variable name="digits" select="'0123456789'" />

  <xsl:template name="camel">
    <xsl:param name="name" />
    <xsl:variable name="capital"><xsl:call-template name="capital"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat(translate(substring($capital, 1, 1), $upper, $lower), substring($capital, 2))" />
  </xsl:template>

  <xsl:template name="capital">
    <xsl:param name="name" />
    <xsl:variable name="others" select="translate($name, concat($lower, $upper, $digits), '')" />
    <xsl:variable name="words" select="normalize-space(translate($name, $others, '                                        '))" />
    <xsl:if test="$words != '' and contains($digits, substring($words, 1, 1))">N</xsl:if>
    <xsl:call-template name="run-together"><xsl:with-param name="words" select="$words" /></xsl:call-template>
  </xsl:template>

  <xsl:template name="run-together">
    <xsl:param name="words" />
    <xsl:variable name="word" select="substring-before(concat($words, ' '), ' ')" />
    <xsl:value-of select="concat(translate(substring($word, 1, 1), $lower, $upper), substring($word, 2))" />
    <xsl:if test="contains($words, ' ')">
      <xsl:call-template name="run-together"><xsl:with-param name="words" select="substring-after($words, ' ')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
