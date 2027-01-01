<?xml version="1.0" encoding="UTF-8"?>
<!-- follow.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <follow path="outer">: a thing goes along a path, its steps one after the other,
     and stops at the end of it. What a step has one do is an action of who goes it
     (prepare.xsl), told by the number of the step. <shift> moves a group and the
     places its things go home to. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:key name="sent" match="follow[@object]" use="@object" />
  <xsl:variable name="followers" select="$kinds[(. | ancestor::group)/*[self::timers or self::actions or self::collisions]//follow[not(@object)] or key('sent', @name) or key('sent', ancestor::group/@name)]" />
  <!-- the ways that begin somewhere, wait, bend, lead home or have things to do -->
  <xsl:variable name="routes" select="/game/paths/path[@name = //follow/@path][start or @way or step/bend or step/stand or home or again] | /game/paths[//follow/*]/path[@name = //follow/@path]" />
  <xsl:variable name="bent" select="$routes/step/bend" />
  <xsl:variable name="homeward" select="$routes/home" />
  <xsl:variable name="stands" select="$routes/step/stand" />
  <xsl:variable name="over-again" select="$routes/again" />
  <!-- what goes about by itself too is not where it starts when it is sent -->
  <xsl:variable name="strays" select="($walkers | $kinds[.//chase or .//flock])[$homeward]" />
  <xsl:variable name="staggered" select="//follow/stagger" />

  <xsl:template match="game/paths | paths/path | path/@name | path/speed | path/start | start[parent::path]/* | path/step | step/x | step/y | step/bend | step/stand | path/again | path/home[not(* or @*)] | path/@way | step/@live | follow | follow/@path | follow/@object | follow/stagger | follow/nearest" mode="knows" />
  <xsl:template match="path/step" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="tiles">of tiles of no one size</xsl:when>
      <xsl:when test="*[not(self::x or self::y or self::bend or self::stand)]">with something to do on the way, that none who goes it sets off on alone</xsl:when>
      <xsl:when test="not(@live) and .//*[not(*)][self::self or contains(., '.') and string(number(.)) = 'NaN']">as far as something is</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="path/home" mode="knows" priority="1">
    <xsl:if test="$followers[(velocity or ancestor::group/velocity) and not(.//chase or .//flock) or .//move or parent::map]">to where one was that also goes by itself</xsl:if>
  </xsl:template>
  <xsl:template match="follow[@object]" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not(($kinds | $outer-groups)[@name = current()/@object])">sent to what is not there</xsl:when>
      <xsl:when test="nearest and not(ancestor::action or ancestor::collision)">the nearest to nothing</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- how far a step goes that is only known as one sets off on it -->
  <xsl:template match="action//leg | leg/x | leg/y" mode="knows" />
  <xsl:template match="leg" mode="statement">
    <xsl:param name="thing" />
    <xsl:for-each select="x | y">
      <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
      <xsl:value-of select="concat($thing, '.left.', name(), ' = ')" /><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- outerPath -->
  <xsl:template match="path" mode="called"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' path')" /></xsl:call-template></xsl:template>
  <xsl:template name="path-constants">
    <xsl:if test="paths/path[@name = //follow/@path]">
      <xsl:text>&#10;&#9;// The ways through the window: how fast, </xsl:text>
      <xsl:if test="$routes/start">where from, </xsl:if>
      <xsl:text>and each step across and down</xsl:text>
      <xsl:if test="$bent">, and by how&#10;&#9;// many degrees it bends</xsl:if>
      <xsl:if test="$stands">; a stand is so many seconds</xsl:if>
      <xsl:text>.&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="paths/path[@name = //follow/@path]">
      <xsl:text>&#9;inline const Path </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ </xsl:text>
      <xsl:apply-templates select="speed" mode="value" /><xsl:text>, </xsl:text>
      <xsl:if test="$routes/start">
        <xsl:choose>
          <xsl:when test="start"><xsl:text>sf::Vector2f{ </xsl:text><xsl:apply-templates select="start/x" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="start/y" mode="value" /><xsl:text> }, </xsl:text></xsl:when>
          <xsl:otherwise>std::nullopt, </xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:text>{</xsl:text>
      <xsl:for-each select="step | home">
        <xsl:choose><xsl:when test="$routes"><xsl:text>&#10;&#9;&#9;</xsl:text></xsl:when><xsl:when test="position() &gt; 1">, </xsl:when><xsl:otherwise><xsl:text> </xsl:text></xsl:otherwise></xsl:choose>
        <xsl:choose>
          <xsl:when test="self::home">toHome</xsl:when>
          <xsl:otherwise>
            <xsl:text>{ </xsl:text><xsl:if test="$routes">{ </xsl:if><xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if>
            <xsl:text>, </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if><xsl:text> }</xsl:text>
            <xsl:if test="$routes"><xsl:for-each select="bend">, <xsl:apply-templates select="." mode="value" /></xsl:for-each><xsl:for-each select="stand">, <xsl:if test="$bent">0, </xsl:if><xsl:apply-templates select="." mode="value" /></xsl:for-each> }</xsl:if>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:if test="$routes">,<xsl:if test="@live"> // across: worked out as one sets off</xsl:if></xsl:if>
      </xsl:for-each>
      <xsl:choose><xsl:when test="$routes"><xsl:text>&#10;&#9;</xsl:text></xsl:when><xsl:otherwise><xsl:text> </xsl:text></xsl:otherwise></xsl:choose>
      <xsl:text>}</xsl:text><xsl:if test="again">, true</xsl:if><xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="path-type">
    <xsl:if test="$followers and not($routes)">
