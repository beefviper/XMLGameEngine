<?xml version="1.0" encoding="UTF-8"?>
<!-- jump.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <jump>height</jump> and <climb direction="up" class="ladder">step</climb>, for what
     <land />s (land.xsl): whether it is on the ground, in a jump or on a ladder is
     its own, and so is how fast its keys would have it go across, which a jump
     waits with until it is down. climb(), once a frame, takes what climbs up or
     down the ladder it is at, by what its keys held ask for. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="jumps" select="($kinds | $outer-groups)//jump" />
  <xsl:variable name="climbs" select="($kinds | $outer-groups)/actions/action/climb" />
  <xsl:variable name="climbers" select="$climbs/../../.." />
  <xsl:variable name="footed" select="($kinds | $outer-groups)[$jumps or $climbs][.//land]" />
  <!-- begun by a rule, not by a key: one ladder, and it lets go -->
  <xsl:key name="action-keys" match="input//trigger" use="@action" />
  <xsl:variable name="climbs-once" select="$climbs[not(key('action-keys', ../@name))]" />
  <!-- what they climb, and what they may step off onto -->
  <xsl:variable name="ladders" select="($kinds | $outer-groups)[@class = $climbs/@class or ancestor::group/@class = $climbs/@class]" />
  <xsl:variable name="floors" select="($kinds | $outer-groups)[@class = $climbers/collisions/collision[.//land]/@class or ancestor::group/@class = $climbers/collisions/collision[.//land]/@class or @name = $climbers/collisions/collision[.//land]/@object]" />

  <xsl:template match="action/jump | action/climb | climb/@direction | climb/@class" mode="knows" />
  <xsl:template match="action/jump | action/climb" mode="knows" priority="1">
    <xsl:variable name="its" select="../../.." />
    <xsl:choose>
      <xsl:when test="ancestor::map">in a map</xsl:when>
      <xsl:when test="not(($its | $its/ancestor::group)/collisions//land)">of what never lands</xsl:when>
      <xsl:when test="self::climb and ($its//grip or $its/ancestor::group/grip)">of what slides to a stop</xsl:when>
      <xsl:when test="self::jump and not($its/acceleration/y or $its/ancestor::group/acceleration/y)">of what does not fall</xsl:when>
      <xsl:when test="self::climb and not(@class = $ladders/@class)">of a ladder that is not there</xsl:when>
      <xsl:when test="self::climb and $its/actions/action/climb/@class != @class">up one and down another</xsl:when>
      <xsl:when test="self::climb and ../*[2] and not(count(. | $climbs-once) = count($climbs-once))">beside something else</xsl:when>
      <xsl:when test="self::climb and count(. | $climbs-once) = count($climbs-once) and $its/actions/action/climb[not(count(. | $climbs-once) = count($climbs-once))]">by its rules and its keys</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- true when it is off the ground -->
  <xsl:template match="jump" mode="refusable">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('jump(', $thing, ', ')" /><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="jump" mode="statement">
    <xsl:param name="thing" />
    <xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:template name="foot-fields">
    <xsl:if test="$footed">
      <xsl:text>&#9;bool grounded = false; // on something it landed on&#10;</xsl:text>
      <xsl:if test="$jumps">&#9;bool jumping = false; // until it lands&#10;</xsl:if>
      <xsl:if test="$climbs">
        <xsl:text>	bool climbing = false;
	float climb = 0; // how fast it would go down a ladder, or up when less than 0
	bool ladder = false;
	bool floor = false; // what is climbed to can be stood on
