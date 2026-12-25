<?xml version="1.0" encoding="UTF-8"?>
<!-- melds.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- A pile whose <score> is of <melds />: it lies in groups that each make one of the
     patterns with all their cards, those that leave the fewest points over. `deadwood` is
     what they leave of the <best> so many, and `laidoff` what is left once what can has
     joined the melds of another, <onto> it. A computer draws what leaves it less, and lets
     go of what leaves it the least. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="melded" select="$seen-holders[holds/score/melds]" />
  <xsl:variable name="melds" select="/game/patterns[@name = $melded/holds/score/@patterns]" />
  <xsl:variable name="best" select="normalize-space($melded[1]/holds/score/best)" />

  <xsl:template match="holds/score[melds]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="*[not(self::melds or self::best or self::onto)] or not(best) or @with">by more than its melds</xsl:when>
      <xsl:when test="$melds[2] or normalize-space(best) != $best">in another way than the others</xsl:when>
      <xsl:when test="$seen-holders[holds/counts]">of what counts something else too</xsl:when>
      <xsl:when test="onto and not(onto/@object = $melded/@name)">onto what has no melds</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="score[melds]/@patterns | score/melds | score[melds]/best | score/onto | onto/@object" mode="knows" priority="2" />
  <xsl:template match="game/patterns[@name = //holds/score[melds]/@patterns]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="pattern/*/@variable = 'worth'">by what they are worth</xsl:when>
      <xsl:when test="pattern/*[not(@variable = $seen-pack/variables/variable[@counts]/@name)]">by a number they do not have</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- in the record -->
  <xsl:template name="meld-fields">
    <xsl:if test="$melded">&#9;&#9;bool inMelds = false; // and what those leave over counts&#10;&#9;&#9;float deadwood = 0;&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="meld-parts">
    <xsl:if test="$melded/holds/score/onto">&#9;&#9;float laidOff(const Pile&amp; onto) const;&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="meld-names"><xsl:if test="$melded">&#9;&#9;void putInMelds(Pile&amp; pile);&#10;</xsl:if></xsl:template>
  <!-- once some are taken from it -->
  <xsl:template name="melds-again"><xsl:param name="pile" /><xsl:if test="$melded"><xsl:value-of select="concat('&#9;&#9;putInMelds(', $pile, ');&#10;')" /></xsl:if></xsl:template>
  <xsl:template name="no-deadwood"><xsl:if test="$melded"> pile-&gt;deadwood = 0;</xsl:if></xsl:template>

  <xsl:template name="meld-verbs">
    <xsl:if test="$melds">
      <xsl:text>
// Whether that number is the same of each.
template &lt;typename Things, typename Number&gt;
bool allAlike(const Things&amp; things, Number number)
{
	return std::ranges::all_of(things, [&amp;](const auto* thing) { return thing-&gt;*number == things.front()-&gt;*number; });
}
</xsl:text>
      <xsl:if test="$melds/pattern/run">
        <xsl:text>
// Whether no two of them have the same.
template &lt;typename Things, typename Number&gt;
bool allDiffer(const Things&amp; things, Number number)
{
	std::set&lt;int&gt; seen;
	return std::ranges::all_of(things, [&amp;](const auto* thing) { return seen.insert(thing-&gt;*number).second; });
}

// Whether that number goes up by one from each to another, in whatever order they are.
template &lt;typename Things, typename Number&gt;
bool inARow(const Things&amp; things, Number number)
{
	const auto [lowest, highest] = std::ranges::minmax_element(things, {}, [number](const auto* thing) { return thing-&gt;*number; });
	return allDiffer(things, number) &amp;&amp; (*highest)-&gt;*number - (*lowest)-&gt;*number == static_cast&lt;int&gt;(things.size()) - 1;
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="meld-name"><xsl:text>is</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template name="held-member"><xsl:value-of select="concat('&amp;', $held-type, '::')" /><xsl:call-template name="held-number"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:template>

  <xsl:template name="meld-functions">
    <xsl:if test="$melded">
      <xsl:variable name="some">Cards</xsl:variable>
      <xsl:variable name="number"><xsl:call-template name="held-number"><xsl:with-param name="name" select="'worth'" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;using Some = std::vector&lt;', $held-type, '*&gt;;&#10;')" />
      <xsl:for-each select="$melds/pattern">
        <xsl:variable name="least"><xsl:for-each select="*"><xsl:sort select="." data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="number(.)" /></xsl:if></xsl:for-each></xsl:variable>
        <xsl:if test="position() = 1"><xsl:text>&#10;</xsl:text></xsl:if><xsl:text>&#9;static bool </xsl:text><xsl:call-template name="meld-name" /><xsl:value-of select="concat('(const Some&amp; some) { return some.size() &gt;= ', $least)" />
        <xsl:for-each select="*"><xsl:value-of select="concat(' &amp;&amp; ', substring('allAlike', 1, 8 * boolean(self::alike)), substring('inARow', 1, 6 * boolean(self::run)), '(some, ')" /><xsl:call-template name="held-member" /><xsl:text>)</xsl:text></xsl:for-each>
        <xsl:text>; }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;static bool isMeld(const Some&amp; some) { return </xsl:text>
      <xsl:for-each select="$melds/pattern"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:call-template name="meld-name" /><xsl:text>(some)</xsl:text></xsl:for-each>
      <xsl:text>; }&#10;&#10;&#9;// Whether they may become one, with more.&#10;&#9;static bool mayMeld(const Some&amp; some)&#10;&#9;{&#10;&#9;&#9;return </xsl:text>
      <xsl:for-each select="$melds/pattern">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:if test="*[2] and ../pattern[2]">(</xsl:if>
        <xsl:for-each select="*"><xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if><xsl:value-of select="concat(substring('allAlike', 1, 8 * boolean(self::alike)), substring('allDiffer', 1, 9 * boolean(self::run)), '(some, ')" /><xsl:call-template name="held-member" /><xsl:text>)</xsl:text></xsl:for-each>
        <xsl:if test="*[2] and ../pattern[2]">)</xsl:if>
      </xsl:for-each>
      <xsl:text>;
	}

	// Adds each meld of those and some of the others.
	static void addMelds(Some some, std::span&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>* const&gt; others, std::vector&lt;Some&gt;&amp; found)
	{
		for (std::size_t i = 0; i &lt; others.size(); ++i)
		{
			some.push_back(others[i]);
			if (isMeld(some)) { found.push_back(some); }
			if (mayMeld(some)) { addMelds(some, others.subspan(i + 1), found); }
			some.pop_back();
		}
	}

	static Some without(Some some, const Some&amp; those)
	{
		std::erase_if(some, [&amp;](const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ') { return std::ranges::find(those, ', $held-one, ')')" /><xsl:text> != those.end(); });
		return some;
	}

	// How some lie in melds that leave the fewest points over.
	struct Melds
	{
		std::vector&lt;Some&gt; made;
		Some left;
		float points = 0; // of those left over
	};

	static Melds meldsOf(Some some, int spare = 0) // so many of them need not count
	{
		if (some.empty()) { return {}; }
		</xsl:text><xsl:value-of select="$held-type" /><xsl:text>* const first = some.front();
		some.erase(some.begin());
		std::vector&lt;Some&gt; found;
		addMelds({ first }, some, found);

		// left over, or in one of its melds, or not counted
		Melds best = meldsOf(some, spare);
		best.left.push_back(first);
		best.points += static_cast&lt;float&gt;(first-&gt;</xsl:text><xsl:value-of select="$number" /><xsl:text>);
		for (const Some&amp; meld : found)
		{
			Melds other = meldsOf(without(some, meld), spare);
			if (other.points &gt;= best.points) { continue; }
			other.made.push_back(meld);
			best = other;
		}
		if (spare &gt; 0)
		{
			const Melds other = meldsOf(some, spare - 1);
			if (other.points &lt; best.points) { best = other; }
		}
		return best;
	}

	// The points left over, of the best </xsl:text><xsl:value-of select="$best" /><xsl:text> of them.
	static float deadwoodOf(const Some&amp; some)
	{
		return meldsOf(some, std::max(0, static_cast&lt;int&gt;(some.size()) - </xsl:text><xsl:value-of select="$best" /><xsl:text>)).points;
	}

	// The melds of a pile first, then the others, each in the order of the pack.
	void Game::putInMelds(Pile&amp; pile)
	{
		if (!pile.inMelds) { return; }
		Melds melds;
		if (pile.held() &gt; 16) // too many to try them all
		{
			melds.left = pile.has;
			pile.deadwood = std::accumulate(pile.has.begin(), pile.has.end(), 0.0f, [](float sum, const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ') { return sum + static_cast&lt;float&gt;(', $held-one, '-&gt;')" /><xsl:call-template name="held-number"><xsl:with-param name="name" select="'worth'" /></xsl:call-template><xsl:text>); });
		}
		else
		{
			melds = meldsOf(pile.has);
			pile.deadwood = deadwoodOf(pile.has);
		}
		pile.has.clear();
		for (Some&amp; meld : melds.made | std::views::reverse)
		{
			std::ranges::sort(meld);
			pile.has.insert(pile.has.end(), meld.begin(), meld.end());
		}
		std::ranges::sort(melds.left);
		pile.has.insert(pile.has.end(), melds.left.begin(), melds.left.end());
	}
</xsl:text>
      <xsl:if test="$melded/holds/score/onto">
        <xsl:text>
	// The points left here once what can has joined the melds there.
	float Pile::laidOff(const Pile&amp; onto) const
	{
		Some left = meldsOf(has).left;
		std::vector&lt;Some&gt; melds = meldsOf(onto.has).made;
		std::ranges::reverse(left);
		const auto joins = [&amp;melds](</xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one)" /><xsl:text>)
		{
			for (Some&amp; meld : melds | std::views::reverse)
			{
				meld.push_back(</xsl:text><xsl:value-of select="$held-one" /><xsl:text>);
				if (isMeld(meld)) { return true; }
				meld.pop_back();
			}
			return false;
		};
		while (std::erase_if(left, joins) &gt; 0) {}
		return std::accumulate(left.begin(), left.end(), 0.0f, [](float sum, const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ') { return sum + static_cast&lt;float&gt;(', $held-one, '-&gt;', $number)" /><xsl:text>); });
	}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- how the computer chooses -->
  <xsl:variable name="face-up" select="$pickable[holds/@sprite = $seen-pack/sprite[1]/@name]" />
  <xsl:variable name="face-down" select="$pickable[holds/@sprite != $seen-pack/sprite[1]/@name]" />
  <xsl:template name="meld-thinking">
    <xsl:variable name="up"><xsl:apply-templates select="$face-up" mode="field" /></xsl:variable>
    <xsl:variable name="down"><xsl:apply-templates select="$face-down" mode="field" /></xsl:variable>
    <xsl:text>
	// What it goes to: to draw, the one that is turned up if that leaves it less, or else
	// one from the stock; then what leaves it the least, of two alike the one worth more.
	std::pair&lt;Pile*, int&gt; Game::choose(const Hand&amp; hand)
	{
		const Some&amp; own = hand.own-&gt;has;
		if (own.size() &lt;= </xsl:text><xsl:value-of select="$best" /><xsl:text>)
		{
			Some with = own;
			if (!</xsl:text><xsl:value-of select="concat($up, '.has.empty()) { with.push_back(', $up)" /><xsl:text>.has.back()); }
			Pile&amp; from = deadwoodOf(with) &lt; deadwoodOf(own) ? </xsl:text><xsl:value-of select="concat($up, ' : ', $down)" /><xsl:text>;
			return { &amp;from, from.held() - 1 };
		}
		int at = 0;
		float least = std::numeric_limits&lt;float&gt;::max();
		for (int i = 0; i &lt; hand.own-&gt;held(); ++i)
		{
			</xsl:text><xsl:value-of select="$held-type" /><xsl:text>* const each = own[static_cast&lt;std::size_t&gt;(i)];
			const float left = meldsOf(without(own, { each })).points;
			if (left &gt; least || (left == least &amp;&amp; each-&gt;worth &lt;= own[static_cast&lt;std::size_t&gt;(at)]-&gt;worth)) { continue; }
			least = left;
			at = i;
		}
		return { hand.own, at };
	}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
