<?xml version="1.0" encoding="UTF-8"?>
<!-- match.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <match group="dials" with="setting" variable="hue" into="status.right" />: how
     many of a group have the same number as the other group's in their place, or
     with <anywhere /> wherever it is. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/match | collision/match | condition/match | input/match | timer/match | match/anywhere | match/@into" mode="knows" />
  <xsl:template match="match/@group | match/@with" mode="knows">
    <xsl:if test="not($grids[not(@copies)][@name = current()])">of what is no group of columns and rows</xsl:if>
  </xsl:template>
  <xsl:template match="match/@variable" mode="knows">
    <xsl:variable name="its" select="$grids[@name = current()/../@group or @name = current()/../@with]" />
    <xsl:if test="$its[not(variables/variable/@name = current())]">of a number they do not have</xsl:if>
  </xsl:template>

  <!-- status.right = matches(dials, setting, [](const auto& gem) { return gem.hue; }); -->
  <xsl:template match="match" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="group" select="$grids[@name = current()/@group]" />
    <xsl:choose>
      <xsl:when test="contains(@into, '.')"><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="@into" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$thing" /><xsl:call-template name="whose-part"><xsl:with-param name="part" select="string(@into)" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(' = ', substring('sharedBy(', 1, 9 * boolean(anywhere)), substring('matches(', 1, 8 * not(anywhere)))" />
    <xsl:apply-templates select="$group" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="$grids[@name = current()/@with]" mode="field" />
    <xsl:text>, [](const auto&amp; each) { return each.</xsl:text><xsl:for-each select="$group/variables/variable[@name = current()/@variable]"><xsl:call-template name="member-name" /></xsl:for-each><xsl:text>; });</xsl:text>
  </xsl:template>

  <xsl:template match="match" mode="verb">
    <xsl:if test="//match[not(@variable)]"><xsl:call-template name="mark-verb" /></xsl:if>
    <xsl:if test="//match[@variable][not(anywhere)]">
// How many of some have the same number as the other in their place.
template &lt;typename Some, typename Others, typename Number&gt;
int matches(const Some&amp; some, const Others&amp; others, const Number&amp; number)
{
	int same = 0;
	for (std::size_t i = 0; i &lt; std::min(some.size(), others.size()); ++i)
	{
		if (number(some[i]) == number(others[i])) { ++same; }
	}
	return same;
}
</xsl:if>
    <xsl:if test="//match/anywhere">
// How many numbers they share wherever they are, each counted once.
template &lt;typename Some, typename Others, typename Number&gt;
int sharedBy(const Some&amp; some, const Others&amp; others, const Number&amp; number)
{
	std::vector&lt;decltype(number(others[0]))&gt; left;
	for (const auto&amp; other : others) { left.push_back(number(other)); }
	int shared = 0;
	for (const auto&amp; thing : some)
	{
		const auto found = std::find(left.begin(), left.end(), number(thing));
		if (found == left.end()) { continue; }
		left.erase(found);
		++shared;
	}
	return shared;
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
