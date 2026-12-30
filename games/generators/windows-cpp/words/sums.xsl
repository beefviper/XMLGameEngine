<?xml version="1.0" encoding="UTF-8"?>
<!-- sums.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 30, 2026 -->

<!-- <sums>: how the hard sums are done. With a table of angles there are so many ways to
     face, and the sine of each is looked up; a rough distance is the longer side and half
     the shorter. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/sums | sums/angles | sums/angles/@method | angles/directions | sums/distances | sums/distances/@method" mode="knows" />

  <xsl:variable name="tabled" select="/game/sums/angles/@method = 'table'" />
  <xsl:variable name="rough" select="/game/sums/distances/@method = 'rough'" />

  <!-- how long a way is: std::hypot(way.x, way.y) -->
  <xsl:template name="how-long">
    <xsl:param name="way" select="'way'" />
    <xsl:choose>
      <xsl:when test="$rough"><xsl:value-of select="concat('roughly(', $way, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('std::hypot(', $way, '.x, ', $way, '.y)')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the same way, one long: way / apart -->
  <xsl:template name="one-long">
    <xsl:param name="way" select="'way'" />
    <xsl:param name="length" />
    <xsl:choose>
      <xsl:when test="$tabled"><xsl:value-of select="concat('facing(directionOver(', $way, '))')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($way, ' / ', $length)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the degrees a thing with that heading is seen turned -->
  <xsl:template name="seen-turned">
    <xsl:param name="heading" select="'thing.heading'" />
    <xsl:choose>
      <xsl:when test="$tabled"><xsl:value-of select="concat('degreesOf(directionOf(', $heading, '))')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$heading" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- before Thing -->
  <xsl:template name="sums-verbs">
    <xsl:if test="$rough and ($near-by or //throw)">
// How long a way is, near enough: the longer of its two sides and half the shorter.
inline float roughly(sf::Vector2f way)
{
	const float across = std::abs(way.x);
	const float down = std::abs(way.y);
	return std::max(across, down) + std::min(across, down) / 2;
}
</xsl:if>
    <xsl:if test="$tabled">
// So many ways to face, by number from straight up, clockwise.
constexpr int directions = <xsl:value-of select="normalize-space(/game/sums/angles/directions)" /><xsl:if test="not(/game/sums/angles/directions)">32</xsl:if>;

// The sine of each.
inline const std::array&lt;float, directions&gt; sines = []
{
	std::array&lt;float, directions&gt; table{};
	for (int way = 0; way &lt; directions; ++way)
	{
		table[static_cast&lt;std::size_t&gt;(way)] = std::sin(2 * std::numbers::pi_v&lt;float&gt; * static_cast&lt;float&gt;(way) / directions);
	}
	return table;
}();

// Between each two up to the side, how far across it is for one up.
inline const std::array&lt;float, directions / 4&gt; slopesBetween = []
{
	std::array&lt;float, directions / 4&gt; table{};
	for (int way = 0; way &lt; directions / 4; ++way)
	{
		table[static_cast&lt;std::size_t&gt;(way)] = std::tan(2 * std::numbers::pi_v&lt;float&gt; * (static_cast&lt;float&gt;(way) + 0.5f) / directions);
	}
	return table;
}();

// The way to face nearest to an angle in degrees.
inline int directionOf(float degrees)
{
	const int way = static_cast&lt;int&gt;(std::lround(std::fmod(degrees, 360.0f) * directions / 360)) % directions;
	return way &lt; 0 ? way + directions : way;
}

// The one nearest to a way across the screen, found by comparing.
inline int directionOver(sf::Vector2f way)
{
	int turns = 0;
	for (const float slope : slopesBetween)
	{
		if (std::abs(way.x) &lt;= std::abs(way.y) * slope) { break; }
		++turns;
	}
	const int fromUp = way.y > 0 ? directions / 2 - turns : turns;
	return way.x &lt; 0 &amp;&amp; fromUp > 0 ? directions - fromUp : fromUp;
}

inline float degreesOf(int direction) { return static_cast&lt;float&gt;(direction) * 360 / directions; }
inline float sineOf(int direction) { return sines[static_cast&lt;std::size_t&gt;(direction % directions)]; }
inline float cosineOf(int direction) { return sineOf(direction + directions / 4); }

// The way straight on, one long.
inline sf::Vector2f facing(int direction) { return { sineOf(direction), -cosineOf(direction) }; }
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
