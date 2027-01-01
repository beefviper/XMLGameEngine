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
  <xsl:variable name="tile-maps" select="/game/states/objects/map[not(cells)] | $states/objects/map[not(cells)]" />

  <xsl:template match="state/objects/map[row] | states/objects/map[row][not(cells)] | group/@map | group/@char | group/@most | centered/on-tile | on-tile/@axis | on-tile/@map | on-tile/@char" mode="knows" />
  <xsl:template match="object/position//on-tile/@between | member/position//on-tile/@between" mode="knows" />

  <xsl:template match="map[not(cells)]" mode="record">
    <xsl:text>&#10;&#9;// A letter a tile, for what starts there.&#10;</xsl:text>
    <xsl:call-template name="map-record" />
  </xsl:template>

  <!-- layTiles(cells, comb, '#'); -->
  <xsl:template match="group[@map]" mode="arrange" priority="1"><xsl:if test="count(. | $laid-again) != count($laid-again) or not($laid-again)"><xsl:apply-templates select="." mode="lay" /></xsl:if></xsl:template>
  <xsl:template match="group" mode="lay">
    <xsl:text>&#9;&#9;layTiles(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, </xsl:text>
    <xsl:call-template name="its-map"><xsl:with-param name="name" select="@map" /></xsl:call-template><xsl:text>, </xsl:text><xsl:choose>
      <xsl:when test="string-length(@char) &gt; 1"><xsl:value-of select="concat('&quot;', @char, '&quot;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($quote, substring('\', 1, number(@char = '\')), @char, $quote)" /></xsl:otherwise>
    </xsl:choose><xsl:text>);&#10;</xsl:text>
  </xsl:template>
  <xsl:variable name="quote">'</xsl:variable>

  <!-- a map each room has other rows of: roomHouses, and what is on it is on that of its room -->
  <!-- what is laid again as a scene is entered: none of a room's, which is as it was left -->
  <xsl:variable name="laid-again" select="$grids[@map = $tile-maps[@in]/@name][ancestor-or-self::*/@in and not(ancestor-or-self::*/@only)][not($rooms)]" />
  <xsl:template name="lay-again">
    <!-- and where the one thing on a tile of its own starts -->
    <xsl:variable name="placed-again" select="$objects[position//on-tile/@map = $tile-maps[@in]/@name][@in and not(@only)][not($rooms)]" />
    <xsl:for-each select="$tile-maps[@name = $laid-again/@map or @name = $placed-again/position//on-tile/@map]">
      <xsl:text>&#9;&#9;const Map&amp; its</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="of-rooms" />
      <xsl:text>.at(static_cast&lt;std::size_t&gt;(number - 1));&#10;</xsl:text>
      <xsl:apply-templates select="$laid-again[@map = current()/@name]" mode="lay" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="map" mode="of-rooms"><xsl:variable name="map" select="@name" /><xsl:for-each select="$scenes"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@one, '-', $map, 's')" /></xsl:call-template></xsl:for-each></xsl:template>
  <xsl:template name="its-map">
    <xsl:param name="name" />
    <xsl:variable name="room" select="$scenes/scene[@name = current()/ancestor-or-self::*[@only][1]/@only]" />
    <xsl:for-each select="$tile-maps[@name = $name]">
      <xsl:choose>
        <xsl:when test="@in and not($room)"><xsl:value-of select="'its'" /><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:when>
        <xsl:when test="@in"><xsl:apply-templates select="." mode="of-rooms" /><xsl:value-of select="concat('[', count($room/preceding-sibling::scene), ']')" /></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="field" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="objects/map[@in] | scenes/scene/map[@name = //objects/map/@name] | scene/map/@name" mode="knows" />
  <!-- the maps of cells that have other rows in each scene -->
  <xsl:variable name="rooms-of-maps" select="$maps[@in]" />
  <xsl:template match="map[@in]" mode="record" priority="1">
    <xsl:variable name="map" select="." />
    <xsl:value-of select="concat('&#10;&#9;// A letter a ', substring('tile, for what starts there', 1, 99 * not(cells)), substring('cell', 1, 4 * boolean(cells)), ': the ', @name, ' of each ', $scenes/@one, '.&#10;&#9;inline const std::array&lt;Map, ', count($scenes/scene), '&gt; ')" />
    <xsl:apply-templates select="." mode="of-rooms" /><xsl:text>{ {&#10;</xsl:text>
    <xsl:for-each select="$scenes/scene">
      <xsl:text>&#9;&#9;{ </xsl:text>
      <xsl:for-each select="$map"><xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template><xsl:text>, { </xsl:text><xsl:apply-templates select="tile/width" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="tile/height" mode="value" /></xsl:for-each>
      <xsl:text> }, {&#10;</xsl:text>
      <xsl:for-each select="map[@name = $map/@name]/row"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="string(.)" /></xsl:call-template><xsl:text>,&#10;</xsl:text></xsl:for-each>
      <xsl:text>&#9;&#9;} },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;} };&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="position" mode="on-tile">
    <xsl:param name="thing" />
    <xsl:variable name="tile" select="x/centered/on-tile" />
    <xsl:text>placesOn(</xsl:text><xsl:call-template name="its-map"><xsl:with-param name="name" select="$tile/@map" /></xsl:call-template>
    <xsl:value-of select="concat(', ', $quote, $tile/@char, $quote, ', ', $thing, '.size).front()')" />
    <!-- half a tile on -->
    <xsl:if test="$tile/@between"><xsl:text> + sf::Vector2f{ </xsl:text>
      <xsl:if test="$tile/@between = 'down'">0, </xsl:if>
      <xsl:call-template name="its-map"><xsl:with-param name="name" select="$tile/@map" /></xsl:call-template>
      <xsl:choose><xsl:when test="$tile/@between = 'down'">.tile.y / 2 }</xsl:when><xsl:otherwise>.tile.x / 2, 0 }</xsl:otherwise></xsl:choose>
    </xsl:if>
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
// One of them on each tile with that letter<xsl:if test="$grids[@most]">; those left over are out of the game</xsl:if>.
template &lt;typename Things&gt;
void layTiles(Things&amp; things, const Map&amp; map, char letter)
{
	const std::vector&lt;sf::Vector2f&gt; places = placesOn(map, letter, things.front().size);
<xsl:choose><xsl:when test="$grids[@most]">	for (std::size_t i = 0; i &lt; things.size(); ++i)
	{
		things[i].visible = i &lt; places.size();
		if (things[i].visible) { things[i].start = things[i].position = places[i]; }
	}
</xsl:when><xsl:otherwise>	for (std::size_t i = 0; i &lt; things.size(); ++i) { things[i].start = things[i].position = places.at(i); }
</xsl:otherwise></xsl:choose>}
</xsl:if></xsl:if>
  </xsl:template>
</xsl:stylesheet>
