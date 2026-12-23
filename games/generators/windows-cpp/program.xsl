<?xml version="1.0" encoding="UTF-8"?>
<!-- program.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The four source files. verbs.h is what the game's things can do, a function
     a verb; <name>.h the numbers, the objects and the game's class; <name>.cpp
     where things start, the keys, the rules and a frame; main.cpp the window. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- Each word of the game once, whichever use of it comes first. -->
  <xsl:key name="word" match="*" use="name()" />
  <xsl:variable name="words" select="//*[generate-id() = generate-id(key('word', name())[1])]" />
  <xsl:template match="*" mode="verb" />
  <xsl:template match="*" mode="window" />
  <xsl:template match="*" mode="statement" priority="-10">
    <xsl:message terminate="yes">no template writes &lt;<xsl:value-of select="name()" />&gt; as a statement</xsl:message>
  </xsl:template>

  <xsl:template name="file-header">
    <xsl:param name="file" />
    <xsl:value-of select="concat('// ', $file, '&#10;// ', $title, '&#10;// author: beefviper&#10;// date: ', $date, '&#10;')" />
  </xsl:template>

  <xsl:template name="verbs-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'verbs.h'" /></xsl:call-template>
    <xsl:text>//
// What a thing on the screen is, and what things do.

#pragma once

#include &lt;SFML/System/Vector2.hpp&gt;

#include &lt;algorithm&gt;
#include &lt;cmath&gt;
</xsl:text>
    <xsl:if test="//collision"><xsl:text>#include &lt;functional&gt;&#10;</xsl:text></xsl:if>
    <xsl:if test="$touch-rules"><xsl:text>#include &lt;limits&gt;&#10;</xsl:text></xsl:if>
    <xsl:if test="//sine | //cosine | //deflect"><xsl:text>#include &lt;numbers&gt;&#10;</xsl:text></xsl:if>
    <xsl:if test="//collision"><xsl:text>#include &lt;optional&gt;&#10;#include &lt;vector&gt;&#10;</xsl:text></xsl:if>
    <xsl:text>
constexpr float windowWidth = </xsl:text><xsl:apply-templates select="window/width" mode="value" /><xsl:text>;
constexpr float windowHeight = </xsl:text><xsl:apply-templates select="window/height" mode="value" /><xsl:text>;

// Something on the screen: where its top left is, how it moves in pixels a
// second, how big it is.
struct Thing
{
	sf::Vector2f position;
	sf::Vector2f velocity;
	sf::Vector2f size;
};
</xsl:text>
    <xsl:if test="//collision"><xsl:call-template name="touching" /></xsl:if>
    <xsl:apply-templates select="$words" mode="verb"><xsl:sort select="name()" /></xsl:apply-templates>
  </xsl:template>

  <xsl:template name="header-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="concat($name, '.h')" /></xsl:call-template>
    <xsl:text>//
// </xsl:text><xsl:value-of select="$title" /><xsl:text>: its numbers, its objects and its rules.

#pragma once

#include "verbs.h"

