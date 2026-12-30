<?xml version="1.0" encoding="UTF-8"?>
<!-- marching.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- An animation that keeps a beat: its seconds may change as it goes on, each picture may
     do something as it comes up, and with <stepped /> the thing moves only then, by all
     the way it would have gone since the picture before. A block of them in <lockstep />
     turns back at a side of the window together, and is moved together. By the method
     `block` it is looked for as one thing; by `ripple` one of it moves a tick. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="marching" select="$animations[not(@from or once or then or frame/seconds or frame/hitbox or ../../sprite[2])][stepped or seconds[@update = 'live'] or frame/*[not(self::bitmap)]]" />
  <xsl:variable name="ripples" select="//objects//collisions/lockstep[@method = 'ripple']/../.." />
  <xsl:variable name="as-one" select="//objects//collisions/lockstep[@method = 'block']/../.." />
  <!-- one that ripples only shows its pictures by the beat -->
  <xsl:variable name="stepping" select="$marching/stepped[not(ancestor::group[count(. | $ripples) = count($ripples)])]" />
  <xsl:variable name="striding" select="boolean($stepping | $ripples)" />
  <xsl:variable name="blocks" select="//objects//collisions/lockstep/parent::*/parent::group[not(group or member or object)]" />

  <xsl:template match="animation/stepped | animation/seconds[@update = 'live'] | animation/seconds/@update" mode="knows">
    <xsl:if test="count(ancestor::animation | $marching) != count($marching)">of an animation shown once, or one of several</xsl:if>
  </xsl:template>
  <xsl:template match="animation/frame[bitmap][*[not(self::bitmap or self::seconds or self::hitbox)]]" mode="knows">
    <xsl:if test="count(.. | $marching) != count($marching)">that does something, of an animation shown once, or one of several</xsl:if>
  </xsl:template>

  <xsl:template match="lockstep/@method" mode="knows" />
  <xsl:template match="collisions/lockstep" mode="knows">
    <xsl:choose>
      <xsl:when test="count(../.. | $blocks) != count($blocks)">of what is not one group</xsl:when>
      <xsl:when test="@method = 'ripple' and $stepping">of a ripple beside others that step</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- { beat: () => pace.beat, stepped: true, frames: [...], does: [...] } -->
  <xsl:template match="animation" mode="beating">
    <xsl:param name="indent" />
    <xsl:value-of select="concat('{&#10;', $indent, '  beat: () =&gt; ')" /><xsl:apply-templates select="seconds" mode="value" /><xsl:text>,&#10;</xsl:text>
    <xsl:if test="stepped[count(. | $stepping) = count($stepping)]"><xsl:value-of select="concat($indent, '  stepped: true,&#10;')" /></xsl:if>
    <xsl:value-of select="concat($indent, '  frames: ')" />
    <xsl:choose>
      <xsl:when test="parent::sprite/parent::row">
        <xsl:text>[&#10;</xsl:text>
        <xsl:for-each select="../../../row[sprite]"><xsl:value-of select="concat($indent, '    ')" /><xsl:apply-templates select="sprite/animation" mode="frame-list"><xsl:with-param name="indent" select="concat($indent, '    ')" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:for-each>
        <xsl:value-of select="concat($indent, '  ][row', substring(' % 2', 1, 4 * boolean(../../../row[sprite]/odd)), ']')" />
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="frame-list"><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:text>,&#10;</xsl:text>
    <xsl:if test="frame/*[not(self::bitmap)]">
      <xsl:variable name="it"><xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="one" /></xsl:variable>
      <xsl:value-of select="concat($indent, '  does: [ // as each comes up&#10;')" />
      <xsl:for-each select="frame">
        <xsl:value-of select="concat($indent, '    () =&gt; {')" />
        <xsl:for-each select="*[not(self::bitmap)]"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:for-each>
        <xsl:value-of select="concat(substring(' ', 1, boolean(*[not(self::bitmap)])), '},&#10;')" />
      </xsl:for-each>
      <xsl:value-of select="concat($indent, '  ],&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat($indent, '}')" />
  </xsl:template>
  <xsl:template match="animation" mode="frame-list">
    <xsl:param name="indent" />
    <xsl:text>[</xsl:text>
    <xsl:for-each select="frame/bitmap">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:apply-templates select="." mode="picture-said"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <!-- shard.shown = 0; -->
  <xsl:template match="animation" mode="from-start">
    <xsl:param name="it" />
    <xsl:choose>
      <xsl:when test="count(. | $marching) = count($marching)"><xsl:value-of select="concat(substring-before($it, normalize-space($it)), 'startMarching(', normalize-space($it), ');&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($it, '.shown = 0;&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Rows whose animations differ only in the pictures: one animation, a list a row. -->
  <xsl:variable name="row-pictures" select="//objects//group[row/sprite/animation[count(. | $marching) = count($marching)]][not(row/sprite[not(animation)] or row/sprite[2])]
      [not(row/sprite/animation[width != ../../../row[sprite][1]/sprite/animation/width or height != ../../../row[sprite][1]/sprite/animation/height])]" />

  <xsl:template name="marching">
    <xsl:call-template name="rippling" />
    <xsl:if test="$marching">
      <xsl:text>
// Counts the beat of an animation: each time it is over the next picture comes up</xsl:text>
      <xsl:if test="$marching/frame/*[not(self::bitmap)]">,
// and does what it is to do</xsl:if>
      <xsl:text>.</xsl:text>
      <xsl:if test="$stepping"> What is stepped moves only then, by all the way
// it would have gone since it last did: so many frames' worth.</xsl:if>
      <xsl:text>
function march(thing, seconds) {
  const { animation } = thing;
  const { beat, frames</xsl:text><xsl:if test="$marching/frame/*[not(self::bitmap)]">, does</xsl:if><xsl:if test="$stepping[1] and $marching[not(stepped)]">, stepped</xsl:if><xsl:text> } = animation;
  thing.waited += seconds;
</xsl:text>
      <xsl:if test="$stepping"><xsl:text>  thing.sinceStep += seconds;
  thing.stride = 0;
</xsl:text></xsl:if>
      <xsl:text>  while (thing.waited >= beat() - 1e-4) {
    thing.waited -= beat();
    thing.shown = (thing.shown + 1) % frames.length;
</xsl:text>
      <xsl:if test="$marching/frame/*[not(self::bitmap)]"><xsl:text>    does</xsl:text><xsl:if test="$marching[not(frame/*[not(self::bitmap)])]">?.</xsl:if><xsl:text>[thing.shown]();&#10;</xsl:text></xsl:if>
      <xsl:if test="$stepping"><xsl:text>    if (thing.sinceStep === 0) continue;
    thing.stride = thing.sinceStep / seconds;
    thing.sinceStep = 0;
    thing.steppedFrom = thing.x;
</xsl:text></xsl:if>
      <xsl:text>  }
}

function startMarching(thing) {
  thing.shown = 0;
  thing.waited = 0;
</xsl:text>
      <xsl:if test="$stepping"><xsl:text>  thing.sinceStep = 0;
  thing.stride = 0;
</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
    <xsl:if test="$blocks//collision[@edge]/bounce">
      <xsl:text>
// A block of things turns back at a side of the window together</xsl:text>
      <xsl:if test="$stepping[ancestor::group[count(. | $blocks) = count($blocks)]]">, out of the step that took
// it there</xsl:if>
      <xsl:text>; not when it is on its way back already.
function turnBack(block, side) {
  const [{ velocityX }] = block;
  if (side === 'right' ? velocityX &lt;= 0 : velocityX >= 0) return false;
  for (const thing of block) {
    thing.velocityX = -velocityX;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$blocks[not(.//stepped)] and $stepping[ancestor::group[count(. | $blocks) = count($blocks)]]"><xsl:text>    if (thing.stride) thing.x = thing.steppedFrom;&#10;</xsl:text></xsl:when>
        <xsl:when test="$stepping[ancestor::group[count(. | $blocks) = count($blocks)]]"><xsl:text>    thing.x = thing.steppedFrom;&#10;</xsl:text></xsl:when>
      </xsl:choose>
      <xsl:text>  }
  return true;
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- A side of the window turns the whole block once, and the rest of the rule is done
       only as it does. -->
  <xsl:template match="group[collisions/lockstep]/collisions/collision[@edge = 'horizontal' or @edge = 'left' or @edge = 'right']/bounce" mode="knows">
    <xsl:if test="node()">with a share, in lockstep</xsl:if>
  </xsl:template>
  <xsl:template match="group[collisions/lockstep]/collisions/collision[@edge = 'all' or @edge = 'top' or @edge = 'bottom' or @edge = 'vertical']/bounce" mode="knows">at the top or bottom, in lockstep</xsl:template>
  <xsl:template match="group[collisions/lockstep]/collisions/collision[@edge]/bounce" mode="asked" priority="3"><xsl:text>turnBack(</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="called" />, side)</xsl:template>
  <xsl:template match="group[collisions/lockstep]/collisions/collision[@edge]/bounce" mode="do" priority="3"><xsl:apply-templates select="." mode="asked" />;</xsl:template>
  <xsl:template match="group[collisions/lockstep/@method = 'ripple']/collisions/collision/move" mode="do" priority="4">
    <xsl:text>roundOf(</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="called" /><xsl:text>).asked</xsl:text>
    <xsl:choose>
      <xsl:when test="@direction = 'left'">X -= </xsl:when>
      <xsl:when test="@direction = 'right'">X += </xsl:when>
      <xsl:when test="@direction = 'up'">Y -= </xsl:when>
      <xsl:otherwise>Y += </xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="value" /><xsl:text>;</xsl:text>
  </xsl:template>
  <xsl:template match="group[collisions/lockstep]/collisions/collision/move" mode="do" priority="3">
    <xsl:text>for (const each of </xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="called" /><xsl:text>) each</xsl:text>
    <xsl:choose>
      <xsl:when test="@direction = 'left'">.x -= </xsl:when>
      <xsl:when test="@direction = 'right'">.x += </xsl:when>
      <xsl:when test="@direction = 'up'">.y -= </xsl:when>
      <xsl:otherwise>.y += </xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="value" /><xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:template name="rippling">
    <xsl:if test="$ripples">
      <xsl:text>
// The round of a block that ripples: whose turn is next, how far each goes in it, what
// is added to the next one, and the ticks owed.
const rounds = new Map();

function roundOf(block) {
  if (!rounds.has(block)) rounds.set(block, { next: 0, stepX: 0, stepY: 0, askedX: 0, askedY: 0, owed: 0 });
  return rounds.get(block);
}

// One of a block goes a tick (a sixtieth of a second), the last first, by as far as all
// of them would have gone in a tick each: so the fewer are left the faster they go.
function rippleOn(block, seconds) {
  if (!current().things.flat().includes(block[0])) return; // it stands while another state is on
  const there = block.filter(thing => </xsl:text><xsl:choose><xsl:when test="$hides">thing.visible</xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose><xsl:text>);
  if (!there.length) return;
  const round = roundOf(block);
  for (round.owed += seconds * 60; round.owed > 1 - 1e-4; --round.owed) {
    let mover = there.findLast(thing => block.indexOf(thing) &lt; round.next);
    if (!mover) {
      round.stepX = there[0].velocityX * block.length / 60 + round.askedX;
      round.stepY = there[0].velocityY * block.length / 60 + round.askedY;
      round.askedX = 0;
      round.askedY = 0;
      mover = there.at(-1);
    }
    round.next = block.indexOf(mover);
    mover.x += round.stepX;
    mover.y += round.stepY;
  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in firstMeeting(): what touches one of a block is within all of it -->
  <xsl:template name="around-blocks">
    <xsl:if test="$as-one"><xsl:text>
// The box that all of a block's moves in the time are in, by each of the block: it is
// worked out once, since they all move alike.
function blocksAround(</xsl:text><xsl:if test="not($whole)">seconds</xsl:if><xsl:text>) {
  const around = new Map();
  for (const block of [</xsl:text><xsl:for-each select="$as-one"><xsl:if test="position() > 1">, </xsl:if><xsl:apply-templates select="." mode="called" /></xsl:for-each><xsl:text>]) {
    const there = block</xsl:text><xsl:if test="$hides">.filter(thing => thing.visible)</xsl:if><xsl:text>;
    if (!there.length) continue;
    const reach = reachOf(there[0]</xsl:text><xsl:value-of select="$in-time" /><xsl:text>);
    const box = {
      left: Math.min(...there.map(thing => thing.x)) - reach,
      top: Math.min(...there.map(thing => thing.y)) - reach,
      right: Math.max(...there.map(thing => thing.x + thing.width)) + reach,
      bottom: Math.max(...there.map(thing => thing.y + thing.height)) + reach,
    };
    for (const thing of there) around.set(thing, box);
  }
  return around;
}

// Whether one of a pair is in a block that the other, or the side of the window, is
// nowhere near.
function isApart({ thing, other }, around</xsl:text><xsl:value-of select="$in-time" /><xsl:text>) {
  const its = around.get(thing);
  const others = around.get(other);
  if (its === others) return false;
  if (!other) return its.left > 0 &amp;&amp; its.top > 0 &amp;&amp; its.right &lt; windowWidth &amp;&amp; its.bottom &lt; windowHeight;
  return !isOver(its ?? reachBox(thing</xsl:text><xsl:value-of select="$in-time" /><xsl:text>), others ?? reachBox(other</xsl:text><xsl:value-of select="$in-time" /><xsl:text>));
}
</xsl:text></xsl:if>
  </xsl:template>

  <!-- What moves by steps does not come to a side of the window but is past it. -->
  <xsl:variable name="steppers" select="($stepping/ancestor::*[self::object or self::group][1] | $ripples)[ancestor-or-self::*/collisions/collision[@edge]]" />
  <xsl:template name="step-past-sides">
    <xsl:text>  // what moves by steps is past a side of the window at once
  for (const thing of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$steppers" /></xsl:call-template><xsl:text>) {
</xsl:text><xsl:if test="$hides"><xsl:text>    if (!thing.visible) continue;&#10;</xsl:text></xsl:if><xsl:text>    const past = {
      left: thing.x &lt; 0,
      right: thing.x + thing.width > windowWidth,
      top: thing.y &lt; 0,
      bottom: thing.y + thing.height > windowHeight,
    };
    for (const side in past) if (past[side]) thing.atEdge(thing, side);
  }
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
