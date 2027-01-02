<?xml version="1.0" encoding="UTF-8"?>
<!-- particles.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <particles>: sparks, smoke and rain, thrown by a <burst> or given by a <stream>.
     Each kind is a constant, and particles.h and particles.cpp have how they fly. They
     are drawn beside the thing they came from and read by nothing. Each flies for
     itself, or with method="table" a burst is one record. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="particles" select="/game/particles/particle[@name = (//burst | $kinds/stream)/@particle]" />
  <xsl:variable name="by-table" select="/game/particles/@method = 'table'" />
  <xsl:variable name="streams" select="$kinds/stream" />
  <xsl:variable name="in-pieces" select="$particles[pieces]" />
  <!-- what can fly apart -->
  <xsl:variable name="breaking" select="$kinds[ancestor-or-self::*/@name = //burst[@particle = $in-pieces/@name]/@object or ancestor-or-self::*[self::object or self::group][.//burst[not(@object)][@particle = $in-pieces/@name]]]" />

  <xsl:template match="game/particles" mode="knows">
    <xsl:choose>
      <xsl:when test="$drawn-by">beside a screen method=</xsl:when>
      <xsl:when test="$viewed">beside a view of a map</xsl:when>
      <xsl:when test="$breaking//sprite/*[not(self::rectangle or self::circle or self::bitmap or self::animation)] or $breaking//sprite/bitmap[line or polygon or key('picture', @from)[line or polygon]]">in pieces of what is no rectangle, circle or picture in letters</xsl:when>
      <xsl:when test="$streams/@particle = $in-pieces/@name">in pieces, in a stream</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="particle/count" mode="knows" priority="9" />
  <xsl:template match="particle//*[not(*)]" mode="knows" priority="4"><xsl:if test="$objects[string(@name)][starts-with(normalize-space(current()), concat(@name, '.'))]">a number that changes</xsl:if></xsl:template>
  <xsl:template match="particles/@method | particles/particle | particle/@name | particle/@class | particle/count | particle/life | particle/speed | particle/spread | particle/acceleration | particle/acceleration/x | particle/acceleration/y
      | particle/drag | particle/color | particle/size | particle/opacity | particle/pieces | particle/most | particle//random | particle//random/min | particle//random/max" mode="knows" priority="2" />
  <xsl:template match="particle/sprite" mode="knows"><xsl:if test="not(bitmap) or bitmap[line or polygon or key('picture', @from)[line or polygon]]">of no picture in letters</xsl:if></xsl:template>
  <xsl:template match="stream/@particle | stream/across | stream/under | burst/@particle | burst/across | burst/under" mode="knows" priority="1" />
  <xsl:template match="object/stream | group/stream | burst" mode="knows" priority="2">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1] | $kinds[ancestor-or-self::*/@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="self::burst and not(@object or ancestor::objects)">by nothing that is there</xsl:when>
      <xsl:when test="/game/particles/particle[@name = current()/@particle]/spread and $its[facing][count(. | $lookers) != count($lookers)]">over some of the ways round, of what only faces one</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="burst/@object" mode="knows"><xsl:if test="not($kinds[ancestor-or-self::*/@name = current()] or $objects[@name = current()])">of what is not there</xsl:if></xsl:template>

  <!-- What a thing gives: in verbs.h, and as it is made and starts -->
  <xsl:template name="stream-types">
    <xsl:if test="$streams">
// What a thing gives all the while it is there.
struct Giving
{
	const struct ParticleKind* kind = nullptr;
	bool across = false; // from all along it, not its middle
	bool under = false; // and drawn under it
	std::optional&lt;sf::Vector2f&gt; from; // where the thing was a frame ago
	float owed = 0; // the part of one that is not due yet
};
</xsl:if>
  </xsl:template>
  <xsl:template name="stream-fields">
    <xsl:if test="$streams">&#9;float stream = 0; // how many particles it gives, a second&#10;&#9;Giving gives;&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="stream-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | ancestor::group)/stream">
      <xsl:value-of select="concat($indent, $thing, '.gives.kind = &amp;')" /><xsl:apply-templates select="/game/particles/particle[@name = current()/@particle]" mode="called" /><xsl:text>;&#10;</xsl:text>
      <xsl:if test="across"><xsl:value-of select="concat($indent, $thing, '.gives.across = true;&#10;')" /></xsl:if>
      <xsl:if test="under"><xsl:value-of select="concat($indent, $thing, '.gives.under = true;&#10;')" /></xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="stream-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | ancestor::group)/stream">
      <xsl:value-of select="concat($indent, $thing, '.stream = ')" /><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- flying.burst(particles::spark, log, { .across = true }); -->
  <xsl:template match="burst" mode="statement" priority="1">
    <xsl:param name="thing" />
    <xsl:variable name="thrown"><xsl:text>flying.burst(</xsl:text><xsl:apply-templates select="/game/particles/particle[@name = current()/@particle]" mode="called" /><xsl:text>, </xsl:text></xsl:variable>
    <xsl:variable name="ends">
      <xsl:if test="across or under"><xsl:value-of select="concat(', { ', substring('.across = true', 1, 14 * boolean(across)), substring(', ', 1, 2 * boolean(across and under)), substring('.under = true', 1, 13 * boolean(under)), ' }')" /></xsl:if>
      <xsl:text>);</xsl:text>
    </xsl:variable>
    <xsl:variable name="one" select="$objects[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="not(@object)"><xsl:value-of select="concat($thrown, $thing, $ends)" /></xsl:when>
      <xsl:when test="$one">
        <xsl:variable name="name"><xsl:apply-templates select="$one" mode="field" /></xsl:variable>
        <xsl:value-of select="concat('if (', $name, '.visible) { ', $thrown, $name, $ends, ' }')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$kinds[ancestor-or-self::*/@name = current()/@object]">
          <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
          <xsl:variable name="listed-so" select="columns or rows or @copies or parent::map" />
          <xsl:variable name="each" select="concat(substring('*', 1, 1 * not($listed-so)), 'each')" />
          <xsl:apply-templates select="." mode="loop"><xsl:with-param name="called" select="'each'" /><xsl:with-param name="end" select="' '" /></xsl:apply-templates>
          <xsl:value-of select="concat('{ if (each', substring('.', 1, 1 * $listed-so), substring('->', 1, 2 * not($listed-so)), 'visible) { ', $thrown, $each, $ends, ' } }')" />
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- particles::spark -->
  <xsl:template match="particle" mode="called"><xsl:text>particles::</xsl:text><xsl:call-template name="cpp-name" /></xsl:template>

  <!-- { 0.4f, 0.9f }: a number, or each particle's own between two -->
  <xsl:template match="*" mode="own-number">
    <xsl:value-of select="concat('&#9;&#9;&#9;.', name(), ' = { ')" />
    <xsl:apply-templates select="self::*[not(random)] | random/min" mode="value" />
    <xsl:if test="random"><xsl:text>, </xsl:text><xsl:apply-templates select="random/max" mode="value" /></xsl:if>
    <xsl:text> },&#10;</xsl:text>
  </xsl:template>
  <xsl:template name="own-list">
    <xsl:param name="name" />
    <xsl:param name="of" />
    <xsl:value-of select="concat('&#9;&#9;&#9;.', $name, ' = { ')" />
    <xsl:for-each select="$of">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:choose><xsl:when test="self::color"><xsl:apply-templates select="." mode="color" /></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="value" /></xsl:otherwise></xsl:choose>
    </xsl:for-each>
    <xsl:text> },&#10;</xsl:text>
  </xsl:template>

  <!-- in the game's header -->
  <xsl:template name="particle-constants">
    <xsl:if test="$particles">
      <xsl:text>
	// Sparks, smoke and rain: what is drawn and never touched, so that the game goes the
	// same without. Two numbers: each draws its own between them.
	namespace particles
	{
</xsl:text>
      <xsl:for-each select="$particles">
        <xsl:text>&#9;&#9;inline const ParticleKind </xsl:text><xsl:call-template name="cpp-name" /><xsl:text>{&#10;</xsl:text>
        <xsl:apply-templates select="count" mode="own-number" />
        <xsl:apply-templates select="life" mode="own-number" />
        <xsl:apply-templates select="speed" mode="own-number" />
        <xsl:for-each select="spread | drag"><xsl:sort select="name()" order="descending" /><xsl:if test="self::spread"><xsl:text>&#9;&#9;&#9;.spread = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:if></xsl:for-each>
        <xsl:if test="acceleration"><xsl:text>&#9;&#9;&#9;.acceleration = </xsl:text><xsl:call-template name="pair"><xsl:with-param name="part" select="'acceleration'" /></xsl:call-template><xsl:text>,&#10;</xsl:text></xsl:if>
        <xsl:for-each select="drag"><xsl:text>&#9;&#9;&#9;.drag = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
        <xsl:if test="color"><xsl:call-template name="own-list"><xsl:with-param name="name" select="'colors'" /><xsl:with-param name="of" select="color" /></xsl:call-template></xsl:if>
        <xsl:if test="size"><xsl:call-template name="own-list"><xsl:with-param name="name" select="'sizes'" /><xsl:with-param name="of" select="size" /></xsl:call-template></xsl:if>
        <xsl:if test="not(size)">
          <xsl:for-each select="pieces"><xsl:text>&#9;&#9;&#9;.sizes = { </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text> },&#10;</xsl:text></xsl:for-each>
          <xsl:for-each select="sprite/bitmap"><xsl:variable name="picture"><xsl:apply-templates select="." mode="called" /></xsl:variable><xsl:value-of select="concat('&#9;&#9;&#9;.sizes = { widthOf(', $picture, ') },&#10;')" /></xsl:for-each>
        </xsl:if>
        <xsl:if test="opacity"><xsl:call-template name="own-list"><xsl:with-param name="name" select="'opacities'" /><xsl:with-param name="of" select="opacity" /></xsl:call-template></xsl:if>
        <xsl:for-each select="sprite/bitmap"><xsl:text>&#9;&#9;&#9;.picture = &amp;</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
        <xsl:for-each select="pieces"><xsl:text>&#9;&#9;&#9;.pieces = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
        <xsl:if test="most"><xsl:value-of select="concat('&#9;&#9;&#9;.most = ', normalize-space(most), ',&#10;')" /></xsl:if>
        <xsl:if test="$darknesses/bright/@class = @class">&#9;&#9;&#9;.bright = true,&#10;</xsl:if>
        <xsl:text>&#9;&#9;};&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- and in the game -->
  <xsl:variable name="over-others" select="$states[shows/show/@state]" />
  <xsl:template name="particles-member">
    <xsl:if test="$particles">&#9;&#9;Particles flying;&#10;<xsl:if test="$screens">&#9;&#9;bool isSeen(const Cloud&amp; those) const; // whether the place it was made in is drawn&#10;</xsl:if></xsl:if>
  </xsl:template>
  <xsl:template name="particles-names">
    <xsl:if test="$particles">
      <xsl:text>&#9;&#9;std::span&lt;Thing* const&gt; moving() const;&#10;&#9;&#9;void ageParticles(float elapsed);&#10;</xsl:text>
      <xsl:if test="$streams">&#9;&#9;void runStreams(float elapsed);&#10;</xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="particles-age"><xsl:if test="$particles">&#9;&#9;ageParticles(elapsed);&#10;</xsl:if></xsl:template>
  <xsl:template name="streams-go"><xsl:if test="$streams">&#9;&#9;runStreams(elapsed);&#10;</xsl:if></xsl:template>
  <xsl:template name="particles-gone"><xsl:if test="$particles">&#9;&#9;flying.clear();&#10;</xsl:if></xsl:template>

  <xsl:template name="particles-functions">
    <xsl:if test="$particles">
      <xsl:text>
	// The things that are played now</xsl:text><xsl:if test="$over-others">, without those only shown under them</xsl:if><xsl:text>.
	std::span&lt;Thing* const&gt; Game::moving() const
	{
</xsl:text>
      <xsl:for-each select="$over-others">
        <xsl:variable name="list"><xsl:apply-templates select="." mode="list" /></xsl:variable>
        <xsl:text>&#9;&#9;if (screen() == </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:value-of select="concat(') { return std::span(', $list, ').subspan(')" />
        <xsl:apply-templates select="$states[@name = current()/shows/show/@state][last()]" mode="list" /><xsl:text>.size()); }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;return things', substring('()', 1, 2 * boolean($screens)), ';&#10;&#9;}&#10;')" />
      <xsl:choose>
        <xsl:when test="$screens">
          <xsl:text>
	// They move while what they came from is played, or the place it was in, and wait
	// while another screen is put over that.
	void Game::ageParticles(float elapsed)
	{
		flying.screen = static_cast&lt;int&gt;(screen());
		flying.goOn(elapsed, [&amp;](const Cloud&amp; those)
		{
			const auto isIts = [&amp;](const Thing* thing) { return thing == those.thing; };
			if (those.screen == flying.screen || std::ranges::any_of(moving(), isIts)) { return Fate::Moves; }
			const auto isWhere = [&amp;](Screen under) { return static_cast&lt;int&gt;(under) == those.screen; };
			return std::ranges::any_of(screens, isWhere) ? Fate::Waits : Fate::Goes;
		});
	}

	bool Game::isSeen(const Cloud&amp; those) const
	{
		const auto isWhere = [&amp;](Screen shown) { return static_cast&lt;int&gt;(shown) == those.screen; };
</xsl:text>
          <xsl:for-each select="$over-others">
            <xsl:text>&#9;&#9;if (screen() == </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>) { return isWhere(screen())</xsl:text>
            <xsl:for-each select="$states[@name = current()/shows/show/@state]"><xsl:text> || isWhere(</xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>)</xsl:text></xsl:for-each>
            <xsl:text>; }&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>		return isWhere(screen());
	}
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:text>
	void Game::ageParticles(float elapsed)
	{
		flying.goOn(elapsed, [](const Cloud&amp;) { return Fate::Moves; });
	}
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$streams">
        <xsl:text>
	// What a thing gives all the while it is there.
	void Game::runStreams(float elapsed)
	{
		for (Thing* thing : moving())
		{
			if (!thing->gives.kind) { continue; }
			if (thing->visible) { flying.give(*thing, elapsed); }
			else { thing->gives.from.reset(); }
		}
	}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- particles.h -->
  <xsl:template name="particles-header">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'particles.h'" /></xsl:call-template>
    <xsl:text>//
