<?xml version="1.0" encoding="UTF-8"?>
<!-- time.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <time>: a game that moves in ticks of one length. frame() hands the time that passed
     on to advance() in ticks, or one a frame at most; with <between /> what is drawn is
     part way from one tick to the next. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/time | time/@method | time/rate | time/between" mode="knows" />

  <xsl:variable name="whole-speeds" select="/game/sums/speeds/@method = 'pixels'" />
  <xsl:variable name="in-ticks" select="/game/time[@method != 'passed'] or $whole-speeds" />
  <xsl:variable name="part-way" select="boolean(/game/time[@method != 'passed']/between)" />

  <xsl:template name="a-tick">
    <xsl:text>1.0f / </xsl:text>
    <xsl:choose>
      <xsl:when test="/game/time/rate"><xsl:apply-templates select="/game/time/rate" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>60</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="tick-members">
    <xsl:if test="$in-ticks">&#10;&#9;&#9;float owed = 0; // the time that passed and is not played yet&#10;</xsl:if>
    <xsl:if test="$whole-speeds">&#9;&#9;unsigned ticks = 0; // so many so far&#10;</xsl:if>
  </xsl:template>

  <xsl:template name="tick-functions">
    <xsl:if test="$in-ticks">
      <xsl:variable name="due"><xsl:choose><xsl:when test="$part-way">0.999f</xsl:when><xsl:otherwise>0.75f</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="indent"><xsl:text>&#9;&#9;</xsl:text><xsl:if test="not(/game/time/@method = 'frames')"><xsl:text>&#9;</xsl:text></xsl:if></xsl:variable>
      <xsl:variable name="one">
        <xsl:if test="$whole-speeds"><xsl:value-of select="concat($indent, '++ticks;&#10;')" /></xsl:if>
        <xsl:if test="$part-way"><xsl:value-of select="concat($indent, 'for (Thing* thing : things', substring('()', 1, 2 * boolean($screens)), ') { thing->before = thing->position; }&#10;')" /></xsl:if>
        <xsl:choose>
          <xsl:when test="$demo"><xsl:value-of select="concat($indent, 'if (demoPlaying) { playDemo(tick); }&#10;', $indent, 'else { advance(tick); }&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($indent, 'advance(tick);&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="/game/time/@method = 'frames'">
	// One tick of the game a frame, and none when the frames come faster: a slow machine
	// slows the game down. <xsl:if test="not($part-way)">A frame seldom lasts a tick exactly, so one comes up to a
	// quarter early.</xsl:if><xsl:text>
	void Game::frame(float elapsed)
	{
		const float tick = </xsl:text><xsl:call-template name="a-tick" />;
		owed += elapsed;
		if (owed &lt; tick * <xsl:value-of select="$due" />) { return; }
		owed = std::min(owed - tick, tick / 4);
<xsl:value-of select="$one" />	}
</xsl:when>
        <xsl:otherwise>
	// The time that passed, in ticks of one length, as many as it holds.<xsl:if test="not($part-way)"> A frame seldom
	// lasts a tick exactly, so one comes up to a quarter early.</xsl:if><xsl:text>
	void Game::frame(float elapsed)
	{
		owed += elapsed;
		for (float tick = </xsl:text><xsl:call-template name="a-tick" />; owed &gt;= tick * <xsl:value-of select="$due" />; tick = <xsl:call-template name="a-tick" />)
		{
			owed -= tick;
<xsl:value-of select="$one" />		}
	}
</xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$part-way">
	// For the picture, each thing part way from where the last tick found it to where it
	// left it; what this gives back is where they are. What was put somewhere further off
	// than it goes in a tick did not go there, and is drawn there.
	std::vector&lt;std::pair&lt;Thing*, sf::Vector2f&gt;&gt; Game::goPartWay()
	{
		const float tick = <xsl:call-template name="a-tick" />;
		const float back = 1 - std::min(owed / tick, 1.0f);
		std::vector&lt;std::pair&lt;Thing*, sf::Vector2f&gt;&gt; places;
		for (Thing* thing : things<xsl:if test="$screens">()</xsl:if>)
		{
			const sf::Vector2f went = thing->position - thing->before;
			const sf::Vector2f goes = <xsl:call-template name="motion"><xsl:with-param name="thing" select="'(*thing)'" /></xsl:call-template>;
			if (went == sf::Vector2f{} || std::hypot(went.x, went.y) &gt; std::hypot(goes.x, goes.y) * tick * 1.5f + 1) { continue; }
			places.emplace_back(thing, thing->position);
			thing->position -= went * back;
		}
		return places;
	}
</xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
