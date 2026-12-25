<?xml version="1.0" encoding="UTF-8"?>
<!-- tricks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- A pile that is a <trick>: every player lays one on it, by its suit if there is one of
     the suit led, and the highest of that suit takes it, or the highest that <trumps>. What
     <breaks> leads only once one was laid, <opens> says what leads the first trick and
     <first> what goes on that. A player's own pile reckons its `tricks`, and a computer
     takes them or keeps out of them by its <tricks>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="trick" select="$seen-holders[holds/trick]" />
  <xsl:variable name="tricked" select="$trick/holds/trick" />
  <xsl:variable name="trick-by"><xsl:for-each select="$tricked"><xsl:call-template name="held-number"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:for-each></xsl:variable>
  <xsl:variable name="reckoned" select="//*[not(*)][substring-after(normalize-space(.), '.') = 'tricks'][substring-before(normalize-space(.), '.') = $owned/@name] | //condition[@variable = 'tricks'][@object = $owned/@name]" />

  <xsl:template match="holds/trick" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="$trick[2] or not($owners)">of several, or by players with no cards of their own</xsl:when>
      <xsl:when test="breaks[2] or trumps[2] or not(@variable = $seen-pack/variables/variable[@counts]/@name)">of more than one suit, or of none</xsl:when>
      <xsl:when test="not($seen-pack/variables/variable/@name = 'worth')">of what is worth its rank</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="trick/@variable | trick/breaks | trick/trumps | trick/opens | trick/first" mode="knows" priority="2" />
  <xsl:template match="trick/opens/condition | trick/first/condition" mode="knows" priority="4"><xsl:if test="not(@variable = $seen-pack/variables/variable/@name)">of a number they do not have</xsl:if></xsl:template>
  <xsl:template match="trick//condition/* | trick//condition/@variable" mode="knows" priority="4" />
  <xsl:template match="member/team" mode="knows"><xsl:if test="not($trick)">where no trick is taken</xsl:if></xsl:template>

  <!-- the computers: those that take tricks and those that keep out of them -->
  <xsl:variable name="plays-by" select="$objects[@name = $card-thinking/@by]" />
  <xsl:variable name="takers" select="/game/computers/computer[strategy/tricks &gt; 0]" />
  <xsl:variable name="duckers" select="/game/computers/computer[strategy/tricks &lt; 0]" />
  <xsl:variable name="winning" select="$takers[@name = $card-thinking/@computer or @name = $plays-by/sprite/@name]" />
  <xsl:variable name="ducking" select="$duckers[@name = $card-thinking/@computer or @name = $plays-by/sprite/@name]" />
  <xsl:template match="member[owns/@object]/think" mode="knows" priority="5">
    <xsl:choose>
      <xsl:when test="not($trick)"><xsl:apply-templates select="." mode="card-think" /></xsl:when>
      <xsl:when test="$owners/member[not(think)] or @button != $card-thinking/@button or * or @depth">unlike the other players'</xsl:when>
      <xsl:when test="$pickable or $laid-on[2]">over several piles</xsl:when>
      <xsl:when test="$winning[not(knows/played)]">that forgets what was played</xsl:when>
      <xsl:when test="$plays-by/sprite[not(@name = ($takers | $duckers)/@name)] or @computer and not(@computer = ($takers | $duckers)/@name)">by no way of taking tricks</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- in the record of what is laid -->
  <xsl:template name="trick-field">
    <xsl:if test="$trick and count(. | $seen-pack) = count($seen-pack)">&#9;&#9;int by = 0; // the seat of who laid it on the trick&#10;</xsl:if>
    <xsl:if test="$winning and $owners/member/team and count(. | $owners) = count($owners)">&#9;&#9;int team = 0;&#10;</xsl:if>
  </xsl:template>
  <!-- you.team = 1; -->
  <xsl:template name="teams">
    <xsl:if test="$winning"><xsl:for-each select="$owners/member[team]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat('.team = ', normalize-space(team), ';&#10;')" /></xsl:for-each></xsl:if>
  </xsl:template>

  <xsl:template match="objects/object[holds/trick][position]" mode="type" priority="4">Trick</xsl:template>
  <xsl:template name="trick-record">
    <xsl:for-each select="$tricked">
      <xsl:variable name="one" select="concat('const ', $held-type, '&amp; ', $held-one)" />
      <xsl:value-of select="concat('&#10;&#9;// Whoever can follows the ', $trick-by, ' led, and the highest of that takes it')" /><xsl:if test="trumps">, or the highest trump</xsl:if><xsl:text>.
	struct Trick : Pile
	{
</xsl:text>
      <xsl:for-each select="trumps"><xsl:value-of select="concat('&#9;&#9;static constexpr int trumps = ', normalize-space(.), '; // a ', $trick-by, ' that beats the others&#10;')" /></xsl:for-each>
      <xsl:for-each select="breaks"><xsl:value-of select="concat('&#9;&#9;static constexpr int breaks = ', normalize-space(.), '; // one that leads only once one of it was laid&#10;')" /></xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;std::vector&lt;const ', $held-type, '*&gt; laid; // since they were dealt&#10;&#10;')" />
      <xsl:if test="opens"><xsl:value-of select="concat('&#9;&#9;static bool opens(', $one, '); // what leads the first&#10;')" /></xsl:if>
      <xsl:if test="first"><xsl:value-of select="concat('&#9;&#9;static bool goesFirst(', $one, '); // what goes on it&#10;')" /></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;bool takes(', $one, ', const Pile&amp; own) const;&#10;&#9;&#9;static bool beats(', $one, ', const ', $held-type, '&amp; other);&#10;&#9;&#9;const ', $held-type, '* winning() const;&#10;&#9;&#9;int winner() const { return has.empty() ? 0 : winning()-&gt;by; } // the seat of who takes it, as it stands&#10;')" />
      <xsl:text>&#9;};&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="trick-functions">
    <xsl:if test="$reckoned"><xsl:call-template name="reckons" /></xsl:if>
    <xsl:for-each select="$tricked">
      <xsl:variable name="one" select="concat('const ', $held-type, '&amp; ', $held-one)" />
      <xsl:variable name="by" select="string($trick-by)" />
      <xsl:text>&#10;&#9;// Whether one may be laid by whoever has that pile: it follows the </xsl:text><xsl:value-of select="$by" /><xsl:text> led, or there is none
	// there that would</xsl:text><xsl:if test="opens | first">; and the first trick is led, and followed, as that says</xsl:if><xsl:text>.
	bool Trick::takes(</xsl:text><xsl:value-of select="$one" /><xsl:text>, const Pile&amp; own) const
	{
		const auto holds = [&amp;](auto wanted) { return std::ranges::any_of(own.has, [&amp;](const </xsl:text><xsl:value-of select="concat($held-type, '* other) { return other != &amp;', $held-one)" /><xsl:text> &amp;&amp; wanted(*other); }); };
		const auto follows = [this](const </xsl:text><xsl:value-of select="concat($held-type, '&amp; other) { return other.', $by, ' == has.front()-&gt;', $by, '; };&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (!has.empty() &amp;&amp; !follows(', $held-one, ') &amp;&amp; holds(follows)) { return false; }&#10;')" />
      <xsl:if test="breaks">
        <xsl:value-of select="concat('&#9;&#9;const bool broken = std::ranges::any_of(laid, [](const ', $held-type, '* other) { return other-&gt;', $by, ' == breaks; });&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;if (has.empty() &amp;&amp; !broken &amp;&amp; ', $held-one, '.', $by, ' == breaks &amp;&amp; holds([](const ', $held-type, '&amp; other) { return other.', $by, ' != breaks; })) { return false; }&#10;')" />
      </xsl:if>
      <xsl:if test="opens | first">&#9;&#9;if (laid.size() &gt; has.size()) { return true; } // not the first trick&#10;</xsl:if>
      <xsl:for-each select="opens">
        <xsl:value-of select="concat('&#9;&#9;if (has.empty() &amp;&amp; !opens(', $held-one, ') &amp;&amp; holds(&amp;Trick::opens)) { return false; }&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="first">
        <xsl:value-of select="concat('&#9;&#9;const bool canFollow = !has.empty() &amp;&amp; follows(', $held-one, ');&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;return goesFirst(', $held-one, ') || !holds([&amp;](const ', $held-type, '&amp; other) { return goesFirst(other) &amp;&amp; (!canFollow || follows(other)); });&#10;')" />
      </xsl:for-each>
      <xsl:if test="not(first)">&#9;&#9;return true;&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
      <xsl:for-each select="opens | first">
        <xsl:text>&#10;&#9;bool Trick::</xsl:text><xsl:if test="self::opens">opens</xsl:if><xsl:if test="self::first">goesFirst</xsl:if><xsl:text>(</xsl:text><xsl:value-of select="$one" /><xsl:text>) { return </xsl:text><xsl:for-each select="condition"><xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if><xsl:apply-templates select="." mode="accepting" /></xsl:for-each><xsl:text>; }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>
	bool Trick::beats(</xsl:text><xsl:value-of select="$one" /><xsl:text>, const </xsl:text><xsl:value-of select="$held-type" /><xsl:text>&amp; other)
	{
</xsl:text>
      <xsl:choose>
        <xsl:when test="trumps"><xsl:value-of select="concat('&#9;&#9;return ', $held-one, '.', $by, ' == other.', $by, ' ? ', $held-one, '.worth &gt; other.worth : ', $held-one, '.', $by, ' == trumps;&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;return ', $held-one, '.', $by, ' == other.', $by, ' &amp;&amp; ', $held-one, '.worth &gt; other.worth;&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>	}

	const </xsl:text><xsl:value-of select="$held-type" /><xsl:text>* Trick::winning() const
	{
		const </xsl:text><xsl:value-of select="$held-type" /><xsl:text>* best = has.front();
		for (const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one)" /><xsl:text> : has)
		{
			if (beats(*</xsl:text><xsl:value-of select="$held-one" /><xsl:text>, *best)) { best = </xsl:text><xsl:value-of select="$held-one" /><xsl:text>; }
		}
		return best;
	}
</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- how many tricks a pile of one's own should take, as the engine reckons it -->
  <xsl:variable name="top-worth">
    <xsl:for-each select="$seen-pack/columns | $seen-pack/column/variables/variable[@name = 'worth']"><xsl:sort select="." data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="normalize-space(.)" /></xsl:if></xsl:for-each>
  </xsl:variable>
  <xsl:template name="reckons">
    <xsl:variable name="kinds-of" select="$seen-pack/*[@name = $tricked/@variable]" />
    <xsl:text>
	// How many tricks these should take, as a player reckons it to bid: the high ones of
	// each </xsl:text><xsl:value-of select="$trick-by" /><xsl:text> that are guarded</xsl:text><xsl:if test="$tricked/trumps">, the trumps past three, and what a trump could ruff</xsl:if><xsl:text>.
	float Pile::tricks() const
	{
		constexpr int ace = </xsl:text><xsl:value-of select="$top-worth" /><xsl:text>;
		float total = 0;
</xsl:text>
    <xsl:if test="$tricked/trumps">&#9;&#9;float shortOf = 0;&#10;&#9;&#9;int spare = 0;&#10;</xsl:if>
    <xsl:value-of select="concat('&#9;&#9;for (int ', $trick-by, ' = 1; ', $trick-by, ' &lt;= ', normalize-space($kinds-of), '; ++', $trick-by, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const auto count = std::ranges::count(has, ', $trick-by, ', &amp;', $held-type, '::', $trick-by, ');&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const auto holds = [&amp;](int worth) { return std::ranges::any_of(has, [&amp;](const ', $held-type, '* ', $held-one, ') { return ', $held-one, '-&gt;', $trick-by, ' == ', $trick-by, ' &amp;&amp; ', $held-one, '-&gt;worth == worth; }); };&#10;')" />
    <xsl:text>			const bool hasAce = holds(ace);
			const bool hasKing = holds(ace - 1) &amp;&amp; count &gt; 1;
			const bool hasQueen = holds(ace - 2) &amp;&amp; count &gt; 2;
</xsl:text>
    <xsl:if test="$tricked/trumps">
      <xsl:text>			if (</xsl:text><xsl:value-of select="$trick-by" /><xsl:text> == Trick::trumps)
			{
				const int high = hasAce + hasKing + hasQueen;
				total += static_cast&lt;float&gt;(high + std::max(static_cast&lt;int&gt;(count) - 3, 0));
				spare = static_cast&lt;int&gt;(count) - high;
				continue;
			}
			if (count &lt; 2) { shortOf += count == 0 ? 1.0f : 0.5f; }
</xsl:text>
    </xsl:if>
    <xsl:text>			if (hasAce) { total += 1; }
			if (hasKing) { total += count &gt; 5 ? 0.5f : 1.0f; }
			if (hasQueen &amp;&amp; (hasAce || hasKing)) { total += 0.5f; }
		}
		return std::round(total</xsl:text><xsl:if test="$tricked/trumps"> + std::min(shortOf, static_cast&lt;float&gt;(spare))</xsl:if><xsl:text>);
	}
</xsl:text>
  </xsl:template>

  <xsl:variable name="trick-points"><xsl:for-each select="$trick/holds/counts[@variable != 'worth']"><xsl:call-template name="held-number"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:for-each></xsl:variable>
  <xsl:template name="harms"><xsl:if test="$trick-points != ''">harm</xsl:if><xsl:if test="$trick-points = ''"><xsl:value-of select="concat('&amp;', $held-type, '::worth')" /></xsl:if></xsl:template>

  <!-- the player who leads the first trick -->
  <xsl:variable name="opening" select="//pass[@member = concat($trick/@name, '.opener')]" />
  <xsl:template name="opener-names"><xsl:if test="$opening"><xsl:value-of select="concat('&#9;&#9;', $owner-type, '* opener() const;&#10;')" /></xsl:if></xsl:template>
  <xsl:template name="opener-function">
    <xsl:if test="$opening">
      <xsl:text>
	// Whoever holds what leads the first trick.
	</xsl:text><xsl:value-of select="$owner-type" /><xsl:text>* Game::opener() const
	{
		const auto found = std::ranges::find_if(players, [](const </xsl:text><xsl:value-of select="concat($owner-type, '* ', $owner-one)" /><xsl:text>)
		{
			return std::ranges::any_of(</xsl:text><xsl:value-of select="$owner-one" /><xsl:text>-&gt;own-&gt;has, [](const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ') { return Trick::opens(*', $held-one)" /><xsl:text>); });
		});
		return found == players.end() ? nullptr : *found;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- how the computer chooses what to lay -->
  <xsl:template name="trick-think-names">
    <xsl:variable name="all" select="concat('(const std::vector&lt;', $held-type, '*&gt;&amp; fits')" />
    <xsl:if test="$winning and $ducking"><xsl:value-of select="concat('&#9;&#9;bool ducks(const ', $owner-type, '&amp; ', $owner-one, ') const;&#10;')" /></xsl:if>
    <xsl:if test="$winning"><xsl:value-of select="concat('&#9;&#9;', $held-type, '* toWin', $all, ', const ', $owner-type, '&amp; ', $owner-one, ') const;&#10;')" /></xsl:if>
    <xsl:if test="$ducking"><xsl:value-of select="concat('&#9;&#9;', $held-type, '* toDuck', $all, ') const;&#10;')" /></xsl:if>
  </xsl:template>
  <xsl:template name="trick-thinking">
    <xsl:variable name="field"><xsl:apply-templates select="$trick" mode="field" /></xsl:variable>
    <xsl:variable name="all" select="concat('(const std::vector&lt;', $held-type, '*&gt;&amp; fits')" />
    <xsl:variable name="card" select="concat('const ', $held-type, '* ', $held-one)" />
    <xsl:variable name="last" select="concat($field, '.held() == ', count($owners/member) - 1)" />
    <xsl:if test="$trick-points != ''"><xsl:value-of select="concat('&#10;&#9;// How much it wants to be rid of one.&#10;&#9;static float harm(', $card, ') { return 100 * ', $held-one, '-&gt;', $trick-points, ' + static_cast&lt;float&gt;(', $held-one, '-&gt;worth); }&#10;')" /></xsl:if>
    <xsl:text>
	// What it goes to: of its own that may be laid, the one it finds best.
	std::pair&lt;Pile*, int&gt; Game::choose(const Hand&amp; hand)
	{
		const auto&amp; own = hand.own-&gt;has;
</xsl:text>
    <xsl:if test="$selecting">
      <xsl:value-of select="concat('&#9;&#9;std::vector&lt;', $held-type, '*&gt; left;&#10;&#9;&#9;std::ranges::copy_if(own, std::back_inserter(left), [](', $card, ') { return !', $held-one, '-&gt;selected; });&#10;')" />
      <xsl:text>		if (hand.own-&gt;selecting &amp;&amp; hand.own-&gt;selected() &lt; Pile::mostSelected &amp;&amp; !left.empty())
		{
			return { hand.own, static_cast&lt;int&gt;(std::ranges::find(own, *std::ranges::max_element(left, {}, </xsl:text><xsl:call-template name="harms" /><xsl:text>)) - own.begin()) }; // to give away
		}
</xsl:text>
    </xsl:if>
    <xsl:text>		std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt; fits;
		for (</xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one)" /><xsl:text> : own)
		{
			if (</xsl:text><xsl:value-of select="concat($field, '.takes(*', $held-one, ', *hand.own)) { fits.push_back(', $held-one, '); }')" /><xsl:text>
		}
		if (fits.empty()) { return { nullptr, -1 }; }
		const </xsl:text><xsl:value-of select="$held-type" /><xsl:text>* best = </xsl:text>
    <xsl:choose>
      <xsl:when test="$winning and $ducking">ducks(hand) ? toDuck(fits) : toWin(fits, <xsl:value-of select="$owner-one" />)</xsl:when>
      <xsl:when test="$winning">toWin(fits, <xsl:value-of select="$owner-one" />)</xsl:when>
      <xsl:otherwise>toDuck(fits)</xsl:otherwise>
    </xsl:choose>
    <xsl:text>;
		return { hand.own, static_cast&lt;int&gt;(std::ranges::find(own, best) - own.begin()) };
	}
</xsl:text>
    <xsl:if test="$winning and $ducking">
      <xsl:text>
	// Whether the computer keeps that player out of tricks, and does not take them.
	bool Game::ducks(const Hand&amp; hand) const
	{
</xsl:text>
      <xsl:for-each select="$owners/member[think/@by]">
        <xsl:variable name="plays" select="$objects[@name = current()/think/@by]" />
        <xsl:value-of select="concat('&#9;&#9;if (&amp;', $owner-one, ' == &amp;')" /><xsl:apply-templates select="." mode="field" /><xsl:text>) { return </xsl:text>
        <xsl:for-each select="$plays/sprite[@name = $duckers/@name]"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:apply-templates select="$plays" mode="field" /><xsl:text>.look == </xsl:text><xsl:variable name="sprite" select="@name" /><xsl:for-each select="$plays"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each></xsl:for-each>
        <xsl:text>; }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$owners/member[think/@computer = $duckers/@name]"><xsl:value-of select="concat('&#9;&#9;if (&amp;', $owner-one, ' == &amp;')" /><xsl:apply-templates select="." mode="field" /><xsl:text>) { return true; }&#10;</xsl:text></xsl:for-each>
      <xsl:text>		return false;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$winning">
      <xsl:text>
	// To take the trick: it leads what no other can beat, lays the lowest that wins</xsl:text><xsl:if test="$owners/member/team">, but
	// not over a partner who has it</xsl:if><xsl:text>, and else its lowest</xsl:text><xsl:if test="$tricked/trumps">, a trump last</xsl:if><xsl:text>.
	</xsl:text><xsl:value-of select="concat($held-type, '* Game::toWin', $all)" /><xsl:text>, const Hand&amp; hand) const
	{
		const auto isHighest = [&amp;](</xsl:text><xsl:value-of select="$card" /><xsl:text>)
		{
			return std::ranges::none_of(</xsl:text><xsl:apply-templates select="$seen-pack" mode="field" /><xsl:text>, [&amp;](const </xsl:text><xsl:value-of select="$held-type" /><xsl:text>&amp; other)
			{
				const auto has = [&amp;other](const auto&amp; some) { return std::ranges::find(some, &amp;other) != some.end(); };
				return other.</xsl:text><xsl:value-of select="concat($trick-by, ' == ', $held-one, '-&gt;', $trick-by, ' &amp;&amp; other.worth &gt; ', $held-one, '-&gt;worth &amp;&amp; !has(', $field, '.laid)')" /><xsl:text> &amp;&amp; !has(hand.own-&gt;has);
			});
		};
</xsl:text>
      <xsl:choose>
        <xsl:when test="$tricked/trumps"><xsl:value-of select="concat('&#9;&#9;', $held-type, '* const lowest = *std::ranges::min_element(fits, {}, [](', $card, ') { return ', $held-one, '-&gt;worth + (', $held-one, '-&gt;', $trick-by, ' == Trick::trumps ? 50 : 0); });&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $held-type, '* const lowest = *std::ranges::min_element(fits, {}, &amp;', $held-type, '::worth);&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat('&#9;&#9;', $held-type, '* best = nullptr;&#10;')" />
      <xsl:text>		if (</xsl:text><xsl:value-of select="$field" /><xsl:text>.has.empty())
		{
			for (</xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one)" /><xsl:text> : fits)
			{
				if (isHighest(</xsl:text><xsl:value-of select="$held-one" /><xsl:text>) &amp;&amp; (!best || </xsl:text><xsl:value-of select="$held-one" /><xsl:text>-&gt;worth &gt; best-&gt;worth)) { best = </xsl:text><xsl:value-of select="$held-one" /><xsl:text>; }
			}
			return best ? best : lowest;
		}
		const </xsl:text><xsl:value-of select="concat($held-type, '* const winning = ', $field)" /><xsl:text>.winning();
</xsl:text>
      <xsl:if test="$owners/member/team">
        <xsl:text>		const bool sure = </xsl:text><xsl:value-of select="$last" /><xsl:text> || isHighest(winning)</xsl:text><xsl:if test="$tricked/trumps"><xsl:value-of select="concat(' || winning-&gt;', $trick-by, ' == Trick::trumps')" /></xsl:if><xsl:text>;
		if (sure &amp;&amp; players[static_cast&lt;std::size_t&gt;(winning-&gt;by - 1)]-&gt;team == hand.team) { return lowest; }
</xsl:text>
      </xsl:if>
      <xsl:text>		for (</xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one)" /><xsl:text> : fits)
		{
			if (Trick::beats(*</xsl:text><xsl:value-of select="$held-one" /><xsl:text>, *winning) &amp;&amp; (!best || </xsl:text><xsl:value-of select="$held-one" /><xsl:text>-&gt;worth &lt; best-&gt;worth)) { best = </xsl:text><xsl:value-of select="$held-one" /><xsl:text>; }
		}
		return best ? best : lowest;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$ducking">
      <xsl:text>
	// To keep out of it: it leads its lowest, lays the highest that does not win, and where
	// it need not follow gets rid of its </xsl:text><xsl:if test="$trick-points != ''">worst</xsl:if><xsl:if test="$trick-points = ''">highest</xsl:if><xsl:text>.
	</xsl:text><xsl:value-of select="concat($held-type, '* Game::toDuck', $all)" /><xsl:text>) const
	{
</xsl:text>
      <xsl:variable name="harms"><xsl:call-template name="harms" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;if (', $field, '.has.empty()) { return *std::ranges::min_element(fits, {}, ', $harms, '); }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (fits.front()-&gt;', $trick-by, ' != ', $field, '.has.front()-&gt;', $trick-by, ') { return *std::ranges::max_element(fits, {}, ', $harms, '); }&#10;')" />
      <xsl:text>		</xsl:text><xsl:value-of select="$held-type" /><xsl:text>* best = nullptr;
		for (</xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one)" /><xsl:text> : fits)
		{
			if (</xsl:text><xsl:value-of select="concat($held-one, '-&gt;worth &lt; ', $field, '.winning()-&gt;worth &amp;&amp; (!best || ', $held-one, '-&gt;worth &gt; best-&gt;worth)) { best = ', $held-one)" /><xsl:text>; }
		}
		if (best) { return best; }
		return </xsl:text><xsl:value-of select="concat($last, ' ? *std::ranges::max_element(fits, {}, &amp;', $held-type, '::worth) : *std::ranges::min_element(fits, {}, &amp;', $held-type, '::worth)')" /><xsl:text>;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