// A way to go: its steps one after the other, at `speed` pixels a second.
struct Path
{
	float speed;
	std::vector&lt;sf::Vector2f&gt; steps;
};
</xsl:if>
    <xsl:if test="$routes">
// A step of a way: so far across and down<xsl:if test="$bent">, along an arc that turns so many
// degrees clockwise</xsl:if><xsl:if test="$homeward">, or home to where the one on it <xsl:choose><xsl:when test="$strays">starts</xsl:when><xsl:otherwise>set off</xsl:otherwise></xsl:choose></xsl:if><xsl:if test="$stands">, or a stand of so many seconds</xsl:if>.
struct Step
{
	sf::Vector2f by;
<xsl:if test="$bent">	float bend = 0;
</xsl:if><xsl:if test="$stands">	float stand = 0;
</xsl:if><xsl:if test="$homeward">	bool home = false;
</xsl:if>};
<xsl:if test="$homeward">inline const Step toHome{ .by = {}, .home = true };
</xsl:if>
// A way to go: its steps one after the other, at `speed` pixels a second.
struct Path
{
	float speed;
<xsl:if test="$routes/start">	std::optional&lt;sf::Vector2f&gt; start; // where one is put as it is sent
</xsl:if>	std::vector&lt;Step&gt; steps;
<xsl:if test="$over-again">	bool again = false; // from its first step, after its last
</xsl:if>};
</xsl:if>
  </xsl:template>
  <xsl:template name="path-fields">
    <xsl:choose>
      <xsl:when test="$routes">
        <xsl:text>&#9;const Path* path = nullptr; // the one it is on&#10;&#9;int step = -1; // which of its steps, and what is left of that&#10;&#9;sf::Vector2f left;&#10;</xsl:text>
        <xsl:if test="$bent">&#9;float bend = 0;&#10;</xsl:if>
        <xsl:if test="$stands">&#9;float stand = 0; // how long it still stands&#10;</xsl:if>
        <xsl:if test="$staggered">&#9;float delay = 0; // before it sets off&#10;</xsl:if>
        <xsl:if test="$homeward">&#9;sf::Vector2f home; // where it <xsl:choose><xsl:when test="$strays">starts</xsl:when><xsl:otherwise>was when it was sent</xsl:otherwise></xsl:choose><xsl:text>&#10;</xsl:text></xsl:if>
      </xsl:when>
      <xsl:when test="$followers">&#9;const Path* path = nullptr; // the one it is on&#10;&#9;std::size_t step = 0; // which of its steps, and what is left of that&#10;&#9;sf::Vector2f left;&#10;</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="follow" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="way"><xsl:apply-templates select="/game/paths/path[@name = current()/@path]" mode="called" /></xsl:variable>
    <xsl:variable name="who"><xsl:apply-templates select="($kinds | $outer-groups)[@name = current()/@object]" mode="sent" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="nearest">
        <xsl:text>for (Thing* one : nearestFree(</xsl:text><xsl:apply-templates select="nearest" mode="value" /><xsl:value-of select="concat(', ', $who, ', ', $thing, ')) { follow(*one, ', $way, '); }')" />
      </xsl:when>
      <xsl:when test="$kinds[self::group][@name = current()/@object] or $outer-groups[@name = current()/@object]">
        <xsl:value-of select="concat('followInTurn(', $who, ', ', $way)" /><xsl:if test="$staggered">, <xsl:apply-templates select="stagger" mode="value" /><xsl:if test="not(stagger)">0</xsl:if></xsl:if><xsl:text>);</xsl:text>
      </xsl:when>
      <xsl:when test="@object"><xsl:value-of select="concat('follow(', $who, ', ', $way, ');')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('follow(', $thing, ', ', $way, ');')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="*" mode="sent"><xsl:apply-templates select="." mode="field" /></xsl:template>
  <xsl:template match="group[group]" mode="sent"><xsl:apply-templates select="." mode="list" /></xsl:template>

  <!-- goAlongPath(hornet, elapsed, [&amp;] { ... }), each of its kind -->
  <xsl:template match="object | group" mode="path-call">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="it" /></xsl:variable>
    <xsl:variable name="group" select="." />
    <xsl:variable name="one"><xsl:choose><xsl:when test="self::group"><xsl:apply-templates select="." mode="one" /></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="field" /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="its" select="concat(substring('*', 1, number(boolean(group))), $one)" />
    <xsl:variable name="ways" select="$routes[@way = $group/actions/action/@name]" />
    <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates>
    <xsl:variable name="in" select="substring('&#9;', 1, number(boolean(self::group)))" />
    <xsl:if test="self::group"><xsl:text>&#9;&#9;{&#10;</xsl:text></xsl:if>
    <xsl:value-of select="concat($in, '&#9;&#9;goAlongPath(', $its, ', elapsed')" />
    <xsl:if test="$routes/@way">
      <xsl:choose>
        <xsl:when test="$ways">
          <xsl:text>, [&amp;]&#10;</xsl:text><xsl:value-of select="concat($in, '&#9;&#9;{&#10;')" />
          <xsl:for-each select="$ways">
            <xsl:value-of select="concat($in, '&#9;&#9;&#9;if (', $one, substring('->', 1, 2 * boolean($group/group)), substring('.', 1, number(not($group/group))), 'path == &amp;')" /><xsl:apply-templates select="." mode="called" /><xsl:text>) { </xsl:text>
            <xsl:variable name="does"><xsl:call-template name="capital"><xsl:with-param name="name" select="@way" /></xsl:call-template></xsl:variable>
            <xsl:for-each select="$group"><xsl:call-template name="rule-name"><xsl:with-param name="what" select="string($does)" /></xsl:call-template></xsl:for-each>
            <xsl:value-of select="concat('(', substring($its, 1, 200 * boolean($group/self::group)), '); }&#10;')" />
          </xsl:for-each>
          <xsl:value-of select="concat($in, '&#9;&#9;}')" />
        </xsl:when>
        <xsl:otherwise>, [] {}</xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>);&#10;</xsl:text>
    <xsl:if test="self::group"><xsl:text>&#9;&#9;}&#10;</xsl:text></xsl:if>
  </xsl:template>

  <!-- <shift object="swarm">: all of a group so far to a side, and the places they go home to -->
  <xsl:template match="shift | shift/@object | shift/x | shift/y" mode="knows" />
  <xsl:template match="shift" mode="knows" priority="1"><xsl:if test="not(($kinds | $outer-groups)[@name = current()/@object][not(parent::map)])">of what stands in a map's cells</xsl:if></xsl:template>
  <xsl:template match="shift" mode="statement">
    <xsl:text>shift(</xsl:text><xsl:apply-templates select="($kinds | $outer-groups)[@name = current()/@object]" mode="sent" />
    <xsl:text>, { </xsl:text><xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if><xsl:text>, </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if><xsl:text> });</xsl:text>
  </xsl:template>

  <xsl:template name="itself">
    <xsl:if test="//shift[$kinds[self::group]/@name = @object or $outer-groups/@name = @object] or //follow[$kinds[self::group]/@name = @object or $outer-groups/@name = @object]">
