<?xml version="1.0" encoding="UTF-8"?>
<!-- ride.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <ride />: carried along by what it stands on, for the rest of the frame: found
     again every frame, by the touch. <collision unless="logs">: a rule passed over
     while the thing is on something of that class too. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="riders" select="($kinds | $outer-groups)/collisions//*[self::ride or self::carry]" />

  <xsl:template match="collision[not(@edge)]/ride" mode="knows" />
  <xsl:template match="collision[not(@edge)]/ride[node()][following-sibling::*]" mode="knows" priority="2">with something done only if it rides</xsl:template>
  <xsl:variable name="shares" select="//collision/ride[node()]" />
  <xsl:template match="ride" mode="verb">
    <xsl:if test="$flowing">
// A thing is taken along by what it is on, at that one's speed and as fast as its
// ground flows. Of several that flow, the one nearest its middle has it.
inline void ride(Thing&amp; thing, const Thing&amp; other)
{
	const sf::Vector2f middle = thing.position + thing.size / 2.0f;
	const sf::Vector2f end = other.position + other.size;
	const float off = !other.flow ? 0 : std::hypot(middle.x - std::clamp(middle.x, other.position.x, end.x), middle.y - std::clamp(middle.y, other.position.y, end.y));
	if (thing.riding != sf::Vector2f{} &amp;&amp; other.flow &amp;&amp; off > thing.off) { return; }
	thing.off = off;
	thing.riding = other.velocity + other.flow.value_or(sf::Vector2f{});
}
</xsl:if>
  </xsl:template>
  <xsl:template match="ride" mode="statement">
    <xsl:param name="thing" />
    <xsl:if test="node()"><xsl:value-of select="concat('if (touches(', $thing, ', other, ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>)) { </xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="$flowing"><xsl:value-of select="concat('ride(', $thing, ', other);')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($thing, '.riding = other.velocity;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="node()"> }</xsl:if>
  </xsl:template>

  <!-- What it rides takes it no further than where it sticks:
       pim.position.x = std::clamp(pim.position.x, 0.0f, windowWidth - pim.size.x); -->
  <xsl:template name="ridden-inside">
    <xsl:variable name="edges" select="collisions/collision[stick]/@edge" />
    <xsl:if test="$edges">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
      <xsl:variable name="each" select="concat($one, substring('->', 1, 2 * boolean(self::group[not(columns or rows)])), substring('.', 1, 1 * not(self::group[not(columns or rows)])))" />
      <xsl:value-of select="$loop" /><xsl:text>&#9;&#9;</xsl:text><xsl:if test="$loop != ''">{&#10;&#9;&#9;&#9;</xsl:if>
      <xsl:for-each select="$edges[. = 'horizontal' or . = 'all'][1]"><xsl:value-of select="concat($each, 'position.x = std::clamp(', $each, 'position.x, 0.0f, windowWidth - ', $each, 'size.x);')" /></xsl:for-each>
      <xsl:for-each select="$edges[. = 'left']"><xsl:value-of select="concat($each, 'position.x = std::max(', $each, 'position.x, 0.0f);')" /></xsl:for-each>
      <xsl:for-each select="$edges[. = 'right']"><xsl:value-of select="concat($each, 'position.x = std::min(', $each, 'position.x, windowWidth - ', $each, 'size.x);')" /></xsl:for-each>
      <xsl:if test="$edges[. = 'horizontal' or . = 'all' or . = 'left' or . = 'right'] and $edges[. = 'all' or . = 'vertical' or . = 'top' or . = 'bottom']"><xsl:text> </xsl:text></xsl:if>
      <xsl:for-each select="$edges[. = 'vertical' or . = 'all'][1]"><xsl:value-of select="concat($each, 'position.y = std::clamp(', $each, 'position.y, 0.0f, windowHeight - ', $each, 'size.y);')" /></xsl:for-each>
      <xsl:for-each select="$edges[. = 'top']"><xsl:value-of select="concat($each, 'position.y = std::max(', $each, 'position.y, 0.0f);')" /></xsl:for-each>
      <xsl:for-each select="$edges[. = 'bottom']"><xsl:value-of select="concat($each, 'position.y = std::min(', $each, 'position.y, windowHeight - ', $each, 'size.y);')" /></xsl:for-each>
      <xsl:text> // carried no further than where it sticks&#10;</xsl:text><xsl:if test="$loop != ''">&#9;&#9;}&#10;</xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- how fast a thing goes: ball.velocity, or motion(frog) where something rides -->
  <xsl:template name="motion">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="$riders or $striders or $whole-speeds"><xsl:value-of select="concat('motion(', $thing, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($thing, '.velocity')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="motion-verb">
    <xsl:call-template name="overlapping-verb" />
    <xsl:if test="$whole-speeds">
// How fast it goes in this tick<xsl:if test="$riders">, what takes it along and all</xsl:if>.
inline sf::Vector2f motion(const Thing&amp; thing) { return thing.pace; }
</xsl:if>
    <xsl:call-template name="pace-verbs" />
    <xsl:if test="not($whole-speeds) and ($riders or $striders)">
// How fast it goes<xsl:if test="$striders"> in this frame</xsl:if><xsl:if test="$riders">, what takes it along and all</xsl:if>.
inline sf::Vector2f motion(const Thing&amp; thing) { return thing.velocity<xsl:if test="$striders"> * thing.stride</xsl:if><xsl:if test="$riders"> + thing.riding</xsl:if>; }
</xsl:if>
  </xsl:template>

  <xsl:variable name="unlesses" select="($kinds[not(parent::map)] | $outer-groups)/collisions//collision/@unless" />
  <xsl:template match="collision/@unless" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">in a map</xsl:when>
      <xsl:when test="not(($kinds[not(parent::map)] | $outer-groups)/@class = string(.))">of a class nothing has</xsl:when>
      <xsl:when test="ancestor::collision/@class = string(.)">of the class it is about</xsl:when>
      <xsl:when test="$pixels and ((ancestor::object | ancestor::group)/collisions/type or ($kinds | $outer-groups)[@class = current()][collisions/type or ancestor::group/collisions/type])">where pictures are touched</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- the groups of groups of that class, and the others -->
  <xsl:variable name="unless-groups" select="$outer-groups[@class = $unlesses]" />
  <xsl:variable name="unless-things" select="$objects[@class = $unlesses or parent::group/@class = $unlesses][not(ancestor::map)]" />
  <xsl:variable name="unless-many" select="($grids | $copied)[@class = $unlesses]" />

  <!-- !touchesAny(frog, logsThings) -->
  <xsl:template match="@unless" mode="test">
    <xsl:param name="thing" />
    <xsl:variable name="of" select="string(.)" />
    <!-- on it only by as much as it takes to ride it -->
    <xsl:variable name="share"><xsl:for-each select="ancestor::*[self::object or self::group]/collisions/collision[@class = $of]/ride[node()][1]"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each></xsl:variable>
    <xsl:for-each select="($unless-groups | $unless-things | $unless-many)[@class = $of or parent::group/@class = $of]">
      <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
      <xsl:choose>
        <xsl:when test="self::object | self::member"><xsl:value-of select="concat('!touches(', $thing, ', ')" /><xsl:apply-templates select="." mode="field" /></xsl:when>
        <xsl:when test="group"><xsl:value-of select="concat('!touchesAny(', $thing, ', ')" /><xsl:apply-templates select="." mode="list" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('!touchesAny(', $thing, ', ')" /><xsl:apply-templates select="." mode="field" /></xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat($share, ')')" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="unless-verbs">
    <xsl:if test="$unlesses or $shares">
      <xsl:variable name="by"><xsl:if test="$shares">, float share = 0</xsl:if></xsl:variable>
      <xsl:variable name="so"><xsl:if test="$shares">, share</xsl:if></xsl:variable>
      <xsl:variable name="one"><xsl:choose><xsl:when test="$boxed">its</xsl:when><xsl:otherwise>one</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="other"><xsl:choose><xsl:when test="$boxed">others</xsl:when><xsl:otherwise>other</xsl:otherwise></xsl:choose></xsl:variable>
// Whether they overlap now<xsl:if test="$shares">, by at least so much of the smaller of the two</xsl:if>.
inline bool touches(const Thing&amp; one, const Thing&amp; other<xsl:value-of select="$by" />)
{
	if (!other.visible<xsl:if test="$untouched"> || !other.touchable</xsl:if>) { return false; }
<xsl:if test="$boxed">	const Box its = touched(one);
	const Box others = touched(other);
</xsl:if><xsl:choose><xsl:when test="$shares">	const float across = std::min(<xsl:value-of select="$one" />.position.x + <xsl:value-of select="$one" />.size.x, <xsl:value-of select="$other" />.position.x + <xsl:value-of select="$other" />.size.x) - std::max(<xsl:value-of select="$one" />.position.x, <xsl:value-of select="$other" />.position.x);
	const float down = std::min(<xsl:value-of select="$one" />.position.y + <xsl:value-of select="$one" />.size.y, <xsl:value-of select="$other" />.position.y + <xsl:value-of select="$other" />.size.y) - std::max(<xsl:value-of select="$one" />.position.y, <xsl:value-of select="$other" />.position.y);
	return across > 0 &amp;&amp; down > 0
		&amp;&amp; across * down >= share * std::min(<xsl:value-of select="$one" />.size.x * <xsl:value-of select="$one" />.size.y, <xsl:value-of select="$other" />.size.x * <xsl:value-of select="$other" />.size.y);
</xsl:when><xsl:otherwise>	return overlap(<xsl:value-of select="$one" />.position.x, <xsl:value-of select="$one" />.size.x, <xsl:value-of select="$other" />.position.x, <xsl:value-of select="$other" />.size.x, 0).from &lt; 0
		&amp;&amp; overlap(<xsl:value-of select="$one" />.position.y, <xsl:value-of select="$one" />.size.y, <xsl:value-of select="$other" />.position.y, <xsl:value-of select="$other" />.size.y, 0).from &lt; 0;
</xsl:otherwise></xsl:choose>}
<xsl:if test="$unless-many">
template &lt;typename Things&gt;
bool touchesAny(const Thing&amp; thing, const Things&amp; things<xsl:value-of select="$by" />)
{
	return std::any_of(things.begin(), things.end(), [&amp;thing<xsl:value-of select="$so" />](const Thing&amp; other) { return touches(thing, other<xsl:value-of select="$so" />); });
}
</xsl:if><xsl:if test="$unless-groups">
template &lt;typename Kind&gt;
bool touchesAny(const Thing&amp; thing, const std::vector&lt;Kind*&gt;&amp; things<xsl:value-of select="$by" />)
{
	return std::any_of(things.begin(), things.end(), [&amp;thing<xsl:value-of select="$so" />](const Thing* other) { return touches(thing, *other<xsl:value-of select="$so" />); });
}
</xsl:if></xsl:if>
  </xsl:template>
</xsl:stylesheet>
