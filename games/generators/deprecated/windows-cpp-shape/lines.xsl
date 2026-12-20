<?xml version="1.0" encoding="UTF-8"?>
<!-- lines.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 5, 2026 -->

<!-- Shapes (Touchdown), what windows-cpp-shape and web-js-shape share: what of them is
     covered, their names, whether they turn, how big they are. Each writes
     them out in its own shapes.xsl. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    xmlns:math="http://exslt.org/math"
    extension-element-prefixes="exsl math">

  <!-- shapes that meet or are met, by their lines -->
  <xsl:variable name="meeting-shapes" select="$shaped[collisions/collision[not(@edge)] or @class = //collision/@class or @name = //collision/@object]" />

  <!-- covered: a shape's lines, each from a place to a place, of one
       colour; standing still where it is put unless it is a drawing -->
  <xsl:template match="member/sprite/line | pictures/drawing/line" mode="covers" priority="4">
    <xsl:call-template name="shape-line-covers" />
  </xsl:template>
  <xsl:template name="shape-line-covers">
    <xsl:variable name="first" select="../line[1]" />
    <xsl:variable name="owner" select="ancestor::*[self::object or self::member][1]" />
    <xsl:if test="(parent::sprite and count($owner | $shaped) != count($shaped))
        or @* or *[not(self::from or self::to or self::thickness or self::color)] or (from | to)[@* or *[not(self::x or self::y)]] or (from | to)/*/* or (from | to)/*[string(number(.)) = 'NaN']
        or thickness[* or string(number(.)) = 'NaN'] or (parent::sprite and normalize-space(color) != normalize-space($first/color)) or ../*[not(self::line)]
        or (parent::sprite and count($owner | $swingers) != count($swingers) and ($owner/heading or $owner/velocity or $owner/actions or $owner/position/*[string(number(.)) = 'NaN']))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;line&gt; of a shape other than from a place to a place, of one colour, where it is put'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="pictures/drawing" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::line)] or not(line) or not(@name = ($shaped/sprite | $scattered/sprite | $drift-sizes//sprite)/drawing/@from)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;drawing&gt; other than lines of a shape'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="line" mode="covers" />
  </xsl:template>
  <!-- a shape's sprite: its lines, or a drawing by name -->
  <xsl:template match="sprite[drawing]" mode="covers" priority="4">
    <xsl:if test="@*[not(local-name() = 'name' and count(.. | $thrusters) = count($thrusters))] or count(*) != 1 or drawing/@*[local-name() != 'from'] or drawing/node() or not($drawings[@name = current()/drawing/@from])
        or not(count(.. | $shaped) = count($shaped) or count(.. | $scattered) = count($scattered))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;drawing&gt; in &lt;sprite&gt; other than of a shape or of scattered pieces'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="member/sprite[line]" mode="covers" priority="4">
    <xsl:if test="@* or count(../.. | $shaped/parent::group) != count($shaped/parent::group)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;sprite&gt; of a member'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*" mode="covers" />
  </xsl:template>
  <!-- scattered pieces: members each with a way of their own, one drawing,
       a pull -->
  <xsl:template match="game/objects/group[member][sprite/drawing]" mode="covers" priority="4">
    <xsl:if test="count(. | $scattered) != count($scattered) or @*[local-name() != 'name'] or *[not(self::sprite or self::acceleration or self::member)] or member[@* or *[not(self::velocity)] or not(velocity)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'scattered pieces other than members each with a way, one drawing and a pull'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="sprite | acceleration/*/node() | member/velocity/*/node()" mode="covers" />
  </xsl:template>

  <!-- covered: a shape that thrusts, its flame flickering while it does:
       two drawings, standing in the first, thrusting in turns of the two -->
  <xsl:template name="thruster-covers">
    <xsl:variable name="burning" select="animation[@name = current()/poses/thrusting/@sprite]" />
    <xsl:if test="sprite[not(@name) or count(*) != 1 or not(drawing)] or count(animation) != 1 or count(poses/*) != 2 or poses/@* or poses/standing[@*[local-name() != 'sprite'] or node() or @sprite != current()/sprite[1]/@name]
        or poses/thrusting[@*[local-name() != 'sprite'] or node()] or not($burning) or $burning/@*[local-name() != 'name'] or $burning/*[not(self::seconds or self::frame)] or count($burning/frame) != 2
        or $burning/frame[1]/@sprite != sprite[2]/@name or $burning/frame[2]/@sprite != sprite[1]/@name or $burning/seconds[* or string(number(.)) = 'NaN'] or not(actions/action/thrust)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'looks of a shape other than two drawings, the second flickering with the first while it thrusts'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="@* | *[not(self::sprite or self::animation or self::poses)] | text()" mode="covers" />
  </xsl:template>

  <!-- the names: terrainLines, a shape that stays put; podDrawing, one that turns -->
  <xsl:template name="lines-name">
    <xsl:param name="object" select="." />
    <xsl:variable name="sprite" select="($object/sprite | $object/parent::group/sprite)[1]" />
    <xsl:choose>
      <xsl:when test="$sprite/drawing"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($sprite/drawing/@from, ' drawing')" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($object/@name, ' lines')" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- whether a shape turns, so is drawn from its middle -->
  <xsl:template name="lines-turn">
    <xsl:param name="object" select="." />
    <xsl:if test="$object/heading or $object/parent::group/heading">yes</xsl:if>
  </xsl:template>

  <!-- The middle of a drawing's lines, the way of its ends. -->
  <xsl:template name="lines-middle">
    <xsl:param name="lines" />
    <xsl:param name="axis" />
    <xsl:variable name="ends" select="$lines/from/*[local-name() = $axis] | $lines/to/*[local-name() = $axis]" />
    <xsl:value-of select="(math:min($ends) + math:max($ends)) div 2" />
  </xsl:template>

  <!-- How far a shape reaches along an axis: to its furthest end and its
       thickness; turned, the side of the square any heading of it fits in. -->
  <xsl:template name="lines-extent">
    <xsl:param name="object" select="." />
    <xsl:param name="axis" />
    <xsl:variable name="sprite" select="$object/sprite[1] | $object/parent::group/sprite[not($object/sprite)][1]" />
    <xsl:variable name="lines" select="$sprite/line | $drawings[@name = $sprite/drawing/@from]/line" />
    <xsl:variable name="turns"><xsl:call-template name="lines-turn"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="$turns = 'yes'">
        <xsl:variable name="thickest">
          <xsl:for-each select="$lines">
            <xsl:sort select="number(concat('0', thickness)) + number(not(thickness))" data-type="number" order="descending" />
            <xsl:if test="position() = 1"><xsl:value-of select="number(concat('0', thickness)) + number(not(thickness))" /></xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="mx"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="my"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="reaches">
          <xsl:for-each select="$lines/from | $lines/to">
            <r><xsl:value-of select="math:sqrt((x - $mx) * (x - $mx) + (y - $my) * (y - $my))" /></r>
          </xsl:for-each>
        </xsl:variable>
        <xsl:value-of select="2 * (ceiling(math:max(exsl:node-set($reaches)/r)) + $thickest) + 1" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$lines/from/*[local-name() = $axis] | $lines/to/*[local-name() = $axis]">
          <xsl:sort select=". + number(concat('0', ../../thickness)) + number(not(../../thickness))" data-type="number" order="descending" />
          <xsl:if test="position() = 1"><xsl:value-of select=". + number(concat('0', ../../thickness)) + number(not(../../thickness))" /></xsl:if>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- covered: scattered pieces spawned all at once, by a thing on a
       meeting, as many as its members or with no count; and all taken
       away -->
  <xsl:template match="spawn[@object = /game/objects/group[member][sprite/drawing]/@name]" mode="covers" priority="5">
    <xsl:variable name="group" select="$scattered[@name = current()/@object]" />
    <xsl:if test="@*[local-name() != 'object'] or *[not(self::count)] or count[* or number(.) != count($group/member)] or not(parent::collision[not(@edge)]) or count(ancestor::object[1] | $things) != count($things)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;spawn&gt; of scattered pieces other than all of them at once, on a meeting of a thing'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="despawn[@object = /game/objects/group[member][sprite/drawing]/@name][not(node())]" mode="covers" priority="5" />
</xsl:stylesheet>
