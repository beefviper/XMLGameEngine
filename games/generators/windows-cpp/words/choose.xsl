<?xml version="1.0" encoding="UTF-8"?>
<!-- choose.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <choose>, <by> a number: one of its words in a text, the first for 0. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="text/choose | choose/by | choose/word" mode="knows" />
  <xsl:template match="text/choose" mode="knows" priority="1"><xsl:if test="not(parent::text/parent::sprite[parent::object or parent::member[not(sprite[2])]])">for one of a group</xsl:if></xsl:template>

  <!-- chosen({ "LOVE", "15" }, cpu.points) -->
  <xsl:template match="choose" mode="written">
    <xsl:text>chosen({ </xsl:text>
    <xsl:for-each select="word"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="string(.)" /></xsl:call-template></xsl:for-each>
    <xsl:text> }, </xsl:text><xsl:apply-templates select="by" mode="value"><xsl:with-param name="self" select="ancestor::object | ancestor::member" /></xsl:apply-templates><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="choose" mode="verb">
// The word for that number, the first for 0; past either end, the one there.
template &lt;std::size_t count, typename Number>
std::string chosen(const char* const (&amp;words)[count], Number number)
{
	return words[static_cast&lt;std::size_t>(std::clamp(std::lround(number), 0L, static_cast&lt;long>(count) - 1))];
}
</xsl:template>
</xsl:stylesheet>
