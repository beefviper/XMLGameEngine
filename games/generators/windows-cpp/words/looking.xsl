<?xml version="1.0" encoding="UTF-8"?>
<!-- looking.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <sight method="..."> and <light method="...">: how one looks past what is in the
     way, when it is not by a line tried against each thing. By tiles the window is
     cut into them, and one is seen where the tile its middle is on is:
     seesByTiles(owl, mouse, playingThings). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="sights-looking" select="$watchers/sight[@method and @method != 'line']" />
  <xsl:variable name="lights-looking" select="$lights[past][@method and @method != 'line'][$darks or $darknesses]" />
  <xsl:variable name="looking" select="$sights-looking | $lights-looking" />
  <xsl:variable name="tiles-looking" select="$looking[@method != 'steps']" />
  <xsl:variable name="by-walks" select="$looking[@method = 'tiles']" />
  <xsl:variable name="by-shadows" select="$looking[@method = 'shadows']" />
  <xsl:variable name="by-steps" select="$looking[@method = 'steps']" />

  <xsl:template match="sight/@method | light/@method | sight/tile | light/tile" mode="knows" />
  <xsl:template match="sight[@method = 'tiles' or @method = 'shadows'][not(tile)] | light[@method = 'tiles' or @method = 'shadows'][not(tile)]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="../maze">by the tiles of its map, which it does not say</xsl:when>
      <xsl:when test="self::sight and not(../heading)">of what has no heading</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="looking-types">
    <xsl:if test="$looking">
// How one looks past what is in the way.
enum class Looks { Line, Tiles, Shadows, Steps };
</xsl:if>
  </xsl:template>
  <xsl:template name="looking-fields">
    <xsl:if test="$sights-looking">&#9;Looks looks = Looks::Line;&#10;&#9;float lookTile = 0; // by tiles that large; 0, as large as it is&#10;</xsl:if>
    <xsl:if test="$lights-looking">&#9;Looks shines = Looks::Line; // and its light&#10;&#9;float shineTile = 0;&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="looking-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | parent::group[current()/self::member])/*[count(. | $looking) = count($looking)]">
      <xsl:value-of select="concat($indent, $thing, '.', substring('looksshines', 1 + 5 * boolean(self::light), 5 + boolean(self::light)), ' = Looks::')" />
      <xsl:call-template name="capital"><xsl:with-param name="name" select="@method" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- in verbs.h, before all that asks -->
  <xsl:template name="looking-verbs">
    <xsl:if test="$tiles-looking">
// The window cut into tiles, as one thing sees it: its own tile, and which are
// shut, their middle inside what is in the way.
struct Outlook
{
	float tile = 0;
	int columns = 0;
	int rows = 0;
	sf::Vector2i here;
	std::vector&lt;bool&gt; shut;
<xsl:if test="$by-shadows">	std::vector&lt;bool&gt; seen; // by its shadows
</xsl:if>
	bool has(sf::Vector2i place) const { return place.x &gt;= 0 &amp;&amp; place.y &gt;= 0 &amp;&amp; place.x &lt; columns &amp;&amp; place.y &lt; rows; }
	std::size_t at(sf::Vector2i place) const { return static_cast&lt;std::size_t&gt;(place.y * columns + place.x); }
	sf::Vector2i tileOf(sf::Vector2f point) const
	{
		return { static_cast&lt;int&gt;(std::floor(point.x / tile)), static_cast&lt;int&gt;(std::floor(point.y / tile)) };
	}
	sf::Vector2f middleOf(sf::Vector2i place) const
	{
		return sf::Vector2f{ static_cast&lt;float&gt;(place.x) + 0.5f, static_cast&lt;float&gt;(place.y) + 0.5f } * tile;
	}
};
</xsl:if>
    <xsl:if test="$by-walks">
// Bresenham's line from tile to tile: the error says when the shorter way takes a
// step too.
inline bool walkOver(const Outlook&amp; outlook, sf::Vector2i from, sf::Vector2i to)
{
	const int wide = std::abs(to.x - from.x);
	const int high = -std::abs(to.y - from.y);
	int error = wide + high;
	for (sf::Vector2i place = from;;)
	{
		const int twice = 2 * error;
		if (twice &gt;= high)
		{
			error += high;
			place.x += from.x &lt; to.x ? 1 : -1;
		}
		if (twice &lt;= wide)
		{
			error += wide;
			place.y += from.y &lt; to.y ? 1 : -1;
		}
		if (place == to) { return true; }
		if (outlook.shut[outlook.at(place)]) { return false; }
	}
}
</xsl:if>
    <xsl:if test="$by-shadows">
