<?xml version="1.0" encoding="UTF-8"?>
<!-- aim.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <aim object="...">: the way to the nearest of them, which what the thing fires
     goes from then on. One with a <heading> is turned that way. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="aimers" select="$kinds[.//aim or ancestor::group/*//aim]" />

  <!-- <lead object="shot" />: where it will be when such a shot gets there -->
  <xsl:template match="aim/lead | lead/@object" mode="knows"><xsl:if test="self::lead and (../lined or $aimers/heading or not($copied[@name = current()/@object]/velocity[not(.//random)]))">of a shot whose speed is not known</xsl:if></xsl:template>
  <xsl:template match="aim | aim/@object | aim/lined" mode="knows">
    <xsl:if test="self::aim">
      <xsl:choose>
        <xsl:when test="not(ancestor::*[self::object or self::group])">by nothing</xsl:when>
        <xsl:when test="not(($objects | $kinds | $outer-groups)[not(ancestor::map)]/@name = @object)">at what is not there, or in a map</xsl:when>
        <xsl:when test="lined and $aimers/heading">lined up, by what turns</xsl:when>
        <xsl:when test="$aimers/facing and //fire">by what faces a way</xsl:when>
        <xsl:when test="$aimers[heading] and $aimers[not(heading)]">by some that turn and some that do not</xsl:when>
      </xsl:choose>
    </xsl:if>
  </xsl:template>

  <!-- aim(gun, nearest(gun, hounds)); -->
  <xsl:template match="aim" mode="call">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('aim', substring('Lined', 1, 5 * count(lined)), '(', $thing, ', ')" /><xsl:call-template name="nearest-of"><xsl:with-param name="name" select="@object" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
    <xsl:for-each select="lined"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:for-each select="lead">
      <xsl:text>, </xsl:text>
      <xsl:for-each select="$copied[@name = current()/@object]/velocity"><xsl:choose>
        <xsl:when test="x and y"><xsl:text>std::hypot(</xsl:text><xsl:apply-templates select="x" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:text>)</xsl:text></xsl:when>
        <xsl:when test="starts-with(normalize-space(x | y), '-') or (x | y)/*"><xsl:text>std::abs(</xsl:text><xsl:apply-templates select="x | y" mode="value" /><xsl:text>)</xsl:text></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="x | y" mode="value" /></xsl:otherwise>
      </xsl:choose></xsl:for-each>
    </xsl:for-each><xsl:text>)</xsl:text>
  </xsl:template>
  <!-- with <lined>, only along one of the eight ways: aimLined(robot, &player, 8) -->
  <xsl:template match="aim[lined]" mode="refusable">
    <xsl:param name="thing" />
    <xsl:apply-templates select="." mode="call"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="aim" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="aim"><xsl:apply-templates select="." mode="call"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:variable>
    <xsl:choose>
      <xsl:when test="$aimers/heading"><xsl:value-of select="concat('if (', $aim, ') { turnTo(', $thing, ', ', $thing, '.aim); }')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($aim, ';')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="aim" mode="verb">
    <xsl:variable name="turns" select="$aimers/heading" />
    <xsl:if test="//aim/lead">
      <xsl:call-template name="meeting-place" />
      <xsl:text>
// At where the other will be when a shot that fast gets there.
inline void aim(Thing&amp; thing, const Thing* other, float shotSpeed)
{
	if (!other || !other->visible) { return; }
	const sf::Vector2f way = meetingPlace(thing, *other, shotSpeed) - (thing.position + thing.size / 2.0f);
	if (way != sf::Vector2f{}) { thing.aim = </xsl:text><xsl:call-template name="one-long"><xsl:with-param name="way" select="'way'" /><xsl:with-param name="length" select="'std::hypot(way.x, way.y)'" /></xsl:call-template><xsl:text>; }
}
</xsl:text>
    </xsl:if>
    <xsl:if test="//aim[not(lined or lead)]"><xsl:text>
// Straight at the middle of the other, from then on</xsl:text><xsl:if test="$turns">; false with none to aim at</xsl:if><xsl:text>.
inline </xsl:text><xsl:choose><xsl:when test="$turns">bool</xsl:when><xsl:otherwise>void</xsl:otherwise></xsl:choose><xsl:text> aim(Thing&amp; thing, const Thing* other)
{
	if (!other || !other->visible || distance(thing, *other) == 0) { return</xsl:text><xsl:if test="$turns"> false</xsl:if><xsl:text>; }
	thing.aim = </xsl:text><xsl:call-template name="one-long"><xsl:with-param name="way" select="'towards(thing, *other)'" /><xsl:with-param name="length" select="'distance(thing, *other)'" /></xsl:call-template><xsl:text>;
</xsl:text>
    <xsl:if test="$turns">&#9;return true;&#10;</xsl:if>
    <xsl:text>}
</xsl:text></xsl:if>
    <xsl:if test="//aim[lined]">
      <xsl:text>
// At the other, across, up, down or on a slant, from then on; false when its
// middle is further than that from all of those ways.
inline bool aimLined(Thing&amp; thing, const Thing* other, float within)
{
	if (!other || !other->visible) { return false; }
	const sf::Vector2f way = towards(thing, *other);
	const sf::Vector2f far{ std::abs(way.x), std::abs(way.y) };
	const sf::Vector2f sides{ way.x &lt; 0 ? -1.0f : 1.0f, way.y &lt; 0 ? -1.0f : 1.0f };
	if (far == sf::Vector2f{}) { return false; }
	if (far.y &lt;= within &amp;&amp; far.x &gt;= far.y) { thing.aim = { sides.x, 0 }; }
	else if (far.x &lt;= within) { thing.aim = { 0, sides.y }; }
	else if (std::abs(far.x - far.y) &lt;= within) { thing.aim = sides / std::hypot(1.0f, 1.0f); }
	else { return false; }
	return true;
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="meeting-place">
    <xsl:text>
// Where something that fast, from the middle of the one, meets the middle of the other
// as it goes now: where it is, if it gets away.
inline sf::Vector2f meetingPlace(const Thing&amp; from, const Thing&amp; other, float speed)
{
	const sf::Vector2f way = towards(from, other);
	const sf::Vector2f its = other.velocity;
	const float a = its.x * its.x + its.y * its.y - speed * speed;
	const float b = 2 * (way.x * its.x + way.y * its.y);
	const float c = way.x * way.x + way.y * way.y;
	const float under = b * b - 4 * a * c;
	float time = 0;
	if (std::abs(a) &lt; 0.0001f) { time = b &lt; 0 ? -c / b : 0; }
	else if (under &gt;= 0)
	{
		const float first = (-b - std::sqrt(under)) / (2 * a);
		const float second = (-b + std::sqrt(under)) / (2 * a);
		time = first &gt; 0 &amp;&amp; (first &lt; second || second &lt;= 0) ? first : second;
	}
	return other.position + other.size / 2.0f + its * std::max(0.0f, time);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
