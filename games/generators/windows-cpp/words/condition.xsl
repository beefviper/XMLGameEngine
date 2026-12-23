<?xml version="1.0" encoding="UTF-8"?>
<!-- condition.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <condition>: a test, and what is done when it holds. A state's are looked at
     when all has moved, and the first that holds is the only one that runs. One in
     a rule of a touch only says when the rule runs. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/conditions | conditions/condition | condition/@object | condition/@class | condition/@variable | condition/@sprite
      | condition/atleast | condition/atmost | condition/above | condition/below | condition/equal | condition/unequal
      | rules/condition | condition/condition | any/condition | condition/any | collision/any | collision/condition | condition/remaining" mode="knows" />
  <xsl:template match="condition" mode="knows" priority="1">
    <xsl:variable name="tests" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:choose>
      <xsl:when test="any" />
      <xsl:when test="condition and not(ancestor::conditions or ancestor::rules)">that holds others</xsl:when>
      <xsl:when test="@sprite and not(@object = $with-looks/@name)">of the look of no named object with several</xsl:when>
      <xsl:when test="not($tests) and @sprite" />
      <xsl:when test="remaining and (@variable or @sprite or not(@object or @class))">of some that a test picks</xsl:when>
      <xsl:when test="remaining and not(($kinds | $outer-groups)[not(ancestor::map)][@name = current()/@object or @class = current()/@class])">of what is not there, or in a map</xsl:when>
      <xsl:when test="remaining" />
      <xsl:when test="not(@variable and $tests)">unknown</xsl:when>
      <xsl:when test="@object and @class">an object of a class</xsl:when>
      <xsl:when test="@object and not($objects[@name = current()/@object or parent::group/@name = current()/@object])">of an object that is not in the game's screens</xsl:when>
      <xsl:when test="not(@object or @class) and not(ancestor::collision)">of no object</xsl:when>
      <xsl:when test="not(@object or @class) and not(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable/@name = @variable or contains(' x y velocity.x velocity.y ', concat(' ', @variable, ' ')))">how its own object moves</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- paddle1.score >= 11 || paddle2.score >= 11: any of the things it is about -->
  <xsl:template match="condition" mode="test">
    <xsl:param name="thing" />
    <xsl:param name="wrap" select="false()" />
    <xsl:variable name="variable" select="@variable" />
    <xsl:variable name="sprite" select="@sprite" />
    <xsl:variable name="number" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:variable name="against">
      <xsl:choose>
        <xsl:when test="atleast"> &gt;= </xsl:when>
        <xsl:when test="atmost"> &lt;= </xsl:when>
        <xsl:when test="above"> &gt; </xsl:when>
        <xsl:when test="below"> &lt; </xsl:when>
        <xsl:when test="equal"> == </xsl:when>
        <xsl:otherwise> != </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$number"><xsl:apply-templates select="$number" mode="value" /></xsl:if>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="remaining"><xsl:call-template name="remaining" /></xsl:when>
      <xsl:when test="any"><xsl:apply-templates select="any" mode="test"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="wrap" select="$wrap" /></xsl:apply-templates></xsl:when>
      <xsl:when test="@object or @class">
        <xsl:variable name="about" select="$objects[@name = current()/@object or parent::group/@name = current()/@object or @class = current()/@class or parent::group/@class = current()/@class]" />
        <xsl:if test="$wrap and count($about) &gt; 1">(</xsl:if>
        <xsl:for-each select="$about">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:if test="$sprite">
            <xsl:apply-templates select="." mode="field" /><xsl:text>.look == </xsl:text>
            <xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template>
            <xsl:if test="$number"> &amp;&amp; </xsl:if>
          </xsl:if>
          <xsl:if test="$number">
            <xsl:apply-templates select="." mode="field" />
            <xsl:apply-templates select="." mode="part"><xsl:with-param name="part" select="$variable" /></xsl:apply-templates>
            <xsl:value-of select="$against" />
          </xsl:if>
        </xsl:for-each>
        <xsl:if test="$wrap and count($about) &gt; 1">)</xsl:if>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$thing" />
        <xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="part"><xsl:with-param name="part" select="$variable" /></xsl:apply-templates>
        <xsl:value-of select="$against" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="any" mode="test">
    <xsl:param name="thing" />
    <xsl:param name="wrap" select="false()" />
    <xsl:if test="$wrap and condition[2]">(</xsl:if>
    <xsl:for-each select="condition">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:apply-templates select="." mode="test"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:if test="$wrap and condition[2]">)</xsl:if>
  </xsl:template>

  <!-- every test of a rule: all must hold -->
  <xsl:template match="collision" mode="tests">
    <xsl:param name="thing" />
    <xsl:for-each select="condition | any">
      <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
      <xsl:apply-templates select="." mode="test"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="wrap" select="last() &gt; 1" /></xsl:apply-templates>
    </xsl:for-each>
  </xsl:template>

  <!-- if ($test) { one; two; }, a line each when there are more; no if when
       $test is nothing. $word goes before the if (else). -->
  <xsl:template name="when">
    <xsl:param name="test" />
    <xsl:param name="commands" />
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:param name="word" select="''" />
    <xsl:choose>
      <xsl:when test="$test = ''">
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="count($commands) &lt; 2">
        <xsl:value-of select="concat($indent, $word, 'if (', $test, ') { ')" />
        <xsl:apply-templates select="$commands" mode="statement"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>
        <xsl:text> }&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat($indent, $word, 'if (', $test, ')&#10;', $indent, '{&#10;')" />
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:call-template>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A line each. What follows one that can be refused, in an action or a timer,
       is done only when it is not: if (hop(...)) { play(...); } -->
  <xsl:template name="lines">
    <xsl:param name="commands" />
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="refusable"><xsl:if test="$commands[2]/ancestor::*[self::action or self::timer]"><xsl:apply-templates select="$commands[1]" mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:if></xsl:variable>
    <xsl:choose>
      <xsl:when test="not($commands)" />
      <xsl:when test="$refusable != ''">
        <xsl:call-template name="when"><xsl:with-param name="test" select="string($refusable)" /><xsl:with-param name="commands" select="$commands[position() &gt; 1]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$indent" /><xsl:apply-templates select="$commands[1]" mode="statement"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>&#10;</xsl:text>
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands[position() &gt; 1]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="*" mode="refusable" />

  <!-- A state's: the first that holds, one inside others when they do too. -->
  <xsl:template match="state" mode="conditions">
    <xsl:param name="first" />
    <xsl:variable name="each" select="conditions//condition[not(ancestor::any)][not(condition)]" />
    <xsl:if test="$each">
      <xsl:if test="not($first)"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:if test="$each[2]">&#9;&#9;// the first of these that holds&#10;</xsl:if>
      <xsl:for-each select="$each">
        <xsl:variable name="test">
          <xsl:for-each select="ancestor-or-self::condition">
            <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
            <xsl:apply-templates select="." mode="test"><xsl:with-param name="wrap" select="last() &gt; 1" /></xsl:apply-templates>
          </xsl:for-each>
        </xsl:variable>
        <xsl:call-template name="when">
          <xsl:with-param name="test" select="string($test)" />
          <xsl:with-param name="commands" select="*[not(self::any or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining)]" />
          <xsl:with-param name="word"><xsl:if test="position() &gt; 1">else </xsl:if></xsl:with-param>
        </xsl:call-template>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
