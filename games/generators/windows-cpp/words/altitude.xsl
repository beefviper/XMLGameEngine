<?xml version="1.0" encoding="UTF-8"?>
<!-- altitude.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <altitude>: how high over its position a thing is. It is touched where it is on
     the ground, and drawn that much higher. <shadow object="ball" />: a thing kept on
     the ground under another. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="flying" select="($kinds | $outer-groups | $kinds/member)/altitude" />
  <!-- where draw() draws a thing -->
  <xsl:variable name="drawn-at"><xsl:if test="not($flying or $arcs)">thing.</xsl:if>position</xsl:variable>
  <xsl:variable name="shadows" select="$objects[shadow]" />

  <xsl:template match="object/altitude | group/altitude | member/altitude | altitude/start | altitude/rise | altitude/fall | altitude/bounce" mode="knows" />
  <xsl:template match="altitude" mode="knows" priority="1"><xsl:if test="ancestor::map">of what is in a map</xsl:if></xsl:template>
  <xsl:template match="object/shadow | shadow/@object" mode="knows" />
  <xsl:template match="shadow" mode="knows" priority="1"><xsl:if test="ancestor::map or not($objects[not(ancestor::map)]/@name = @object)">of what is not there, or in a map</xsl:if></xsl:template>

  <xsl:template name="altitude-fields">
    <xsl:if test="$flying or $arcs">&#9;float altitude = 0; // how high it is, and so how much higher it is drawn&#10;</xsl:if>
    <xsl:if test="$flying">
      <xsl:text>&#9;float rise = 0; // how fast it goes up&#10;&#9;float fall = 0; // how much slower each second&#10;</xsl:text>
      <xsl:if test="$flying/bounce">&#9;float springs = 0; // the share of its speed it goes up again with&#10;</xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- how it starts, and what of it never changes -->
  <xsl:template name="altitude-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:for-each select="(altitude | ancestor::group/altitude)[last()]">
      <xsl:value-of select="concat($indent, $thing, '.altitude = ')" /><xsl:choose><xsl:when test="start"><xsl:apply-templates select="start" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose><xsl:text>;&#10;</xsl:text>
      <xsl:value-of select="concat($indent, $thing, '.rise = ')" /><xsl:choose><xsl:when test="rise"><xsl:apply-templates select="rise" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="altitude-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(altitude | ancestor::group/altitude)[last()]">
      <xsl:for-each select="fall"><xsl:value-of select="concat($indent, $thing, '.fall = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="bounce"><xsl:value-of select="concat($indent, $thing, '.springs = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="shadow-lines">
    <xsl:for-each select="$shadows">
      <xsl:text>&#9;&#9;keepUnder(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="$objects[@name = current()/shadow/@object]" mode="field" /><xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="altitude" mode="verb">
// What is in the air goes up or comes down. At the ground it stops<xsl:if test="$flying/bounce">, or springs up
// again, until it would for less than a frame</xsl:if>.
inline void flyOn(const std::vector&lt;Thing*&gt;&amp; things, float seconds)
{
	for (Thing* thing : things)
	{
		const float slower = thing->fall * seconds;
		thing->altitude += (thing->rise<xsl:choose>
  <xsl:when test="$gains-when = 'each'"> - slower * thing->early</xsl:when>
  <xsl:when test="$gains-when = 'before'"> - slower</xsl:when>
  <xsl:when test="$gains-when = 'after'" />
  <xsl:otherwise> - slower / 2</xsl:otherwise></xsl:choose>) * seconds;
		thing->rise -= slower;
		if (thing->altitude > 0) { continue; }
		thing->altitude = 0;
<xsl:choose><xsl:when test="$flying/bounce">		if (thing->rise &lt; 0)
		{
			const float up = -thing->rise * thing->springs;
			thing->rise = up > thing->fall * std::max(1.0f / 60, seconds) ? up : 0.0f;
		}
</xsl:when><xsl:otherwise>		thing->rise = std::max(thing->rise, 0.0f);
</xsl:otherwise></xsl:choose>	}
}
</xsl:template>
  <xsl:template match="shadow" mode="verb">
// On the ground under the middle of the other<xsl:if test="$dying">, while that is in the game</xsl:if>.
inline void keepUnder(Thing&amp; shadow, const Thing&amp; other)
{
	shadow.position = other.position + (other.size - shadow.size) / 2.0f;
<xsl:if test="$dying">	shadow.visible = other.visible;
</xsl:if>}
</xsl:template>
</xsl:stylesheet>
