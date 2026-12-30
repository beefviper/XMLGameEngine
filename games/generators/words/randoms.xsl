<?xml version="1.0" encoding="UTF-8"?>
<!-- randoms.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 30, 2026 -->

<!-- The ways a game says it makes its random numbers, <random method="register">,
     and the sums they are made with, which every target writes alike: a register's
     bits, what is multiplied and added, the numbers of a table. What holds them,
     and <draw>, are the target's. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- the game's usual ones, when it says how, and those with a name -->
  <xsl:variable name="usual-random" select="/game/random[not(@name)]" />
  <xsl:variable name="named-randoms" select="/game/random[@name]" />
  <!-- one that is not the usual twister, and those started from the game's seed -->
  <xsl:variable name="own-usual" select="$usual-random[@method != 'twister']" />
  <xsl:variable name="unseeded-randoms" select="$named-randoms[not(seed)]" />

  <xsl:template match="game/random | game/random/@* | game/random/bits | game/random/tap | game/random/multiply | game/random/add
      | game/random/modulo | game/random/number | game/random/min | game/random/max | game/random/seed" mode="knows" priority="1" />
  <xsl:template match="random/@from | draw[not(ancestor::state[1][inputs//undo])] | draw/@random | draw/next | draw/previous | draw/times" mode="knows" />
  <xsl:template match="draw[ancestor::state[1][inputs//undo]]" mode="knows">where a press can be undone</xsl:template>
  <xsl:template match="bits[not(parent::random)] | bits/value | bits/bit" mode="knows" />

  <!-- 2 by itself so many times -->
  <xsl:template name="two-to">
    <xsl:param name="power" />
    <xsl:choose>
      <xsl:when test="$power &gt; 0">
        <xsl:variable name="less"><xsl:call-template name="two-to"><xsl:with-param name="power" select="$power - 1" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="$less * 2" />
      </xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- all of a register's bits: 255 of 8 -->
  <xsl:template match="random" mode="all-bits">
    <xsl:variable name="over"><xsl:call-template name="two-to"><xsl:with-param name="power" select="number(bits)" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="$over - 1" />
  </xsl:template>

  <!-- The bit pushed in at the bottom, 3 >> 4 ^ 3 >> 7, and, going back, the one
       pushed in at the top. -->
  <xsl:template match="random" mode="bit-in">
    <xsl:param name="number" />
    <xsl:for-each select="tap">
      <xsl:if test="position() &gt; 1"> ^ </xsl:if>
      <xsl:value-of select="$number" /><xsl:if test="number(.) &gt; 1"><xsl:value-of select="concat(' &gt;&gt; ', number(.) - 1)" /></xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="random" mode="bit-back">
    <xsl:param name="number" />
    <xsl:value-of select="$number" />
    <xsl:for-each select="tap[number(.) != number(../bits)]"><xsl:value-of select="concat(' ^ ', $number, ' &gt;&gt; ', number(.))" /></xsl:for-each>
  </xsl:template>

  <!-- What its own <seed> starts it from: a number a register or a congruential
       can be at. -->
  <xsl:template match="random" mode="first">
    <xsl:variable name="all"><xsl:if test="bits"><xsl:apply-templates select="." mode="all-bits" /></xsl:if></xsl:variable>
    <xsl:choose>
      <xsl:when test="@method = 'register' and (seed &lt; 1 or seed &gt; $all)"><xsl:value-of select="1 + seed mod $all" /></xsl:when>
      <xsl:when test="@method = 'congruential' and seed mod modulo = 0 and not(add &gt; 0)">1</xsl:when>
      <xsl:when test="@method = 'congruential'"><xsl:value-of select="seed mod modulo" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="number(seed)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the least and the most of a table's numbers -->
  <xsl:template match="random" mode="least"><xsl:for-each select="number"><xsl:sort select="." data-type="number" /><xsl:if test="position() = 1"><xsl:value-of select="number(.)" /></xsl:if></xsl:for-each></xsl:template>
  <xsl:template match="random" mode="most"><xsl:for-each select="number"><xsl:sort select="." data-type="number" /><xsl:if test="position() = last()"><xsl:value-of select="number(.)" /></xsl:if></xsl:for-each></xsl:template>
  <!-- the numbers one apart from the next: 3, 1, 4 -->
  <xsl:template match="random" mode="numbers"><xsl:for-each select="number"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="number(.)" /></xsl:for-each></xsl:template>

  <!-- number - 1, number + 4: less so many -->
  <xsl:template name="less">
    <xsl:param name="number" />
    <xsl:param name="by" />
    <xsl:value-of select="$number" />
    <xsl:choose>
      <xsl:when test="$by &gt; 0"><xsl:value-of select="concat(' - ', $by)" /></xsl:when>
      <xsl:when test="$by &lt; 0"><xsl:value-of select="concat(' + ', -$by)" /></xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- How many steps a <draw> goes, when it is not just one. -->
  <xsl:template match="draw" mode="steps">
    <xsl:if test="times and normalize-space(times) != '1'"><xsl:apply-templates select="times" mode="value" /></xsl:if>
  </xsl:template>

  <!-- What it is, in words. -->
  <xsl:template match="random" mode="kind-of">
    <xsl:choose>
      <xsl:when test="@method = 'register'"><xsl:value-of select="concat('a shift register of ', number(bits), ' bits, never all 0')" /></xsl:when>
      <xsl:when test="@method = 'congruential'">multiplied, added to, and what is left over kept</xsl:when>
      <xsl:when test="@method = 'table'">a list read in order, then again</xsl:when>
      <xsl:when test="@method = 'bag'"><xsl:value-of select="concat('each from ', number(min), ' to ', number(max), ' once, before any comes again')" /></xsl:when>
      <xsl:otherwise>a Mersenne Twister</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
