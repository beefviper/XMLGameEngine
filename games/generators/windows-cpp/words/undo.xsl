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
  <xsl:variable name="by-press" select="$undoes/inputs//* | //action//* | //collision//*" />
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
  <!-- of what piles hold: the pack and what lies where, and the hand, that is no change by where it points -->
  <xsl:variable name="undone" select="$changeable[not($hands) or count(. | $hands | $seen-pack) != count($hands | $seen-pack)]" />

  <xsl:template match="undo" mode="statement">undo();</xsl:template>

  <!-- all its parts are the same -->
  <xsl:template name="same-field">
    <xsl:param name="type" select="'Thing'" />
    <xsl:if test="$undoes and count(. | $hands) != count($hands) and ($type = 'Thing' or ($changeable | $seen-pack[$hands])[count(. | current()) = 1])"><xsl:value-of select="concat('&#10;', substring('&#9;', 1, 1 * ($type != 'Thing')), '&#9;bool operator==(const ', $type, '&amp;) const = default;&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template name="undo-names">
    <xsl:if test="$undoes">
      <xsl:text>
		// All that a press can change.
		struct Before
		{
</xsl:text>
      <xsl:if test="$hands">
        <xsl:value-of select="concat('&#9;&#9;&#9;', $hand-type, ' ')" /><xsl:apply-templates select="$hands" mode="field" /><xsl:text>; // where it points is no change&#10;&#9;&#9;&#9;std::array&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>, </xsl:text><xsl:apply-templates select="$seen-pack" mode="how-many" /><xsl:text>&gt; </xsl:text><xsl:apply-templates select="$seen-pack" mode="field" /><xsl:value-of select="concat(';&#10;&#9;&#9;&#9;std::vector&lt;std::vector&lt;', $held-type, '*&gt;&gt; lying; // on each of the piles&#10;')" />
      </xsl:if>
      <xsl:for-each select="$undone">
        <xsl:text>&#9;&#9;&#9;</xsl:text>
        <xsl:choose>
          <xsl:when test="self::group[columns or rows]"><xsl:text>std::array&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="how-many" /><xsl:text>&gt;</xsl:text></xsl:when>
          <xsl:when test="self::group"><xsl:text>std::list&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&gt;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." mode="type" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text> </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:choose>
        <xsl:when test="$hands">
          <xsl:variable name="pack"><xsl:apply-templates select="$seen-pack" mode="field" /></xsl:variable>
          <xsl:value-of select="concat('&#10;&#9;&#9;&#9;bool operator==(const Before&amp; other) const { return ', $pack, ' == other.', $pack, ' &amp;&amp; lying == other.lying')" />
          <xsl:for-each select="$undone"><xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable><xsl:value-of select="concat(' &amp;&amp; ', $field, ' == other.', $field)" /></xsl:for-each>
          <xsl:text>; }&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:text>&#10;&#9;&#9;&#9;bool operator==(const Before&amp;) const = default;&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>		};
		Before now() const;
		void remember(</xsl:text><xsl:if test="not($hands)">const Before&amp; before</xsl:if><xsl:text>);
		void forget();
		void undo();
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="undo-fields">
    <xsl:if test="$undoes">
		std::vector&lt;Before&gt; steps; // each press that changed something, as it was before
		</xsl:if><xsl:if test="$undoes and $hands">Before begun; // as it was before the last press, or before the hand took up what it holds
		</xsl:if><xsl:if test="$undoes">bool stepping = false; // a press that can be taken back
</xsl:if>
  </xsl:template>
  <xsl:template name="step-begins">
    <xsl:if test="$undoes and $hands">&#9;&#9;&#9;if (<xsl:apply-templates select="$hands" mode="field" />.held.empty()) { begun = now(); }&#10;</xsl:if>
    <xsl:if test="$undoes and not($hands)">&#9;&#9;&#9;const Before before = now();&#10;</xsl:if>
    <xsl:if test="$undoes">&#9;&#9;&#9;stepping = screen() == <xsl:apply-templates select="$undoes" mode="screen" />;&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="step-ends"><xsl:if test="$undoes">&#9;&#9;&#9;remember(<xsl:if test="not($hands)">before</xsl:if>);&#10;</xsl:if></xsl:template>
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
</xsl:text>
      <xsl:if test="$hands"><xsl:text>		std::vector&lt;std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt;&gt; lying;
		for (const Pile* pile : piles) { lying.push_back(pile-&gt;has); }
</xsl:text></xsl:if>
      <xsl:text>		return { </xsl:text>
      <xsl:if test="$hands"><xsl:apply-templates select="$hands" mode="field" />, <xsl:apply-templates select="$seen-pack" mode="field" /><xsl:text>, lying</xsl:text><xsl:if test="$undone">, </xsl:if></xsl:if>
      <xsl:for-each select="$undone"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="field" /></xsl:for-each>
      <xsl:text> };
	}

	// Kept to go back to, when the press changed something.</xsl:text>
      <xsl:choose>
        <xsl:when test="$hands"><xsl:text> Taking something up and
	// laying it are one step.
	void Game::remember()
	{
		if (stepping &amp;&amp; </xsl:text><xsl:apply-templates select="$hands" mode="field" /><xsl:text>.held.empty() &amp;&amp; begun != now()) { steps.push_back(begun); }
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>
	void Game::remember(const Before&amp; before)
	{
		if (stepping &amp;&amp; before != now()) { steps.push_back(before); }
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>		stepping = false;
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
</xsl:text>
      <xsl:if test="$hands">
        <xsl:variable name="hand"><xsl:apply-templates select="$hands" mode="field" /></xsl:variable>
        <xsl:variable name="pack"><xsl:apply-templates select="$seen-pack" mode="field" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;if (', $hand, '.held.empty())')" /><xsl:text>
		{
			if (steps.empty()) { return; }
			begun = steps.back();
			steps.pop_back();
		}
</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;else { ', $hand, ' = begun.', $hand, '; }&#10;&#9;&#9;', $pack, ' = begun.', $pack, ';&#10;')" />
        <xsl:for-each select="$undone"><xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable><xsl:value-of select="concat('&#9;&#9;', $field, ' = begun.', $field, ';&#10;')" /></xsl:for-each>
        <xsl:value-of select="'&#9;&#9;for (std::size_t i = 0; i &lt; piles.size(); ++i) { piles[i]-&gt;has = begun.lying[i]; }&#10;&#9;&#9;follow();&#10;'" />
      </xsl:if>
      <xsl:if test="not($hands)">&#9;&#9;if (steps.empty()) { return; }&#10;</xsl:if>
      <xsl:for-each select="$undone[not($hands)]">
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $field, ' = steps.back().', $field, ';&#10;')" />
      </xsl:for-each>
      <xsl:if test="not($hands)">&#9;&#9;steps.pop_back();&#10;</xsl:if>
      <xsl:if test="$comings">&#9;&#9;changed = true;&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
