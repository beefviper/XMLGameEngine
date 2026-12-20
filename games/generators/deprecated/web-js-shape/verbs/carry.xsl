<?xml version="1.0" encoding="UTF-8"?>
<!-- carry.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- <carry /> in a thing's rule on meeting a class: what it meets taken
     up, held where it is, what it carried before put down; nothing (and
     nothing after it in the rule) when it carries that one already or
     has just put it down and still touches it (windows-cpp-shape's rooms.xsl,
     ways.xsl): if (hero.carried !== item && hero.dropped !== item) { ... } -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, first in a rule of a thing on meeting a class, after its test -->
  <xsl:template match="object/collisions/collision[@class][not(@edge or @object)]/carry[not(@* or node())][not(preceding-sibling::*[not(self::condition)])]" mode="covers">
    <xsl:if test="count(ancestor::object[1] | $things) != count($things)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;carry /&gt; other than of a thing'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="carry" mode="gate">
    <xsl:param name="who" />
    <xsl:param name="other" />
    <xsl:value-of select="concat('if (', $who, '.carried !== ', $other, ' &amp;&amp; ', $who, '.dropped !== ', $other, ')')" />
  </xsl:template>

  <xsl:template match="carry" mode="touch">
    <xsl:param name="who" />
    <xsl:param name="other" />
    <xsl:value-of select="concat('if (', $who, '.carried) { ', $who, '.dropped = ', $who, '.carried; }&#10;')" />
    <xsl:value-of select="concat($who, '.carried = ', $other, ';&#10;')" />
    <xsl:value-of select="concat($who, '.held = { x: ', $other, '.position.x - ', $who, '.position.x, y: ', $other, '.position.y - ', $who, '.position.y };')" />
  </xsl:template>
</xsl:stylesheet>
