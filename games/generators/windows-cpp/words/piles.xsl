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

  <xsl:template match="object[holds][position]" mode="knows" priority="2" />
  <xsl:template match="object[position]/holds" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="$holders[not(position)]">of what is seen, beside those no one sees</xsl:when>
      <xsl:when test="count($seen-pack) != 1 or $holders/holds/@class != $seen-pack/@class">of no pack, or of several</xsl:when>
      <xsl:when test="*[not(self::spread or self::order or self::counts[not(*)])] or @sprite">of more than what lies there</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object[position]/holds/@class | object[position]/holds/spread[not(@*)] | holds/spread/x | holds/spread/y | holds/order | holds/order/by | holds/order/by/@variable | holds/counts | holds/counts/@variable" mode="knows" priority="2" />
  <xsl:template match="holds/order[by[not(@variable = //group//variables/variable/@name)]]" mode="knows" priority="3">by what they do not have</xsl:template>

  <xsl:template match="object[holds][position]" mode="type" priority="3">Pile</xsl:template>
  <xsl:template match="object[holds][position]" mode="record" priority="3" />

  <!-- game.h -->
  <xsl:template name="pile-record">
    <xsl:if test="$seen-holders">
      <xsl:text>
	// What lies in one place, each so far on from the one under it.
	struct Pile : Thing
	{
		std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt; has; // the last on top
</xsl:text>
      <xsl:if test="$holders/holds/spread">&#9;&#9;sf::Vector2f spread;&#10;</xsl:if>
      <xsl:if test="$holders/holds/order"><xsl:value-of select="concat('&#9;&#9;bool (*before)(const ', $held-type, '&amp;, const ', $held-type, '&amp;) = nullptr; // the order it keeps them in&#10;')" /></xsl:if>
      <xsl:text>
		int held() const { return static_cast&lt;int&gt;(has.size()); }
</xsl:text>
      <xsl:for-each select="$holders/holds/counts[1]">
        <xsl:text>&#9;&#9;float worth() const { return std::accumulate(has.begin(), has.end(), 0.0f, [](float sum, const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ') { return sum + static_cast&lt;float&gt;(', $held-one, '-&gt;')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template><xsl:text>); }); }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>	};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="pile-names">
    <xsl:if test="$seen-holders">
      <xsl:text>&#9;&#9;void dealOut();&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;void lay(const std::vector&lt;', $held-type, '*&gt;&amp; sent, Pile&amp; into);&#10;&#9;&#9;void layOut(Pile&amp; pile);&#10;')" />
      <xsl:call-template name="pattern-names" />
      <xsl:if test="//send[not(parent::starts)]">&#9;&#9;bool send(Pile&amp; from, Pile&amp; into, int count);&#10;</xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="pile-fields">
    <xsl:if test="$seen-holders">
      <xsl:value-of select="concat('&#9;&#9;const std::array&lt;Pile*, ', count($seen-holders), '&gt; piles{ ')" />
      <xsl:for-each select="$seen-holders"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each>
      <xsl:text> }; // what they hold is drawn in this order&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- where it is, and how things lie there -->
  <xsl:template match="object[holds][position]" mode="create" priority="3">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:apply-templates select="." mode="put-in-place" />
    <xsl:for-each select="holds/spread[not(@*)]">
      <xsl:value-of select="concat('&#9;&#9;', $field, '.spread = { ')" />
      <xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if><xsl:text>, </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="holds/order">
      <xsl:value-of select="concat('&#9;&#9;', $field, '.before = [](const ', $held-type, '&amp; ', $held-one, ', const ', $held-type, '&amp; next) { return ')" />
      <xsl:call-template name="kept-by"><xsl:with-param name="of" select="$held-one" /></xsl:call-template><xsl:text> &lt; </xsl:text><xsl:call-template name="kept-by"><xsl:with-param name="of" select="'next'" /></xsl:call-template>
      <xsl:text>; };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="kept-by">
    <xsl:param name="of" />
    <xsl:if test="by[2]">std::tie(</xsl:if>
    <xsl:for-each select="by"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="$of" />.<xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:for-each>
    <xsl:if test="by[2]">)</xsl:if>
  </xsl:template>
  <xsl:template match="object[holds][position]" mode="new-game" priority="3" />
  <xsl:template match="member[../@class = //object[holds][position]/holds/@class]" mode="put-in-place" priority="1" />

  <!-- send(rolled, used, 2) -->
  <xsl:template match="send[//object[holds][position]]" mode="refusable" priority="2">
    <xsl:param name="thing" />
    <xsl:variable name="from"><xsl:apply-templates select="$holders[@name = current()/@from]" mode="field" /></xsl:variable>
    <xsl:value-of select="concat('send(', $from, ', ')" /><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /><xsl:text>, </xsl:text>
    <xsl:choose>
      <xsl:when test="all"><xsl:value-of select="concat($from, '.held()')" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <!-- lay({ &dice1, &dice2 }, used); the first on top -->
  <xsl:template match="starts/send[//object[holds][position]]" mode="statement" priority="3">
    <xsl:variable name="into"><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /></xsl:variable>
    <xsl:text>lay({ </xsl:text>
    <xsl:for-each select="$packs[@name = current()/@from]/member">
      <xsl:sort select="position()" data-type="number" order="descending" />
      <xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" />
    </xsl:for-each>
    <xsl:value-of select="concat(' }, ', $into, ');')" />
  </xsl:template>

  <xsl:template name="pile-functions">
    <xsl:if test="$seen-holders">
      <xsl:text>
	// What lies where as a game begins.
	void Game::dealOut()
	{
		for (Pile* pile : piles) { pile-&gt;has.clear(); }
</xsl:text>
      <xsl:for-each select="$dealt/*"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
      <xsl:text>	}

	// These onto a pile, one after the other.
	void Game::lay(const std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt;&amp; sent, Pile&amp; into)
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
      <xsl:text>		layOut(into);
		changed = true;
	}

	// What a pile has where it lies.
	void Game::layOut(Pile&amp; pile)
	{
</xsl:text>
      <xsl:if test="$holders/holds/spread">&#9;&#9;sf::Vector2f spot = pile.position;&#10;</xsl:if>
      <xsl:value-of select="concat('&#9;&#9;for (', $held-type, '* ', $held-one, ' : pile.has)&#10;')" />
      <xsl:text>		{
			</xsl:text><xsl:value-of select="$held-one" />
      <xsl:choose>
        <xsl:when test="$holders/holds/spread">-&gt;position = spot;&#10;&#9;&#9;&#9;spot += pile.spread;&#10;</xsl:when>
        <xsl:otherwise>-&gt;position = pile.position;&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>		}
	}
</xsl:text>
      <xsl:call-template name="pattern-functions" />
      <xsl:if test="//send[not(parent::starts)]"><xsl:text>
	// So many from one pile onto another, the top one first; false when there are none.
	bool Game::send(Pile&amp; from, Pile&amp; into, int count)
	{
		if (from.has.empty()) { return false; }
		const auto many = from.has.rbegin() + std::min(count, from.held());
		const std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt; sent(from.has.rbegin(), many);
		from.has.erase(many.base(), from.has.end());
		layOut(from);
		lay(sent, into);
		return true;
	}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- in listThings(), after the other things of their screen -->
  <xsl:template name="pile-things">
    <xsl:param name="list" />
    <xsl:if test="$seen-holders/ancestor::state[generate-id() = generate-id(current())]">
      <xsl:value-of select="concat('&#9;&#9;for (const Pile* pile : piles) { ', $list, '.insert(', $list, '.end(), pile-&gt;has.begin(), pile-&gt;has.end()); }&#10;')" />
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
