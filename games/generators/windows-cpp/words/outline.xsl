<?xml version="1.0" encoding="UTF-8"?>
<!-- outline.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- An <outline>: a wall that draws itself (../../words/outlines.xsl has it whole). How
     it looks is a constant, and a thing that is some of it points at that. The window
     looks, each frame, where the others of it are, and draws a tile by those beside it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="outlines" select="//objects//sprite/outline" />
  <xsl:variable name="outline-pictures" select="$outlines//bitmap" />
  <xsl:variable name="outline-patterns" select="$outlines/bitmap" />
  <xsl:variable name="outline-shapes" select="$outlines/*/bitmap" />

  <xsl:template match="outline/margin | outline/radius | outline/band | band/thickness | outline/gap | outline/bitmap | outline/width | outline/height
      | outline/alone | outline/end | outline/straight | outline/bend | outline/tee | outline/cross | outline/corner | outline/side | outline/middle
      | outline/*/bitmap" mode="knows" priority="1" />
  <xsl:template match="band/color" mode="knows">
    <xsl:if test="not(contains($colors, concat(' ', normalize-space(.), '=')))">the color <xsl:value-of select="." /></xsl:if>
  </xsl:template>
  <xsl:template match="sprite/outline" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::*[self::object or self::group]/collisions/type">of what is touched where it is drawn</xsl:when>
      <xsl:when test="../../sprite[2]">among other looks</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- hedgesOutline -->
  <xsl:template match="outline" mode="called">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(ancestor::*[self::object or self::group][1]/@name, ' outline')" /></xsl:call-template>
  </xsl:template>
  <!-- wallsBendPicture; wallsPattern, and wallsPattern2 -->
  <xsl:template match="outline//bitmap" mode="called" priority="1">
    <xsl:variable name="group" select="ancestor::*[self::object or self::group][1]/@name" />
    <xsl:choose>
      <xsl:when test="@from and not(@style or row or scale or color or flip)"><xsl:apply-templates select="key('picture', @from)" mode="called" /></xsl:when>
      <xsl:when test="parent::outline">
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($group, ' pattern')" /></xsl:call-template>
        <xsl:if test="preceding-sibling::bitmap"><xsl:value-of select="count(preceding-sibling::bitmap) + 1" /></xsl:if>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($group, ' ', name(..), ' picture')" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="outline-constants">
    <xsl:if test="$outlines">
      <xsl:text>
	// The walls that draw themselves: how far in from the edge of its tiles each is,
	// how round, and its bands from there inward</xsl:text><xsl:if test="$outline-shapes">; some shapes have a picture</xsl:if><xsl:text>.
</xsl:text>
      <xsl:for-each select="$outlines">
        <xsl:text>&#9;inline const Outline </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ </xsl:text>
        <xsl:apply-templates select="margin" mode="value" /><xsl:if test="not(margin)">0</xsl:if><xsl:text>, </xsl:text>
        <xsl:apply-templates select="radius" mode="value" /><xsl:if test="not(radius)">0</xsl:if>
        <xsl:text>, {</xsl:text>
        <xsl:for-each select="band | gap | bitmap">
          <xsl:text>&#10;&#9;&#9;{ </xsl:text>
          <xsl:choose>
            <xsl:when test="self::gap"><xsl:apply-templates select="." mode="value" />, sf::Color::Transparent</xsl:when>
            <xsl:when test="self::bitmap"><xsl:value-of select="height" /><xsl:text>, sf::Color::White, &amp;</xsl:text><xsl:apply-templates select="." mode="called" /></xsl:when>
            <xsl:otherwise>
              <xsl:apply-templates select="thickness" mode="value" /><xsl:if test="not(thickness)">0</xsl:if><xsl:text>, </xsl:text>
              <xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">sf::Color::White</xsl:if>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:text> },</xsl:text>
        </xsl:for-each>
        <xsl:if test="band | gap | bitmap"><xsl:text>&#10;&#9;</xsl:text></xsl:if><xsl:text>}</xsl:text>
        <xsl:if test="*/bitmap">
          <xsl:text>, {</xsl:text>
          <xsl:for-each select="*/bitmap"><xsl:text>&#10;&#9;&#9;{ </xsl:text><xsl:apply-templates select=".." mode="shape" /><xsl:text>, &amp;</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> },</xsl:text></xsl:for-each>
          <xsl:text>&#10;&#9;}</xsl:text>
        </xsl:if>
        <xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>
  <xsl:template match="outline/*" mode="shape">
    <xsl:text>WallShape::</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="name()" /></xsl:call-template>
  </xsl:template>

  <xsl:template match="sprite[outline]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:value-of select="concat($indent, $thing, '.size = { ')" /><xsl:apply-templates select="outline/width" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="outline/height" mode="value" />
    <xsl:value-of select="concat(' };&#10;', $indent, $thing, '.outline = &amp;')" /><xsl:apply-templates select="outline" mode="called" /><xsl:text>;&#10;</xsl:text>
  </xsl:template>

  <!-- in verbs.h, after pictures -->
  <xsl:template name="outline-type">
    <xsl:if test="$outlines">
      <xsl:if test="$outline-shapes"><xsl:text>
// What a tile of a wall is by the ways it goes on: the first six are one tile thick,
// the last three parts of a block. Its picture goes on to the right, then down, then
// left, and is turned to fit.
enum class WallShape { Alone, End, Straight, Bend, Tee, Cross, Corner, Side, Middle };
</xsl:text></xsl:if>
      <xsl:text>
// A line all along the edge of a wall, so thick</xsl:text><xsl:if test="$outline-patterns">, or a picture repeated along it</xsl:if><xsl:text>. The last,
// with no thickness, is everything still inside.
struct Band
{
	float thickness;
	sf::Color color;
</xsl:text><xsl:if test="$outline-patterns">&#9;const Picture* pattern = nullptr;&#10;</xsl:if><xsl:text>};

// How a wall that draws itself looks.
struct Outline
{
	float margin;
	float radius;
	std::vector&lt;Band&gt; bands;
</xsl:text><xsl:if test="$outline-shapes">&#9;std::map&lt;WallShape, const Picture*&gt; shapes{};&#10;</xsl:if><xsl:text>};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="outline-field"><xsl:if test="$outlines">&#9;const Outline* outline = nullptr; // some of a wall that draws itself&#10;</xsl:if></xsl:template>

  <!-- in main.cpp -->
  <xsl:template name="outline-prototypes">
    <xsl:if test="$outlines">
      <xsl:text>
// Where the walls are that draw themselves: whose each is, and its place.
using Walls = std::set&lt;std::tuple&lt;const Outline*, long, long&gt;&gt;;
Walls wallsAmong(const std::vector&lt;Thing*&gt;&amp; things);
void drawWall(</xsl:text><xsl:value-of select="$canvas-given" /><xsl:text>, const Thing&amp; thing, const Walls&amp; walls);
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="outline-window">
    <xsl:if test="$outlines">
      <xsl:text>
Walls wallsAmong(const std::vector&lt;Thing*&gt;&amp; things)
{
	Walls walls;
	for (const Thing* thing : things)
	{
		if (thing->outline &amp;&amp; thing->visible) { walls.emplace(thing->outline, std::lround(thing->position.x), std::lround(thing->position.y)); }
	}
	return walls;
}

// Whether a wall goes on to each of the eight places round a tile of it.
struct GoesOn
{
	bool up, right, down, left;
	bool upRight, downRight, downLeft, upLeft;

	auto operator&lt;=&gt;(const GoesOn&amp;) const = default;
};

GoesOn goesOnFrom(const Thing&amp; thing, const Walls&amp; walls)
{
	const auto has = [&amp;](float across, float down)
	{
		const sf::Vector2f there = thing.position + thing.size.componentWiseMul({ across, down });
		return walls.contains({ thing.outline, std::lround(there.x), std::lround(there.y) });
	};
	return { has(0, -1), has(1, 0), has(0, 1), has(-1, 0), has(1, -1), has(1, 1), has(-1, 1), has(-1, -1) };
}

// A place in a tile: how far in from the wall's edge it is</xsl:text><xsl:if test="$outline-patterns">, and where along it</xsl:if><xsl:text>.
struct Inward
{
	float depth;
</xsl:text><xsl:if test="$outline-patterns">&#9;float along;&#10;</xsl:if><xsl:text>};

Inward nearer(const Inward&amp; one, const Inward&amp; other)
{
	return other.depth &lt; one.depth ? other : one;
}

// How far in by one corner of the tile, `x` and `y` counted from it. Where the wall
// ends both ways it is round about a middle inside; where it goes on both ways and
// not between them, about one outside, so that a bend keeps its bands together.
void lookRoundCorner(Inward&amp; found, const Outline&amp; outline, bool across, bool down, bool between, float x, float y, float outer</xsl:text><xsl:if test="$outline-patterns">, sf::Vector2f place, sf::Vector2f way</xsl:if><xsl:text>)
{
	if (across != down || (across &amp;&amp; between)) { return; }
	const bool inside = across;
	const float round = inside ? std::min(outline.radius, outline.margin) : outer;
	const float middle = inside ? outline.margin - round : outline.margin + round;
	const float u = x - middle;
	const float v = y - middle;
	const bool turning = inside ? u &gt; 0 &amp;&amp; v &gt; 0 : u &lt; 0 &amp;&amp; v &lt; 0;
	if (!inside &amp;&amp; !turning) { return; }
</xsl:text>
      <xsl:choose>
        <xsl:when test="$outline-patterns"><xsl:text>	if (!turning)
	{
		found = nearer(found, { std::max(u, v) - round, v &gt; u ? place.x : place.y });
		return;
	}
	const float depth = inside ? std::hypot(u, v) - round : round - std::hypot(u, v);
	const float turned = round * std::atan2(std::min(std::abs(u), std::abs(v)), std::max(std::abs(u), std::abs(v)));
	const float from = middle + (inside ? turned : -turned) - (std::abs(v) &gt; std::abs(u) ? x : y);
	found = nearer(found, { depth, std::abs(v) &gt; std::abs(u) ? place.x + from * way.x : place.y + from * way.y });
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>	const float away = std::hypot(u, v);
	found = nearer(found, { !inside ? round - away : turning ? away - round : std::max(u, v) - round });
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>}

Inward inwardAt(const Outline&amp; outline, const GoesOn&amp; goesOn, sf::Vector2f tile, sf::Vector2f place)
{
	const float margin = outline.margin;
	Inward found{ std::numeric_limits&lt;float&gt;::infinity()</xsl:text><xsl:value-of select="$along0" /><xsl:text> };
	if (!goesOn.up) { found = nearer(found, { place.y - margin</xsl:text><xsl:value-of select="$along-x" /><xsl:text> }); }
	if (!goesOn.down) { found = nearer(found, { tile.y - margin - place.y</xsl:text><xsl:value-of select="$along-x" /><xsl:text> }); }
	if (!goesOn.left) { found = nearer(found, { place.x - margin</xsl:text><xsl:value-of select="$along-y" /><xsl:text> }); }
	if (!goesOn.right) { found = nearer(found, { tile.x - margin - place.x</xsl:text><xsl:value-of select="$along-y" /><xsl:text> }); }

	// as round as there is room for, and rounder than the bands are deep
	float deep = 1;
	for (const Band&amp; band : outline.bands) { deep += band.thickness; }
	const float wide = !goesOn.left &amp;&amp; !goesOn.right ? tile.x / 2 : tile.x;
	const float high = !goesOn.up &amp;&amp; !goesOn.down ? tile.y / 2 : tile.y;
	const float outer = outline.radius == 0 ? 0 : std::min(std::max(outline.radius, deep), std::min(wide, high) - margin);

	const sf::Vector2f back = tile - place; // from the other corner
	lookRoundCorner(found, outline, goesOn.left, goesOn.up, goesOn.upLeft, place.x, place.y, outer</xsl:text><xsl:if test="$outline-patterns">, place, { 1, 1 }</xsl:if><xsl:text>);
	lookRoundCorner(found, outline, goesOn.right, goesOn.up, goesOn.upRight, back.x, place.y, outer</xsl:text><xsl:if test="$outline-patterns">, place, { -1, 1 }</xsl:if><xsl:text>);
	lookRoundCorner(found, outline, goesOn.right, goesOn.down, goesOn.downRight, back.x, back.y, outer</xsl:text><xsl:if test="$outline-patterns">, place, { -1, -1 }</xsl:if><xsl:text>);
	lookRoundCorner(found, outline, goesOn.left, goesOn.down, goesOn.downLeft, place.x, back.y, outer</xsl:text><xsl:if test="$outline-patterns">, place, { 1, -1 }</xsl:if><xsl:text>);
	return found;
}

sf::Color colorAt(const Outline&amp; outline, const Inward&amp; place)
{
	if (place.depth &lt; 0) { return sf::Color::Transparent; }
	float reached = 0;
	for (const Band&amp; band : outline.bands)
	{
</xsl:text><xsl:if test="$outline-patterns">&#9;&#9;const float into = place.depth - reached;&#10;</xsl:if><xsl:text>		reached += band.thickness;
		if (band.thickness &gt; 0 &amp;&amp; place.depth &gt;= reached) { continue; }
</xsl:text>
      <xsl:if test="$outline-patterns"><xsl:text>		if (!band.pattern) { return band.color; }

		const std::string&amp; row = band.pattern->rows[static_cast&lt;std::size_t&gt;(into / band.pattern->scale)];
		const float turns = place.along / (band.pattern->scale * static_cast&lt;float&gt;(row.size()));
		const char letter = row[std::min(static_cast&lt;std::size_t&gt;((turns - std::floor(turns)) * static_cast&lt;float&gt;(row.size())), row.size() - 1)];
		return letter == '.' ? sf::Color::Transparent : band.pattern->colors.at(letter);
</xsl:text></xsl:if>
      <xsl:if test="not($outline-patterns)">&#9;&#9;return band.color;&#10;</xsl:if>
      <xsl:text>	}
	return sf::Color::Transparent;
}

// A tile of a wall, painted once for each way of going on. A pixel is the average of
// sixteen places in it, so that a curve is smooth.
const sf::Texture&amp; painted(const Outline&amp; outline, const GoesOn&amp; goesOn, sf::Vector2f tile)
{
	static std::map&lt;std::pair&lt;const Outline*, GoesOn&gt;, sf::Texture&gt; all;
	const std::pair look{ &amp;outline, goesOn };
	if (const auto done = all.find(look); done != all.end()) { return done->second; }

	sf::Image image(sf::Vector2u(tile), sf::Color::Transparent);
	const sf::Vector2u size = image.getSize();
	for (unsigned y = 0; y &lt; size.y; ++y)
	{
		for (unsigned x = 0; x &lt; size.x; ++x)
		{
			int red = 0, green = 0, blue = 0, solid = 0;
			for (int part = 0; part &lt; 16; ++part)
			{
				const sf::Vector2f in(static_cast&lt;float&gt;(part % 4) + 0.5f, static_cast&lt;float&gt;(part / 4) + 0.5f);
				const sf::Color color = colorAt(outline, inwardAt(outline, goesOn, tile, sf::Vector2f(sf::Vector2u(x, y)) + in / 4.0f));
				if (color.a == 0) { continue; }
				red += color.r;
				green += color.g;
				blue += color.b;
				++solid;
			}
			if (solid == 0) { continue; }
			const auto mean = [](int sum, int count) { return static_cast&lt;std::uint8_t&gt;(sum / count); };
			image.setPixel({ x, y }, { mean(red, solid), mean(green, solid), mean(blue, solid), mean(solid * 255, 16) });
		}
	}
	return all.try_emplace(look, image).first->second;
}
</xsl:text>
      <xsl:if test="$outline-shapes"><xsl:text>
// The picture for a tile that goes on so, and how many quarters it is turned: a block's
// is the thin one's when it has none of its own.
std::pair&lt;const Picture*, int&gt; pictureFor(const Outline&amp; outline, const GoesOn&amp; goesOn)
{
	const std::array&lt;bool, 4&gt; sides{ goesOn.right, goesOn.down, goesOn.left, goesOn.up };
	const std::array&lt;bool, 4&gt; between{ goesOn.downRight, goesOn.downLeft, goesOn.upLeft, goesOn.upRight };
	const auto count = std::count(sides.begin(), sides.end(), true);

	// turned back until it goes on to the right, and not up unless it must
	int quarters = 0;
	const auto is = [&amp;](int way) { return sides[static_cast&lt;std::size_t&gt;(way + quarters) % 4]; };
	while (count &gt; 0 &amp;&amp; count &lt; 4 &amp;&amp; !(is(0) &amp;&amp; !is(3))) { ++quarters; }
	const bool opposite = count == 2 &amp;&amp; is(2);
	if (opposite) { quarters = goesOn.right ? 0 : 1; }

	bool thick = count &gt; 1 &amp;&amp; !opposite;
	for (std::size_t way = 0; way &lt; 4; ++way) { thick = thick &amp;&amp; (between[way] || !sides[way] || !sides[(way + 1) % 4]); }

	using enum WallShape;
	const std::array thin{ Alone, End, opposite ? Straight : Bend, Tee, Cross };
	const std::array block{ Alone, End, Corner, Side, Middle };
	const std::size_t which = static_cast&lt;std::size_t&gt;(count);
	for (const WallShape shape : { thick ? block[which] : thin[which], thin[which] })
	{
		if (const auto own = outline.shapes.find(shape); own != outline.shapes.end()) { return { own->second, quarters }; }
	}
	return { nullptr, 0 };
}
</xsl:text></xsl:if>
      <xsl:text>
void drawWall(</xsl:text><xsl:value-of select="$canvas-given" /><xsl:text>, const Thing&amp; thing, const Walls&amp; walls)
{
	const GoesOn goesOn = goesOnFrom(thing, walls);
</xsl:text>
      <xsl:if test="$outline-shapes"><xsl:text>	if (const auto [picture, quarters] = pictureFor(*thing.outline, goesOn); picture)
	{
		sf::Sprite shape(painted(*picture));
		shape.setOrigin(shape.getLocalBounds().size / 2.0f);
		shape.setPosition(thing.position + thing.size / 2.0f);
		shape.setRotation(sf::degrees(90.0f * static_cast&lt;float&gt;(quarters)));
		shape.setScale({ picture->scale, picture->scale });
		</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(shape);
		return;
	}
</xsl:text></xsl:if>
      <xsl:text>	sf::Sprite sprite(painted(*thing.outline, goesOn, thing.size));
	sprite.setPosition(thing.position);
	</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(sprite);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:variable name="along0" select="substring(', 0', 1, 9 * boolean($outline-patterns))" />
  <xsl:variable name="along-x" select="substring(', place.x', 1, 9 * boolean($outline-patterns))" />
  <xsl:variable name="along-y" select="substring(', place.y', 1, 9 * boolean($outline-patterns))" />
</xsl:stylesheet>
