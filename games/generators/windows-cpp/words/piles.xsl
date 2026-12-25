<?xml version="1.0" encoding="UTF-8"?>
<!-- piles.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- What <holds> a class and has a place shows what it holds there: each on from the
     one under it by its <spread>, kept in the <order> it says. The piles are drawn after
     everything else of their screen, and have a function each of the game for what is
     done with them, as each tells that the lists are to be made again. Those that no one
     sees are in holders.xsl. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="seen-holders" select="$holders[position]" />
  <xsl:variable name="seen-pack" select="$kinds[self::group][@class = $seen-holders[1]/holds/@class]" />
  <xsl:variable name="held-type"><xsl:apply-templates select="$seen-pack[1]" mode="type" /></xsl:variable>
  <xsl:variable name="held-one"><xsl:apply-templates select="$seen-pack[1]" mode="one" /></xsl:variable>

  <xsl:variable name="seen-shuffled" select="//order[random][@group = $seen-holders/@name]" />
  <xsl:variable name="fan-whole"><xsl:for-each select="$seen-holders/holds/spread/most"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template></xsl:for-each></xsl:variable>
  <xsl:variable name="fan-type" select="concat(substring('int', 1, 3 * ($fan-whole != '')), substring('float', 1, 5 * ($fan-whole = '')))" />
  <xsl:variable name="fan-number" select="concat(substring('static_cast&lt;int&gt;(*pile.fan)', 1, 27 * ($fan-whole = '')), substring('*pile.fan', 1, 9 * ($fan-whole != '')))" />
  <xsl:key name="seen-holder" match="objects/*[holds][position]" use="@name" />
  <xsl:key name="pack-in-rows" match="objects/group[columns or rows][not(holds)]" use="@name" />
  <xsl:variable name="counting" select="$seen-holders/holds/counts" />
  <!-- read of what is on top: player.top.worth -->
  <xsl:variable name="topped" select="$seen-holders and (//condition[starts-with(@variable, 'top.')][@object = $seen-holders/@name] or //*[not(*)][contains(., '.top.')][substring-before(normalize-space(.), '.') = $seen-holders/@name])" />
  <!-- the same send, but shown as it says; and what is turned over where it lies -->
  <xsl:variable name="sent-as" select="//send[@sprite]" />
  <xsl:variable name="turned-over" select="//become[@object = $seen-holders/@name][not(@from)]" />
  <!-- all of the pack sent, wherever they lie -->
  <xsl:variable name="collected" select="//send[not(parent::starts)][all][@from = $seen-pack/@name]" />
  <xsl:variable name="shown-look" select="concat(substring('look', 1, 4 * boolean($sent-as)), substring('into.shows', 1, 10 * not($sent-as)))" />
  <xsl:variable name="narrowed" select="$seen-holders/holds/spread/width" />
  <xsl:variable name="pile-groups" select="$seen-holders[self::group]" />

  <xsl:template match="object[holds][position]" mode="knows" priority="2" />
  <xsl:template match="objects/*[position]/holds" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="$holders[not(position)]">of what is seen, beside those no one sees</xsl:when>
      <xsl:when test="count($seen-pack) != 1 or $holders/holds/@class != $seen-pack/@class">of no pack, or of several</xsl:when>
      <xsl:when test="*[not(self::spread or self::order or self::counts[not(*) or atmost and not(*[2])] or self::accepts or self::carry or self::top or self::picked or self::lift or self::trick or self::selecting or self::score)] or parent::group[not(columns or rows)]">of more than what lies there</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="objects/*[position]/holds/@class | objects/*[position]/holds/spread | holds/lift | holds/spread/@sprite | holds/spread/most | holds/spread/width | holds/counts/atmost | objects/*[position]/holds/@sprite | holds/spread/x | holds/spread/y | holds/order | holds/order/by | holds/order/by/@variable | holds/counts | holds/counts/@variable" mode="knows" priority="2" />
  <xsl:template match="holds/order[by[not(@variable = //group//variables/variable/@name)]]" mode="knows" priority="3">by what they do not have</xsl:template>

  <xsl:template match="objects/*[holds][position]" mode="type" priority="3">Pile</xsl:template>
  <xsl:template match="objects/*[holds][position]" mode="record" priority="3" />

  <!-- game.h -->
  <xsl:template name="pile-record">
    <xsl:if test="$seen-holders">
      <xsl:text>
