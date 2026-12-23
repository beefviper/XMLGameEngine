<?xml version="1.0" encoding="UTF-8"?>
<!-- conditions.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <condition> as a test in JavaScript (mode "test"), and what it runs. In a
     rule, one that names no object is about the thing the rule is of. Those of a
     state are looked at each frame, and the first that holds runs and no other;
     so each ends with a return. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/conditions" mode="knows" />
  <xsl:template match="conditions/condition | condition/condition | rules/condition | computer/condition | any/condition | any/any
      | collision/condition | collision/any | condition/any" mode="knows" />
  <xsl:template match="condition/@object | condition/@class | condition/@variable" mode="knows" />
  <xsl:template match="condition/atleast | condition/atmost | condition/above | condition/below | condition/equal | condition/unequal" mode="knows" />
  <xsl:template match="condition/remaining" mode="knows" />
  <xsl:template match="condition[@variable or @sprite or not(@object or @class)]/remaining" mode="knows" priority="2">of some that a test picks</xsl:template>
  <!-- with no number to test, showing the look is the test -->
  <xsl:template match="condition/@sprite" mode="knows" />
  <xsl:template match="object/@class | group/@class" mode="knows" />
  <!-- the name of a condition is for a state made from another -->
  <xsl:template match="condition/@name" mode="knows" />

  <!-- What of a condition is tested, the rest being what it runs. -->
  <xsl:template match="atleast | atmost | above | below | equal | unequal" mode="sign">
    <xsl:choose>
      <xsl:when test="self::atleast">&gt;=</xsl:when>
      <xsl:when test="self::atmost">&lt;=</xsl:when>
      <xsl:when test="self::above">&gt;</xsl:when>
      <xsl:when test="self::below">&lt;</xsl:when>
      <xsl:when test="self::equal">===</xsl:when>
      <xsl:otherwise>!==</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="any" mode="test">
    <xsl:param name="it" />
    <xsl:param name="among" select="false()" />
    <xsl:if test="$among and count(*) &gt; 1">(</xsl:if>
    <xsl:for-each select="*">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:apply-templates select="." mode="test"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:if test="$among and count(*) &gt; 1">)</xsl:if>
  </xsl:template>

  <xsl:template match="condition" mode="test">
    <xsl:param name="it" />
    <xsl:param name="among" select="false()" />
    <xsl:variable name="matched" select="$kinds[not(current()/@class) or ancestor-or-self::*[@class][1]/@class = current()/@class][not(current()/@object) or ancestor-or-self::*[self::object or self::group]/@name = current()/@object]
        | $objects[self::member][@name = current()/@object]" />
    <xsl:variable name="number" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:choose>
      <!-- how many are still in play -->
      <xsl:when test="remaining">
        <xsl:variable name="list"><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template></xsl:variable>
        <xsl:variable name="one"><xsl:choose><xsl:when test="count($matched) = 1"><xsl:apply-templates select="$matched" mode="one" /></xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:variable name="there"><xsl:value-of select="$one" /><xsl:choose><xsl:when test="$hides"><xsl:value-of select="concat(' =&gt; ', $one, '.visible')" /></xsl:when><xsl:otherwise> => true</xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:choose>
          <xsl:when test="number(remaining) = 0 and $hides and count($matched) = 1 and not($matched/self::group)"><xsl:text>!</xsl:text><xsl:apply-templates select="$matched" mode="called" />.visible</xsl:when>
          <xsl:when test="number(remaining) = 0"><xsl:value-of select="concat('!', $list, '.some(', $there, ')')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($list, '.filter(', $there, ').length &lt;= ')" /><xsl:apply-templates select="remaining" mode="value" /></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="any and not(@object or @class or @variable)"><xsl:apply-templates select="any" mode="test"><xsl:with-param name="it" select="$it" /><xsl:with-param name="among" select="$among" /></xsl:apply-templates></xsl:when>
      <xsl:when test="not(@object or @class)">
        <xsl:apply-templates select="." mode="test-of"><xsl:with-param name="it" select="$it" /><xsl:with-param name="number" select="$number" /></xsl:apply-templates>
      </xsl:when>
      <xsl:when test="count($matched) = 1 and not($matched/self::group)">
        <xsl:variable name="name"><xsl:apply-templates select="$matched" mode="called" /></xsl:variable>
        <xsl:apply-templates select="." mode="test-of"><xsl:with-param name="it" select="$name" /><xsl:with-param name="number" select="$number" /></xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="one">
          <xsl:choose>
            <xsl:when test="count($matched) = 1"><xsl:apply-templates select="$matched" mode="one" /></xsl:when>
            <xsl:otherwise>thing</xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template>
        <xsl:value-of select="concat('.some(', $one, ' => ')" />
        <xsl:apply-templates select="." mode="test-of"><xsl:with-param name="it" select="$one" /><xsl:with-param name="number" select="$number" /></xsl:apply-templates>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- paddles, or [ball, ...paddles] -->
  <xsl:template name="list-of">
    <xsl:param name="matched" />
    <xsl:variable name="names"><xsl:call-template name="listed"><xsl:with-param name="things" select="$matched" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="starts-with($names, '...') and not(contains($names, ','))"><xsl:value-of select="substring($names, 4)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('[', $names, ']')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="condition" mode="test-of">
    <xsl:param name="it" />
    <xsl:param name="number" />
    <xsl:if test="@sprite"><xsl:value-of select="concat($it, &quot;.look === '&quot;, @sprite, &quot;'&quot;)" /></xsl:if>
    <xsl:if test="@sprite and $number"> &amp;&amp; </xsl:if>
    <xsl:if test="$number">
      <xsl:value-of select="concat($it, '.')" />
      <xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template>
      <xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="sign" /><xsl:text> </xsl:text>
      <xsl:apply-templates select="$number" mode="value" />
    </xsl:if>
  </xsl:template>

  <!-- if (it holds) { its commands } -->
  <xsl:template match="condition" mode="if">
    <xsl:param name="indent" select="'  '" />
    <xsl:param name="last" select="''" />
    <xsl:variable name="runs" select="*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining or self::any)]" />
    <xsl:value-of select="concat($indent, 'if (')" /><xsl:apply-templates select="." mode="test" /><xsl:text>) </xsl:text>
    <xsl:choose>
      <xsl:when test="count($runs) = 1 and $last = '' and not($runs/self::condition)"><xsl:apply-templates select="$runs" mode="do" /></xsl:when>
      <xsl:otherwise>
        <xsl:text>{&#10;</xsl:text>
        <xsl:for-each select="$runs">
          <xsl:choose>
            <xsl:when test="self::condition"><xsl:apply-templates select="." mode="if"><xsl:with-param name="indent" select="concat($indent, '  ')" /><xsl:with-param name="last" select="$last" /></xsl:apply-templates></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat($indent, '  ')" /><xsl:apply-templates select="." mode="do" /><xsl:text>&#10;</xsl:text></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:if test="$last != '' and not($runs/self::condition)"><xsl:value-of select="concat($indent, '  ', $last, '&#10;')" /></xsl:if>
        <xsl:value-of select="concat($indent, '}')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="conditions">
    <xsl:for-each select="/game/states/state[conditions/condition]">
      <xsl:text>&#10;// The first of these that holds runs, and no other in that frame.&#10;function </xsl:text>
      <xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'conditions'" /></xsl:apply-templates>
      <xsl:text>() {&#10;</xsl:text>
      <xsl:for-each select="conditions/condition">
        <xsl:apply-templates select="." mode="if"><xsl:with-param name="last" select="substring('return;', 1, 7 * (position() != last()))" /></xsl:apply-templates>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