</xsl:text>
        <xsl:if test="$climbs-once">&#9;bool once = false; // lets go at the end of the ladder, whatever is there&#10;</xsl:if>
      </xsl:if>
      <xsl:text>&#9;float across = 0; // as fast as its keys would have it go&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- what never changes, as it is made -->
  <xsl:template name="foot-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:if test="$climbs">
      <xsl:if test="count((. | parent::group[current()/self::member]) | $ladders) = count($ladders)"><xsl:value-of select="concat($indent, $thing, '.ladder = true;&#10;')" /></xsl:if>
      <xsl:if test="count((. | parent::group[current()/self::member]) | $floors) = count($floors)"><xsl:value-of select="concat($indent, $thing, '.floor = true;&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="off-feet">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:if test="count((. | ancestor::group) | $footed) &lt; count(. | ancestor::group) + count($footed)"><xsl:value-of select="concat($indent, 'offFeet(', $thing, ');&#10;')" /></xsl:if>
  </xsl:template>

  <!-- ivy.climb = (ivy.down ? climbstep : 0.0f) - (ivy.up ? climbstep : 0.0f); climb(ivy, playingThings, elapsed); -->
  <xsl:template match="object | group" mode="climb-call">
    <xsl:param name="list" />
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="it"><xsl:value-of select="$one" /><xsl:choose><xsl:when test="$loop != '' and not(columns or rows or @copies)">-></xsl:when><xsl:otherwise>.</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="in" select="concat('&#9;&#9;', substring('&#9;', 1, 1 * ($loop != '')))" />
    <xsl:choose><xsl:when test="actions/action/climb[count(. | $climbs-once) = count($climbs-once)]">
    <xsl:if test="$loop != ''"><xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { climb(')" /><xsl:apply-templates select="." mode="it" /><xsl:value-of select="concat(', ', $list, ', elapsed); }&#10;')" /></xsl:if>
    <xsl:if test="$loop = ''"><xsl:value-of select="concat('&#9;&#9;climb(', $one, ', ', $list, ', elapsed);&#10;')" /></xsl:if>
    </xsl:when><xsl:otherwise>
    <xsl:value-of select="$loop" /><xsl:if test="$loop != ''">&#9;&#9;{&#10;</xsl:if>
    <xsl:value-of select="concat($in, $it, 'climb = ')" />
    <xsl:call-template name="held-sum"><xsl:with-param name="on" select="actions/action/climb[@direction = 'down']" /><xsl:with-param name="back" select="actions/action/climb[@direction = 'up']" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
    <xsl:value-of select="concat(';&#10;', $in, 'climb(')" /><xsl:apply-templates select="." mode="it" /><xsl:value-of select="concat(', ', $list, ', elapsed);&#10;')" />
    <xsl:if test="$loop != ''">&#9;&#9;}&#10;</xsl:if>
    </xsl:otherwise></xsl:choose>
  </xsl:template>
  <xsl:template match="climb" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('climbOnce(', $thing, ', ', substring('-', 1, 1 * (@direction = 'up')))" /><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /><xsl:with-param name="wrap" select="3" /></xsl:apply-templates><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template name="jump-verbs">
    <xsl:if test="$footed">
// As it starts: on nothing, and asked for nothing.
inline void offFeet(Thing&amp; thing)
{
	thing.grounded = false;
<xsl:if test="$jumps">	thing.jumping = false;
</xsl:if><xsl:if test="$climbs">	thing.climbing = false;
	thing.climb = 0;
</xsl:if><xsl:if test="$climbs-once">	thing.once = false;
</xsl:if>	thing.across = 0;
}
</xsl:if>
  </xsl:template>
  <xsl:template match="jump[not(parent::moves)]" mode="verb">
// Up off the ground, as fast as takes it that high against what pulls it down;
// false when it is not on the ground.
inline bool jump(Thing&amp; thing, float height)
{
	if (!thing.grounded<xsl:if test="$climbs"> || thing.climbing</xsl:if>) { return false; }
	thing.velocity.y = -std::sqrt(2 * thing.acceleration.y * height);
	thing.grounded = false;
	thing.jumping = true;
	return true;
}
</xsl:template>
  <xsl:template match="climb" mode="verb">
    <xsl:variable name="stacked" select="$ladders[columns or rows or member[2] or @copies]" />
    <xsl:variable name="there"><xsl:if test="$dying"> &amp;&amp; other.visible</xsl:if><xsl:if test="$rooms"> &amp;&amp; other.here</xsl:if></xsl:variable>
