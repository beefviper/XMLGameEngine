<?xml version="1.0" encoding="UTF-8"?>
<!-- mirror.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- <mirror>left</mirror>: its pictures are of it going right, and are drawn the other
     way round while it goes left: where its last leap went (hop.xsl), or where its keys
     would have it go, else where it goes. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="mirrors" select="$kinds/mirror" />
  <xsl:variable name="mirrors-going" select="$mirrors[../velocity or ../maze or ..//move]" />
  <xsl:template match="object/mirror | group/mirror" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of what is in a map</xsl:when>
      <xsl:when test="..//hop and (..//hop[not(seconds)] or ../maze or ../velocity or ..//move) or ancestor-or-self::*/heading or ../heading">of what goes by more than leaps, or beside what turns</xsl:when>
      <xsl:when test="not(..//hop or ../velocity or ../maze or ..//move)">of what goes nowhere</xsl:when>
      <xsl:when test="not(..//hop) and ../collisions/hitbox[left or right or rectangle or circle]">of what is touched more to one side</xsl:when>
      <xsl:when test="not(../collisions/hitbox) and ../collisions/type">of what is touched where it is drawn</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="mirror-fields">
    <xsl:if test="$mirrors">&#9;std::optional&lt;Side&gt; mirror; // its picture is the other way round while it goes this way&#10;&#9;Side toward = Side::Right; // it <xsl:choose><xsl:when test="$mirrors-going">goes, or went</xsl:when><xsl:otherwise>leapt</xsl:otherwise></xsl:choose> last&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="mirror-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | parent::group[current()/self::member])/mirror"><xsl:value-of select="concat($indent, $thing, '.mirror = Side::')" /><xsl:call-template name="capital"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="mirror-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | parent::group[current()/self::member])[mirror]">
      <xsl:value-of select="concat($indent, $thing, '.toward = Side::')" /><xsl:choose><xsl:when test="normalize-space(facing) = 'left'">Left</xsl:when><xsl:otherwise>Right</xsl:otherwise></xsl:choose><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="mirror-verb">
    <xsl:if test="$mirrors-going">
// Turned the way it goes<xsl:if test="$footed">, or the way its keys would have it go</xsl:if>.
inline void faceAhead(const std::vector&lt;Thing*&gt;&amp; things)
{
	for (Thing* thing : things)
	{
		const float way = <xsl:if test="$footed">thing->across != 0 ? thing->across : </xsl:if>thing->velocity.x;
		if (way != 0) { thing->toward = way &lt; 0 ? Side::Left : Side::Right; }
	}
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
