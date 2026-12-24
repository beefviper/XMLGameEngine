<?xml version="1.0" encoding="UTF-8"?>
<!-- values.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A value of the game as an expression, in the order the file nests it,
     bracketed only where a + b * c would otherwise be read another way. Every
     target includes this file; C++ and JavaScript both read what it writes.

     Mode "value", on the element that holds the value (<x>, <variable>,
     <deflect>), writes it. What differs between languages is the target's own,
     one template each:

       match="*" mode="number"      a number, on the element holding it
       match="*" mode="name"        a name (margin, ball.speed), likewise
       match="sine" mode="function" a function of one value, given as $of,
                                    already written; one template per function,
                                    beside its mode "knows"
       match="random" mode="between"   given $low and $high, written
       name="window-width", name="window-height"

     An operation that is the target's own whole (<centered>) is a template in
     mode "operation". $self is the object the value belongs to, handed
     on to every template above. $wrap is how tightly what is around the value
     binds: 0 nothing, 1 a sum, 2 after a minus, 3 a product, 4 after a slash;
     an operation that binds less puts itself in brackets. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="*" mode="value">
    <xsl:param name="self" select="/.." />
    <xsl:param name="wrap" select="0" />
    <xsl:choose>
      <xsl:when test="*">
        <xsl:apply-templates select="*[1]" mode="operation">
          <xsl:with-param name="self" select="$self" />
          <xsl:with-param name="wrap" select="$wrap" />
        </xsl:apply-templates>
      </xsl:when>
      <xsl:when test="string(number(.)) != 'NaN'">
        <xsl:apply-templates select="." mode="number"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="." mode="name"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- a + b, a - b - c, a * b, a / b -->
  <xsl:template match="add | subtract | multiply | divide" mode="knows" />
  <xsl:template match="add/value | subtract/value | multiply/value | divide/value[1]" mode="knows" />
  <!-- The engine makes 0 of a division by 0, which no language does: until a
       target writes that, what divides is a number that is not 0. -->
  <xsl:template match="divide/value[preceding-sibling::value]" mode="knows">
    <xsl:variable name="named" select="/game/variables/variable[not(*)][@name = normalize-space(current())]" />
    <xsl:if test="not(largest/value[number(.) &gt; 0]) and (* or not(number(.) &lt; 0 or number(.) &gt; 0 or number($named) &lt; 0 or number($named) &gt; 0))">divided by what may be 0</xsl:if>
  </xsl:template>
  <xsl:template match="add" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:param name="wrap" select="0" />
    <xsl:call-template name="chain">
      <xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="$wrap" />
      <xsl:with-param name="sign" select="' + '" /><xsl:with-param name="binds" select="1" />
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="subtract" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:param name="wrap" select="0" />
    <xsl:call-template name="chain">
      <xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="$wrap" />
      <xsl:with-param name="sign" select="' - '" /><xsl:with-param name="binds" select="1" /><xsl:with-param name="rest" select="2" />
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="multiply" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:param name="wrap" select="0" />
    <xsl:call-template name="chain">
      <xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="$wrap" />
      <xsl:with-param name="sign" select="' * '" /><xsl:with-param name="binds" select="3" />
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="divide" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:param name="wrap" select="0" />
    <xsl:call-template name="chain">
      <xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="$wrap" />
      <xsl:with-param name="sign" select="' / '" /><xsl:with-param name="binds" select="3" /><xsl:with-param name="rest" select="4" />
    </xsl:call-template>
  </xsl:template>

  <!-- The values of an operation with its sign between them. $rest is how
       tightly those after the first are held: a - (b - c) keeps its brackets. -->
  <xsl:template name="chain">
    <xsl:param name="self" />
    <xsl:param name="wrap" />
    <xsl:param name="sign" />
    <xsl:param name="binds" />
    <xsl:param name="rest" select="$binds" />
    <xsl:if test="$wrap &gt; $binds">(</xsl:if>
    <xsl:for-each select="value">
      <xsl:if test="position() &gt; 1"><xsl:value-of select="$sign" /></xsl:if>
      <xsl:apply-templates select="." mode="value">
        <xsl:with-param name="self" select="$self" />
        <xsl:with-param name="wrap" select="$binds + ($rest - $binds) * (position() &gt; 1)" />
      </xsl:apply-templates>
    </xsl:for-each>
    <xsl:if test="$wrap &gt; $binds">)</xsl:if>
  </xsl:template>

  <!-- A function of one value: the target knows the ones it writes. -->
  <xsl:template match="absolute/value | negate/value | sign/value | floor/value | ceiling/value | round/value
      | sine/value | cosine/value | tangent/value | squareroot/value" mode="knows" />
  <xsl:template match="absolute | sign | floor | ceiling | round | sine | cosine | tangent | squareroot" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:variable name="of"><xsl:apply-templates select="value" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:variable>
    <xsl:apply-templates select="." mode="function"><xsl:with-param name="of" select="string($of)" /></xsl:apply-templates>
  </xsl:template>

  <!-- -harpoonspeed, -(a + b) -->
  <xsl:template match="negate" mode="knows" />
  <xsl:template match="negate" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:param name="wrap" select="0" />
    <xsl:variable name="of"><xsl:apply-templates select="value" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="4" /></xsl:apply-templates></xsl:variable>
    <xsl:choose>
      <xsl:when test="starts-with($of, '-')"><xsl:value-of select="concat(substring('(', 1, $wrap &gt; 3), '-(', $of, ')', substring(')', 1, $wrap &gt; 3))" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(substring('(', 1, $wrap &gt; 3), '-', $of, substring(')', 1, $wrap &gt; 3))" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- <random>: a number drawn each time it is worked out. -->
  <xsl:template match="random | random/min | random/max" mode="knows" />
  <xsl:template match="random" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:variable name="low"><xsl:apply-templates select="min" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="high"><xsl:apply-templates select="max" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:variable>
    <xsl:apply-templates select="." mode="between">
      <xsl:with-param name="low" select="string($low)" />
      <xsl:with-param name="high" select="string($high)" />
    </xsl:apply-templates>
  </xsl:template>

  <!-- <window>: how big it is, its far edges (the same numbers), its middle. -->
  <xsl:template match="window[not(parent::game)] | window/width | window/height | window/right | window/bottom
      | window/x | window/y | window/x/center | window/y/center" mode="knows" />
  <xsl:template match="window" mode="operation">
    <xsl:param name="wrap" select="0" />
    <xsl:variable name="middle" select="x | y" />
    <xsl:if test="$middle and $wrap &gt; 3">(</xsl:if>
    <xsl:choose>
      <xsl:when test="width | right | x"><xsl:call-template name="window-width" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="window-height" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$middle"> / 2</xsl:if>
    <xsl:if test="$middle and $wrap &gt; 3">)</xsl:if>
  </xsl:template>

  <!-- Known to the target but written by nothing: a fault in the target. -->
  <xsl:template match="*" mode="operation" priority="-10">
    <xsl:message terminate="yes">no template writes &lt;<xsl:value-of select="name()" />&gt; as a value</xsl:message>
  </xsl:template>
</xsl:stylesheet>
