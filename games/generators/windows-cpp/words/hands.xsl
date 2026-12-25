<?xml version="1.0" encoding="UTF-8"?>
<!-- hands.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- A pile scored by <patterns>, one above another, <with> what another holds: the
     `pattern` that its <best> so many make, the `strength` that tells the better of two,
     and the `odds` that they beat as many that nobody has seen. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="str">

  <xsl:variable name="scored" select="$seen-holders[holds/score[not(melds)]]" />
  <xsl:variable name="scoring" select="$scored[1]/holds/score" />
  <xsl:variable name="ranking" select="/game/patterns[@name = $scoring/@patterns]" />
  <xsl:variable name="best-of" select="normalize-space($scoring/best)" />
  <xsl:variable name="rank-number" select="$seen-pack/variables/variable[@counts = 'columns'][not(@name = 'worth' or @name = 'high')]/@name" />
  <xsl:variable name="suited" select="$ranking/pattern/alike[@variable != $rank-number]" />
  <xsl:variable name="odds-read" select="$scored and (//condition[@variable = 'odds'] or //text()[contains(., '.odds')])" />

  <xsl:template match="holds/score[not(melds)]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="not(best and with/@object and with/full) or *[not(self::best or self::with)]">of all it holds</xsl:when>
      <xsl:when test="@patterns != $scoring/@patterns or normalize-space(best) != $best-of or with/@object != $scoring/with/@object or normalize-space(with/full) != normalize-space($scoring/with/full)">in another way than the others</xsl:when>
      <xsl:when test="$melded">beside melds</xsl:when>
      <xsl:when test="not($rank-number) or $seen-pack/columns/following-sibling::*//variable[@name = 'worth']">of what is not worth its rank</xsl:when>
      <xsl:when test="$suited[@variable != $suited[1]/@variable or number(.) != number($best-of)] or $ranking/pattern[alike[@variable != $rank-number]][alike[@variable = $rank-number] or alike[2]]">by more than ranks, a suit and a row</xsl:when>
      <xsl:when test="$ranking/pattern/run[@variable != 'worth' or number(.) != number($best-of)] or $ranking/pattern[run and alike[@variable = $rank-number]]">by a row of something else</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="score[not(melds)]/@patterns | score[not(melds)]/best | score/with/full" mode="knows" priority="2" />
  <xsl:template match="score/with/@object" mode="knows" priority="2"><xsl:if test="not(. = $seen-holders/@name)">of what lies nowhere</xsl:if></xsl:template>
  <xsl:template match="score/with" mode="knows" priority="3" />
  <xsl:template match="game/patterns[@name = //holds/score[not(melds)][../../position]/@patterns]" mode="knows" priority="2" />

  <!-- what the numbers of one are called: .best().pattern -->
  <xsl:template name="score-part">
    <xsl:param name="part" />
    <xsl:value-of select="substring('.best().pattern', 1, 15 * ($part = 'pattern') + 7 * ($part = 'strength'))" /><xsl:if test="$part = 'odds'">.odds()</xsl:if>
  </xsl:template>

  <xsl:template name="ranking-name"><xsl:for-each select="$ranking"><xsl:call-template name="number-name" /></xsl:for-each></xsl:template>
  <xsl:template name="ranking-constant">
    <xsl:if test="$ranking">
      <xsl:value-of select="concat('&#10;&#9;// What cards can make, the lowest first: so many alike, ', $best-of, ' in a row, or ', $best-of, ' of a ', $suited[1]/@variable, '.&#10;')" />
      <xsl:text>	struct Pattern
	{
		std::vector&lt;std::ptrdiff_t&gt; alike; // the most first
		bool inRow = false;
		bool ofSuit = false;
	};
