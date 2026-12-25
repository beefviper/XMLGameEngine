<?xml version="1.0" encoding="UTF-8"?>
<!-- polygon.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <polygon>: a picture of filled shapes, <drawing>s and those written in a <sprite>
     (../prepare.xsl makes them pictures like any other), painted row by row as those in
     rows are (bitmap.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="with-polygons" select="$bitmaps[not($pixels)][polygon or key('picture', @from)/polygon]" />
  <!-- what is touched where it is drawn is a picture in rows, filled as it is made -->
  <xsl:variable name="filled" select="$bitmaps[$pixels][polygon or key('picture', @from)/polygon]" />
  <!-- not drawn afresh each time, as lines are -->
  <xsl:variable name="painted" select="$in-rows | $with-polygons | $with-drawings" />

  <xsl:template match="bitmap/polygon | polygon/point" mode="knows" />
  <xsl:template match="bitmap/polygon" mode="knows" priority="1"><xsl:if test="$pixels and ../polygon[2]">one of several, touched where it is drawn</xsl:if></xsl:template>
  <xsl:template match="point/x | point/y" mode="knows"><xsl:if test="string(number(.)) = 'NaN'">worked out</xsl:if></xsl:template>
  <xsl:template match="bitmap/polygon/color" mode="knows"><xsl:if test="not(contains($colors, concat(' ', normalize-space(.), '=')))">the color <xsl:value-of select="." /></xsl:if></xsl:template>

  <!-- inline const Picture markerPicture{ {
       	{ { { 6, 0 }, { 12, 12 }, { 0, 12 } }, yellow },
       } }; -->
  <xsl:template match="bitmap[polygon]" mode="constant" priority="1">
    <xsl:choose>
      <xsl:when test="$filled"><xsl:call-template name="filled-constant" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="polygons-constant" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="polygons-constant">
    <xsl:text>&#9;inline const Picture </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ </xsl:text>
    <xsl:if test="$in-rows">{}, 1, {}, </xsl:if><xsl:if test="$drawn-with-lines">{}, </xsl:if><xsl:text>{&#10;</xsl:text>
    <xsl:for-each select="polygon">
      <xsl:text>&#9;&#9;{ { </xsl:text>
      <xsl:for-each select="point"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>{ </xsl:text><xsl:call-template name="literal"><xsl:with-param name="number" select="number(x)" /></xsl:call-template>, <xsl:call-template name="literal"><xsl:with-param name="number" select="number(y)" /></xsl:call-template><xsl:text> }</xsl:text></xsl:for-each>
      <xsl:text> }, </xsl:text><xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">sf::Color::White</xsl:if>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;} };&#10;</xsl:text>
  </xsl:template>

  <!-- inline const Picture hillPicture{ filled({ { 0, 600 }, { 0, 450 }, { 800, 600 } }), 1, { { '*', green } } }; -->
  <xsl:template name="filled-constant">
    <xsl:text>&#9;inline const Picture </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ filled({ </xsl:text>
    <xsl:for-each select="polygon/point"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>{ </xsl:text><xsl:call-template name="literal"><xsl:with-param name="number" select="number(x)" /></xsl:call-template>, <xsl:call-template name="literal"><xsl:with-param name="number" select="number(y)" /></xsl:call-template><xsl:text> }</xsl:text></xsl:for-each>
    <xsl:text> }), 1, { { '*', </xsl:text><xsl:apply-templates select="polygon/color" mode="color" /><xsl:if test="not(polygon/color)">sf::Color::White</xsl:if><xsl:text> } } };&#10;</xsl:text>
  </xsl:template>

  <!-- in verbs.h, before pictures -->
  <xsl:template name="polygon-type">
    <xsl:if test="$with-polygons or $filled or $fields">
      <xsl:text>
// Where a line across, that far down, meets the sides round some corners, from the
// left: it goes in at the first, out at the second, in again at the third.
inline std::vector&lt;float&gt; crossings(const std::vector&lt;sf::Vector2f&gt;&amp; corners, float down)
{
	std::vector&lt;float&gt; met;
	for (std::size_t i = 0; i &lt; corners.size(); ++i)
	{
		const sf::Vector2f from = corners[i];
		const sf::Vector2f to = corners[(i + 1) % corners.size()];
		if ((from.y &lt;= down) != (to.y &lt;= down)) { met.push_back(from.x + (down - from.y) * (to.x - from.x) / (to.y - from.y)); }
	}
	std::sort(met.begin(), met.end());
	return met;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$filled">
      <xsl:text>
// The rows of a picture that is one filled shape: a star for each pixel whose middle is
// inside those corners.
inline std::vector&lt;std::string&gt; filled(const std::vector&lt;sf::Vector2f&gt;&amp; corners)
{
	sf::Vector2f size;
	for (const sf::Vector2f corner : corners) { size = { std::max(size.x, std::ceil(corner.x)), std::max(size.y, std::ceil(corner.y)) }; }
	std::vector&lt;std::string&gt; rows(static_cast&lt;std::size_t&gt;(size.y), std::string(static_cast&lt;std::size_t&gt;(size.x), '.'));
	float down = 0.5f;
	for (std::string&amp; row : rows)
	{
		const std::vector&lt;float&gt; met = crossings(corners, down++);
		for (std::size_t i = 0; i + 1 &lt; met.size(); i += 2)
		{
			const auto from = static_cast&lt;std::size_t&gt;(std::ceil(met[i] - 0.5f));
			const auto to = static_cast&lt;std::size_t&gt;(std::ceil(met[i + 1] - 0.5f));
			std::fill(row.begin() + static_cast&lt;std::ptrdiff_t&gt;(from), row.begin() + static_cast&lt;std::ptrdiff_t&gt;(to), '*');
		}
	}
	return rows;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$with-polygons">
      <xsl:text>
// A filled shape of a picture.
struct Polygon
{
	std::vector&lt;sf::Vector2f&gt; corners;
	sf::Color color;
};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="polygon-size">
    <xsl:text>	sf::Vector2f size;
	for (const Polygon&amp; polygon : picture.polygons)
	{
		for (const sf::Vector2f corner : polygon.corners) { size = { std::max(size.x, std::ceil(corner.x)), std::max(size.y, std::ceil(corner.y)) }; }
	}
	return size;
</xsl:text>
  </xsl:template>

  <!-- in main.cpp, in painted() -->
  <xsl:template name="paint-polygons">
    <xsl:param name="indent" />
    <xsl:value-of select="concat(
      $indent, 'for (const Polygon&amp; polygon : picture.polygons)&#10;',
      $indent, '{&#10;',
      $indent, '&#9;for (unsigned y = 0; y &lt; size.y; ++y)&#10;',
      $indent, '&#9;{&#10;',
      $indent, '&#9;&#9;// those whose middles are inside&#10;',
      $indent, '&#9;&#9;const std::vector&lt;float&gt; met = crossings(polygon.corners, static_cast&lt;float&gt;(y) + 0.5f);&#10;',
      $indent, '&#9;&#9;for (std::size_t i = 0; i + 1 &lt; met.size(); i += 2)&#10;',
      $indent, '&#9;&#9;{&#10;',
      $indent, '&#9;&#9;&#9;for (auto x = static_cast&lt;unsigned&gt;(std::ceil(met[i] - 0.5f)); static_cast&lt;float&gt;(x) + 0.5f &lt; met[i + 1]; ++x) { image.setPixel({ x, y }, polygon.color); }&#10;',
      $indent, '&#9;&#9;}&#10;',
      $indent, '&#9;}&#10;',
      $indent, '}&#10;')" />
  </xsl:template>
</xsl:stylesheet>