// What is drawn and never touched: sparks, smoke and rain.

#pragma once

#include "verbs.h"

#include &lt;...&gt;

// A number, or each particle's own between two.
struct Between
{
	float low = 0;
	float high = low;
};

</xsl:text>
    <xsl:if test="$particles/sprite"><xsl:text>inline float widthOf(const Picture&amp; picture)
{
	return static_cast&lt;float&gt;(picture.rows.front().size()) * picture.scale;
}

</xsl:text></xsl:if>
    <xsl:text>// One kind of particle.
struct ParticleKind
{
	Between count{ 1 }; // in a burst
	Between life{ 1 };
	Between speed{};
	float spread = 360; // over how many degrees, round the way its thing is turned
	sf::Vector2f acceleration{};
	float drag = 0; // the seconds in which half its speed goes
	std::vector&lt;sf::Color&gt; colors{}; // one after another through its life; white without any
	std::vector&lt;float&gt; sizes{ 3 }; // gliding from each to the next
	std::vector&lt;float&gt; opacities{ 1 };
</xsl:text>
    <xsl:if test="$particles/sprite">&#9;const Picture* picture = nullptr; // drawn as that when it has one&#10;</xsl:if>
    <xsl:if test="$in-pieces">&#9;float pieces = 0; // its thing itself, cut into squares that wide&#10;</xsl:if>
    <xsl:text>	std::size_t most = 500; // at once
</xsl:text>
    <xsl:if test="$particles[@class = $darknesses/bright/@class]">&#9;bool bright = false; // no dark falls on it&#10;</xsl:if>
    <xsl:text>};

