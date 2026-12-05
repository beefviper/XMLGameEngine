<?xml version="1.0" encoding="UTF-8"?>
<!-- die.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 24, 2026 -->

<!-- <die /> in a grid's rule: the cell that met goes from its list (grids.xsl): wall.splice(wall.indexOf(brick), 1);
     in a thing's action, rule or timer: out of play (not drawn, moved or met, and its
     actions do nothing) until it is revealed: duckling.inPlay = false; -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, last in a grid's rule on meeting a thing -->
  <xsl:template match="group/collisions/collision[not(@edge)]/die[not(@* or node())][not(following-sibling::*)]" mode="covers" />
  <xsl:template match="object/actions/action/die[not(@* or node())]" mode="covers" />
  <!-- and bare, last in a thing's timer: out of play, its timer with it -->
  <xsl:template match="object/timers/timer/die[not(@* or node())][not(following-sibling::*)]" mode="covers" />
  <!-- and bare, last in a thing's rule -->
  <xsl:template match="object/collisions/collision/die[not(@* or node())][not(following-sibling::*)]" mode="covers">
    <xsl:if test="count(ancestor::object[1] | $things) != count($things)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;die&gt; in a rule of other than a thing'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="action/die | object/collisions/collision/die | object/timers/timer/die" mode="do">
    <xsl:param name="self" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template>
    <xsl:text>.inPlay = false;</xsl:text>
  </xsl:template>
  <!-- in a squad's rule by look, on meeting what is fired: the one met
       taken off its list -->
  <xsl:template match="group/collisions/collision/collision[@sprite]/die" mode="touch">
    <xsl:param name="who" />
    <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="ancestor::group[1]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="$list" />
    <xsl:value-of select="concat('.splice(', $list, '.indexOf(', translate($who, '*', ''), '), 1);')" />
  </xsl:template>
</xsl:stylesheet>
