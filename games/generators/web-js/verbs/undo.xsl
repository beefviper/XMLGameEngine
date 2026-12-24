<?xml version="1.0" encoding="UTF-8"?>
<!-- undo.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <undo />: everything a press changed is put back as it was. The things of the
     state that a press can change are looked at before and after each one. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="input/undo[not(node() | @*)]" mode="knows">
    <xsl:if test="ancestor::state[1]//chain">of things that follow another</xsl:if>
  </xsl:template>

  <xsl:template match="undo" mode="do">undo();</xsl:template>

  <!-- cards that go from pile to pile, and the hand they go by -->
  <xsl:variable name="cards-back" select="//undo and $seen-holders" />
  <xsl:variable name="hand-back"><xsl:if test="$cards-back"><xsl:apply-templates select="$hands[1]" mode="called" /></xsl:if></xsl:variable>

  <!-- What a press changes: by a verb of a key, an action or a touch, or, when a
       key starts the scene again, all that starts with it. -->
  <xsl:variable name="undone" select="$states[inputs//undo]" />
  <xsl:variable name="by-press" select="//inputs//* | //action//* | //collision//*" />
  <xsl:variable name="again" select="$undone/inputs//reset[@way or @scene]" />
  <xsl:variable name="changeable" select="($kinds | $objects[self::member])[ancestor::state[count(. | $undone) = count($undone)] or parent::objects/parent::states][
      parent::map and (.//hop or .//go or @class = //slide/@class or @name = $by-press[self::spawn]/@object or @class = $maps//collision[shove]/@class or $maps//collision[shove][not(@class)])
      or $again and ancestor-or-self::*/@in and (sprite[2] or variables)
      or @name = $by-press[self::become]/@object or .//become[not(@object)] or .//*[@who = 'self']
      or key('changed', @name)[count(. | $by-press) = count($by-press)]]" />

  <xsl:template match="undo" mode="function-of">
    <xsl:text>
// What a press can change, in lists.
const changeable = [</xsl:text>
    <xsl:if test="$cards-back">...piles.map(({ has }) =&gt; has)<xsl:if test="$hands"><xsl:value-of select="concat(', ', $hand-back, '.held')" /></xsl:if></xsl:if>
    <xsl:for-each select="$changeable[count(. | $hands | $seen-packs) != count($hands | $seen-packs)]">
      <xsl:if test="position() &gt; 1 or $cards-back">, </xsl:if>
      <xsl:if test="not(self::group)">[</xsl:if><xsl:apply-templates select="." mode="called" /><xsl:if test="not(self::group)">]</xsl:if>
    </xsl:for-each>
    <xsl:text>];

// The presses that changed something, each with the lists as they were.
let undoSteps = [];

</xsl:text>
    <xsl:choose>
      <xsl:when test="$hands"><xsl:text>// How all was before the press that took up what the hand holds.
let begun;

// Does what a press does, so that it can be taken back: taking cards up and laying
// them is one step.
function undoable(press) {
  const before = undoSteps;
  begun ??= {
    lists: changeable.map(list =&gt; list.map(thing =&gt; [thing, { ...thing }])),
    hand: { ...</xsl:text><xsl:value-of select="$hand-back" /><xsl:text> },
  };
  press();
  if (undoSteps === before &amp;&amp; </xsl:text><xsl:value-of select="$hand-back" /><xsl:text>.held.length) return;
  const { lists } = begun;
  begun = undefined;
  if (undoSteps !== before) return; // it was the undoing itself, or the start of something new
  const step = lists.map((were, index) =&gt; sameThings(were, changeable[index]) ? undefined : were);
  if (step.some(Boolean)) undoSteps.push(step);
}
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>// Does what a press does, so that it can be taken back.
function undoable(press) {
  const before = undoSteps;
  const lists = changeable.map(list =&gt; list.map(thing =&gt; [thing, { ...thing }]));
  press();
  if (undoSteps !== before) return; // it was the undoing itself, or the start of something new
  const step = lists.map((were, index) =&gt; sameThings(were, changeable[index]) ? undefined : were);
  if (step.some(Boolean)) undoSteps.push(step);
}
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>
function sameThings(were, things) {
  return were.length === things.length
    &amp;&amp; were.every(([, was], index) =&gt; Object.keys(was).every(key =&gt; </xsl:text>
    <!-- one made again has the same looks, written out again -->
    <xsl:if test="$changeable[self::group and parent::map and sprite[2]]">key === 'looks' || </xsl:if>
    <xsl:if test="$hands">key === 'home' || </xsl:if>
    <xsl:text>was[key] === things[index][key]));
}

// The last press that changed something, taken back</xsl:text><xsl:if test="$hands">, or what the hand holds</xsl:if><xsl:text>.
function undo() {
</xsl:text><xsl:if test="$hands"><xsl:text>  if (</xsl:text><xsl:value-of select="$hand-back" /><xsl:text>.held.length) {
    bringBack(begun.lists);
    Object.assign(</xsl:text><xsl:value-of select="$hand-back" /><xsl:text>, begun.hand);
    return;
  }
</xsl:text></xsl:if><xsl:text>  if (!undoSteps.length) return;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$hands"><xsl:text>  bringBack(undoSteps.at(-1));
  undoSteps = undoSteps.slice(0, -1);
}

function bringBack(step) {
  step.forEach((were, index) =&gt; {</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  undoSteps[undoSteps.length - 1].forEach((were, index) =&gt; {</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>
    const list = changeable[index];
    if (were) list.splice(0, list.length, ...were.map(([thing, was]) =&gt; Object.assign(thing, was)));
  });
</xsl:text><xsl:if test="not($hands)"><xsl:text>  undoSteps = undoSteps.slice(0, -1);&#10;</xsl:text></xsl:if><xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
