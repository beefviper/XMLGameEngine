<?xml version="1.0" encoding="UTF-8"?>
<!-- screen.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <screen method="whole|changed|lines">: what main.cpp draws goes on a canvas (canvas.h)
     of the game's own size, which keeps it thing by thing, and draws the frame from that.
     <most>: so many things on a line of pixels; <flicker />: they take turns. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/screen | screen/@method | screen/most | screen/flicker" mode="knows" />
  <xsl:template match="screen/most[not(@class)]" mode="knows">
    <xsl:if test="$kinds[not(ancestor::map)][(sprite | member/sprite | ancestor::group/sprite)/text][(sprite | member/sprite | ancestor::group/sprite)[not(text)]]">of everything, where one thing is a text at times</xsl:if>
  </xsl:template>
  <xsl:template match="screen/most/@class" mode="knows">
    <xsl:if test="not($kinds/ancestor-or-self::*[@class][1]/@class = current())">of a class nothing has</xsl:if>
  </xsl:template>

  <xsl:variable name="drawn-by" select="/game/screen[@method and @method != 'hardware']" />
  <xsl:variable name="most-on-line" select="$drawn-by/most" />
  <xsl:variable name="canvas"><xsl:choose><xsl:when test="$drawn-by">canvas</xsl:when><xsl:otherwise>window</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:variable name="canvas-given"><xsl:choose><xsl:when test="$drawn-by">Canvas&amp; canvas</xsl:when><xsl:otherwise>sf::RenderWindow&amp; window</xsl:otherwise></xsl:choose></xsl:variable>

  <!-- which of them a thing counts against -->
  <xsl:template name="limit-field">
    <xsl:if test="$most-on-line">&#9;int limit = -1; // which of the limits on a line of the screen it counts against&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="limit-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="class" select="ancestor-or-self::*[@class][1]/@class" />
    <xsl:variable name="texts" select="(sprite | ancestor::group/sprite)/text" />
    <xsl:variable name="its" select="$most-on-line[@class = $class] | $most-on-line[not(@class) and not($most-on-line/@class = $class) and not($texts) and not(current()/ancestor::map)]" />
    <xsl:if test="$its"><xsl:value-of select="concat($indent, $thing, '.limit = ', count($its/preceding-sibling::most), ';&#10;')" /></xsl:if>
  </xsl:template>
  <xsl:template name="most-on-line-type">std::array&lt;int, <xsl:value-of select="count($most-on-line)" />&gt;</xsl:template>
  <xsl:template name="most-on-line-prototype">
    <xsl:if test="$most-on-line">&#9;&#9;<xsl:call-template name="most-on-line-type" /> mostOnLine() const; // of the things that count, each limit's&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="most-on-line">
    <xsl:if test="$most-on-line">
      <xsl:text>&#10;&#9;</xsl:text><xsl:call-template name="most-on-line-type" /><xsl:text> Game::mostOnLine() const
	{
		return { </xsl:text>
      <xsl:for-each select="$most-on-line"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:choose>
          <xsl:when test="string(number(.)) != 'NaN'"><xsl:value-of select="normalize-space(.)" /></xsl:when>
          <xsl:otherwise>static_cast&lt;int&gt;(<xsl:apply-templates select="." mode="value" />)</xsl:otherwise>
        </xsl:choose></xsl:for-each>
      <xsl:text> };
	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="canvas-header">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'canvas.h'" /></xsl:call-template>
    <xsl:text>//
// The game's picture, in its own pixels. What is drawn on it is kept, thing by
// thing, and the frame is made from that</xsl:text>
    <xsl:choose>
      <xsl:when test="$drawn-by/@method = 'whole'">, all of it again</xsl:when>
      <xsl:when test="$drawn-by/@method = 'lines'">, a line of pixels at a time</xsl:when>
      <xsl:otherwise>: only where something changed</xsl:otherwise>
    </xsl:choose>
    <xsl:text>.

#pragma once

#include "verbs.h"

#include &lt;SFML/Graphics.hpp&gt;

#include &lt;...&gt;

class Canvas
{
public:
	Canvas() : picture(sf::Vector2u(sf::Vector2f{ windowWidth, windowHeight })) {}

	void begin(sf::Color background = sf::Color::Black);
	void next(const Thing&amp; thing); // what is drawn from here on is its

	template &lt;typename Drawn&gt;
	void draw(const Drawn&amp; drawn)
	{
		const sf::FloatRect bounds = boundsOf(drawn);
		reach(bounds);
</xsl:text>
    <xsl:if test="$drawn-by/@method = 'changed'">&#9;&#9;note({ bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y });&#10;&#9;&#9;noteLooks(drawn);&#10;</xsl:if>
    <xsl:text>		sketches.back().strokes.push_back([drawn](sf::RenderTarget&amp; target) { target.draw(drawn); });
	}

	void show(sf::RenderWindow&amp; window</xsl:text><xsl:if test="$most-on-line">, const <xsl:call-template name="most-on-line-type" />&amp; mostOnLine</xsl:if><xsl:text>);

private:
	// What is drawn of one thing, and the pixels it is in.
	struct Sketch
	{
		const Thing* thing = nullptr;
		std::vector&lt;std::function&lt;void(sf::RenderTarget&amp;)&gt;&gt; strokes;
		sf::IntRect place;
</xsl:text>
    <xsl:if test="$drawn-by/@method = 'changed'">&#9;&#9;std::vector&lt;float&gt; looks; // in numbers: the same ones look the same&#10;</xsl:if>
    <xsl:if test="$most-on-line">&#9;&#9;std::vector&lt;bool&gt; rows; // which of its lines are drawn, when it counts&#10;</xsl:if>
    <xsl:text>	};

	template &lt;typename Drawn&gt;
	static sf::FloatRect boundsOf(const Drawn&amp; drawn) { return drawn.getGlobalBounds(); }
	static sf::FloatRect boundsOf(const sf::VertexArray&amp; drawn) { return drawn.getBounds(); }
	void reach(const sf::FloatRect&amp; bounds);
	void within(const sf::IntRect&amp; part);
	void redraw(const sf::IntRect&amp; part);
</xsl:text>
    <xsl:if test="$drawn-by/@method = 'changed'"><xsl:text>
	void note(const std::vector&lt;float&gt;&amp; numbers);
	void note(sf::Color color, const sf::Transform&amp; turned);
	void noteLooks(const sf::Sprite&amp; drawn);
	void noteLooks(const sf::Shape&amp; drawn);
	void noteLooks(const sf::Text&amp; drawn);
	void noteLooks(const sf::VertexArray&amp; drawn);
	std::vector&lt;sf::IntRect&gt; changedSince(const std::vector&lt;Sketch&gt;&amp; before) const;
</xsl:text></xsl:if>
    <xsl:if test="$most-on-line"><xsl:text>
	void leaveOut(const </xsl:text><xsl:call-template name="most-on-line-type" /><xsl:text>&amp; mostOnLine);
</xsl:text></xsl:if>
    <xsl:text>
	sf::RenderTexture picture;
	sf::Color ground;
	std::vector&lt;Sketch&gt; sketches; // from the back
</xsl:text>
    <xsl:if test="$drawn-by/@method = 'changed'"><xsl:text>	std::vector&lt;Sketch&gt; sketchesBefore;
	std::optional&lt;sf::Color&gt; groundBefore;
</xsl:text></xsl:if>
    <xsl:if test="$drawn-by/flicker"><xsl:text>	std::map&lt;const Thing*, int&gt; shownWhole; // when each last had all its lines
	int showings = 0;
</xsl:text></xsl:if>
    <xsl:text>};
</xsl:text>
  </xsl:template>

  <xsl:template name="canvas-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'canvas.cpp'" /></xsl:call-template>
    <xsl:text>
#include "canvas.h"

#include &lt;...&gt;

void Canvas::begin(sf::Color background)
{
	ground = background;
	sketches.clear();
}

void Canvas::next(const Thing&amp; thing)
{
	sketches.emplace_back().thing = &amp;thing;
}

void Canvas::reach(const sf::FloatRect&amp; bounds)
{
	const int left = std::max(0, static_cast&lt;int&gt;(std::floor(bounds.position.x)));
	const int top = std::max(0, static_cast&lt;int&gt;(std::floor(bounds.position.y)));
	const int right = std::min(static_cast&lt;int&gt;(windowWidth), static_cast&lt;int&gt;(std::ceil(bounds.position.x + bounds.size.x)));
	const int bottom = std::min(static_cast&lt;int&gt;(windowHeight), static_cast&lt;int&gt;(std::ceil(bounds.position.y + bounds.size.y)));
	if (left &gt;= right || top &gt;= bottom) { return; }
	sf::IntRect&amp; place = sketches.back().place;
	if (place.size.x == 0)
	{
		place = sf::IntRect({ left, top }, { right - left, bottom - top });
		return;
	}
	const sf::Vector2i from{ std::min(left, place.position.x), std::min(top, place.position.y) };
	const sf::Vector2i to{ std::max(right, place.position.x + place.size.x), std::max(bottom, place.position.y + place.size.y) };
	place = sf::IntRect(from, to - from);
}

// Only these pixels are drawn on from here on.
void Canvas::within(const sf::IntRect&amp; part)
{
	const sf::Vector2f whole(picture.getSize());
	const sf::Vector2f from = sf::Vector2f(part.position).componentWiseDiv(whole);
	const sf::Vector2f size = sf::Vector2f(part.size).componentWiseDiv(whole);
	sf::View view = picture.getDefaultView();
	view.setScissor(sf::FloatRect(from, { std::min(size.x, 1 - from.x), std::min(size.y, 1 - from.y) }));
	picture.setView(view);
}

// Everything again, but only what falls in this part of the screen.
void Canvas::redraw(const sf::IntRect&amp; part)
{
	within(part);
	picture.clear(ground);
	for (const Sketch&amp; sketch : sketches)
	{
		const std::optional shared = sketch.place.findIntersection(part);
		if (!shared) { continue; }
</xsl:text>
    <xsl:if test="$most-on-line"><xsl:text>		if (!sketch.rows.empty())
		{
			for (int y = shared-&gt;position.y; y &lt; shared-&gt;position.y + shared-&gt;size.y; ++y)
			{
				if (!sketch.rows[static_cast&lt;unsigned&gt;(y - sketch.place.position.y)]) { continue; }
				within({ { shared-&gt;position.x, y }, { shared-&gt;size.x, 1 } });
				for (const auto&amp; stroke : sketch.strokes) { stroke(picture); }
			}
			within(part);
			continue;
		}
</xsl:text></xsl:if>
    <xsl:text>		for (const auto&amp; stroke : sketch.strokes) { stroke(picture); }
	}
}
</xsl:text>
    <xsl:if test="$most-on-line"><xsl:text>
// So many of the things that count are drawn on any one line of pixels: one past
// that is left off the line, and is back on the next with room.</xsl:text>
      <xsl:if test="$drawn-by/flicker"><xsl:text> They take turns:
// the one longest without all its lines is first to have them.</xsl:text></xsl:if>
      <xsl:text>
void Canvas::leaveOut(const </xsl:text><xsl:call-template name="most-on-line-type" /><xsl:text>&amp; mostOnLine)
{
	std::vector&lt;Sketch*&gt; counted;
	for (Sketch&amp; sketch : sketches)
	{
		if (sketch.thing-&gt;limit &gt;= 0 &amp;&amp; sketch.place.size.y &gt; 0) { counted.push_back(&amp;sketch); }
	}
</xsl:text>
      <xsl:if test="$drawn-by/flicker"><xsl:text>	std::ranges::stable_sort(counted, {}, [this](const Sketch* sketch) { return shownWhole[sketch-&gt;thing]; });
</xsl:text></xsl:if>
      <xsl:text>
	std::array&lt;std::map&lt;int, int&gt;, </xsl:text><xsl:value-of select="count($most-on-line)" /><xsl:text>&gt; onLine;
	for (Sketch* sketch : counted)
	{
		const auto limit = static_cast&lt;unsigned&gt;(sketch-&gt;thing-&gt;limit);
		for (int row = 0; row &lt; sketch-&gt;place.size.y; ++row)
		{
			int&amp; here = onLine[limit][sketch-&gt;place.position.y + row];
			const bool hasRoom = here &lt; mostOnLine[limit];
			if (hasRoom) { ++here; }
			sketch-&gt;rows.push_back(hasRoom);
		}
</xsl:text>
      <xsl:if test="$drawn-by/flicker"><xsl:text>		if (std::ranges::find(sketch-&gt;rows, false) == sketch-&gt;rows.end()) { shownWhole[sketch-&gt;thing] = ++showings; }
</xsl:text></xsl:if>
      <xsl:text>	}
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$drawn-by/@method = 'changed'"><xsl:text>
void Canvas::note(const std::vector&lt;float&gt;&amp; numbers)
{
	std::vector&lt;float&gt;&amp; looks = sketches.back().looks;
	looks.insert(looks.end(), numbers.begin(), numbers.end());
}
void Canvas::note(sf::Color color, const sf::Transform&amp; turned)
{
	note({ static_cast&lt;float&gt;(color.r), static_cast&lt;float&gt;(color.g), static_cast&lt;float&gt;(color.b), static_cast&lt;float&gt;(color.a) });
	note({ turned.getMatrix(), turned.getMatrix() + 16 });
}
void Canvas::noteLooks(const sf::Sprite&amp; drawn)
{
	note(drawn.getColor(), drawn.getTransform());
	const sf::FloatRect part(drawn.getTextureRect());
	note({ static_cast&lt;float&gt;(drawn.getTexture().getNativeHandle()), part.position.x, part.position.y, part.size.x, part.size.y });
}
void Canvas::noteLooks(const sf::Shape&amp; drawn)
{
	note(drawn.getFillColor(), drawn.getTransform());
	for (unsigned point = 0; point &lt; drawn.getPointCount(); ++point) { note({ drawn.getPoint(point).x, drawn.getPoint(point).y }); }
}
void Canvas::noteLooks(const sf::Text&amp; drawn)
{
	note(drawn.getFillColor(), drawn.getTransform());
	note({ static_cast&lt;float&gt;(drawn.getCharacterSize()) });
	for (const char32_t letter : drawn.getString()) { note({ static_cast&lt;float&gt;(letter) }); }
}
void Canvas::noteLooks(const sf::VertexArray&amp; drawn)
{
	for (unsigned index = 0; index &lt; drawn.getVertexCount(); ++index)
	{
		const sf::Vertex&amp; corner = drawn[index];
		note({ corner.position.x, corner.position.y, static_cast&lt;float&gt;(corner.color.toInteger()) });
	}
}

// Where something came, went, moved or looks different: both where it was and
// where it is. What is over something it was under has changed too.
std::vector&lt;sf::IntRect&gt; Canvas::changedSince(const std::vector&lt;Sketch&gt;&amp; before) const
{
	std::map&lt;const Thing*, unsigned&gt; gone;
	for (unsigned place = 0; place &lt; before.size(); ++place) { gone[before[place].thing] = place; }

	std::vector&lt;sf::IntRect&gt; changed;
	unsigned furthest = 0;
	for (const Sketch&amp; now : sketches)
	{
		const auto found = gone.find(now.thing);
		if (found == gone.end())
		{
			changed.push_back(now.place);
			continue;
		}
		const unsigned place = found-&gt;second;
		const Sketch&amp; then = before[place];
		gone.erase(found);
		if (place &gt;= furthest &amp;&amp; then.looks == now.looks</xsl:text><xsl:if test="$most-on-line"> &amp;&amp; then.rows == now.rows</xsl:if><xsl:text>)
		{
			furthest = place;
			continue;
		}
		changed.push_back(then.place);
		changed.push_back(now.place);
	}
	for (const auto&amp; [thing, place] : gone) { changed.push_back(before[place].place); }
	return changed;
}
</xsl:text></xsl:if>
    <xsl:text>
void Canvas::show(sf::RenderWindow&amp; window</xsl:text><xsl:if test="$most-on-line">, const <xsl:call-template name="most-on-line-type" />&amp; mostOnLine</xsl:if><xsl:text>)
{
</xsl:text>
    <xsl:if test="$most-on-line">&#9;leaveOut(mostOnLine);&#10;</xsl:if>
    <xsl:variable name="all">redraw({ {}, sf::Vector2i(picture.getSize()) });</xsl:variable>
    <xsl:choose>
      <xsl:when test="$drawn-by/@method = 'whole'"><xsl:value-of select="concat('&#9;', $all, '&#10;')" /></xsl:when>
      <xsl:when test="$drawn-by/@method = 'lines'"><xsl:text>	const sf::Vector2i size(picture.getSize());
	for (int y = 0; y &lt; size.y; ++y) { redraw({ { 0, y }, { size.x, 1 } }); }
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>	// the frame before is still there
	if (groundBefore == ground)
	{
		for (const sf::IntRect&amp; part : changedSince(sketchesBefore))
		{
			if (part.size.x &gt; 0) { redraw(part); }
		}
	}
	else { </xsl:text><xsl:value-of select="$all" /><xsl:text> }
	groundBefore = ground;
	sketchesBefore = std::move(sketches);
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>	picture.display();

	window.clear();
	window.draw(sf::Sprite(picture.getTexture()));
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