</xsl:text>
    <xsl:choose>
      <xsl:when test="$by-table"><xsl:text>// One of them, or a whole burst: where each of that is follows from its number.
struct Dot
{
	sf::Vector2f from;
	sf::Vector2f velocity; // of one
	float age = 0;
	std::optional&lt;sf::Color&gt; color; // a piece's own
	std::size_t many = 0; // of a burst
	std::size_t first = 0; // the number its first has
	sf::Vector2f room; // they start within
	float heading = 0;
};
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>// One of them: where it started, and how.
struct Dot
{
	sf::Vector2f from;
	sf::Vector2f velocity;
	float life = 1;
	float age = 0;
	std::optional&lt;sf::Color&gt; color; // a piece's own
};
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>
// Those of one kind, from one thing.
struct Cloud
{
	const ParticleKind* kind = nullptr;
	const Thing* thing = nullptr; // none when that is gone
	bool under = false;
</xsl:text>
    <xsl:if test="$screens">&#9;int screen = 0; // the one it was made on&#10;</xsl:if>
    <xsl:text>	std::vector&lt;Dot&gt; dots; // the oldest first
};

// One as it is drawn now.
struct Speck
{
	sf::Vector2f middle;
	float size = 0;
	sf::Color color;
};

enum class Fate { Moves, Waits, Goes };

