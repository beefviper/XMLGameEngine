<?xml version="1.0" encoding="UTF-8"?>
<!-- hexagons.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <cells><hex /></cells>: each row of the map half a tile further right than the one
     above. <cells><gap char="-" /></cells>: where a map's rows have that letter there is
     no cell, and what goes from cell to cell goes on over it. <edge char="-"><across />:
     letters that are lines drawn from one cell to another, which pieces go along. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="slanted-maps" select="$maps[cells/hex]" />
  <xsl:variable name="gap-maps" select="$maps[cells/gap]" />

  <xsl:template match="map/cells[hex or gap]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="edge and (count(.. | $board-map) != 1 or not($moving-pieces) or hex)">with lines between them, of what no piece goes along</xsl:when>
      <xsl:when test="*[not(self::hex or self::gap[@char] or self::edge)] or @*">of more kinds than hexagons and gaps</xsl:when>
      <xsl:when test="gap and ..//collision[@edge]">with gaps, where something meets the edge</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="cells/edge | cells/edge/@char | edge/across | edge/down | edge/falling | edge/rising" mode="knows" />
  <xsl:template match="cells/hex | cells/gap | cells/gap/@char" mode="knows" />

  <!-- what a map has at the end of its record: its gaps' letter, whether it slants -->
  <xsl:template name="map-kind">
    <xsl:choose>
      <xsl:when test="cells/gap"><xsl:value-of select="concat(&quot;, '&quot;, cells/gap/@char, &quot;'&quot;)" /></xsl:when>
      <xsl:when test="cells/hex and $gap-maps">, '\0'</xsl:when>
    </xsl:choose>
    <xsl:if test="cells/hex">, true</xsl:if>
    <xsl:if test="cells/height"><xsl:value-of select="concat(', ', normalize-space(cells/height))" /></xsl:if>
  </xsl:template>
  <xsl:template name="map-kind-fields">
    <xsl:if test="$tall-maps">&#9;int tall = 1; // rows to a cell, what is in it stacked&#10;</xsl:if>
    <xsl:if test="$gap-maps">&#9;char gap = '\0'; // the letter of what is no cell&#10;</xsl:if>
    <xsl:if test="$slanted-maps">&#9;bool hexagons = false; // each row half a tile further right than the one above&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="map-kind-functions">
    <xsl:if test="$gap-maps"><xsl:text>
	bool isGap(Cell cell) const
	{
		return isInside(cell) &amp;&amp; rows[static_cast&lt;std::size_t&gt;(cell.row - 1)][static_cast&lt;std::size_t&gt;(cell.column - 1)] == gap;
	}

	bool has(Cell cell) const { return isInside(cell) &amp;&amp; !isGap(cell); }
</xsl:text></xsl:if>
    <xsl:if test="$slanted-maps"><xsl:text>
	sf::Vector2f middleOf(Cell cell) const
	{
		const float further = hexagons ? static_cast&lt;float&gt;(cell.row - 1) / 2 : 0;
		const sf::Vector2f before{ static_cast&lt;float&gt;(cell.column) - 0.5f + further, static_cast&lt;float&gt;(cell.row) - 0.5f };
		return corner + tile.componentWiseMul(before);
	}
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="over-gaps">
    <xsl:if test="$gap-maps"><xsl:text>
// The next cell of the map that way, over its gaps.
inline Cell beside(const Map&amp; map, Cell cell, Side way)
{
	Cell next = beside(cell, way);
	while (map.isGap(next)) { next = beside(next, way); }
	return next;
}
</xsl:text></xsl:if>
  </xsl:template>

  <!-- the pointer, over a map whose cells are not in line -->
  <xsl:template name="every-cell">
    <xsl:if test="$onto-tracks[not(onto)]"><xsl:text>
// Every cell of a map.
inline std::vector&lt;Cell&gt; cellsOf(const Map&amp; map)
{
	std::vector&lt;Cell&gt; cells;
	eachCell(map, [&amp;](Cell cell, char) { if (map.has(cell)) { cells.push_back(cell); } });
	return cells;
}
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="track-slanted"><xsl:text>
// Into the one of those cells whose middle is nearest, while it points over the map</xsl:text><xsl:if test="$gap-maps">
// and at a cell of it, not at a gap</xsl:if><xsl:text>.
inline void trackOnto(Thing&amp; thing, const Map&amp; map, sf::Vector2f at, const std::vector&lt;Cell&gt;&amp; cells)
{
	const sf::Vector2f all = map.tile.componentWiseMul({ static_cast&lt;float&gt;(map.rows.front().size()), static_cast&lt;float&gt;(map.rows.size()) });
	const float further = map.hexagons ? map.tile.x * static_cast&lt;float&gt;(map.rows.size() - 1) / 2 : 0;
	const sf::Vector2f over = at - map.corner;
	if (cells.empty() || over.x &lt; 0 || over.y &lt; 0 || over.x &gt; all.x + further || over.y &gt; all.y) { return; }
	const auto farOff = [&amp;](Cell cell) { return (map.middleOf(cell) - at).length(); };
	const Cell nearest = *std::ranges::min_element(cells, {}, farOff);
	</xsl:text><xsl:if test="$gap-maps">if (farOff(nearest) &lt;= 0.6f * std::max(map.tile.x, map.tile.y)) { putInCell(thing, map, nearest); }</xsl:if><xsl:if test="not($gap-maps)">putInCell(thing, map, nearest);</xsl:if><xsl:text>
}
</xsl:text></xsl:template>

  <!-- in board.cpp -->
  <xsl:template name="board-shape">
    <xsl:if test="$board-map/cells/gap">
      <xsl:text>
		// The shape of the board: a dot where there is a cell</xsl:text><xsl:if test="$board-map/cells/edge">, and the lines between them</xsl:if><xsl:text>.
		constexpr std::string_view shape[]{
</xsl:text>
      <xsl:for-each select="$board-map[cells/edge]/row"><xsl:value-of select="concat('&#9;&#9;&#9;R&quot;(', translate(translate(., ../cells/gap/@char, ' '), concat(' ', ../cells/edge[across]/@char, ../cells/edge[down]/@char, ../cells/edge[falling]/@char, ../cells/edge[rising]/@char, translate(., concat(' ', ../cells/gap/@char, ../cells/edge[1]/@char, ../cells/edge[2]/@char, ../cells/edge[3]/@char, ../cells/edge[4]/@char), '')), concat(' ', substring('-', 1, count(../cells/edge/across)), substring('|', 1, count(../cells/edge/down)), substring('\', 1, count(../cells/edge/falling)), substring('/', 1, count(../cells/edge/rising)), '........................')), ')&quot;,&#10;')" /></xsl:for-each>
      <xsl:for-each select="$board-map[not(cells/edge)]/row"><xsl:value-of select="concat('&#9;&#9;&#9;&quot;', translate(translate(., ../cells/gap/@char, ' '), translate(., concat(' .', ../cells/gap/@char), ''), '........................'), '&quot;,&#10;')" /></xsl:for-each>
      <xsl:text>		};
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
