<?xml version="1.0" encoding="UTF-8"?>
<!-- states.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The game's states: a record each of what is there in it, in drawing order,
     and the functions it has. They are in a stack, the last one played;
     push and pop change it. A game of one state that never starts over needs
     none of this, and has its things and keys on their own. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/states | states/state | state/@name | states/objects" mode="knows" />
  <xsl:template match="state/shows | shows/show | show/@object | show/@state" mode="knows" />
  <xsl:template match="game/keeps | keeps/keep | keep/@object" mode="knows" />
  <xsl:template match="keep[not(@object = //objects/object/@name)]" mode="knows" priority="2"><xsl:if test="not($kinds[@name = current()/@object][member][not(sprite[2])])">of a group</xsl:if></xsl:template>

  <xsl:variable name="states" select="/game/states/state" />
  <xsl:variable name="staged" select="boolean($states[2] or $states/timers or $states/conditions or $states/scenes or $playing or //objects//group/@copies or //input[@axis] or //input//reset or //maze or /game/keeps or //darkness or //entry or //menu or //talks)" />
  <xsl:variable name="starts-over" select="boolean(//input//reset[not(@*)] or //condition//reset[not(@*)][ancestor::conditions] or //timers//demo or //talks//reset[not(@*)])" />
  <xsl:variable name="kept" select="($objects | $kinds)[@name = /game/keeps/keep/@object]" />

  <!-- states.playing -->
  <xsl:template match="state" mode="called">
    <xsl:text>states.</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="state" mode="function-name">
    <xsl:param name="does" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' ', $does)" /></xsl:call-template>
  </xsl:template>

  <!-- What is there in it: its own objects, and the others it shows. -->
  <xsl:template name="lists">
    <xsl:param name="there" />
    <xsl:param name="before" />
    <xsl:param name="between" />
    <xsl:param name="after" />
    <xsl:variable name="moves" select="$there[count(. | $moving) = count($moving)]" />
    <xsl:variable name="touching" select="$moves[collisions]" />
    <xsl:value-of select="concat($before, 'things', $between, '[')" /><xsl:call-template name="listed"><xsl:with-param name="things" select="$there[sprite or tie or member/sprite or timers][count(. | $seen-packs | $hand-kinds) != count($seen-packs | $hand-kinds)]" /><xsl:with-param name="as-lists" select="boolean($maps or $gathered or $seen-holders)" /></xsl:call-template><xsl:call-template name="held-lists"><xsl:with-param name="there" select="$there" /></xsl:call-template><xsl:value-of select="concat(']', $after)" />
    <xsl:if test="$moving and (count($moves) != count($there) or $maps and $there[self::group] and not($gathered))">
      <xsl:value-of select="concat($before, 'moving', $between, '[')" /><xsl:call-template name="listed"><xsl:with-param name="things" select="$moves" /><xsl:with-param name="as-lists" select="boolean($gathered)" /></xsl:call-template><xsl:value-of select="concat(']', $after)" />
    </xsl:if>
    <xsl:if test="$touches and count($touching) != count($moves)">
      <xsl:value-of select="concat($before, 'solid', $between, '[')" /><xsl:call-template name="listed"><xsl:with-param name="things" select="$touching" /><xsl:with-param name="as-lists" select="boolean($gathered)" /></xsl:call-template><xsl:value-of select="concat(']', $after)" />
    </xsl:if>
  </xsl:template>

  <xsl:template match="state" mode="record">
    <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: {&#10;</xsl:text>
    <xsl:call-template name="lists">
      <xsl:with-param name="there" select="$kinds[ancestor::state[1][generate-id() = generate-id(current())] or ancestor-or-self::*[self::object or self::group]/@name = current()/shows/show/@object][sprite or tie or member/sprite or timers or holds and position]" />
      <xsl:with-param name="before" select="'    '" /><xsl:with-param name="between" select="': '" /><xsl:with-param name="after" select="',&#10;'" />
    </xsl:call-template>
    <xsl:if test="shows/show/@state">
      <xsl:text>    behind: [</xsl:text>
      <xsl:for-each select="shows/show/@state">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:text>'</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="." /></xsl:call-template><xsl:text>'</xsl:text>
      </xsl:for-each>
      <xsl:text>],&#10;</xsl:text>
    </xsl:if>
    <xsl:apply-templates select="." mode="darkness-field" />
    <xsl:variable name="state" select="." />
    <xsl:if test="inputs//trigger[count(. | $held) = count($held)]"><xsl:text>    steer: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'steer'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:if test="inputs//trigger[count(. | $driven) = count($driven)]"><xsl:text>    drive: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'drive'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:if test="inputs//input[@on = 'hold']"><xsl:text>    whileDown: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'while down'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:if test="inputs//input[count(. | $let-go) = count($let-go)]">
      <xsl:variable name="let-go"><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'let go'" /></xsl:apply-templates></xsl:variable>
      <xsl:choose>
        <xsl:when test="inputs//undo"><xsl:value-of select="concat('    letGo: key =&gt; undoable(() =&gt; ', $let-go, '(key)),&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('    letGo: ', $let-go, ',&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="inputs//trigger[count(. | $going-on) = count($going-on)]"><xsl:text>    hold: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'hold'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:if test="inputs//input/*[count(. | $pressed) = count($pressed)]">
      <xsl:variable name="press"><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'press'" /></xsl:apply-templates></xsl:variable>
      <xsl:choose>
        <xsl:when test="inputs//undo"><xsl:value-of select="concat('    press: key =&gt; undoable(() =&gt; ', $press, '(key)),&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('    press: ', $press, ',&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="music"><xsl:value-of select="concat(&quot;    music: '&quot;, music/@sound, &quot;',&#10;&quot;)" /></xsl:if>
    <xsl:if test="inputs//input/@axis"><xsl:text>    point: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'point'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:if test="scenes/scene/conditions and not(conditions/condition)"><xsl:value-of select="concat('    conditions: () =&gt; ', $scene-one, '.conditions', substring('?.', 1, 2 * boolean(scenes/scene[not(conditions)])), '(),&#10;')" /></xsl:if>
    <xsl:if test="conditions/condition"><xsl:text>    conditions: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'conditions'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:if test="count(computer | $playing) = count($playing) and computer and (not($thinks) or $route-holds and computer/condition/hold)"><xsl:text>    computer: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'computer'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:apply-templates select="timers[timer]" mode="record"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:text>  },&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="states">
    <xsl:if test="$staged">
      <xsl:text>&#10;// The states: what is there in each, in the order it is drawn, and what it does.&#10;</xsl:text>
      <xsl:if test="$moving and $states[$kinds[ancestor::state[1]][count(. | $moving) != count($moving)]]"><xsl:text>// Only some of it moves.&#10;</xsl:text></xsl:if>
      <xsl:if test="$states/shows/show/@state"><xsl:text>// What is behind one is drawn too, standing still.&#10;</xsl:text></xsl:if>
      <xsl:text>const states = {&#10;</xsl:text>
      <xsl:apply-templates select="$states" mode="record" />
      <xsl:text>};

// The last state here is the one played.
let stack = [</xsl:text><xsl:apply-templates select="$states[1]" mode="called" /><xsl:text>];

function current() {
  return stack[stack.length - 1];
}
</xsl:text>
      <xsl:if test="//push or //pop or $starts-over">
        <xsl:choose>
          <xsl:when test="$held">
            <xsl:text>
// Another state is played: a key that is down stops moving what it moved in the
// last one, and starts moving what it moves in this one.
function change(next) {
  const down = [...held];
  held.clear();
  for (const key of down) current().steer?.(key);
  stack = next;
  for (const key of down) held.add(key);
  for (const key of down) current().steer?.(key);
</xsl:text><xsl:if test="$live/ancestor::state"><xsl:text>  followAll();&#10;</xsl:text></xsl:if><xsl:if test="$while-down or $let-go"><xsl:text>  pressedHere.clear();&#10;</xsl:text></xsl:if><xsl:call-template name="steps-end" /><xsl:if test="$going-on"><xsl:text>  current().hold?.();&#10;</xsl:text></xsl:if><xsl:text>}
</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:text>
function change(next) {
  stack = next;
</xsl:text><xsl:if test="$live/ancestor::state"><xsl:text>  followAll();&#10;</xsl:text></xsl:if><xsl:if test="$while-down or $let-go"><xsl:text>  pressedHere.clear();&#10;</xsl:text></xsl:if><xsl:call-template name="steps-end" /><xsl:if test="$going-on"><xsl:text>  current().hold?.();&#10;</xsl:text></xsl:if><xsl:text>}
</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:apply-templates select="(//push)[1] | (//pop[not(@state)])[1] | (//pop[@state])[1]" mode="state-verb" />
      <xsl:if test="$starts-over">
        <xsl:text>&#10;// Everything as it started</xsl:text><xsl:if test="$kept"> but what is kept</xsl:if><xsl:text>, from the first state.&#10;function newGame() {&#10;</xsl:text>
        <xsl:if test="$played-loops"><xsl:text>  looping.clear();&#10;</xsl:text></xsl:if>
        <xsl:call-template name="randoms-again" />
        <xsl:if test="$kept">
          <xsl:text>  </xsl:text><xsl:if test="$demo">if (!demoPlaying) </xsl:if><xsl:text>keep();&#10;</xsl:text>
        </xsl:if>
        <xsl:for-each select="($begun | $renewed-whole)[count(. | $scene-things) != count($scene-things)]">
          <xsl:text>  </xsl:text><xsl:apply-templates select="." mode="begin-name" /><xsl:text>();&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="$copied[not(ancestor-or-self::*/@in)]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="begin" /></xsl:for-each>
        <xsl:for-each select="$maps[not(@in)]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="begin" /></xsl:for-each>
        <xsl:call-template name="first-scene"><xsl:with-param name="indent" select="'  '" /></xsl:call-template>
        <xsl:if test="$holders"><xsl:text>  dealOut();&#10;</xsl:text></xsl:if>
        <xsl:if test="$switches"><xsl:text>  Object.assign(view, { at: 0, from: undefined });&#10;</xsl:text></xsl:if>
        <xsl:if test="$marks/self::last"><xsl:text>  lastMove = [];&#10;</xsl:text></xsl:if>
        <xsl:if test="$moved"><xsl:call-template name="positions-again" /></xsl:if>
        <xsl:if test="$routed and $picker"><xsl:text>  letGo(</xsl:text><xsl:apply-templates select="$picker" mode="called" /><xsl:text>);&#10;</xsl:text></xsl:if>
        <xsl:if test="$pips-read"><xsl:text>  countPips();&#10;</xsl:text></xsl:if>
        <xsl:if test="$turn-begins"><xsl:text>  startTurns();&#10;</xsl:text></xsl:if>
        <xsl:if test="$cards-back"><xsl:text>  undoSteps = [];&#10;</xsl:text></xsl:if>
        <xsl:if test="$talks"><xsl:text>  endTalk();&#10;</xsl:text></xsl:if>
        <xsl:if test="$talks//once"><xsl:text>  answersGiven.clear();&#10;</xsl:text></xsl:if>
        <xsl:if test="$menus"><xsl:text>  startMenus();&#10;</xsl:text></xsl:if>
        <xsl:if test="$alternating"><xsl:text>  turns = [];&#10;</xsl:text></xsl:if>
        <xsl:text>  change([</xsl:text><xsl:apply-templates select="$states[1]" mode="called" /><xsl:text>]);&#10;</xsl:text>
        <xsl:if test="$states/timers"><xsl:text>  startTimers(</xsl:text><xsl:apply-templates select="$states[1]" mode="called" /><xsl:text>);&#10;</xsl:text></xsl:if>
        <xsl:text>}&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$kept"><xsl:call-template name="keeping" /></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- What is kept: each object's look and numbers. -->
  <xsl:template name="keeping">
    <xsl:text>&#10;// What is kept from one game to the next, and in the browser until the next visit.&#10;function kept() {&#10;  return {&#10;</xsl:text>
    <xsl:for-each select="$kept">
      <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
      <xsl:if test="self::group"><xsl:value-of select="concat('    ', $it, ': ', $it, '.map(')" /><xsl:apply-templates select="." mode="numbers-of" /><xsl:text>),&#10;</xsl:text></xsl:if>
      <xsl:if test="not(self::group)">
      <xsl:value-of select="concat('    ', $it, ': { ')" />
      <xsl:if test="sprite[2]"><xsl:value-of select="concat('look: ', $it, '.look')" /></xsl:if>
      <xsl:for-each select="variables/variable">
        <xsl:if test="position() &gt; 1 or ../../sprite[2]">, </xsl:if>
        <xsl:variable name="field"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat($field, ': ', $it, '.', $field)" />
      </xsl:for-each>
      <xsl:if test="words or entry"><xsl:value-of select="concat(substring(', ', 1, 2 * boolean(variables/variable or sprite[2])), 'word: ', $it, '.word')" /></xsl:if>
      <xsl:text> },&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:text>  };&#10;}&#10;&#10;function putBack(saved) {&#10;</xsl:text>
    <xsl:for-each select="$kept">
      <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="self::group"><xsl:value-of select="concat('  ', $it, '.forEach((one, i) =&gt; Object.assign(one, saved.', $it, '?.[i]));&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('  Object.assign(', $it, ', saved.', $it, ');&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>}

// A browser may refuse to keep anything; the game plays on without.
function keep() {
  try {
    localStorage.setItem('</xsl:text><xsl:value-of select="$name" /><xsl:text>', JSON.stringify(kept()));
  } catch {}
}

function remember() {
  try {
    putBack(JSON.parse(localStorage.getItem('</xsl:text><xsl:value-of select="$name" /><xsl:text>')) ?? {});
  } catch {}
}
addEventListener('pagehide', </xsl:text>
    <xsl:choose>
      <xsl:when test="$demo">() => { if (!demoPlaying) keep(); }</xsl:when>
      <xsl:otherwise>keep</xsl:otherwise>
    </xsl:choose>
    <xsl:text>);&#10;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
