<?xml version="1.0" encoding="UTF-8"?>
<!-- tricks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A pile each player lays one card on in turn, <trick variable="suit">: the suit led
     is followed by who can, the highest of it takes the trick, or the highest of
     those that <trumps>. It keeps all that was laid since the cards were gathered,
     which says whether a suit that <breaks> has been, and which trick is the first. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="tricks" select="$seen-holders[holds/trick]" />
  <xsl:variable name="trick"><xsl:apply-templates select="$tricks[1]" mode="called" /></xsl:variable>
  <xsl:variable name="follows"><xsl:for-each select="$tricks[1]/holds/trick"><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:for-each></xsl:variable>
  <xsl:variable name="ranks">
    <xsl:choose>
      <xsl:when test="$seen-packs[1]//variables/variable/@name = 'worth' or not($seen-packs[1]/columns/@name)">worth</xsl:when>
      <xsl:otherwise><xsl:call-template name="field-name"><xsl:with-param name="name" select="$seen-packs[1]/columns/@name" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:variable>

  <xsl:template match="holds/trick" mode="knows">
    <xsl:choose>
      <xsl:when test="$tricks[2] or ancestor::group">in several piles</xsl:when>
      <xsl:when test="$holders/holds/accepts">beside a pile that <xsl:text>&lt;accepts&gt;</xsl:text></xsl:when>
      <xsl:when test="not($owning and $turn-takers)">of no players with cards of their own</xsl:when>
      <xsl:when test="breaks[2] or trumps[2]">of several suits</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="trick/breaks | trick/trumps | trick/opens | trick/first | trick/opens/condition | trick/first/condition | trick/*/condition/*" mode="knows" priority="4" />
  <xsl:template match="trick/@variable | trick/*/condition/@variable" mode="knows" priority="4">
    <xsl:variable name="packs" select="$seen-packs[@class = current()/ancestor::holds/@class]" />
    <xsl:if test="not(. = $packs//variables/variable/@name or . = $packs/*/@name)">that they do not have</xsl:if>
  </xsl:template>

  <xsl:template match="holds" mode="trick-fields">
    <xsl:param name="indent" />
    <xsl:for-each select="trick">
      <xsl:value-of select="concat($indent, 'laid: [],&#10;')" />
      <xsl:for-each select="breaks | trumps"><xsl:value-of select="concat($indent, name(), ': ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="opens | first"><xsl:value-of select="concat($indent, name(), ': card =&gt; ')" /><xsl:apply-templates select="condition" mode="laid-test" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- the number of the player who takes it as it stands, and of the one who opens the
       first: 0 of nobody -->
  <xsl:template name="trick-player">
    <xsl:param name="name" />
    <xsl:choose>
      <xsl:when test="$name = 'winner'"><xsl:value-of select="concat('taking(', $trick, ')?.by')" /></xsl:when>
      <xsl:otherwise>opening()</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="trick-number">
    <xsl:param name="name" />
    <xsl:value-of select="concat($players, '.indexOf(')" /><xsl:call-template name="trick-player"><xsl:with-param name="name" select="$name" /></xsl:call-template><xsl:text>) + 1</xsl:text>
  </xsl:template>

  <xsl:template name="trick-functions">
    <xsl:variable name="rule" select="$tricks/holds/trick" />
    <xsl:variable name="first" select="$rule/opens or $rule/first" />
    <xsl:if test="$rule">
      <xsl:text>