// From all along its thing, and not from its middle; drawn under it, and not over it.
struct Thrown
{
	bool across = false;
	bool under = false;
};

class Particles
{
public:
</xsl:text>
    <xsl:if test="//burst">&#9;void burst(const ParticleKind&amp; kind, const Thing&amp; thing, Thrown how = {});&#10;</xsl:if>
    <xsl:if test="$streams">&#9;void give(Thing&amp; thing, float elapsed);&#10;</xsl:if>
    <xsl:text>	void goOn(float elapsed, const std::function&lt;Fate(const Cloud&amp;)&gt;&amp; fateOf);
	void forget(const Thing&amp; thing); // it goes, and what came from it stays
	void clear() { clouds.clear(); }

	std::size_t howMany(const ParticleKind&amp; kind) const;
	const std::vector&lt;Cloud&gt;&amp; all() const { return clouds; }
</xsl:text>
    <xsl:if test="$screens">&#9;int screen = 0; // the one that is played&#10;</xsl:if>
    <xsl:text>
private:
	std::vector&lt;Dot&gt;&amp; cloudOf(const ParticleKind&amp; kind, const Thing&amp; thing, bool under, std::size_t coming);
	void throwSome(const ParticleKind&amp; kind, const Thing&amp; thing, sf::Vector2f place, std::size_t count, Thrown how);
</xsl:text>
    <xsl:if test="$in-pieces">&#9;void breakUp(const ParticleKind&amp; kind, const Thing&amp; thing, bool under);&#10;</xsl:if>
    <xsl:if test="not($by-table)">&#9;float within(Between numbers);&#10;</xsl:if>
    <xsl:text>
	std::vector&lt;Cloud&gt; clouds;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$by-table">&#9;std::size_t given = 0; // one at a time, each the next of sixteen ways&#10;</xsl:when>
      <xsl:otherwise>&#9;std::mt19937 random{ std::random_device{}() }; // not the game's, which goes the same without these&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>};

// A cloud's particles where they are by now.
std::vector&lt;Speck&gt; specksOf(const Cloud&amp; cloud);
</xsl:text>
  </xsl:template>

