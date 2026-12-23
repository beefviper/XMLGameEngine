<?xml version="1.0" encoding="UTF-8"?>
<!-- track.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <input axis="mouse.x">, and <track /> in the action it triggers: a thing's middle
     goes where the mouse is, across or down. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="mouse" select="$states/inputs/input[@axis]" />

  <xsl:template match="input/@axis" mode="knows">
    <xsl:choose>
      <xsl:when test="not(. = 'mouse.x' or . = 'mouse.y')"><xsl:value-of select="." /></xsl:when>
      <xsl:when test="ancestor::seat">of a seat</xsl:when>
      <xsl:when test="not(ancestor::state)">of every state</xsl:when>
      <xsl:when test="../*[not(self::trigger[@object = $objects[self::object][actions/action[track]/@name = current()/../trigger/@action]/@name])]">that does more than lead one thing</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="action/track[not(@* or node())]" mode="knows">
    <xsl:if test="../*[not(self::track)]">beside other things its action does</xsl:if>
  </xsl:template>

  <xsl:template match="track" mode="verb">
    <xsl:if test="$mouse[@axis = 'mouse.x']">
// Its middle that far across the window, all of it kept inside.
inline void trackX(Thing&amp; thing, float x)
{
	thing.position.x = std::clamp(x - thing.size.x / 2, 0.0f, windowWidth - thing.size.x);
}
</xsl:if>
    <xsl:if test="$mouse[@axis = 'mouse.y']">
// Its middle that far down the window, all of it kept inside.
inline void trackY(Thing&amp; thing, float y)
{
	thing.position.y = std::clamp(y - thing.size.y / 2, 0.0f, windowHeight - thing.size.y);
}
</xsl:if>
  </xsl:template>

  <xsl:template name="mouse-function">
    <xsl:if test="$mouse">
      <xsl:text>
	// The mouse is there, in the window's own pixels. Only a way it went counts.
	void Game::mouse(sf::Vector2f at)
	{
</xsl:text>
      <xsl:for-each select="$mouse">
        <xsl:variable name="axis" select="substring-after(@axis, '.')" />
        <xsl:text>&#9;&#9;if (</xsl:text>
        <xsl:if test="$demo">!demoPlaying &amp;&amp; </xsl:if>
        <xsl:if test="$screens"><xsl:text>screen() == </xsl:text><xsl:apply-templates select="ancestor::state" mode="screen" /> &amp;&amp; </xsl:if>
        <xsl:value-of select="concat('at.', $axis, ' != pointer.', $axis, ') {')" />
        <xsl:for-each select="trigger">
          <xsl:value-of select="concat(' track', translate($axis, 'xy', 'XY'), '(')" /><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /><xsl:value-of select="concat(', at.', $axis, ');')" />
        </xsl:for-each>
        <xsl:text> }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>		pointer = at;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
