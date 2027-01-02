<?xml version="1.0" encoding="UTF-8"?>
<!-- filled.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <filled>: a bar. Once a frame fillBars says how full each of them is and how that
     part looks; drawing one clips its picture to the two parts. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="bars" select="$kinds[filled]" />
  <xsl:variable name="bar-rows" select="$bars/self::group" />
  <xsl:variable name="bar-pictures" select="$bars/filled/*/bitmap" />
  <xsl:variable name="bars-recolored" select="$bars[sprite/bitmap]/filled/*/color" />

  <xsl:template match="object/filled | group/filled" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of what is in a map</xsl:when>
      <xsl:when test="$screen">beside a screen method=</xsl:when>
      <xsl:when test="../group or ../object">of a group of groups</xsl:when>
      <xsl:when test="count(../sprite) != 1 or ../member/sprite">of what has not one look</xsl:when>
      <xsl:when test="../sprite/*[not(self::rectangle or self::circle or self::bitmap)]">of what is no plain shape or bitmap</xsl:when>
      <xsl:when test="key('picture', ../sprite/bitmap/@from)[not(row)] or ../sprite/bitmap[not(@from or row)]">of a bitmap with no rows</xsl:when>
      <xsl:when test="//*[self::spawn or self::fire or self::release]/@object = ../@name">of what is made as the game goes</xsl:when>
      <xsl:when test="parent::group and .//self">of a group, by a number of each</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="filled/@from | filled/@method | filled/value | filled/most | filled/steps | filled/when | filled/when/* | filled/rest | filled/rest/color" mode="knows" />
  <xsl:template match="filled/when/bitmap | filled/rest/bitmap" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(@from) or @style or *[not(self::width or self::height)]">that is none of the pictures as it is</xsl:when>
      <xsl:when test="width != ../../../sprite/*/width or height != ../../../sprite/*/height">of another size than the bar</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="filled/*/bitmap/width | filled/*/bitmap/height" mode="knows" priority="2" />
  <xsl:template match="filled/when/bitmap/@from | filled/rest/bitmap/@from" mode="knows" />
  <xsl:template match="objects//variables/variable[@name = 'filled' or @name = 'fillsFrom' or @name = 'paint' or @name = 'rest']" mode="knows" priority="4"><xsl:if test="$bars">named as a field of its own</xsl:if></xsl:template>

  <!-- { color: 'red' } -->
  <xsl:template match="when | rest" mode="paint">
    <xsl:text>{ </xsl:text>
    <xsl:for-each select="color"><xsl:text>color: </xsl:text><xsl:apply-templates select="." mode="color" /></xsl:for-each>
    <xsl:for-each select="bitmap"><xsl:text>picture: </xsl:text><xsl:apply-templates select="key('picture', @from)" mode="called" /></xsl:for-each>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <xsl:template match="object | group" mode="bar-fields">
    <xsl:param name="indent" />
    <xsl:for-each select="filled">
      <xsl:value-of select="concat($indent, 'filled: 1,&#10;', $indent, &quot;fillsFrom: '&quot;, @from, substring('left', 1, 4 * not(@from)), &quot;',&#10;&quot;)" />
      <xsl:for-each select="rest"><xsl:value-of select="concat($indent, 'rest: ')" /><xsl:apply-templates select="." mode="paint" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="filling">
    <xsl:if test="$bars">
      <xsl:text>
// How full each bar is, and how that part of it looks.
function fillBars() {
</xsl:text>
      <xsl:for-each select="$bars">
        <xsl:value-of select="concat('  fill', substring('Row', 1, 3 * boolean(self::group)), '(')" /><xsl:apply-templates select="." mode="called" />
        <xsl:text>, fullness(</xsl:text><xsl:apply-templates select="filled/value" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="filled/most" mode="value" />
        <xsl:if test="filled/@method = 'steps'"><xsl:value-of select="concat(', ', normalize-space(filled/steps))" /></xsl:if>
        <xsl:text>)</xsl:text>
        <xsl:if test="filled/when">
          <xsl:text>, </xsl:text>
          <xsl:for-each select="filled/when">
            <xsl:variable name="against" select="*[not(self::color or self::bitmap)]" />
            <xsl:apply-templates select="../value" mode="value" /><xsl:text> </xsl:text><xsl:apply-templates select="$against" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="$against" mode="value" />
            <xsl:text> ? </xsl:text><xsl:apply-templates select="." mode="paint" /><xsl:text> : </xsl:text>
          </xsl:for-each>
          <xsl:text>{}</xsl:text>
        </xsl:if>
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>}

// From 0 to 1</xsl:text><xsl:if test="$bars/filled/@method = 'steps'">; in steps, the least there is fills one</xsl:if><xsl:text>.
function fullness(value, most</xsl:text><xsl:if test="$bars/filled/@method = 'steps'">, steps</xsl:if><xsl:text>) {
  const share = most &gt; 0 ? Math.min(1, Math.max(0, value / most)) : 0;
  return </xsl:text><xsl:if test="$bars/filled/@method = 'steps'">steps ? Math.ceil(share * steps - 0.0001) / steps : </xsl:if><xsl:text>share;
}

function fill(thing, share, paint = {}) {
  thing.filled = Math.min(1, Math.max(0, share));
  thing.paint = paint;
}
</xsl:text>
      <xsl:if test="$bar-rows">
        <xsl:text>
// A row of them is filled one after another.
function fillRow(things, share, paint) {
  const backward = things[0].fillsFrom === 'right' || things[0].fillsFrom === 'bottom';
  things.forEach((thing, i) =&gt; fill(thing, share * things.length - (backward ? things.length - 1 - i : i), paint));
}
</xsl:text>
      </xsl:if>
      <xsl:text>
// The filled part of a bar in its own paint, and what is left in that for the rest.
function drawBar(thing) {
  const { width, height, filled, fillsFrom, paint, rest } = thing;
  const length = fillsFrom === 'left' || fillsFrom === 'right' ? width : height;
  const across = Math.ceil(filled * length - 0.001);
  const backward = fillsFrom === 'right' || fillsFrom === 'bottom';
  drawPart(thing, backward ? length - across : 0, across, paint);
  if (rest) drawPart(thing, backward ? 0 : across, length - across, rest);
}

function drawPart(thing, from, long, paint) {
  const { x, y, width, height, fillsFrom } = thing;
  pen.save();
  pen.beginPath();
  if (fillsFrom === 'left' || fillsFrom === 'right') pen.rect(x + from, y, long, height);
  else pen.rect(x, y + from, width, long);
  pen.clip();
  const part = { ...thing, filled: undefined, ...paint };
</xsl:text>
      <xsl:if test="$bars-recolored"><xsl:text>  if (part.picture &amp;&amp; paint?.color) part.picture = inColor(part.picture, paint.color);
</xsl:text></xsl:if>
      <xsl:text>  drawThing(part);
  pen.restore();
}
</xsl:text>
      <xsl:if test="$bars-recolored"><xsl:text>
// The same picture all in one color, made once.
function inColor(picture, color) {
  const all = picture.inColors ??= {};
  return all[color] ??= { ...picture, painted: undefined, colors: Object.fromEntries(Object.keys(picture.colors).map(letter =&gt; [letter, color])) };
}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
