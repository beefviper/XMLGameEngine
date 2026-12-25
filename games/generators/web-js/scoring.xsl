<?xml version="1.0" encoding="UTF-8"?>
<!-- scoring.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- What a holder's cards are worth by a set of <patterns>, with those of another:
     <score patterns="poker"><with object="board"><full>5</full></with><best>5</best></score>.
     Of it are read the `pattern` its best five make, the `strength` that tells the
     better of two, and the `odds` that they beat as many that nobody sees. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="scoring" select="$seen-holders[holds/score[not(melds)]]" />
  <xsl:variable name="score" select="$scoring[1]/holds/score" />
  <xsl:variable name="ranking" select="/game/patterns[@name = $score/@patterns]" />
  <xsl:variable name="ranked-by" select="$ranking/pattern/alike[@variable = $seen-packs/columns/@name]" />
  <xsl:variable name="suited-by" select="$ranking/pattern/alike[not(@variable = $seen-packs/columns/@name)]" />
  <xsl:variable name="suit"><xsl:call-template name="field-name"><xsl:with-param name="name" select="$suited-by[1]/@variable" /></xsl:call-template></xsl:variable>
  <xsl:variable name="shared-by"><xsl:apply-templates select="$objects[@name = $score/with/@object]" mode="called" /></xsl:variable>
  <xsl:variable name="counts-high" select="$seen-packs//variables/variable/@name = 'high'" />
  <xsl:variable name="odds-read" select="//condition/@variable = 'odds' or //text()[contains(., '.odds')]" />
  <xsl:template name="ranks-name"><xsl:call-template name="own-name"><xsl:with-param name="words" select="$ranking/@name" /></xsl:call-template></xsl:template>

  <xsl:template match="holds/score[not(melds)]" mode="knows">
    <xsl:choose>
      <xsl:when test="$melding">beside melds</xsl:when>
      <xsl:when test="not(best and with/full)">of all it holds</xsl:when>
      <xsl:when test="@patterns != $score/@patterns or best != $score/best or with/@object != $score/with/@object or with/full != $score/with/full">as another is not</xsl:when>
      <xsl:when test="$seen-packs[2] or not($seen-packs/columns/@name) or $seen-packs/*/variables/variable/@name = 'worth'">of what is no pack of ranks</xsl:when>
      <xsl:when test="$suited-by[@variable != $suited-by[1]/@variable] or $suited-by[. != current()/best] or $ranking/pattern[alike[@variable = $suited-by[1]/@variable]]/alike[@variable = $ranked-by[1]/@variable]">by more than ranks, a suit and a row</xsl:when>
      <xsl:when test="$ranking/pattern/run[@variable != 'worth' or . != current()/best]">by a row of something else</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="score[not(melds)]/@patterns | score[not(melds)]/best | score/with | score/with/full" mode="knows" />
  <xsl:template match="score/with/@object" mode="knows"><xsl:if test="not(. = $seen-holders/@name)">of what holds nothing</xsl:if></xsl:template>

  <!-- What tells good from better: const poker = [{ alike: [2] }, …]; -->
  <xsl:template name="ranks">
    <xsl:for-each select="$ranking">
      <xsl:text>
// What cards can make, the lowest first: so many alike, </xsl:text><xsl:value-of select="$score/best" /><xsl:text> in a row or </xsl:text><xsl:value-of select="$score/best" /><xsl:text> of a suit.
const </xsl:text><xsl:call-template name="ranks-name" /><xsl:text> = [
</xsl:text>
      <xsl:for-each select="pattern">
        <xsl:variable name="alike" select="alike[@variable = $ranked-by/@variable]" />
        <xsl:text>  { </xsl:text>
        <xsl:if test="$alike">
          <xsl:text>alike: [</xsl:text>
          <xsl:for-each select="$alike"><xsl:sort select="." data-type="number" order="descending" /><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="number(.)" /></xsl:for-each>
          <xsl:text>]</xsl:text>
        </xsl:if>
        <xsl:if test="run">inRow: true</xsl:if><xsl:if test="run and alike">, </xsl:if>
        <xsl:if test="alike[@variable = $suited-by/@variable]">ofSuit: true</xsl:if>
        <xsl:text> },</xsl:text>
        <xsl:value-of select="concat(' // ', @name, '&#10;')" />
      </xsl:for-each>
      <xsl:text>];
</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="holds" mode="score-fields">
    <xsl:param name="indent" />
    <xsl:if test="$odds-read and score[not(melds)]"><xsl:value-of select="concat($indent, 'odds: undefined,&#10;')" /></xsl:if>
  </xsl:template>

  <!-- the number of one that is read -->
  <xsl:template name="score-number">
    <xsl:param name="it" />
    <xsl:param name="name" />
    <xsl:choose>
      <xsl:when test="$name = 'odds'"><xsl:value-of select="concat('oddsOf(', $it, ')')" /></xsl:when>
      <xsl:when test="$name = 'strength'"><xsl:value-of select="concat('strengthOf([...', $it, '.has, ...', $shared-by, '.has])')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('bestOf([...', $it, '.has, ...', $shared-by, '.has]).pattern')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="score-functions">
    <xsl:if test="$scoring">
      <xsl:text>
