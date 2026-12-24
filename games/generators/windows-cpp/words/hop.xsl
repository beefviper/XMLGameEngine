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

  <xsl:template match="action/hop | timer/hop | hunt/hop | hop[seconds]/arc | map//collision/hop | hop/@direction | hop/seconds | collision/move | collision/move/@direction" mode="knows" />
  <xsl:template match="hop" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="ancestor::map"><xsl:if test="seconds or x or y or not(contains(' up down left right ', concat(' ', @direction, ' ')))">from cell to cell that takes time, or not to the next</xsl:if></xsl:when>
      <xsl:when test="not(ancestor::action or ancestor::timer)">unknown</xsl:when>
      <xsl:when test="onto">onto a cell</xsl:when>
      <xsl:when test="arc and ($flying or not(seconds))">with an arc that takes no time, or beside what flies</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hop/x | hop/y" mode="knows" />

  <!-- hop(hedgehog, { 0, -cell }), true when it is made -->
  <xsl:template match="hop" mode="refusable">
    <xsl:param name="thing" />
    <xsl:value-of select="concat(substring('hop', 1, 3 * not(seconds)), substring('leap', 1, 4 * boolean(seconds)), '(', $thing, ', ')" />
    <xsl:call-template name="step"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
    <xsl:if test="seconds"><xsl:text>, </xsl:text><xsl:apply-templates select="seconds" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:if>
    <xsl:if test="arc"><xsl:text>, </xsl:text><xsl:apply-templates select="arc" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:if>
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

  <xsl:variable name="arcs" select="$leaps/arc" />
  <xsl:template name="leap-fields">
    <xsl:if test="$leaps">&#9;std::optional&lt;Leap&gt; leap; // through the air, until it lands&#10;</xsl:if>
    <xsl:if test="$mirrors">&#9;std::optional&lt;Side&gt; mirror; // its picture is the other way round while it goes this way&#10;&#9;Side toward = Side::Right; // it leapt last&#10;</xsl:if>
  </xsl:template>

  <!-- <mirror>left</mirror>: its pictures are of it going right -->
  <xsl:variable name="mirrors" select="$objects/mirror" />
  <xsl:template match="object/mirror" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of what is in a map</xsl:when>
      <xsl:when test="not(..//hop/seconds) or ..//hop[not(seconds)] or ../velocity or ../facing or ..//move or $headings">of what goes by more than leaps, or beside what turns</xsl:when>
      <xsl:when test="not(../collisions/hitbox) and ../collisions/type">of what is touched where it is drawn</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="mirror-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="mirror"><xsl:value-of select="concat($indent, $thing, '.mirror = Side::')" /><xsl:call-template name="capital"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="leap-type">
    <xsl:if test="$mirrors and not($walkers)"><xsl:call-template name="side-type" /></xsl:if>
    <xsl:if test="$leaps">
      <xsl:text>
// Through the air: so far in all, in so many seconds, flown for so many.
struct Leap
{
	sf::Vector2f step;
	float seconds = 0;
</xsl:text><xsl:if test="$arcs">&#9;float height = 0; // over the way there, halfway&#10;</xsl:if><xsl:text>	float flown = 0;
};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="leap-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:if test="(. | ancestor::group)[count(. | $leaping) = count($leaping)]"><xsl:value-of select="concat($indent, $thing, '.leap = {};&#10;')" /><xsl:if test="$arcs"><xsl:value-of select="concat($indent, $thing, '.altitude = 0;&#10;')" /></xsl:if></xsl:if>
    <xsl:if test="mirror"><xsl:value-of select="concat($indent, $thing, '.toward = Side::Right;&#10;')" /></xsl:if>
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
inline bool leap(Thing&amp; thing, sf::Vector2f step, float seconds<xsl:if test="$arcs">, float height<xsl:if test="$leaps[not(arc)]"> = 0</xsl:if></xsl:if>)
{
	const sf::Vector2f there = thing.position + step;
	if (thing.leap || there.x &lt; 0 || there.y &lt; 0 || there.x + thing.size.x > windowWidth || there.y + thing.size.y > windowHeight) { return false; }
	thing.leap = Leap{ step, seconds<xsl:if test="$arcs">, height</xsl:if> };
<xsl:if test="$mirrors">	if (step.x != 0) { thing.toward = step.x &lt; 0 ? Side::Left : Side::Right; }
</xsl:if>	return true;
}
<xsl:if test="//hunt/hop">
// Off through the air the one of four ways that comes down nearest to that.
inline bool leapAfter(Thing&amp; thing, const Thing&amp; quarry, sf::Vector2f step, float seconds<xsl:if test="$arcs">, float height<xsl:if test="$leaps[not(arc)]"> = 0</xsl:if></xsl:if>)
{
<xsl:if test="$dying">	if (!quarry.visible) { return false; }
</xsl:if>	const sf::Vector2f away = thing.position + thing.size / 2.0f - (quarry.position + quarry.size / 2.0f);
	std::optional&lt;sf::Vector2f&gt; best;
	float nearest = std::numeric_limits&lt;float&gt;::infinity();
	for (const sf::Vector2f way : <xsl:choose><xsl:when test="//hunt/hop[not(x)]">{ sf::Vector2f{ 0, -step.y }, { -step.x, 0 }, { 0, step.y }, { step.x, 0 } }</xsl:when><xsl:otherwise>{ -step, sf::Vector2f{ step.x, -step.y }, { -step.x, step.y }, step }</xsl:otherwise></xsl:choose>)
	{
		const sf::Vector2f there = thing.position + way;
		if (there.x &lt; 0 || there.y &lt; 0 || there.x + thing.size.x > windowWidth || there.y + thing.size.y > windowHeight) { continue; }
		const sf::Vector2f off = away + way;
		const float far = off.x * off.x + off.y * off.y;
		if (far &lt; nearest)
		{
			nearest = far;
			best = way;
		}
	}
	return best &amp;&amp; leap(thing, *best, seconds<xsl:if test="$arcs">, height</xsl:if>);
}
</xsl:if>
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
<xsl:if test="$arcs">		const float share = std::min(leap.flown / leap.seconds, 1.0f);
		thing->altitude = 4 * leap.height * share * (1 - share);
</xsl:if>		if (leap.flown >= leap.seconds - 0.0001f) { thing->leap.reset(); }
	}
}
</xsl:if></xsl:template>
</xsl:stylesheet>
