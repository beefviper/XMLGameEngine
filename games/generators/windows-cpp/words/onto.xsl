<?xml version="1.0" encoding="UTF-8"?>
<!-- onto.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <hop> and <track> with <onto>: only to cells that hold one of those classes, the
     nearest that way or the nearest the pointer. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="onto-hops" select="$maps//action/hop[onto]" />
  <xsl:variable name="onto-tracks" select="$maps//action/track[onto or ancestor::map/cells/*]" />

  <xsl:template match="hop/onto | track/onto | onto/@class" mode="knows" />
  <xsl:template match="hop[onto] | track[onto]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(ancestor::map) or not(parent::action) or *[not(self::onto)]">of what stands in no cell, or in a rule</xsl:when>
      <xsl:when test="onto[not(@class = $maps/group/@class)]">where nothing of the class is</xsl:when>
      <xsl:when test="self::track and ../*[not(self::track)]">beside other things its action does</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- cellsOf(hslots, vslots) -->
  <xsl:template match="track[not(onto)]" mode="onto-cells" priority="1">cellsOf(<xsl:apply-templates select="ancestor::map" mode="field" />)</xsl:template>
  <xsl:template match="hop | track" mode="onto-cells">
    <xsl:text>cellsOf(</xsl:text>
    <xsl:for-each select="$maps/group[@class = current()/onto/@class]"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="field" /></xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="hop[onto]" mode="refusable" priority="3">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('hopOnto(', $thing, ', ')" /><xsl:apply-templates select="ancestor::map" mode="field" /><xsl:text>, </xsl:text><xsl:call-template name="side-of" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="." mode="onto-cells" /><xsl:text>, columnKept)</xsl:text>
  </xsl:template>
  <xsl:template match="hop[onto]" mode="statement" priority="3"><xsl:param name="thing" /><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>;<xsl:text /></xsl:template>

  <xsl:template name="onto-fields"><xsl:if test="$onto-hops">&#10;&#9;&#9;ColumnKept columnKept;&#10;</xsl:if></xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="onto-verbs">
    <xsl:if test="$onto-hops or $onto-tracks/onto">
      <xsl:text>
// The cells those are in.
template &lt;typename... Groups&gt;
std::vector&lt;Cell&gt; cellsOf(const Groups&amp;... groups)
{
	std::vector&lt;Cell&gt; cells;
	const auto add = [&amp;](const auto&amp; group) { for (const Thing&amp; thing : group) { cells.push_back(thing.cell); } };
	(add(groups), ...);
	return cells;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$onto-hops">
      <xsl:text>
// The column one going up and down cells that do not line up keeps to, as a text
// cursor does, and the cell it was left in.
struct ColumnKept
{
	int column = 0;
	Cell cell;
};

// To the nearest of those cells that way: left and right along its row, up and down
// to the nearest row that has one, in it the nearest the column kept. False when
// there is none.
inline bool hopOnto(Thing&amp; thing, const Map&amp; map, Side side, const std::vector&lt;Cell&gt;&amp; cells, ColumnKept&amp; kept)
{
	const bool upDown = side == Side::Top || side == Side::Bottom;
	const int ahead = side == Side::Bottom || side == Side::Right ? 1 : -1;
	if (!upDown || kept.cell != thing.cell) { kept.column = thing.cell.column; }
	const auto farOff = [&amp;](Cell cell) // along the way first, then across it
	{
		return upDown ? std::tuple{ (cell.row - thing.cell.row) * ahead, std::abs(cell.column - kept.column), cell.column }
			: std::tuple{ (cell.column - thing.cell.column) * ahead, 0, 0 };
	};
	const Cell* best = nullptr;
	for (const Cell&amp; cell : cells)
	{
		if (std::get&lt;0&gt;(farOff(cell)) &lt;= 0 || (!upDown &amp;&amp; cell.row != thing.cell.row)) { continue; }
		if (!best || farOff(cell) &lt; farOff(*best)) { best = &amp;cell; }
	}
	if (!best) { return false; }
	putInCell(thing, map, *best);
	kept.cell = upDown ? *best : Cell{};
	return true;
}
</xsl:text>
    </xsl:if>
    <xsl:call-template name="every-cell" />
    <xsl:if test="$onto-tracks and $slanted-maps"><xsl:call-template name="track-slanted" /></xsl:if>
    <xsl:if test="$onto-tracks and not($slanted-maps)">
      <xsl:text>
// Into the one of those cells whose middle is nearest, while it points over the map.
inline void trackOnto(Thing&amp; thing, const Map&amp; map, sf::Vector2f at, const std::vector&lt;Cell&gt;&amp; cells)
{
	const sf::Vector2f over{ (at.x - map.corner.x) / map.tile.x, (at.y - map.corner.y) / map.tile.y };
	if (cells.empty() || !map.has({ static_cast&lt;int&gt;(std::floor(over.x)) + 1, static_cast&lt;int&gt;(std::floor(over.y)) + 1 })) { return; }
	const auto farOff = [&amp;](Cell cell)
	{
		const float x = (static_cast&lt;float&gt;(cell.column) - 0.5f - over.x) * map.tile.x;
		const float y = (static_cast&lt;float&gt;(cell.row) - 0.5f - over.y) * map.tile.y;
		return x * x + y * y;
	};
	putInCell(thing, map, *std::ranges::min_element(cells, {}, farOff));
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
