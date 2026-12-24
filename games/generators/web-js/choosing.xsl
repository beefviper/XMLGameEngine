<?xml version="1.0" encoding="UTF-8"?>
<!-- choosing.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- What the computer plays of the cards it holds. It has the hand point at what it
     chose, then presses the key a person would, each after a moment (its <manner>). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="thinkers" select="/game/computers/computer[@name = $thinking/think/@computer or @name = $objects[@name = $thinking/think/@by]/sprite/@name]" />
  <!-- what one has of its own, or from the one it is made from -->
  <xsl:variable name="manners" select="$thinkers/manner | /game/computers/computer[@name = $thinkers[not(manner)]/@from]/manner" />
  <xsl:variable name="unmannered" select="$thinkers[not(manner or @from = ../computer[manner]/@name)]" />
  <xsl:template match="computers/computer/@from" mode="knows"><xsl:if test="not($thinking and /game/computers/computer[@name = current()][not(@from)])">of one made from another</xsl:if></xsl:template>
  <!-- what was played it knows of when it takes tricks -->
  <xsl:template match="computers/computer/knows | computer/knows/played[not(node())]" mode="knows"><xsl:if test="not($tricks)">where there are no tricks</xsl:if></xsl:template>
  <xsl:template match="member/team[not(*)]" mode="knows"><xsl:if test="not($tricks)">where there are no tricks</xsl:if></xsl:template>
  <xsl:template match="member/think/@by" mode="knows" priority="2">
    <xsl:variable name="by" select="$objects[@name = current()]" />
    <xsl:choose>
      <xsl:when test="not($by/sprite)">of what has no looks</xsl:when>
      <xsl:when test="$by/sprite[not(@name = /game/computers/computer/@name)]">of a look that is no computer</xsl:when>
      <xsl:when test="not($tricks)">where there are no tricks</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="member/think" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(@button)">with no button</xsl:when>
      <xsl:when test="@button != $thinking[1]/think/@button">of a button of its own</xsl:when>
      <xsl:when test="$unmannered or $manners[not(pause and beat) or pause != $manners[1]/pause or beat != $manners[1]/beat]">at a pace of its own</xsl:when>
      <xsl:when test="not(count(.. | $owning) = count($owning))">with no cards of its own</xsl:when>
      <xsl:when test="$tricks and $selecting and $thinkers[not(strategy/tricks &lt; 0)]">that gives cards away to take tricks</xsl:when>
      <xsl:when test="$tricks and $thinkers[not(strategy/tricks)]">that has no mind about tricks</xsl:when>
      <xsl:when test="$tricks and $winning[1] and $winning[boolean(knows/played | ../computer[@name = current()/@from]/knows/played) != boolean($winning[1]/knows/played | $winning[1]/../computer[@name = $winning[1]/@from]/knows/played)]">of which some only know what was played</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- where the computer holds a key of a state too, that is computerPlays (seats.xsl) -->
  <xsl:variable name="computer-steps"><xsl:choose><xsl:when test="$playing">takeStep</xsl:when><xsl:otherwise>computerPlays</xsl:otherwise></xsl:choose></xsl:variable>

  <xsl:template name="choosing">
    <xsl:if test="$thinking">
      <xsl:text>
// How long until the computer's next step, in seconds.
let untilStep;

