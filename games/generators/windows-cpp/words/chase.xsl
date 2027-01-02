<?xml version="1.0" encoding="UTF-8"?>
<!-- chase.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <chase object="..."> at a speed, <near>: straight at the nearest of them in
     play. <condition distance="...">: how far that one is. Both from middle to
     middle. method=: at where the two will meet, across and down at once, or along the
     longer of the two; <avoid>: round some things when they are in between.

     <flock>: on at a speed, as those of its kind near it pull it, and to or from others. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="chase | chase/@object | chase/@method | chase/near | chase/avoid | avoid/@object | avoid/@method | avoid/tile | avoid/bend | flock | flock/@object | flock/*[self::near or self::apart or self::alike or self::together or self::toward or self::from] | flock/*/@object" mode="knows">
    <xsl:if test="self::chase">
      <xsl:choose>
        <xsl:when test="not(ancestor::timer[parent::timers[parent::object or parent::group]])">but by a thing's timer</xsl:when>
        <xsl:when test="remembered"><xsl:if test="not(ancestor::*[count(. | $minded) = count($minded)])">of what it never has in mind</xsl:if></xsl:when>
        <xsl:when test="not(($objects | $kinds | $outer-groups)[not(ancestor::map)]/@name = @object)">of what is not there, or in a map</xsl:when>
        <xsl:when test="heading">of what turns</xsl:when>
        <xsl:when test="avoid[not(($kinds | $objects | $outer-groups)[not(ancestor::map)][not(.//sprite/circle)]/@name = @object)]">round what is not there, or no box</xsl:when>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="self::flock">
      <xsl:choose>
        <xsl:when test="not(ancestor::timer[parent::timers[parent::object or parent::group]])">but by a thing's timer</xsl:when>
        <xsl:when test="not($kinds[not(ancestor::map)]/@name = @object)">with what is not there, or of more than one kind</xsl:when>
        <xsl:when test="(toward | from)[not(($objects | $kinds | $outer-groups)[not(ancestor::map)]/@name = @object)]">to or from what is not there, or in a map</xsl:when>
      </xsl:choose>
    </xsl:if>
  </xsl:template>

  <!-- chase(wolf, nearest(wolf, lambs), status.pace, elapsed); -->
  <xsl:template match="chase" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="turns" select="ancestor::*[self::object or self::group][1]/ancestor-or-self::*/heading" />
    <xsl:variable name="how"><xsl:choose><xsl:when test="@method = 'meet'">ToMeet</xsl:when><xsl:when test="@method = 'eight'">BothWays</xsl:when><xsl:when test="@method = 'four'">LongerWay</xsl:when></xsl:choose></xsl:variable>
    <xsl:variable name="other"><xsl:call-template name="nearest-of"><xsl:with-param name="name" select="@object" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:variable>
    <xsl:variable name="speed"><xsl:choose>
      <xsl:when test="speed | value"><xsl:apply-templates select="(speed | value)[1]" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template></xsl:otherwise>
    </xsl:choose></xsl:variable>
    <xsl:variable name="near"><xsl:apply-templates select="near" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="within" select="concat(substring(', ', 1, 2 * boolean(near)), $near)" />
    <!-- if (const Thing* its = nearest(goose, cabbages); !goRound<OverTiles>(goose, its, 40, elapsed, hedges, 18)) { chase(goose, its, 40, elapsed); } -->
    <xsl:if test="avoid">
      <xsl:variable name="way-round"><xsl:choose><xsl:when test="avoid/@method = 'corners'">ByCorners</xsl:when><xsl:when test="avoid/@method = 'mesh'">ThroughMesh</xsl:when><xsl:otherwise>OverTiles</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:value-of select="concat('if (const Thing* its = ', $other, '; !goRound&lt;', $way-round, '&gt;(', $thing, ', its, ', $speed, ', elapsed, ')" />
      <xsl:for-each select="avoid"><xsl:call-template name="all-named" /></xsl:for-each>
      <xsl:text>, </xsl:text><xsl:apply-templates select="avoid/tile | avoid/bend" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
      <xsl:if test="not(avoid/tile or avoid/bend)"><xsl:text>0</xsl:text></xsl:if>
      <xsl:value-of select="concat($within, ')) { ')" />
    </xsl:if>
    <xsl:value-of select="concat('chase', $how, substring('Ahead', 1, 5 * ($turns and $how = '' and not(avoid))), '(', $thing, ', ')" />
    <xsl:choose><xsl:when test="avoid">its</xsl:when><xsl:otherwise><xsl:value-of select="$other" /></xsl:otherwise></xsl:choose>
    <xsl:value-of select="concat(', ', $speed, ', elapsed', $within, ');', substring(' }', 1, 2 * boolean(avoid)))" />
    <xsl:if test="$turns and (avoid or $how != '')"><xsl:value-of select="concat(' turnAhead(', $thing, ');')" /></xsl:if>
  </xsl:template>

  <!-- all of a name: hedges, or a list of what each is at -->
  <xsl:template name="all-named">
    <xsl:variable name="one" select="$objects[@name = current()/@object]" />
    <xsl:for-each select="$kinds[@name = current()/@object] | $one[not($kinds/@name = @name)]"><xsl:call-template name="all-of-kind" /></xsl:for-each>
    <xsl:apply-templates select="$outer-groups[@name = current()/@object]" mode="list" />
  </xsl:template>
  <xsl:template name="all-of-kind">
    <xsl:choose>
      <xsl:when test="columns or rows or @copies"><xsl:apply-templates select="." mode="field" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="all" select="self::object | self::member | descendant::member" />
        <xsl:value-of select="concat('std::array&lt;const Thing*, ', count($all), '&gt;{ ')" />
        <xsl:for-each select="$all"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each>
        <xsl:text> }</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- flock(starling, starlings, { .speed = 70, .reach = 70, .apart = 1.1f },
           pullTo(starling, nearest(starling, cabbages), 0.35f) + pullFrom(starling, &gardener, 5, 70)); -->
  <xsl:template match="flock" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="turns" select="ancestor::*[self::object or self::group][1]/ancestor-or-self::*/heading" />
    <xsl:value-of select="concat('flock(', $thing, ', ')" /><xsl:call-template name="all-named" />
    <xsl:text>, { .speed = </xsl:text><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template>
    <xsl:for-each select="near | apart | alike | together">
      <xsl:value-of select="concat(', .', substring('reach', 1, 5 * boolean(self::near)), substring(name(), 1, 99 * not(self::near)), ' = ')" /><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:text> }</xsl:text>
    <xsl:for-each select="toward | from">
      <xsl:value-of select="concat(substring(', ', 1, 2 * (position() = 1)), substring(' + ', 1, 3 * (position() &gt; 1)), 'pull', substring('To', 1, 2 * boolean(self::toward)), substring('From', 1, 4 * boolean(self::from)), '(', $thing, ', ')" />
      <xsl:call-template name="nearest-of"><xsl:with-param name="name" select="@object" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
      <xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
      <xsl:if test="self::from"><xsl:text>, </xsl:text><xsl:apply-templates select="../near" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:if>
      <xsl:text>)</xsl:text>
    </xsl:for-each>
    <xsl:text>);</xsl:text>
    <xsl:if test="$turns"><xsl:value-of select="concat(' turnAhead(', $thing, ');')" /></xsl:if>
  </xsl:template>
  <!-- the value a verb says before its own parts: <chase>trot<near>...</near> -->
  <xsl:template name="lead-value">
    <xsl:param name="self" />
    <xsl:variable name="lead" select="normalize-space(text()[normalize-space(.) != ''][1])" />
    <xsl:choose>
      <xsl:when test="$lead = ''"><xsl:apply-templates select="*[not(self::distance or self::sees or self::seen or self::remembered)][1]" mode="operation"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:when>
      <xsl:when test="string(number($lead)) != 'NaN'"><xsl:value-of select="$lead" /><xsl:if test="contains($lead, '.')">f</xsl:if></xsl:when>
      <xsl:when test="/game/variables/variable/@name = $lead"><xsl:call-template name="number-name"><xsl:with-param name="name" select="$lead" /></xsl:call-template></xsl:when>
      <xsl:when test="key('scene-number', $lead)"><xsl:call-template name="number-of-the-scene"><xsl:with-param name="name" select="$lead" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="$lead" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- &shepherd, or nearest(wolf, lambs): a pointer to the nearest of that name -->
  <xsl:template name="nearest-of">
    <xsl:param name="name" />
    <xsl:param name="thing" />
    <xsl:variable name="one" select="$objects[@name = $name]" />
    <xsl:choose>
      <xsl:when test="remembered"><xsl:value-of select="concat($thing, '.mind ? &amp;*', $thing, '.mind : nullptr')" /></xsl:when>
      <xsl:when test="count(. | $nearest-that) = count($nearest-that)"><xsl:call-template name="nearest-that"><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:when>
      <xsl:when test="$one">&amp;<xsl:apply-templates select="$one" mode="field" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('nearest(', $thing, ', ')" />
        <xsl:for-each select="$kinds[@name = $name]"><xsl:call-template name="all-of" /></xsl:for-each>
        <xsl:apply-templates select="$outer-groups[@name = $name]" mode="list" />
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- lambs, or { &wolf1, &wolf2 } -->
  <xsl:template name="all-of">
    <xsl:choose>
      <xsl:when test="columns | rows | @copies"><xsl:apply-templates select="." mode="field" /></xsl:when>
      <xsl:otherwise>
        <xsl:text>{ </xsl:text>
        <xsl:for-each select="self::object | member"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each>
        <xsl:text> }</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:variable name="chasers-turned" select="$kinds[heading][.//chase[not(avoid) and (not(@method) or @method = 'straight')]]" />
  <xsl:variable name="flying-ahead" select="$kinds[(. | ancestor::group)/heading][.//flock or .//chase[avoid or @method != 'straight']]" />
  <xsl:variable name="near-by" select="//chase | //flock | //seek | //aim | //pull | //condition[@distance] | //sees | //sight | //noise | //remember | //found | $far-off" />
  <xsl:variable name="near-by-names" select="(//chase | //aim)[not(distance or sees or seen)]/@object | //flock/*/@object | //seek/@object | //pull/@object | //condition/@distance | //sees/@object | //remember/@object | ($kinds | $outer-groups)[@class = $nearest-of-class/@class][not(ancestor::group[@class = $nearest-of-class/@class])]/@name" />
  <xsl:template name="nearness">
    <xsl:if test="$near-by">
      <xsl:text>
