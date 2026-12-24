<?xml version="1.0" encoding="UTF-8"?>
<!-- turns.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- Players: a group that takes <turns />. One of them has the turn, <pass /> hands it
     on, and a key that is theirs reaches the one that has it: the first of them are
     people's, as many as there are, the computer has the rest. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="turn-takers" select="$kinds/self::group[turns]" />
  <xsl:variable name="players"><xsl:apply-templates select="$turn-takers[1]" mode="called" /></xsl:variable>
  <xsl:variable name="player"><xsl:apply-templates select="$turn-takers[1]" mode="one" /></xsl:variable>
  <!-- those the computer plays by itself, where nobody has the seat -->
  <xsl:variable name="thinking" select="$turn-takers/member[think]" />

  <xsl:template match="group/turns | turns/@sprite" mode="knows">
    <xsl:choose>
      <xsl:when test="$turn-takers[2]">of a second group</xsl:when>
      <xsl:when test="ancestor::group[1][not(member)]">of what has no members</xsl:when>
      <xsl:when test="$thinking and $turn-takers/member[not(think)]">of which the computer can play some only</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="member/think | member/think/@button | member/think/@computer" mode="knows">
    <xsl:if test="not(count(../ancestor-or-self::member | $owning) = count($owning))">with no cards of its own</xsl:if>
    <xsl:if test="$playing">beside a computer of the state</xsl:if>
  </xsl:template>

  <!-- the turn is a number of each: 1 of the one that has it -->
  <xsl:template match="member" mode="turn-fields">
    <xsl:param name="indent" />
    <xsl:if test="parent::group/turns"><xsl:value-of select="concat($indent, 'turn: ', number(not(preceding-sibling::member)), ',&#10;')" /></xsl:if>
  </xsl:template>

  <!-- <pass />, the last thing it does -->
  <xsl:template match="action/pass[not(@*)] | action//condition/pass[not(@*)]" mode="knows">
    <xsl:if test="not(count(ancestor::group[1] | $turn-takers) = count($turn-takers))">of what takes no turns</xsl:if>
    <xsl:if test="ancestor-or-self::*[ancestor::action]/following-sibling::*[not(self::drop)]">with something after it</xsl:if>
  </xsl:template>
  <xsl:template match="pass" mode="asked"><xsl:param name="it" /><xsl:value-of select="concat('pass(', $it, ')')" /></xsl:template>

  <xsl:variable name="first-looks" select="$turn-takers/member[not(sprite[1]/@name = $turn-takers/member[1]/sprite[1]/@name)]" />
  <xsl:template match="pass" mode="function-of">
    <xsl:text>
// The turn to the next of them</xsl:text><xsl:if test="$wild">, unless a card that is laid waits for its kind to be named</xsl:if><xsl:text>.
// Whether it went.
function pass(</xsl:text><xsl:value-of select="$player" /><xsl:text>) {
</xsl:text>
    <xsl:if test="$wild"><xsl:text>  if (piles.some(isCalling)) return false;&#10;</xsl:text></xsl:if>
    <xsl:value-of select="concat('  giveTurn(', $players, '[(', $players, '.indexOf(', $player, ') + 1) % ', $players, '.length]);&#10;')" />
    <xsl:text>  return true;
}
</xsl:text>
  </xsl:template>

  <xsl:template name="turns">
    <xsl:if test="$turn-takers">
      <xsl:text>
// The one whose turn it is.
function onTurn() {
  return </xsl:text><xsl:value-of select="$players" /><xsl:text>.find(({ turn }) => turn);
}

// The turn to one of them</xsl:text><xsl:if test="$turn-takers/turns/@sprite">: the one that had it shows that it waits</xsl:if><xsl:text>.
function giveTurn(next) {
  for (const </xsl:text><xsl:value-of select="concat($player, ' of ', $players)" /><xsl:text>) {
</xsl:text>
      <xsl:if test="$turn-takers/turns/@sprite"><xsl:value-of select="concat('    if (', $player, '.turn &amp;&amp; ', $player, ' !== next) ')" /><xsl:call-template name="show-look"><xsl:with-param name="it" select="$player" /><xsl:with-param name="look" select="$turn-takers/turns/@sprite" /></xsl:call-template><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:value-of select="concat('    ', $player, '.turn = Number(', $player, ' === next);&#10;  }&#10;')" />
      <xsl:if test="$turn-takers/turns/@sprite">
        <xsl:value-of select="concat(&quot;  if (next.look === '&quot;, $turn-takers/turns/@sprite, &quot;') &quot;)" />
        <xsl:choose>
          <xsl:when test="$first-looks">next.look = Object.keys(next.looks)[0];</xsl:when>
          <xsl:otherwise><xsl:call-template name="show-look"><xsl:with-param name="it" select="'next'" /><xsl:with-param name="look" select="$turn-takers/member[1]/sprite[1]/@name" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
        <xsl:text>&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$thinking"><xsl:text>  untilStep = undefined;&#10;</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
      <xsl:if test="$thinking">
        <xsl:text>
// The one whose turn it is, if whoever presses plays for it: a person for those that
// have one, the computer for the rest.
let computerPresses = false;

function answering() {
  const </xsl:text><xsl:value-of select="$player" /><xsl:text> = onTurn();
  return computerPresses || </xsl:text><xsl:value-of select="concat($players, '.indexOf(', $player, ')')" /><xsl:text> &lt; people ? </xsl:text><xsl:value-of select="$player" /><xsl:text> : undefined;
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- as a game begins, the first has it -->
  <xsl:template name="first-turn">
    <xsl:if test="$turn-takers">
      <xsl:value-of select="concat('  for (const ', $player, ' of ', $players, ') {&#10;')" />
      <xsl:if test="$hand-kinds/turns"><xsl:value-of select="concat('    ', $player, '.held.length = 0;&#10;    pointAt(', $player, ', ', $player, '.own);&#10;')" /></xsl:if>
      <xsl:value-of select="concat('    ', $player, '.turn = 0;&#10;')" />
      <xsl:if test="$turn-takers/turns/@sprite"><xsl:text>    </xsl:text><xsl:call-template name="show-look"><xsl:with-param name="it" select="$player" /><xsl:with-param name="look" select="$turn-takers/turns/@sprite" /></xsl:call-template><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:value-of select="concat('  }&#10;  giveTurn(', $players, '[0]);&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- who answers a key: const player = answering(); -->
  <xsl:template name="who-answers">
    <xsl:param name="triggers" />
    <xsl:if test="$triggers[@object = $turn-takers/@name]">
      <xsl:value-of select="concat('  const ', $player, ' = ', substring('answering', 1, 9 * boolean($thinking)), substring('onTurn', 1, 6 * not($thinking)), '();&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- <become object="players.current">: of the one whose turn it is -->
  <xsl:template match="become[@object = concat(//turns/../@name, '.current')]" mode="do" priority="3">
    <xsl:value-of select="concat('for (const ', $player, ' of ', $players, ') if (', $player, '.turn')" />
    <xsl:if test="@from"><xsl:value-of select="concat(' &amp;&amp; ', $player, &quot;.look === '&quot;, @from, &quot;'&quot;)" /></xsl:if>
    <xsl:text>) </xsl:text><xsl:call-template name="show-look"><xsl:with-param name="it" select="$player" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
  </xsl:template>
</xsl:stylesheet>
