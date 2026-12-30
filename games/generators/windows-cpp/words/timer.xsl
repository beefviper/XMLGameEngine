<?xml version="1.0" encoding="UTF-8"?>
<!-- timer.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <timer>, <after> so many seconds or <every> so many: what is left of its wait,
     less each frame. A state's counts while the state is on top, and is whole again
     when the state is pushed. A thing's is a number of its record, and counts while
     the thing is in play; one that follows a look, while the thing shows it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:template match="state/timers | timers/timer | timer/@name | timer/after | timer/every | object/timers | group[not(group)]/timers | timer/@sprite" mode="knows" />
  <!-- <shifts>: the timers of its members looked at in turn -->
  <xsl:variable name="shared-out" select="$kinds/shifts[../timers]" />
  <xsl:template match="object/shifts | group/shifts" mode="knows" priority="5" />
  <xsl:template name="shift-type">
    <xsl:if test="$shared-out">
// Those of a group take turns to have their timers looked at: in each tick (a sixtieth
// of a second) one in so many of them, in the order they are asked about.
class Shifts
{
public:
	void nextFrame(float elapsed)
	{
		played += ticks;
		owed += elapsed * 60;
		ticks = static_cast&lt;int&gt;(owed + 0.0001f);
		owed -= static_cast&lt;float&gt;(ticks);
		number = 0;
	}

