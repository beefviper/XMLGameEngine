<?xml version="1.0" encoding="UTF-8"?>
<!-- sight.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- <sight>: how wide and how far a thing sees, past none of those of its <past>
     classes, and that drawn beneath it. Whether another is in it is asked where it
     is seen: inSight(dog, fox) && sees(dog, &fox, { &bale1, &bale2 }). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="watchers" select="$kinds[sight]" />
  <xsl:variable name="glowing" select="$watchers[sight/color]" />
  <!-- those a sight that is drawn, or looks by tiles, ends at -->
  <xsl:variable name="hiding" select="$kinds[ancestor-or-self::*/@class = ($glowing/sight | $sights-looking)/past/@class]" />

  <xsl:template match="object/sight | group/sight" mode="knows">
    <xsl:choose>
      <xsl:when test="not(../heading)">of what has no heading</xsl:when>
      <xsl:when test="count(past) != count($watchers[1]/sight/past) or past[not(@class = $watchers[1]/sight/past/@class)]">that others are in the way of than of another</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="sight/angle | sight/reach | sight/color" mode="knows" />
  <xsl:template match="sight/past | noise/past" mode="knows">
    <xsl:choose>
      <xsl:when test="not(@class = $in-sight/@class)">past what is not there</xsl:when>
      <xsl:when test="$in-sight[columns or rows] and $in-sight[not(columns or rows)]">past rows of things and others</xsl:when>
      <xsl:when test="parent::noise and $in-sight[columns or rows][@class = current()/../past/@class][2]">past more than one group of rows</xsl:when>
      <xsl:when test="$in-sight[.//sprite/circle or collisions/type or ancestor::map]">past what is no box</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="variables/variable[@name = 'angle' or @name = 'reach']" mode="knows" priority="5"><xsl:if test="ancestor::*/sight">named as a number of its own</xsl:if></xsl:template>

  <xsl:template name="sight-fields">
    <xsl:if test="$watchers">&#9;float angle = 0; // how wide it sees, in degrees&#10;&#9;float reach = 0; // and how far&#10;</xsl:if>
    <xsl:if test="$glowing">&#9;std::optional&lt;sf::Color&gt; glow; // what it sees, drawn in that&#10;</xsl:if>
    <xsl:if test="$hiding">&#9;bool hides = false; // what is behind it is not seen&#10;</xsl:if>
    <xsl:call-template name="looking-fields" />
  </xsl:template>
  <xsl:template name="sight-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | parent::group[current()/self::member])/sight/color"><xsl:value-of select="concat($indent, $thing, '.glow = ')" /><xsl:apply-templates select="." mode="color" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    <xsl:call-template name="looking-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:if test="count((self::object | self::group | self::member/parent::group) | $hiding) = count($hiding)"><xsl:value-of select="concat($indent, $thing, '.hides = true;&#10;')" /></xsl:if>
  </xsl:template>
  <xsl:template name="sight-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | parent::group[current()/self::member])/sight">
      <xsl:value-of select="concat($indent, $thing, '.angle = ')" /><xsl:choose><xsl:when test="angle"><xsl:apply-templates select="angle" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when><xsl:otherwise>360</xsl:otherwise></xsl:choose><xsl:text>;&#10;</xsl:text>
      <xsl:value-of select="concat($indent, $thing, '.reach = ')" /><xsl:choose><xsl:when test="reach"><xsl:apply-templates select="reach" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when><xsl:otherwise>std::hypot(windowWidth, windowHeight)</xsl:otherwise></xsl:choose><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="(. | parent::group[current()/self::member])/*[count(. | $tiles-looking) = count($tiles-looking)][tile]">
      <xsl:value-of select="concat($indent, $thing, '.', substring('lookshine', 1 + 4 * boolean(self::light), 4 + boolean(self::light)), 'Tile = ')" /><xsl:apply-templates select="tile" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="(. | parent::group[current()/self::member])[count(. | $minded) = count($minded)]"><xsl:value-of select="concat($indent, $thing, '.mind = {};&#10;')" /></xsl:if>
  </xsl:template>

  <!-- of what sees, and of a <seen> or <sees>: $by, the kind it is -->
  <xsl:template name="seen-by">
    <xsl:param name="by" />
    <xsl:param name="one" />
    <xsl:param name="to" />
    <xsl:variable name="sight" select="($by | $by/self::member/parent::group)/sight" />
    <xsl:variable name="other"><xsl:value-of select="substring(concat('*', $to), 1, 200 * not(starts-with($to, '&amp;')))" /><xsl:value-of select="substring($to, 2, 200 * starts-with($to, '&amp;'))" /></xsl:variable>
    <xsl:variable name="all"><xsl:choose><xsl:when test="$screens">things()</xsl:when><xsl:otherwise>things</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:choose>
    <xsl:when test="$sight[count(. | $sights-looking) = count($sights-looking)]"><xsl:value-of select="concat('seesBy', substring('TilesJumps', 1 + 5 * ($sight/@method = 'steps'), 5), '(', $one, ', ', $other, ', ', $all, ')')" /></xsl:when>
    <xsl:otherwise>
    <xsl:if test="$sight"><xsl:value-of select="concat('inSight(', $one, ', ', substring(concat('*', $to), 1, 200 * not(starts-with($to, '&amp;'))), substring($to, 2, 200 * starts-with($to, '&amp;')), ')')" /></xsl:if>
    <xsl:for-each select="$sight[past]"><xsl:text> &amp;&amp; </xsl:text><xsl:call-template name="sees-past"><xsl:with-param name="one" select="$one" /><xsl:with-param name="to" select="$to" /></xsl:call-template></xsl:for-each>
    </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$sight and past"> &amp;&amp; </xsl:if>
    <xsl:if test="past"><xsl:call-template name="sees-past"><xsl:with-param name="one" select="$one" /><xsl:with-param name="to" select="$to" /></xsl:call-template></xsl:if>
  </xsl:template>

  <!-- <condition object="fox"><seen />: one thing, seen by the one whose rule it is -->
  <xsl:template match="condition/seen" mode="knows" priority="2">
    <xsl:variable name="by" select="ancestor::*[self::object or self::group][1][not(current()/@object)] | $objects[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="../@object and not($objects[not(ancestor::map)]/@name = ../@object) or ../@*[name() != 'object'] or not(../@object) and not(@object and ancestor::*[self::object or self::group])">of what is no one thing</xsl:when>
      <xsl:when test="not($by) or @class or @who and @who != 'self'">by what is no one thing</xsl:when>
      <xsl:when test="not(past or ($by | $by/self::member/parent::group)/sight)">with nothing in the way</xsl:when>
      <xsl:when test="past[not(@class = $in-sight/@class)]">past what is not there</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="seen" mode="test">
    <xsl:param name="thing" />
    <xsl:variable name="by" select="$objects[@name = current()/@object]" />
    <xsl:call-template name="seen-by">
      <xsl:with-param name="by" select="$by | ancestor::*[self::object or self::group][1][not($by)]" />
      <xsl:with-param name="one"><xsl:choose><xsl:when test="$by"><xsl:apply-templates select="$by" mode="field" /></xsl:when><xsl:otherwise><xsl:value-of select="$thing" /></xsl:otherwise></xsl:choose></xsl:with-param>
      <xsl:with-param name="to"><xsl:text>&amp;</xsl:text><xsl:choose><xsl:when test="../@object"><xsl:apply-templates select="$objects[@name = current()/../@object]" mode="field" /></xsl:when><xsl:otherwise><xsl:value-of select="$thing" /></xsl:otherwise></xsl:choose></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="sight" mode="verb">
    <xsl:if test="//seen or //sees">
