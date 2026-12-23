<?xml version="1.0" encoding="UTF-8"?>
<!-- tiles.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <map> of tiles: rows of letters that only say where things start, each in the
     middle of a tile of its letter (../../words/tiles.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- one group of several letters, each thing knowing its own (../prepare.xsl), and
       groups of only such -->
  <xsl:variable name="lettered" select="$grids[string-length(@char) &gt; 1]" />
  <xsl:variable name="by-letter" select="$lettered | $outer-groups[not(.//group[not(group)][not(string-length(@char) &gt; 1)])]" />
  <xsl:variable name="tile-maps" select="$states/objects/map[not(cells)]" />

  <xsl:template match="state/objects/map[row] | group/@map | group/@char | centered/on-tile | on-tile/@axis | on-tile/@map | on-tile/@char" mode="knows" />

  <xsl:template match="map[not(cells)]" mode="record">
    <xsl:text>&#10;&#9;// A letter a tile, for what starts there.&#10;</xsl:text>
    <xsl:call-template name="map-record" />
  </xsl:template>

  <!-- layTiles(cells, comb, '#'); -->
  <xsl:template match="group[@map]" mode="arrange" priority="1">
    <xsl:text>&#9;&#9;layTiles(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="$tile-maps[@name = current()/@map]" mode="field" /><xsl:text>, </xsl:text><xsl:choose>
      <xsl:when test="string-length(@char) &gt; 1"><xsl:value-of select="concat('&quot;', @char, '&quot;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($quote, @char, $quote)" /></xsl:otherwise>
    </xsl:choose><xsl:text>);&#10;</xsl:text>
  </xsl:template>
  <xsl:variable name="quote">'</xsl:variable>

  <xsl:template match="position" mode="on-tile">
    <xsl:param name="thing" />
    <xsl:variable name="tile" select="x/centered/on-tile" />
    <xsl:text>placesOn(</xsl:text><xsl:apply-templates select="$tile-maps[@name = $tile/@map]" mode="field" />
    <xsl:value-of select="concat(', ', $quote, $tile/@char, $quote, ', ', $thing, '.size).front()')" />
  </xsl:template>

  <xsl:template name="tile-verbs">
    <xsl:if test="$tile-maps">
      <xsl:if test="not($maps)">
// A map drawn in rows of letters, each letter a tile of that size, the first with
// its top left at `corner`.
struct Map
{
	sf::Vector2f corner;
	sf::Vector2f tile;
	std::vector&lt;std::string_view&gt; rows;
};
</xsl:if>
// Where a thing of that size is in the middle of each tile with that letter, a row
// after the other.
inline std::vector&lt;sf::Vector2f&gt; placesOn(const Map&amp; map, char letter, sf::Vector2f size)
{
	std::vector&lt;sf::Vector2f&gt; places;
	sf::Vector2f tile = map.corner;
	for (const std::string_view row : map.rows)
	{
		tile.x = map.corner.x;
		for (const char its : row)
		{
			if (its == letter) { places.push_back(tile + (map.tile - size) / 2.0f); }
			tile.x += map.tile.x;
		}
		tile.y += map.tile.y;
	}
	return places;
}
<xsl:if test="$lettered">
// One of them on each tile with one of those letters, which it knows.
template &lt;typename Things&gt;
void layTiles(Things&amp; things, const Map&amp; map, std::string_view letters)
{
	std::size_t i = 0;
	for (const char letter : letters)
	{
		for (const sf::Vector2f place : placesOn(map, letter, things.front().size))
		{
			things.at(i).start = things.at(i).position = place;
			things.at(i++).letter = letter;
		}
	}
}
</xsl:if><xsl:if test="$grids[@map][count(. | $lettered) != count($lettered)]">
// One of them on each tile with that letter.
template &lt;typename Things&gt;
void layTiles(Things&amp; things, const Map&amp; map, char letter)
{
	const std::vector&lt;sf::Vector2f&gt; places = placesOn(map, letter, things.front().size);
	for (std::size_t i = 0; i &lt; things.size(); ++i) { things[i].start = things[i].position = places.at(i); }
}
</xsl:if></xsl:if>
  </xsl:template>
</xsl:stylesheet>
