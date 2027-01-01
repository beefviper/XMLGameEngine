<?xml version="1.0" encoding="UTF-8"?>
<!-- friction.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What is pulled does not bounce for ever on what stops it: a slow touch is the end of
     its bouncing. With <friction> it also rubs along a surface, and comes to lie still
     where its pull cannot slide it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/friction" mode="knows"><xsl:if test="ancestor::map">of what is in a map</xsl:if></xsl:template>

  <xsl:variable name="rubbing" select="$kinds[friction][not(body)]" />
  <!-- what is pulled, and bounces off or knocks others -->
  <xsl:variable name="settling" select="$accelerating[not(ancestor::map)][(. | ancestor::group)/collisions//collision[not(@edge)]//*[self::bounce or self::knock] or //knock and (. | ancestor::group)/mass]" />

  <xsl:template name="friction-types">
    <xsl:if test="$rubbing">
      <xsl:text>
struct Thing;

// What a thing with friction lies on, as that was when it settled there.
struct Support
{
	const Thing* thing = nullptr;
	sf::Vector2f position;
</xsl:text>
      <xsl:if test="$headings">&#9;float heading = 0;&#10;</xsl:if>
      <xsl:text>};
struct Rest
{
	bool lying = false; // still, and not pulled, until it or what it lies on moves
	sf::Vector2f at;
	std::array&lt;Support, 2&gt; on;

	Support last; // the last it settled on, which way out of it was, and how long ago
	sf::Vector2f out;
	float ago = 1;
};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="friction-fields">
    <xsl:if test="$rubbing">&#9;float friction = 0; // what it loses along a surface, a share of how hard it meets it&#10;&#9;Rest rest;&#10;</xsl:if>
  </xsl:template>

  <!-- after touches -->
  <xsl:template name="friction-verbs">
    <xsl:if test="$settling">
// How slowly something pulled has to meet what is that way out of to settle on it: as
// fast as its pull into it makes it in four sixtieths of a second.
inline float settlingSpeed(const Thing&amp; thing, sf::Vector2f out) { return std::max(0.0f, -along(thing.acceleration, out)) * 4 / 60; }
</xsl:if><xsl:if test="$rubbing">
// Whether it still lies where it came to rest, on what is still there.
inline bool lies(Thing&amp; thing)
{
	const auto same = [](const Support&amp; on)
	{
		return !on.thing || (<xsl:if test="$dying">on.thing->visible &amp;&amp; </xsl:if>on.thing->position == on.position<xsl:if test="$headings"> &amp;&amp; on.thing->heading == on.heading</xsl:if><xsl:if test="$swinging"> &amp;&amp; on.thing->spin == 0</xsl:if>);
	};
	Rest&amp; rest = thing.rest;
	rest.lying = rest.lying &amp;&amp; thing.velocity == sf::Vector2f{} &amp;&amp; thing.position == rest.at &amp;&amp; std::all_of(rest.on.begin(), rest.on.end(), same);
	return rest.lying;
}

// After it met what is that way out of, coming at `before`: slowed along it by its
// friction, and if it settles there and its pull cannot slide it, or wedges it between
// two, it lies still.
inline void rub(Thing&amp; thing, const Thing&amp; other, sf::Vector2f out, sf::Vector2f otherSpeed, sf::Vector2f before)
{
	if (thing.friction &lt;= 0) { return; }
	const float came = along(before - otherSpeed, out);
	sf::Vector2f now = thing.velocity - otherSpeed;
	const sf::Vector2f slide = now - out * along(now, out);
	const float sliding = std::hypot(slide.x, slide.y);
	const float met = along(now, out) - came;
	if (sliding > 0 &amp;&amp; met > 0) { now -= slide * (std::min(sliding, thing.friction * met) / sliding); }
	thing.velocity = otherSpeed + now;

	const float settling = settlingSpeed(thing, out);
	if (-came >= settling) { return; }
	const Support support{ &amp;other, other.position<xsl:if test="$headings">, other.heading</xsl:if> };
	const Rest was = thing.rest;
	thing.rest.last = support;
	thing.rest.out = out;
	thing.rest.ago = 0;
	const float into = -along(thing.acceleration, out);
	if (<xsl:if test="$swinging">other.spin != 0 || </xsl:if>otherSpeed != sf::Vector2f{} || std::hypot(now.x, now.y) >= settling || into &lt;= 0) { return; }

	const sf::Vector2f down = thing.acceleration + out * into;
	const bool slides = std::hypot(down.x, down.y) > thing.friction * into;
	if (slides)
	{
		// between that and what it settled on a moment ago, and pulled in between
		const auto turned = [](sf::Vector2f one, sf::Vector2f two) { return one.x * two.y - one.y * two.x; };
		const sf::Vector2f up = -thing.acceleration;
		const bool another = was.ago &lt; 0.034f &amp;&amp; along(was.out, out) &lt; 0.95f;
		if (!another || along(up, was.out) &lt;= 0 || turned(was.out, up) * turned(up, out) &lt;= 0) { return; }
	}
	thing.rest.on = { support, slides ? was.last : Support{} };
	thing.rest.at = thing.position;
	thing.rest.lying = true;
	thing.velocity = {};
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
