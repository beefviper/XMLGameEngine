<?xml version="1.0" encoding="UTF-8"?>
<!-- pulls.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <sums><pulls>: how what a thing gains in speed is added up over a frame. How much of
     it comes before the move and how much after is all there is to it: half and half
     (exact), all after (euler) or all before (symplectic). With verlet, the usual way, a
     <pull> is looked at again where the move ended, for the second half.
     <speeds method="pixels">: what goes, goes whole pixels a tick. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="sums/pulls | sums/pulls/@class | sums/pulls/@method | sums/speeds/@method" mode="knows" />
  <xsl:template match="sums/speeds" mode="knows" priority="1"><xsl:if test="@method = 'pixels' and $small-steps">in small steps</xsl:if></xsl:template>

  <xsl:variable name="ways-to-pull" select="/game/sums/pulls" />
  <xsl:variable name="usual-pull"><xsl:choose>
    <xsl:when test="$ways-to-pull[not(@class)]"><xsl:value-of select="$ways-to-pull[not(@class)]/@method" /></xsl:when>
    <xsl:otherwise>verlet</xsl:otherwise>
  </xsl:choose></xsl:variable>

  <!-- when a thing gains its speed: in halves, before it moves, after it, or each its own share -->
  <xsl:variable name="gains-when"><xsl:choose>
    <xsl:when test="$ways-to-pull[@class] and $ways-to-pull[@method = 'euler' or @method = 'symplectic']">each</xsl:when>
    <xsl:when test="$usual-pull = 'euler'">after</xsl:when>
    <xsl:when test="$usual-pull = 'symplectic'">before</xsl:when>
    <xsl:otherwise>halves</xsl:otherwise>
  </xsl:choose></xsl:variable>
  <!-- of so many seconds, those that count now -->
  <xsl:variable name="gained-span"><xsl:if test="$gains-when = 'each'">, bool before</xsl:if></xsl:variable>
  <xsl:variable name="gained-of"><xsl:choose><xsl:when test="$gains-when = 'each'">shareOf(*thing, seconds, before)</xsl:when><xsl:otherwise>seconds</xsl:otherwise></xsl:choose></xsl:variable>

  <xsl:template match="object | group | member" mode="pull-way">
    <xsl:variable name="class" select="(ancestor-or-self::*/@class)[last()]" />
    <xsl:choose>
      <xsl:when test="$ways-to-pull[@class = $class]"><xsl:value-of select="$ways-to-pull[@class = $class]/@method" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$usual-pull" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="pulled-twice" select="$pulled and ($usual-pull = 'verlet' or $ways-to-pull/@method = 'verlet')" />

  <xsl:template name="pull-fields">
    <xsl:if test="$gains-when = 'each'">&#9;float early = 0.5f; // the share of what it gains in speed that comes before it moves&#10;</xsl:if>
    <xsl:if test="$pulled-twice">&#9;const Thing* drawnTo = nullptr; // what pulls it, how hard, and what that came to&#10;&#9;float pull = 0;&#10;&#9;sf::Vector2f pulled;&#10;</xsl:if>
    <xsl:if test="$whole-speeds">&#9;sf::Vector2f pace; // how fast it goes in this tick, in whole pixels&#10;&#9;sf::Vector2f paced; // and the speed that came from&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="pull-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:if test="$gains-when = 'each'">
      <xsl:variable name="way"><xsl:apply-templates select="." mode="pull-way" /></xsl:variable>
      <xsl:if test="$way = 'euler'"><xsl:value-of select="concat($indent, $thing, '.early = 1.0f / 1024; // before it moves it only leans that way&#10;')" /></xsl:if>
      <xsl:if test="$way = 'symplectic'"><xsl:value-of select="concat($indent, $thing, '.early = 1;&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- changeSpeeds(all, halfway); before the move, or after it -->
  <xsl:template name="gain-call">
    <xsl:param name="verb" />
    <xsl:param name="list" />
    <xsl:param name="before" select="false()" />
    <xsl:variable name="leans" select="$gains-when = 'after' and $touches" />
    <xsl:if test="$leans or $gains-when = 'halves' or $gains-when = 'each' or ($gains-when = 'before') = $before">
      <xsl:value-of select="concat('&#9;&#9;', $verb, '(', $list, ', ')" />
      <xsl:choose>
        <xsl:when test="$gains-when = 'halves'">halfway</xsl:when>
        <xsl:when test="$gains-when = 'each'"><xsl:value-of select="concat('whole, ', $before)" /></xsl:when>
        <xsl:when test="$leans and $before">whole / 1024</xsl:when>
        <xsl:when test="$leans">whole * 1023 / 1024</xsl:when>
        <xsl:otherwise>whole</xsl:otherwise>
      </xsl:choose>
      <xsl:text>);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="gain-span">
    <xsl:param name="what" />
    <xsl:choose>
      <xsl:when test="$gains-when = 'halves'">
        <xsl:value-of select="concat('&#9;&#9;// half the ', $what, '&#10;')" />
        <xsl:text>&#9;&#9;const float halfway = elapsed / 2;&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#9;&#9;// what is gained in speed comes </xsl:text>
        <xsl:choose>
          <xsl:when test="$gains-when = 'each'">before the move, after it or half and half: each its own way</xsl:when>
          <xsl:when test="$gains-when = 'after' and $touches">after the move; before it, a thing only
		// leans that way, so that what stands on something still touches it</xsl:when>
          <xsl:otherwise>all <xsl:value-of select="$gains-when" /> the move</xsl:otherwise>
        </xsl:choose>
        <xsl:text>&#10;&#9;&#9;const float whole = elapsed;&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- before the verbs that gain or lose speed -->
  <xsl:template name="pull-verbs">
    <xsl:if test="$gains-when = 'each' and ($gaining or $felt or $dragged or $flying)">
