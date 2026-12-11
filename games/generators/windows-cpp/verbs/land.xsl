<?xml version="1.0" encoding="UTF-8"?>
<!-- land.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- <land /> in a thing's rule on meeting: coming down onto the top of
     what it meets, not climbing, it stands there, its fall stopped and a
     jump over: if (!ivy.climbing && landOn(ivy, path, elapsed)) { ... } -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, first in a rule of a pulled thing on meeting a class or a thing -->
  <xsl:template match="object/collisions/collision[not(@edge)]/land[not(@* or node())]" mode="covers">
    <xsl:if test="count(ancestor::object[1] | $things) != count($things) or not(ancestor::object[1]/acceleration) or ../*[not(self::land or self::set or self::inc or self::dec or self::play)] or preceding-sibling::*">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;land /&gt; other than alone, of a thing that falls'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="land" mode="touch">
    <xsl:param name="who" />
    <xsl:param name="other" />
    <xsl:param name="self" />
    <xsl:value-of select="concat('if (!', $who, '.climbing &amp;&amp; landOn(', $who, ', ', $other, ', elapsed)) { ', $who, '.grounded = true;')" />
    <xsl:if test="$self/actions/action/jump"><xsl:value-of select="concat(' ', $who, '.jumping = false;')" /></xsl:if>
    <xsl:text> }</xsl:text>
  </xsl:template>
</xsl:stylesheet>