// From the middle of one to the middle of the other.
inline sf::Vector2f towards(const Thing&amp; from, const Thing&amp; to)
{
	return (to.position + to.size / 2.0f) - (from.position + from.size / 2.0f);
}
inline float distance(const Thing&amp; from, const Thing&amp; to)
{
	const sf::Vector2f way = towards(from, to);
	return </xsl:text><xsl:call-template name="how-long" /><xsl:text>;
}
</xsl:text>
      <xsl:call-template name="nearest-that-verb" />
      <xsl:if test="($kinds[self::group] | $outer-groups)/@name = $near-by-names or //found[@nearest]">
        <xsl:text>
// The nearest of them to that one that is in the game, leaving itself out;
// nullptr when none is.
</xsl:text>
        <xsl:if test="($grids | $copied)/@name = $near-by-names">
          <xsl:text>template &lt;typename Things&gt;
const Thing* nearest(const Thing&amp; from, const Things&amp; things)
{
	const Thing* found = nullptr;
	for (const Thing&amp; thing : things)
	{
		if (!thing.visible ||</xsl:text><xsl:if test="$rooms"> !thing.here ||</xsl:if><xsl:text> &amp;thing == &amp;from) { continue; }
		if (!found || distance(from, thing) &lt; distance(from, *found)) { found = &amp;thing; }
	}
	return found;
}
</xsl:text>
        </xsl:if>
        <xsl:if test="$outer-groups/@name = $near-by-names">
          <xsl:text>template &lt;typename Any&gt;
