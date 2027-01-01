<?xml version="1.0" encoding="UTF-8"?>
<!-- views.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <view>s of a <map>, and a <switch> from one to another: only how it is drawn.
     Everything is where it is on the flat map. views.h and views.cpp know where a
     view puts a place, and make the picture of what lies on the ground or is tall;
     main.cpp draws with them. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="under[@view][sprite[not(bitmap[not(@from-file)])]]" mode="knows" priority="2">of something other than a bitmap</xsl:template>

  <xsl:template name="view-fields">
    <xsl:if test="$viewed"><xsl:text>	bool lies = false; // flat on the ground of the map, as its view shows that
	bool stands = false; // upright there
	float tall = 0; // or stood up so many pixels, its picture the top
</xsl:text><xsl:if test="$under-view"><xsl:text>	std::map&lt;std::size_t, const Picture*&gt; seenFrom; // drawn as that under some views
</xsl:text></xsl:if></xsl:if>
  </xsl:template>
  <xsl:template name="view-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="under"><xsl:apply-templates select="." mode="under-view" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$under = 'tall'"><xsl:value-of select="concat($indent, $thing, '.tall = ')" /><xsl:apply-templates select="ancestor-or-self::*[tall][1]/tall" mode="value" /><xsl:text>;&#10;</xsl:text></xsl:when>
      <xsl:when test="$under != ''"><xsl:value-of select="concat($indent, $thing, '.', $under, ' = true;&#10;')" /></xsl:when>
    </xsl:choose>
    <xsl:if test="$viewed and under[@view]">
      <xsl:value-of select="concat($indent, $thing, '.seenFrom = { ')" />
      <xsl:for-each select="under[@view]">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat('{ ', count($viewed/view[@name = current()/@view]/preceding-sibling::view), ', &amp;')" /><xsl:apply-templates select="sprite/bitmap" mode="called" /><xsl:text> }</xsl:text>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in the class: which view the map is seen in -->
  <xsl:template name="view-member">
    <xsl:if test="$viewed">
      <xsl:text>&#10;&#9;&#9;// How the map is shown: where on the screen a tile across goes, a tile down and a&#10;&#9;&#9;// pixel of height.&#10;&#9;&#9;Seen seen{ </xsl:text>
      <xsl:for-each select="$viewed"><xsl:call-template name="its-map"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:for-each>
      <xsl:text>, {&#10;</xsl:text>
      <xsl:for-each select="$viewed/view">
        <xsl:text>&#9;&#9;&#9;{ { </xsl:text><xsl:apply-templates select="." mode="view-step-cpp"><xsl:with-param name="way" select="'across'" /></xsl:apply-templates>
        <xsl:text> }, { </xsl:text><xsl:apply-templates select="." mode="view-step-cpp"><xsl:with-param name="way" select="'down'" /></xsl:apply-templates>
        <xsl:text> }, { </xsl:text><xsl:apply-templates select="." mode="view-step-cpp"><xsl:with-param name="way" select="'up'" /></xsl:apply-templates>
        <xsl:text> }</xsl:text>
        <xsl:for-each select="position"><xsl:text>, sf::Vector2f{ </xsl:text><xsl:apply-templates select="x" mode="value" />, <xsl:apply-templates select="y" mode="value" /><xsl:text> }</xsl:text></xsl:for-each>
        <xsl:value-of select="concat(' }, // ', @name, '&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;&#9;} };&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- a fraction is a float -->
  <xsl:template match="view" mode="view-step-cpp">
    <xsl:param name="way" />
    <xsl:variable name="step"><xsl:apply-templates select="." mode="view-step"><xsl:with-param name="way" select="$way" /></xsl:apply-templates></xsl:variable>
    <xsl:choose>
      <xsl:when test="not(*[name() = $way]) and contains($step, '.')">0.5f, -0.5f</xsl:when>
      <xsl:otherwise><xsl:value-of select="$step" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="switch" mode="statement">
    <xsl:text>seen.switchTo(</xsl:text>
    <xsl:choose>
      <xsl:when test="next">seen.at() + 1</xsl:when>
      <xsl:when test="previous">seen.at() - 1</xsl:when>
      <xsl:otherwise><xsl:value-of select="count($viewed/view[@name = current()/@view]/preceding-sibling::view)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:for-each select="seconds">, <xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template name="views-header">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'views.h'" /></xsl:call-template>
<xsl:text>//
// The ways to show a map. Everything is where it is on the flat map: a view only says
// where that is on the screen.

#pragma once

#include "verbs.h"

#include &lt;SFML/Graphics/Image.hpp&gt;

#include &lt;...&gt;

// Where on the screen a tile across goes, a tile down, and a pixel of height; and the
// top left of all of it, when its middle does not stay where it is.
struct View
{
	sf::Vector2f across;
	sf::Vector2f down;
	sf::Vector2f up;
	std::optional&lt;sf::Vector2f&gt; corner{};
};

// The ground as a view shows it, for each pixel of it.
struct Ground
{
	sf::Vector2f across;
	sf::Vector2f down;
	sf::Vector2f up;
	sf::Vector2f middle; // on the map
	sf::Vector2f shown; // on the screen

	bool operator==(const Ground&amp;) const = default;

	sf::Vector2f onScreen(sf::Vector2f place, float height = 0) const;
</xsl:text><xsl:if test="$mouse"><xsl:text>	sf::Vector2f onGround(sf::Vector2f screen) const;
</xsl:text></xsl:if><xsl:text>	float nearness(const Thing&amp; thing) const; // of two, the nearer covers the further
};

// Which of its views a map is seen in.
class Seen
{
public:
	Seen(const Map&amp; map, std::vector&lt;View&gt; itsViews) : views(std::move(itsViews)), corner(map.corner), tile(map.tile),
		tiles(static_cast&lt;float&gt;(map.rows.front().size()), static_cast&lt;float&gt;(map.rows.size())) {}

	std::size_t at() const { return now; }
	Ground ground() const;
</xsl:text><xsl:if test="$switches"><xsl:text>
	// Another view, round to the first after the last, at once or gliding there.
	void switchTo(std::size_t to, float takes = 0);
	void pass(float elapsed) { passed += elapsed; }
	void startAgain();
</xsl:text></xsl:if><xsl:text>
private:
	Ground groundOf(const View&amp; view) const;

	std::vector&lt;View&gt; views;
	sf::Vector2f corner;
	sf::Vector2f tile;
	sf::Vector2f tiles;
	std::size_t now = 0;
</xsl:text><xsl:if test="$switches"><xsl:text>	std::optional&lt;Ground&gt; from; // it glides from there
	float passed = 0;
	float seconds = 0;
</xsl:text></xsl:if><xsl:text>};
</xsl:text><xsl:if test="$laid-down"><xsl:text>
// A picture on the ground, or stood up so many pixels with the picture as its top and
// its sides darker; and its top left, from the whole pixel it is drawn at.
struct Laid
{
	sf::Image image;
	sf::Vector2f corner;
};

// `size` is the picture's on the flat map, `part` how far into a pixel it starts.
Laid layPicture(const sf::Image&amp; picture, sf::Vector2f size, float tall, sf::Vector2f part, const Ground&amp; ground);
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="views-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'views.cpp'" /></xsl:call-template>
<xsl:text>
#include "views.h"

#include &lt;...&gt;

namespace
{
	float cross(sf::Vector2f one, sf::Vector2f other) { return one.x * other.y - one.y * other.x; }
</xsl:text><xsl:if test="$laid-down"><xsl:text>
	// A picture standing on the ground: what is seen of it from a place on the
	// screen, along the line that goes up through it.
	class Stood
	{
	public:
		Stood(const sf::Image&amp; image, sf::Vector2f size, float tall, const Ground&amp; ground) : picture(image), pixels(image.getSize()),
			perPixel(pixels.componentWiseDiv(size)), top(ground.up == sf::Vector2f{} ? 0 : tall)
		{
			const float area = cross(ground.across, ground.down);
			if (std::abs(area) &lt; 0.001f) { return; }
			isSeen = true;
			right = sf::Vector2f{ ground.down.y, -ground.across.y }.componentWiseMul(perPixel) / area;
			below = sf::Vector2f{ -ground.down.x, ground.across.x }.componentWiseMul(perPixel) / area;
			rising = -(right * ground.up.x + below * ground.up.y);
		}

		sf::Color at(sf::Vector2f screen) const
		{
			const sf::Vector2f start = right * screen.x + below * screen.y;
			Heights heights{ 0, top };
			within(heights, start.x, rising.x, pixels.x, perPixel.x / 16); // a little over, so that tiles leave no gap
			within(heights, start.y, rising.y, pixels.y, perPixel.y / 16);
			if (!isSeen || heights.highest &lt; heights.lowest) { return sf::Color::Transparent; }

			const float step = 0.5f / std::max({ std::abs(rising.x), std::abs(rising.y), 0.5f });
			for (float height = heights.highest;; height = std::max(height - step, heights.lowest))
			{
				const sf::Vector2f place = start + rising * height;
				const sf::Vector2i pixel(static_cast&lt;int&gt;(std::clamp(place.x, 0.0f, pixels.x - 1)), static_cast&lt;int&gt;(std::clamp(place.y, 0.0f, pixels.y - 1)));
				if (isThere(pixel)) { return shaded(pixel, height &gt;= top ? 256 : isFront(pixel, place) ? 144 : 104); }
				if (height &lt;= heights.lowest) { return sf::Color::Transparent; }
			}
		}

	private:
		struct Heights
		{
			float lowest;
			float highest;
		};

		static void within(Heights&amp; heights, float place, float speed, float length, float over)
		{
			if (std::abs(speed) &lt; 0.0001f)
			{
				if (place &lt; -over || place &gt;= length + over) { heights.highest = -1; }
				return;
			}
			const auto [first, last] = std::minmax({ (-over - place) / speed, (length + over - place) / speed });
			heights = { std::max(heights.lowest, first), std::min(heights.highest, last) };
		}

		bool isThere(sf::Vector2i pixel) const
		{
			const sf::Vector2i size(picture.getSize());
			return pixel.x &gt;= 0 &amp;&amp; pixel.y &gt;= 0 &amp;&amp; pixel.x &lt; size.x &amp;&amp; pixel.y &lt; size.y &amp;&amp; picture.getPixel(sf::Vector2u(pixel)).a &gt; 127;
		}

		sf::Color shaded(sf::Vector2i pixel, int light) const
		{
			const sf::Color color = picture.getPixel(sf::Vector2u(pixel));
			const auto lit = [light](std::uint8_t part) { return static_cast&lt;std::uint8_t&gt;(part * light / 256); };
			return { lit(color.r), lit(color.g), lit(color.b), color.a };
		}

		// Whether the line leaves it by an edge before it, not by one beside it.
		bool isFront(sf::Vector2i pixel, sf::Vector2f place) const
		{
			return toEdge(rising.y, place.y - static_cast&lt;float&gt;(pixel.y), pixel, { 0, 1 }) &lt;= toEdge(rising.x, place.x - static_cast&lt;float&gt;(pixel.x), pixel, { 1, 0 });
		}

		float toEdge(float speed, float place, sf::Vector2i pixel, sf::Vector2i way) const
		{
			constexpr float never = 1000;
			if (std::abs(speed) &lt; 0.0001f) { return never; }
			const float toNext = std::max(0.0f, speed &gt; 0 ? 1 - place : place);
			for (int away = 1; away &lt;= 4; ++away)
			{
				if (!isThere(pixel + way * (speed &gt; 0 ? away : -away))) { return (toNext + static_cast&lt;float&gt;(away - 1)) / std::abs(speed); }
			}
			return never;
		}

		const sf::Image&amp; picture;
		sf::Vector2f pixels;
		sf::Vector2f perPixel; // of the picture, to one of the flat map
		float top;
		bool isSeen = false;
		// how far on the picture a pixel across the screen goes, one down it, and one
		// of height at the same place of the screen
		sf::Vector2f right;
		sf::Vector2f below;
		sf::Vector2f rising;
	};
</xsl:text></xsl:if><xsl:text>}

sf::Vector2f Ground::onScreen(sf::Vector2f place, float height) const
{
	const sf::Vector2f away = place - middle;
	return shown + across * away.x + down * away.y + (up == sf::Vector2f{} ? sf::Vector2f{ 0, -1 } : up) * height;
}
</xsl:text><xsl:if test="$mouse"><xsl:text>
// The place on the flat map that is seen there.
sf::Vector2f Ground::onGround(sf::Vector2f screen) const
{
	const sf::Vector2f away = screen - shown;
	const float area = cross(across, down);
	return middle + sf::Vector2f{ cross(away, down), cross(across, away) } / area;
}
</xsl:text></xsl:if><xsl:text>
float Ground::nearness(const Thing&amp; thing) const
{
	const sf::Vector2f at = onScreen(thing.position + thing.size / 2.0f);
	return at.y - at.x * up.x / 1024;
}

Ground Seen::groundOf(const View&amp; view) const
{
	Ground ground{ view.across / tile.x, view.down / tile.y, view.up, corner + tiles.componentWiseMul(tile) / 2.0f, {} };
	ground.shown = ground.middle;
	if (view.corner)
	{
		const sf::Vector2f wide = view.across * tiles.x;
		const sf::Vector2f deep = view.down * tiles.y;
		ground.shown = *view.corner + sf::Vector2f{ std::abs(wide.x) + std::abs(deep.x), std::abs(wide.y) + std::abs(deep.y) } / 2.0f;
	}
	// turned tiles meet at whole pixels, so no line shows between them
	if (view.across.y != 0 || view.down.x != 0)
	{
		const sf::Vector2f first = ground.onScreen(corner);
		ground.shown += sf::Vector2f{ std::round(first.x), std::round(first.y) } - first;
	}
	return ground;
}

Ground Seen::ground() const
{
</xsl:text><xsl:choose><xsl:when test="$switches"><xsl:text>	const Ground there = groundOf(views[now]);
	if (!from || passed &gt;= seconds) { return there; }
	const float way = passed / seconds;
	const float share = way * way * (3 - 2 * way); // gently off and gently to a stop
	const auto between = [share](sf::Vector2f first, sf::Vector2f last) { return first + (last - first) * share; };
	return { between(from-&gt;across, there.across), between(from-&gt;down, there.down), between(from-&gt;up, there.up), there.middle, between(from-&gt;shown, there.shown) };
}

void Seen::switchTo(std::size_t to, float takes)
{
	to = (to + views.size()) % views.size();
	if (to == now) { return; }
	from = takes &gt; 0 ? std::optional(ground()) : std::nullopt;
	now = to;
	passed = 0;
	seconds = takes;
}

void Seen::startAgain()
{
	now = 0;
	from.reset();
}
</xsl:text></xsl:when><xsl:otherwise><xsl:text>	return groundOf(views[now]);
}
</xsl:text></xsl:otherwise></xsl:choose><xsl:if test="$laid-down"><xsl:text>
Laid layPicture(const sf::Image&amp; picture, sf::Vector2f size, float tall, sf::Vector2f part, const Ground&amp; ground)
{
	sf::Vector2f low = part;
	sf::Vector2f high = part;
	for (const float x : { 0.0f, size.x })
	{
		for (const float y : { 0.0f, size.y })
		{
			for (const float height : { 0.0f, tall })
			{
				const sf::Vector2f corner = part + ground.across * x + ground.down * y + ground.up * height;
				low = { std::min(low.x, corner.x), std::min(low.y, corner.y) };
				high = { std::max(high.x, corner.x), std::max(high.y, corner.y) };
			}
		}
	}
	const sf::Vector2f corner{ std::floor(low.x), std::floor(low.y) };
	const sf::Vector2u across(static_cast&lt;unsigned&gt;(std::max(1.0f, std::ceil(high.x) - corner.x)), static_cast&lt;unsigned&gt;(std::max(1.0f, std::ceil(high.y) - corner.y)));
	Laid laid{ sf::Image(across, sf::Color::Transparent), corner };
	const Stood stood(picture, size, tall, ground);
	for (unsigned y = 0; y &lt; across.y; ++y)
	{
		for (unsigned x = 0; x &lt; across.x; ++x)
		{
			laid.image.setPixel({ x, y }, stood.at(corner + sf::Vector2f(sf::Vector2u{ x, y }) + sf::Vector2f{ 0.5f, 0.5f } - part));
		}
	}
	return laid;
}
</xsl:text></xsl:if>
  </xsl:template>

  <!-- in main.cpp -->
  <xsl:template name="views-prototype">
    <xsl:if test="$viewed"><xsl:text>void drawSeen(sf::RenderWindow&amp; window, const std::vector&lt;Thing*&gt;&amp; things, const Seen&amp; seen);
