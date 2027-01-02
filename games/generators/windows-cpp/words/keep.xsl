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

  <xsl:variable name="kept-rows" select="$grids[@name = /game/keeps/keep/@object][not(parent::map or sprite[2] or velocity or actions)]" />

  <xsl:variable name="keeping" select="$kept | $kept-rows" />

  <xsl:template match="keeps | keep/@object" mode="knows" />
  <xsl:template match="keep" mode="knows">
    <xsl:variable name="object" select="$objects[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="$kept-rows[@name = current()/@object]" />
      <xsl:when test="not($object)">of a group</xsl:when>
      <xsl:when test="$object/velocity or $object/actions//*[not(self::action or self::condition or self::first or self::otherwise or self::become or self::play or ancestor-or-self::set or self::above or self::below or self::atleast or self::atmost or self::equal or self::unequal)]">of a thing that moves</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="keep-functions">
    <xsl:if test="$keeping">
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
        <xsl:if test="count(. | $wordy) = count($wordy)"><xsl:value-of select="concat('&#9;&#9;out &lt;&lt; std::quoted(', $field, '.word) &lt;&lt; &quot;\n&quot;;&#10;')" /></xsl:if>
      </xsl:for-each>
      <xsl:for-each select="$kept-rows">
        <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
        <xsl:text>&#9;&#9;for (const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one, ' : ')" /><xsl:apply-templates select="." mode="field" /><xsl:text>)&#10;</xsl:text><xsl:text>&#9;&#9;{&#10;</xsl:text>
        <xsl:for-each select="variables/variable"><xsl:value-of select="concat('&#9;&#9;&#9;out &lt;&lt; ', $one, '.')" /><xsl:call-template name="member-name" /> &lt;&lt; '\n';&#10;<xsl:text /></xsl:for-each>
        <xsl:if test="words"><xsl:value-of select="concat('&#9;&#9;&#9;out &lt;&lt; std::quoted(', $one, '.word) &lt;&lt; &quot;\n&quot;;&#10;')" /></xsl:if>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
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
          <xsl:variable name="read"><xsl:choose><xsl:when test="contains($object-names, concat(' ', $name, ' ')) or //color[normalize-space(.) = $name]">number</xsl:when><xsl:otherwise><xsl:value-of select="$name" /></xsl:otherwise></xsl:choose></xsl:variable>
          <xsl:text>&#9;&#9;if (</xsl:text><xsl:choose><xsl:when test="$count != ''">int</xsl:when><xsl:otherwise>float</xsl:otherwise></xsl:choose>
          <xsl:value-of select="concat(' ', $read, ' = 0; in &gt;&gt; ', $read, ') { ', $field, '.', $name, ' = ', $read, '; }&#10;')" />
        </xsl:for-each>
        <xsl:if test="count(. | $wordy) = count($wordy)"><xsl:value-of select="concat('&#9;&#9;if (std::string word; in &gt;&gt; std::quoted(word)) { ', $field, '.word = word; }&#10;')" /></xsl:if>
      </xsl:for-each>
      <xsl:for-each select="$kept-rows">
        <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
        <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates><xsl:text>&#9;&#9;{&#10;</xsl:text>
        <xsl:for-each select="variables/variable">
          <xsl:variable name="count"><xsl:apply-templates select="." mode="is-count" /></xsl:variable>
          <xsl:variable name="name"><xsl:call-template name="member-name" /></xsl:variable>
          <xsl:text>&#9;&#9;&#9;if (</xsl:text><xsl:choose><xsl:when test="$count != ''">int</xsl:when><xsl:otherwise>float</xsl:otherwise></xsl:choose>
          <xsl:value-of select="concat(' number = 0; in &gt;&gt; number) { ', $one, '.', $name, ' = number; }&#10;')" />
        </xsl:for-each>
        <xsl:if test="words"><xsl:value-of select="concat('&#9;&#9;&#9;if (std::string word; in &gt;&gt; std::quoted(word)) { ', $one, '.word = word; }&#10;')" /></xsl:if>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="$written or $written-rows">&#9;&#9;writeNumbers();&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
