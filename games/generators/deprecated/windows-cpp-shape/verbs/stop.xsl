<?xml version="1.0" encoding="UTF-8"?>
<!-- stop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 5, 2026 -->

<!-- <stop /> in a thing's rule: still, and nothing pulling it until it
     starts again: pod.velocity = {}; pod.pull = {}; one not pulled back
     out of what it met first: hero.position -= hero.velocity * elapsed; -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, in a rule of a thing on a meeting -->
  <xsl:template match="object/collisions/collision[not(@edge)]/stop[not(@* or node())]" mode="covers">
    <xsl:if test="count(ancestor::object[1] | $things) != count($things)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;stop /&gt; other than of a thing'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="stop" mode="do">
    <xsl:param name="self" />
    <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:variable>
    <!-- one that walks into something steps back out of it; one that falls stays where it lands -->
    <xsl:if test="not($self/acceleration)"><xsl:value-of select="concat($thing, '.position -= ', $thing, '.velocity * elapsed; ')" /></xsl:if>
    <xsl:value-of select="concat($thing, '.velocity = {};')" />
    <xsl:if test="$self/acceleration"><xsl:value-of select="concat(' ', $thing, '.pull = {};')" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