// What a card counts for: </xsl:text><xsl:if test="$counts-high">as much as it can.</xsl:if><xsl:if test="not($counts-high)">its worth.</xsl:if><xsl:text>
function highOf({ worth</xsl:text><xsl:if test="$counts-high">, high</xsl:if><xsl:text> }) {
  return </xsl:text><xsl:if test="$counts-high">high || </xsl:if><xsl:text>worth;
}

// The highest pattern that some cards make (1 the first, 0 none), and the worths of
// those </xsl:text><xsl:value-of select="$score/best" /><xsl:text> that tell it from the same of others, what decides first.
function bestOf(cards) {
  for (let i = </xsl:text><xsl:call-template name="ranks-name" /><xsl:text>.length; i &gt; 0; --i) {
    const worths = make(cards, </xsl:text><xsl:call-template name="ranks-name" /><xsl:text>[i - 1]);
    if (worths) return { pattern: i, worths };
  }
  return { pattern: 0, worths: make(cards, {}) };
}

function make(cards, { alike = [], inRow, ofSuit }) {
</xsl:text>
      <xsl:if test="$suited-by"><xsl:value-of select="concat('  if (ofSuit) {&#10;    const count = ({ ', $suit, ' }) =&gt; cards.filter(card =&gt; card.', $suit, ' === ', $suit, ').length;&#10;    cards = cards.filter(card =&gt; count(card) &gt;= ', $score/best, ');&#10;    if (!cards.length) return undefined;&#10;  }&#10;')" /></xsl:if>
      <xsl:text>  if (inRow) return highestRow(cards);
  const left = cards.map(highOf).sort((one, other) =&gt; other - one);
  const worths = [];
  for (const many of alike) {
    const at = left.findIndex((worth, i) =&gt; left[i + many - 1] === worth);
    if (at &lt; 0) return undefined;
    worths.push(...left.splice(at, many));
  }
  return [...worths, ...left].slice(0, </xsl:text><xsl:value-of select="$score/best" /><xsl:text>);
}

function highestRow(cards) {
  const worths = new Set(cards.flatMap(card =&gt; [</xsl:text><xsl:if test="$counts-high">card.worth, </xsl:if><xsl:text>highOf(card)]));
  for (const top of [...worths].sort((one, other) =&gt; other - one)) {
    const row = [</xsl:text>
      <xsl:call-template name="row-from"><xsl:with-param name="many" select="$score/best" /></xsl:call-template>
      <xsl:text>];
    if (row.every(worth =&gt; worths.has(worth))) return row;
  }
  return undefined;
}

// One number for all of it, the higher the better.
function strengthOf(cards) {
  const { pattern, worths } = bestOf(cards);
  return worths.reduce((strength, worth) =&gt; strength * 100 + worth, pattern);
}
</xsl:text>
      <xsl:if test="$odds-read">
        <xsl:text>
// How often, of a hundred times, what one holds beats as many cards that nobody sees,
// once the </xsl:text><xsl:value-of select="$score/with/@object" /><xsl:text> is full: tried out until the cards change.
function oddsOf(pile) {
  if (pile.has.length) pile.odds ??= tryOut(pile.has);
  return pile.odds ?? 0;
}

function tryOut(has) {
  const tries = 500;
  const unseen = </xsl:text><xsl:apply-templates select="$seen-packs" mode="called" /><xsl:value-of select="concat('.filter(card =&gt; !has.includes(card) &amp;&amp; !', $shared-by, '.has.includes(card));&#10;')" />
        <xsl:value-of select="concat('  const missing = ', $score/with/full, ' - ', $shared-by, '.has.length;&#10;')" />
        <xsl:text>  let won = 0;
  let chance = 1; // the same tries for the same cards, and so the same odds
  for (let i = 0; i &lt; tries; ++i) {
    for (let j = 0; j &lt; missing + has.length; ++j) {
      chance = chance * 16807 % 2147483647;
      const other = j + chance % (unseen.length - j);
      [unseen[j], unseen[other]] = [unseen[other], unseen[j]];
    }
    const shared = [...</xsl:text><xsl:value-of select="$shared-by" /><xsl:text>.has, ...unseen.slice(0, missing)];
    const ours = strengthOf([...has, ...shared]);
    const theirs = strengthOf([...unseen.slice(missing, missing + has.length), ...shared]);
    won += ours &gt; theirs ? 1 : ours === theirs ? 0.5 : 0;
  }
  return Math.round(100 * won / tries);
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
  <!-- top, top - 1, top - 2 -->
  <xsl:template name="row-from">
    <xsl:param name="many" />
    <xsl:param name="from" select="0" />
    <xsl:choose>
      <xsl:when test="$from = 0">top</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(', top - ', $from)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$from + 1 &lt; $many"><xsl:call-template name="row-from"><xsl:with-param name="many" select="$many" /><xsl:with-param name="from" select="$from + 1" /></xsl:call-template></xsl:if>
  </xsl:template>
</xsl:stylesheet>
