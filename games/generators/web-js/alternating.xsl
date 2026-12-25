<?xml version="1.0" encoding="UTF-8"?>
<!-- alternating.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- <alternate>: players that take turns, each with a game of their own. What changes in a
     game is put away as the turn passes (<pass />, <out />) and taken up again as it
     comes back. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="alternating" select="//input/alternate" />

  <xsl:template match="input/alternate | alternate/player | player/@state" mode="knows" />
  <xsl:template match="input/alternate" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="$scenes[2]">with more than one scene</xsl:when>
      <xsl:when test="$holders">where cards are held</xsl:when>
      <xsl:when test="$maps/cells">on cells</xsl:when>
      <xsl:when test="$turn-takers">beside players of one game</xsl:when>
      <xsl:when test="player[not(@state)]">with no state for one</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="conditions//pass[not(@*)] | state/timers//pass[not(@*)] | input/pass[not(@*)] | conditions//out | state/timers//out | input/out" mode="knows"><xsl:if test="not($alternating)">where nobody takes turns</xsl:if></xsl:template>

  <xsl:template match="alternate" mode="do">
    <xsl:text>takeTurns([</xsl:text>
    <xsl:for-each select="player"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="$states[@name = current()/@state]" mode="called" /></xsl:for-each>
    <xsl:text>]);</xsl:text>
  </xsl:template>
  <xsl:template match="states//conditions//pass[not(@*)] | state/timers//pass[not(@*)] | input/pass[not(@*)]" mode="do" priority="4">passTurn();</xsl:template>
  <xsl:template match="out" mode="do" priority="2">everyoneIsOut();</xsl:template>
  <xsl:template match="out" mode="asked">everyoneIsOut()</xsl:template>
  <xsl:template match="alternate | out" mode="function-of" />

  <xsl:template name="alternating">
    <xsl:if test="$alternating">
      <xsl:variable name="home"><xsl:apply-templates select="$states[@name = $alternating/preceding-sibling::push[1]/@state] | $states[not($alternating/preceding-sibling::push)][.//alternate]" mode="called" /></xsl:variable>
      <xsl:variable name="unseen" select="$objects[not(sprite or parent::group/sprite or timers)][variables]" />
      <xsl:text>
// Players taking turns, each with a game of their own.
let turns = [];
let turn = 0;

// All that changes in a game: every thing as it is</xsl:text><xsl:if test="$kept">, but what is kept</xsl:if><xsl:if test="$copied">, the copies there are</xsl:if><xsl:text>
// and what is left of each timer.
function putAway() {
  const owners = [...Object.values(states)</xsl:text><xsl:if test="$scenes/timers"><xsl:value-of select="concat(', ', $scene-one)" /></xsl:if><xsl:text>];
  const things = new Set([</xsl:text><xsl:for-each select="$unseen"><xsl:apply-templates select="." mode="called" /><xsl:text>, </xsl:text></xsl:for-each><xsl:text>...Object.values(states).flatMap(state =&gt; state.things).flat()]);
</xsl:text>
      <xsl:if test="$kept">
        <xsl:text>  for (const thing of [</xsl:text>
        <xsl:call-template name="listed"><xsl:with-param name="things" select="$kinds[@name = /game/keeps/keep/@object]" /></xsl:call-template>
        <xsl:text>]) things.delete(thing);&#10;</xsl:text>
      </xsl:if>
      <xsl:text>  owners.push(...things);
  return {
    things: [...things].map(thing =&gt; [thing, { ...thing</xsl:text><xsl:if test="$followers">, onPath: thing.onPath &amp;&amp; { ...thing.onPath }</xsl:if><xsl:text> }]),
    timers: owners.flatMap(({ timers = [] }) =&gt; timers).map(timer =&gt; [timer, timer.left]),
</xsl:text>
      <xsl:if test="$copied"><xsl:text>    copies: [</xsl:text><xsl:for-each select="$copied"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="called" /></xsl:for-each><xsl:text>].map(list =&gt; [list, [...list]]),&#10;</xsl:text></xsl:if>
      <xsl:text>  };
}

function takeUp({ things, timers</xsl:text><xsl:if test="$copied">, copies</xsl:if><xsl:text> }) {
  for (const [thing, was] of things) Object.assign(thing, was);
  for (const [timer, left] of timers) timer.left = left;
</xsl:text>
      <xsl:if test="$copied"><xsl:text>  for (const [list, was] of copies) list.splice(0, list.length, ...was);&#10;  changed = true;&#10;</xsl:text></xsl:if>
      <xsl:text>}

// Every player's game starts as it is now. Each has a state that says whose turn it is.
function takeTurns(players) {
  turns = players.map(state =&gt; ({ state, out: false, game: putAway() }));
  turn = 0;
  beginTurn();
}

function beginTurn() {
</xsl:text>
      <xsl:if test="$played-loops"><xsl:text>  looping.clear();&#10;</xsl:text></xsl:if>
      <xsl:value-of select="concat('  change(stack.slice(0, stack.indexOf(', $home, ') + 1));&#10;  push(turns[turn].state);&#10;')" />
      <xsl:text>}

// The turn to the next one still in, whose game goes on where it was left.
function passTurn() {
  const next = turns.map((_, i) =&gt; (turn + 1 + i) % turns.length).find(i =&gt; !turns[i].out);
  if (next === undefined || next === turn) return;
  change([...stack, turns[next].state]); // what its keys were moving stops before it is put away
  turns[turn].game = putAway();
  turn = next;
  takeUp(turns[turn].game);
  beginTurn();
}
</xsl:text>
      <xsl:if test="//out">
        <xsl:text>
// This player's game is over, and the next still in plays on. Whether there is none.
function everyoneIsOut() {
  if (turns[turn]) turns[turn].out = true;
  if (turns.every(({ out }) =&gt; out)) return true;
  passTurn();
  return false;
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