// What the computer does on a turn of its own: a moment after that came the hand goes
// to what it chose, and a moment later it presses.
function </xsl:text><xsl:value-of select="$computer-steps" /><xsl:text>(seconds) {
  const </xsl:text><xsl:value-of select="concat($player, ' = onTurn();&#10;  if (current() !== ')" /><xsl:apply-templates select="$turn-takers/ancestor::state" mode="called" />
      <xsl:value-of select="concat(' || ', $players, '.indexOf(', $player, ') &lt; people) {')" /><xsl:text>
    untilStep = undefined;
    return;
  }
  untilStep ??= </xsl:text><xsl:value-of select="number($manners[1]/pause)" /><xsl:text>;
  if (untilStep > 1e-4) {
    untilStep -= seconds;
    return;
  }
  const choice = choose(</xsl:text><xsl:value-of select="$player" /><xsl:text>);
  if (!choice) return;
  untilStep = </xsl:text><xsl:value-of select="number($manners[1]/beat)" /><xsl:text>;
  if (</xsl:text><xsl:value-of select="concat($player, '.on !== choice.on || ', $player, '.at !== choice.at')" /><xsl:text>) {
    Object.assign(</xsl:text><xsl:value-of select="$player" /><xsl:text>, choice</xsl:text><xsl:if test="$hands//track or $hand-kinds//track">, { byMouse: false }</xsl:if><xsl:text>);
    return;
  }
  computerPresses = true;
  current().press('</xsl:text><xsl:apply-templates select="$thinking[1]/think/@button" mode="key-code" /><xsl:text>');
  computerPresses = false;
}
</xsl:text>
      <xsl:choose>
        <xsl:when test="$tricks"><xsl:call-template name="choose-for-trick" /></xsl:when>
        <xsl:when test="$melding"><xsl:call-template name="choose-to-meld" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="choose-to-shed" /></xsl:otherwise>
      </xsl:choose>
      <xsl:call-template name="best" />
    </xsl:if>
    <xsl:if test="not($thinking) and $each-found[lowest or highest]"><xsl:call-template name="best" /></xsl:if>
  </xsl:template>
  <xsl:template name="best">
      <xsl:text>
// The first of some that scores highest.
function best(list, score) {
  return list.reduce((found, each) => score(each) > score(found) ? each : found);
}
</xsl:text>
  </xsl:template>

  <!-- where cards go on piles, or are drawn -->
  <xsl:template name="choose-to-shed">
    <xsl:variable name="kind"><xsl:call-template name="field-name"><xsl:with-param name="name" select="$wild/@variable" /></xsl:call-template></xsl:variable>
    <xsl:variable name="worth">
      <xsl:choose>
        <xsl:when test="$seen-packs[1]//variables/variable/@name = 'worth' or not($seen-packs[1]/columns/@name)">worth</xsl:when>
        <xsl:otherwise><xsl:call-template name="field-name"><xsl:with-param name="name" select="$seen-packs[1]/columns/@name" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:text>
// What it goes to: a card that a pile takes</xsl:text><xsl:if test="$wild">, a wild one last, the rest by how many of
// that <xsl:value-of select="$kind" /> it holds</xsl:if><xsl:text>, then the highest; or else what it can draw from.
</xsl:text>
    <xsl:if test="$wild"><xsl:value-of select="concat('// To name a ', $kind, ', a card of the one it holds most of.&#10;')" /></xsl:if>
    <xsl:text>function choose({ own }) {
</xsl:text>
    <xsl:if test="$wild">
      <xsl:value-of select="concat('  const alike = ({ ', $kind, ' }) => own.has.filter(card => card.', $kind, ' === ', $kind, ').length;&#10;')" />
      <xsl:text>  if (piles.some(isCalling)) return { on: own, at: own.has.indexOf(best(own.has, alike)) };
  const worth = card => piles.some(({ wild }) => wild?.(card)) ? 1 : 100 + 20 * alike(card) + card.</xsl:text><xsl:value-of select="$worth" /><xsl:text>;
</xsl:text>
    </xsl:if>
    <xsl:text>  const fits = own.has.filter(card => piles.some(pile => takes(pile, [card])));
  if (fits.length) return { on: own, at: own.has.indexOf(best(fits, </xsl:text>
    <xsl:choose>
      <xsl:when test="$wild">worth</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('({ ', $worth, ' }) => ', $worth)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>)) };
  const stock = piles.find(({ picked }) => picked);
  return stock &amp;&amp; { on: stock, at: stock.has.length - 1 };
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