// A thing, from a row of them or from a list that points at them.
inline Thing&amp; itself(Thing&amp; thing) { return thing; }
inline Thing&amp; itself(Thing* thing) { return *thing; }
</xsl:if>
  </xsl:template>
  <xsl:template match="shift" mode="verb">
    <xsl:if test="not(//follow[@path])"><xsl:call-template name="itself" /></xsl:if>
<xsl:if test="$kinds[self::object]/@name = //shift/@object">
// Moves it by so much<xsl:if test="$homeward">; on its way somewhere, the place it goes home to</xsl:if>.
inline void shift(Thing&amp; thing, sf::Vector2f by) { <xsl:if test="$homeward">(thing.path ? thing.home : thing.position)</xsl:if><xsl:if test="not($homeward)">thing.position</xsl:if> += by; }
</xsl:if>
<xsl:if test="($kinds[self::group] | $outer-groups)/@name = //shift/@object">
// Moves them all by so much<xsl:if test="$homeward">; of one on its way, the place it goes home to</xsl:if>.
template &lt;typename Things&gt;
void shift(Things&amp; things, sf::Vector2f by)
{
	for (auto&amp; each : things)
	{
		Thing&amp; thing = itself(each);
		<xsl:choose><xsl:when test="$homeward">(thing.path ? thing.home : thing.position)</xsl:when><xsl:otherwise>thing.position</xsl:otherwise></xsl:choose> += by;
	}
}
</xsl:if>
</xsl:template>

  <xsl:template match="follow" mode="verb">
