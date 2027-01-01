<?xml version="1.0" encoding="UTF-8"?>
<!-- thrust.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <thrust> and <turn>, while a key is held: a push the way the thing is turned, or
     with direction= one way across the screen, and so many degrees a second round. The
     action is a bool of its record, on while a key of its is down; tankDrive(), once a
     frame, turns it and says what it gains in speed. <acceleration>: what something
     gains by itself, as what falls does. <pull>: a push towards the middle of something,
     or of the nearest of several. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- the actions that go on while a key is held -->
  <xsl:variable name="driving" select="($kinds | $outer-groups)/actions/action[thrust or turn or swing]" />
  <xsl:variable name="held-on" select="$driving | ($kinds | $outer-groups)/actions/action[climb][not(count(climb | $climbs-once) = count($climbs-once))] | ($kinds | $outer-groups)/actions/action[play/@sound = $loops/@name]" />
  <xsl:variable name="pulled" select="($kinds | $outer-groups)[pull]" />
  <xsl:variable name="drivers" select="($kinds | $outer-groups)[actions/action[count(. | $driving) = count($driving)]] | $pulled" />
  <xsl:variable name="accelerating" select="($kinds | $outer-groups | $kinds/member)[acceleration]" />
  <xsl:variable name="gaining" select="$driving/thrust | $accelerating | $pulled | //spawn/acceleration" />

  <xsl:template match="action/thrust | thrust/@direction" mode="knows" />
  <xsl:template match="thrust/@burn" mode="knows"><xsl:if test="not((ancestor::*[self::object or self::group])/variables/variable/@name = .)">that it has not</xsl:if></xsl:template>
  <xsl:variable name="by-seconds" select="$driving[turn or swing or thrust/@burn]" />
  <xsl:template match="action/thrust" mode="knows" priority="1">
    <xsl:if test="not(@direction) and not(ancestor::*/heading or ../../..//heading)">of what is not turned</xsl:if>
  </xsl:template>
  <xsl:template match="turn/@direction" mode="knows" />
  <xsl:template match="action/turn" mode="knows">
    <xsl:choose>
      <xsl:when test="not(node())">by a quarter</xsl:when>
      <xsl:when test="not(ancestor::*/heading or ../../..//heading)">of what is not turned</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object/pull | group/pull | pull/@object" mode="knows" />
  <xsl:template match="pull" mode="knows" priority="1"><xsl:if test="ancestor::map or not(($objects | $kinds | $outer-groups)[not(ancestor::map)]/@name = @object)">of what is not there, or in a map</xsl:if></xsl:template>
  <xsl:template match="object/acceleration | group/acceleration | member/acceleration | spawn/acceleration | acceleration/x | acceleration/y" mode="knows" />
  <xsl:template match="acceleration" mode="knows" priority="1"><xsl:if test=".//random or ancestor::map">drawn at &lt;random&gt;, or in a map</xsl:if></xsl:template>

  <xsl:template match="action[thrust or turn or swing or climb or play[@sound = /game/sounds/sound[loop]/@name]]" mode="held" priority="1">
    <xsl:text>&#9;&#9;bool </xsl:text><xsl:call-template name="member-name" /><xsl:text> = false;&#10;</xsl:text>
  </xsl:template>

  <!-- tank1.forward = onPlaying && held(1, Key::W); in steer() -->
  <xsl:template name="hold-calls">
    <xsl:param name="thing" />
    <xsl:param name="names" />
    <xsl:for-each select="actions/action[count(. | $held-on) = count($held-on)][not(move)]">
      <xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="$thing" mode="field" />.<xsl:call-template name="member-name" /><xsl:text> = </xsl:text>
      <xsl:call-template name="its-keys"><xsl:with-param name="names" select="$names" /></xsl:call-template>
      <!-- begun only while it looks so -->
      <xsl:variable name="from" select="$holds/../trigger[@action = current()/@name][@object = $names]/@from" />
      <xsl:if test="$from">
        <xsl:text> &amp;&amp; (</xsl:text><xsl:apply-templates select="$thing" mode="field" />.<xsl:call-template name="member-name" /><xsl:text> || </xsl:text>
        <xsl:for-each select="$thing"><xsl:apply-templates select="." mode="field" /><xsl:text>.look == </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$from[1]" /></xsl:call-template></xsl:for-each><xsl:text>)</xsl:text>
      </xsl:if>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="drive-head">
    <xsl:call-template name="rule-name"><xsl:with-param name="what" select="'Drive'" /></xsl:call-template><xsl:text>(</xsl:text>
    <xsl:if test="self::group"><xsl:apply-templates select="." mode="type" />&amp; <xsl:apply-templates select="." mode="one" /><xsl:if test="actions/action[count(. | $by-seconds) = count($by-seconds)]">, </xsl:if></xsl:if>
    <xsl:if test="actions/action[count(. | $by-seconds) = count($by-seconds)]">float elapsed</xsl:if><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template name="drive-names">
    <xsl:for-each select="$drivers"><xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="drive-head" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <!-- a + b of those held: (tank.forward ? drive : 0.0f) + (tank.back ? back : 0.0f) -->
  <xsl:template name="held-sum">
    <xsl:param name="on" />
    <xsl:param name="back" select="/.." />
    <xsl:param name="one" />
    <xsl:for-each select="$on"><xsl:if test="position() &gt; 1"> + </xsl:if><xsl:apply-templates select="." mode="while-held"><xsl:with-param name="one" select="$one" /></xsl:apply-templates></xsl:for-each>
    <xsl:for-each select="$back"><xsl:choose><xsl:when test="$on or position() &gt; 1"> - </xsl:when><xsl:otherwise>-</xsl:otherwise></xsl:choose><xsl:apply-templates select="." mode="while-held"><xsl:with-param name="one" select="$one" /></xsl:apply-templates></xsl:for-each>
    <xsl:if test="not($on or $back)">0</xsl:if>
  </xsl:template>
  <xsl:template match="thrust | turn | climb" mode="while-held">
    <xsl:param name="one" />
    <xsl:value-of select="concat('(', $one, '.')" /><xsl:for-each select=".."><xsl:call-template name="member-name" /></xsl:for-each>
    <xsl:if test="@burn"><xsl:value-of select="concat(' &amp;&amp; burn(', $one)" /><xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="part"><xsl:with-param name="part" select="@burn" /></xsl:apply-templates><xsl:text>, elapsed)</xsl:text></xsl:if>
    <xsl:text> ? </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$one" /></xsl:apply-templates><xsl:text> : 0.0f)</xsl:text>
  </xsl:template>
  <xsl:template name="drive-functions">
    <xsl:for-each select="$drivers">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;&#9;// What </xsl:text><xsl:choose><xsl:when test="not(pull)">its keys held do</xsl:when><xsl:when test="actions/action[thrust or turn or swing]">its keys held and what pulls on it do</xsl:when><xsl:otherwise>pulls on it does</xsl:otherwise></xsl:choose><xsl:text> to it, a frame.&#10;&#9;void Game::</xsl:text><xsl:call-template name="drive-head" /><xsl:text>&#10;&#9;{&#10;</xsl:text>
      <xsl:if test="actions/action[turn or thrust/@burn] and descendant-or-self::*[count(. | $dying) = count($dying)]"><xsl:value-of select="concat('&#9;&#9;if (!', $one, '.visible) { return; }&#10;')" /></xsl:if>
      <xsl:if test="actions/action/turn">
        <xsl:value-of select="concat('&#9;&#9;turn(', $one, ', (')" />
        <xsl:call-template name="held-sum"><xsl:with-param name="on" select="actions/action/turn[@direction = 'clockwise']" /><xsl:with-param name="back" select="actions/action/turn[@direction = 'counterclockwise']" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
        <xsl:text>) * elapsed);&#10;</xsl:text>
      </xsl:if>
      <xsl:for-each select="actions/action/swing">
        <xsl:value-of select="concat('&#9;&#9;swing(', $one, ', ', $one, '.')" /><xsl:for-each select=".."><xsl:call-template name="member-name" /></xsl:for-each><xsl:text>, </xsl:text>
        <xsl:apply-templates select="ancestor::object/heading" mode="value" /><xsl:text>, </xsl:text>
        <xsl:if test="@direction = 'counterclockwise'">-</xsl:if><xsl:apply-templates select="degrees" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates><xsl:text>, </xsl:text>
        <xsl:apply-templates select="seconds" mode="value" /><xsl:text>, elapsed);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:variable name="thrusts" select="actions/action/thrust" />
      <xsl:if test="$thrusts or pull">
        <xsl:value-of select="concat('&#9;&#9;', $one, '.acceleration = ')" />
        <xsl:for-each select="pull">
          <xsl:if test="position() &gt; 1"> + </xsl:if>
          <xsl:variable name="way"><xsl:apply-templates select=".." mode="pull-way" /></xsl:variable>
          <xsl:value-of select="concat(substring('pullOf(', 1, 7 * ($way = 'verlet')), substring('wayTo(', 1, 6 * ($way != 'verlet')), $one, ', ')" /><xsl:call-template name="nearest-of"><xsl:with-param name="name" select="@object" /><xsl:with-param name="thing" select="$one" /></xsl:call-template>
          <xsl:choose><xsl:when test="$way = 'verlet'">, </xsl:when><xsl:otherwise>) * </xsl:otherwise></xsl:choose>
          <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$one" /></xsl:apply-templates>
          <xsl:choose>
            <xsl:when test="$way = 'verlet'">)</xsl:when>
            <xsl:when test="number(.) = floor(number(.))">.0f</xsl:when>
            <xsl:when test="number(.) = number(.)">f</xsl:when>
          </xsl:choose>
        </xsl:for-each>
        <xsl:if test="pull and ($thrusts or acceleration)"> + </xsl:if>
        <xsl:if test="acceleration"><xsl:text>sf::Vector2f</xsl:text><xsl:call-template name="pair"><xsl:with-param name="part" select="'acceleration'" /></xsl:call-template><xsl:if test="$thrusts"> + </xsl:if></xsl:if>
        <xsl:if test="$thrusts[not(@direction)]">
          <xsl:value-of select="concat('ahead(', $one, '.heading) * ')" />
          <xsl:if test="$thrusts[not(@direction)][2]">(</xsl:if><xsl:call-template name="held-sum"><xsl:with-param name="on" select="$thrusts[not(@direction)]" /><xsl:with-param name="one" select="$one" /></xsl:call-template><xsl:if test="$thrusts[not(@direction)][2]">)</xsl:if>
        </xsl:if>
        <xsl:if test="$thrusts[@direction]">
          <xsl:if test="$thrusts[not(@direction)]"> + </xsl:if>
          <xsl:if test="acceleration or pull or $thrusts[not(@direction)]">sf::Vector2f</xsl:if><xsl:text>{ </xsl:text>
          <xsl:call-template name="held-sum"><xsl:with-param name="on" select="$thrusts[@direction = 'right']" /><xsl:with-param name="back" select="$thrusts[@direction = 'left']" /><xsl:with-param name="one" select="$one" /></xsl:call-template><xsl:text>, </xsl:text>
          <xsl:call-template name="held-sum"><xsl:with-param name="on" select="$thrusts[@direction = 'down']" /><xsl:with-param name="back" select="$thrusts[@direction = 'up']" /><xsl:with-param name="one" select="$one" /></xsl:call-template><xsl:text> }</xsl:text>
        </xsl:if>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- for (Tank* tank : { &tank1, &tank2 }) { tankDrive(*tank, elapsed); } in a frame -->
  <xsl:template match="object | group" mode="drive-call">
    <xsl:variable name="call"><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'Drive'" /></xsl:call-template><xsl:text>(</xsl:text></xsl:variable>
    <xsl:variable name="rest"><xsl:if test="actions/action[count(. | $by-seconds) = count($by-seconds)]">elapsed</xsl:if><xsl:text>);</xsl:text></xsl:variable>
    <xsl:variable name="and"><xsl:if test="self::group and actions/action[count(. | $by-seconds) = count($by-seconds)]">, </xsl:if></xsl:variable>
    <xsl:for-each select="self::object | self::group[not(group)] | group">
      <xsl:variable name="loop"><xsl:if test="self::group"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:if></xsl:variable>
      <xsl:variable name="line"><xsl:value-of select="$call" /><xsl:if test="self::group"><xsl:apply-templates select="." mode="it" /></xsl:if><xsl:value-of select="concat($and, $rest)" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="$loop != ''"><xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { ', $line, ' }&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $line, '&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="turn-verb">
    <xsl:if test="$driving/turn">
