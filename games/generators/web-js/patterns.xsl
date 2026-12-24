<?xml version="1.0" encoding="UTF-8"?>
<!-- patterns.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- What cards make together, <patterns name="rummy">: so many alike in something, or
     so many in a row. A holder's <score patterns="rummy"><melds /></score> lays them out
     in groups that each make one, with the fewest points left over (`deadwood`), and
     <onto object="theirs" /> what is left once some have joined that one's (`laidoff`). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="melding" select="$seen-holders[holds/score/melds]" />
  <xsl:variable name="melds" select="/game/patterns[@name = $melding[1]/holds/score/@patterns]" />
  <xsl:template name="patterns-name"><xsl:call-template name="own-name"><xsl:with-param name="words" select="$melds/@name" /></xsl:call-template></xsl:template>

  <xsl:template match="game/patterns" mode="knows">
    <xsl:choose>
      <xsl:when test="count(. | $melds | $ranking) != count($melds | $ranking)">that no pile goes by</xsl:when>
      <xsl:when test=".//run[@variable = 'worth'] and count(. | $melds) = count($melds) and $packs//variables/variable/@name = 'high'">of a run in which one counts high</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="patterns/@name | patterns/pattern | pattern/@name | pattern/alike | pattern/run[not(preceding-sibling::run)]" mode="knows" />
  <xsl:template match="pattern/alike/@variable | pattern/run/@variable" mode="knows">
    <xsl:if test="not(. = $seen-packs//variables/variable/@name or . = 'worth' or . = $seen-packs/*/@name)">that they do not have</xsl:if>
  </xsl:template>
  <xsl:template match="holds/score[melds]" mode="knows">
    <xsl:choose>
      <xsl:when test="not($owning/owns/@object = ../../@name)">of what is no player's</xsl:when>
      <xsl:when test="$tricks or $wild or $selecting">beside tricks, wild cards or chosen ones</xsl:when>
      <xsl:when test="@patterns != $melding[1]/holds/score/@patterns or not(best) or best != $melding[1]/holds/score/best">as another is not</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="score[melds]/@patterns | score/melds[not(node())] | score[melds]/best | score[melds]/onto" mode="knows" />
  <xsl:template match="score/onto/@object" mode="knows"><xsl:if test="not(. = $melding/@name)">of what has no melds</xsl:if></xsl:template>

  <!-- What melds: const rummy = [{ alike: ['rank'], least: 3 }, …]; -->
  <xsl:template name="patterns">
    <xsl:for-each select="$melds">
      <xsl:text>
// What makes a meld: at least so many alike in something, or in a row too.
const </xsl:text><xsl:call-template name="patterns-name" /><xsl:text> = {
</xsl:text>
      <xsl:for-each select="pattern">
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: { alike: [</xsl:text>
        <xsl:for-each select="alike"><xsl:if test="position() &gt; 1">, </xsl:if>'<xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template>'</xsl:for-each>
        <xsl:text>]</xsl:text>
        <xsl:for-each select="run">, run: '<xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template>'</xsl:for-each>
        <xsl:text>, least: </xsl:text>
        <xsl:for-each select="alike | run"><xsl:sort select="." data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="number(.)" /></xsl:if></xsl:for-each>
        <xsl:text> },
</xsl:text>
      </xsl:for-each>
      <xsl:text>};
</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- how many of its cards count -->
  <xsl:template match="holds" mode="meld-fields">
    <xsl:param name="indent" />
    <xsl:for-each select="score[melds]"><xsl:value-of select="concat($indent, 'counts: ', number(best), ', deadwood: 0,&#10;')" /></xsl:for-each>
  </xsl:template>

  <xsl:template name="meld-functions">
    <xsl:if test="$melding">
      <xsl:text>
function isMeld(cards) {
  return Object.values(</xsl:text><xsl:call-template name="patterns-name" /><xsl:text>).some(({ alike, run, least }) =&gt; cards.length &gt;= least
    &amp;&amp; alike.every(by =&gt; cards.every(card =&gt; card[by] === cards[0][by]))
    &amp;&amp; (!run || isRun(cards.map(card =&gt; card[run]))));
}