#include &lt;SFML/Window/Keyboard.hpp&gt;
</xsl:text>
    <xsl:if test="//random">&#10;#include &lt;random&gt;&#10;</xsl:if>
    <xsl:text>&#10;namespace </xsl:text><xsl:call-template name="namespace" /><xsl:text>&#10;{&#10;</xsl:text>
    <xsl:apply-templates select="variables/variable" mode="constant" />
    <xsl:apply-templates select="$kinds" mode="record" />
    <xsl:text>
	class Game
	{
	public:
</xsl:text>
    <xsl:choose>
      <xsl:when test="//random">&#9;&#9;explicit Game(unsigned seed = std::random_device{}());&#10;</xsl:when>
      <xsl:otherwise>&#9;&#9;Game();&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>
		void key(sf::Keyboard::Key key, bool pressed);
		void frame(float elapsed);

</xsl:text>
    <xsl:for-each select="$objects">
      <xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text> </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$restarted | //collision | //random">
      <xsl:text>&#10;&#9;private:&#10;</xsl:text>
      <xsl:for-each select="$restarted">
        <xsl:text>&#9;&#9;void start</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>();&#10;</xsl:text>
      </xsl:for-each>
      <xsl:apply-templates select="$kinds" mode="rule-names" />
      <xsl:if test="//random">
        <xsl:text>
		float between(float low, float high);
		std::mt19937 random;
</xsl:text>
      </xsl:if>
    </xsl:if>
    <xsl:text>&#9;};&#10;}&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="game-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="concat($name, '.cpp')" /></xsl:call-template>
    <xsl:value-of select="concat('&#10;#include &quot;', $name, '.h&quot;&#10;&#10;namespace ')" /><xsl:call-template name="namespace" />
    <xsl:text>&#10;{&#10;</xsl:text>
    <xsl:choose>
      <xsl:when test="//random">&#9;Game::Game(unsigned seed) : random(seed)&#10;</xsl:when>
      <xsl:otherwise>&#9;Game::Game()&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>&#9;{&#10;</xsl:text>
    <xsl:apply-templates select="$objects" mode="create" />
    <xsl:text>&#9;}&#10;</xsl:text>
    <xsl:if test="//random">
      <xsl:text>
	float Game::between(float low, float high)
	{
		return std::uniform_real_distribution&lt;float&gt;(low, high)(random);
	}
</xsl:text>
    </xsl:if>
    <xsl:for-each select="$restarted">
      <xsl:text>&#10;&#9;void Game::start</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:apply-templates select="." mode="start" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:apply-templates select="$kinds" mode="steer" />

    <xsl:variable name="cases"><xsl:call-template name="key-cases" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$cases != ''">
        <xsl:text>
	void Game::key(sf::Keyboard::Key key, bool pressed)
	{
		using Key = sf::Keyboard::Key;
		switch (key)
		{
</xsl:text>
        <xsl:value-of select="$cases" />
        <xsl:text>		default: break;
		}
	}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>&#10;&#9;void Game::key(sf::Keyboard::Key, bool) {}&#10;</xsl:otherwise>
    </xsl:choose>

    <xsl:apply-templates select="$kinds" mode="rules" />

    <xsl:choose>
      <xsl:when test="//collision">
        <xsl:text>
	// Everything moves to the first touch and that touch's rules run, until
	// nothing more touches in what is left of the frame.
	void Game::frame(float elapsed)
	{
		Touches touches;
		do
		{
			touches.within(elapsed);
</xsl:text>
        <xsl:call-template name="what-touches" />
        <xsl:text>&#10;</xsl:text>
        <xsl:call-template name="moves"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /><xsl:with-param name="time" select="'touches.time'" /></xsl:call-template>
        <xsl:text>			elapsed -= touches.time;
		} while (touches.happen());
	}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#10;&#9;void Game::frame(float elapsed)&#10;&#9;{&#10;</xsl:text>
        <xsl:call-template name="moves"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="time" select="'elapsed'" /></xsl:call-template>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- ball.position += ball.velocity * touches.time; -->
  <xsl:template name="moves">
    <xsl:param name="indent" />
    <xsl:param name="time" />
    <xsl:for-each select="$kinds[velocity or member/velocity or actions/action/move]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="reach"><xsl:choose><xsl:when test="self::group">-&gt;</xsl:when><xsl:otherwise>.</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
      <xsl:call-template name="in-loop">
        <xsl:with-param name="loops" select="self::group" />
        <xsl:with-param name="indent" select="$indent" />
        <xsl:with-param name="line" select="concat($one, $reach, 'position += ', $one, $reach, 'velocity * ', $time, ';&#10;')" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="main-file">
    <xsl:variable name="fullscreen" select="$buttons[../fullscreen]" />
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'main.cpp'" /></xsl:call-template>
    <xsl:text>//
// The window: keys in, a frame of the time since the last one, the picture out.

#include "</xsl:text><xsl:value-of select="$name" /><xsl:text>.h"

#include &lt;SFML/Graphics.hpp&gt;

#include &lt;algorithm&gt;
#include &lt;optional&gt;

namespace
{
	const char* const title = </xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="$title" /></xsl:call-template><xsl:text>;
	const sf::VideoMode ownSize({ static_cast&lt;unsigned&gt;(windowWidth), static_cast&lt;unsigned&gt;(windowHeight) });

	// The game's own pixels as large as fit in the window, its proportions
	// kept and the rest left as bars.
	sf::View fitted(sf::Vector2u window)
	{
		const sf::Vector2f across(window);
		const float scale = std::min(across.x / windowWidth, across.y / windowHeight);
		const sf::Vector2f part{ windowWidth * scale / across.x, windowHeight * scale / across.y };
		sf::View view(sf::FloatRect({ 0, 0 }, { windowWidth, windowHeight }));
		view.setViewport(sf::FloatRect({ (1 - part.x) / 2, (1 - part.y) / 2 }, part));
		return view;
	}

	void prepare(sf::RenderWindow&amp; window)
	{
		window.setView(fitted(window.getSize()));
		window.setFramerateLimit(60);
		window.setKeyRepeatEnabled(false);
	}
</xsl:text>
    <xsl:apply-templates select="$words" mode="window"><xsl:sort select="name()" /></xsl:apply-templates>
    <xsl:text>}

int main()
{
	sf::RenderWindow window(ownSize, title);
	prepare(window);
</xsl:text>
    <xsl:if test="$fullscreen">&#9;bool fullscreen = false;&#10;</xsl:if>
    <xsl:text>
	</xsl:text><xsl:call-template name="namespace" /><xsl:text>::Game game;
	sf::Clock clock;
	while (window.isOpen())
	{
		while (const std::optional event = window.pollEvent())
		{
			if (event->is&lt;sf::Event::Closed>()) { window.close(); }
			if (const auto* resized = event->getIf&lt;sf::Event::Resized>()) { window.setView(fitted(resized->size)); }
			if (const auto* key = event->getIf&lt;sf::Event::KeyReleased>()) { game.key(key->code, false); }
			if (const auto* key = event->getIf&lt;sf::Event::KeyPressed>())
			{
				game.key(key->code, true);
</xsl:text>
    <xsl:if test="$fullscreen">
      <xsl:text>&#9;&#9;&#9;&#9;if (</xsl:text><xsl:call-template name="fullscreen-keys" /><xsl:text>)
				{
					fullscreen = !fullscreen;
					reopen(window, fullscreen);
				}
</xsl:text>
    </xsl:if>
    <xsl:text>			}
		}

		// after a hitch, an eighth of a second at most
		game.frame(std::min(clock.restart().asSeconds(), 0.125f));

		window.clear();
</xsl:text>
    <xsl:for-each select="$objects">
      <xsl:text>&#9;&#9;draw(window, game.</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>		window.display();
	}
}
</xsl:text>
  </xsl:template>

  <xsl:template name="namespace">
    <xsl:if test="contains($digits, substring($name, 1, 1))">n</xsl:if>
    <xsl:call-template name="free-name"><xsl:with-param name="name" select="translate($name, '-. ', '___')" /></xsl:call-template>
  </xsl:template>
</xsl:stylesheet>
