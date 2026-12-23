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
      <xsl:when test="$object/velocity or $object/actions">of a thing that moves</xsl:when>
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
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:if test="sprite[2]"><xsl:value-of select="concat('&#9;&#9;out &lt;&lt; static_cast&lt;int&gt;(', $field, '.look)')" /> &lt;&lt; '\n';&#10;</xsl:if>
        <xsl:for-each select="variables/variable">
          <xsl:value-of select="concat('&#9;&#9;out &lt;&lt; ', $field, '.')" /><xsl:call-template name="member-name" /> &lt;&lt; '\n';&#10;<xsl:text />
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text>	}

	void Game::recall(std::istream&amp; in)
	{
</xsl:text>
      <xsl:if test="$kept/sprite[2]">&#9;&#9;int look = 0;&#10;</xsl:if>
      <xsl:for-each select="$kept">
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:if test="sprite[2]">
          <xsl:value-of select="concat('&#9;&#9;if (in &gt;&gt; look &amp;&amp; look &gt;= 0 &amp;&amp; look &lt; ', count(sprite), ') { become')" /><xsl:apply-templates select="." mode="title" />
          <xsl:text>(static_cast&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>::Look&gt;(look)); }&#10;</xsl:text>
        </xsl:if>
        <xsl:for-each select="variables/variable">
          <xsl:variable name="count"><xsl:apply-templates select="." mode="is-count" /></xsl:variable>
          <xsl:variable name="name"><xsl:call-template name="member-name" /></xsl:variable>
          <!-- not hiding an object of that name -->
          <xsl:variable name="read"><xsl:choose><xsl:when test="contains($object-names, concat(' ', $name, ' '))">number</xsl:when><xsl:otherwise><xsl:value-of select="$name" /></xsl:otherwise></xsl:choose></xsl:variable>
          <xsl:text>&#9;&#9;if (</xsl:text><xsl:choose><xsl:when test="$count != ''">int</xsl:when><xsl:otherwise>float</xsl:otherwise></xsl:choose>
          <xsl:value-of select="concat(' ', $read, ' = 0; in &gt;&gt; ', $read, ') { ', $field, '.', $name, ' = ', $read, '; }&#10;')" />
        </xsl:for-each>
      </xsl:for-each>
      <xsl:if test="$written">&#9;&#9;writeNumbers();&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