// Whether a player may lay a card on the trick. One of the </xsl:text><xsl:value-of select="$follows" /><xsl:text> led, if that player has
// any.</xsl:text><xsl:if test="$rule/breaks"> One not yet broken leads only when there is nothing else.</xsl:if><xsl:if test="$first"> The first trick has
// what opens it, and what may go on it, as long as there is some.</xsl:if><xsl:text>
function mayLay(card, { own }) {
  const { has</xsl:text><xsl:if test="$rule/breaks or $first">, laid</xsl:if><xsl:for-each select="$rule/breaks | $rule/opens | $rule/first"><xsl:value-of select="concat(', ', name())" /></xsl:for-each><xsl:value-of select="concat(' } = ', $trick, ';')" /><xsl:text>
  const [led] = has;
  const others = own.has.filter(other =&gt; other !== card);
</xsl:text>
      <xsl:value-of select="concat('  const alike = others.filter(({ ', $follows, ' }) =&gt; ', $follows, ' === led?.', $follows, ');&#10;')" />
      <xsl:value-of select="concat('  if (led &amp;&amp; card.', $follows, ' !== led.', $follows, ' &amp;&amp; alike.length) return false;&#10;')" />
      <xsl:if test="$rule/breaks">
        <xsl:value-of select="concat('  const broken = laid.some(({ ', $follows, ' }) =&gt; ', $follows, ' === breaks);&#10;')" />
        <xsl:value-of select="concat('  if (!led &amp;&amp; !broken &amp;&amp; card.', $follows, ' === breaks &amp;&amp; others.some(({ ', $follows, ' }) =&gt; ', $follows, ' !== breaks)) return false;&#10;')" />
      </xsl:if>
      <xsl:if test="$first">
        <xsl:text>  if (laid.length &gt; has.length) return true;&#10;</xsl:text>
        <xsl:if test="$rule/opens"><xsl:text>  if (!led &amp;&amp; !opens(card) &amp;&amp; others.some(opens)) return false;&#10;</xsl:text></xsl:if>
      </xsl:if>
      <xsl:choose>
        <xsl:when test="$rule/first"><xsl:text>  return first(card) || !(alike.length ? alike : others).some(first);&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  return true;&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>}

// The card that takes the trick as it stands: the highest of the </xsl:text><xsl:value-of select="$follows" /><xsl:text> led</xsl:text><xsl:if test="$rule/trumps">, or of the trumps</xsl:if><xsl:text>.
function taking({ has }) {
  return has.reduce((found, card) =&gt; beats(card, found) ? card : found, has[0]);
}

function beats(card, other) {
</xsl:text>
      <xsl:choose>
        <xsl:when test="$rule/trumps">
          <xsl:value-of select="concat('  if (card.', $follows, ' !== other.', $follows, ') return card.', $follows, ' === ', $trick, '.trumps;&#10;  return card.', $ranks, ' &gt; other.', $ranks, ';&#10;')" />
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('  return card.', $follows, ' === other.', $follows, ' &amp;&amp; card.', $ranks, ' &gt; other.', $ranks, ';&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>}
</xsl:text>
      <xsl:if test="$rule/opens and //text()[contains(., concat($tricks[1]/@name, '.opener'))] | //@*[. = concat($tricks[1]/@name, '.opener')]"><xsl:text>
// The player with the card that opens the first trick.
function opening() {
  return </xsl:text><xsl:value-of select="concat($players, '.find(({ own }) =&gt; own.has.some(', $trick, '.opens));')" /><xsl:text>
}
</xsl:text></xsl:if>
      <xsl:call-template name="reckoning" />
    </xsl:if>
  </xsl:template>

  <!-- The card a computer lays on it: one whose <tricks> are below 0 keeps out of them,
       the others win them. -->
  <xsl:variable name="ducking" select="$thinkers[strategy/tricks &lt; 0]" />
  <xsl:variable name="winning" select="$thinkers[strategy/tricks &gt; 0]" />
  <xsl:template name="choose-for-trick">
    <xsl:variable name="counts" select="$tricks/holds/counts/@variable[. != 'worth']" />
    <xsl:variable name="points"><xsl:for-each select="$counts"><xsl:call-template name="field-name"><xsl:with-param name="name" select="." /></xsl:call-template></xsl:for-each></xsl:variable>
    <xsl:text>
// The card of its own a player lays on the trick.
function choose(</xsl:text><xsl:value-of select="$player" /><xsl:text>) {
  const { own } = </xsl:text><xsl:value-of select="$player" /><xsl:text>;
</xsl:text>
    <xsl:if test="$selecting"><xsl:call-template name="choose-to-give" /></xsl:if>
    <xsl:value-of select="concat('  const fits = own.has.filter(card =&gt; mayLay(card, ', $player, '));&#10;')" />
    <xsl:text>  if (!fits.length) return undefined;
</xsl:text>
    <xsl:variable name="win" select="concat('win(fits, ', $player, ')')" />
    <xsl:choose>
      <xsl:when test="$ducking and $winning">
        <xsl:value-of select="concat('  const ducks = ', $player, &quot;.plays?.look === '&quot;, $ducking[1]/@name, &quot;';&#10;&quot;)" />
        <xsl:value-of select="concat('  const card = ducks ? duck(fits) : ', $win, ';&#10;')" />
      </xsl:when>
      <xsl:when test="$ducking"><xsl:text>  const card = duck(fits);&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  const card = ', $win, ';&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>  return { on: own, at: own.has.indexOf(card) };
}
</xsl:text>
    <xsl:if test="$winning"><xsl:call-template name="win" /></xsl:if>
    <xsl:if test="$ducking">
      <xsl:text>
// Of some cards the one that best keeps out of the trick: to lead the lowest</xsl:text><xsl:if test="$counts">, one of
// <xsl:value-of select="$points" /> last</xsl:if><xsl:text>;
// with none of the </xsl:text><xsl:value-of select="$follows" /><xsl:text> led, the worst to have; else the highest that still loses.
// Where none does the lowest, or, taking it for certain, the highest.
function duck(fits) {
</xsl:text>
      <xsl:value-of select="concat('  const { has } = ', $trick, ';&#10;')" />
      <xsl:choose>
        <xsl:when test="$counts"><xsl:value-of select="concat('  const harm = card =&gt; 100 * card.', $points, ' + card.', $ranks, ';&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('  const harm = card =&gt; card.', $ranks, ';&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  if (!has.length) return best(fits, card =&gt; -harm(card));
</xsl:text>
      <xsl:value-of select="concat('  if (fits[0].', $follows, ' !== has[0].', $follows, ') return best(fits, harm);&#10;')" />
      <xsl:value-of select="concat('  const { ', $ranks, ' } = taking(', $trick, ');&#10;')" />
      <xsl:value-of select="concat('  const under = fits.filter(card =&gt; card.', $ranks, ' &lt; ', $ranks, ');&#10;')" />
      <xsl:value-of select="concat('  const isLast = has.length === ', $players, '.length - 1;&#10;')" />
      <xsl:value-of select="concat('  if (under.length || isLast) return best(under.length ? under : fits, card =&gt; card.', $ranks, ');&#10;')" />
      <xsl:value-of select="concat('  return best(fits, card =&gt; -card.', $ranks, ');&#10;}&#10;')" />
    </xsl:if>
  </xsl:template>

  <xsl:template name="win">
    <xsl:variable name="trumps" select="$tricks/holds/trick/trumps" />
    <xsl:variable name="teams" select="$turn-takers/member/team" />
    <xsl:variable name="knowing" select="$winning/knows/played | /game/computers/computer[@name = $winning/@from]/knows/played" />
    <xsl:text>
// Of some cards the one to take the trick with: to lead the highest of a </xsl:text><xsl:value-of select="$follows" /><xsl:text>, else the
// lowest; then the lowest that takes it, or the lowest</xsl:text><xsl:if test="$teams"> where none does or a partner has it</xsl:if><xsl:text>.</xsl:text><xsl:if test="$trumps">
// Trumps are kept back.</xsl:if><xsl:text>
function win(fits, </xsl:text><xsl:value-of select="$player" /><xsl:text>) {
  const { has</xsl:text><xsl:if test="$knowing">, laid</xsl:if><xsl:if test="$trumps">, trumps</xsl:if><xsl:text> } = </xsl:text><xsl:value-of select="$trick" /><xsl:text>;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$knowing"><xsl:value-of select="concat('  // that no other still held beats&#10;  const isHighest = card =&gt; !', $pack-of-trick, '.some(other =&gt; other.', $follows, ' === card.', $follows, ' &amp;&amp; other.', $ranks, ' &gt; card.', $ranks, '&#10;    &amp;&amp; !laid.includes(other) &amp;&amp; !', $player, '.own.has.includes(other));&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  const isHighest = card =&gt; !', $pack-of-trick, '.some(other =&gt; other.', $ranks, ' &gt; card.', $ranks, ');&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$trumps"><xsl:value-of select="concat('  const cost = card =&gt; card.', $ranks, ' + (card.', $follows, ' === trumps ? 50 : 0);&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  const cost = card =&gt; card.', $ranks, ';&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>  const lowest = best(fits, card =&gt; -cost(card));
  if (!has.length) {
    const sure = fits.filter(isHighest);
    return sure.length ? best(sure, card =&gt; card.</xsl:text><xsl:value-of select="$ranks" /><xsl:text>) : lowest;
  }
  const ahead = taking(</xsl:text><xsl:value-of select="$trick" /><xsl:text>);
</xsl:text>
    <xsl:if test="$teams">
      <xsl:value-of select="concat('  const isLast = has.length === ', $players, '.length - 1;&#10;  if (ahead.by.team === ', $player, '.team &amp;&amp; (isLast || isHighest(ahead)')" />
      <xsl:if test="$trumps"><xsl:value-of select="concat(' || ahead.', $follows, ' === trumps')" /></xsl:if><xsl:text>)) return lowest;
</xsl:text>
    </xsl:if>
    <xsl:text>  const takers = fits.filter(card =&gt; beats(card, ahead));
  return takers.length ? best(takers, card =&gt; -card.</xsl:text><xsl:value-of select="$ranks" /><xsl:text>) : lowest;
}
</xsl:text>
  </xsl:template>
  <xsl:variable name="pack-of-trick"><xsl:apply-templates select="$seen-packs[1]" mode="called" /></xsl:variable>

  <!-- How many tricks a hand should take: westcards.tricks -->
  <xsl:variable name="reckoned" select="//condition[@variable = 'tricks'][@object = $owning/owns/@object] | $owning/owns[concat(@object, '.tricks') = //text()[contains(., '.tricks')]]" />
  <xsl:template name="reckoning">
    <xsl:variable name="trumps" select="$tricks/holds/trick/trumps" />
    <xsl:variable name="top"><xsl:for-each select="$seen-packs[1]//variables/variable[@name = 'worth'] | $seen-packs[1]/columns"><xsl:sort select="." data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="number(.)" /></xsl:if></xsl:for-each></xsl:variable>
    <xsl:if test="$reckoned"><xsl:text>
// How many tricks a hand should take, as a player reckons to bid. Of a side </xsl:text><xsl:value-of select="$follows" /><xsl:text> its ace;
// its king with another, half of one where there are many; half its queen with two
// more, one of them higher.</xsl:text><xsl:if test="$trumps"> Of the trumps each high one with as many under it as there
// are above, and each past three; to spare, one for a </xsl:if><xsl:if test="$trumps"><xsl:value-of select="$follows" /> it has none of, half
// for one it has one of.</xsl:if><xsl:text>
function reckon({ has }) {
</xsl:text>
      <xsl:if test="$trumps"><xsl:value-of select="concat('  const { trumps } = ', $trick, ';&#10;')" /></xsl:if>
      <xsl:text>  let total = 0;
</xsl:text>
      <xsl:if test="$trumps"><xsl:text>  let short = 0;
  let spare = 0;
</xsl:text></xsl:if>
      <xsl:value-of select="concat('  for (const kind of new Set(', $pack-of-trick, '.map(({ ', $follows, ' }) =&gt; ', $follows, '))) {&#10;')" />
      <xsl:value-of select="concat('    const held = has.filter(({ ', $follows, ' }) =&gt; ', $follows, ' === kind).map(({ ', $ranks, ' }) =&gt; ', $ranks, ');&#10;')" />
      <xsl:value-of select="concat('    const [ace, king, queen] = [', $top, ', ', $top - 1, ', ', $top - 2, '].map(high =&gt; held.includes(high));&#10;')" />
      <xsl:if test="$trumps"><xsl:text>    if (kind === trumps) {
      const high = Number(ace) + Number(king &amp;&amp; held.length &gt; 1) + Number(queen &amp;&amp; held.length &gt; 2);
      total += high + Math.max(held.length - 3, 0);
      spare = held.length - high;
      continue;
    }
    if (held.length &lt; 2) short += held.length ? 0.5 : 1;
</xsl:text></xsl:if>
      <xsl:text>    if (ace) total += 1;
    if (king &amp;&amp; held.length &gt; 1) total += held.length &gt; 5 ? 0.5 : 1;
    if (queen &amp;&amp; held.length &gt; 2 &amp;&amp; (ace || king)) total += 0.5;
  }
  return Math.round(total</xsl:text><xsl:if test="$trumps"> + Math.min(short, spare)</xsl:if><xsl:text>);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