</xsl:text>
      <xsl:if test="$hands or $owners or $accepting or $counting/atmost">
        <xsl:value-of select="concat('&#9;inline bool isUp(const ', $held-type, '&amp; ', $held-one, ') { return ', $held-one, '.look == ', $held-type, '::Look::')" /><xsl:call-template name="capital"><xsl:with-param name="name" select="$seen-pack[1]/sprite[1]/@name" /></xsl:call-template><xsl:text>; }

</xsl:text>
      </xsl:if>
      <xsl:text>	// What lies in one place, each so far on from the one under it.
	struct Pile : Thing
	{
		std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt; has; // the last on top
</xsl:text>
      <xsl:if test="$holders/holds/spread">&#9;&#9;sf::Vector2f spread;&#10;</xsl:if>
      <xsl:for-each select="$holders/holds/spread[@sprite][1]"><xsl:value-of select="concat('&#9;&#9;std::optional&lt;sf::Vector2f&gt; closer; // the same after one that shows its ', @sprite, '&#10;')" /></xsl:for-each>
      <xsl:if test="$holders/holds/spread/most"><xsl:text>&#9;&#9;const </xsl:text><xsl:value-of select="$fan-type" /><xsl:text>* fan = nullptr; // only so many on top are spread, the others lie under them&#10;</xsl:text></xsl:if>
      <xsl:if test="$narrowed">&#9;&#9;float room = 0; // they are nearer to each other than that where it would be wider, if it is not 0&#10;</xsl:if>
      <xsl:if test="$holders/holds/lift">&#9;&#9;float lift = 0; // the one pointed at is so much higher&#10;</xsl:if>
      <xsl:call-template name="selecting-fields" />
      <xsl:call-template name="meld-fields" />
      <xsl:call-template name="score-fields" />
      <xsl:call-template name="accepts-fields" />
      <xsl:if test="$holders/holds/order"><xsl:value-of select="concat('&#9;&#9;bool (*before)(const ', $held-type, '&amp;, const ', $held-type, '&amp;) = nullptr; // the order it keeps them in&#10;')" /></xsl:if>
      <xsl:text>
		int held() const { return static_cast&lt;int&gt;(has.size()); }
</xsl:text>
      <xsl:if test="$reckoned">&#9;&#9;float tricks() const;&#10;</xsl:if>
      <xsl:call-template name="selecting-parts" />
      <xsl:call-template name="meld-parts" />
      <xsl:call-template name="score-parts" />
      <xsl:call-template name="accepts-parts" />
      <xsl:choose>
        <xsl:when test="$counting/atmost">
          <xsl:variable name="worth" select="concat($held-one, '-&gt;worth')" />
          <xsl:variable name="most" select="normalize-space($counting/atmost)" />
          <xsl:value-of select="concat('&#10;&#9;&#9;// Of those that are face up; one with a high worth counts that while it is no more than ', $most, ' in all.&#10;&#9;&#9;int worth() const&#10;&#9;&#9;{&#10;&#9;&#9;&#9;int sum = 0;&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;for (const ', $held-type, '* ', $held-one, ' : has)&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;if (isUp(*', $held-one, ')) { sum += ', $worth, '; }&#10;&#9;&#9;&#9;}&#10;')" />
          <xsl:if test="$seen-pack/variables/variable/@name = 'high'">
            <xsl:value-of select="concat('&#9;&#9;&#9;for (const ', $held-type, '* ', $held-one, ' : has)&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;const int more = ', $held-one, '-&gt;high - ', $worth, ';&#10;&#9;&#9;&#9;&#9;if (isUp(*', $held-one, ') &amp;&amp; more &gt; 0 &amp;&amp; sum + more &lt;= ', $most, ') { sum += more; }&#10;&#9;&#9;&#9;}&#10;')" />
          </xsl:if>
          <xsl:text>&#9;&#9;&#9;return sum;&#10;&#9;&#9;}&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
      <xsl:for-each select="$holders/holds/counts[1]">
        <xsl:text>&#9;&#9;float </xsl:text><xsl:value-of select="concat(substring('points', 1, 6 * boolean($trick)), substring('worth', 1, 5 * not($trick)))" /><xsl:text>() const { return std::accumulate(has.begin(), has.end(), 0.0f, [](float sum, const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ') { return sum + static_cast&lt;float&gt;(', $held-one, '-&gt;')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template><xsl:text>); }); }&#10;</xsl:text>
      </xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$topped">
        <xsl:text>
		// The one on top; of none, its numbers are all 0.
		const </xsl:text><xsl:value-of select="$held-type" /><xsl:text>&amp; top() const
		{
			static const </xsl:text><xsl:value-of select="$held-type" /><xsl:text> none;
			return has.empty() ? none : *has.back();
		}
</xsl:text>
      </xsl:if>
      <xsl:text>	};