// Whether its middle is at a ladder, and its feet on it or at an end of it.
inline bool isAt(const Thing&amp; thing, const Thing&amp; other)
{
	const float middle = thing.position.x + thing.size.x / 2;
	const float feet = thing.position.y + thing.size.y;
	return other.ladder<xsl:value-of select="$there" /> &amp;&amp; middle >= other.position.x &amp;&amp; middle &lt;= other.position.x + other.size.x
		&amp;&amp; feet >= other.position.y - 0.5f &amp;&amp; feet &lt;= other.position.y + other.size.y + 0.5f;
}

// Whether there is something under any of it to stand on, that high or nearly.
inline bool floorAt(const Thing&amp; thing, float height, const std::vector&lt;Thing*&gt;&amp; things)
{
	return std::any_of(things.begin(), things.end(), [&amp;thing, height](const Thing* its)
	{
		const Thing&amp; other = *its;
		return other.floor<xsl:value-of select="$there" /> &amp;&amp; thing.position.x &lt; other.position.x + other.size.x &amp;&amp; other.position.x &lt; thing.position.x + thing.size.x
			&amp;&amp; std::abs(other.position.y - height) &lt;= 2;
	});
}

<xsl:if test="$climbs-once">// By itself, up or down the next ladder it is at, as far as that goes.
inline void climbOnce(Thing&amp; thing, float step)
{
	thing.climb = step;
	thing.once = true;
}

</xsl:if>// Up or down the ladder it is at. From the ground it gets on, in the middle of it,
// and nothing pulls it down there; at an end it steps off, unless there is nothing
// to stand on.
inline void climb(Thing&amp; thing, const std::vector&lt;Thing*&gt;&amp; things, float elapsed)
{
	const auto found = std::find_if(things.begin(), things.end(), [&amp;thing](const Thing* other) { return isAt(thing, *other); });
	if (found == things.end())
	{
		thing.climbing = false;
		return;
	}
	const Thing&amp; ladder = **found;
	<xsl:if test="not($stacked)">const </xsl:if>float top = ladder.position.y;
	<xsl:if test="not($stacked)">const </xsl:if>float bottom = top + ladder.size.y;
<xsl:if test="$stacked">	// pieces one on another are one ladder
	for (bool more = true; more;)
	{
		more = false;
		for (const Thing* its : things)
		{
			const Thing&amp; other = *its;
			if (!other.ladder<xsl:if test="$dying"> || !other.visible</xsl:if><xsl:if test="$rooms"> || !other.here</xsl:if> || std::abs(other.position.x - ladder.position.x) > 0.5f) { continue; }
			const float end = other.position.y + other.size.y;
			if (std::abs(other.position.y - bottom) &lt;= 0.5f) { bottom = end; more = true; }
			else if (std::abs(end - top) &lt;= 0.5f) { top = other.position.y; more = true; }
		}
	}
</xsl:if>	const float feet = thing.position.y + thing.size.y;
	if (!thing.climbing)
	{
		const bool goes = (thing.climb &lt; 0 &amp;&amp; feet > top + 0.5f) || (thing.climb > 0 &amp;&amp; feet &lt; bottom - 0.5f);
		if (!goes || !thing.grounded) { return; }
		thing.climbing = true;
<xsl:if test="$jumps">		thing.jumping = false;
</xsl:if>		thing.position.x = ladder.position.x + (ladder.size.x - thing.size.x) / 2;
	}
	const float next = std::clamp(feet + thing.climb * elapsed, top, bottom);
	thing.velocity = { 0, (next - feet) / elapsed };
	if ((thing.climb &lt; 0 &amp;&amp; next &lt;= top &amp;&amp; <xsl:if test="$climbs-once">(thing.once || </xsl:if>floorAt(thing, top, things)<xsl:if test="$climbs-once">)</xsl:if>) || (thing.climb > 0 &amp;&amp; next >= bottom &amp;&amp; <xsl:if test="$climbs-once">(thing.once || </xsl:if>floorAt(thing, bottom, things)<xsl:if test="$climbs-once">)</xsl:if>))
	{
		thing.climbing = false;
<xsl:if test="$climbs-once">		if (thing.once) { thing.climb = 0; }
		thing.once = false;
</xsl:if>		thing.velocity.x = thing.across;
	}
}
</xsl:template>
</xsl:stylesheet>
