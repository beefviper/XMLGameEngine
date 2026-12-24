<?xml version="1.0" encoding="UTF-8"?>
<!-- hop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <hop>: a step made at once, judged where it lands, refused where that is out
     of the window. In a rule <move> is such a step too, never refused.

     What puts a thing somewhere has moved it: it meets what is there, though
     neither goes anywhere. So each thing knows where the last frame left it.

     With <seconds> it is a leap: so far through the air in that time, touching
     nothing until it lands. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="placing" select="($kinds[not(parent::map)] | $outer-groups)[actions/action/hop or collisions/collision/move or .//timer//move or .//timer//hop[not(seconds)]]
      | //*[self::set or self::inc or self::dec][@variable = 'x' or @variable = 'y' or contains(@variable, '.x') and not(contains(@variable, 'velocity.')) or contains(@variable, '.y') and not(contains(@variable, 'velocity.'))] | $reshaped | $met-anew | //touchable | $mixed[count(. | $steppers) = count($steppers)]
      | $copied[not(velocity)][@class = //collision/@class or @name = //collision/@object][not(//*[self::fire or self::spawn][@object = current()/@name][velocity])]" />

  <xsl:variable name="leaps" select="//hop[seconds][not(ancestor::map)]" />
  <xsl:variable name="leaping" select="($kinds | $outer-groups)[(. | ancestor::group | .//group | .//object)/*[self::actions or self::timers or self::collisions]//hop[seconds]]" />

  <xsl:template match="action/hop | timer/hop | map//collision/hop | hop/@direction | hop/seconds | collision/move | collision/move/@direction" mode="knows" />
  <xsl:template match="hop" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="ancestor::map"><xsl:if test="seconds or x or y or not(contains(' up down left right ', concat(' ', @direction, ' ')))">from cell to cell that takes time, or not to the next</xsl:if></xsl:when>
      <xsl:when test="not(ancestor::action or ancestor::timer)">unknown</xsl:when>
      <xsl:when test="arc or onto">with an arc, or onto a cell</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hop/x | hop/y" mode="knows" />

  <!-- hop(hedgehog, { 0, -cell }), true when it is made -->
  <xsl:template match="hop" mode="refusable">
    <xsl:param name="thing" />
    <xsl:value-of select="concat(substring('hop', 1, 3 * not(seconds)), substring('leap', 1, 4 * boolean(seconds)), '(', $thing, ', ')" />
    <xsl:call-template name="step"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
    <xsl:if test="seconds"><xsl:text>, </xsl:text><xsl:apply-templates select="seconds" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="hop" mode="statement">
    <xsl:param name="thing" />
    <xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>;</xsl:text>
  </xsl:template>

  <!-- { 0, -cell }: up, or up-left by its <x> and <y> -->
  <xsl:template name="step">
    <xsl:param name="thing" />
    <xsl:text>{ </xsl:text>
    <xsl:choose>
      <xsl:when test="contains(@direction, 'left')"><xsl:text>-</xsl:text><xsl:apply-templates select="(. | x)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="wrap" select="4" /></xsl:apply-templates></xsl:when>
      <xsl:when test="contains(@direction, 'right')"><xsl:apply-templates select="(. | x)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:choose>
      <xsl:when test="contains(@direction, 'up')"><xsl:text>-</xsl:text><xsl:apply-templates select="(. | y)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="wrap" select="4" /></xsl:apply-templates></xsl:when>
      <xsl:when test="contains(@direction, 'down')"><xsl:apply-templates select="(. | y)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
    <xsl:text> }</xsl:text>
  </xsl:template>
  <xsl:template match="*" mode="step">
    <xsl:param name="thing" />
    <xsl:param name="wrap" select="0" />
    <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /><xsl:with-param name="wrap" select="$wrap" /></xsl:apply-templates>
  </xsl:template>

  <xsl:template match="hop[seconds]" mode="step" priority="1"><xsl:param name="thing" /><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template></xsl:template>

  <!-- hedgehog.position.y += cell; -->
  <xsl:template match="collision/move" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat($thing, '.position.')" />
    <xsl:choose>
      <xsl:when test="@direction = 'left'">x -= </xsl:when>
      <xsl:when test="@direction = 'right'">x += </xsl:when>
      <xsl:when test="@direction = 'up'">y -= </xsl:when>
      <xsl:otherwise>y += </xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
    <xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:template name="leap-fields"><xsl:if test="$leaps">&#9;std::optional&lt;Leap&gt; leap; // through the air, until it lands&#10;</xsl:if></xsl:template>
  <xsl:template name="leap-type">
    <xsl:if test="$leaps">
      <xsl:text>
// Through the air: so far in all, in so many seconds, flown for so many.
struct Leap
{
	sf::Vector2f step;
	float seconds = 0;
	float flown = 0;
};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="leap-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:if test="(. | ancestor::group)[count(. | $leaping) = count($leaping)]"><xsl:value-of select="concat($indent, $thing, '.leap = {};&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template match="hop" mode="verb">
<xsl:if test="//hop[not(seconds)][not(ancestor::map)]">
// A step made at once: false, and none, where that would be out of the window.
inline bool hop(Thing&amp; thing, sf::Vector2f step)
{
<xsl:if test="$leaps">	if (thing.leap) { return false; }
</xsl:if>	const sf::Vector2f there = thing.position + step;
	if (there.x &lt; 0 || there.y &lt; 0 || there.x + thing.size.x > windowWidth || there.y + thing.size.y > windowHeight) { return false; }
	thing.position = there;
	return true;
}
</xsl:if><xsl:if test="$leaps">
// Off through the air: false, and not, when it is in the air already or would
// come down out of the window.
inline bool leap(Thing&amp; thing, sf::Vector2f step, float seconds)
{
	const sf::Vector2f there = thing.position + step;
	if (thing.leap || there.x &lt; 0 || there.y &lt; 0 || there.x + thing.size.x > windowWidth || there.y + thing.size.y > windowHeight) { return false; }
	thing.leap = Leap{ step, seconds };
	return true;
}

// Those in the air go on; one that lands may touch what it comes down on.
inline void leapOn(const std::vector&lt;Thing*&gt;&amp; things, float elapsed)
{
	for (Thing* thing : things)
	{
		if (!thing->leap<xsl:if test="$dying"> || !thing->visible</xsl:if>) { continue; }
		Leap&amp; leap = *thing->leap;
		const float step = std::min(elapsed, leap.seconds - leap.flown);
		thing->position += leap.step * (step / leap.seconds);
		leap.flown += step;
		if (leap.flown >= leap.seconds - 0.0001f) { thing->leap.reset(); }
	}
}
</xsl:if></xsl:template>
</xsl:stylesheet>
