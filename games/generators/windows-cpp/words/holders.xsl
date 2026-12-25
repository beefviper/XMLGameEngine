<?xml version="1.0" encoding="UTF-8"?>
<!-- holders.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- What <holds> a class is a pile: what it holds in a list, the last on top. A
     group of what is held is a pack. <send> takes them from one pile to another, the
     top one first, <order> with <random /> shuffles one, and <starts> in a state says
     what is where as a game begins (dealOut). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="holders" select="$kinds[holds]" />
  <xsl:variable name="packs" select="$kinds[self::group][@class = $holders/holds/@class] | $states/objects/list" />
  <xsl:variable name="dealt" select="$states/starts" />

  <xsl:template match="object/holds" mode="knows" priority="0.4"><xsl:if test="../sprite">of what is seen</xsl:if></xsl:template>
  <xsl:template match="holds/@class" mode="knows"><xsl:if test="not(. = $packs/@class) or $packs[self::group][@class = current()][2]">of no pack, or of several</xsl:if></xsl:template>

  <!-- Pile<Stroke>, what it is of being a record of its pack's -->
  <xsl:template match="object[holds][not(sprite or variables/variable)]" mode="type" priority="1">
    <xsl:text>Pile&lt;</xsl:text><xsl:apply-templates select="$packs[@class = current()/holds/@class][1]" mode="type" /><xsl:text>&gt;</xsl:text>
  </xsl:template>
  <xsl:template match="object[holds][not(sprite or variables/variable)]" mode="record" priority="1" />
  <!-- .held() and .top().bell -->
  <xsl:template match="object[holds] | group[holds]" mode="part" priority="1">
    <xsl:param name="part" />
    <xsl:choose>
      <xsl:when test="$part = 'held'">.held()</xsl:when>
      <xsl:when test="$part = 'hidden'">.hidden()</xsl:when>
      <xsl:when test="$part = 'cards'">.held()</xsl:when>
      <xsl:when test="$part = 'tricks' or $part = 'winner' or $part = 'selected' or $part = 'points' and holds/counts"><xsl:value-of select="concat('.', $part, '()')" /></xsl:when>
      <xsl:when test="($part = 'pattern' or $part = 'strength' or $part = 'odds') and holds/score[not(melds)]"><xsl:call-template name="score-part"><xsl:with-param name="part" select="$part" /></xsl:call-template></xsl:when>
      <xsl:when test="$part = 'deadwood' and holds/score/melds">.deadwood</xsl:when>
      <xsl:when test="$part = 'laidoff' and holds/score/onto"><xsl:text>.laidOff(</xsl:text><xsl:apply-templates select="$seen-holders[@name = current()/holds/score/onto/@object]" mode="field" /><xsl:text>)</xsl:text></xsl:when>
      <xsl:when test="$part = 'called' or $part = 'calling'"><xsl:value-of select="concat('.', $part, substring('()', 1, 2 * ($part = 'calling')))" /></xsl:when>
      <xsl:when test="$part = 'worth' and holds/counts">.worth()</xsl:when>
      <xsl:when test="starts-with($part, 'top.')">
        <xsl:text>.top()</xsl:text><xsl:apply-templates select="$packs[@class = current()/holds/@class][1]" mode="part"><xsl:with-param name="part" select="substring-after($part, '.')" /></xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise><xsl:apply-imports /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="state/starts | starts/send | starts/order | order | order/@group | order/random" mode="knows" />
  <xsl:template match="send" mode="knows">
    <xsl:choose>
      <xsl:when test="@object or @sprite and not($seen-pack/sprite/@name = @sprite) or *[not(self::all or self::fits)]">of some of what one holds, or of a piece</xsl:when>
      <xsl:when test="not(@from = $holders/@name or (parent::starts or @from = $seen-pack/@name) and all and @from = $packs/@name)">from what holds nothing</xsl:when>
      <xsl:when test="not(@into = $holders/@name)">into what holds nothing</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="send/@from | send/@into | send/@sprite | send/all" mode="knows" />

  <!-- send(tune, heard, 1), and sendAll(tune, heard) -->
  <xsl:template match="send" mode="refusable">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('send', substring('All', 1, 3 * boolean(all)), '(')" /><xsl:apply-templates select="($holders | $packs)[@name = current()/@from]" mode="field" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" />
    <xsl:if test="not(all)"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="send" mode="statement"><xsl:param name="thing" /><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>;</xsl:template>
  <xsl:template match="starts/send" mode="statement" priority="1">
    <xsl:text>takeAll(</xsl:text><xsl:apply-templates select="$packs[@name = current()/@from]" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /><xsl:text>);</xsl:text>
    <xsl:apply-templates select="$holders[@name = current()/@into][holds/order/by]" mode="in-order" />
  </xsl:template>
  <xsl:template match="order[random]" mode="statement">
    <xsl:variable name="pile"><xsl:apply-templates select="$holders[@name = current()/@group]" mode="field" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$demo"><xsl:value-of select="concat('shuffle(', $pile, ');')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('std::shuffle(', $pile, '.has.begin(), ', $pile, '.has.end(), random);')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- all of a pack that is shuffled then: in its order -->
  <xsl:template match="starts/send[@into = ../order[random]/@group]" mode="statement" priority="2">
    <xsl:variable name="pack" select="$packs[@name = current()/@from]" />
    <xsl:text>for (</xsl:text><xsl:apply-templates select="$pack" mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="$pack" mode="one" /><xsl:text> : </xsl:text><xsl:apply-templates select="$pack" mode="field" /><xsl:text>) { </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /><xsl:text>.has.push_back(&amp;</xsl:text><xsl:apply-templates select="$pack" mode="one" /><xsl:text>); }</xsl:text>
  </xsl:template>

  <xsl:variable name="shuffled" select="//order[random]" />
  <xsl:template name="deal-name">
    <xsl:if test="$holders and not($seen-holders)">&#9;&#9;void dealOut();&#10;</xsl:if><xsl:call-template name="pile-names" /><xsl:call-template name="gather-name" />
    <xsl:if test="$shuffled and $demo">&#9;&#9;template &lt;typename Held&gt;&#10;&#9;&#9;void shuffle(Pile&lt;Held&gt;&amp; pile);&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="deal"><xsl:if test="$holders">&#9;&#9;dealOut();&#10;</xsl:if></xsl:template>
  <xsl:template name="deal-function">
    <xsl:call-template name="pile-functions" />
    <xsl:call-template name="gather-function" />
    <xsl:if test="$holders and not($seen-holders)">
      <xsl:text>&#10;&#9;// What each holds as a game begins.&#10;&#9;void Game::dealOut()&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select="$holders"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.has.clear();&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="$dealt/*"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
      <xsl:if test="$shuffled and $demo">
        <xsl:text>
	// In any order: drawn as for the recording, whose keys go by what came then.
	template &lt;typename Held&gt;
	void Game::shuffle(Pile&lt;Held&gt;&amp; pile)
	{
		for (std::size_t i = pile.has.size(); i &gt; 1; --i)
		{
			const auto other = static_cast&lt;std::size_t&gt;(between(0, static_cast&lt;float&gt;(i)));
			std::swap(pile.has[i - 1], pile.has[std::min(i - 1, other)]);
		}
	}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template match="holds[//objects/*[holds][position]] | send[//objects/*[holds][position]]" mode="verb" priority="1" />
  <xsl:template match="send[//starts/send/@from = //group[columns or rows]/@name][//objects/*[holds][position]]" mode="verb" priority="2">
