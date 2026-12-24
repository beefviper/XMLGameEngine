<?xml version="1.0" encoding="UTF-8"?>
<!-- march.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- An animation that keeps a beat: its seconds may change as it goes on, each picture
     may do something as it comes up, and with <stepped /> the thing moves only then, by
     all the way it would have gone since the picture before. A block of things in
     <lockstep /> turns back at a side of the window together, and is moved together. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="to-a-beat" select="$moving-looks[not(@from)][stepped or seconds[@update = 'live'] or frame/*[not(self::bitmap or self::seconds or self::hitbox)]]" />
  <xsl:variable name="marching" select="$to-a-beat[not(once or then or frame/seconds or frame/hitbox or ../../sprite[2])]" />
  <xsl:variable name="marchers" select="$kinds[.//sprite/animation[count(. | $marching) = count($marching)]]" />
  <xsl:variable name="striders" select="$marchers[.//stepped]" />
  <xsl:variable name="came-up" select="$marching/frame/*[not(self::bitmap)]" />
  <xsl:variable name="in-lockstep" select="$grids[collisions/lockstep]" />

  <xsl:template match="sprite/animation[stepped or seconds/@update or frame/*[not(self::bitmap or self::seconds or self::hitbox)]]" mode="knows" priority="2">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]//sprite/animation" />
    <xsl:variable name="first" select="$its[1]" />
    <xsl:choose>
      <xsl:when test="count(. | $marching) != count($marching)">to a beat of its own, shown once or one of several</xsl:when>
      <xsl:when test="$its[count(frame) != count($first/frame) or string(seconds) != string($first/seconds)] or boolean(stepped) != boolean($first/stepped)">to another beat than the rest of its group</xsl:when>
      <xsl:when test="$marching[stepped] and $marching[not(stepped)]">by steps, where another is not</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="animation/stepped | animation/seconds/@update | animation/frame/play" mode="knows" />

  <!-- if (march(shard, pace.beat, elapsed)) { shardCameUp(shard); } -->
  <xsl:template match="object | group" mode="march">
    <xsl:param name="it" />
    <xsl:variable name="march"><xsl:value-of select="concat('march(', $it, ', ')" /><xsl:apply-templates select="(.//sprite/animation)[1]/seconds" mode="value" />, elapsed)</xsl:variable>
    <xsl:choose>
      <xsl:when test=".//animation/frame/*[count(. | $came-up) = count($came-up)]">
        <xsl:value-of select="concat('if (', $march, ') { ')" /><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'CameUp'" /></xsl:call-template>
        <xsl:text>(</xsl:text><xsl:if test="self::group"><xsl:value-of select="$it" /></xsl:if><xsl:text>); }</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($march, ';')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="came-up-head">
    <xsl:param name="class" select="''" />
    <xsl:value-of select="$class" /><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'CameUp'" /></xsl:call-template><xsl:text>(</xsl:text>
    <xsl:if test="self::group">const <xsl:apply-templates select="." mode="type" />&amp; <xsl:apply-templates select="." mode="one" /></xsl:if><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template name="came-up-names">
    <xsl:for-each select="$marchers[.//animation/frame/play]"><xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="came-up-head" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="came-up-functions">
    <xsl:for-each select="$marchers[.//animation/frame/play]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="frames" select="(.//sprite/animation)[1]/frame" />
      <xsl:text>&#10;&#9;// As its next picture comes up.&#10;&#9;void </xsl:text><xsl:call-template name="came-up-head"><xsl:with-param name="class" select="'Game::'" /></xsl:call-template>
      <xsl:value-of select="concat('&#10;&#9;{&#10;&#9;&#9;switch (', $one, '.at)&#10;&#9;&#9;{&#10;')" />
      <!-- the pictures that do the same as one -->
      <xsl:for-each select="$frames[play]">
        <xsl:variable name="does" select="play/@sound" />
        <xsl:if test="not(preceding-sibling::frame[play/@sound = $does])">
          <xsl:for-each select="$frames[play/@sound = $does]"><xsl:value-of select="concat('&#9;&#9;case ', count(preceding-sibling::frame), ':&#10;')" /></xsl:for-each>
          <xsl:call-template name="lines"><xsl:with-param name="commands" select="play" /><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
          <xsl:text>&#9;&#9;&#9;break;&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:text>&#9;&#9;default: break;&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- in a Thing -->
  <xsl:template name="stride-fields">
    <xsl:if test="$striders"><xsl:text>	float stride = 1; // how many frames' way it goes in this one
	float sinceStep = 0; // the seconds since it last moved, when it goes by steps
	float steppedFrom = 0; // where across it then was
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="march-verb">
    <xsl:if test="$marching">
// On to its next picture at each beat: true when one has just come up.<xsl:if test="$striders"> What goes
// by steps moves only then, by all the way it would have gone since it last did.</xsl:if>
inline bool march(Thing&amp; thing, float beat, float elapsed)
{
<xsl:if test="$striders">	thing.stride = 0;
</xsl:if>	if (!thing.visible) { return false; }
	thing.shownFor += elapsed;
<xsl:if test="$striders">	thing.sinceStep += elapsed;
</xsl:if>	if (thing.shownFor &lt; beat - slack) { return false; }
	const std::vector&lt;Frame&gt;&amp; frames = thing.animation->frames;
	thing.shownFor = std::max(0.0f, thing.shownFor - beat);
	thing.at = (thing.at + 1) % frames.size();
	thing.picture = frames[thing.at].picture;
<xsl:if test="$striders">	thing.stride = thing.sinceStep / elapsed;
	thing.sinceStep = 0;
	thing.steppedFrom = thing.position.x;
</xsl:if>	return true;
}
</xsl:if>
  </xsl:template>

  <!-- before anything touches: what goes by steps does not come to a side but is past it -->
  <xsl:template match="object | group" mode="past-sides">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="it" /></xsl:variable>
    <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
    <xsl:value-of select="$loop" />
    <xsl:variable name="line"><xsl:value-of select="concat('&#9;&#9;for (const Side side : sidesPast(', $it, ')) { ')" /><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'AtEdge'" /></xsl:call-template>(<xsl:if test="self::group"><xsl:value-of select="concat($it, ', ')" /></xsl:if>side); }&#10;</xsl:variable>
    <xsl:choose>
      <xsl:when test="$loop != ''"><xsl:value-of select="concat('&#9;&#9;{&#10;&#9;', $line, '&#9;&#9;}&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$line" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="collisions/lockstep" mode="knows">
    <xsl:choose>
      <xsl:when test="count(../.. | $in-lockstep) != count($in-lockstep)">of what is not one group</xsl:when>
      <xsl:when test="../collision[@edge][bounce][not(@edge = 'horizontal' or @edge = 'left' or @edge = 'right')]">that turns at the top or bottom</xsl:when>
      <xsl:when test="../collision[bounce/node() or (@class or @object) and move]">with more than turning back at a side</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="group[collisions/lockstep]/collisions/collision/move | group[collisions/lockstep]/collisions/collision/move/@direction" mode="knows" />

  <!-- if (turnBack(shards, side)) { ... } -->
  <xsl:template match="group[collisions/lockstep]/collisions/collision[@edge]/bounce" mode="refusable"><xsl:text>turnBack(</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="field" />, side)</xsl:template>
  <xsl:template match="group[collisions/lockstep]/collisions/collision[@edge]/bounce" mode="statement" priority="2"><xsl:apply-templates select="." mode="refusable" />;</xsl:template>
  <xsl:template match="group[collisions/lockstep]/collisions/collision/move" mode="statement" priority="2">
    <xsl:text>for (Thing&amp; each : </xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="field" /><xsl:text>) { each.position.</xsl:text>
    <xsl:choose>
      <xsl:when test="@direction = 'left'">x -= </xsl:when>
      <xsl:when test="@direction = 'right'">x += </xsl:when>
      <xsl:when test="@direction = 'up'">y -= </xsl:when>
      <xsl:otherwise>y += </xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="value" /><xsl:text>; }</xsl:text>
  </xsl:template>

  <xsl:template match="lockstep" mode="verb">
    <xsl:if test="$striders/collisions/collision/@edge">
// The sides of the window it is out at.
inline std::vector&lt;Side&gt; sidesPast(const Thing&amp; thing)
{
	std::vector&lt;Side&gt; sides;
	if (!thing.visible) { return sides; }
	if (thing.position.y &lt; 0) { sides.push_back(Side::Top); }
	if (thing.position.y + thing.size.y > windowHeight) { sides.push_back(Side::Bottom); }
	if (thing.position.x &lt; 0) { sides.push_back(Side::Left); }
	if (thing.position.x + thing.size.x > windowWidth) { sides.push_back(Side::Right); }
	return sides;
}
</xsl:if>
<xsl:if test="$in-lockstep//collision[@edge]/bounce">
// A block of things turns back at a side of the window together<xsl:if test="$striders">, out of the step
// that took it there</xsl:if>; false when it is on its way back already.
template &lt;typename Things&gt;
bool turnBack(Things&amp; block, Side side)
{
	const float speed = block.front().velocity.x;
	if (side == Side::Right ? speed &lt;= 0 : speed >= 0) { return false; }
	for (Thing&amp; thing : block)
	{
		thing.velocity.x = -speed;
<xsl:if test="$striders">		thing.position.x = thing.steppedFrom;
</xsl:if>	}
	return true;
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