</xsl:text><xsl:if test="$laid-down"><xsl:text>void layOnGround(sf::RenderWindow&amp; window, const Thing&amp; thing, const Ground&amp; ground);
</xsl:text></xsl:if><xsl:text>void standOnGround(sf::RenderWindow&amp; window, Thing thing, const Seen&amp; seen);
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="views-window">
    <xsl:if test="$viewed"><xsl:text>
// What is on the map goes where the view puts its place. What lies on the ground is
// under all that stands there, and of that the nearer covers the further.
void drawSeen(sf::RenderWindow&amp; window, const std::vector&lt;Thing*&gt;&amp; things, const Seen&amp; seen)
{
	const auto isOnMap = [](const Thing* thing) { return thing-&gt;lies || thing-&gt;stands || thing-&gt;tall &gt; 0; };
	const auto first = std::find_if(things.begin(), things.end(), isOnMap);
	std::for_each(things.begin(), first, [&amp;window](const Thing* thing) { draw(window, *thing); });
	if (first == things.end()) { return; }

	const Ground ground = seen.ground();
	std::vector&lt;const Thing*&gt; standing;
	for (const Thing* thing : std::ranges::subrange(first, things.end()))
	{
</xsl:text><xsl:choose><xsl:when test="$laid-down[self::lies]"><xsl:text>		if (thing-&gt;lies) { layOnGround(window, *thing, ground); }
		else if (isOnMap(thing)) { standing.push_back(thing); }
</xsl:text></xsl:when><xsl:otherwise><xsl:text>		if (isOnMap(thing)) { standing.push_back(thing); }
</xsl:text></xsl:otherwise></xsl:choose><xsl:text>	}
	if (ground.up != sf::Vector2f{}) { std::stable_sort(standing.begin(), standing.end(), [&amp;ground](const Thing* one, const Thing* other) { return ground.nearness(*one) &lt; ground.nearness(*other); }); }
	for (const Thing* thing : standing)
	{
</xsl:text><xsl:choose><xsl:when test="$laid-down[self::tall]"><xsl:text>		if (thing-&gt;tall &gt; 0) { layOnGround(window, *thing, ground); }
		else { standOnGround(window, *thing, seen); }
</xsl:text></xsl:when><xsl:otherwise><xsl:text>		standOnGround(window, *thing, seen);
</xsl:text></xsl:otherwise></xsl:choose><xsl:text>	}
	for (const Thing* thing : std::ranges::subrange(first, things.end()))
	{
		if (!isOnMap(thing)) { draw(window, *thing); }
	}
}

