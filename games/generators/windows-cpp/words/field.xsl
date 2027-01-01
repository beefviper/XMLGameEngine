<?xml version="1.0" encoding="UTF-8"?>
<!-- field.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <field>: open at first, claimed a part at a time by lines drawn across it. What
     <rides> it keeps to its lines, by the keys held or by itself, and with <draws />
     goes off them into the open part, drawing one. A line closed at the edge cuts the
     open part in two; the side with less in it is claimed. What is loose in it, with a
     rule for it, is kept inside the open part. The numbers a rule may ask of them,
     claimed, drawing and fused, are variables of theirs (../prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="fields" select="$kinds[field]" />
  <xsl:variable name="line-riders" select="$kinds[rides]" />
  <xsl:variable name="drawers" select="$line-riders[rides/draws]" />
  <xsl:variable name="fuses" select="$drawers[rides/fuse]" />
  <xsl:variable name="line-goers" select="$line-riders[.//hunt or .//wander]" />
  <xsl:variable name="line-hunters" select="$line-riders[.//hunt]" />
  <xsl:variable name="line-wanderers" select="$line-riders[.//wander]" />

  <xsl:template match="object/field" mode="knows">
    <xsl:choose>
      <xsl:when test="not(../sprite/rectangle/color) or ../sprite[2]">of what is no rectangle of a color</xsl:when>
      <xsl:when test="../collisions or ../velocity or ../timers or ../variables/variable[not(@ready)]">of what does more than be ridden</xsl:when>
      <xsl:when test="not($drawers[rides/@object = current()/../@name])">that nothing draws in</xsl:when>
      <xsl:when test="$maps or $tile-maps">beside a map</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="variable/@ready | field/claimed | field/lines | field/drawing | field/fuse | rides/@object | rides/draws | rides/fuse" mode="knows" />
  <xsl:template match="object/rides" mode="knows">
    <xsl:choose>
      <xsl:when test="not(@object = $fields/@name)">of a field that is not there</xsl:when>
      <xsl:when test="..//go">of what is told to &lt;go&gt;</xsl:when>
      <xsl:when test="../sprite[2] or ../timers or ../variables/variable[not(@ready)]">of what has numbers, timers or looks of its own</xsl:when>
      <xsl:when test="$bare-restarted[@name = current()/../@name] or $dying[@name = current()/../@name]">of what is put back, or leaves the game</xsl:when>
      <xsl:when test="$line-goers[@name = current()/../@name] and ../actions/action/move">by the keys and by itself</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object[rides]/actions//hunt | object[rides]/actions//wander" mode="knows" priority="3"><xsl:if test="self::hunt and (* or not(@object = $objects/@name))">of a group, or by steps</xsl:if></xsl:template>
  <xsl:key name="field" match="object[field]" use="@name" />
  <xsl:template match="collision[key('field', @object)]" mode="knows" priority="2"><xsl:if test="not(ancestor::object) or $dying[@name = current()/ancestor::object/@name]">of a field to one of a group, or that leaves the game</xsl:if></xsl:template>

  <xsl:template match="variable[@ready]" mode="is-count" priority="1">yes</xsl:template>
  <xsl:template match="object[field]" mode="type" priority="2">Field</xsl:template>
  <xsl:template match="object[rides]" mode="type" priority="2">Rider</xsl:template>
  <xsl:template match="object[field]" mode="base" priority="2">Field</xsl:template>
  <xsl:template match="object[rides]" mode="base" priority="2">Rider</xsl:template>

  <!-- as it starts -->
  <xsl:template name="field-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:if test="field">
      <xsl:for-each select="field">
        <xsl:call-template name="field-color"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="what" select="'claimedColor'" /><xsl:with-param name="color" select="claimed" /></xsl:call-template>
        <xsl:call-template name="field-color"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="what" select="'linesColor'" /><xsl:with-param name="color" select="lines" /></xsl:call-template>
        <xsl:call-template name="field-color"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="what" select="'drawingColor'" /><xsl:with-param name="color" select="(lines | drawing)[last()]" /></xsl:call-template>
        <xsl:if test="$fuses"><xsl:call-template name="field-color"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="what" select="'fuseColor'" /><xsl:with-param name="color" select="(lines | drawing | fuse)[last()]" /></xsl:call-template></xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat($indent, 'layOut(', $thing, ');&#10;')" />
      <xsl:for-each select="$drawers[rides/@object = current()/@name]"><xsl:value-of select="concat($indent, 'stopDrawing(')" /><xsl:apply-templates select="." mode="field" /><xsl:text>);&#10;</xsl:text></xsl:for-each>
    </xsl:if>
    <xsl:if test="rides">
      <xsl:value-of select="concat($indent, 'standStill(', $thing, ');&#10;')" />
      <xsl:for-each select="rides/fuse"><xsl:value-of select="concat($indent, $thing, '.fuse = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    </xsl:if>
  </xsl:template>
  <xsl:template name="field-color">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:param name="what" />
    <xsl:param name="color" />
    <xsl:value-of select="concat($indent, $thing, '.', $what, ' = ')" /><xsl:apply-templates select="$color" mode="color" /><xsl:text>;&#10;</xsl:text>
  </xsl:template>

  <!-- hunt(hunter, status.speed, marker); wander(rover, status.speed); -->
  <xsl:template match="object[rides]/actions//hunt | object[rides]/actions//wander" mode="statement" priority="3">
    <xsl:param name="thing" />
    <xsl:value-of select="concat(name(), '(', $thing, ', ')" /><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
    <xsl:if test="self::hunt"><xsl:text>, </xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- its keys -->
  <xsl:template match="object[rides]/actions/action[move]" mode="held" priority="2" />
  <xsl:template match="object[rides]" mode="steer" priority="2">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:variable name="its" select="." />
    <xsl:for-each select="actions[action/move]">
      <xsl:call-template name="send-ways"><xsl:with-param name="one" select="$one" /><xsl:with-param name="axis" select="'X'" /><xsl:with-param name="steers" select="key('steers', concat(generate-id($its), ' x'))" /></xsl:call-template>
      <xsl:call-template name="send-ways"><xsl:with-param name="one" select="$one" /><xsl:with-param name="axis" select="'Y'" /><xsl:with-param name="steers" select="key('steers', concat(generate-id($its), ' y'))" /></xsl:call-template>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="send-ways">
    <xsl:param name="one" />
    <xsl:param name="axis" />
    <xsl:param name="steers" />
    <xsl:if test="$steers">
      <xsl:value-of select="concat('&#10;&#9;// How fast the keys held send it each way.&#10;&#9;static void steer', $axis, '(Rider&amp; ', $one)" />
      <xsl:for-each select="$steers"><xsl:text>, bool </xsl:text><xsl:call-template name="held-name" /></xsl:for-each>
      <xsl:text>)&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select="$steers">
        <xsl:value-of select="concat('&#9;&#9;', $one, '.wants[')" /><xsl:apply-templates select="move/@direction" mode="side" /><xsl:text>] = </xsl:text><xsl:apply-templates select="move" mode="steer"><xsl:with-param name="alone" select="true()" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="@direction" mode="side">
    <xsl:text>Side::</xsl:text>
    <xsl:choose><xsl:when test=". = 'up'">Top</xsl:when><xsl:when test=". = 'down'">Bottom</xsl:when><xsl:when test=". = 'left'">Left</xsl:when><xsl:otherwise>Right</xsl:otherwise></xsl:choose>
  </xsl:template>

  <!-- In a frame, before anything moves. -->
  <xsl:template match="object" mode="ride-call">
    <xsl:variable name="field" select="$fields[@name = current()/rides/@object]" />
    <xsl:variable name="on"><xsl:apply-templates select="$field" mode="field" /></xsl:variable>
    <xsl:variable name="one"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="count(. | $line-goers) = count($line-goers)"><xsl:value-of select="concat('&#9;&#9;rideOn(', $one, ', ', $on, ', elapsed', substring(', random', 1, 8 * boolean($line-wanderers)), ');&#10;')" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="call">
          <xsl:value-of select="concat('rideByKeys(', $one, ', ', $on, ', { ')" />
          <xsl:for-each select="$objects[not(rides)][collisions/collision[@object = $field/@name or @class = $field/@class]]"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>&amp;</xsl:text><xsl:apply-templates select="." mode="field" /></xsl:for-each>
          <xsl:text> }, elapsed)</xsl:text>
        </xsl:variable>
        <xsl:variable name="rules"><xsl:call-template name="met-calls"><xsl:with-param name="what" select="$field" /><xsl:with-param name="side" select="'Side::Bottom'" /></xsl:call-template></xsl:variable>
        <xsl:choose>
          <xsl:when test="$rules != ''"><xsl:value-of select="concat('&#9;&#9;if (', $call, ') { ', $rules, '} // closed the line it was drawing&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $call, ';&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object" mode="paint-call">
    <xsl:text>&#9;&#9;paint(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, { </xsl:text>
    <xsl:for-each select="$drawers[rides/@object = current()/@name]"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>&amp;</xsl:text><xsl:apply-templates select="." mode="field" /></xsl:for-each>
    <xsl:text> });&#10;</xsl:text>
  </xsl:template>
  <!-- markerMeetsField(field, Side::Bottom); for each of its rules about $what -->
  <xsl:template name="met-calls">
    <xsl:param name="what" />
    <xsl:param name="side" />
    <xsl:variable name="its" select="." />
    <xsl:variable name="rules" select="collisions/collision[not(@edge)][@object = $what/@name or @class = $what/@class or not(@object or @class)]" />
    <xsl:for-each select="$rules[not(@class = preceding-sibling::collision/@class or @object = preceding-sibling::collision/@object)][@class or @object or not(preceding-sibling::collision[not(@edge)])]">
      <xsl:variable name="about" select="@class | @object" />
      <xsl:for-each select="$its"><xsl:call-template name="rule-name"><xsl:with-param name="what"><xsl:call-template name="meets-name"><xsl:with-param name="met" select="$about" /></xsl:call-template></xsl:with-param></xsl:call-template></xsl:for-each>
      <xsl:text>(</xsl:text><xsl:apply-templates select="$what" mode="field" /><xsl:value-of select="concat(', ', $side, '); ')" />
    </xsl:for-each>
  </xsl:template>

  <!-- And after everything has: what is loose is back inside, and has met what it ran into. -->
  <xsl:template match="object" mode="keep-in">
    <xsl:variable name="field" select="." />
    <xsl:variable name="in"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:for-each select="$objects[not(rides)][collisions/collision[@object = $field/@name or @class = $field/@class]]">
      <xsl:variable name="loose" select="." />
      <xsl:variable name="one"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (const Side side : keptIn(', $in, ', ', $one, ')) { ')" />
      <xsl:call-template name="met-calls"><xsl:with-param name="what" select="$field" /><xsl:with-param name="side" select="'side'" /></xsl:call-template>
      <xsl:text>}&#10;</xsl:text>
      <xsl:for-each select="$drawers[rides/@object = $field/@name]">
        <xsl:variable name="drawer" select="." />
        <xsl:variable name="calls">
          <xsl:for-each select="$loose"><xsl:call-template name="met-calls"><xsl:with-param name="what" select="$drawer" /><xsl:with-param name="side" select="'Side::Bottom'" /></xsl:call-template></xsl:for-each>
          <xsl:call-template name="met-calls"><xsl:with-param name="what" select="$loose" /><xsl:with-param name="side" select="'Side::Top'" /></xsl:call-template>
        </xsl:variable>
        <xsl:if test="$calls != ''"><xsl:text>&#9;&#9;if (isOnLineOf(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(', ', $in, ', ', $one, ')) { ', $calls, '}&#10;')" /></xsl:if>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- in verbs.h, before Thing -->
  <xsl:template name="patch-type">
    <xsl:if test="$fields">
      <xsl:text>
// A box of one color that some of a thing is drawn as, from its top left.
struct Patch
{
	sf::Vector2f position;
	sf::Vector2f size;
	sf::Color color;
};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="patch-field"><xsl:if test="$fields">&#9;std::vector&lt;Patch&gt; patches; // drawn as these when it has any&#10;</xsl:if></xsl:template>
  <!-- in main.cpp, in draw() -->
  <xsl:template name="draw-patches">
    <xsl:if test="$fields">
      <xsl:text>	if (!thing.patches.empty())
	{
		for (const Patch&amp; patch : thing.patches)
		{
			sf::RectangleShape shape(patch.size);
			shape.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text> + patch.position);
			shape.setFillColor(patch.color);
			</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(shape);
		}
		return;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- after the touches, which have a Side's opposite() -->
  <xsl:template name="field-verbs">
    <xsl:if test="$fields">
      <xsl:text>
// Fields: lines go across or down, from corner to corner, and are counted in pixels
// from the field's top left. A line is told as the box of the places on it.
struct Rail
{
	sf::Vector2f low;
	sf::Vector2f high;
};

using Corners = std::vector&lt;sf::Vector2f&gt;;

// Some of it open, the rest claimed.
struct Field : Thing
{
	Corners open; // round the part still open, clockwise
	std::vector&lt;Corners&gt; parts; // and round each part claimed
	std::vector&lt;Rail&gt; rails; // the lines round them all
	int claimed = 0; // in hundredths
	sf::Color claimedColor;
	sf::Color linesColor;
	sf::Color drawingColor;
</xsl:text>
      <xsl:if test="$fuses">&#9;sf::Color fuseColor;&#10;</xsl:if>
      <xsl:text>};

// What keeps to a field's lines.
struct Rider : Thing
{
	std::optional&lt;Side&gt; going;
	std::map&lt;Side, float&gt; wants; // how fast its keys send it each way
	std::optional&lt;Side&gt; corner; // the way it can go no more, while that key is held
</xsl:text>
      <xsl:if test="$line-goers">&#9;float speed = 0; // by itself&#10;</xsl:if>
      <xsl:if test="$line-hunters">&#9;const Thing* quarry = nullptr; // what it goes for by itself<xsl:if test="$line-wanderers">; if nothing, any way</xsl:if><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:text>	Corners line; // of the one it is drawing, up to where it is
	sf::Vector2f lineEnd;
	int drawing = 0; // 1 while it draws one
	float owed = 0; // of the next pixel
</xsl:text>
      <xsl:if test="$fuses">&#9;float fuse = 0; // how fast its line burns while it stands still&#10;&#9;float burnt = 0;&#10;&#9;int fused = 0; // 1 when all of it has&#10;</xsl:if>
      <xsl:text>};

constexpr std::array allWays{ Side::Top, Side::Left, Side::Bottom, Side::Right };

inline sf::Vector2f toward(Side way)
{
	switch (way)
	{
	case Side::Top: return { 0, -1 };
	case Side::Left: return { -1, 0 };
	case Side::Bottom: return { 0, 1 };
	default: return { 1, 0 };
	}
}

inline sf::Vector2f rounded(sf::Vector2f at) { return { std::round(at.x), std::round(at.y) }; }

inline float farApart(sf::Vector2f from, sf::Vector2f to) { return std::abs(to.x - from.x) + std::abs(to.y - from.y); }

inline Rail railBetween(sf::Vector2f from, sf::Vector2f to)
{
	return { { std::min(from.x, to.x), std::min(from.y, to.y) }, { std::max(from.x, to.x), std::max(from.y, to.y) } };
}

// The lines all round some corners.
inline std::vector&lt;Rail&gt; edgeOf(const Corners&amp; corners)
{
	std::vector&lt;Rail&gt; edge;
	for (std::size_t i = 0; i &lt; corners.size(); ++i) { edge.push_back(railBetween(corners[i], corners[(i + 1) % corners.size()])); }
	return edge;
}

// The line a rider is drawing, up to where it is.
inline std::vector&lt;Rail&gt; drawnBy(const Rider&amp; rider)
{
	std::vector&lt;Rail&gt; line;
	for (std::size_t i = 0; i &lt; rider.line.size(); ++i) { line.push_back(railBetween(rider.line[i], i + 1 &lt; rider.line.size() ? rider.line[i + 1] : rider.lineEnd)); }
	return line;
}

inline bool isOn(const Rail&amp; rail, sf::Vector2f at)
{
	return at.x >= rail.low.x &amp;&amp; at.x &lt;= rail.high.x &amp;&amp; at.y >= rail.low.y &amp;&amp; at.y &lt;= rail.high.y;
}

inline bool isOnAny(const std::vector&lt;Rail&gt;&amp; rails, sf::Vector2f at)
{
	return std::any_of(rails.begin(), rails.end(), [at](const Rail&amp; rail) { return isOn(rail, at); });
}

// The place on any of the lines that is nearest to another.
inline sf::Vector2f nearestOn(const std::vector&lt;Rail&gt;&amp; rails, sf::Vector2f at)
{
	const auto on = [at](const Rail&amp; rail) { return sf::Vector2f{ std::clamp(at.x, rail.low.x, rail.high.x), std::clamp(at.y, rail.low.y, rail.high.y) }; };
	sf::Vector2f best = on(rails.front());
	for (const Rail&amp; rail : rails)
	{
		if (farApart(on(rail), at) &lt; farApart(best, at)) { best = on(rail); }
	}
	return best;
}

// Whether a line goes on that way from a place.
inline bool goesOn(const std::vector&lt;Rail&gt;&amp; rails, sf::Vector2f at, Side way) { return isOnAny(rails, at + toward(way) * 0.01f); }

// How far it is that way to where a line next ends or meets another.
inline float toNextEnd(const std::vector&lt;Rail&gt;&amp; rails, sf::Vector2f at, Side way)
{
	const sf::Vector2f along = toward(way);
	const bool across = along.x != 0;
	float nearest = std::numeric_limits&lt;float&gt;::max();
	for (const Rail&amp; rail : rails)
	{
		const bool meets = across ? at.y >= rail.low.y &amp;&amp; at.y &lt;= rail.high.y : at.x >= rail.low.x &amp;&amp; at.x &lt;= rail.high.x;
		if (!meets) { continue; }
		for (const sf::Vector2f end : { rail.low - at, rail.high - at })
		{
			const float far = end.x * along.x + end.y * along.y;
			if (far > 0.0001f) { nearest = std::min(nearest, far); }
		}
	}
	return nearest;
}

// Whether a place is inside some corners, and not on the edge.
inline bool isInside(const Corners&amp; corners, sf::Vector2f at)
{
	const std::vector&lt;Rail&gt; edge = edgeOf(corners);
	if (isOnAny(edge, at)) { return false; }
	// an odd number of the sides that go down are to the right of it
	return std::count_if(edge.begin(), edge.end(), [at](const Rail&amp; rail) { return rail.low.x == rail.high.x &amp;&amp; rail.low.x > at.x &amp;&amp; at.y >= rail.low.y &amp;&amp; at.y &lt; rail.high.y; }) % 2 == 1;
}

inline float areaOf(const Corners&amp; corners)
{
	float twice = 0;
	for (std::size_t i = 0; i &lt; corners.size(); ++i)
	{
		const sf::Vector2f next = corners[(i + 1) % corners.size()];
		twice += corners[i].x * next.y - next.x * corners[i].y;
	}
	return twice / 2;
}

// Where the middle of a thing is in a field.
inline sf::Vector2f placeIn(const Field&amp; field, const Thing&amp; thing)
{
	return thing.position + thing.size / 2.0f - field.position - sf::Vector2f{ 0.5f, 0.5f };
}

// How a field looks now: what is claimed, what is open, its lines and those that are
// being drawn in it.
inline void paint(Field&amp; field, std::initializer_list&lt;const Rider*&gt; drawers)
{
	field.patches.clear();
	field.patches.push_back({ {}, field.size, field.claimedColor });

	// the open part, a band for each stretch down it with no corner
	std::vector&lt;float&gt; downs;
	for (const sf::Vector2f corner : field.open) { downs.push_back(corner.y); }
	std::sort(downs.begin(), downs.end());
	for (std::size_t i = 0; i + 1 &lt; downs.size(); ++i)
	{
		if (downs[i] == downs[i + 1]) { continue; }
		const std::vector&lt;float&gt; crossed = crossings(field.open, (downs[i] + downs[i + 1]) / 2);
		for (std::size_t from = 0; from + 1 &lt; crossed.size(); from += 2)
		{
			field.patches.push_back({ { crossed[from], downs[i] }, { crossed[from + 1] - crossed[from], downs[i + 1] - downs[i] }, field.color });
		}
	}

	const auto draw = [&amp;field](const Rail&amp; rail, sf::Color color) { field.patches.push_back({ rail.low, rail.high - rail.low + sf::Vector2f{ 1, 1 }, color }); };
	for (const Rail&amp; rail : field.rails) { draw(rail, field.linesColor); }
	for (const Rider* rider : drawers)
	{
		for (const Rail&amp; rail : drawnBy(*rider)) { draw(rail, field.drawingColor); }
</xsl:text>
      <xsl:if test="$fuses">
        <xsl:text>
		// as much of it as has burnt, and a spark at the end of that
		float left = rider->burnt;
		for (std::size_t i = 0; i &lt; rider->line.size() &amp;&amp; left > 0; ++i)
		{
			const sf::Vector2f from = rider->line[i];
			const sf::Vector2f to = i + 1 &lt; rider->line.size() ? rider->line[i + 1] : rider->lineEnd;
			const float length = farApart(from, to);
			if (length == 0) { continue; }
			const sf::Vector2f head = rounded(from + (to - from) * (std::min(left, length) / length));
			draw(railBetween(from, head), field.fuseColor);
			left -= length;
			if (left > 0) { continue; }
			for (const sf::Vector2f out : { sf::Vector2f{ 2, 0 }, sf::Vector2f{ 0, 2 } }) { draw(railBetween(head - out, head + out), field.fuseColor); }
		}
</xsl:text>
      </xsl:if>
      <xsl:text>	}
}

inline void layRails(Field&amp; field)
{
	field.rails = edgeOf(field.open);
	for (const Corners&amp; part : field.parts)
	{
		for (const Rail&amp; rail : edgeOf(part)) { field.rails.push_back(rail); }
	}
}

// All of a field open, as at first.
inline void layOut(Field&amp; field)
{
	const sf::Vector2f far = field.size - sf::Vector2f{ 1, 1 };
	field.open = { { 0, 0 }, { far.x, 0 }, far, { 0, far.y } };
	field.parts.clear();
	field.claimed = 0;
	layRails(field);
	paint(field, {});
}

inline void stopDrawing(Rider&amp; rider)
{
	rider.line.clear();
	rider.drawing = 0;
	rider.owed = 0;
</xsl:text>
      <xsl:if test="$fuses">&#9;rider.burnt = 0;&#10;&#9;rider.fused = 0;&#10;</xsl:if>
      <xsl:text>}

// As before it was told anything.
inline void standStill(Rider&amp; rider)
{
	stopDrawing(rider);
	rider.going.reset();
	rider.corner.reset();
	rider.wants.clear();
</xsl:text>
      <xsl:if test="$line-goers">&#9;rider.speed = 0;&#10;</xsl:if>
      <xsl:text>}

// It is to be at a place on the lines when the frame is over, having gone so far that
// way last.
inline void sendTo(Rider&amp; rider, const Field&amp; field, sf::Vector2f at, Side way, float far, float elapsed)
{
	const sf::Vector2f along = toward(way) * far;
	rider.position = field.position + sf::Vector2f{ 0.5f, 0.5f } + at - rider.size / 2.0f - along;
	rider.velocity = along / elapsed;
</xsl:text>
      <xsl:if test="$line-riders/heading">&#9;if (far > 0) { turnTo(rider, along); }&#10;</xsl:if>
      <xsl:text>}

// The corners passed going round a part, clockwise, from one place on its edge to
// another.
inline Corners cornersBetween(const Corners&amp; corners, sf::Vector2f from, sf::Vector2f to)
{
	const std::size_t count = corners.size();
	const std::vector&lt;Rail&gt; edge = edgeOf(corners);
	const auto sideWith = [&amp;](sf::Vector2f at) // a corner is on the side that starts there
	{
		std::size_t side = 0;
		while (!isOn(edge[side], at) || corners[(side + 1) % count] == at) { ++side; }
		return side;
	};
	const std::size_t first = sideWith(from);
	const std::size_t last = sideWith(to);
	std::size_t passed = (last + count - first) % count;
	if (passed == 0 &amp;&amp; farApart(corners[last], to) &lt; farApart(corners[first], from)) { passed = count; }
	Corners between;
	for (std::size_t i = 1; i &lt;= passed; ++i) { between.push_back(corners[(first + i) % count]); }
	return between;
}

// With no corner in the middle of a straight line.
inline Corners straightened(Corners corners)
{
	for (std::size_t i = 0; i &lt; corners.size();)
	{
		const sf::Vector2f before = corners[(i + corners.size() - 1) % corners.size()];
		const sf::Vector2f after = corners[(i + 1) % corners.size()];
		const bool spare = (before.x == corners[i].x &amp;&amp; corners[i].x == after.x) || (before.y == corners[i].y &amp;&amp; corners[i].y == after.y);
		if (spare)
		{
			corners.erase(corners.begin() + static_cast&lt;std::ptrdiff_t&gt;(i));
			i = 0;
		}
		else { ++i; }
	}
	return corners;
}

// A line drawn from edge to edge cuts the open part in two: the side with more of what
// is loose stays open, or else the larger, and the other is claimed.
inline void closeLine(Rider&amp; rider, Field&amp; field, sf::Vector2f end, std::initializer_list&lt;const Thing*&gt; loose)
{
	const sf::Vector2f start = rider.line.front();
	Corners one{ start };
	Corners other{ end };
	for (const sf::Vector2f corner : cornersBetween(field.open, start, end)) { one.push_back(corner); }
	for (const sf::Vector2f corner : cornersBetween(field.open, end, start)) { other.push_back(corner); }
	one.push_back(end);
	other.push_back(start);
	one.insert(one.end(), rider.line.rbegin(), rider.line.rend() - 1);
	other.insert(other.end(), rider.line.begin() + 1, rider.line.end());
	one = straightened(one);
	other = straightened(other);

	const auto holding = [&amp;](const Corners&amp; part) { return std::count_if(loose.begin(), loose.end(), [&amp;](const Thing* thing) { return isInside(part, placeIn(field, *thing)); }); };
	const auto inOne = holding(one);
	const auto inOther = holding(other);
	const bool keepsOne = inOne != inOther ? inOne > inOther : areaOf(one) >= areaOf(other);
	field.open = keepsOne ? one : other;
	field.parts.push_back(keepsOne ? other : one);
	layRails(field);
	const float whole = (field.size.x - 1) * (field.size.y - 1);
	field.claimed = static_cast&lt;int&gt;((whole - areaOf(field.open)) / whole * 100 + 0.0001f);
	stopDrawing(rider);
}
</xsl:text>
      <xsl:if test="$fuses">
        <xsl:text>
// Standing still it burns along the line, from the start of it to who draws it.
inline void burnFuse(Rider&amp; rider, float elapsed)
{
	float length = 0;
	for (const Rail&amp; rail : drawnBy(rider)) { length += farApart(rail.low, rail.high); }
	rider.burnt = std::min(rider.burnt + rider.fuse * elapsed, length);
	if (rider.burnt == length) { rider.fused = 1; }
}
</xsl:text>
      </xsl:if>
      <xsl:text>
// Out drawing: a pixel at a time the way a key is held, never straight back and never
// onto its own line. At the edge of the open part the line is closed, and it says so.
inline bool drawOn(Rider&amp; rider, Field&amp; field, std::initializer_list&lt;const Thing*&gt; loose, float elapsed)
{
	const Side before = *rider.going;
	std::optional&lt;Side&gt; way;
	if (rider.wants[before] > 0) { way = before; }
	for (const Side each : allWays)
	{
		if (!way &amp;&amp; each != opposite(before) &amp;&amp; rider.wants[each] > 0) { way = each; }
	}
	if (!way)
	{
		rider.owed = 0;
</xsl:text>
      <xsl:if test="$fuses">&#9;&#9;if (rider.fused == 0) { burnFuse(rider, elapsed); }&#10;</xsl:if>
      <xsl:text>		sendTo(rider, field, rider.lineEnd, before, 0, elapsed);
		return false;
	}
	if (*way != before)
	{
		if (rider.line.back() != rider.lineEnd) { rider.line.push_back(rider.lineEnd); }
		rider.going = way;
	}

	rider.owed += rider.wants[*way] * elapsed;
	float far = 0;
</xsl:text>
      <xsl:if test="$fuses">&#9;bool stuck = false;&#10;</xsl:if>
      <xsl:text>	for (; rider.owed >= 1; rider.owed -= 1)
	{
		const sf::Vector2f next = rider.lineEnd + toward(*way);
		if (isOnAny(drawnBy(rider), next))
		{
			rider.owed = 0;
</xsl:text>
      <xsl:if test="$fuses">&#9;&#9;&#9;stuck = far == 0;&#10;</xsl:if>
      <xsl:text>			break;
		}
		far += 1;
		if (isOnAny(edgeOf(field.open), next))
		{
			closeLine(rider, field, next, loose);
			sendTo(rider, field, next, *way, far, elapsed);
			return true;
		}
		rider.lineEnd = next;
	}
</xsl:text>
      <xsl:if test="$fuses">
        <xsl:text>	if (rider.fused == 0)
	{
		if (stuck) { burnFuse(rider, elapsed); }
		else { rider.burnt = 0; }
	}
</xsl:text>
      </xsl:if>
      <xsl:text>	sendTo(rider, field, rider.lineEnd, *way, far, elapsed);
	return false;
}

// Along a line the way a key is held, straight on where lines meet, as far as it goes;
// or, held on from there, off it into the open part, drawing. Whether it closed the
// line it drew.
inline bool rideByKeys(Rider&amp; rider, Field&amp; field, std::initializer_list&lt;const Thing*&gt; loose, float elapsed)
{
	const sf::Vector2f middle = placeIn(field, rider);
	if (rider.drawing == 1)
	{
		// unless something else has moved it
		if (farApart(middle, rider.lineEnd) &lt;= 1.5f) { return drawOn(rider, field, loose, elapsed); }
		stopDrawing(rider);
	}
	const sf::Vector2f here = nearestOn(field.rails, middle);
	if (rider.corner &amp;&amp; rider.wants[*rider.corner] == 0) { rider.corner.reset(); }

	for (const Side way : allWays)
	{
		if (rider.wants[way] == 0 || !goesOn(field.rails, here, way)) { continue; }
		sf::Vector2f at = here;
		float left = 0;
		for (const auto&amp; [side, speed] : rider.wants) { left = std::max(left, speed * elapsed); }
		float far = 0;
		while (left > 0 &amp;&amp; goesOn(field.rails, at, way))
		{
			const float next = toNextEnd(field.rails, at, way);
			const bool there = next - left &lt;= 0.02f; // many small steps add up to a little under the way
			const float step = there ? next : left;
			at += toward(way) * step;
			if (there) { at = rounded(at); }
			far += step;
			left -= step;
		}
		// it stops at a corner until the key is let go
		rider.corner = goesOn(field.rails, at, way) ? std::nullopt : std::optional(way);
		sendTo(rider, field, at, way, far, elapsed);
		return false;
	}

	const sf::Vector2f from = rounded(here);
	for (const Side way : allWays)
	{
		const sf::Vector2f ahead = from + toward(way) * 0.5f;
		if (rider.wants[way] == 0 || rider.corner == way || !isOnAny(field.rails, from) || isOnAny(field.rails, ahead) || !isInside(field.open, ahead)) { continue; }
		rider.line = { from };
		rider.lineEnd = from;
		rider.drawing = 1;
		rider.going = way;
		rider.owed = 0;
		return drawOn(rider, field, loose, elapsed);
	}
	sendTo(rider, field, here, Side::Top, 0, elapsed);
	return false;
}
</xsl:text>
      <xsl:if test="$line-goers"><xsl:call-template name="field-goers" /></xsl:if>
      <xsl:text>
// What is loose in a field is put back off each line of the open part's edge that it is
// on: the sides of it that met one, at most one across and one down.
inline std::vector&lt;Side&gt; keptIn(const Field&amp; field, Thing&amp; thing)
{
	std::vector&lt;Side&gt; met;
	const sf::Vector2f middle = placeIn(field, thing);
	if (middle.x &lt; -0.5f || middle.y &lt; -0.5f || middle.x > field.size.x || middle.y > field.size.y) { return met; }
	bool across = false;
	bool down = false;
	for (const Rail&amp; rail : edgeOf(field.open))
	{
		const sf::Vector2f low = field.position + rail.low;
		const sf::Vector2f high = field.position + rail.high + sf::Vector2f{ 1, 1 };
		if (thing.position.x >= high.x || thing.position.x + thing.size.x &lt;= low.x || thing.position.y >= high.y || thing.position.y + thing.size.y &lt;= low.y) { continue; }
		if (rail.low.x == rail.high.x)
		{
			const bool right = middle.x > rail.low.x || (middle.x == rail.low.x &amp;&amp; thing.velocity.x &lt;= 0);
			thing.position.x = right ? high.x : low.x - thing.size.x;
			if (!across) { met.push_back(right ? Side::Left : Side::Right); }
			across = true;
		}
		else
		{
			const bool below = middle.y > rail.low.y || (middle.y == rail.low.y &amp;&amp; thing.velocity.y &lt;= 0);
			thing.position.y = below ? high.y : low.y - thing.size.y;
			if (!down) { met.push_back(below ? Side::Top : Side::Bottom); }
			down = true;
		}
	}
	return met;
}

// Whether a thing touches the line a rider is drawing.
inline bool isOnLineOf(const Rider&amp; rider, const Field&amp; field, const Thing&amp; thing)
{
	const std::vector&lt;Rail&gt; line = drawnBy(rider);
	const sf::Vector2f at = thing.position - field.position;
	return std::any_of(line.begin(), line.end(), [&amp;](const Rail&amp; rail)
	{
		return at.x &lt; rail.high.x + 1 &amp;&amp; at.x + thing.size.x > rail.low.x &amp;&amp; at.y &lt; rail.high.y + 1 &amp;&amp; at.y + thing.size.y > rail.low.y;
	});
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="field-goers">
    <xsl:if test="$line-hunters">
      <xsl:text>
inline void hunt(Rider&amp; rider, float speed, const Thing&amp; quarry)
{
	rider.speed = speed;
	rider.quarry = &amp;quarry;
}

// How many pixels along the lines it is to a place from every pixel of a field, row by
// row; -1 where no line is.
inline std::vector&lt;int&gt; pixelsTo(const Field&amp; field, sf::Vector2f to)
{
	const std::size_t across = static_cast&lt;std::size_t&gt;(field.size.x);
	const auto placeOf = [across](sf::Vector2f at) { return static_cast&lt;std::size_t&gt;(at.y) * across + static_cast&lt;std::size_t&gt;(at.x); };
	std::vector&lt;int&gt; pixels(across * static_cast&lt;std::size_t&gt;(field.size.y), -1);
	std::vector&lt;sf::Vector2f&gt; reached{ rounded(nearestOn(field.rails, to)) };
	pixels[placeOf(reached.front())] = 0;
	for (std::size_t i = 0; i &lt; reached.size(); ++i)
	{
		const sf::Vector2f at = reached[i];
		for (const Side way : allWays)
		{
			if (!goesOn(field.rails, at, way)) { continue; }
			const sf::Vector2f next = at + toward(way);
			if (pixels[placeOf(next)] >= 0) { continue; }
			pixels[placeOf(next)] = pixels[placeOf(at)] + 1;
			reached.push_back(next);
		}
	}
	return pixels;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$line-wanderers">
      <xsl:text>
inline void wander(Rider&amp; rider, float speed)
{
	rider.speed = speed;
</xsl:text><xsl:if test="$line-hunters">&#9;rider.quarry = nullptr;&#10;</xsl:if><xsl:text>}
</xsl:text>
    </xsl:if>
    <xsl:text>
// Its way from a place on the lines, back where it came from only when there is no other.
inline Side chooseLine(const Rider&amp; rider, const Field&amp; field, sf::Vector2f at</xsl:text><xsl:if test="$line-wanderers">, <xsl:call-template name="random-type" />&amp; random</xsl:if><xsl:text>)
{
	std::vector&lt;Side&gt; ways;
	for (const Side way : allWays)
	{
		if (goesOn(field.rails, at, way) &amp;&amp; !(rider.going &amp;&amp; way == opposite(*rider.going))) { ways.push_back(way); }
	}
	if (ways.empty()) { return rider.going ? opposite(*rider.going) : Side::Top; }
</xsl:text>
    <xsl:variable name="in"><xsl:if test="$line-wanderers">&#9;</xsl:if></xsl:variable>
    <xsl:if test="$line-wanderers">
      <xsl:text>	</xsl:text><xsl:if test="$line-hunters">if (!rider.quarry) { </xsl:if><xsl:text>return ways[std::uniform_int_distribution&lt;std::size_t&gt;(0, ways.size() - 1)(random)];</xsl:text><xsl:if test="$line-hunters"> }</xsl:if><xsl:text>
</xsl:text>
    </xsl:if>
    <xsl:if test="$line-hunters">
      <xsl:text>	const std::vector&lt;int&gt; pixels = pixelsTo(field, placeIn(field, *rider.quarry));
	const auto pixelsBy = [&amp;](Side way)
	{
		const sf::Vector2f next = rounded(at) + toward(way);
		return pixels[static_cast&lt;std::size_t&gt;(next.y) * static_cast&lt;std::size_t&gt;(field.size.x) + static_cast&lt;std::size_t&gt;(next.x)];
	};
	return *std::min_element(ways.begin(), ways.end(), [&amp;](Side one, Side other) { return pixelsBy(one) &lt; pixelsBy(other); });
</xsl:text>
    </xsl:if>
    <xsl:text>}

// On its way by itself, choosing where lines end or meet.
inline void rideOn(Rider&amp; rider, const Field&amp; field, float elapsed</xsl:text><xsl:if test="$line-wanderers">, <xsl:call-template name="random-type" />&amp; random</xsl:if><xsl:text>)
{
	sf::Vector2f at = nearestOn(field.rails, placeIn(field, rider));
	if (rider.speed > 0 &amp;&amp; (!rider.going || !goesOn(field.rails, at, *rider.going)))
	{
		rider.going.reset();
		rider.going = chooseLine(rider, field, at</xsl:text><xsl:if test="$line-wanderers">, random</xsl:if><xsl:text>);
	}
	float left = rider.speed * elapsed;
	float far = 0;
	while (left > 0)
	{
		const float next = toNextEnd(field.rails, at, *rider.going);
		if (next - left > 0.02f)
		{
			at += toward(*rider.going) * left;
			far = left;
			break;
		}
		at = rounded(at + toward(*rider.going) * next);
		left -= next;
		rider.going = chooseLine(rider, field, at</xsl:text><xsl:if test="$line-wanderers">, random</xsl:if><xsl:text>);
	}
	sendTo(rider, field, at, rider.going.value_or(Side::Top), far, elapsed);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
