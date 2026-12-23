<?xml version="1.0" encoding="UTF-8"?>
<!-- fullscreen.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <fullscreen />: the window and the whole screen, back and forth (main.cpp). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="input/fullscreen" mode="knows" />

  <xsl:template name="fullscreen-keys">
    <xsl:for-each select="$buttons[../fullscreen]">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:text>key-&gt;code == sf::Keyboard::Key::</xsl:text>
      <xsl:call-template name="key-name"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="fullscreen" mode="window-prototype"><xsl:text>void reopen(sf::RenderWindow&amp; window, bool fullscreen);&#10;</xsl:text></xsl:template>
  <xsl:template match="fullscreen" mode="window">
// The window made anew, the whole screen or its own size again.
void reopen(sf::RenderWindow&amp; window, bool fullscreen)
{
	const sf::VideoMode mode = fullscreen ? sf::VideoMode::getDesktopMode() : ownSize;
	window.create(mode, title, sf::Style::Default, fullscreen ? sf::State::Fullscreen : sf::State::Windowed);
	prepare(window);
}
</xsl:template>
</xsl:stylesheet>