function isRun(numbers) {
  const lowest = Math.min(...numbers);
  return numbers.every((_, i) =&gt; numbers.includes(lowest + i));
}

// Every meld of these cards and some of the others, or the first few of one.
function meldsOf(cards, others) {
  const melds = isMeld(cards) ? [cards] : [];
  others.forEach((other, i) =&gt; {
    const isLike = Object.values(</xsl:text><xsl:call-template name="patterns-name" /><xsl:text>).some(({ alike }) =&gt; alike.every(by =&gt; cards.every(card =&gt; card[by] === other[by])));
    if (isLike) melds.push(...meldsOf([...cards, other], others.slice(i + 1)));
  });
  return melds;
}

// Some cards in melds, so that the points of those left over are the fewest.
function arrange(cards) {
  if (!cards.length) return { melds: [], left: [] };
  const [card, ...others] = cards;
  const without = arrange(others);
  let found = { melds: without.melds, left: [card, ...without.left] };
  for (const meld of meldsOf([card], others)) {
    const { melds, left } = arrange(others.filter(other =&gt; !meld.includes(other)));
    if (pointsOf(left) &lt; pointsOf(found.left)) found = { melds: [meld, ...melds], left };
  }
  return found;
}

function pointsOf(cards) {
  return cards.reduce((sum, { worth }) =&gt; sum + worth, 0);
}

// The fewest points in no meld of the best so many of some cards.
function fewest(cards, count = cards.length) {
  if (cards.length &lt;= count) return pointsOf(arrange(cards).left);
  return Math.min(...cards.map(card =&gt; fewest(cards.filter(other =&gt; other !== card), count)));
}

// What a pile holds in its melds, then the rest, each in the pack's order; and the
// points in no meld.
function sortMelds(pile) {
  const { has, counts } = pile;
  const { melds, left } = arrange(has);
  const inOrder = list =&gt; list.sort((one, other) =&gt; </xsl:text><xsl:value-of select="concat($pack-of-trick, '.indexOf(one) - ', $pack-of-trick, '.indexOf(other)')" /><xsl:text>);
  has.splice(0, has.length, ...[...melds, left].flatMap(inOrder));
  pile.deadwood = fewest(has, counts);
}
</xsl:text>
      <xsl:if test="$melding/holds/score/onto"><xsl:text>
// The points one still has in no meld once those that go on the other's melds have.
function laidOff(pile, onto) {
  const { melds } = arrange(onto.has);
  let { left } = arrange(pile.has);
  for (let any = true; any;) {
    any = false;
    for (const card of left) {
      const meld = melds.find(meld =&gt; isMeld([...meld, card]));
      if (!meld) continue;
      meld.push(card);
      left = left.filter(other =&gt; other !== card);
      any = true;
    }
  }
  return pointsOf(left);
}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- What the computer goes to: what it draws, or the card it lets go of. -->
  <xsl:template name="choose-to-meld">
    <xsl:text>
// What it goes to: a card more than counts, the one that leaves the fewest points, of
// two alike the one worth more; else what it draws from, the pile whose top is seen
// where that card helps.
function choose({ own }) {
  const { has, counts } = own;
  if (has.length &gt; counts) {
    const card = best(has, card =&gt; card.worth - 1000 * fewest(has.filter(other =&gt; other !== card)));
    return { on: own, at: has.indexOf(card) };
  }
  const drawn = piles.filter(pile =&gt; pile.picked &amp;&amp; pile.has.length);
  const seen = drawn.find(pile =&gt; isUp(pile.has.at(-1)));
  const unseen = drawn.find(pile =&gt; !isUp(pile.has.at(-1)));
  const helps = seen &amp;&amp; fewest([...has, seen.has.at(-1)], counts) &lt; own.deadwood;
  const pile = helps || !unseen ? seen : unseen;
  return pile &amp;&amp; { on: pile, at: pile.has.length - 1 };
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
