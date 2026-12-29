<?xml version="1.0" encoding="UTF-8"?>
<!-- grip.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <grip>: a thing turned some way goes where it points, more or less. A <surface>
     is ground with a drag and a grip of its own, for what is over it. One that lands
     and is turned no way slides into a walk and out of it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="gripping" select="$kinds[grip or ancestor::group/grip]" />
  <xsl:variable name="slithering" select="$gripping[not(heading or ancestor::group/heading)]" />
  <xsl:variable name="surfaces" select="$kinds[(. | ancestor::group)/surface[drag or grip]]" />

  <xsl:template match="object/grip | group/grip" mode="knows"><xsl:if test="not(../heading or ancestor::group/heading)"><xsl:choose>
    <xsl:when test="not(..//land and ../acceleration/y)">of what is turned no way</xsl:when>
    <xsl:when test="$gripping[heading or ancestor::group/heading]">of what walks, beside what is turned</xsl:when>
  </xsl:choose></xsl:if></xsl:template>
  <xsl:template match="object/surface | group/surface | surface/drag | surface/grip" mode="knows" />
  <xsl:template match="surface[drag or grip]" mode="knows" priority="1"><xsl:if test="not(drag and grip)">that leaves one as it is</xsl:if></xsl:template>

  <xsl:template name="ground-type">
    <xsl:if test="$surfaces">
// What it is like to go over some ground: the seconds it takes to lose half the
// speed, and half of what goes across the way one is turned.
struct Ground
{
	float drag;
	float grip;
};
</xsl:if>
  </xsl:template>
  <xsl:template name="ground-fields">
    <xsl:if test="$gripping">&#9;float grip = 0; // the seconds it takes to <xsl:choose><xsl:when test="$slithering">come halfway to the speed its keys ask for</xsl:when><xsl:otherwise>lose half its speed across the way it is turned</xsl:otherwise></xsl:choose><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:if test="$surfaces">&#9;std::optional&lt;Ground&gt; ground; // it is that&#10;&#9;Ground under{}; // what it is over: that ground, or its own drag and grip&#10;</xsl:if>
  </xsl:template>

  <xsl:template match="grip" mode="verb">
<xsl:if test="$surfaces">
// What each is over: the last of the grounds that its middle is on.
inline void findGround(const std::vector&lt;Thing*&gt;&amp; things)
{
	for (Thing* thing : things)
	{
		thing->under = { thing->drag, thing->grip };
		if (thing->grip &lt;= 0) { continue; }
		const sf::Vector2f middle = thing->position + thing->size / 2.0f;
		for (const Thing* other : things)
		{
			const sf::Vector2f in = middle - other->position;
			if (other->ground &amp;&amp; in.x >= 0 &amp;&amp; in.y >= 0 &amp;&amp; in.x &lt; other->size.x &amp;&amp; in.y &lt; other->size.y) { thing->under = *other->ground; }
		}
	}
}
</xsl:if>
<xsl:if test="$slithering">
// On its feet it slides into a walk, and out of one: part of the way to the speed
// its keys ask for, and there once it is near. In a jump it goes on as it went.
inline void grip(const std::vector&lt;Thing*&gt;&amp; things, float seconds)
{
	for (Thing* thing : things)
	{
		if (thing->grip &lt;= 0<xsl:if test="$jumps"> || thing->jumping</xsl:if><xsl:if test="$climbs"> || thing->climbing</xsl:if>) { continue; }
		thing->velocity.x = thing->across + (thing->velocity.x - thing->across) * std::pow(0.5f, seconds / thing->grip);
		if (std::abs(thing->velocity.x - thing->across) &lt; 3) { thing->velocity.x = thing->across; }
	}
}
</xsl:if><xsl:if test="not($slithering)"><xsl:variable name="its"><xsl:choose><xsl:when test="$surfaces">thing->under.grip</xsl:when><xsl:otherwise>thing->grip</xsl:otherwise></xsl:choose></xsl:variable>
// What grips the ground goes the way it is turned, and slides when it grips little.
inline void grip(const std::vector&lt;Thing*&gt;&amp; things, float seconds)
{
	for (Thing* thing : things)
	{
		if (<xsl:value-of select="$its" /> &lt;= 0) { continue; }
		const sf::Vector2f way = ahead(thing->heading);
		const sf::Vector2f across = thing->velocity - way * (thing->velocity.x * way.x + thing->velocity.y * way.y);
		thing->velocity -= across * (1 - std::pow(0.5f, seconds / <xsl:value-of select="$its" />));
	}
}
</xsl:if></xsl:template>
</xsl:stylesheet>