// So many tiles aside to so many away.
struct Slope
{
	int aside = 0;
	int away = 1;
};

// All the tiles seen from its own, no more than so many away: row by row outward in
// each quarter, between two slopes. A wall ends the part before it and begins
// another after it.
inline void castShadows(Outlook&amp; outlook, int within)
{
	struct Part
	{
		int away = 1;
		Slope first{ -1, 1 };
		Slope last{ 1, 1 };
	};
	const auto across = [](int away, Slope slope) { return static_cast&lt;float&gt;(away * slope.aside) / static_cast&lt;float&gt;(slope.away); };
	outlook.seen.assign(outlook.shut.size(), false);
	outlook.seen[outlook.at(outlook.here)] = true;
	for (const sf::Vector2i out : { sf::Vector2i{ 0, -1 }, sf::Vector2i{ 0, 1 }, sf::Vector2i{ 1, 0 }, sf::Vector2i{ -1, 0 } })
	{
		const sf::Vector2i beside = out.x == 0 ? sf::Vector2i{ 1, 0 } : sf::Vector2i{ 0, 1 };
		std::vector&lt;Part&gt; parts{ Part{} };
		while (!parts.empty())
		{
			Part part = parts.back();
			parts.pop_back();
			if (part.away &gt; within) { continue; }
			std::optional&lt;bool&gt; wasShut;
			const int last = static_cast&lt;int&gt;(std::ceil(across(part.away, part.last) - 0.5f));
			for (int aside = static_cast&lt;int&gt;(std::floor(across(part.away, part.first) + 0.5f)); aside &lt;= last; ++aside)
			{
				const sf::Vector2i place = outlook.here + out * part.away + beside * aside;
				if (!outlook.has(place)) { continue; }
				const bool isShut = outlook.shut[outlook.at(place)];
				const bool isBetween = aside * part.first.away &gt;= part.away * part.first.aside &amp;&amp; aside * part.last.away &lt;= part.away * part.last.aside;
				if (isShut || isBetween) { outlook.seen[outlook.at(place)] = true; }
				const Slope side{ 2 * aside - 1, 2 * part.away };
				if (wasShut == true &amp;&amp; !isShut) { part.first = side; }
				if (wasShut == false &amp;&amp; isShut) { parts.push_back({ part.away + 1, part.first, side }); }
				wasShut = isShut;
			}
			if (wasShut == false) { parts.push_back({ part.away + 1, part.first, part.last }); }
		}
	}
}
</xsl:if>
    <xsl:if test="$tiles-looking">
// What one sees of the ground past all those that `blocks` says are in its way.
inline Outlook outlookOf(const Thing&amp; one, const std::vector&lt;Thing*&gt;&amp; things, bool Thing::* blocks, Looks looks, float side, float reach)
{
	Outlook outlook;
	outlook.tile = side &gt; 0 ? side : std::ceil(std::max(one.size.x, one.size.y));
	outlook.columns = static_cast&lt;int&gt;(std::ceil(windowWidth / outlook.tile));
	outlook.rows = static_cast&lt;int&gt;(std::ceil(windowHeight / outlook.tile));
	outlook.here = outlook.tileOf(one.position + one.size / 2.0f);
	outlook.shut.assign(static_cast&lt;std::size_t&gt;(outlook.columns * outlook.rows), false);
	const auto firstAfter = [&amp;outlook](float edge) { return std::max(0, static_cast&lt;int&gt;(std::floor(edge / outlook.tile + 0.5f))); };
	for (const Thing* thing : things)
	{
		if (thing == &amp;one || !thing-&gt;visible || !(thing-&gt;*blocks)<xsl:if test="$rooms"> || !thing-&gt;here</xsl:if>) { continue; }
		const sf::Vector2f end = thing-&gt;position + thing-&gt;size;
		for (int row = firstAfter(thing-&gt;position.y); row &lt; outlook.rows &amp;&amp; outlook.middleOf({ 0, row }).y &lt; end.y; ++row)
		{
			for (int column = firstAfter(thing-&gt;position.x); column &lt; outlook.columns &amp;&amp; outlook.middleOf({ column, 0 }).x &lt; end.x; ++column)
			{
				outlook.shut[outlook.at({ column, row })] = true;
			}
		}
	}
<xsl:choose>
<xsl:when test="$by-shadows">	if (looks == Looks::Shadows &amp;&amp; outlook.has(outlook.here)) { castShadows(outlook, static_cast&lt;int&gt;(std::ceil(std::min(reach, windowWidth + windowHeight) / outlook.tile)) + 1); }
</xsl:when>
<xsl:otherwise>	static_cast&lt;void&gt;(looks);
	static_cast&lt;void&gt;(reach);
</xsl:otherwise></xsl:choose>	return outlook;
}

