<?xml version="1.0" encoding="UTF-8"?>
<!-- turns.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Players taking turns (<alternate>, <pass />, <out />), as windows-cpp-shape's
     turns.xsl writes them (arcade.xsl covers them): each plays a game of
     their own. A game here is the page's own variables, so a player's is a
     copy of those of them that are not kept (thisGame()); the others'
     wait in a list as they were left, each knowing whose it is, and come
     back in turn: alternate(), pass(), out(). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:template match="alternate" mode="do">alternate();</xsl:template>
  <xsl:template match="pass[not(ancestor::group[turns])][not(@object)]" mode="do">pass();</xsl:template>
  <xsl:template match="pass[@object]" mode="do">giveTurn((turn + 1) % <xsl:value-of select="count($turn-takers[1]/member)" />);</xsl:template>
  <!-- what follows only once no one is left -->
  <xsl:template match="out" mode="do">if (!out()) { return; }</xsl:template>

  <!-- entry, dragonfly, ..., screens, player: what a player's game is -->
  <xsl:template name="turn-names">
    <xsl:variable name="names">
      <xsl:for-each select="($things | $records)[not(@name = $kept/@name)]">
        <n><xsl:call-template name="object-name" /></n>
      </xsl:for-each>
      <xsl:for-each select="$swarms">
        <n><xsl:call-template name="object-name" /></n>
        <xsl:if test="../../timers/timer[after][follow]"><n><xsl:call-template name="sending-name" /></n></xsl:if>
      </xsl:for-each>
      <xsl:for-each select="$fired | $scattered">
        <n><xsl:call-template name="fired-list-name" /></n>
      </xsl:for-each>
      <xsl:for-each select="$state-timers">
        <n><xsl:call-template name="timer-name" /></n>
      </xsl:for-each>
      <xsl:for-each select="$timed-screens">
        <n><xsl:call-template name="screen-time" /></n>
      </xsl:for-each>
      <n>screens</n>
      <n>player</n>
    </xsl:variable>
    <xsl:for-each select="exsl:node-set($names)/n">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:value-of select="." />
    </xsl:for-each>
  </xsl:template>

  <!-- the turn screens' clocks back to the start, then the one whose turn it is -->
  <xsl:template name="whose-turn">
    <xsl:param name="players" />
    <xsl:for-each select="$players">
      <xsl:variable name="state" select="$states[@name = current()/@state]" />
      <xsl:if test="count($state | $timed-screens) = count($timed-screens)">
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="screen-time"><xsl:with-param name="state" select="$state" /></xsl:call-template>
        <xsl:text> = 0;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:text>&#9;screens.push(</xsl:text>
    <xsl:for-each select="$players">
      <xsl:if test="position() &lt; last()"><xsl:value-of select="concat('player === ', position(), ' ? ')" /></xsl:if>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="@state" /></xsl:call-template>
      <xsl:if test="position() &lt; last()"> : </xsl:if>
    </xsl:for-each>
    <xsl:text>);&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="turn-functions">
    <xsl:for-each select="$turn-takers">
      <xsl:variable name="off" select="@sprite" />
      <xsl:value-of select="concat('&#10;// Whose turn it is of the ', @name, ', from 0: ')" />
      <xsl:for-each select="member">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat(@name, ' ', position() - 1)" />
      </xsl:for-each>
      <xsl:text>.&#10;let turn = 0;&#10;&#10;</xsl:text>
      <xsl:value-of select="concat('// The turn to one of the ', @name, ': theirs shows its first look, the rest ', $off, '.&#10;function giveTurn(to) {&#10;&#9;turn = to;&#10;')" />
      <xsl:for-each select="member">
        <xsl:variable name="thing" select="$things[@name = current()/@name]" />
        <xsl:value-of select="concat('&#9;', @name, '.look = turn === ', position() - 1, ' ? ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$thing" /><xsl:with-param name="look" select="$thing/sprite[1]/@name" /></xsl:call-template>
        <xsl:text> : </xsl:text>
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$thing" /><xsl:with-param name="look" select="$off" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>}&#10;giveTurn(0);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$alternates">
      <xsl:variable name="players" select="player" />
      <xsl:variable name="names"><xsl:call-template name="turn-names" /></xsl:variable>
      <xsl:text>
// Players taking turns: the others' games as they were left, the next
// first, and whose game this is, from 1.
let others = [];
let player = 0;

// This player's game, all of it but what is kept: a copy.
function thisGame() {
</xsl:text>
      <xsl:value-of select="concat('&#9;return structuredClone({ ', $names, ' });&#10;}&#10;')" />
      <xsl:text>
// Players take turns from here, each a game of their own as it is now.
function alternate() {
	others = [];
	player = 1;
</xsl:text>
      <xsl:value-of select="concat('&#9;for (let next = 2; next &lt;= ', count($players), '; ++next) { others.push({ ...thisGame(), player: next }); }&#10;')" />
      <xsl:call-template name="whose-turn"><xsl:with-param name="players" select="$players" /></xsl:call-template>
      <xsl:text>}

// The turn to the next player: this game put away as it is, theirs back.
function pass() {
	if (others.length === 0) { return; }
	const next = others.shift();
	others.push(thisGame());
	bringBack(next);
}

// This player out: the next one's game back, or false with no one left.
function out() {
	if (others.length === 0) {
		player = 0;
		return true;
	}
	bringBack(others.shift());
	return false;
}

// Another player's game in place of this one, and the screen saying whose turn it is.
function bringBack(game) {
</xsl:text>
      <xsl:value-of select="concat('&#9;({ ', $names, ' } = game);&#10;')" />
      <xsl:call-template name="whose-turn"><xsl:with-param name="players" select="$players" /></xsl:call-template>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