// Upright, its foot where the view puts it.
void standOnGround(sf::RenderWindow&amp; window, Thing thing, const Seen&amp; seen)
{
	const Ground ground = seen.ground();
	sf::Vector2f foot = ground.onScreen(thing.position + thing.size / 2.0f</xsl:text><xsl:if test="$flying or $arcs">, thing.altitude</xsl:if><xsl:text>);
	foot.y += thing.size.y / 2 * ground.down.y;
</xsl:text><xsl:if test="$flying or $arcs"><xsl:text>	thing.altitude = 0;
</xsl:text></xsl:if><xsl:if test="$under-view"><xsl:text>	if (const auto other = thing.seenFrom.find(seen.at()); other != thing.seenFrom.end())
	{
		const Picture&amp; picture = *other-&gt;second;
		thing.picture = &amp;picture;
		thing.size = sf::Vector2f(sf::Vector2(picture.rows.front().size(), picture.rows.size()))</xsl:text></xsl:if><xsl:if test="$under-view"><xsl:if test="$in-rows"> * picture.scale</xsl:if><xsl:text>;
	}
</xsl:text></xsl:if><xsl:text>	thing.position = foot - sf::Vector2f{ thing.size.x / 2, thing.size.y };
	draw(window, thing);
}
</xsl:text><xsl:if test="$laid-down"><xsl:text>
// Each picture is worked out once for a view and a place within a pixel.
void layOnGround(sf::RenderWindow&amp; window, const Thing&amp; thing, const Ground&amp; ground)
{
	struct Flat
	{
		sf::Image image;
		Ground ground{};
		std::map&lt;std::tuple&lt;float, float, float&gt;, std::pair&lt;sf::Texture, sf::Vector2f&gt;&gt; laid{};
	};
	static std::map&lt;std::tuple&lt;</xsl:text><xsl:if test="$painted and $shown-pictures"><xsl:text>const Picture*, </xsl:text></xsl:if><xsl:text>std::uint32_t, bool, float, float&gt;, Flat&gt; flats;
	const auto looks = std::tuple(</xsl:text><xsl:if test="$painted and $shown-pictures"><xsl:text>thing.picture, </xsl:text></xsl:if><xsl:choose><xsl:when test="$colored">thing.color.toInteger()</xsl:when><xsl:otherwise>std::uint32_t{}</xsl:otherwise></xsl:choose>, <xsl:choose><xsl:when test="$rounds">thing.round</xsl:when><xsl:otherwise>false</xsl:otherwise></xsl:choose><xsl:text>, thing.size.x, thing.size.y);
	auto its = flats.find(looks);
	if (its == flats.end()) { its = flats.try_emplace(looks, Flat{ imageOf(thing) }).first; }
	Flat&amp; flat = its-&gt;second;
	if (flat.ground != ground)
	{
		flat.ground = ground;
		flat.laid.clear();
	}

	const sf::Vector2f place = ground.onScreen(thing.position</xsl:text><xsl:if test="$flying or $arcs">, thing.altitude</xsl:if><xsl:text>);
	const sf::Vector2f whole{ std::floor(place.x), std::floor(place.y) };
	const sf::Vector2f part{ std::round((place.x - whole.x) * 8) / 8, std::round((place.y - whole.y) * 8) / 8 };
	auto at = flat.laid.find({ part.x, part.y, thing.tall });
	if (at == flat.laid.end())
	{
		const Laid laid = layPicture(flat.image, thing.size, thing.tall, part, ground);
		at = flat.laid.try_emplace({ part.x, part.y, thing.tall }, sf::Texture(laid.image), laid.corner).first;
	}
	const auto&amp; [texture, corner] = at-&gt;second;
	sf::Sprite sprite(texture);
	sprite.setPosition(whole + corner);
	window.draw(sprite);
}
</xsl:text></xsl:if></xsl:if>
  </xsl:template>

  <!-- how it looks on the flat map -->
  <xsl:template name="image-of">
    <xsl:if test="$laid-down"><xsl:text>