const Thing* nearest(const Thing&amp; from, const std::vector&lt;Any*&gt;&amp; things)
{
	const Thing* found = nullptr;
	for (const Thing* thing : things)
	{
		if (!thing->visible ||</xsl:text><xsl:if test="$rooms"> !thing->here ||</xsl:if><xsl:text> thing == &amp;from) { continue; }
		if (!found || distance(from, *thing) &lt; distance(from, *found)) { found = thing; }
	}
	return found;
}
</xsl:text>
        </xsl:if>
        <xsl:if test="$kinds[self::group][not(columns or rows or @copies)]/@name = $near-by-names or //found[@nearest]">
          <xsl:text>inline const Thing* nearest(const Thing&amp; from, std::initializer_list&lt;const Thing*&gt; things)
{
	const Thing* found = nullptr;
	for (const Thing* thing : things)
	{
		if (!thing->visible ||</xsl:text><xsl:if test="$rooms"> !thing->here ||</xsl:if><xsl:text> thing == &amp;from) { continue; }
		if (!found || distance(from, *thing) &lt; distance(from, *found)) { found = thing; }
	}
	return found;
}
</xsl:text>
        </xsl:if>
        <xsl:if test="$nearest-of-class or ($kinds[self::group] | $outer-groups)/@name = //condition/@distance"><xsl:text>