// Round by that many degrees.
inline void turn(Thing&amp; thing, float degrees)
{
	thing.heading = std::fmod(thing.heading + degrees + 360, 360.0f);
}
</xsl:if>
    <xsl:if test="$pulled">
// The way from the middle of one to the middle of the other, one long; none when there
// is no other, or it is right there.
inline sf::Vector2f wayTo(const Thing&amp; from, const Thing* to)
{
	if (!to<xsl:if test="$dying"> || !to->visible</xsl:if>) { return {}; }
	const sf::Vector2f way = towards(from, *to);
	const float length = <xsl:call-template name="how-long" />;
	return length > 0 ? <xsl:call-template name="one-long"><xsl:with-param name="way" select="'way'" /><xsl:with-param name="length" select="'length'" /></xsl:call-template> : sf::Vector2f{};
}
</xsl:if>
    <xsl:call-template name="pulled-twice-verbs" />
    <xsl:if test="$driving/thrust/@burn">
// Burns 60 of its fuel a second; false when there is none left.
inline bool burn(float&amp; fuel, float seconds)
{
	if (fuel &lt;= 0) { return false; }
	fuel = std::max(0.0f, fuel - 60 * seconds);
	return true;
}
</xsl:if>
    <xsl:if test="$gaining and not($felt)">
// What each gains in speed by itself or is pushed to.
inline void speedUp(const std::vector&lt;Thing*&gt;&amp; things, float seconds<xsl:value-of select="$gained-span" />)
{
<xsl:choose><xsl:when test="$rubbing">	for (Thing* thing : things)
	{
		thing->rest.ago += seconds;
		if (<xsl:if test="$bodies">!thing->body &amp;&amp; </xsl:if>!lies(*thing)) { thing->velocity += thing->acceleration * <xsl:value-of select="$gained-of" />; }
	}
</xsl:when><xsl:when test="$footed">	for (Thing* thing : things)
	{
		if (<xsl:if test="$bodies">!thing->body &amp;&amp; </xsl:if>!thing->grounded<xsl:if test="$climbs"> &amp;&amp; !thing->climbing</xsl:if>) { thing->velocity += thing->acceleration * <xsl:value-of select="$gained-of" />; }
	}
</xsl:when><xsl:otherwise>	for (Thing* thing : things) { <xsl:if test="$bodies">if (!thing->body) { </xsl:if>thing->velocity += thing->acceleration * <xsl:value-of select="$gained-of" />;<xsl:if test="$bodies"> }</xsl:if> }
</xsl:otherwise></xsl:choose>}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
