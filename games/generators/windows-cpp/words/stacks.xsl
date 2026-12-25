<?xml version="1.0" encoding="UTF-8"?>
<!-- stacks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <cells> with a <height>: each cell is so many rows of the map, and what stands in one
     is stacked in it from the edge of the board. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="tall-maps" select="$maps[cells/height]" />
  <xsl:variable name="stacked" select="$tall-maps[group]" />

  <xsl:template match="map/cells[height]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="*[not(self::height)] or @* or string(number(height)) = 'NaN'">of more kinds than tall ones</xsl:when>
      <xsl:when test="..//collision or ..//track">where something meets another, or follows the mouse</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="cells/height" mode="knows" priority="3" />

  <!-- in listThings() -->
  <xsl:template name="stack-calls">
    <xsl:for-each select="$stacked">
      <xsl:text>&#9;&#9;stackIn(</xsl:text><xsl:apply-templates select="." mode="field" />
      <xsl:for-each select="group">, <xsl:apply-templates select="." mode="field" /></xsl:for-each>
      <xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="stack-verbs">
    <xsl:if test="$stacked"><xsl:text>
// Stacks what is in each cell of a map, from the edge of the map it is nearer: a tile
// each, closer together where they would not fit.
template &lt;typename... Groups&gt;
void stackIn(const Map&amp; map, Groups&amp;... groups)
{
	std::vector&lt;Thing*&gt; all;
	add(all, groups...);
	std::ranges::stable_sort(all, {}, [](const Thing* thing) { return std::pair(thing-&gt;cell.row, thing-&gt;cell.column); });
	const float height = map.tile.y * static_cast&lt;float&gt;(map.tall);
	for (auto next = all.begin(); next != all.end();)
	{
		const Cell cell = (*next)-&gt;cell;
		const auto end = std::find_if(next, all.end(), [cell](const Thing* thing) { return thing-&gt;cell != cell; });
		const auto many = static_cast&lt;int&gt;(end - next);
		const float step = many &lt;= map.tall ? map.tile.y : (height - map.tile.y) / static_cast&lt;float&gt;(many - 1);
		const bool fromBelow = cell.row &gt; (static_cast&lt;int&gt;(map.rows.size()) / map.tall + 1) / 2;
		for (float at = 0; next != end; ++next, at += step)
		{
			Thing&amp; thing = **next;
			const float in = std::clamp(at + (map.tile.y - thing.size.y) / 2, 0.0f, std::max(0.0f, height - thing.size.y));
			thing.position.y = map.corner.y + static_cast&lt;float&gt;(cell.row - 1) * height + (fromBelow ? height - thing.size.y - in : in);
		}
	}
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
