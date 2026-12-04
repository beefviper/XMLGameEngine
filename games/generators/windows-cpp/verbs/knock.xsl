<?xml version="1.0" encoding="UTF-8"?>
<!-- knock.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 4, 2026 -->

<!-- <knock /> on a touch: the two meet as round things of a mass, knock(cueball, 1, ball, 1), written with the game when it is used (tables.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, in a rule of a thing, a list or named members on a
       table, on things, lists or what is fired of one mass -->
  <xsl:template match="collision[not(@edge)]/knock[not(@* or *)]" mode="covers">
    <xsl:variable name="owner" select="../../.." />
    <xsl:variable name="targets" select="($things | $member-lists | $fired)[generate-id() != generate-id($owner)][(@class | parent::group/@class) = current()/../@class or @name = current()/../@object] | $owner[@class = current()/../@class]" />
    <xsl:variable name="mass" select="string(($targets[1]/mass | $targets[1]/parent::group/mass)[1])" />
    <xsl:if test="not($owner/self::object or count($owner | $member-lists) = count($member-lists) or $owner/member[count(. | $table-owners) = count($table-owners)]) or not($targets)
        or $targets[string((mass | parent::group/mass)[1]) != $mass]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;knock&gt; other than on things, lists or what is fired of one mass'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="knock" mode="touch">
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:param name="other" />
    <xsl:variable name="target" select="(($things | $member-lists | $fired)[generate-id() != generate-id($self)][(@class | parent::group/@class) = current()/../@class or @name = current()/../@object] | $self[@class = current()/../@class])[1]" />
    <xsl:value-of select="concat('knock(', $who, ', ')" />
    <xsl:call-template name="mass"><xsl:with-param name="of" select="$self" /></xsl:call-template>
    <xsl:value-of select="concat(', ', $other, ', ')" />
    <xsl:call-template name="mass"><xsl:with-param name="of" select="$target" /></xsl:call-template>
    <xsl:if test="$knock-bounces">
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="normalize-space(.) != ''"><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:when>
        <xsl:otherwise>1</xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>
</xsl:stylesheet>