// How it looks from straight above.
sf::Image imageOf(const Thing&amp; thing)
{
</xsl:text><xsl:if test="$painted and $shown-pictures"><xsl:text>	if (thing.picture) { return painted(*thing.picture</xsl:text><xsl:if test="$palettes"><xsl:text>, thing.wears</xsl:text></xsl:if><xsl:text>).copyToImage(); }
</xsl:text></xsl:if><xsl:text>	sf::Image image(sf::Vector2u(thing.size), </xsl:text><xsl:choose><xsl:when test="$colored">thing.color</xsl:when><xsl:otherwise>sf::Color::White</xsl:otherwise></xsl:choose><xsl:text>);
</xsl:text><xsl:if test="$rounds"><xsl:text>	if (!thing.round) { return image; }
	const float radius = thing.size.x / 2;
	for (unsigned y = 0; y &lt; image.getSize().y; ++y)
	{
		for (unsigned x = 0; x &lt; image.getSize().x; ++x)
		{
			if (std::hypot(static_cast&lt;float&gt;(x) + 0.5f - radius, static_cast&lt;float&gt;(y) + 0.5f - radius) &gt; radius) { image.setPixel({ x, y }, sf::Color::Transparent); }
		}
	}
</xsl:text></xsl:if><xsl:text>	return image;
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