	bool isTurnOfNext(int shifts)
	{
		const int its = number++ % shifts;
		return (its + shifts - played % shifts) % shifts &lt; ticks;
	}

private:
	float owed = 0;
	int played = 0;
	int ticks = 0; // in this frame
	int number = 0; // asked about in this frame
};
</xsl:if>
  </xsl:template>

  <xsl:template match="map//timers | states/objects//timers" mode="knows" priority="2"><xsl:if test="not(parent::group/parent::map)">of what is in a map, or in every state</xsl:if></xsl:template>
  <xsl:template match="object/timers/timer/condition | group/timers/timer/condition" mode="knows" priority="2" />
  <xsl:template match="timer/every[number(.) &lt;= 0]" mode="knows" priority="1">of no time</xsl:template>

  <!-- titleTimer, or titleTimer2 of several -->
  <xsl:template match="timer" mode="clock">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="ancestor::state/@name" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="@name"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:when>
      <xsl:otherwise>Timer<xsl:if test="../timer[2]"><xsl:value-of select="count(preceding-sibling::timer) + 1" /></xsl:if></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- timer, takenTimer by the look it follows, timer2 of several -->
  <xsl:template match="object/timers/timer | group/timers/timer" mode="clock">
    <xsl:variable name="after" select="@name | @sprite[not(../@name)]" />
    <xsl:variable name="same" select="../timer[string(@name) = string(current()/@name) and string(@sprite) = string(current()/@sprite)]" />
    <xsl:if test="$after"><xsl:call-template name="camel"><xsl:with-param name="name" select="$after" /></xsl:call-template>T</xsl:if>
    <xsl:if test="not($after)">t</xsl:if>
    <xsl:text>imer</xsl:text>
    <xsl:variable name="beside" select="ancestor::group[last()]//group/timers[timer[not(@name or @sprite)][2]]" />
    <xsl:if test="$same[2] or $beside and not(@name or @sprite)"><xsl:value-of select="count(preceding-sibling::timer[count(. | $same) = count($same)]) + 1" /></xsl:if>
  </xsl:template>
  <!-- titleTimer = 10; lamb.takenTimer = 0.25f; and with $whole as its record says it,
       where nothing is drawn yet nor is another thing's number there to be read -->
  <xsl:template match="timer" mode="set-off">
    <xsl:param name="thing" />
    <xsl:param name="whole" select="false()" />
    <xsl:if test="$thing"><xsl:value-of select="concat($thing, '.')" /></xsl:if>
    <xsl:apply-templates select="." mode="clock" /><xsl:text> = </xsl:text>
    <xsl:choose>
      <xsl:when test="$whole and (.//random or (after | every)/descendant-or-self::*[not(*)][string(number(.)) = 'NaN' and (contains(., '.') or key('scene-number', normalize-space(.)))])">0</xsl:when>
      <xsl:otherwise><xsl:apply-templates select="after | every" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:text>;</xsl:text>
  </xsl:template>

  <!-- void lambTimers(Lamb& lamb, float elapsed); -->
  <!-- groups of a group that all wait alike do it as one: meteorTimers -->
  <xsl:variable name="clocked-ids">
    <xsl:for-each select="$outer-groups[group[2]][not(group/group)][not(group[not(timers)] or group/timers//become[not(@object)] and group[count(. | $with-looks) != count($with-looks)])]">
      <xsl:variable name="first"><xsl:apply-templates select="group[1]/timers" mode="said" /></xsl:variable>
      <xsl:variable name="others"><xsl:for-each select="group[position() &gt; 1]/timers"><xsl:variable name="its"><xsl:apply-templates select="." mode="said" /></xsl:variable><xsl:if test="string($its) != string($first)">x</xsl:if></xsl:for-each></xsl:variable>
      <xsl:if test="$others = ''"><xsl:value-of select="concat(' ', generate-id(), ' ')" /></xsl:if>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="clocked-as-one" select="$outer-groups[contains($clocked-ids, concat(' ', generate-id(), ' '))]" />
  <!-- and those further apart in it do what the first of them does, named as the
       groups they are in all are: armedTimers -->
  <xsl:variable name="timers-said">
    <xsl:for-each select="$kinds[self::group][timers/timer][ancestor::group[2]][not(timers//become)][count(.. | $clocked-as-one) != count($clocked-as-one)]">
      <its id="{generate-id()}" of="{generate-id(ancestor::group[last()])}" in="{../@name}"><xsl:apply-templates select="timers" mode="said" /></its>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="clocked-alike">
    <xsl:for-each select="exsl:node-set($timers-said)/its">
      <xsl:variable name="alike" select="../its[@of = current()/@of and string(.) = string(current())]" />
      <xsl:if test="$alike[2]"><its id="{@id}" first="{$alike[1]/@id}"><xsl:if test="not($alike[@in != current()/@in])"><xsl:attribute name="in"><xsl:value-of select="@in" /></xsl:attribute></xsl:if></its></xsl:if>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="alike-clocks" select="exsl:node-set($clocked-alike)/its" />
  <xsl:variable name="clocked" select="$kinds[timers/timer][count(.. | $clocked-as-one) != count($clocked-as-one)][not(generate-id() = $alike-clocks/@id)] | $kinds[generate-id() = $alike-clocks/@first] | $clocked-as-one" />
  <xsl:variable name="clocked-calls" select="$clocked | $kinds[generate-id() = $alike-clocks/@id]" />
  <xsl:template name="clocked-name">
    <xsl:variable name="alike" select="$alike-clocks[@id = generate-id(current())]" />
    <xsl:choose>
      <xsl:when test="$alike/@in"><xsl:call-template name="camel"><xsl:with-param name="name" select="$alike/@in" /></xsl:call-template>Timers</xsl:when>
      <xsl:when test="$alike"><xsl:for-each select="$kinds[generate-id() = $alike/@first]"><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'Timers'" /></xsl:call-template></xsl:for-each></xsl:when>
      <xsl:otherwise><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'Timers'" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="clocked-head">
    <xsl:param name="class" select="''" />
    <xsl:value-of select="$class" /><xsl:call-template name="clocked-name" /><xsl:text>(</xsl:text>
    <xsl:if test="self::group"><xsl:apply-templates select="." mode="type" />&amp; <xsl:apply-templates select="." mode="one" />, </xsl:if>
    <xsl:text>float elapsed)</xsl:text>
  </xsl:template>
  <xsl:template match="object | group" mode="clocked">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:variable name="kind" select="." />
    <xsl:text>&#10;&#9;void </xsl:text><xsl:call-template name="clocked-head"><xsl:with-param name="class" select="'Game::'" /></xsl:call-template><xsl:text>&#10;&#9;{&#10;</xsl:text>
    <xsl:variable name="shifts" select="(self::*[not(group)] | group[1])/shifts" />
    <xsl:if test="$shifts"><xsl:value-of select="concat('&#9;&#9;const bool isItsTurn = shifts.isTurnOfNext(', normalize-space($shifts), ');&#10;')" /></xsl:if>
    <xsl:if test="hidden or .//die or .//despawn or .//off or descendant-or-self::*[count(. | $dying) = count($dying)]"><xsl:value-of select="concat('&#9;&#9;if (!', $one, '.visible) { return; }&#10;')" /></xsl:if>
    <xsl:if test="count(. | $roomed) = count($roomed) and .//sprite"><xsl:value-of select="concat('&#9;&#9;if (!', $one, '.here) { return; }&#10;')" /></xsl:if>
    <xsl:if test="$shifts"><xsl:value-of select="concat('&#9;&#9;', $one, '.untold += elapsed;&#10;&#9;&#9;if (!isItsTurn) { return; }&#10;&#9;&#9;elapsed = std::exchange(', $one, '.untold, 0.0f); // since its last turn&#10;')" /></xsl:if>
    <xsl:if test="shape"><xsl:value-of select="concat('&#9;&#9;if (', $one, '.gone || ', $one, '.map != &amp;')" /><xsl:apply-templates select=".." mode="field" /><xsl:text>) { return; }&#10;</xsl:text><xsl:for-each select="timers/timer[every]"><xsl:variable name="clock"><xsl:value-of select="concat($one, '.')" /><xsl:apply-templates select="." mode="clock" /></xsl:variable><xsl:value-of select="concat('&#9;&#9;if (', $clock, ' &lt;= 0) { ')" /><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="thing" select="string($one)" /></xsl:apply-templates><xsl:text> } // it has just come&#10;</xsl:text></xsl:for-each></xsl:if>
    <xsl:for-each select="self::*[not(group)]/timers/timer | group[1]/timers/timer">
      <xsl:variable name="sprite" select="@sprite" />
      <xsl:variable name="shows"><xsl:if test="$sprite"><xsl:value-of select="concat($one, '.look == ')" /><xsl:for-each select="$kind"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each></xsl:if></xsl:variable>
      <xsl:choose>
        <xsl:when test="$sprite and after"><xsl:apply-templates select="." mode="run"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="and" select="concat($shows, ' &amp;&amp; ')" /></xsl:apply-templates></xsl:when>
        <xsl:when test="$sprite">
          <xsl:value-of select="concat('&#9;&#9;if (', $shows, ')&#10;&#9;&#9;{&#10;')" />
          <xsl:apply-templates select="." mode="run"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /><xsl:with-param name="thing" select="string($one)" /></xsl:apply-templates>
          <xsl:text>&#9;&#9;}&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="run"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="thing" select="string($one)" /></xsl:apply-templates></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>
  <!-- for (Lamb& lamb : lambs) { lambTimers(lamb, elapsed); } -->
  <xsl:template match="object | group" mode="clocked-call">
    <xsl:param name="indent" />
    <xsl:variable name="as-one" select="self::group[group]" />
    <xsl:for-each select="self::*[not(group)] | group">
    <xsl:variable name="call"><xsl:for-each select="$as-one | self::*[not($as-one)]"><xsl:call-template name="clocked-name" /></xsl:for-each><xsl:text>(</xsl:text><xsl:if test="self::group"><xsl:apply-templates select="." mode="it" />, </xsl:if><xsl:text>elapsed);</xsl:text></xsl:variable>
    <xsl:choose>
      <!-- what is nowhere to be seen: if (floorNow == 3) { draughtTimers(floor3Draught, elapsed); } -->
      <xsl:when test="not(.//sprite) and count(. | $roomed) = count($roomed)">
        <xsl:for-each select="self::object | member">
          <xsl:variable name="in" select="$rooms/scene[has/@object = current()/@name]" />
          <xsl:value-of select="concat($indent, 'if (')" />
          <xsl:for-each select="$in"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:apply-templates select=".." mode="scene-now" /> == <xsl:apply-templates select="." mode="place-of" /></xsl:for-each>
          <xsl:value-of select="concat(') { ', substring-before($call, '('), '(')" /><xsl:if test="self::member"><xsl:apply-templates select="." mode="field" />, </xsl:if><xsl:text>elapsed); }&#10;</xsl:text>
        </xsl:for-each>
      </xsl:when>
      <xsl:when test="shape"><xsl:value-of select="concat($indent, 'for (')" /><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text> : </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(') { ', $call, ' }&#10;')" /></xsl:when>
      <xsl:when test="self::group[count(member) != 1]">
        <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:variable>
        <xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { ', $call, ' }&#10;')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($indent, $call, '&#10;')" /></xsl:otherwise>
    </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- All of them, before anything moves: a screen one of them brings up plays
       what is left of the frame. -->
  <xsl:variable name="timed" select="$states[timers/timer or scenes/scene/timers/timer or objects//timers/timer[parent::timers[parent::object or parent::group]]]" />
  <xsl:template name="timers-name">
    <xsl:if test="$timed">&#9;&#9;void runTimers(float elapsed);&#10;</xsl:if>
    <xsl:for-each select="$clocked"><xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="clocked-head" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="timers-function">
    <xsl:apply-templates select="$clocked" mode="clocked" />
    <xsl:if test="$timed">
      <xsl:text>
	// The waits of the screen on top.
	void Game::runTimers(float elapsed)
	{
</xsl:text><xsl:if test="$shared-out">&#9;&#9;shifts.nextFrame(elapsed);&#10;</xsl:if><xsl:text></xsl:text>
      <xsl:choose>
        <xsl:when test="$screens">
          <xsl:for-each select="$timed">
            <xsl:text>&#9;&#9;</xsl:text><xsl:if test="position() &gt; 1">else </xsl:if>
            <xsl:text>if (screen() == </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
            <xsl:apply-templates select="$clocked-calls[generate-id(ancestor::state) = generate-id(current())]" mode="clocked-call"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
            <xsl:apply-templates select="timers/timer" mode="run"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
            <xsl:apply-templates select="self::state[scenes]" mode="scene-timers"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
            <xsl:text>&#9;&#9;}&#10;</xsl:text>
          </xsl:for-each>
        </xsl:when>
        <xsl:otherwise><xsl:apply-templates select="$clocked-calls" mode="clocked-call"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates><xsl:apply-templates select="$timed/timers/timer" mode="run"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates><xsl:apply-templates select="$timed[scenes]" mode="scene-timers"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="state" mode="scene-timers"><xsl:param name="indent" /><xsl:apply-templates select="$scene-timers" mode="in-scenes"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:template>
  <xsl:template match="timer" mode="run">
    <xsl:param name="indent" />
    <xsl:param name="thing" />
    <xsl:param name="and" />
    <xsl:variable name="clock"><xsl:if test="$thing"><xsl:value-of select="concat($thing, '.')" /></xsl:if><xsl:apply-templates select="." mode="clock" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="after">
        <xsl:call-template name="when">
          <xsl:with-param name="test" select="concat($and, 'runsOut(', $clock, ', elapsed)')" />
          <xsl:with-param name="commands" select="*[not(self::after)]" /><xsl:with-param name="thing" select="$thing" />
          <xsl:with-param name="indent" select="$indent" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <!-- on shifts, once in its turn at most -->
        <xsl:variable name="shares" select="boolean(../../shifts)" />
        <xsl:value-of select="concat($indent, $clock, ' -= elapsed;&#10;', $indent, substring('while', 1, 5 * not($shares)), substring('if', 1, 2 * $shares), ' (', $clock, ' &lt;= slack)&#10;', $indent, '{&#10;', $indent, '&#9;', $clock, substring(' +', 1, 2 * not($shares)), substring(' ', 1, number($shares)), '= ')" />
        <xsl:apply-templates select="every" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text>
        <xsl:call-template name="when"><xsl:with-param name="test" select="''" /><xsl:with-param name="commands" select="*[not(self::every)]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:call-template>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:variable name="clocks-read" select="$kinds/timers/timer[@name][key('leaf', concat(../../@name, '.', @name)) or key('leaf', concat(../../member/@name, '.', @name))]" />
  <xsl:template match="timers" mode="verb">
<xsl:if test="$clocks-read">
// What is left of a wait, a second that has begun counted whole.
inline int secondsLeft(float left)
{
	return left &lt; std::numeric_limits&lt;float&gt;::infinity() ? static_cast&lt;int&gt;(std::ceil(std::max(0.0f, left - slack))) : 0;
}
</xsl:if><xsl:if test="//timer/after">
// Takes a frame from what is left of a wait: true in the frame it is over, and
// not again until it is set.
inline bool runsOut(float&amp; left, float elapsed)
{
	left -= elapsed;
	if (left > slack) { return false; }
	left = std::numeric_limits&lt;float&gt;::infinity();
	return true;
}
</xsl:if></xsl:template>
</xsl:stylesheet>