</xsl:text>
      <xsl:call-template name="trick-record" />
      <xsl:if test="$by-hand/@into = $pile-groups/@name or //send/fits">
        <xsl:text>
	// The first of some piles that takes what is to be laid, or none.
	template &lt;typename Piles&gt;
	Pile* takerOf(Piles&amp; piles, const std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt;&amp; laid)
	{
		const auto taker = std::ranges::find_if(piles, [&amp;laid](const Pile&amp; pile) { return pile.takes(laid); });
		return taker == piles.end() ? nullptr : &amp;*taker;
	}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="pile-names">
    <xsl:if test="$seen-holders">
      <xsl:text>&#9;&#9;void dealOut();&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;void lay(const std::vector&lt;', $held-type, '*&gt;&amp; sent, Pile&amp; into', substring(concat(', std::optional&lt;', $held-type, '::Look&gt; look = {}'), 1, 200 * boolean($sent-as)), ');&#10;&#9;&#9;void layOut(Pile&amp; pile);&#10;')" />
      <xsl:call-template name="pattern-names" />
      <xsl:call-template name="meld-names" />
      <xsl:if test="//send[not(parent::starts)] or $owners">&#9;&#9;bool send(Pile&amp; from, Pile&amp; into, int number<xsl:if test="$sent-as">, std::optional&lt;<xsl:value-of select="$held-type" />::Look&gt; look = {}</xsl:if>);&#10;</xsl:if>
      <xsl:if test="$collected">&#9;&#9;void collect(Pile&amp; into);&#10;</xsl:if>
      <xsl:if test="$turned-over"><xsl:value-of select="concat('&#9;&#9;void turn(Pile&amp; pile, ', $held-type, '::Look look);&#10;')" /></xsl:if>
      <xsl:if test="$holders/holds/top">&#9;&#9;void turnTop(Pile&amp; pile);&#10;</xsl:if>
      <xsl:if test="$seen-shuffled">&#9;&#9;void shuffle(Pile&amp; pile);&#10;</xsl:if>
      <xsl:if test="//distribute[@into = $pile-groups/@name]">&#9;&#9;template &lt;typename Piles&gt;&#10;&#9;&#9;void deal(Pile&amp; from, Piles&amp; onto, int number<xsl:if test="//distribute/more">, int more = 0</xsl:if>);&#10;</xsl:if>
      <xsl:if test="//send/fits">&#9;&#9;template &lt;typename From, typename Into&gt;&#10;&#9;&#9;bool sendFitting(From&amp; from, Into&amp; into);&#10;</xsl:if>
      <xsl:call-template name="hand-names" />
      <xsl:call-template name="owner-names" />
    </xsl:if>
  </xsl:template>
  <xsl:template name="pile-fields">
    <xsl:if test="$pile-groups">&#9;&#9;std::vector&lt;Pile*&gt; piles; // what they hold is drawn in this order&#10;</xsl:if>
    <xsl:if test="$seen-holders and not($pile-groups)">
      <xsl:value-of select="concat('&#9;&#9;const std::array&lt;Pile*, ', count($seen-holders), '&gt; piles{ ')" />
      <xsl:for-each select="$seen-holders"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each>
      <xsl:text> }; // what they hold is drawn in this order&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- where it is, and how things lie there -->
  <xsl:template match="object[holds][position][not(sprite)]" mode="create" priority="3">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:apply-templates select="." mode="put-in-place" />
    <xsl:apply-templates select="." mode="pile-rules"><xsl:with-param name="thing" select="$field" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template name="kept-by">
    <xsl:param name="of" />
    <xsl:if test="by[2]">std::tie(</xsl:if>
    <xsl:for-each select="by"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="$of" />.<xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:for-each>
    <xsl:if test="by[2]">)</xsl:if>
  </xsl:template>
  <xsl:template match="objects/*[holds][position]" mode="new-game" priority="3" />
  <xsl:template match="member[../@class = //object[holds][position]/holds/@class]" mode="put-in-place" priority="1" />

  <!-- send(rolled, used, 2) -->
  <!-- turn(dealer, Card::Look::Face); -->
  <xsl:template match="become[key('seen-holder', @object)]" mode="knows" priority="3"><xsl:if test="@from or not(@sprite = $seen-pack/sprite/@name)">of a look what lies there does not have</xsl:if></xsl:template>
  <xsl:template match="become[key('seen-holder', @object)]" mode="statement" priority="3">
    <xsl:text>turn(</xsl:text><xsl:apply-templates select="$seen-holders[@name = current()/@object]" mode="field" /><xsl:value-of select="concat(', ', $held-type, '::Look::')" /><xsl:call-template name="capital"><xsl:with-param name="name" select="@sprite" /></xsl:call-template><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="send[//objects/*[holds][position]]" mode="refusable" priority="2">
    <xsl:param name="thing" />
    <xsl:variable name="from"><xsl:apply-templates select="$holders[@name = current()/@from]" mode="field" /></xsl:variable>
    <xsl:value-of select="concat('send(', $from, ', ')" /><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /><xsl:text>, </xsl:text>
    <xsl:choose>
      <xsl:when test="all"><xsl:value-of select="concat($from, '.held()')" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="@sprite"><xsl:value-of select="concat(', ', $held-type, '::Look::')" /><xsl:call-template name="capital"><xsl:with-param name="name" select="@sprite" /></xsl:call-template></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <!-- collect(stock); -->
  <xsl:template match="send[all][key('pack-in-rows', @from)][key('seen-holder', @into)][not(parent::starts)]" mode="refusable" priority="4" />
  <xsl:template match="send[all][key('pack-in-rows', @from)][key('seen-holder', @into)][not(parent::starts)]" mode="statement" priority="4"><xsl:text>collect(</xsl:text><xsl:apply-templates select="$seen-holders[@name = current()/@into]" mode="field" /><xsl:text>);</xsl:text></xsl:template>
  <!-- lay({ &dice1, &dice2 }, used); the first on top -->
  <xsl:template match="send[fits]" mode="refusable" priority="3">
    <xsl:text>sendFitting(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@from]" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /><xsl:text>)</xsl:text>
  </xsl:template>
  <!-- lay(allOf(cards), stock); of a pack in rows, that is shuffled then -->
  <xsl:template match="starts/send[@from = //group[columns or rows]/@name][//objects/*[holds][position]]" mode="statement" priority="4">
    <xsl:text>lay(allOf(</xsl:text><xsl:apply-templates select="$packs[@name = current()/@from]" mode="field" /><xsl:text>), </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /><xsl:text>);</xsl:text>
  </xsl:template>
  <!-- deal(stock, columns, 1, 1); -->
  <xsl:template match="distribute" mode="knows">
    <xsl:choose>
      <xsl:when test="@*[not(name() = 'from' or name() = 'into')] or *[not(self::more)] or not(@from = $holders/@name)">of more than so many each</xsl:when>
      <xsl:when test="not(@into = ($seen-holders | $owners)/@name) or more and not(@into = $pile-groups/@name)">into what is no pile</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="distribute/@from | distribute/@into | distribute/more | send/fits" mode="knows" />
  <xsl:template match="distribute" mode="statement">
    <xsl:text>deal(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@from]" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" />
    <xsl:value-of select="concat(', ', normalize-space(text()))" /><xsl:for-each select="more"><xsl:value-of select="concat(', ', normalize-space(.))" /></xsl:for-each><xsl:text>);</xsl:text>
  </xsl:template>
  <!-- dealToAll(stock, 13); -->
  <xsl:template match="distribute[key('players-that-own', @into)]" mode="statement" priority="3">
    <xsl:text>dealToAll(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@from]" mode="field" /><xsl:value-of select="concat(', ', normalize-space(text()), ');')" />
  </xsl:template>
  <!-- send(stock, mine, 7); -->
  <xsl:template match="distribute[key('seen-holder', @into)[self::object]]" mode="statement" priority="2">
    <xsl:text>send(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@from]" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /><xsl:value-of select="concat(', ', normalize-space(text()), ');')" />
  </xsl:template>
  <xsl:template match="starts/send[key('seen-holder', @from)]" mode="statement" priority="5"><xsl:apply-templates select="." mode="refusable" /><xsl:text>;</xsl:text></xsl:template>
  <xsl:template match="starts/send[//objects/*[holds][position]]" mode="statement" priority="3">
    <xsl:variable name="into"><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /></xsl:variable>
    <xsl:text>lay({ </xsl:text>
    <xsl:for-each select="$packs[@name = current()/@from]/member">
      <xsl:sort select="position()" data-type="number" order="descending" />
      <xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" />
    </xsl:for-each>
    <xsl:value-of select="concat(' }, ', $into, ');')" />
  </xsl:template>

  <xsl:template match="order[random][//objects/*[holds][position]]" mode="statement" priority="2"><xsl:text>shuffle(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@group]" mode="field" /><xsl:text>);</xsl:text></xsl:template>

  <!-- piles = { &amp;stock, &amp;waste }; addAll(piles, columns); -->
  <xsl:template name="fill-piles">
    <xsl:if test="$pile-groups">
      <xsl:for-each select="$seen-holders">
        <xsl:choose>
          <xsl:when test="self::group"><xsl:text>&#9;&#9;add(piles, </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>);&#10;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>&#9;&#9;piles.push_back(&amp;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>);&#10;</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <xsl:template name="pile-functions">
    <xsl:if test="$seen-holders">
      <xsl:text>
	// What lies where as a game begins.
	void Game::dealOut()
	{
		for (Pile* pile : piles) { pile-&gt;has.clear();</xsl:text><xsl:call-template name="no-deadwood" /><xsl:text> }
</xsl:text>
      <xsl:if test="$hands"><xsl:for-each select="$hands"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.held.clear();&#10;</xsl:text></xsl:for-each></xsl:if>
      <xsl:for-each select="$trick"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.laid.clear();&#10;</xsl:text></xsl:for-each>
      <xsl:call-template name="owners-own" />
      <xsl:for-each select="$dealt/*"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="$hands"><xsl:text>&#9;&#9;pointAt(*piles.front());&#10;</xsl:text></xsl:for-each>
      <xsl:call-template name="owners-begin" />
      <xsl:text>	}

	// These onto a pile, one after the other.
	void Game::lay(const std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt;&amp; sent, Pile&amp; into</xsl:text><xsl:if test="$sent-as">, std::optional&lt;<xsl:value-of select="$held-type" />::Look&gt; look</xsl:if><xsl:text>)
	{
</xsl:text>
      <xsl:choose>
        <xsl:when test="$holders/holds/order">
          <xsl:text>		for (</xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one)" /><xsl:text> : sent)
		{
			const auto after = [&amp;](const </xsl:text><xsl:value-of select="$held-type" /><xsl:text>* each) { return </xsl:text><xsl:if test="$seen-holders[not(holds/order)]">into.before &amp;&amp; </xsl:if><xsl:value-of select="concat('into.before(*', $held-one, ', *each); };&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;into.has.insert(std::ranges::find_if(into.has, after), ', $held-one, ');&#10;')" />
          <xsl:text>		}
</xsl:text>
        </xsl:when>
        <xsl:otherwise>&#9;&#9;into.has.insert(into.has.end(), sent.begin(), sent.end());&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$holders/holds/@sprite">
        <xsl:if test="$sent-as">&#9;&#9;if (!look) { look = into.shows; }&#10;</xsl:if>
        <xsl:value-of select="concat('&#9;&#9;if (', $shown-look, ')')" /><xsl:text>
		{
			for (</xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ' : sent) { become', $held-type, '(*', $held-one)" /><xsl:value-of select="concat(', *', $shown-look)" /><xsl:text>); }
		}
</xsl:text>
      </xsl:if>
      <xsl:if test="$selecting"><xsl:value-of select="concat('&#9;&#9;for (', $held-type, '* ', $held-one, ' : sent) { ', $held-one, '-&gt;selected = false; }&#10;')" /></xsl:if>
      <xsl:if test="$wild">&#9;&#9;into.called = 0;&#10;</xsl:if>
      <xsl:call-template name="melds-again"><xsl:with-param name="pile" select="'into'" /></xsl:call-template>
      <xsl:text>		layOut(into);
		changed = true;
	}

	// What a pile has where it lies.
	void Game::layOut(Pile&amp; pile)
	{
</xsl:text>
      <xsl:if test="$holders/holds/spread">&#9;&#9;sf::Vector2f spot = pile.position;&#10;</xsl:if>
      <xsl:if test="$narrowed">
        <xsl:text>		float nearer = 1;
		if (pile.room &gt; 0 &amp;&amp; pile.held() &gt; 1)
		{
			const float wide = pile.spread.x * static_cast&lt;float&gt;(pile.held() - 1);
			nearer = std::min(1.0f, (pile.room - pile.has.front()-&gt;size.x) / wide);
		}
</xsl:text>
      </xsl:if>
      <xsl:if test="$holders/holds/spread/most"><xsl:text>&#9;&#9;int under = pile.fan ? pile.held() - std::max(1, </xsl:text><xsl:value-of select="$fan-number" /><xsl:text>) : 0;&#10;</xsl:text></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;for (', $held-type, '* ', $held-one, ' : pile.has)&#10;')" />
      <xsl:text>		{
			</xsl:text><xsl:value-of select="$held-one" />
      <xsl:choose>
        <xsl:when test="$holders/holds/spread">
          <xsl:text>-&gt;position = spot;&#10;&#9;&#9;&#9;</xsl:text>
          <xsl:if test="$holders/holds/spread/most">if (under-- &gt; 0) { continue; }&#10;&#9;&#9;&#9;</xsl:if>
          <xsl:text>spot += </xsl:text>
          <xsl:for-each select="$holders/holds/spread[@sprite][1]"><xsl:value-of select="concat('pile.closer &amp;&amp; ', $held-one, '-&gt;look == ', $held-type, '::Look::')" /><xsl:call-template name="capital"><xsl:with-param name="name" select="@sprite" /></xsl:call-template><xsl:text> ? *pile.closer : </xsl:text></xsl:for-each>
          <xsl:if test="$narrowed">sf::Vector2f{ pile.spread.x * nearer, pile.spread.y };&#10;</xsl:if>
          <xsl:if test="not($narrowed)">pile.spread;&#10;</xsl:if>
        </xsl:when>
        <xsl:otherwise>-&gt;position = pile.position;&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$selecting"><xsl:value-of select="concat('&#9;&#9;&#9;if (', $held-one, '-&gt;selected) { ', $held-one, '-&gt;position.y -= Pile::selectedLift; }&#10;')" /></xsl:if>
      <xsl:text>		}
	}
</xsl:text>
      <xsl:call-template name="pattern-functions" />
      <xsl:call-template name="meld-functions" />
      <xsl:call-template name="score-functions" />
      <xsl:if test="//send[not(parent::starts)] or $owners"><xsl:text>
	// So many from one pile onto another, the top one first; false when there are none.
	bool Game::send(Pile&amp; from, Pile&amp; into, int number</xsl:text><xsl:if test="$sent-as">, std::optional&lt;<xsl:value-of select="$held-type" />::Look&gt; look</xsl:if><xsl:text>)
	{
		if (from.has.empty()) { return false; }
		const auto many = from.has.rbegin() + std::min(number, from.held());
		const std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt; sent(from.has.rbegin(), many);
		from.has.erase(many.base(), from.has.end());
</xsl:text><xsl:if test="$holders/holds/top">&#9;&#9;turnTop(from);&#10;</xsl:if><xsl:call-template name="melds-again"><xsl:with-param name="pile" select="'from'" /></xsl:call-template><xsl:text>		layOut(from);
		lay(sent, into</xsl:text><xsl:if test="$sent-as">, look</xsl:if><xsl:text>);
		return true;
	}
</xsl:text></xsl:if>
      <xsl:if test="$collected">
        <xsl:text>
	// All there are, wherever they lie, onto a pile.
	void Game::collect(Pile&amp; into)
	{
		for (Pile* pile : piles) { pile-&gt;has.clear();</xsl:text><xsl:call-template name="no-deadwood" /><xsl:text> }
</xsl:text>
        <xsl:for-each select="$trick"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.laid.clear();&#10;</xsl:text></xsl:for-each>
        <xsl:for-each select="$hands"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.held.clear();&#10;</xsl:text></xsl:for-each>
        <xsl:if test="$owners"><xsl:value-of select="concat('&#9;&#9;for (', $owner-type, '* ', $owner-one, ' : players) { ', $owner-one, '-&gt;at = ', $owner-one, '-&gt;on == ', $owner-one, '-&gt;own ? 0 : -1; } // at the first of its own that comes&#10;')" /></xsl:if>
        <xsl:text>		lay(allOf(</xsl:text><xsl:apply-templates select="$seen-pack" mode="field" /><xsl:text>), into);
	}
</xsl:text>
      </xsl:if>
      <xsl:if test="$turned-over">
        <xsl:text>
	// All that lies there shows that.
	void Game::turn(Pile&amp; pile, </xsl:text><xsl:value-of select="$held-type" /><xsl:text>::Look look)
	{
		for (</xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ' : pile.has) { become', $held-type, '(*', $held-one)" /><xsl:text>, look); }
		layOut(pile);
	}
</xsl:text>
      </xsl:if>
      <xsl:if test="$holders/holds/top"><xsl:text>
	// What comes to the top of some piles is turned.
	void Game::turnTop(Pile&amp; pile)
	{
		if (!pile.turns || pile.has.empty()) { return; }
</xsl:text><xsl:value-of select="concat('&#9;&#9;become', $held-type, '(*pile.has.back(), *pile.turns);&#10;')" /><xsl:text>	}
</xsl:text></xsl:if>
      <xsl:if test="$seen-shuffled"><xsl:text>
	// Puts what lies there in any order.
	void Game::shuffle(Pile&amp; pile)
	{
		for (std::size_t i = pile.has.size(); i &gt; 1; --i)
		{
			const auto other = static_cast&lt;std::size_t&gt;(between(0, static_cast&lt;float&gt;(i)));
			std::swap(pile.has[i - 1], pile.has[std::min(i - 1, other)]);
		}
		layOut(pile);
	}
</xsl:text></xsl:if>
      <xsl:if test="//distribute[@into = $pile-groups/@name]"><xsl:text>
	// So many to each of some, one a round</xsl:text><xsl:if test="//distribute/more">, and to each so many more than to the one before</xsl:if><xsl:text>.
	template &lt;typename Piles&gt;
	void Game::deal(Pile&amp; from, Piles&amp; onto, int number</xsl:text><xsl:if test="//distribute/more">, int more</xsl:if><xsl:text>)
	{
</xsl:text>
      <xsl:choose>
        <xsl:when test="//distribute/more"><xsl:text>		const int most = number + more * (static_cast&lt;int&gt;(onto.size()) - 1);
		for (int round = 0; round &lt; most; ++round)
		{
			int wanted = number;
			for (Pile&amp; pile : onto)
			{
				if (round &lt; wanted) { send(from, pile, 1); }
				wanted += more;
			}
		}
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>		for (int round = 0; round &lt; number; ++round)
		{
			for (Pile&amp; pile : onto) { send(from, pile, 1); }
		}
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$holders/holds/top">&#9;&#9;for (Pile&amp; pile : onto) { turnTop(pile); }&#10;</xsl:if>
      <xsl:text>	}
</xsl:text></xsl:if>
      <xsl:if test="//send/fits"><xsl:text>
	// The first that lies face up on top of one of these and may go on one of those,
	// onto that; false when there is none.
	template &lt;typename From, typename Into&gt;
	bool Game::sendFitting(From&amp; from, Into&amp; into)
	{
		for (Pile&amp; pile : from)
		{
			if (pile.has.empty() || !isUp(*pile.has.back())) { continue; }
			if (Pile* taker = takerOf(into, { pile.has.back() })) { return send(pile, *taker, 1); }
		}
		return false;
	}
</xsl:text></xsl:if>
      <xsl:call-template name="hand-functions" />
      <xsl:call-template name="owner-functions" />
      <xsl:call-template name="trick-functions" />
    </xsl:if>
  </xsl:template>

  <!-- in listThings(), after the other things of their screen -->
  <xsl:template name="pile-things">
    <xsl:param name="list" />
    <xsl:variable name="state" select="." />
    <xsl:if test="$seen-holders/ancestor::state[generate-id() = generate-id(current())]">
      <xsl:value-of select="concat('&#9;&#9;for (const Pile* pile : piles) { ', $list, '.insert(', $list, '.end(), pile-&gt;has.begin(), pile-&gt;has.end()); }&#10;')" />
      <xsl:for-each select="$hands[generate-id(ancestor::state) = generate-id($state)]">
        <xsl:variable name="hand"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $list, '.insert(', $list, '.end(), ', $hand, '.held.begin(), ', $hand, '.held.end());&#10;&#9;&#9;', $list, '.push_back(&amp;', $hand, ');&#10;')" />
      </xsl:for-each>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
