<?xml version="1.0" encoding="UTF-8"?>
<!-- keep.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <keeps>: what a new game leaves as it was, and a file beside the program
     from one run to the next. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="kept" select="$objects[@name = /game/keeps/keep/@object]" />

  <xsl:template match="keeps | keep/@object" mode="knows" />
  <xsl:template match="keep" mode="knows">
    <xsl:variable name="object" select="$objects[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="not($object)">of a group</xsl:when>
      <xsl:when test="$object/variables or $object/velocity or $object/actions or not($object/sprite[2])">of more than a look</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="keep-functions">
    <xsl:if test="$kept">
      <xsl:text>
	// What lasts from one game to the next, a number each.
	void Game::keep(std::ostream&amp; out) const
	{
</xsl:text>
      <xsl:if test="//state//demo">
        <xsl:text>		if (demoPlaying)
		{
			out &lt;&lt; beforeDemo;
			return;
		}
</xsl:text>
      </xsl:if>
      <xsl:for-each select="$kept">
        <xsl:text>&#9;&#9;out &lt;&lt; static_cast&lt;int&gt;(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.look) &lt;&lt; '\n';&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>	}

	void Game::recall(std::istream&amp; in)
	{
		int look = 0;
</xsl:text>
      <xsl:for-each select="$kept">
        <xsl:value-of select="concat('&#9;&#9;if (in &gt;&gt; look &amp;&amp; look &gt;= 0 &amp;&amp; look &lt; ', count(sprite), ') { become')" /><xsl:apply-templates select="." mode="title" />
        <xsl:text>(static_cast&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>::Look&gt;(look)); }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
