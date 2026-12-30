<?xml version="1.0" encoding="UTF-8"?>
<!-- hole.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <hole>9<rough>0.5</rough></hole>: a round piece out of a thing's picture where
     something struck it, of its rim up to that share left standing here and there. The
     thing has a picture of its own from then on, a letter a pixel. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="holed" select="$kinds[collisions/collision/hole]" />

  <xsl:template match="collision/hole" mode="knows">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]" />
    <xsl:choose>
      <xsl:when test="../@edge or count($its/sprite) != 1 or not($its/sprite/bitmap) or key('pictures-named', $its/sprite/bitmap/@from)[polygon or line]">in what is not one picture in rows</xsl:when>
      <xsl:when test="$its//variables/variable or $its//timers or $its//actions">in a thing with numbers of its own</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:key name="pictures-named" match="/game/pictures/bitmap" use="@name" />
  <xsl:template match="hole/rough" mode="knows" />

  <!-- struct Pylon is a Chipped -->
  <xsl:template match="*[self::object or self::group][collisions/collision/hole]" mode="base" priority="2">Chipped</xsl:template>

  <!-- cutHole(pylon, other, 9, 0.5f, random); -->
  <xsl:template match="hole" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('cutHole(', $thing, ', other, ', normalize-space(text()[normalize-space()]))" />
    <xsl:if test="$rough-holes"><xsl:text>, </xsl:text><xsl:choose><xsl:when test="rough"><xsl:apply-templates select="rough" mode="value" /></xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose>, random</xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:variable name="rough-holes" select="//collision/hole/rough" />

  <xsl:template match="hole" mode="verb">
// A thing whose picture is its own once a hole is cut in it.
struct Chipped : Thing
{
	Picture own;
};

// The rows of a picture, a letter a pixel.
inline std::vector&lt;std::string&gt; pixelRows(const Picture&amp; picture)
{
	const auto times = static_cast&lt;std::size_t&gt;(picture.scale);
	std::vector&lt;std::string&gt; rows;
	for (const std::string&amp; row : picture.rows)
	{
		std::string wide;
		for (const char letter : row) { wide.append(times, letter); }
		rows.insert(rows.end(), times, wide);
	}
	return rows;
}

// Where the other struck it, from its top left: the middle of the drawn pixel nearest
// the other's middle, a pixel or two off it at most; that middle itself if there is none.
inline sf::Vector2f struckAt(const std::vector&lt;std::string&gt;&amp; rows, const Box&amp; other)
{
	const sf::Vector2f middle = other.position + other.size / 2.0f;
	const sf::Vector2f end = other.position + other.size;
	const auto farOff = [&amp;middle](sf::Vector2f place) { return std::hypot(place.x - middle.x, place.y - middle.y); };
	std::optional&lt;sf::Vector2f&gt; nearest;
	for (float y = std::max(0.0f, std::floor(other.position.y) - 2); y &lt;= std::ceil(end.y) + 2; ++y)
	{
		for (float x = std::max(0.0f, std::floor(other.position.x) - 2); x &lt;= std::ceil(end.x) + 2; ++x)
		{
			const sf::Vector2&lt;std::size_t&gt; at(sf::Vector2f{ x, y });
			if (at.y >= rows.size() || at.x >= rows[at.y].size() || rows[at.y][at.x] == '.') { continue; }
			const sf::Vector2f pixel{ x + 0.5f, y + 0.5f };
			if (!nearest || farOff(pixel) &lt; farOff(*nearest)) { nearest = pixel; }
		}
	}
	return nearest.value_or(middle);
}

// Takes a round piece out of its picture where the other struck it.<xsl:if test="$rough-holes"> Of the rim up to
// that share is left standing, here and there.</xsl:if>
inline void cutHole(Chipped&amp; thing, const Thing&amp; other, float radius<xsl:if test="$rough-holes">, float rough, <xsl:call-template name="random-type" />&amp; random</xsl:if>)
{
	std::vector&lt;std::string&gt; rows = pixelRows(*thing.picture);
	const sf::Vector2f middle = struckAt(rows, { other.position - thing.position, other.size });
<xsl:if test="$rough-holes">	std::uniform_real_distribution&lt;float&gt; share(0, rough);
</xsl:if>	sf::Vector2f pixel{ 0, 0.5f };
	for (std::string&amp; row : rows)
	{
		pixel.x = 0.5f;
		for (char&amp; letter : row)
		{
			const float away = std::hypot(pixel.x - middle.x, pixel.y - middle.y);
			if (away &lt;= radius<xsl:if test="$rough-holes"> &amp;&amp; away &lt;= radius * (1 - share(random))</xsl:if>) { letter = '.'; }
			++pixel.x;
		}
		++pixel.y;
	}
	const int holes = thing.own.holes + 1;
	thing.own = { rows, 1, thing.picture->colors };
	thing.own.holes = holes;
	thing.picture = &amp;thing.own;
}
</xsl:template>
</xsl:stylesheet>
