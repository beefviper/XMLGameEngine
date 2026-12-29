<?xml version="1.0" encoding="UTF-8"?>
<!-- places.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- Which things a condition is about, by where they are. One that asks a single
     thing of a place says it as one test of a number: how far the nearest is
     (distance="hero") or how many it is on (touching="reeds"), then the test; none
     within so far is none at all, or the nearest further than that.

     One of a thing's action or timer that does something to each it finds is a
     <found>: the places, and what is done, to other. What goes for the nearest of a
     class goes for that of the one name in it.

     Mode "places", before anything else. What asks more is left as it is written. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="@* | node()" mode="places">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="places" /></xsl:copy>
  </xsl:template>

  <!-- its one place, measured from a thing by name, or on things of a class -->
  <xsl:template match="condition[count(distance | touching | sees | seen | here | around | beside | nearest) = 1][distance[@object] or touching[@class]][not(.//*[@who = 'other'])]" mode="places">
    <xsl:variable name="place" select="distance | touching" />
    <xsl:variable name="rest" select="node()[count(. | $place) != count($place)]" />
    <xsl:choose>
      <xsl:when test="distance/atmost and normalize-space(remaining) = '0'">
        <condition>
          <any>
            <condition><xsl:copy-of select="@* | remaining" /></condition>
            <condition total="lowest" distance="{distance/@object}"><xsl:copy-of select="@*" /><above><xsl:copy-of select="distance/atmost/node()" /></above></condition>
          </any>
          <xsl:apply-templates select="node()[not(self::distance or self::remaining)]" mode="places" />
        </condition>
      </xsl:when>
      <xsl:otherwise>
        <xsl:copy>
          <xsl:copy-of select="@*" />
          <xsl:attribute name="{name($place)}"><xsl:value-of select="distance/@object | touching/@class" /></xsl:attribute>
          <xsl:copy-of select="$place/*" />
          <xsl:if test="touching[not(*)]"><atleast>1</atleast></xsl:if>
          <xsl:apply-templates select="$rest" mode="places" />
        </xsl:copy>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="condition[distance or touching or sees or seen][@class or @object][ancestor::action or ancestor::timer[not(../parent::state)]][not(ancestor::collision)][.//*[@who = 'other']]" mode="places" priority="2">
    <found><xsl:apply-templates select="@* | node()" mode="places" /></found>
  </xsl:template>

  <!-- those in a place told to do something: found, and each told -->
  <xsl:template match="trigger[@class][distance or sees or seen][not(here or around or beside or touching or nearest)][ancestor::action or ancestor::timer[not(../parent::state)]]" mode="places">
    <found class="{@class}"><xsl:copy-of select="distance | sees | seen" /><trigger who="other" action="{@action}" /></found>
  </xsl:template>

  <!-- How fast air, water or ground flows is two numbers of the thing it is of:
       <variable name="flow-x">, and belt.flow.x is belt.flow-x. -->
  <xsl:template match="object[*/flow] | group[*/flow] | member[*/flow]" mode="places">
    <xsl:variable name="flow" select="surface/flow | air/flow | water/flow" />
    <xsl:copy>
      <xsl:apply-templates select="@* | node()[not(self::variables)]" mode="places" />
      <variables>
        <xsl:apply-templates select="variables/node()" mode="places" />
        <xsl:for-each select="$flow/x"><variable name="flow-x"><xsl:copy-of select="node()" /></variable></xsl:for-each>
        <xsl:for-each select="$flow/y"><variable name="flow-y"><xsl:copy-of select="node()" /></variable></xsl:for-each>
        <xsl:if test="not($flow/x) and $flows-set[. = 'flow.x' or contains(., '.flow.x')]"><variable name="flow-x">0</variable></xsl:if>
        <xsl:if test="not($flow/y) and $flows-set[. = 'flow.y' or contains(., '.flow.y')]"><variable name="flow-y">0</variable></xsl:if>
      </variables>
    </xsl:copy>
  </xsl:template>
  <xsl:variable name="flows-set" select="//@variable[contains(., 'flow.')]" />
  <xsl:template match="@variable[contains(., 'flow.x') or contains(., 'flow.y')]" mode="places">
    <xsl:attribute name="variable"><xsl:value-of select="concat(substring-before(., 'flow.'), 'flow-', substring-after(., 'flow.'))" /></xsl:attribute>
  </xsl:template>
  <xsl:template match="text()[contains(., 'flow.x') or contains(., 'flow.y')][not(parent::content)]" mode="places"><xsl:value-of select="concat(substring-before(., 'flow.'), 'flow-', substring-after(., 'flow.'))" /></xsl:template>

  <xsl:key name="named-of-class" match="objects//*[self::object or self::group or self::member][@name]" use="@class" />
  <xsl:template match="chase/@class | aim/@class | hunt/@class" mode="places">
    <xsl:variable name="named" select="key('named-of-class', .)" />
    <xsl:choose>
      <xsl:when test="$named and not($named/@name != $named[1]/@name)"><xsl:attribute name="object"><xsl:value-of select="$named[1]/@name" /></xsl:attribute></xsl:when>
      <xsl:otherwise><xsl:copy /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