  <!-- particles.cpp -->
  <xsl:template name="particles-file">
    <xsl:variable name="raised"><xsl:if test="$flying or $arcs"> - sf::Vector2f{ 0, thing.altitude }</xsl:if></xsl:variable>
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'particles.cpp'" /></xsl:call-template>
    <xsl:text>
#include "particles.h"

#include &lt;...&gt;

static sf::Vector2f wayOf(float degrees)
{
	const float angle = degrees * std::numbers::pi_v&lt;float&gt; / 180;
	return { std::sin(angle), -std::cos(angle) };
}

// The way a thing is turned or looks, in degrees clockwise from up.
static float facedBy(const Thing&amp;</xsl:text><xsl:if test="$headings or $lookers"> thing</xsl:if><xsl:text>)
{
</xsl:text>
    <xsl:if test="$lookers">&#9;if (thing.facing != sf::Vector2f{}) { return std::atan2(thing.facing.x, -thing.facing.y) * 180 / std::numbers::pi_v&lt;float&gt;; }&#10;</xsl:if>
    <xsl:value-of select="concat('&#9;return ', substring('thing.heading', 1, 13 * boolean($headings)), substring('0', 1, 1 * not($headings)), ';&#10;}&#10;')" />
    <xsl:if test="not($by-table)"><xsl:text>
float Particles::within(Between numbers)
{
	return std::uniform_real_distribution&lt;float&gt;(numbers.low, numbers.high)(random);
}
</xsl:text></xsl:if>
    <xsl:if test="$by-table"><xsl:text>
static std::size_t howManyIn(const Dot&amp; dot)
{
	return std::max&lt;std::size_t&gt;(1, dot.many);
}
</xsl:text></xsl:if>
    <xsl:text>
std::size_t Particles::howMany(const ParticleKind&amp; kind) const
{
	std::size_t many = 0;
	for (const Cloud&amp; cloud : clouds)
	{
		if (cloud.kind != &amp;kind) { continue; }
</xsl:text>
    <xsl:choose>
      <xsl:when test="$by-table">&#9;&#9;for (const Dot&amp; dot : cloud.dots) { many += howManyIn(dot); }&#10;</xsl:when>
      <xsl:otherwise>&#9;&#9;many += cloud.dots.size();&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>	}
	return many;
}

// Where those go that this thing makes now, and room among them: past the most, the
// oldest go.
std::vector&lt;Dot&gt;&amp; Particles::cloudOf(const ParticleKind&amp; kind, const Thing&amp; thing, bool under, std::size_t coming)
{
	const std::size_t many = howMany(kind) + coming;
	for (std::size_t over = many - std::min(many, kind.most); over &gt; 0;)
	{
		Cloud* oldest = nullptr;
		for (Cloud&amp; cloud : clouds)
		{
			if (cloud.kind != &amp;kind || cloud.dots.empty()) { continue; }
			if (!oldest || cloud.dots.front().age &gt; oldest-&gt;dots.front().age) { oldest = &amp;cloud; }
		}
		if (!oldest) { break; }
</xsl:text>
    <xsl:choose>
      <xsl:when test="$by-table"><xsl:text>		Dot&amp; first = oldest-&gt;dots.front();
		const std::size_t gone = std::min(over, howManyIn(first));
		if (gone == howManyIn(first)) { oldest-&gt;dots.erase(oldest-&gt;dots.begin()); }
		else { first.many -= gone; }
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>		// all at once that came at once
		const auto&amp; dots = oldest-&gt;dots;
		const auto younger = std::ranges::find_if(dots, [&amp;](const Dot&amp; dot) { return dot.age &lt; dots.front().age; });
		const std::size_t gone = std::min(over, static_cast&lt;std::size_t&gt;(younger - dots.begin()));
		oldest-&gt;dots.erase(dots.begin(), dots.begin() + static_cast&lt;std::ptrdiff_t&gt;(gone));
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="here-too"><xsl:if test="$screens"> &amp;&amp; cloud.screen == screen</xsl:if></xsl:variable>
    <xsl:text>		over -= gone;
	}
	const auto found = std::ranges::find_if(clouds, [&amp;](const Cloud&amp; cloud) { return cloud.kind == &amp;kind &amp;&amp; cloud.thing == &amp;thing &amp;&amp; cloud.under == under</xsl:text><xsl:value-of select="$here-too" /><xsl:text>; });
	if (found != clouds.end()) { return found-&gt;dots; }
	return clouds.emplace_back(Cloud{ &amp;kind, &amp;thing, under, </xsl:text><xsl:if test="$screens">screen, </xsl:if><xsl:text>{} }).dots;
}
</xsl:text>
    <xsl:choose>
      <xsl:when test="$by-table">
        <xsl:text>
// A burst is one record, whatever it throws. What comes one at a time goes the next of
// the sixteen ways.
void Particles::throwSome(const ParticleKind&amp; kind, const Thing&amp; thing, sf::Vector2f place, std::size_t count, Thrown how)
{
	count = std::min(count, kind.most);
	if (count == 0) { return; }
	const sf::Vector2f room = how.across ? thing.size : sf::Vector2f{};
	Dot burst;
	burst.from = place</xsl:text><xsl:value-of select="$raised" /><xsl:text> + (thing.size - room) / 2.0f;
	burst.many = count;
	burst.first = count == 1 ? given : 0;
	burst.room = room;
	burst.heading = facedBy(thing);
	given += count;
	cloudOf(kind, thing, how.under, count).push_back(burst);
}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>
void Particles::throwSome(const ParticleKind&amp; kind, const Thing&amp; thing, sf::Vector2f place, std::size_t count, Thrown how)
{
	count = std::min(count, kind.most);
	if (count == 0) { return; }
	std::vector&lt;Dot&gt;&amp; dots = cloudOf(kind, thing, how.under, count);
	for (std::size_t i = 0; i &lt; count; ++i)
	{
		const sf::Vector2f along = how.across ? sf::Vector2f{ within({ 0, 1 }), within({ 0, 1 }) } : sf::Vector2f{ 0.5f, 0.5f };
		const sf::Vector2f way = wayOf(facedBy(thing) + within({ -0.5f, 0.5f }) * kind.spread);
		dots.push_back({ place</xsl:text><xsl:value-of select="$raised" /><xsl:text> + thing.size.componentWiseMul(along), way * within(kind.speed), within(kind.life), 0, std::nullopt });
	}
}
</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="//burst">
      <xsl:text>
void Particles::burst(const ParticleKind&amp; kind, const Thing&amp; thing, Thrown how)
{
</xsl:text>
      <xsl:if test="$in-pieces"><xsl:text>	if (kind.pieces &gt; 0)
	{
		breakUp(kind, thing, how.under);
		return;
	}
</xsl:text></xsl:if>
      <xsl:value-of select="concat('&#9;throwSome(kind, thing, thing.position, static_cast&lt;std::size_t&gt;(std::max(0.0f, std::round(', substring('kind.count.high', 1, 15 * $by-table), substring('within(kind.count)', 1, 18 * not($by-table)), '))), how);&#10;}&#10;')" />
    </xsl:if>
    <xsl:if test="$in-pieces"><xsl:call-template name="break-up"><xsl:with-param name="raised" select="$raised" /></xsl:call-template></xsl:if>
    <xsl:if test="$streams">
      <xsl:text>
// So many a second, each from where the thing was when that was due.
void Particles::give(Thing&amp; thing, float elapsed)
{
	Giving&amp; gives = thing.gives;
	if (!gives.from) { gives.owed = 0; }
	const sf::Vector2f from = gives.from.value_or(thing.position);
	const float coming = std::max(0.0f, thing.stream) * elapsed;
	const float before = gives.owed;
	gives.owed += std::min(coming, static_cast&lt;float&gt;(gives.kind-&gt;most));
	for (float due = 1; gives.owed &gt;= 1; ++due, --gives.owed)
	{
		const float share = coming &gt; 0 ? std::clamp((due - before) / coming, 0.0f, 1.0f) : 1.0f;
		throwSome(*gives.kind, thing, from + (thing.position - from) * share, 1, { gives.across, gives.under });
	}
	gives.from = thing.position;
}
</xsl:text>
    </xsl:if>
    <xsl:text>
void Particles::goOn(float elapsed, const std::function&lt;Fate(const Cloud&amp;)&gt;&amp; fateOf)
{
	std::erase_if(clouds, [&amp;](Cloud&amp; cloud)
	{
		const Fate fate = fateOf(cloud);
		if (fate != Fate::Moves) { return fate == Fate::Goes; }
		for (Dot&amp; dot : cloud.dots) { dot.age += elapsed; }
		std::erase_if(cloud.dots, [&amp;](const Dot&amp; dot) { return dot.age &gt;= </xsl:text><xsl:value-of select="concat(substring('cloud.kind-&gt;life.high', 1, 21 * $by-table), substring('dot.life', 1, 8 * not($by-table)))" /><xsl:text>; });
		return cloud.dots.empty();
	});
}

void Particles::forget(const Thing&amp; thing)
{
	for (Cloud&amp; cloud : clouds)
	{
		if (cloud.thing == &amp;thing) { cloud.thing = nullptr; }
	}
}

// The number a list goes through evenly, a share of the way.
static float along(const std::vector&lt;float&gt;&amp; numbers, float share)
{
	const float place = share * static_cast&lt;float&gt;(numbers.size() - 1);
	const std::size_t from = std::min(static_cast&lt;std::size_t&gt;(place), numbers.size() - 1);
	const std::size_t to = std::min(from + 1, numbers.size() - 1);
	return numbers[from] + (numbers[to] - numbers[from]) * (place - static_cast&lt;float&gt;(from));
}

// Where one is by now, worked out from where it started.
static sf::Vector2f wentTo(const ParticleKind&amp; kind, sf::Vector2f from, sf::Vector2f velocity, float age)
{
	if (kind.drag &gt; 0)
	{
		const float loss = std::numbers::ln2_v&lt;float&gt; / kind.drag;
		const float gone = (1 - std::exp(-loss * age)) / loss;
		return from + velocity * gone + kind.acceleration * (age - gone) / loss;
	}
	return from + velocity * age + kind.acceleration * age * age / 2.0f;
}

std::vector&lt;Speck&gt; specksOf(const Cloud&amp; cloud)
{
	const ParticleKind&amp; kind = *cloud.kind;
	std::vector&lt;Speck&gt; specks;
	for (const Dot&amp; dot : cloud.dots)
	{
		const float share = dot.age / </xsl:text><xsl:value-of select="concat(substring('kind.life.high', 1, 14 * $by-table), substring('dot.life', 1, 8 * not($by-table)))" /><xsl:text>;
		sf::Color color = dot.color.value_or(sf::Color::White);
		if (!kind.colors.empty()) { color = kind.colors[std::min(static_cast&lt;std::size_t&gt;(share * static_cast&lt;float&gt;(kind.colors.size())), kind.colors.size() - 1)]; }
		color.a = static_cast&lt;std::uint8_t&gt;(static_cast&lt;float&gt;(color.a) * std::clamp(along(kind.opacities, share), 0.0f, 1.0f) + 0.5f);
		const float size = along(kind.sizes, share);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$by-table">
        <xsl:text>		if (dot.many == 0)
		{
			specks.push_back({ wentTo(kind, dot.from, dot.velocity, dot.age), size, color });
			continue;
		}

		// sixteen ways round, or over its spread, the first sixteen the slowest
		const std::size_t rings = std::max&lt;std::size_t&gt;(1, (static_cast&lt;std::size_t&gt;(std::round(kind.count.high)) + 15) / 16);
		for (std::size_t number = dot.first; number &lt; dot.first + dot.many; ++number)
		{
			const auto turn = static_cast&lt;float&gt;(number % 16);
			const sf::Vector2f way = wayOf(kind.spread &gt;= 360 ? turn * 360 / 16 : dot.heading - kind.spread / 2 + kind.spread * turn / 15);
			const float ring = static_cast&lt;float&gt;(number / 16 % rings + 1) / static_cast&lt;float&gt;(rings);
			const float speed = kind.speed.low + (kind.speed.high - kind.speed.low) * ring;
			const auto place = static_cast&lt;float&gt;(number);
			const sf::Vector2f in{ std::fmod(place * 0.618034f, 1.0f), std::fmod(place * 0.754878f, 1.0f) };
			specks.push_back({ wentTo(kind, dot.from + dot.room.componentWiseMul(in), way * speed, dot.age), size, color });
		}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>&#9;&#9;specks.push_back({ wentTo(kind, dot.from, dot.velocity, dot.age), size, color });&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>	}
	return specks;
}
</xsl:text>
  </xsl:template>

  <!-- A thing's own picture, cut up. -->
  <xsl:template name="break-up">
    <xsl:param name="raised" />
    <xsl:variable name="pictured" select="$breaking//sprite/bitmap | $breaking//sprite/animation" />
    <xsl:text>
// The color of a thing there, counted from its corner; none where it is clear.
static std::optional&lt;sf::Color&gt; colorIn(const Thing&amp; thing, sf::Vector2f at)
{
</xsl:text>
    <xsl:if test="$pictured">
      <xsl:text>	if (const Picture* picture = thing.picture)
	{
</xsl:text>
      <xsl:if test="$headings"><xsl:text>		if (thing.heading != 0)
		{
			const sf::Vector2f own = sf::Vector2f(sf::Vector2(picture->rows.front().size(), picture->rows.size())) * picture->scale;
			at = (at - thing.size / 2.0f).rotatedBy(sf::degrees(-thing.heading)) + own / 2.0f;
		}
</xsl:text></xsl:if>
      <xsl:if test="$mirrors">&#9;&#9;if (thing.mirror == thing.toward) { at.x = thing.size.x - at.x; }&#10;</xsl:if>
      <xsl:text>		const sf::Vector2f square{ std::floor(at.x / picture->scale), std::floor(at.y / picture->scale) };
		if (square.x &lt; 0 || square.y &lt; 0 || static_cast&lt;std::size_t&gt;(square.y) &gt;= picture->rows.size()) { return std::nullopt; }
		const std::string&amp; row = picture->rows[static_cast&lt;std::size_t&gt;(square.y)];
		if (static_cast&lt;std::size_t&gt;(square.x) &gt;= row.size()) { return std::nullopt; }
		const char letter = row[static_cast&lt;std::size_t&gt;(square.x)];
</xsl:text>
      <xsl:if test="$palettes"><xsl:text>		if (thing.wears)
		{
			if (const auto worn = thing.wears->find(letter); worn != thing.wears->end()) { return worn->second; }
		}
</xsl:text></xsl:if>
      <xsl:text>		const auto color = picture->colors.find(letter);
		return color == picture->colors.end() ? std::nullopt : std::optional(color->second);
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$breaking//sprite/circle">&#9;if (thing.round &amp;&amp; (at - thing.size / 2.0f).length() &gt; thing.size.x / 2) { return std::nullopt; }&#10;</xsl:if>
    <xsl:text>	return thing.color;
}

// The thing itself flies apart: its picture is cut into squares, each of the
// color in its middle, which go away from the middle of it.
void Particles::breakUp(const ParticleKind&amp; kind, const Thing&amp; thing, bool under)
{
	std::vector&lt;Dot&gt; pieces;
	const sf::Vector2f middle = thing.size / 2.0f;
	const float side = kind.pieces;
	const auto across = static_cast&lt;int&gt;(std::ceil(thing.size.x / side));
	const auto down = static_cast&lt;int&gt;(std::ceil(thing.size.y / side));
	for (int i = 0; i &lt; across * down &amp;&amp; pieces.size() &lt; kind.most; ++i)
	{
		const sf::Vector2f at = sf::Vector2f(sf::Vector2i{ i % across, i / across }) * side + sf::Vector2f{ side, side } / 2.0f;
		const auto color = colorIn(thing, { std::min(at.x, thing.size.x - 0.5f), std::min(at.y, thing.size.y - 0.5f) });
		if (!color) { continue; }
		const sf::Vector2f off = at - middle;
		const float degrees = std::atan2(off.x, -off.y) * 180 / std::numbers::pi_v&lt;float&gt;;
		Dot&amp; piece = pieces.emplace_back();
		piece.from = thing.position</xsl:text><xsl:value-of select="$raised" /><xsl:text> + at;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$by-table">&#9;&#9;piece.velocity = wayOf(std::round(degrees * 16 / 360) * 360 / 16) * kind.speed.high;&#10;</xsl:when>
      <xsl:otherwise>&#9;&#9;piece.velocity = wayOf(degrees) * within(kind.speed);&#10;&#9;&#9;piece.life = within(kind.life);&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>		piece.color = color;
	}
	if (pieces.empty()) { return; }
	std::ranges::copy(pieces, std::back_inserter(cloudOf(kind, thing, under, pieces.size())));
}
</xsl:text>
  </xsl:template>

  <!-- in main.cpp -->
  <xsl:template name="particles-prototype"><xsl:if test="$particles">void drawCloud(sf::RenderWindow&amp; window, const Cloud&amp; cloud);&#10;</xsl:if></xsl:template>
  <!-- those of a thing under it or over it; of none, those whose thing is gone -->
  <xsl:template name="particles-beside">
    <xsl:param name="indent" />
    <xsl:param name="under" />
    <xsl:if test="$particles"><xsl:value-of select="concat($indent, 'drawBeside(thing, ', $under, ');&#10;')" /></xsl:if>
  </xsl:template>
  <xsl:template name="draw-beside">
    <xsl:param name="indent" />
    <xsl:param name="if" select="''" />
    <xsl:if test="$particles">
      <xsl:value-of select="concat($indent, 'const auto drawBeside = [&amp;](const Thing* thing, bool under)&#10;', $indent, '{&#10;')" />
      <xsl:value-of select="concat($indent, '&#9;for (const Cloud&amp; cloud : game.flying.all())&#10;', $indent, '&#9;{&#10;')" />
      <xsl:value-of select="concat($indent, '&#9;&#9;if (cloud.thing == thing &amp;&amp; cloud.under == under', $if, ') { drawCloud(window, cloud); }&#10;', $indent, '&#9;}&#10;', $indent, '};&#10;')" />
    </xsl:if>
  </xsl:template>
  <xsl:template name="draw-strays">
    <xsl:param name="indent" />
    <xsl:param name="if" select="''" />
    <xsl:if test="$particles">
      <xsl:variable name="drawn" select="concat('game.things', substring('()', 1, 2 * boolean($screens)))" />
      <xsl:value-of select="concat($indent, '// and those whose thing is gone&#10;', $indent, 'for (const Cloud&amp; cloud : game.flying.all())&#10;', $indent, '{&#10;')" />
      <xsl:value-of select="concat($indent, '&#9;if (', substring('game.isSeen(cloud) &amp;&amp; ', 1, 23 * boolean($screens)), 'std::ranges::find(', $drawn, ', cloud.thing) == ', $drawn, '.end()', $if, ') { drawCloud(window, cloud); }&#10;', $indent, '}&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- each line a tab further in -->
  <xsl:template name="further-in">
    <xsl:param name="text" />
    <xsl:if test="contains($text, '&#10;')">
      <xsl:value-of select="concat('&#9;', substring-before($text, '&#10;'), '&#10;')" />
      <xsl:call-template name="further-in"><xsl:with-param name="text" select="substring-after($text, '&#10;')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template name="particles-window">
    <xsl:if test="$particles">
      <xsl:text>
void drawCloud(sf::RenderWindow&amp; window, const Cloud&amp; cloud)
{
</xsl:text>
      <xsl:if test="$particles/sprite">
        <xsl:text>	if (cloud.kind->picture)
	{
		sf::Sprite sprite(painted(*cloud.kind->picture</xsl:text><xsl:if test="$palettes">, nullptr</xsl:if><xsl:text>));
		const sf::Vector2f size = sprite.getLocalBounds().size;
		sprite.setOrigin(size / 2.0f);
		for (const Speck&amp; speck : specksOf(cloud))
		{
			const float scale = speck.size / size.x;
			sprite.setScale({ scale, scale });
			sprite.setColor(sf::Color(255, 255, 255, speck.color.a));
			const sf::Vector2f half = size * scale / 2.0f;
			sprite.setPosition(sf::Vector2f{ std::round(speck.middle.x - half.x), std::round(speck.middle.y - half.y) } + half);
			window.draw(sprite);
		}
		return;
	}
</xsl:text>
      </xsl:if>
      <xsl:text>	sf::VertexArray squares(sf::PrimitiveType::Triangles);
	for (const Speck&amp; speck : specksOf(cloud))
	{
		const sf::Vector2f corner{ std::round(speck.middle.x - speck.size / 2), std::round(speck.middle.y - speck.size / 2) };
		const float side = std::max(1.0f, std::round(speck.size));
		for (const sf::Vector2f to : { sf::Vector2f{ 0, 0 }, { side, 0 }, { 0, side }, { side, 0 }, { 0, side }, { side, side } })
		{
			squares.append({ corner + to, speck.color, {} });
		}
	}
	window.draw(squares);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
