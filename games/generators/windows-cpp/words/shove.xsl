<?xml version="1.0" encoding="UTF-8"?>
<!-- shove.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- How the pieces of a map step when told to: hop(worker) into the next cell,
     <shove /> what is in the way one on, <slide> all of a class as far as they go,
     and <merge> with one that is alike. cells.xsl has the step itself. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template name="side-of">
    <xsl:choose>
      <xsl:when test="@direction = 'left'">Side::Left</xsl:when>
      <xsl:when test="@direction = 'right'">Side::Right</xsl:when>
      <xsl:when test="@direction = 'up'">Side::Top</xsl:when>
      <xsl:otherwise>Side::Bottom</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- stepWorker(Side::Top), true when it is made -->
  <xsl:template match="map//hop" mode="refusable" priority="1">
    <xsl:param name="thing" />
    <xsl:variable name="side"><xsl:call-template name="side-of" /></xsl:variable>
    <xsl:for-each select="ancestor::*[self::object or self::group][1]"><xsl:text>step</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', substring(concat($thing, ', '), 1, 99 * boolean(self::group)), $side, ')')" /></xsl:for-each>
  </xsl:template>

  <!-- stepCrate(other, side) -->
  <xsl:template match="map//collision/shove" mode="knows">
    <xsl:variable name="rule" select="ancestor::collision[last()]" />
    <xsl:if test="count(ancestor::map/*[@class = $rule/@class or @name = $rule/@object]) != 1">of whichever it met</xsl:if>
  </xsl:template>
  <xsl:template match="shove" mode="refusable">
    <xsl:variable name="rule" select="ancestor::collision[last()]" />
    <xsl:for-each select="ancestor::map/*[@class = $rule/@class or @name = $rule/@object][1]"><xsl:text>step</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', substring('other, ', 1, 7 * boolean(self::group)), 'side)')" /></xsl:for-each>
  </xsl:template>

  <!-- mergeTiles(tile, other) -->
  <xsl:template match="map/group/collisions/collision/merge | merge/@variable" mode="knows" />
  <xsl:template match="merge" mode="knows" priority="1"><xsl:if test="not(ancestor::map/group[@class = current()/../@class][count(. | current()/../../..) = 1]) or preceding-sibling::* or not(@variable)">with another kind, or after something else</xsl:if></xsl:template>
  <xsl:template match="merge" mode="refusable">
    <xsl:param name="thing" />
    <xsl:for-each select="ancestor::group[1]"><xsl:text>merge</xsl:text><xsl:apply-templates select="." mode="titles" /></xsl:for-each><xsl:value-of select="concat('(', $thing, ', other)')" />
  </xsl:template>

  <!-- slideTiles(Side::Top), true when anything moved -->
  <xsl:template match="action/slide | slide/@class | slide/@direction" mode="knows" />
  <xsl:template match="slide" mode="knows" priority="1"><xsl:if test="count($map-groups[@class = current()/@class]) != 1 or not(@direction) or *">of more than one kind, or not to a side</xsl:if></xsl:template>
  <xsl:template match="slide" mode="refusable">
    <xsl:text>slide</xsl:text><xsl:apply-templates select="$map-groups[@class = current()/@class]" mode="titles" /><xsl:text>(</xsl:text><xsl:call-template name="side-of" /><xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template match="map//hop | shove | merge | slide" mode="statement" priority="1">
    <xsl:param name="thing" />
    <xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:variable name="sliding" select="$map-groups[@class = //slide[not(parent::moves)]/@class]" />
  <xsl:variable name="merging" select="$map-groups[collisions/collision/merge]" />
  <xsl:template name="step-names">
    <xsl:for-each select="$sliding"><xsl:text>&#9;&#9;bool slide</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>(Side side);&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="$merging"><xsl:text>&#9;&#9;bool merge</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; other);&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="step-functions">
    <xsl:for-each select="$sliding">
      <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="merges" select="count(. | $merging) = count($merging)" />
      <xsl:text>
	// Each as far that way as it can, those nearest to that side first. True when
	// anything moved.
	bool Game::slide</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:value-of select="concat('(Side side)&#10;&#9;{&#10;&#9;&#9;std::vector&lt;', $type, '*&gt; sliding;&#10;&#9;&#9;for (', $type, '&amp; ', $one, ' : ')" /><xsl:apply-templates select="." mode="field" /><xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
      <xsl:if test="$merges"><xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.merged = false;&#10;')" /></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;&#9;', substring(concat('if (!', $one, '.gone) { '), 1, 99 * boolean($leaving)), 'sliding.push_back(&amp;', $one, ');', substring(' }', 1, 2 * boolean($leaving)), '&#10;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;nearestFirst(sliding, side);&#10;&#9;&#9;bool moved = false;&#10;&#9;&#9;for (', $type, '* ', $one, ' : sliding)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;while (step')" /><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(*', $one, ', side)) { moved = true; }&#10;&#9;&#9;}&#10;&#9;&#9;return moved;&#10;&#9;}&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$merging">
      <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="number"><xsl:apply-templates select="." mode="part"><xsl:with-param name="part" select="collisions/collision/merge/@variable" /></xsl:apply-templates></xsl:variable>
      <xsl:text>
	// Two that are alike become one, the sum of both; once a slide each.
	bool Game::merge</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:value-of select="concat('(', $type, '&amp; ', $one, ', ', $type, '&amp; other)&#10;&#9;{&#10;&#9;&#9;if (', $one, '.merged || other.merged || ', $one, $number, ' != other', $number, ') { return false; }&#10;&#9;&#9;', $one, $number, ' += other', $number, ';&#10;&#9;&#9;', $one, '.merged = true;&#10;&#9;&#9;despawn(other);&#10;&#9;&#9;return true;&#10;&#9;}&#10;')" />
    </xsl:for-each>
  </xsl:template>
  <!-- in its record -->
  <xsl:template name="merge-field"><xsl:if test="self::group[collisions/collision/merge]">&#9;&#9;bool merged = false; // in this slide&#10;</xsl:if></xsl:template>

  <xsl:template match="slide[not(parent::moves)]" mode="verb">
// In the order of how near they are to that side of their map.
template &lt;typename Piece&gt;
void nearestFirst(std::vector&lt;Piece*&gt;&amp; pieces, Side side)
{
	const auto along = [side](const Piece* piece)
	{
		switch (side)
		{
		case Side::Left: return piece-&gt;cell.column;
		case Side::Right: return -piece-&gt;cell.column;
		case Side::Top: return piece-&gt;cell.row;
		default: return -piece-&gt;cell.row;
		}
	};
	std::stable_sort(pieces.begin(), pieces.end(), [&amp;along](const Piece* one, const Piece* other) { return along(one) &lt; along(other); });
}
</xsl:template>

  <!-- spot.cell == crate.cell, or isBeside(each, tile) and of the same value -->
  <xsl:template name="about-it">
    <xsl:param name="each" />
    <xsl:param name="thing" />
    <xsl:variable name="count" select="." />
    <xsl:for-each select="here"><xsl:value-of select="concat($each, '.cell == ', $thing, '.cell')" /></xsl:for-each>
    <xsl:for-each select="around"><xsl:value-of select="concat(substring('isBeside(', 1, 9 * boolean(straight)), substring('isAround(', 1, 9 * not(straight)), $each, ', ', $thing, ')')" /></xsl:for-each>
    <xsl:for-each select="around/alike"><xsl:variable name="alike" select="@variable" /><xsl:for-each select="$count"><xsl:value-of select="concat(' &amp;&amp; ', $each)" /><xsl:call-template name="whose-part"><xsl:with-param name="part" select="$alike" /></xsl:call-template><xsl:value-of select="concat(' == ', $thing)" /><xsl:call-template name="whose-part"><xsl:with-param name="part" select="$alike" /></xsl:call-template></xsl:for-each></xsl:for-each>
  </xsl:template>

  <!-- <count>: crate.home = countOf(spots, [&amp;crate](const Thing&amp; spot) { return spot.cell == crate.cell; }); -->
  <xsl:template match="count[parent::action or parent::collision] | count/@who | count/@class | count/@into | count/here | count/around | around/straight | around/alike | around/alike/@variable" mode="knows" />
  <xsl:template match="count[@into]" mode="knows" priority="1">
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:variable name="others" select="$maps[*/@class = current()/@class]" />
    <xsl:choose>
      <xsl:when test="not(@who or *) and $others"><xsl:if test="not(contains(@into, '.'))">into a number of its own</xsl:if></xsl:when>
      <xsl:when test="not(@who = 'self') or not($map) or count(*) != 1">by a thing that stands in no cell</xsl:when>
      <xsl:when test="not($others)">of a class that is on no map</xsl:when>
      <xsl:when test="$others[normalize-space(tile) != normalize-space($map/tile) or normalize-space(position) != normalize-space($map/position)]">over a map laid in another place</xsl:when>
      <xsl:when test="not(ancestor::*[self::object or self::group][1]/variables/variable/@name = @into)">into a number it does not have</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="count[@into]" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="count" select="." />
    <xsl:choose>
      <xsl:when test="contains(@into, '.')"><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="@into" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$thing" /><xsl:call-template name="whose-part"><xsl:with-param name="part" select="@into" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text> = </xsl:text>
    <xsl:variable name="cast"><xsl:if test="contains(@into, '.')"><xsl:call-template name="count-named"><xsl:with-param name="name" select="@into" /></xsl:call-template>-</xsl:if></xsl:variable>
    <xsl:if test="$cast = '-'">static_cast&lt;float&gt;(</xsl:if>
    <xsl:for-each select="$maps/*[@class = current()/@class]">
      <xsl:if test="position() &gt; 1"> + </xsl:if>
      <xsl:variable name="own"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="each"><xsl:choose><xsl:when test="self::object"><xsl:apply-templates select="." mode="field" /></xsl:when><xsl:when test="string($own) = string($thing)">each</xsl:when><xsl:otherwise><xsl:value-of select="$own" /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="so">
        <xsl:for-each select="$count"><xsl:call-template name="about-it"><xsl:with-param name="each" select="string($each)" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:for-each>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="not($count/* or $leaving) and self::group"><xsl:apply-templates select="." mode="field" />.size()</xsl:when>
        <xsl:when test="not($count/*) and self::group"><xsl:text>countOf(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, [](const Thing&amp; each) { return !each.gone; })</xsl:text></xsl:when>
        <xsl:when test="not($count/*)">1</xsl:when>
        <xsl:when test="self::group"><xsl:text>countOf(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(', [', substring(concat('&amp;', $thing), 1, 99 * boolean($count/ancestor::group)), substring('this', 1, 4 * not($count/ancestor::group)), '](const ')" /><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $each, ') { return ', substring(concat('!', $each, '.gone &amp;&amp; '), 1, 99 * (.//despawn or .//merge)), $so, '; })')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('(', $so, ' ? 1 : 0)')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="$cast = '-'">)</xsl:if>
    <xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