// Whether another is near enough to be seen, and no further to a side than half of
// how wide that is.
inline bool inSight(const Thing&amp; one, <xsl:choose><xsl:when test="$sights-looking">sf::Vector2f way)
{
</xsl:when><xsl:otherwise>const Thing&amp; other)
{
	if (!one.visible || !other.visible) { return false; }
	const sf::Vector2f way = towards(one, other);
</xsl:otherwise></xsl:choose>	const float apart = <xsl:call-template name="how-long" />;
	if (apart &gt; one.reach) { return false; }
	const float aside = std::remainder(<xsl:choose><xsl:when test="$tabled">degreesOf(directionOver(way))</xsl:when><xsl:otherwise>std::atan2(way.x, -way.y) * 180 / std::numbers::pi_v&lt;float&gt;</xsl:otherwise></xsl:choose> - one.heading, 360.0f);
	return apart == 0 || std::abs(aside) &lt;= one.angle / 2;
}
<xsl:if test="$sights-looking">inline bool inSight(const Thing&amp; one, const Thing&amp; other)
{
	return one.visible &amp;&amp; other.visible &amp;&amp; inSight(one, towards(one, other));
}
</xsl:if><xsl:if test="$sights-looking[@method != 'steps']">
// Whether one sees a tile: its middle is in its sight, and nothing is between.
inline bool seesTile(const Thing&amp; one, const Outlook&amp; outlook, sf::Vector2i there)
{
	return outlook.here == there || (inSight(one, outlook.middleOf(there) - one.position - one.size / 2.0f) &amp;&amp; isTileClear(outlook, there));
}