// How far the nearest of them is; not a number, which no test holds for, when
// there is none.
template &lt;typename Things&gt;
float distanceToNearest(const Thing&amp; from, const Things&amp; things)
{
	const Thing* found = nearest(from, things);
	return found ? distance(from, *found) : std::numeric_limits&lt;float&gt;::quiet_NaN();
}
</xsl:text>
        </xsl:if>
      </xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template match="chase" mode="verb">
<xsl:if test="//chase[not(@method) or @method = 'straight']">
// Straight at the other at `speed`, no nearer than `within` and no further than
// that in a frame of `elapsed`. With none to chase it goes on as it was.
inline void chase(Thing&amp; thing, const Thing* other, float speed, float elapsed, float within = 0)
{
	if (!other || !other->visible) { return; }
	const float apart = distance(thing, *other);
	thing.velocity = apart &lt;= within ? sf::Vector2f{} : <xsl:call-template name="one-long"><xsl:with-param name="way" select="'towards(thing, *other)'" /><xsl:with-param name="length" select="'apart'" /></xsl:call-template> * std::min(speed, (apart - within) / elapsed);
}
</xsl:if><xsl:if test="$chasers-turned">
// The same, turned to look at it as long as it is not there.
inline void chaseAhead(Thing&amp; thing, const Thing* other, float speed, float elapsed, float within = 0)
{
	chase(thing, other, speed, elapsed, within);
	if (other &amp;&amp; other->visible &amp;&amp; distance(thing, *other) &gt; within) { turnTo(thing, towards(thing, *other)); }
}
</xsl:if><xsl:call-template name="faced-ahead" />
<xsl:if test="//chase/@method = 'meet' and not(//aim/lead)"><xsl:call-template name="meeting-place" /></xsl:if>
<xsl:if test="//chase/@method = 'meet'">
// At where the two will meet, if the other goes on as it goes, no further than
// that in a frame of `elapsed`; within `within` of it, it stands.
inline void chaseToMeet(Thing&amp; thing, const Thing* other, float speed, float elapsed, float within = 0)
{
	if (!other || !other->visible) { return; }
	const sf::Vector2f way = meetingPlace(thing, *other, speed) - (thing.position + thing.size / 2.0f);
	const float length = std::hypot(way.x, way.y);
	const float left = way == towards(thing, *other) ? length - within : length;
	thing.velocity = distance(thing, *other) &lt;= within ? sf::Vector2f{} : way * (std::min(speed, left / elapsed) / length);
}
</xsl:if>
<xsl:if test="//chase[@method = 'eight' or @method = 'four']">
// How fast to go that far along one way: at `speed`, and no further than that in a
// frame of `elapsed`.
inline float upTo(float far, float speed, float elapsed)
{
	return std::copysign(std::min(speed, std::abs(far) / elapsed), far);
}
</xsl:if>
<xsl:if test="//chase/@method = 'eight'">
// Across and down at once, each at `speed` until it is level with the other.
inline void chaseBothWays(Thing&amp; thing, const Thing* other, float speed, float elapsed, float within = 0)
{
	if (!other || !other->visible) { return; }
	const sf::Vector2f way = towards(thing, *other);
	thing.velocity = distance(thing, *other) &lt;= within ? sf::Vector2f{} : sf::Vector2f{ upTo(way.x, speed, elapsed), upTo(way.y, speed, elapsed) };
}
</xsl:if>
<xsl:if test="//chase/@method = 'four'">
// Along the longer of the two ways to the other only.
inline void chaseLongerWay(Thing&amp; thing, const Thing* other, float speed, float elapsed, float within = 0)
{
	if (!other || !other->visible) { return; }
	const sf::Vector2f way = towards(thing, *other);
	if (distance(thing, *other) &lt;= within) { thing.velocity = {}; }
	else if (std::abs(way.x) >= std::abs(way.y)) { thing.velocity = { upTo(way.x, speed, elapsed), 0 }; }
	else { thing.velocity = { 0, upTo(way.y, speed, elapsed) }; }
}
</xsl:if>
<xsl:if test="//chase/avoid"><xsl:call-template name="go-round" /></xsl:if></xsl:template>

  <xsl:template name="faced-ahead">
    <xsl:if test="$flying-ahead">
