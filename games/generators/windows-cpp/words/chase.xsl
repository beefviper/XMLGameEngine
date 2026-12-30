<?xml version="1.0" encoding="UTF-8"?>
<!-- chase.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <chase object="..."> at a speed, <near>: straight at the nearest of them in
     play. <condition distance="...">: how far that one is. Both from middle to
     middle. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="chase | chase/@object | chase/near" mode="knows">
    <xsl:if test="self::chase">
      <xsl:choose>
        <xsl:when test="not(ancestor::timer[parent::timers[parent::object or parent::group]])">but by a thing's timer</xsl:when>
        <xsl:when test="remembered"><xsl:if test="not(ancestor::*[count(. | $minded) = count($minded)])">of what it never has in mind</xsl:if></xsl:when>
        <xsl:when test="not(($objects | $kinds | $outer-groups)[not(ancestor::map)]/@name = @object)">of what is not there, or in a map</xsl:when>
        <xsl:when test="heading">of what turns</xsl:when>
      </xsl:choose>
    </xsl:if>
  </xsl:template>

  <!-- chase(wolf, nearest(wolf, lambs), status.pace, elapsed); -->
  <xsl:template match="chase" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="turns" select="ancestor::*[self::object or self::group][1]/ancestor-or-self::*/heading" />
    <xsl:value-of select="concat('chase', substring('Ahead', 1, 5 * boolean($turns)), '(', $thing, ', ')" />
    <xsl:call-template name="nearest-of"><xsl:with-param name="name" select="@object" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
    <xsl:text>, </xsl:text><xsl:choose>
      <xsl:when test="speed | value"><xsl:apply-templates select="(speed | value)[1]" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text>, elapsed</xsl:text>
    <xsl:if test="near"><xsl:text>, </xsl:text><xsl:apply-templates select="near" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:if>
    <xsl:text>);</xsl:text>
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

  <xsl:variable name="chasers-turned" select="$kinds[heading][.//chase]" />
  <xsl:variable name="near-by" select="//chase | //seek | //aim | //pull | //condition[@distance] | //sees | //sight | //noise | //remember | //found | $far-off" />
  <xsl:variable name="near-by-names" select="(//chase | //aim)[not(distance or sees or seen)]/@object | //seek/@object | //pull/@object | //condition/@distance | //sees/@object | //remember/@object | ($kinds | $outer-groups)[@class = $nearest-of-class/@class][not(ancestor::group[@class = $nearest-of-class/@class])]/@name" />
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
      <xsl:if test="($kinds[self::group] | $outer-groups)/@name = $near-by-names">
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
        <xsl:if test="$kinds[self::group][not(columns or rows or @copies)]/@name = $near-by-names">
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
// Straight at the other at `speed`, no nearer than `within` and no further than
// that in a frame of `elapsed`. With none to chase it goes on as it was.
inline void chase(Thing&amp; thing, const Thing* other, float speed, float elapsed, float within = 0)
{
	if (!other || !other->visible) { return; }
	const float apart = distance(thing, *other);
	thing.velocity = apart &lt;= within ? sf::Vector2f{} : <xsl:call-template name="one-long"><xsl:with-param name="way" select="'towards(thing, *other)'" /><xsl:with-param name="length" select="'apart'" /></xsl:call-template> * std::min(speed, (apart - within) / elapsed);
}
<xsl:if test="$chasers-turned">
// The same, turned to look at it as long as it is not there.
inline void chaseAhead(Thing&amp; thing, const Thing* other, float speed, float elapsed, float within = 0)
{
	chase(thing, other, speed, elapsed, within);
	if (other &amp;&amp; other->visible &amp;&amp; distance(thing, *other) &gt; within) { turnTo(thing, towards(thing, *other)); }
}
</xsl:if></xsl:template>
</xsl:stylesheet>