inline bool seesByTiles(const Thing&amp; one, const Thing&amp; other, const std::vector&lt;Thing*&gt;&amp; things)
{
	if (!one.visible || !other.visible) { return false; }
	const Outlook outlook = outlookOf(one, things, &amp;Thing::hides, one.looks, one.lookTile, one.reach);
	const sf::Vector2i there = outlook.tileOf(other.position + other.size / 2.0f);
	return outlook.has(outlook.here) &amp;&amp; outlook.has(there) &amp;&amp; seesTile(one, outlook, there);
}
</xsl:if><xsl:if test="$sights-looking[@method = 'steps']">
inline bool seesByJumps(const Thing&amp; one, const Thing&amp; other, const std::vector&lt;Thing*&gt;&amp; things)
{
	return inSight(one, other) &amp;&amp; isClearByJumps(one, towards(one, other), other, things, &amp;Thing::hides);
}
</xsl:if></xsl:if>
    <xsl:if test="not(//sees or //seen) and past"><xsl:call-template name="sees-verb" /></xsl:if>
  </xsl:template>

  <!-- in main.cpp -->
  <xsl:template match="sight" mode="window-prototype"><xsl:if test="$glowing"><xsl:value-of select="concat('void drawSight(', $canvas-given, ', const Thing&amp; thing, const std::vector&lt;Thing*&gt;&amp; things);&#10;')" /></xsl:if></xsl:template>
  <xsl:template match="sight" mode="window">
    <xsl:if test="$glowing">
      <xsl:if test="$hiding">
// How much of a line that way from there is free, as far as a thing that hides
// what is behind it.
float freeUntil(sf::Vector2f from, sf::Vector2f way, const Thing&amp; thing)
{
	float in = 0;
	float out = 1;
	for (const auto axis : { &amp;sf::Vector2f::x, &amp;sf::Vector2f::y })
	{
		const float to = thing.position.*axis - from.*axis;
		const float past = to + thing.size.*axis;
		if (way.*axis == 0)
		{
			if (to &gt;= 0 || past &lt;= 0) { return 1; }
			continue;
		}
		in = std::max(in, std::min(to / way.*axis, past / way.*axis));
		out = std::min(out, std::max(to / way.*axis, past / way.*axis));
	}
	return in &lt; out ? in : 1;
}
</xsl:if>
      <xsl:text>
// What a thing sees, beneath it: lines side by side from its middle</xsl:text><xsl:if test="$hiding">, each as long as
// what is in the way leaves it</xsl:if><xsl:text>.
void drawSight(</xsl:text><xsl:value-of select="$canvas-given" /><xsl:text>, const Thing&amp; thing, const std::vector&lt;Thing*&gt;&amp;</xsl:text><xsl:if test="$hiding"> things</xsl:if><xsl:text>)
{
	sf::Color color = *thing.glow;
	color.a = 72;
</xsl:text><xsl:call-template name="tiles-drawn" /><xsl:text>	const sf::Vector2f from = thing.position + thing.size / 2.0f;
	const float reach = std::min(thing.reach, windowWidth + windowHeight);
	const int lines = std::max(2, static_cast&lt;int&gt;(thing.angle * std::numbers::pi_v&lt;float&gt; / 180 * reach / 1.5f));
	sf::VertexArray cone(sf::PrimitiveType::TriangleFan);
	cone.append({ from, color });
	for (int line = 0; line &lt;= lines; ++line)
	{
		const sf::Vector2f way = </xsl:text><xsl:choose><xsl:when test="$tabled">sf::Vector2f{ 0, -1 }.rotatedBy(sf::degrees(</xsl:when><xsl:otherwise>ahead(</xsl:otherwise></xsl:choose><xsl:text>thing.heading + thing.angle * (static_cast&lt;float&gt;(line) / static_cast&lt;float&gt;(lines) - 0.5f)</xsl:text><xsl:if test="$tabled">)</xsl:if><xsl:text>) * reach;
</xsl:text><xsl:choose><xsl:when test="$hiding"><xsl:text>		float free = 1;
		for (const Thing* other : things)
		{
			if (other-&gt;visible &amp;&amp; other-&gt;hides &amp;&amp; other != &amp;thing) { free = std::min(free, freeUntil(from, way, *other)); }
		}
		cone.append({ from + way * free, color });
</xsl:text></xsl:when><xsl:otherwise>&#9;&#9;cone.append({ from + way, color });&#10;</xsl:otherwise></xsl:choose><xsl:text>	}
	</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(cone);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
