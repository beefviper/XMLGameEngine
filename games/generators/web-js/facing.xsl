<?xml version="1.0" encoding="UTF-8"?>
<!-- facing.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <facing> of what keys move: it faces the way its last key sent it, and is aimed
     across the corner while it goes both ways; what it fires goes there
     (verbs/fire.xsl). The page has one function for it:

       function faceAhead(thing, key, ways) -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="facing-ahead" select="$kinds[facing][not(maze)][.//fire][actions/action[move]/@name = $held/@action]" />

  <xsl:template name="face-ahead">
    <xsl:param name="among" />
    <xsl:for-each select="$objects[count((self::object | self::member/parent::group) | $facing-ahead) = count($facing-ahead)][@name = $among/@object]">
      <xsl:variable name="its" select="$among[@object = current()/@name]" />
      <xsl:variable name="moves" select="(. | self::member/parent::group)/actions/action/move" />
      <xsl:text>  faceAhead(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>, key, {&#10;</xsl:text>
      <xsl:for-each select="$moves[not(@direction = ../preceding-sibling::action/move/@direction)]">
        <xsl:value-of select="concat('    ', @direction, ': [')" />
        <xsl:call-template name="key-list"><xsl:with-param name="triggers" select="$its[@action = $moves[@direction = current()/@direction]/../@name]" /></xsl:call-template>
        <xsl:text>],&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>  });&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="facing">
    <xsl:if test="$facing-ahead">
      <xsl:text>
// A thing faces the way the key just pressed sends it, or the only way left as one is
// let go; while it goes across and up or down it is aimed between the two.
function faceAhead(thing, key, ways) {
  const pressed = Object.keys(ways).find(way =&gt; ways[way].includes(key));
  if (!pressed) return;
  const goes = way =&gt; (ways[way] ?? []).some(one =&gt; held.has(one));
  const x = goes('right') - goes('left');
  const y = goes('down') - goes('up');
  if (held.has(key)) thing.facing = pressed;
  else if (!x !== !y) thing.facing = x ? (x &gt; 0 ? 'right' : 'left') : y &gt; 0 ? 'down' : 'up';
  if (x &amp;&amp; y) thing.aim = { x: x * Math.SQRT1_2, y: y * Math.SQRT1_2 };
  else if (held.has(key) || x || y) thing.aim = undefined;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
