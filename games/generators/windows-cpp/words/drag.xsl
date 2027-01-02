<?xml version="1.0" encoding="UTF-8"?>
<!-- drag.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <drag>: a thing slows down by itself. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/drag | group/drag" mode="knows" />
  <xsl:variable name="dragged" select="$kinds[drag]" />

  <!-- Each thing's own number: ball.drag = cloth; -->
  <xsl:template match="object | group | member" mode="weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:if test="holds"><xsl:apply-templates select="." mode="pile-rules"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:if>
    <xsl:if test="$boxed or $parted"><xsl:apply-templates select="." mode="its-hitbox"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:if>
    <xsl:for-each select="(. | parent::group[current()/self::member])/*[self::drag or self::grip or self::friction[not((.. | ../ancestor::group)/body)] or self::mass and $weighed-in or self::acceleration]">
      <xsl:value-of select="concat($indent, $thing, '.', name(), ' = ')" /><xsl:choose><xsl:when test="self::acceleration"><xsl:for-each select=".."><xsl:call-template name="pair"><xsl:with-param name="part" select="'acceleration'" /></xsl:call-template></xsl:for-each></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="value" /></xsl:otherwise></xsl:choose><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="(. | parent::group[current()/self::member])/surface[drag]"><xsl:value-of select="concat($indent, $thing, '.ground = Ground{ ')" /><xsl:apply-templates select="drag" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="grip" mode="value" /><xsl:text> };&#10;</xsl:text></xsl:for-each>
    <xsl:apply-templates select="." mode="force-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:call-template name="body-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="pivot-weight"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="light-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="stream-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="sight-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="limit-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="foot-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="mirror-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="pull-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="view-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="altitude-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
  </xsl:template>

  <xsl:template match="drag" mode="verb">
    <xsl:if test="not($felt)">
<xsl:variable name="its"><xsl:choose><xsl:when test="$surfaces">thing->under.drag</xsl:when><xsl:otherwise>thing->drag</xsl:otherwise></xsl:choose></xsl:variable>
// What drags loses half its speed every `drag` seconds.
inline void slowDown(const std::vector&lt;Thing*&gt;&amp; things, float seconds<xsl:value-of select="$gained-span" />)
{
	for (Thing* thing : things)
	{
		if (<xsl:if test="$bodies">!thing->body &amp;&amp; </xsl:if><xsl:value-of select="$its" /> > 0) { thing->velocity *= std::pow(0.5f, <xsl:value-of select="$gained-of" /> / <xsl:value-of select="$its" />); }
	}
}
</xsl:if>
</xsl:template>
</xsl:stylesheet>