// Whether nothing is between its own tile and another.
inline bool isTileClear(const Outlook&amp; outlook, sf::Vector2i there)
{
	if (!outlook.has(outlook.here) || !outlook.has(there)) { return false; }
	if (outlook.here == there) { return true; }
<xsl:if test="$by-shadows">	<xsl:if test="$by-walks">if (!outlook.seen.empty()) { </xsl:if>return outlook.seen[outlook.at(there)];<xsl:if test="$by-walks"> }</xsl:if>&#10;</xsl:if>
<xsl:if test="$by-walks">	// from the same end whichever of the two looks
	return outlook.at(outlook.here) &lt; outlook.at(there) ? walkOver(outlook, outlook.here, there) : walkOver(outlook, there, outlook.here);
</xsl:if>}
</xsl:if>
    <xsl:if test="$by-steps">
// Whether that way from a place is clear, as far as `but`: in jumps, each as long as
// the nearest of those in the way is far. Within half a pixel of one it is stopped.
inline bool isClearByJumps(const Thing&amp; one, sf::Vector2f way, const Thing&amp; but, const std::vector&lt;Thing*&gt;&amp; things, bool Thing::* blocks)
{
	const sf::Vector2f from = one.position + one.size / 2.0f;
	const float length = std::hypot(way.x, way.y);
	for (float gone = 0; gone &lt; length;)
	{
		const sf::Vector2f at = from + way * (gone / length);
		float jump = length;
		for (const Thing* thing : things)
		{
			if (thing == &amp;one || thing == &amp;but || !thing-&gt;visible || !(thing-&gt;*blocks)<xsl:if test="$rooms"> || !thing-&gt;here</xsl:if>) { continue; }
			const sf::Vector2f end = thing-&gt;position + thing-&gt;size;
			jump = std::min(jump, std::hypot(std::max({ thing-&gt;position.x - at.x, 0.0f, at.x - end.x }), std::max({ thing-&gt;position.y - at.y, 0.0f, at.y - end.y })));
		}
		if (jump &lt; 0.5f) { return false; }
		gone += jump;
	}
	return true;
}
</xsl:if>
  </xsl:template>

  <!-- in main.cpp: what is seen by tiles, drawn -->
  <xsl:template name="tiles-drawn">
    <xsl:if test="$sights-looking[@method != 'steps'][color]">	if (thing.looks == Looks::Tiles || thing.looks == Looks::Shadows)
	{
		const Outlook outlook = outlookOf(thing, things, &amp;Thing::hides, thing.looks, thing.lookTile, thing.reach);
		sf::VertexArray tiles(sf::PrimitiveType::Triangles);
		for (int row = 0; row &lt; outlook.rows; ++row)
		{
			for (int column = 0; column &lt; outlook.columns; ++column)
			{
				if (outlook.shut[outlook.at({ column, row })] || !seesTile(thing, outlook, { column, row })) { continue; }
				const auto corner = [&amp;](int right, int below)
				{
					const sf::Vector2f place{ static_cast&lt;float&gt;(column + right), static_cast&lt;float&gt;(row + below) };
					return sf::Vertex{ { std::round(place.x * outlook.tile), std::round(place.y * outlook.tile) }, color };
				};
				for (const sf::Vertex&amp; each : { corner(0, 0), corner(1, 0), corner(1, 1), corner(0, 0), corner(1, 1), corner(0, 1) }) { tiles.append(each); }
			}
		}
		<xsl:value-of select="$canvas" />.draw(tiles);
		return;
	}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
