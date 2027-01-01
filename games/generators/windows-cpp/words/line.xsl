<?xml version="1.0" encoding="UTF-8"?>
<!-- line.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <line>: a picture of lines, <drawing>s and those written in a <sprite>
     (../prepare.xsl makes them pictures like any other), each a bar with round ends.
     Turned, the lines are, so they stay sharp; what they touch with are the pixels
     they cover. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="drawn-with-lines" select="$bitmaps[line or key('picture', @from)/line]" />

  <xsl:template match="bitmap/line | line/from | line/to | from/x | from/y | to/x | to/y | line/color" mode="knows" />
  <xsl:template match="line/*/x | line/*/y | line/thickness" mode="knows" priority="1"><xsl:if test="string(number(.)) = 'NaN'">worked out</xsl:if></xsl:template>
  <xsl:template match="bitmap/line/color" mode="knows" priority="1"><xsl:if test="not(contains($colors, concat(' ', normalize-space(.), '=')))">the color <xsl:value-of select="." /></xsl:if></xsl:template>

  <!-- inline const Picture shipPicture{ {
       	{ { 10, 0 }, { 19, 22 }, 2, cyan },
       } }; -->
  <xsl:template name="lines-constant">
    <xsl:text>&#9;inline const Picture </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ </xsl:text>
    <xsl:if test="$in-rows">{}, 1, {}, </xsl:if><xsl:text>{&#10;</xsl:text>
    <xsl:for-each select="line">
      <xsl:text>&#9;&#9;{ </xsl:text>
      <xsl:for-each select="from | to"><xsl:text>{ </xsl:text><xsl:call-template name="literal"><xsl:with-param name="number" select="number(x)" /></xsl:call-template>, <xsl:call-template name="literal"><xsl:with-param name="number" select="number(y)" /></xsl:call-template><xsl:text> }, </xsl:text></xsl:for-each>
      <xsl:value-of select="sum(thickness) + not(thickness)" /><xsl:text>, </xsl:text>
      <xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">sf::Color::White</xsl:if>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;} };&#10;</xsl:text>
  </xsl:template>

  <!-- in verbs.h, before pictures -->
  <xsl:template name="line-type">
    <xsl:if test="$drawn-with-lines">
      <xsl:text>
// A line of a picture, from one point to another: a bar so many pixels thick, with
// round ends, that far right and down of the points.
struct Line
{
	sf::Vector2f from;
	sf::Vector2f to;
	float thickness;
	sf::Color color;
};

// As far as the lines reach from the top left.
inline sf::Vector2f sizeOf(const std::vector&lt;Line&gt;&amp; lines)
{
	sf::Vector2f size;
	for (const Line&amp; line : lines)
	{
		size.x = std::max({ size.x, std::round(line.from.x) + line.thickness, std::round(line.to.x) + line.thickness });
		size.y = std::max({ size.y, std::round(line.from.y) + line.thickness, std::round(line.to.y) + line.thickness });
	}
	return size;
}
</xsl:text>
      <xsl:if test="$headings">
        <xsl:text>
// The middle of all their points: they turn about it.
inline sf::Vector2f middleOf(const std::vector&lt;Line&gt;&amp; lines)
{
	sf::Vector2f low = lines.front().from;
	sf::Vector2f high = low;
	for (const Line&amp; line : lines)
	{
		low = { std::min({ low.x, line.from.x, line.to.x }), std::min({ low.y, line.from.y, line.to.y }) };
		high = { std::max({ high.x, line.from.x, line.to.x }), std::max({ high.y, line.from.y, line.to.y }) };
	}
	return (low + high) / 2.0f;
}

// Turned so many degrees about their middle, in a square that wide.
inline std::vector&lt;Line&gt; linesTurned(std::vector&lt;Line&gt; lines, float side, float degrees)
{
	const sf::Vector2f middle = middleOf(lines);
	const float angle = degrees * std::numbers::pi_v&lt;float&gt; / 180;
	const float across = std::cos(angle);
	const float down = std::sin(angle);
	const float half = (side - 1) / 2;
	for (Line&amp; line : lines)
	{
		// it is drawn right and down of its points, and turned goes through them
		const float corner = std::floor((std::max(line.thickness, 1.0f) - 1) / 2);
		for (sf::Vector2f* point : { &amp;line.from, &amp;line.to })
		{
			const sf::Vector2f out = *point - middle;
			*point = { half - corner + out.x * across - out.y * down, half - corner + out.x * down + out.y * across };
		}
	}
	return lines;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$pixels">
        <xsl:text>
// The pixels the lines cover in a picture of that size: a box for each run of them.
inline std::vector&lt;Box&gt; pixelsOf(const std::vector&lt;Line&gt;&amp; lines, sf::Vector2f size)
{
	const auto covers = [](const Line&amp; line, sf::Vector2f pixel)
	{
		const float half = line.thickness / 2;
		const sf::Vector2f from = sf::Vector2f{ std::round(line.from.x), std::round(line.from.y) } + sf::Vector2f{ half, half };
		const sf::Vector2f along = sf::Vector2f{ std::round(line.to.x), std::round(line.to.y) } + sf::Vector2f{ half, half } - from;
		const float square = along.x * along.x + along.y * along.y;
		const float share = square > 0 ? std::clamp(((pixel.x - from.x) * along.x + (pixel.y - from.y) * along.y) / square, 0.0f, 1.0f) : 0;
		const sf::Vector2f off = pixel - from - along * share;
		return off.x * off.x + off.y * off.y &lt;= half * half;
	};
	std::vector&lt;Box&gt; parts;
	for (float y = 0; y &lt; size.y; ++y)
	{
		for (float x = 0; x &lt; size.x; ++x)
		{
			const float start = x;
			while (x &lt; size.x &amp;&amp; std::any_of(lines.begin(), lines.end(), [&amp;](const Line&amp; line) { return covers(line, { x + 0.5f, y + 0.5f }); })) { ++x; }
			if (x > start) { parts.push_back({ { start, y }, { x - start, 1 } }); }
		}
	}
	return parts;
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- after the picture's type -->
  <xsl:template name="picture-size">
    <xsl:if test="$with-drawings">
// So many whole pixels, the last one for what is left over.
inline sf::Vector2f sizeOf(const Drawing&amp; drawing)
{
	return { std::ceil(drawing.size.x * drawing.scale - 0.001f), std::ceil(drawing.size.y * drawing.scale - 0.001f) };
}
</xsl:if>
    <xsl:if test="$drawn-with-lines or $turned-pixels or $with-polygons or $with-drawings or $bodies and $in-rows">
      <xsl:text>
inline sf::Vector2f sizeOf(const Picture&amp; picture)
{
</xsl:text>
      <xsl:choose>
        <xsl:when test="$drawn-with-lines and $painted">&#9;if (!picture.lines.empty()) { return sizeOf(picture.lines); }&#10;</xsl:when>
        <xsl:when test="$drawn-with-lines">&#9;return sizeOf(picture.lines);&#10;</xsl:when>
      </xsl:choose>
      <xsl:if test="$with-drawings">&#9;<xsl:if test="$in-rows or $with-polygons">if (!picture.drawing.file.empty()) { </xsl:if>return sizeOf(picture.drawing);<xsl:if test="$in-rows or $with-polygons"> }</xsl:if>&#10;</xsl:if>
      <xsl:if test="$with-polygons and $in-rows">&#9;if (!picture.rows.empty()) { return sf::Vector2f(sf::Vector2{ picture.rows.front().size(), picture.rows.size() }) * picture.scale; }&#10;</xsl:if>
      <xsl:if test="$with-polygons"><xsl:call-template name="polygon-size" /></xsl:if>
      <xsl:if test="$in-rows and not($with-polygons)">&#9;return sf::Vector2f(sf::Vector2{ picture.rows.front().size(), picture.rows.size() }) * picture.scale;&#10;</xsl:if>
      <xsl:text>}&#10;</xsl:text>
      <xsl:call-template name="turned-lines" />
    </xsl:if>
  </xsl:template>

  <!-- the square its lines turn in -->
  <xsl:template name="turned-lines">
    <xsl:if test="$drawn-with-lines[ancestor::*/heading]">
// The square a picture of lines turns in.
inline sf::Vector2f turned(const Picture&amp; picture)
{
	const sf::Vector2f middle = middleOf(picture.lines);
	float reach = 0;
	float thickest = 1;
	for (const Line&amp; line : picture.lines)
	{
		for (const sf::Vector2f out : { line.from - middle, line.to - middle }) { reach = std::max(reach, std::hypot(out.x, out.y)); }
		thickest = std::max(thickest, line.thickness);
	}
	const float side = 2 * (std::ceil(reach) + thickest) + 1;
	return { side, side };
}
</xsl:if>
  </xsl:template>

  <!-- in main.cpp, in draw() -->
  <xsl:template name="draw-lines">
    <xsl:if test="$drawn-with-lines">
      <xsl:text>	if (thing.picture</xsl:text><xsl:if test="$painted"> &amp;&amp; !thing.picture->lines.empty()</xsl:if><xsl:text>)
	{
</xsl:text>
      <xsl:choose>
        <xsl:when test="$headings">
          <xsl:text>		const bool turns = thing.size != sizeOf(*thing.picture);
		for (const Line&amp; line : turns ? linesTurned(thing.picture->lines, thing.size.x, </xsl:text><xsl:call-template name="seen-turned"><xsl:with-param name="heading" select="'thing.heading'" /></xsl:call-template><xsl:text>) : thing.picture->lines)
</xsl:text>
        </xsl:when>
        <xsl:otherwise>&#9;&#9;for (const Line&amp; line : thing.picture->lines)&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>		{
			const float half = line.thickness / 2;
			const sf::Vector2f along = line.to - line.from;
			sf::RectangleShape bar({ std::hypot(along.x, along.y), line.thickness });
			bar.setOrigin({ 0, half });
			bar.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text> + line.from + sf::Vector2f{ half, half });
			bar.setRotation(sf::radians(std::atan2(along.y, along.x)));
			bar.setFillColor(line.color);
			</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(bar);
			for (const sf::Vector2f end : { line.from, line.to })
			{
				sf::CircleShape round(half);
				round.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text> + end);
				round.setFillColor(line.color);
				</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(round);
			}
		}
		return;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