</xsl:text>
      <xsl:value-of select="concat('&#9;inline const std::array&lt;Pattern, ', count($ranking/pattern), '&gt; ')" /><xsl:call-template name="ranking-name" /><xsl:text>{ {&#10;</xsl:text>
      <xsl:for-each select="$ranking/pattern">
        <xsl:variable name="alike" select="alike[@variable = $rank-number]" />
        <xsl:text>&#9;&#9;{ {</xsl:text>
        <xsl:for-each select="$alike"><xsl:sort select="." data-type="number" order="descending" /><xsl:value-of select="concat(substring(',', 1, number(position() &gt; 1)), ' ', number(.), substring(' ', 1, number(position() = last())))" /></xsl:for-each>
        <xsl:text>}</xsl:text>
        <xsl:if test="run">, true</xsl:if>
        <xsl:if test="alike[@variable != $rank-number]"><xsl:if test="not(run)">, false</xsl:if>, true</xsl:if>
        <xsl:value-of select="concat(' }, // ', @name, '&#10;')" />
      </xsl:for-each>
      <xsl:text>	} };

	// The best that some cards make: which of those (1 the first, 0 none), and the worths
	// that tell it from the same of others, what decides first.
	struct Best
	{
		int pattern = 0;
		std::vector&lt;int&gt; worths;
		auto operator&lt;=&gt;(const Best&amp;) const = default;
	};
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in the record -->
  <xsl:template name="score-fields">
    <xsl:if test="$scored">
      <xsl:text>&#9;&#9;const Pile* with = nullptr; // it counts what lies there as its own too&#10;</xsl:text>
      <xsl:if test="$odds-read"><xsl:text>&#9;&#9;std::span&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>&gt; pack; // all there are&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="score-parts">
    <xsl:if test="$scored">
      <xsl:value-of select="concat('&#9;&#9;std::vector&lt;', $held-type, '*&gt; counted() const;&#10;&#9;&#9;Best best() const;&#10;')" />
      <xsl:if test="$odds-read">&#9;&#9;float odds() const;&#10;&#9;&#9;float triedOut() const;&#10;&#9;&#9;mutable std::vector&lt;<xsl:value-of select="$held-type" />*&gt; oddsOf; // what they were last tried out with&#10;&#9;&#9;mutable float lastOdds = 0;&#10;</xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="score-set">
    <xsl:param name="start" />
    <xsl:if test="score[not(melds)]">
      <xsl:value-of select="concat($start, 'with = &amp;')" /><xsl:apply-templates select="$seen-holders[@name = current()/score/with/@object]" mode="field" /><xsl:text>;&#10;</xsl:text>
      <xsl:if test="$odds-read"><xsl:value-of select="concat($start, 'pack = ')" /><xsl:apply-templates select="$seen-pack" mode="field" /><xsl:text>;&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="score-functions">
    <xsl:if test="$scored">
      <xsl:variable name="high" select="$seen-pack/variables/variable/@name = 'high'" />
      <xsl:variable name="rank"><xsl:call-template name="held-number"><xsl:with-param name="name" select="$rank-number" /></xsl:call-template></xsl:variable>
      <xsl:variable name="as-high"><xsl:choose><xsl:when test="$high">card-&gt;high</xsl:when><xsl:otherwise>card-&gt;<xsl:value-of select="$rank" /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="suit"><xsl:call-template name="held-number"><xsl:with-param name="name" select="$suited[1]/@variable" /></xsl:call-template></xsl:variable>
      <xsl:variable name="names"><xsl:call-template name="ranking-name" /></xsl:variable>
      <xsl:variable name="text">
      <xsl:text>
	using Some = std::vector&lt;Card*&gt;;
</xsl:text>
      <xsl:if test="$ranking/pattern/run">
        <xsl:text>
	// The highest </xsl:text><xsl:value-of select="$best-of" /><xsl:text> worths in a row, or none.
	static std::vector&lt;int&gt; highestRow(const Some&amp; cards)
	{
		std::set&lt;int&gt; worths;
		for (const Card* card : cards) { worths.insert(</xsl:text><xsl:if test="$high">{ card-&gt;<xsl:value-of select="$rank" />, </xsl:if><xsl:value-of select="$as-high" /><xsl:if test="$high"> }</xsl:if><xsl:text>); }
		for (const int top : worths | std::views::reverse)
		{
			std::vector&lt;int&gt; row;
			for (int worth = top; row.size() &lt; </xsl:text><xsl:value-of select="$best-of" /><xsl:text> &amp;&amp; worths.contains(worth); --worth) { row.push_back(worth); }
			if (row.size() == </xsl:text><xsl:value-of select="$best-of" /><xsl:text>) { return row; }
		}
		return {};
	}
