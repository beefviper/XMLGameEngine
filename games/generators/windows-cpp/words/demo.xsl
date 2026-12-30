<?xml version="1.0" encoding="UTF-8"?>
<!-- demo.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <demo />: the recorded game, its keys in demo.h. The numbers drawn come from
     the recording's own seed, in the order the game draws them. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="demo" select="//state//timers//demo" />

  <xsl:template match="game/demo | demo/seed | demo/seconds | demo/press | demo/release | demo/press/@button | demo/release/@button" mode="knows" />
  <xsl:template match="demo/press/@button[contains(., '.')] | demo/release/@button[contains(., '.')]" mode="knows" priority="1">a pad's or the mouse's button</xsl:template>
  <xsl:template match="state/timers/timer/demo" mode="knows" />

  <xsl:template match="timer/demo" mode="statement">startDemo();</xsl:template>

  <xsl:template name="demo-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'demo.h'" /></xsl:call-template>
    <xsl:text>//
// A recorded game: the seed its random numbers come from, how many seconds it
// lasts, and each key as it was pressed and let go.

#pragma once

#include &lt;SFML/Window/Keyboard.hpp&gt;

#include &lt;array&gt;

struct DemoKey
{
	double time;
	sf::Keyboard::Key key;
	bool pressed;
};

</xsl:text>
    <xsl:for-each select="/game/demo">
      <xsl:value-of select="concat('constexpr unsigned demoSeed = ', normalize-space(seed), ';&#10;constexpr double demoSeconds = ', normalize-space(seconds), ';&#10;&#10;')" />
      <xsl:value-of select="concat('constexpr std::array&lt;DemoKey, ', count(press | release), '&gt; demoKeys{ {&#10;')" />
      <xsl:for-each select="press | release">
        <xsl:value-of select="concat('&#9;{ ', normalize-space(.), ', sf::Keyboard::')" />
        <xsl:call-template name="key"><xsl:with-param name="button" select="@button" /></xsl:call-template>
        <xsl:choose><xsl:when test="self::press">, true</xsl:when><xsl:otherwise>, false</xsl:otherwise></xsl:choose>
        <xsl:text> },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>} };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="demo-names">
    <xsl:if test="$demo">
      <xsl:text>&#9;&#9;void startDemo();&#10;&#9;&#9;void endDemo();&#10;&#9;&#9;void playDemo(float elapsed);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="demo-fields">
    <xsl:if test="$demo">
      <xsl:text>
		bool demoPlaying = false;
		double demoTime = 0;
		std::size_t nextKey = 0;
</xsl:text>
      <xsl:if test="$keeping">&#9;&#9;std::string beforeDemo;&#10;</xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="demo-functions">
    <xsl:if test="$demo">
      <xsl:text>
	void Game::startDemo()
	{
		if (demoPlaying) { return; }
</xsl:text>
      <xsl:if test="$keeping">
        <xsl:text>		std::ostringstream kept;
		keep(kept);
		beforeDemo = kept.str();
</xsl:text>
      </xsl:if>
      <xsl:text>		demoPlaying = true;
		demoTime = 0;
		nextKey = 0;
</xsl:text>
      <xsl:if test="$kept-down">&#9;&#9;keys.clear();&#10;</xsl:if>
      <xsl:if test="$stopped-steering">&#9;&#9;standing.clear();&#10;</xsl:if>
      <xsl:if test="$stopped-by-pads">&#9;&#9;for (std::set&lt;Pad&gt;&amp; held : standingPads) { held.clear(); }&#10;</xsl:if>
      <xsl:if test="$pads and $kept-down">&#9;&#9;for (std::set&lt;Pad&gt;&amp; held : pads) { held.clear(); }&#10;</xsl:if>
      <xsl:if test="$chances">&#9;&#9;random.seed(demoSeed);&#10;</xsl:if>
      <xsl:call-template name="randoms-from"><xsl:with-param name="seed" select="'demoSeed'" /></xsl:call-template>
      <xsl:text>		newGame();
	}

	void Game::endDemo()
	{
		demoPlaying = false;
</xsl:text>
      <xsl:if test="$kept-down">&#9;&#9;keys.clear();&#10;</xsl:if>
      <xsl:if test="$stopped-steering">&#9;&#9;standing.clear();&#10;</xsl:if>
      <xsl:if test="$stopped-by-pads">&#9;&#9;for (std::set&lt;Pad&gt;&amp; held : standingPads) { held.clear(); }&#10;</xsl:if>
      <xsl:if test="$chances">&#9;&#9;random.seed(std::random_device{}());&#10;</xsl:if>
      <xsl:call-template name="randoms-from" />
      <xsl:text>&#9;&#9;newGame();&#10;</xsl:text>
      <xsl:if test="$keeping">
        <xsl:text>		std::istringstream kept(beforeDemo);
		recall(kept);
</xsl:text>
      </xsl:if>
      <xsl:text>	}

	// The recorded keys, each at its own time, until the recording is over. Their
	// times are to the thousandth, so one within half of that is now.
	void Game::playDemo(float elapsed)
	{
		constexpr double half = 0.0005;
		const double end = demoTime + static_cast&lt;double&gt;(elapsed);
		for (; nextKey &lt; demoKeys.size() &amp;&amp; demoKeys[nextKey].time &lt; end - half; ++nextKey)
		{
			const DemoKey&amp; next = demoKeys[nextKey];
			if (next.time - demoTime &gt; half)
			{
				advance(static_cast&lt;float&gt;(next.time - demoTime));
				demoTime = next.time;
			}
			press(next.key, next.pressed);
		}
		advance(static_cast&lt;float&gt;(end - demoTime));
		demoTime = end;
		if (demoTime &gt;= demoSeconds) { endDemo(); }
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
