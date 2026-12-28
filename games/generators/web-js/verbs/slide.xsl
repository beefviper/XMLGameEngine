<?xml version="1.0" encoding="UTF-8"?>
<!-- slide.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <slide class>: everything of a class as far as it can go one way over the cells of
     its map, or by whole <columns />, those that are bare closed up. <merge>: of two that meet, alike in a number, one is made. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/slide[@class] | slide/@direction | map/group/collisions/collision[not(@edge)]/merge | merge/@variable" mode="knows" />
  <xsl:template match="slide/@class" mode="knows"><xsl:if test="not(. = $maps/group/@class)">of a class no group of a map has</xsl:if></xsl:template>
  <xsl:template match="collision/merge" mode="knows" priority="2">
    <xsl:if test="not(parent::collision/@class = ancestor::group[1]/@class) or count($maps/*[@class = current()/../@class]) != 1">with another kind of thing</xsl:if>
  </xsl:template>

  <xsl:template match="slide/columns[not(node() | @*)]" mode="knows">
    <xsl:variable name="its" select="$maps/group[@class = current()/../@class]" />
    <xsl:choose>
      <xsl:when test="$its/../*[self::object or self::group][not(@class = current()/../@class)]">that hold other things</xsl:when>
      <xsl:when test="$its/../cells/*">of cells that are not square</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- slide(tiles, 'up'), or closeUp(berries, 'left') -->
  <xsl:template match="slide" mode="asked">
    <xsl:value-of select="concat(substring('slide(', 1, 6 * not(columns)), substring('closeUp(', 1, 8 * boolean(columns)))" /><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$maps/*[@class = current()/@class]" /></xsl:call-template>
    <xsl:value-of select="concat(&quot;, '&quot;, @direction, &quot;')&quot;)" />
  </xsl:template>
  <xsl:template match="slide" mode="do"><xsl:apply-templates select="." mode="asked" /><xsl:text>;</xsl:text></xsl:template>
  <xsl:template match="slide" mode="function-of">
    <xsl:if test="//slide/columns"><xsl:text>
// Whole columns one way, as far as the bare ones they pass. Says whether any went.
function closeUp(things, direction) {
  const [across] = ways[direction];
  const held = new Set(things.map(thing =&gt; thing.column));
  let moved = false;
  for (const thing of things) {
    let bare = 0;
    for (let ahead = thing.column + across; thing.map.rows[0][ahead - 1]; ahead += across) {
      if (!held.has(ahead)) bare += 1;
    }
    if (bare) moved = true;
    putInCell(thing, thing.map, thing.column + across * bare, thing.row);
  }
  return moved;
}
</xsl:text></xsl:if>
    <xsl:if test="//action//slide[@class][not(columns)]"><xsl:text>
// All of them one way, each as far as it can: the one furthest that way first, so
// that the rest close up behind it. Says whether any went.
function slide(things, direction) {
  const [across, down] = ways[direction];
  const ahead = thing =&gt; thing.column * across + thing.row * down;
</xsl:text><xsl:if test="//merge"><xsl:text>  merged.clear();
</xsl:text></xsl:if><xsl:text>  let moved = false;
  for (const thing of [...things].sort((one, two) =&gt; ahead(two) - ahead(one))) {
    while (takeStep(thing, direction)) moved = true;
  }
  return moved;
}
</xsl:text></xsl:if>
  </xsl:template>

  <!-- merge(tiles, tile, other, 'value') -->
  <xsl:template match="merge" mode="asked">
    <xsl:param name="it" />
    <xsl:text>merge(</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="called" />
    <xsl:value-of select="concat(', ', $it, &quot;, other, '&quot;)" /><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template><xsl:text>')</xsl:text>
  </xsl:template>
  <xsl:template match="merge" mode="do"><xsl:param name="it" /><xsl:apply-templates select="." mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>;</xsl:text></xsl:template>
  <xsl:template match="merge" mode="function-of">
    <xsl:text>
// Those that have taken in another in this slide.
const merged = new Set();

// Two that have the same number become one that has both, but each only once in
// a slide. Says whether they did.
function merge(things, thing, other, number) {
  if (thing[number] !== other[number] || merged.has(thing) || merged.has(other)) return false;
  thing[number] += other[number];
  things.splice(things.indexOf(other), 1);
  merged.add(thing);
  return true;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
