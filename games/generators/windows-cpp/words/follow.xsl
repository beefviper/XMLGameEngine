<?xml version="1.0" encoding="UTF-8"?>
<!-- follow.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <follow path="outer">: a thing goes along a path, its steps one after the other,
     and stops at the end of it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="followers" select="$kinds[(. | ancestor::group)/*[self::timers or self::actions or self::collisions]//follow]" />

  <xsl:template match="game/paths | paths/path | path/@name | path/speed | path/step | step/x | step/y | follow | follow/@path" mode="knows" />
  <xsl:template match="path/step" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="*[not(self::x or self::y)]">with something to do on the way</xsl:when>
      <xsl:when test=".//*[not(*)][contains(., '.') and string(number(.)) = 'NaN']">as far as something is</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- outerPath -->
  <xsl:template match="path" mode="called"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' path')" /></xsl:call-template></xsl:template>
  <xsl:template name="path-constants">
    <xsl:if test="paths/path[@name = //follow/@path]">
      <xsl:text>&#10;&#9;// The ways through the window: how fast, and each step across and down.&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="paths/path[@name = //follow/@path]">
      <xsl:text>&#9;inline const Path </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ </xsl:text>
      <xsl:apply-templates select="speed" mode="value" /><xsl:text>, { </xsl:text>
      <xsl:for-each select="step">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:text>{ </xsl:text><xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if>
        <xsl:text>, </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if><xsl:text> }</xsl:text>
      </xsl:for-each>
      <xsl:text> } };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="path-type">
    <xsl:if test="$followers">
// A way to go: its steps one after the other, at `speed` pixels a second.
struct Path
{
	float speed;
	std::vector&lt;sf::Vector2f&gt; steps;
};
</xsl:if>
  </xsl:template>
  <xsl:template name="path-fields">
    <xsl:if test="$followers">&#9;const Path* path = nullptr; // the one it is on&#10;&#9;std::size_t step = 0; // which of its steps, and what is left of that&#10;&#9;sf::Vector2f left;&#10;</xsl:if>
  </xsl:template>

  <xsl:template match="follow" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('follow(', $thing, ', ')" /><xsl:apply-templates select="/game/paths/path[@name = current()/@path]" mode="called" /><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="follow" mode="verb">
// Sets off along a path; one on its way already goes on.
inline void follow(Thing&amp; thing, const Path&amp; path)
{
	if (thing.path) { return; }
	thing.path = &amp;path;
	thing.step = 0;
	thing.left = path.steps.front();
	thing.velocity = {};
}

// What is on a path goes so fast that this frame takes it as far along as it
// should: past the corners it reaches, and on from there.
inline void goAlongPaths(const std::vector&lt;Thing*&gt;&amp; things, float seconds)
{
	for (Thing* thing : things)
	{
		if (!thing->path<xsl:if test="$dying"> || !thing->visible</xsl:if>) { continue; }
		const std::vector&lt;sf::Vector2f&gt;&amp; steps = thing->path->steps;
		float further = thing->path->speed * seconds;
		float distance = std::hypot(thing->left.x, thing->left.y);
		while (distance &lt;= further &amp;&amp; thing->step + 1 &lt; steps.size())
		{
			thing->position += thing->left;
			further -= distance;
			thing->left = steps[++thing->step];
			distance = std::hypot(thing->left.x, thing->left.y);
		}
		if (distance &lt; 0.001f) // at its end
		{
			thing->velocity = {};
			thing->path = nullptr;
			continue;
		}
		const sf::Vector2f way = thing->left * std::min(further / distance, 1.0f);
		thing->velocity = way / seconds;
		thing->left -= way;
<xsl:if test="$followers[heading or ancestor::group/heading]">		turnTo(*thing, way);
</xsl:if>	}
}
</xsl:template>
</xsl:stylesheet>
