<?xml version="1.0" encoding="UTF-8"?>
<!-- patterns.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- <patterns>: what numbers can make together, so many alike or so many in a row. An
     object that holds nothing and scores <with> another's is asked of that other's
     numbers (<made> of ../prepare.xsl), and is not there itself. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="patterns" select="/game/patterns[not(@name = //holds/score[melds or ../../position]/@patterns)]" />

  <xsl:template match="game/patterns" mode="knows">
    <xsl:choose>
      <xsl:when test="pattern[2]">of several, one above another</xsl:when>
      <xsl:when test="pattern/*/@variable != pattern/*[1]/@variable">of several numbers of a thing</xsl:when>
      <xsl:when test="pattern/run[2]">of two runs</xsl:when>
      <xsl:when test="not(//made/@patterns = @name)">scored by what holds some itself</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="patterns/@name | patterns/pattern | pattern/@name | pattern/alike | pattern/run | pattern/*/@variable | made | made/@*" mode="knows" />

  <!-- const Pattern housePattern{ { 3, 2 } }; -->
  <xsl:template name="pattern-name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' pattern')" /></xsl:call-template></xsl:template>
  <xsl:template name="pattern-constants">
    <xsl:if test="$patterns">
      <xsl:text>&#10;&#9;// What can be made: so many alike of so many numbers, or so many in a row.&#10;</xsl:text>
      <xsl:for-each select="$patterns">
        <xsl:text>&#9;inline const Pattern </xsl:text><xsl:call-template name="pattern-name" /><xsl:text>{ {</xsl:text>
        <xsl:for-each select="pattern/alike"><xsl:sort select="." data-type="number" order="descending" /><xsl:value-of select="concat(substring(',', 1, number(position() &gt; 1)), ' ', number(.), substring(' ', 1, number(position() = last())))" /></xsl:for-each>
        <xsl:text>}</xsl:text>
        <xsl:for-each select="pattern/run"><xsl:value-of select="concat(', ', number(.))" /></xsl:for-each>
        <xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- made(cup, housePattern) -->
  <xsl:template match="made" mode="operation">
    <xsl:text>made(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@of]" mode="field" /><xsl:text>, </xsl:text>
    <xsl:for-each select="$patterns[@name = current()/@patterns]"><xsl:call-template name="pattern-name" /></xsl:for-each><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template name="pattern-names"><xsl:if test="//made">&#9;&#9;float made(const Pile&amp; pile, const Pattern&amp; pattern) const;&#10;</xsl:if></xsl:template>
  <xsl:template name="pattern-functions">
    <xsl:if test="//made">
      <xsl:text>
	// 1 when what lies there makes that, else 0.
	float Game::made(const Pile&amp; pile, const Pattern&amp; pattern) const
	{
		std::vector&lt;int&gt; numbers;
		for (const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ' : pile.has) { numbers.push_back(static_cast&lt;int&gt;(', $held-one, '-&gt;')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="$patterns/pattern/*/@variable" /></xsl:call-template><xsl:text>)); }
		return makes(numbers, pattern) ? 1.0f : 0.0f;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="pattern-type">
    <xsl:if test="$patterns">
      <xsl:text>
// What numbers can make: so many of one, and of another, and another; and so many
// in a row.
struct Pattern
{
	std::vector&lt;std::size_t&gt; alike; // the most first
	int run = 0;
};

inline bool makes(const std::vector&lt;int&gt;&amp; numbers, const Pattern&amp; pattern)
{
	std::map&lt;int, std::size_t&gt; counts;
	for (const int number : numbers) { ++counts[number]; }

	std::vector&lt;std::size_t&gt; groups;
	int run = 0;
	int longest = 0;
	for (const auto&amp; [number, count] : counts)
	{
		groups.push_back(count);
		run = counts.contains(number - 1) ? run + 1 : 1;
		longest = std::max(longest, run);
	}
	std::ranges::sort(groups, std::greater{});
	groups.resize(std::max(groups.size(), pattern.alike.size()));
	return longest &gt;= pattern.run &amp;&amp; std::ranges::equal(pattern.alike, groups | std::views::take(pattern.alike.size()), std::less_equal{});
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
