<?xml version="1.0" encoding="UTF-8"?>
<!-- answers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- What a game's own tests ask of the page generate.xsl writes: tests/answers.js,
     which says which part of the page each thing of the game's file is (xgecli
     generate with answers). It is no part of the page, which stands without it;
     xge/tests/written/player.js does the talking.

       { state: 'playing', name: 'net', list: 'net', columns: 1, rows: 18 }, -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:import href="generate.xsl" />

  <xsl:template match="/">
    <xsl:for-each select="game">
      <exsl:document href="tests/answers.js" method="text" encoding="UTF-8"><xsl:call-template name="answers-file" /></exsl:document>
    </xsl:for-each>
    <generated><file path="tests/answers.js" /></generated>
  </xsl:template>

  <xsl:template name="answers-file">
    <xsl:text>// What </xsl:text><xsl:value-of select="$source" /><xsl:text> calls the parts of the page, for its tests to ask about them.
module.exports = {
  things: [
</xsl:text>
    <xsl:for-each select="$kinds">
      <xsl:choose>
        <xsl:when test="self::group[member]"><xsl:apply-templates select="member" mode="answers" /></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="answers" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>  ],
  maps: {</xsl:text>
    <xsl:for-each select="$written/map | //scene/objects/map">
      <xsl:value-of select="concat(' &quot;', @name, '&quot;: &quot;')" /><xsl:apply-templates select="." mode="called" /><xsl:text>",</xsl:text>
    </xsl:for-each>
    <xsl:text> },
</xsl:text>
    <xsl:for-each select="$states/scenes">
      <xsl:value-of select="concat(&quot;  scenes: { state: '&quot;, ../@name, &quot;', one: '&quot;, $scene-one, &quot;', all: '&quot;, @many, &quot;', enter: '&quot;)" /><xsl:call-template name="scene-does"><xsl:with-param name="does" select="'enter'" /></xsl:call-template><xsl:text>' },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>};
</xsl:text>
  </xsl:template>

  <xsl:template match="object | group | member" mode="answers">
    <xsl:variable name="prefix"><xsl:choose>
      <xsl:when test="starts-with(@name, concat(ancestor::state/@name, '-'))"><xsl:value-of select="concat(ancestor::state/@name, '-')" /></xsl:when>
      <xsl:when test="starts-with(@name, concat(ancestor-or-self::*[@only][1]/@only, '-'))"><xsl:value-of select="concat(ancestor-or-self::*[@only][1]/@only, '-')" /></xsl:when>
    </xsl:choose></xsl:variable>
    <xsl:text>    {</xsl:text>
    <xsl:for-each select="ancestor::state"><xsl:value-of select="concat(&quot; state: '&quot;, @name, &quot;',&quot;)" /></xsl:for-each>
    <xsl:for-each select="ancestor-or-self::*[@only][1]"><xsl:value-of select="concat(&quot; scene: '&quot;, @only, &quot;',&quot;)" /></xsl:for-each>
    <xsl:text> name: '</xsl:text>
    <xsl:choose>
      <xsl:when test="@name"><xsl:value-of select="substring(@name, string-length($prefix) + 1)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(../@name, '.', count(preceding-sibling::member) + 1)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(&quot;', &quot;, substring('listis', 1 + 4 * not(self::group), 4), &quot;: '&quot;)" />
    <xsl:apply-templates select="." mode="called" /><xsl:text>'</xsl:text>
    <xsl:for-each select="columns | rows"><xsl:value-of select="concat(', ', name(), ': ', number(.))" /></xsl:for-each>
    <xsl:for-each select="(. | parent::group)[menu]"><xsl:text>, menu: '</xsl:text><xsl:apply-templates select="." mode="menu-called" /><xsl:text>'</xsl:text></xsl:for-each>
    <xsl:if test="places/place/@name"><xsl:text>, names: [</xsl:text>
      <xsl:for-each select="places/place"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>'</xsl:text>
        <xsl:choose>
          <xsl:when test="starts-with(@name, $prefix)"><xsl:value-of select="substring(@name, string-length($prefix) + 1)" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="@name" /></xsl:otherwise>
        </xsl:choose><xsl:text>'</xsl:text>
      </xsl:for-each><xsl:text>]</xsl:text>
    </xsl:if>
    <xsl:if test="self::group and not(shape) and (@copies or ancestor::map)">
      <xsl:text>, make: '</xsl:text><xsl:apply-templates select="." mode="maker-name" /><xsl:text>'</xsl:text>
      <xsl:if test="@told or @any or @number"><xsl:text>, kinds: true</xsl:text></xsl:if>
    </xsl:if>
    <xsl:if test="@turns &gt; 1"><xsl:value-of select="concat(', turns: ', @turns, &quot;, made: '&quot;)" /><xsl:apply-templates select="." mode="turn-name" /><xsl:text>'</xsl:text></xsl:if>
    <xsl:if test="shape"><xsl:text>, shapes: [</xsl:text>
      <xsl:for-each select="shape"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat(&quot;'&quot;, @name, &quot;'&quot;)" /></xsl:for-each><xsl:text>]</xsl:text></xsl:if>
    <xsl:for-each select="(holds/score | holds)/with[@object]"><xsl:text>, shares: '</xsl:text><xsl:value-of select="@object" /><xsl:text>'</xsl:text></xsl:for-each>
    <xsl:for-each select="ancestor::map/@name | @map"><xsl:text>, map: '</xsl:text><xsl:value-of select="." />'</xsl:for-each>
    <xsl:for-each select="(. | self::member/parent::group)[sprite[@name]][last()]"><xsl:text>, looks: [</xsl:text>
      <xsl:for-each select="sprite[@name]"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat(&quot;'&quot;, @name, &quot;'&quot;)" /></xsl:for-each><xsl:text>]</xsl:text></xsl:for-each>
    <xsl:if test="ancestor-or-self::*/actions/action"><xsl:text>, actions: { </xsl:text>
      <xsl:for-each select="ancestor-or-self::*[actions/action]">
        <xsl:for-each select="actions/action"><xsl:value-of select="concat(&quot;'&quot;, @name, &quot;': '&quot;)" /><xsl:apply-templates select="../.." mode="function-name"><xsl:with-param name="does" select="@name" /></xsl:apply-templates><xsl:text>', </xsl:text></xsl:for-each>
      </xsl:for-each>}</xsl:if>
    <xsl:text> },&#10;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