<xsl:if test="not($routes)">
// Sets off along a path; one on its way already goes on.
inline void follow(Thing&amp; thing, const Path&amp; path)
{
	if (thing.path) { return; }
	thing.path = &amp;path;
	thing.step = 0;
	thing.left = path.steps.front();
	thing.velocity = {};
}

// What is on a path goes so fast that this frame takes it as far along as it
// should: past the corners it reaches, and on from there.
inline void goAlongPaths(const std::vector&lt;Thing*&gt;&amp; things, float seconds)
{
	for (Thing* thing : things)
	{
		if (!thing->path<xsl:if test="$dying"> || !thing->visible</xsl:if>) { continue; }
		const std::vector&lt;sf::Vector2f&gt;&amp; steps = thing->path->steps;
		float further = thing->path->speed * seconds;
		float distance = std::hypot(thing->left.x, thing->left.y);
		while (distance &lt;= further &amp;&amp; thing->step + 1 &lt; steps.size())
		{
			thing->position += thing->left;
			further -= distance;
			thing->left = steps[++thing->step];
			distance = std::hypot(thing->left.x, thing->left.y);
		}
		if (distance &lt; 0.001f) // at its end
		{
			thing->velocity = {};
			thing->path = nullptr;
			continue;
		}
		const sf::Vector2f way = thing->left * std::min(further / distance, 1.0f);
		thing->velocity = way / seconds;
		thing->left -= way;
<xsl:if test="$followers[heading or ancestor::group/heading]">		turnTo(*thing, way);
</xsl:if>	}
}
</xsl:if>
<xsl:if test="$routes">
// Sent along a path<xsl:if test="$staggered">, to set off after so many seconds</xsl:if>; one on its way already goes on.
inline void follow(Thing&amp; thing, const Path&amp; path<xsl:if test="$staggered">, float delay = 0</xsl:if>)
{
	if (thing.path) { return; }
	thing.path = &amp;path;
	thing.step = -1;
	thing.left = {};
<xsl:if test="$bent">	thing.bend = 0;
</xsl:if><xsl:if test="$stands">	thing.stand = 0;
</xsl:if><xsl:if test="$staggered">	thing.delay = delay;
</xsl:if>	thing.velocity = {};
<xsl:if test="$homeward and not($strays)">	thing.home = thing.position;
</xsl:if><xsl:if test="$routes/start">	if (path.start) { thing.position = *path.start; }
</xsl:if>}
<xsl:call-template name="itself" />
<xsl:if test="//follow[not(nearest)][$kinds[self::group]/@name = @object or $outer-groups/@name = @object]">
// All of them that are there and not on their way yet<xsl:if test="$staggered">, each so many seconds
// after the one before</xsl:if>.
template &lt;typename Things&gt;
void followInTurn(Things&amp; things, const Path&amp; path<xsl:if test="$staggered">, float stagger</xsl:if>)
{
<xsl:if test="$staggered">	int sent = 0;
</xsl:if>	for (auto&amp; each : things)
	{
		Thing&amp; thing = itself(each);
		if (thing.path || !thing.visible) { continue; }
		follow(thing, path<xsl:if test="$staggered">, static_cast&lt;float&gt;(sent) * stagger</xsl:if>);
<xsl:if test="$staggered">		++sent;
</xsl:if>	}
}
</xsl:if>
<xsl:if test="//follow/nearest">
// So many of them that are there and not on their way yet, the nearest first.
template &lt;typename Things&gt;
std::vector&lt;Thing*&gt; nearestFree(std::size_t many, Things&amp; things, const Thing&amp; from)
{
	std::vector&lt;Thing*&gt; found;
	for (auto&amp; each : things)
	{
		Thing&amp; thing = itself(each);
		if (!thing.path &amp;&amp; thing.visible &amp;&amp; &amp;thing != &amp;from) { found.push_back(&amp;thing); }
	}
	const auto apart = [&amp;from](const Thing* thing) { return (thing->position + thing->size / 2.0f - from.position - from.size / 2.0f).lengthSquared(); };
	std::stable_sort(found.begin(), found.end(), [&amp;apart](const Thing* one, const Thing* other) { return apart(one) &lt; apart(other); });
	if (found.size() > many) { found.resize(many); }
	return found;
}
</xsl:if>
<xsl:if test="$bent">
// How long an arc is that ends so far away and turns so many degrees.
inline float arcLength(sf::Vector2f by, float bend)
{
	const float half = sf::degrees(bend).asRadians() / 2;
	return bend == 0 ? by.length() : by.length() * half / std::sin(half);
}