// Turned to look the way it goes.
inline void turnAhead(Thing&amp; thing)
{
	if (thing.velocity != sf::Vector2f{}) { turnTo(thing, thing.velocity); }
}
</xsl:if>
  </xsl:template>

  <!-- a thing, from a row of them or from a list that points at them -->
  <xsl:template name="it-itself"><xsl:if test="//chase/avoid or //flock or $asks-what-is-on-it">
// A thing, from a row of them or from a list that points at them.
inline const Thing&amp; itself(const Thing&amp; thing) { return thing; }
inline const Thing&amp; itself(const Thing* thing) { return *thing; }
</xsl:if></xsl:template>

  <xsl:template match="flock" mode="verb">
<xsl:if test="not(//chase)"><xsl:call-template name="faced-ahead" /></xsl:if>
// What one goes by in a flock: its speed, how near the others count, and how much
// each pull does against its own way now, which is 1.
struct Flocking
{
	float speed = 0;
	float reach = 0;
	float apart = 0;
	float alike = 0;
	float together = 0;
};
inline sf::Vector2f noLongerThanOne(sf::Vector2f way)
{
	const float length = std::hypot(way.x, way.y);
	return length > 1 ? way / length : way;
}
<xsl:if test="//flock/toward">
// To the other, however far.
inline sf::Vector2f pullTo(const Thing&amp; thing, const Thing* other, float weight)
{
	if (!other || !other->visible || distance(thing, *other) == 0) { return {}; }
	return towards(thing, *other) * (weight / distance(thing, *other));
}
</xsl:if><xsl:if test="//flock/from">
// Away from the other when it is within reach, more the closer.
inline sf::Vector2f pullFrom(const Thing&amp; thing, const Thing* other, float weight, float reach)
{
	if (!other || !other->visible) { return {}; }
	const float far = distance(thing, *other);
	return far == 0 || far >= reach ? sf::Vector2f{} : towards(thing, *other) * (weight * (far / reach - 1) / far);
}
</xsl:if>
// On at its speed, its way now, `others` and what those near it pull added up: away
// from each, more the closer; as they go; and to the middle of them.
template &lt;typename Things&gt;
void flock(Thing&amp; thing, const Things&amp; things, const Flocking&amp; by, sf::Vector2f others = {})
{
	sf::Vector2f away;
	sf::Vector2f going;
	sf::Vector2f middle;
	int count = 0;
	for (const auto&amp; each : things)
	{
		const Thing&amp; other = itself(each);
		const float far = distance(thing, other);
		if (&amp;other == &amp;thing || !other.visible ||<xsl:if test="$rooms"> !other.here ||</xsl:if> far >= by.reach) { continue; }
		if (far > 0) { away -= towards(thing, other) * ((1 - far / by.reach) / far); }
		going += other.velocity;
		middle += towards(thing, other);
		++count;
	}
	sf::Vector2f way = others;
	if (by.speed > 0) { way += noLongerThanOne(thing.velocity / by.speed); }
	if (count > 0)
	{
		const float share = 1.0f / static_cast&lt;float&gt;(count);
		way += noLongerThanOne(away) * by.apart + middle * (share / by.reach * by.together);
		if (by.speed > 0) { way += noLongerThanOne(going * (share / by.speed)) * by.alike; }
	}
	if (way != sf::Vector2f{}) { thing.velocity = way * (by.speed / std::hypot(way.x, way.y)); }
}
</xsl:template>
</xsl:stylesheet>