</xsl:text>
      </xsl:if>
      <xsl:text>
	// The worths of the best </xsl:text><xsl:value-of select="$best-of" /><xsl:text> that make that, what decides first; none when they do not.
	static std::vector&lt;int&gt; made(Some cards, const Pattern&amp; pattern)
	{
</xsl:text>
      <xsl:if test="$suited">
        <xsl:text>		if (pattern.ofSuit)
		{
			std::erase_if(cards, [all = cards](const Card* card) { return std::ranges::count(all, card-&gt;</xsl:text><xsl:value-of select="concat($suit, ', &amp;Card::', $suit)" /><xsl:text>) &lt; </xsl:text><xsl:value-of select="$best-of" /><xsl:text>; });
			if (cards.empty()) { return {}; }
		}
</xsl:text>
      </xsl:if>
      <xsl:if test="$ranking/pattern/run">&#9;&#9;if (pattern.inRow) { return highestRow(cards); }&#10;</xsl:if>
      <xsl:text>
		std::vector&lt;int&gt; left;
		for (const Card* card : cards) { left.push_back(</xsl:text><xsl:value-of select="$as-high" /><xsl:text>); }
		std::ranges::sort(left, std::greater{});
		std::vector&lt;int&gt; worths;
		for (const std::ptrdiff_t many : pattern.alike)
		{
			const auto found = std::ranges::find_if(left, [&amp;](int worth) { return std::ranges::count(left, worth) &gt;= many; });
			if (found == left.end()) { return {}; }
			worths.insert(worths.end(), found, found + many);
			left.erase(found, found + many);
		}
		worths.insert(worths.end(), left.begin(), left.end());
		worths.resize(std::min&lt;std::size_t&gt;(worths.size(), </xsl:text><xsl:value-of select="$best-of" /><xsl:text>));
		return worths;
	}

	static Best bestOf(const Some&amp; cards)
	{
		for (int i = static_cast&lt;int&gt;(</xsl:text><xsl:value-of select="$names" /><xsl:text>.size()); i &gt; 0; --i)
		{
			const std::vector&lt;int&gt; worths = made(cards, </xsl:text><xsl:value-of select="$names" /><xsl:text>[static_cast&lt;std::size_t&gt;(i - 1)]);
			if (!worths.empty()) { return { i, worths }; }
		}
		return { 0, made(cards, {}) };
	}

	Some Pile::counted() const
	{
		Some all = has;
		all.insert(all.end(), with-&gt;has.begin(), with-&gt;has.end());
		return all;
	}

	Best Pile::best() const { return bestOf(counted()); }
</xsl:text>
      <xsl:if test="$odds-read">
        <xsl:text>
	// How often, of a hundred times, what lies here beats as many cards that nobody has
	// seen, once all </xsl:text><xsl:value-of select="concat(normalize-space($scoring/with/full), ' of the ', $scoring/with/@object)" /><xsl:text> lie there.
	float Pile::odds() const
	{
		const Some all = counted();
		if (all != oddsOf)
		{
			oddsOf = all;
			lastOdds = has.empty() ? 0 : triedOut();
		}
		return lastOdds;
	}

	float Pile::triedOut() const
	{
		constexpr int tries = 500;
		const Some all = counted();
		Some unseen;
		for (Card&amp; card : pack)
		{
			if (std::ranges::find(all, &amp;card) == all.end()) { unseen.push_back(&amp;card); }
		}

		std::mt19937 chance; // the same each time, so the same cards have the same odds
		const int missing = </xsl:text><xsl:value-of select="normalize-space($scoring/with/full)" /><xsl:text> - with-&gt;held();
		const int drawn = missing + held();
		float won = 0;
		for (int i = 0; i &lt; tries; ++i)
		{
			for (std::size_t j = 0; j &lt; static_cast&lt;std::size_t&gt;(drawn); ++j)
			{
				std::swap(unseen[j], unseen[std::uniform_int_distribution&lt;std::size_t&gt;(j, unseen.size() - 1)(chance)]);
			}
			Some ours = all;
			ours.insert(ours.end(), unseen.begin(), unseen.begin() + missing);
			Some others = with-&gt;has;
			others.insert(others.end(), unseen.begin(), unseen.begin() + drawn);
			const auto better = bestOf(ours) &lt;=&gt; bestOf(others);
			won += better &gt; 0 ? 1.0f : better == 0 ? 0.5f : 0.0f;
		}
		return std::round(100 * won / tries);
	}
</xsl:text>
      </xsl:if>
      </xsl:variable>
      <xsl:value-of select="str:replace(str:replace(string($text), 'Card', string($held-type)), 'card', string($held-one))" />
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