// Each of some things, in a list.
template &lt;typename Things&gt;
auto allOf(Things&amp; things)
{
	std::vector&lt;typename Things::value_type*&gt; all;
	for (auto&amp; thing : things) { all.push_back(&amp;thing); }
	return all;
}
</xsl:template>
  <xsl:template match="holds" mode="verb">
// What a thing holds, the last on top. Of one that holds nothing, the top one's
// numbers are all 0.
template &lt;typename Held&gt;
struct Pile
{
	std::vector&lt;Held*&gt; has;

	int held() const { return static_cast&lt;int&gt;(has.size()); }
	const Held&amp; top() const
	{
		static const Held none;
		return has.empty() ? none : *has.back();
	}
};
</xsl:template>
  <xsl:template match="send" mode="verb">
    <xsl:if test="//send[@from = $packs/@name][not(parent::starts and @into = ../order[random]/@group)]">
// All of a pack onto a pile, the first of it on top.
template &lt;typename Pack, typename Held&gt;
void takeAll(Pack&amp; pack, Pile&lt;Held&gt;&amp; into)
{
	for (auto each = pack.rbegin(); each != pack.rend(); ++each) { into.has.push_back(&amp;*each); }
}
</xsl:if>
    <xsl:if test="//send[not(@object)][@from = $holders/@name]">
// So many of what one holds onto another, the top one first; false when there
// was nothing.
template &lt;typename Held&gt;
bool send(Pile&lt;Held&gt;&amp; from, Pile&lt;Held&gt;&amp; into, int count)
{
	if (from.has.empty()) { return false; }
	for (int i = 0; i &lt; count &amp;&amp; !from.has.empty(); ++i)
	{
		into.has.push_back(from.has.back());
		from.has.pop_back();
	}
	return true;
}
</xsl:if>
    <xsl:if test="//send[not(@object)][all][@from = $holders/@name]">
template &lt;typename Held&gt;
bool sendAll(Pile&lt;Held&gt;&amp; from, Pile&lt;Held&gt;&amp; into) { return send(from, into, from.held()); }
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
