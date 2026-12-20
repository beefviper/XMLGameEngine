<?xml version="1.0" encoding="UTF-8"?>
<!-- shapes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 5, 2026 -->

<!-- Shapes (Touchdown), windows-cpp-shape's shapes.xsl written as JavaScript:
     each a list of lines, one that stays put where it lies (terrainLines),
     one that moves from the middle it turns about (podDrawing), placed
     each frame; two meet where a line of one comes within half their
     thicknesses of a line of the other:

       const podLines = placed(podDrawing, middleOf(pod), pod.heading);
       if (meet(podLines, pad2Lines)) { pod.worth = 100; }

     Pieces scattered all at once (the scrap) are a list of things, each
     member its own way, pulled by the group's acceleration. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- [{ from: { x: 1, y: 501 }, to: { x: 41, y: 461 }, thickness: 2 }, ...]:
       lines moved by dx, dy; a thick line lies half its thickness in from
       where its ends are written, unless it is measured from its middle -->
  <xsl:template name="line-list">
    <xsl:param name="lines" />
    <xsl:param name="dx" />
    <xsl:param name="dy" />
    <xsl:param name="inset" select="true()" />
    <xsl:text>[</xsl:text>
    <xsl:for-each select="$lines">
      <xsl:variable name="thickness">
        <xsl:choose>
          <xsl:when test="thickness"><xsl:value-of select="number(thickness)" /></xsl:when>
          <xsl:otherwise>1</xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="half" select="number($inset) * $thickness div 2" />
      <xsl:if test="position() &gt; 1">,</xsl:if>
      <xsl:value-of select="concat('&#10;&#9;{ from: { x: ', $dx + from/x + $half, ', y: ', $dy + from/y + $half, ' }, to: { x: ', $dx + to/x + $half, ', y: ', $dy + to/y + $half, ' }, thickness: ', $thickness, ' }')" />
    </xsl:for-each>
    <xsl:text>&#10;]</xsl:text>
  </xsl:template>

  <!-- { x: width, y: height } of a shape (lines.xsl). -->
  <xsl:template name="lines-size">
    <xsl:param name="object" select="." />
    <xsl:variable name="width"><xsl:call-template name="lines-extent"><xsl:with-param name="object" select="$object" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="height"><xsl:call-template name="lines-extent"><xsl:with-param name="object" select="$object" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('{ x: ', $width, ', y: ', $height, ' }')" />
  </xsl:template>

  <!-- Each shape's lines, and placing them. -->
  <xsl:template name="shape-constants">
    <xsl:if test="$shaped or $scattered">
      <xsl:for-each select="$shaped | $scattered">
        <xsl:variable name="sprite" select="(sprite | parent::group/sprite)[1]" />
        <xsl:variable name="lines" select="$sprite/line | $drawings[@name = $sprite/drawing/@from]/line" />
        <xsl:variable name="named"><xsl:call-template name="lines-name" /></xsl:variable>
        <xsl:variable name="turns"><xsl:call-template name="lines-turn" /></xsl:variable>
        <xsl:if test="not($sprite/drawing) or not(preceding::*[count(. | $shaped | $scattered) = count($shaped | $scattered)][(sprite | parent::group/sprite)[1]/drawing/@from = $sprite/drawing/@from])">
          <xsl:text>&#10;</xsl:text>
          <xsl:choose>
            <xsl:when test="count(. | $swingers) = count($swingers)">
              <xsl:call-template name="swinger-constants"><xsl:with-param name="lines" select="$lines" /></xsl:call-template>
            </xsl:when>
            <xsl:when test="$turns = 'yes'">
              <xsl:value-of select="concat('// The ', $sprite/drawing/@from, ' drawn, a line at a time, from the middle it turns about.&#10;')" />
              <xsl:variable name="mx"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
              <xsl:variable name="my"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
              <xsl:value-of select="concat('const ', $named, ' = ')" />
              <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="dx" select="-$mx" /><xsl:with-param name="dy" select="-$my" /><xsl:with-param name="inset" select="false()" /></xsl:call-template>
            </xsl:when>
            <xsl:when test="$sprite/drawing">
              <xsl:value-of select="concat('// The ', $sprite/drawing/@from, ' drawn, a line at a time, from its top left.&#10;')" />
              <xsl:value-of select="concat('const ', $named, ' = ')" />
              <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="dx" select="0" /><xsl:with-param name="dy" select="0" /></xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="concat('// The ', @name, ', a line at a time, where it lies.&#10;')" />
              <xsl:value-of select="concat('const ', $named, ' = ')" />
              <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="dx" select="number(position/x)" /><xsl:with-param name="dy" select="number(position/y)" /></xsl:call-template>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:if test="count(. | $swingers) != count($swingers)"><xsl:text>;&#10;</xsl:text></xsl:if>
          <xsl:call-template name="shape-inks"><xsl:with-param name="drawing" select="$drawings[@name = $sprite/drawing/@from]" /></xsl:call-template>
        </xsl:if>
        <!-- a thruster's flame, about the same middle, and when it shows -->
        <xsl:if test="count(. | $thrusters) = count($thrusters)">
          <xsl:variable name="mx"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
          <xsl:variable name="my"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
          <xsl:variable name="beat" select="number(animation/seconds)" />
          <xsl:value-of select="concat('&#10;// The ', sprite[2]/drawing/@from, ' drawn, a line at a time, from the same middle.&#10;const ')" />
          <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(sprite[2]/drawing/@from, ' drawing')" /></xsl:call-template>
          <xsl:text> = </xsl:text>
          <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$drawings[@name = current()/sprite[2]/drawing/@from]/line" /><xsl:with-param name="dx" select="-$mx" /><xsl:with-param name="dy" select="-$my" /><xsl:with-param name="inset" select="false()" /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
          <xsl:call-template name="shape-inks"><xsl:with-param name="drawing" select="$drawings[@name = current()/sprite[2]/drawing/@from]" /></xsl:call-template>
          <xsl:value-of select="concat('&#10;// Whether its flame shows: while it thrusts, flickering.&#10;function flameShows(thing) { return thing.thrusting &amp;&amp; thing.age % ', 2 * $beat, ' &lt; ', $beat, '; }&#10;')" />
        </xsl:if>
      </xsl:for-each>
      <xsl:text>
// Lines turned `degrees` clockwise about where they are measured from, then moved by `by`.
function placed(lines, by, degrees = 0) {
	const angle = degrees * Math.PI / 180;
	const turned = (point) => ({ x: by.x + point.x * Math.cos(angle) - point.y * Math.sin(angle), y: by.y + point.x * Math.sin(angle) + point.y * Math.cos(angle) });
	return lines.map((stroke) => ({ from: turned(stroke.from), to: turned(stroke.to), thickness: stroke.thickness }));
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- the inks of a drawing in more than one colour, a line each -->
  <xsl:template name="shape-inks">
    <xsl:param name="drawing" />
    <xsl:for-each select="$inked-drawings[count(. | $drawing) = 1]">
      <xsl:value-of select="concat('// The ', @name, ' drawing', $quote, 's colours, a line each.&#10;const ')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' inks')" /></xsl:call-template>
      <xsl:text> = [</xsl:text>
      <xsl:for-each select="line">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(color)" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>];&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The helpers they meet with, as parts of the helpers. -->
  <xsl:template name="shape-helpers">
    <!-- (on a table of flippers the ball meets lines by the nearest point of each: flippers.xsl) -->
    <xsl:if test="$meeting-shapes and not($rollers)">
      <xsl:if test="not($courses)">
        <part>// The point of a line nearest to a place.
function nearestOn(stroke, place) {
	const along = { x: stroke.to.x - stroke.from.x, y: stroke.to.y - stroke.from.y };
	const length = along.x * along.x + along.y * along.y;
	const share = length === 0 ? 0 : ((place.x - stroke.from.x) * along.x + (place.y - stroke.from.y) * along.y) / length;
	const clamped = Math.min(Math.max(share, 0), 1);
	return { x: stroke.from.x + along.x * clamped, y: stroke.from.y + along.y * clamped };
}
</part>
      </xsl:if>
      <part>// Which side of the line from `a` to `b` a place is: one way or the other, or on it.
function sideOf(a, b, place) {
	return (b.x - a.x) * (place.y - a.y) - (b.y - a.y) * (place.x - a.x);
}

// How near two lines come: nothing where they cross.
function apart(a, b) {
	if (sideOf(a.from, a.to, b.from) * sideOf(a.from, a.to, b.to) &lt; 0 &amp;&amp; sideOf(b.from, b.to, a.from) * sideOf(b.from, b.to, a.to) &lt; 0) { return 0; }
	const distance = (one, other) => Math.hypot(one.x - other.x, one.y - other.y);
	return Math.min(distance(a.from, nearestOn(b, a.from)), distance(a.to, nearestOn(b, a.to)),
		distance(b.from, nearestOn(a, b.from)), distance(b.to, nearestOn(a, b.to)));
}

// Whether a line of one shape lies on a line of the other.
function meet(one, other) {
	return one.some((a) => other.some((b) => apart(a, b) &lt; (a.thickness + b.thickness) / 2));
}
</part>
    </xsl:if>
  </xsl:template>

  <!-- Where the moving shapes' lines are this frame, before what meets what. -->
  <xsl:template name="shape-lines">
    <xsl:for-each select="$shaped[heading or velocity or actions][collisions/collision[not(@edge)]][not($drift-sizes)][count(. | $swingers) != count($swingers)]">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="drawing"><xsl:call-template name="lines-name" /></xsl:variable>
      <xsl:variable name="turns"><xsl:call-template name="lines-turn" /></xsl:variable>
      <xsl:value-of select="concat('&#9;const ', $thing, 'Lines = placed(', $drawing, ', ')" />
      <xsl:choose>
        <xsl:when test="$turns = 'yes'"><xsl:value-of select="concat('middleOf(', $thing, '), ', $thing, '.heading);&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($thing, '.position);&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- The lines a shape meets with: podLines, this frame's; terrainLines, where it lies. -->
  <xsl:template name="shape-of">
    <xsl:param name="object" />
    <xsl:choose>
      <xsl:when test="$object[heading or velocity or actions]">
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template>
        <xsl:text>Lines</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="lines-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A shape drawn, a line at a time; one in inks, each line its own;
       one whose flame flickers while it thrusts, by whether it shows. -->
  <xsl:template name="shape-draw-lines">
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="plain-drawing"><xsl:call-template name="lines-name" /></xsl:variable>
    <xsl:variable name="thrusts" select="count(. | $thrusters) = count($thrusters)" />
    <xsl:variable name="drawing">
      <xsl:choose>
        <xsl:when test="$thrusts">
          <xsl:value-of select="concat('flameShows(', $thing, ') ? ')" />
          <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(sprite[2]/drawing/@from, ' drawing')" /></xsl:call-template>
          <xsl:value-of select="concat(' : ', $plain-drawing)" />
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="$plain-drawing" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="turns"><xsl:call-template name="lines-turn" /></xsl:variable>
    <xsl:variable name="sprite" select="(sprite | parent::group/sprite)[1]" />
    <xsl:variable name="inked" select="$inked-drawings[@name = $sprite/drawing/@from]" />
    <xsl:variable name="color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(($sprite/line | $drawings[@name = $sprite/drawing/@from]/line)[1]/color)" /></xsl:call-template></xsl:variable>
    <xsl:variable name="placed">
      <xsl:choose>
        <xsl:when test="count(. | $swingers) = count($swingers)">
          <xsl:value-of select="concat('placed(', $drawing, ', ')" />
          <xsl:call-template name="hinge-name" />
          <xsl:value-of select="concat(', ', $thing, '.heading)')" />
        </xsl:when>
        <xsl:when test="$turns = 'yes'"><xsl:value-of select="concat('placed(', $drawing, ', middleOf(', $thing, '), ', $thing, '.heading)')" /></xsl:when>
        <xsl:when test="velocity or actions or $sprite/drawing"><xsl:value-of select="concat('placed(', $drawing, ', ', $thing, '.position)')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$drawing" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$inked">
      <line>
          <xsl:variable name="inks"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($sprite/drawing/@from, ' inks')" /></xsl:call-template></xsl:variable>
          <xsl:text>const inks = </xsl:text>
          <xsl:if test="$thrusts">
            <xsl:value-of select="concat('flameShows(', $thing, ') ? ')" />
            <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(sprite[2]/drawing/@from, ' inks')" /></xsl:call-template>
            <xsl:text> : </xsl:text>
          </xsl:if>
          <xsl:value-of select="concat($inks, ';')" />
      </line>
    </xsl:if>
    <line>
      <xsl:choose>
        <xsl:when test="$inked"><xsl:value-of select="concat('for (const [at, stroke] of ', $placed, '.entries()) { thickLine(stroke.from, stroke.to, stroke.thickness, inks[at]); }')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('for (const stroke of ', $placed, ') { thickLine(stroke.from, stroke.to, stroke.thickness, ', $color, '); }')" /></xsl:otherwise>
      </xsl:choose>
    </line>
  </xsl:template>

  <!-- each piece from the thing's middle, its own way -->
  <xsl:template match="spawn[@object = /game/objects/group[member][sprite/drawing]/@name]" mode="touch" priority="5">
    <xsl:param name="who" />
    <xsl:call-template name="scattered-spawn"><xsl:with-param name="from" select="translate($who, '*', '')" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="spawn[@object = /game/objects/group[member][sprite/drawing]/@name]" mode="do" priority="5">
    <xsl:param name="self" />
    <xsl:call-template name="scattered-spawn"><xsl:with-param name="from"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>
  <xsl:template name="scattered-spawn">
    <xsl:param name="from" />
    <xsl:variable name="group" select="$scattered[@name = current()/@object]" />
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$group" /></xsl:call-template></xsl:variable>
    <xsl:variable name="size"><xsl:call-template name="lines-size"><xsl:with-param name="object" select="$group" /></xsl:call-template></xsl:variable>
    <xsl:text>for (const way of [</xsl:text>
    <xsl:for-each select="$group/member">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /><xsl:with-param name="self" select="$group" /></xsl:call-template>
    </xsl:for-each>
    <xsl:text>]) {&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;const size = ', $size, ';&#10;')" />
    <xsl:value-of select="concat('&#9;', $list, '.push({ position: { x: middleOf(', $from, ').x - size.x / 2, y: middleOf(', $from, ').y - size.y / 2 }, velocity: way, size });&#10;}')" />
  </xsl:template>
  <xsl:template match="despawn[@object = /game/objects/group[member][sprite/drawing]/@name]" mode="do" priority="5">
    <xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$scattered[@name = current()/@object]" /></xsl:call-template>
    <xsl:text> = [];</xsl:text>
  </xsl:template>

  <!-- each pulled, then moved -->
  <xsl:template name="scattered-moves">
    <xsl:for-each select="$scattered">
      <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const piece of ', $list, ') {&#10;')" />
      <xsl:for-each select="acceleration/*[normalize-space(.) != '0']">
        <xsl:value-of select="concat('&#9;&#9;piece.velocity.', local-name(), ' += ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="../.." /><xsl:with-param name="wrap" select="3" /></xsl:call-template>
        <xsl:text> * elapsed;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;piece.position.x += piece.velocity.x * elapsed;&#10;&#9;&#9;piece.position.y += piece.velocity.y * elapsed;&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- scattered pieces drawn, each a line at a time -->
  <xsl:template name="scattered-draw-lines">
    <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
    <xsl:variable name="drawing"><xsl:call-template name="lines-name" /></xsl:variable>
    <xsl:variable name="color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($drawings[@name = current()/sprite/drawing/@from]/line[1]/color)" /></xsl:call-template></xsl:variable>
    <line><xsl:value-of select="concat('for (const piece of ', $list, ') {')" /></line>
    <line><xsl:value-of select="concat('&#9;for (const stroke of placed(', $drawing, ', piece.position)) { thickLine(stroke.from, stroke.to, stroke.thickness, ', $color, '); }')" /></line>
    <line>}</line>
  </xsl:template>
</xsl:stylesheet>