// Of so many seconds, those in which a thing gains speed before it moves, or after it.
inline float shareOf(const Thing&amp; thing, float seconds, bool before)
{
	return seconds * (before ? thing.early : 1 - thing.early);
}
</xsl:if>
  </xsl:template>

  <!-- after wayTo -->
  <xsl:template name="pulled-twice-verbs">
    <xsl:if test="$pulled-twice">
// What another gives it in speed each second, kept to be looked at again (pullAgain).
inline sf::Vector2f pullOf(Thing&amp; thing, const Thing* other, float push)
{
	thing.drawnTo = other;
	thing.pull = push;
	thing.pulled = wayTo(thing, other) * push;
	return thing.pulled;
}

// The same from where the move ended, for the second half of what is gained: so what
// goes round another stays on its way round.
inline void pullAgain(const std::vector&lt;Thing*&gt;&amp; things)
{
	for (Thing* thing : things)
	{
		if (!thing->drawnTo) { continue; }
		const sf::Vector2f now = wayTo(*thing, thing->drawnTo) * thing->pull;
		thing->acceleration += now - thing->pulled;
		thing->pulled = now;
	}
}
</xsl:if>
  </xsl:template>

  <xsl:template name="pace-verbs">
    <xsl:if test="$whole-speeds">
// So far in a tick, in whole pixels: what goes less than one goes one every few ticks.
// In the others it only leans that way, so that what stands on something still touches it.
inline float wholePixels(float distance, unsigned ticks)
{
	const float far = std::abs(distance);
	if (far &gt;= 1) { return std::copysign(std::round(far + 0.001f), distance); } // the faster when right between two
	if (far &lt; 0.0001f || ticks % static_cast&lt;unsigned&gt;(std::lround(1 / far - 0.001f)) != 0) { return distance * 1e-6f; }
	return distance &lt; 0 ? -1.0f : 1.0f;
}

// How fast each goes in the next `seconds` of a tick; of one that is on its way, only
// when a touch has sent it another.
inline void setPaces(const std::vector&lt;Thing*&gt;&amp; things, float seconds, unsigned ticks, bool onWay = false)
{
	if (seconds &lt;= 0) { return; }
	const auto paceOf = [&amp;](sf::Vector2f velocity)
	{
		return sf::Vector2f{ wholePixels(velocity.x * seconds, ticks), wholePixels(velocity.y * seconds, ticks) } / seconds;
	};
	for (Thing* thing : things)
	{
		const sf::Vector2f goes = thing->velocity<xsl:if test="$striders"> * thing->stride</xsl:if><xsl:if test="$riders"> + thing->riding</xsl:if>;
		if (onWay &amp;&amp; thing->paced == goes) { continue; }
		thing->paced = goes;
		thing->pace = paceOf(thing->velocity<xsl:if test="$striders"> * thing->stride</xsl:if>)<xsl:if test="$riders"> + paceOf(thing->riding)</xsl:if>;
	}
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
