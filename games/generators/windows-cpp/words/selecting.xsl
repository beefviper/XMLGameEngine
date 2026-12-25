<?xml version="1.0" encoding="UTF-8"?>
<!-- selecting.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- A pile some of which may be <selecting>: <select /> marks what a player points at, or
     no longer, so many at the most, and what is marked lies so much higher until it goes
     elsewhere. <send> with <selected /> sends just those. A pile that only selects while it
     shows one look has no looks but whether it does, as prepare.xsl writes it:
     <selects object="mine">true</selects>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="selecting" select="$seen-holders/holds/selecting" />

  <xsl:template match="holds/selecting" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not($owners) or not($owned/holds/selecting)">of what no player owns</xsl:when>
      <xsl:when test="@from and not(@now)">while it shows a look that is seen</xsl:when>
      <xsl:when test="$selecting[normalize-space(most) != normalize-space(current()/most) or normalize-space(lift) != normalize-space(current()/lift)]">of more in one than in another</xsl:when>
      <xsl:when test="$winning or $card-thinking and not($trick)">by a computer that does not keep out of tricks</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="selecting/@* | selecting/most | selecting/lift | selects | selects/@object" mode="knows" priority="2" />
  <xsl:template match="select" mode="knows"><xsl:if test="not($selecting and ancestor::action and ancestor::group[count(. | $owners) = count($owners)])">of what no player points at</xsl:if></xsl:template>
  <xsl:template match="send/selected" mode="knows" />
  <xsl:template match="send[selected]" mode="knows" priority="2">
    <xsl:if test="@object or @sprite or *[2] or not(@from = $selecting/../../@name) or not(@into = $seen-holders/@name)">of more than what is selected</xsl:if>
  </xsl:template>

  <xsl:template match="selects" mode="statement"><xsl:apply-templates select="$seen-holders[@name = current()/@object]" mode="field" /><xsl:value-of select="concat('.selecting = ', ., ';')" /></xsl:template>
  <xsl:template match="select" mode="refusable"><xsl:param name="thing" /><xsl:value-of select="concat('select(', $thing, ')')" /></xsl:template>
  <xsl:template match="select" mode="statement"><xsl:param name="thing" /><xsl:value-of select="concat('select(', $thing, ');')" /></xsl:template>
  <xsl:template match="send[selected]" mode="refusable" priority="5" />
  <xsl:template match="send[selected]" mode="statement" priority="5">
    <xsl:text>sendSelected(</xsl:text><xsl:apply-templates select="$seen-holders[@name = current()/@from]" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="$seen-holders[@name = current()/@into]" mode="field" /><xsl:text>);</xsl:text>
  </xsl:template>

  <!-- in the record of what is selected, and of the pile -->
  <xsl:template name="selected-field"><xsl:if test="$selecting and count(. | $seen-pack) = count($seen-pack)">&#9;&#9;bool selected = false;&#10;</xsl:if></xsl:template>
  <xsl:template name="selecting-fields">
    <xsl:for-each select="$selecting[1]">
      <xsl:text>&#9;&#9;static constexpr int mostSelected = </xsl:text><xsl:apply-templates select="most" mode="value" /><xsl:text>;&#10;&#9;&#9;static constexpr float selectedLift = </xsl:text><xsl:apply-templates select="lift" mode="value" /><xsl:text>;&#10;&#9;&#9;bool selecting = false; // whether they may be&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="selecting-parts">
    <xsl:if test="$selecting"><xsl:value-of select="concat('&#9;&#9;int selected() const { return static_cast&lt;int&gt;(std::ranges::count_if(has, &amp;', $held-type, '::selected)); }&#10;')" /></xsl:if>
  </xsl:template>
  <!-- in dealOut() -->
  <xsl:template name="selecting-begins">
    <xsl:for-each select="$selecting[not(@from) or @now]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="../.." mode="field" /><xsl:text>.selecting = true;&#10;</xsl:text></xsl:for-each>
  </xsl:template>

  <xsl:template name="selecting-names">
    <xsl:if test="$selecting"><xsl:value-of select="concat('&#9;&#9;bool select(', $owner-type, '&amp; ', $owner-one, ');&#10;')" /></xsl:if>
    <xsl:if test="//send/selected">&#9;&#9;void sendSelected(Pile&amp; from, Pile&amp; into);&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="selecting-functions">
    <xsl:if test="$selecting">
      <xsl:text>
	// The one it points at selected, or not any longer; false when it may not be, or there
	// are enough.
	bool Game::select(Hand&amp; hand)
	{
		if (!hand.on-&gt;selecting || hand.at &lt; 0 || (hand.byMouse &amp;&amp; !hand.over)) { return false; }
		</xsl:text><xsl:value-of select="concat($held-type, '&amp; ', $held-one)" /><xsl:text> = *hand.on-&gt;has[static_cast&lt;std::size_t&gt;(hand.at)];
		if (!</xsl:text><xsl:value-of select="$held-one" /><xsl:text>.selected &amp;&amp; hand.on-&gt;selected() &gt;= Pile::mostSelected) { return false; }
		</xsl:text><xsl:value-of select="concat($held-one, '.selected = !', $held-one)" /><xsl:text>.selected;
		return true;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="//send/selected">
      <xsl:text>
	// Those selected there onto another pile.
	void Game::sendSelected(Pile&amp; from, Pile&amp; into)
	{
		std::vector&lt;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>*&gt; sent;
		std::ranges::copy_if(from.has, std::back_inserter(sent), &amp;</xsl:text><xsl:value-of select="$held-type" /><xsl:text>::selected);
		std::erase_if(from.has, [](const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one, ') { return ', $held-one)" /><xsl:text>-&gt;selected; });
		layOut(from);
		lay(sent, into);
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