// How far that share of the arc goes.
inline sf::Vector2f alongArc(sf::Vector2f by, float bend, float share)
{
	if (bend == 0) { return by * share; }
	const float part = bend * share;
	const float shorter = std::sin(sf::degrees(part).asRadians() / 2) / std::sin(sf::degrees(bend).asRadians() / 2);
	return (by * shorter).rotatedBy(sf::degrees((part - bend) / 2));
}
</xsl:if>
// What is on a path goes so fast that this frame takes it as far along as it
// should: past the corners it reaches, and on from there.<xsl:if test="$routes/@way"> `atStep` as it begins
// each step.</xsl:if>
<xsl:text>
</xsl:text><xsl:if test="$routes/@way">template &lt;typename AtStep&gt;
</xsl:if><xsl:if test="not($routes/@way)">inline </xsl:if>void goAlongPath(Thing&amp; thing, float seconds<xsl:if test="$routes/@way">, const AtStep&amp; atStep</xsl:if>)
{
	if (!thing.path<xsl:if test="$dying"> || !thing.visible</xsl:if>) { return; }
	thing.velocity = {};
<xsl:if test="$staggered">	if (thing.delay > slack)
	{
		thing.delay -= seconds;
		return;
	}
</xsl:if>	float further = thing.path->speed * seconds;
<xsl:if test="$over-again">	bool begunAgain = false;
</xsl:if>	while (thing.path)
	{
		const int steps = static_cast&lt;int&gt;(thing.path->steps.size());
<xsl:if test="$stands">		if (thing.stand > 0)
		{
			const float stood = std::min(thing.stand, further / thing.path->speed);
			thing.stand -= stood;
			further -= stood * thing.path->speed;
			if (thing.stand > slack) { return; }
			thing.stand = 0;
		}
</xsl:if><xsl:if test="$homeward">		const bool homeward = thing.step >= 0 &amp;&amp; thing.path->steps[static_cast&lt;std::size_t&gt;(thing.step)].home;
		if (homeward) { thing.left = thing.home - thing.position; }
</xsl:if>		const float distance = <xsl:choose><xsl:when test="$bent">arcLength(thing.left, thing.bend)</xsl:when><xsl:otherwise>thing.left.length()</xsl:otherwise></xsl:choose>;
		const bool stopsHere = thing.step + 1 == steps<xsl:if test="$homeward"> &amp;&amp; !homeward</xsl:if><xsl:if test="$over-again"> &amp;&amp; !thing.path->again</xsl:if>;
		if (distance >= 0.001f &amp;&amp; (distance > further || stopsHere))
		{
			const float share = std::min(further / distance, 1.0f);
			const sf::Vector2f way = <xsl:choose><xsl:when test="$bent">alongArc(thing.left, thing.bend, share)</xsl:when><xsl:otherwise>thing.left * share</xsl:otherwise></xsl:choose>;
			thing.velocity = way / seconds;
			thing.left -= way;
<xsl:if test="$bent">			thing.bend -= thing.bend * share;
</xsl:if><xsl:if test="$followers[heading or ancestor::group/heading]">			turnTo(thing, way);
</xsl:if>			return;
		}
		thing.position += thing.left;
		further -= distance;
<xsl:if test="$over-again">		if (++thing.step == steps &amp;&amp; thing.path->again)
		{
			thing.step = begunAgain ? -1 : 0;
			thing.left = {};
			if (begunAgain) { return; } // once a frame: it may go nowhere
			begunAgain = true;
		}
		if (thing.step == steps) // at its end
</xsl:if><xsl:if test="not($over-again)">		if (++thing.step == steps) // at its end
</xsl:if>		{
			thing.path = nullptr;
			return;
		}
		const Step&amp; step = thing.path->steps[static_cast&lt;std::size_t&gt;(thing.step)];
		thing.left = step.by;
<xsl:if test="$bent">		thing.bend = step.bend;
</xsl:if><xsl:if test="$stands">		thing.stand = step.stand;
</xsl:if><xsl:if test="$routes/@way">		atStep();
</xsl:if>	}
}
</xsl:if>
</xsl:template>
</xsl:stylesheet>
