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
    <xsl:for-each select="$changeable">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:if test="not(self::group)">[</xsl:if><xsl:apply-templates select="." mode="called" /><xsl:if test="not(self::group)">]</xsl:if>
    </xsl:for-each>
    <xsl:text>];

// The presses that changed something, each with the lists as they were.
let undoSteps = [];

// Does what a press does, so that it can be taken back.
function undoable(press) {
  const before = undoSteps;
  const lists = changeable.map(list =&gt; list.map(thing =&gt; [thing, { ...thing }]));
  press();
  if (undoSteps !== before) return; // it was the undoing itself, or the start of something new
  const step = lists.map((were, index) =&gt; sameThings(were, changeable[index]) ? undefined : were);
  if (step.some(Boolean)) undoSteps.push(step);
}

function sameThings(were, things) {
  return were.length === things.length
    &amp;&amp; were.every(([, was], index) =&gt; Object.keys(was).every(key =&gt; </xsl:text>
    <!-- one made again has the same looks, written out again -->
    <xsl:if test="$changeable[self::group and parent::map and sprite[2]]">key === 'looks' || </xsl:if>
    <xsl:text>was[key] === things[index][key]));
}

// The last press that changed something, taken back.
function undo() {
  if (!undoSteps.length) return;
  undoSteps[undoSteps.length - 1].forEach((were, index) =&gt; {
    const list = changeable[index];
    if (were) list.splice(0, list.length, ...were.map(([thing, was]) =&gt; Object.assign(thing, was)));
  });
  undoSteps = undoSteps.slice(0, -1);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
