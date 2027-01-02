<?xml version="1.0" encoding="UTF-8"?>
<!-- light.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <light>: how far round a thing others can be seen, past none of those of its
     <past> classes. <dark>: what is drawn only where a light reaches it (unlit), or
     from the first time one does (unseen). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="lights" select="($kinds | $kinds/member | $outer-groups)/light" />
  <xsl:variable name="darks" select="($kinds | $kinds/member | $outer-groups)/dark" />
  <!-- those a light does not shine through -->
  <xsl:variable name="opaque" select="$kinds[ancestor-or-self::*/@class = $lights/past/@class]" />

  <xsl:template match="object/light | group/light | member/light" mode="knows">
    <xsl:if test="count(past) != count($lights[1]/past) or past[not(@class = $lights[1]/past/@class)]">that others pass where another does not</xsl:if>
  </xsl:template>
  <xsl:template match="light/past | past/@class | object/dark | group/dark | member/dark" mode="knows" />
  <xsl:template match="light/past" mode="knows" priority="1">
    <xsl:if test="$opaque[@class = current()/@class or ancestor::group/@class = current()/@class][.//sprite/circle or collisions/type]">stopped by what is no box</xsl:if>
  </xsl:template>

  <xsl:template name="light-types">
    <xsl:call-template name="darkness-types" />
    <xsl:if test="$darks">
// Whether it is seen without a light, only where there is one, or from the first
// time there is.
enum class Dark { No, Unlit, Unseen };
</xsl:if>
  </xsl:template>
  <xsl:template name="light-fields">
    <xsl:if test="$darks or $darknesses">
      <xsl:text>	float light = 0; // how far round it others can be seen
</xsl:text>
      <xsl:if test="$darks"><xsl:text>	Dark dark = Dark::No;
	bool lit = true; // or too dark to be drawn
</xsl:text></xsl:if>
      <xsl:if test="$opaque">&#9;bool opaque = false; // no light goes through it&#10;</xsl:if>
    </xsl:if>
    <xsl:call-template name="darkness-fields" />
  </xsl:template>

  <!-- what never changes, as it is made -->
  <xsl:template name="light-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:call-template name="darkness-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="bar-weights"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:if test="$darks or $darknesses">
      <xsl:if test="(. | ancestor::group)/dark[normalize-space(.) = 'unlit']"><xsl:value-of select="concat($indent, $thing, '.dark = Dark::Unlit;&#10;')" /></xsl:if>
      <xsl:if test="count((self::object | self::group | self::member/parent::group) | $opaque) = count($opaque)"><xsl:value-of select="concat($indent, $thing, '.opaque = true;&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>
  <!-- and what does, as it starts -->
  <xsl:template name="light-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:call-template name="opacity-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:call-template name="page-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:if test="$darks or $darknesses">
      <xsl:for-each select="(. | ancestor::group)/light">
        <xsl:value-of select="concat($indent, $thing, '.light = ')" /><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="(. | ancestor::group)/dark[normalize-space(.) = 'unseen']"><xsl:value-of select="concat($indent, $thing, '.dark = Dark::Unseen;&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template match="light" mode="verb">
    <xsl:call-template name="beam-verb" />
    <xsl:if test="$darks">
      <xsl:if test="$opaque"><xsl:call-template name="crossing" /></xsl:if>
// Whether a thing's light reaches the nearest part of another<xsl:if test="$opaque">, with nothing opaque
// in the way</xsl:if>.
inline bool lights(const Thing&amp; lamp, const Thing&amp; other<xsl:if test="$opaque">, const std::vector&lt;Thing*&gt;&amp; things</xsl:if>)
{
	const sf::Vector2f from = lamp.position + lamp.size / 2.0f;
	const sf::Vector2f end = other.position + other.size;
	const sf::Vector2f nearest{ std::clamp(from.x, other.position.x, end.x), std::clamp(from.y, other.position.y, end.y) };
	if (std::hypot(nearest.x - from.x, nearest.y - from.y) &gt; lamp.light) { return false; }
<xsl:if test="$lights/angle">	if (!isInBeam(lamp, nearest - from)) { return false; }
</xsl:if><xsl:choose><xsl:when test="$opaque">
	// a pixel in, so that one it only touches is not in the way
	const sf::Vector2f in = other.position + other.size / 2.0f - nearest;
	const sf::Vector2f way = nearest + in / std::max(1.0f, std::hypot(in.x, in.y)) - from;
<xsl:if test="$lights-looking[@method != 'steps']">	if (lamp.shines == Looks::Tiles || lamp.shines == Looks::Shadows)
	{
		const Outlook outlook = outlookOf(lamp, things, &amp;Thing::opaque, lamp.shines, lamp.shineTile, lamp.light);
		return isTileClear(outlook, outlook.tileOf(from + way));
	}
</xsl:if><xsl:if test="$lights-looking[@method = 'steps']">	if (lamp.shines == Looks::Steps) { return isClearByJumps(lamp, way, other, things, &amp;Thing::opaque); }
</xsl:if>	return std::none_of(things.begin(), things.end(), [&amp;](const Thing* thing)
	{
		return thing-&gt;opaque<xsl:if test="$opaque[count(. | $dying) = count($dying)]"> &amp;&amp; thing-&gt;visible</xsl:if> &amp;&amp; thing != &amp;other &amp;&amp; thing != &amp;lamp &amp;&amp; crosses(from, way, *thing);
	});
</xsl:when><xsl:otherwise>	return true;
</xsl:otherwise></xsl:choose>}

// What there is light enough to see.
inline void lightUp(const std::vector&lt;Thing*&gt;&amp; things)
{
	for (Thing* thing : things)
	{
		if (thing-&gt;dark == Dark::No) { continue; }
		thing-&gt;lit = std::any_of(things.begin(), things.end(), [&amp;](const Thing* lamp) { return lamp-&gt;light &gt; 0<xsl:if test="$lights[count(.. | $dying) = count($dying)]"> &amp;&amp; lamp-&gt;visible</xsl:if> &amp;&amp; lights(*lamp, *thing<xsl:if test="$opaque">, things</xsl:if>); });
<xsl:if test="$darks[normalize-space(.) = 'unseen']">		if (thing-&gt;lit &amp;&amp; thing-&gt;dark == Dark::Unseen) { thing-&gt;dark = Dark::No; }
</xsl:if>	}
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
