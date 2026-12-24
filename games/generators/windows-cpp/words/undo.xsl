<?xml version="1.0" encoding="UTF-8"?>
<!-- undo.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <undo />: all that the last press changed is put back as it was. What a press can
     change is kept before each, and so are those before it, back to the start of the
     scene or the game. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="undoes" select="$states[inputs//undo]" />
  <xsl:variable name="by-press" select="$states/inputs//* | //action//* | //collision//*" />
  <xsl:variable name="starts-over" select="$undoes/inputs//reset[@way or @scene]" />
  <!-- by a verb of a key, an action or a touch, or as a key starts the scene again -->
  <xsl:variable name="changeable" select="($kinds[not(member)] | $objects[self::member])[ancestor::state[count(. | $undoes) = count($undoes)] or parent::objects/parent::states][
      parent::map and (count(. | $stepped | $goers) = count($stepped | $goers) or @name = $by-press[self::spawn]/@object or .//merge)
      or $starts-over and ancestor-or-self::*/@in and (sprite[2] or variables)
      or @name = $by-press[self::become]/@object or .//become[not(@object)] or .//*[@who = 'self']
      or .//*[self::inc or self::dec or self::set][not(contains(@variable, '.'))]
      or key('changed-by-name', @name)[count(. | $by-press) = count($by-press)]]" />

  <xsl:template match="input/undo[not(node() | @*)]" mode="knows">
    <xsl:if test="ancestor::state[1]//chain or count($undoes) &gt; 1 or not($screens)">of things that follow another, or in more than one state</xsl:if>
  </xsl:template>
  <xsl:template match="undo" mode="statement">undo();</xsl:template>

  <!-- all its parts are the same -->
  <xsl:template name="same-field">
    <xsl:param name="type" select="'Thing'" />
    <xsl:if test="$undoes and ($type = 'Thing' or $changeable[count(. | current()) = 1])"><xsl:value-of select="concat('&#10;', substring('&#9;', 1, 1 * ($type != 'Thing')), '&#9;bool operator==(const ', $type, '&amp;) const = default;&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template name="undo-names">
    <xsl:if test="$undoes">
      <xsl:text>
		// All that a press can change.
		struct Before
		{
</xsl:text>
      <xsl:for-each select="$changeable">
        <xsl:text>&#9;&#9;&#9;</xsl:text>
        <xsl:choose>
          <xsl:when test="self::group[columns or rows]"><xsl:text>std::array&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="how-many" /><xsl:text>&gt;</xsl:text></xsl:when>
          <xsl:when test="self::group"><xsl:text>std::list&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&gt;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." mode="type" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text> </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>
			bool operator==(const Before&amp;) const = default;
		};
		Before now() const;
		void remember(const Before&amp; before);
		void forget();
		void undo();
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="undo-fields">
    <xsl:if test="$undoes">
		std::vector&lt;Before&gt; steps; // each press that changed something, as it was before
		bool stepping = false; // a press that can be taken back
</xsl:if>
  </xsl:template>
  <xsl:template name="step-begins">
    <xsl:if test="$undoes">&#9;&#9;&#9;const Before before = now();&#10;&#9;&#9;&#9;stepping = screen() == <xsl:apply-templates select="$undoes" mode="screen" />;&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="step-ends"><xsl:if test="$undoes">&#9;&#9;&#9;remember(before);&#10;</xsl:if></xsl:template>
  <xsl:template name="undo-forgotten">
    <xsl:param name="entering" select="false()" />
    <xsl:if test="$undoes and $entering and $starts-over"><xsl:text>&#9;&#9;if (number != </xsl:text><xsl:apply-templates select="$scenes" mode="scene-now" /><xsl:text>) { forget(); }&#10;</xsl:text></xsl:if>
    <xsl:if test="$undoes and not($entering and $starts-over)">&#9;&#9;forget();&#10;</xsl:if>
  </xsl:template>

  <xsl:template name="undo-functions">
    <xsl:if test="$undoes">
      <xsl:text>
	Game::Before Game::now() const
	{
		return { </xsl:text>
      <xsl:for-each select="$changeable"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="field" /></xsl:for-each>
      <xsl:text> };
	}

	// Kept to go back to, when the press changed something.
	void Game::remember(const Before&amp; before)
	{
		if (stepping &amp;&amp; before != now()) { steps.push_back(before); }
		stepping = false;
	}

	// None of what was before can be gone back to.
	void Game::forget()
	{
		steps.clear();
		stepping = false;
	}

	// The last press that changed something, taken back.
	void Game::undo()
	{
		stepping = false;
		if (steps.empty()) { return; }
</xsl:text>
      <xsl:for-each select="$changeable">
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $field, ' = steps.back().', $field, ';&#10;')" />
      </xsl:for-each>
      <xsl:text>		steps.pop_back();
</xsl:text>
      <xsl:if test="$comings">&#9;&#9;changed = true;&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
