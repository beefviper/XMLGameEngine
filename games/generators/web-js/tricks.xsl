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
    </xsl:if>
  </xsl:template>

  <!-- The card a computer lays on it: one whose <tricks> are below 0 keeps out of
       them. -->
  <xsl:template name="choose-for-trick">
    <xsl:variable name="counts" select="$tricks/holds/counts/@variable[. != 'worth']" />
    <xsl:variable name="points"><xsl:for-each select="$counts"><xsl:call-template name="field-name"><xsl:with-param name="name" select="." /></xsl:call-template></xsl:for-each></xsl:variable>
    <xsl:variable name="ducks" select="$thinkers[strategy/tricks &lt; 0]" />
    <xsl:text>
// The card of its own a player lays on the trick.
function choose(</xsl:text><xsl:value-of select="$player" /><xsl:text>) {
  const { own } = </xsl:text><xsl:value-of select="$player" /><xsl:text>;
</xsl:text>
    <xsl:if test="$selecting"><xsl:call-template name="choose-to-give" /></xsl:if>
    <xsl:value-of select="concat('  const fits = own.has.filter(card =&gt; mayLay(card, ', $player, '));&#10;')" />
    <xsl:text>  return fits.length ? { on: own, at: own.has.indexOf(duck(fits)) } : undefined;
}
</xsl:text>
    <xsl:if test="$ducks">
      <xsl:text>
// Of some cards the one that best keeps out of the trick: to lead the lowest</xsl:text><xsl:if test="$counts">, one of
// <xsl:value-of select="$points" /> last</xsl:if><xsl:text>; with none of the </xsl:text><xsl:value-of select="$follows" /><xsl:text> led, the worst to have; else the highest that still
// loses. Where none does the lowest, or, taking it for certain, the highest.
function duck(cards) {
</xsl:text>
      <xsl:value-of select="concat('  const { has } = ', $trick, ';&#10;')" />
      <xsl:choose>
        <xsl:when test="$counts"><xsl:value-of select="concat('  const harm = card =&gt; 100 * card.', $points, ' + card.', $ranks, ';&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('  const harm = card =&gt; card.', $ranks, ';&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  if (!has.length) return best(cards, card =&gt; -harm(card));
</xsl:text>
      <xsl:value-of select="concat('  if (cards[0].', $follows, ' !== has[0].', $follows, ') return best(cards, harm);&#10;')" />
      <xsl:value-of select="concat('  const { ', $ranks, ' } = taking(', $trick, ');&#10;')" />
      <xsl:value-of select="concat('  const under = cards.filter(card =&gt; card.', $ranks, ' &lt; ', $ranks, ');&#10;')" />
      <xsl:value-of select="concat('  const isLast = has.length === ', $players, '.length - 1;&#10;')" />
      <xsl:value-of select="concat('  if (under.length || isLast) return best(under.length ? under : cards, card =&gt; card.', $ranks, ');&#10;')" />
      <xsl:value-of select="concat('  return best(cards, card =&gt; -card.', $ranks, ');&#10;}&#10;')" />
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
