<?xml version="1.0" encoding="UTF-8"?>
<!-- forces.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- What moves a thing from outside it: an <air> or a <water> it is in, a <gravity> of
     a place, and a <throw>. Each moves what has a <mass>, the heavier the less. How a
     thing's own stuff or ground flows is two numbers of its own, flowX and flowY
     (../../words/places.xsl), which each frame begins by taking for its flow. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="fluids" select="$kinds[air or water]" />
  <xsl:variable name="zones" select="$kinds[gravity]" />
  <xsl:variable name="felt" select="$kinds[not(ancestor::map)][mass][$fluids or $zones]" />
  <xsl:variable name="floating" select="$felt[density][$fluids/water]" />
  <xsl:variable name="flowing" select="$kinds[surface/flow]" />
  <xsl:variable name="with-flow" select="$kinds[surface/flow or air/flow or water/flow]" />
  <xsl:variable name="weighed-in" select="//knock or //throw or $felt or $bodies" />

  <xsl:template match="object/air | object/water | object/gravity | object/density | group/air | group/water | group/gravity | group/density
      | air/flow | water/flow | surface/flow | flow/x | flow/y | air/drag | water/drag | gravity/x | gravity/y" mode="knows" />
  <xsl:template match="air | water | gravity | surface[flow]" mode="knows" priority="2"><xsl:choose><xsl:when test="ancestor::map">of what is in a map</xsl:when><xsl:when test="(self::gravity or self::water) and $felt[count(. | $drivers) = count($drivers)]">with a &lt;thrust&gt; or a &lt;pull&gt; on what is in it</xsl:when></xsl:choose></xsl:template>
  <xsl:template match="variables/variable[contains(' flow around halfLife density gravity isWater ', concat(' ', @name, ' '))]" mode="knows" priority="6"><xsl:if test="$with-flow or $felt">named as a field of its own</xsl:if></xsl:template>

  <xsl:template name="force-types">
    <xsl:if test="$felt">
// What a thing is in: how fast that brings it to its own speed, and which way<xsl:if test="$floating">,
// how much of it is held up</xsl:if><xsl:if test="$zones">, and what pulls it there in place of its own weight</xsl:if>.
struct Around
{
	float rate = 0;
	sf::Vector2f push;
<xsl:if test="$floating">	float lift = 0;
</xsl:if><xsl:if test="$zones">	std::optional&lt;sf::Vector2f&gt; gravity;
</xsl:if>};
</xsl:if>
  </xsl:template>
  <xsl:template name="force-fields">
    <xsl:if test="$with-flow">&#9;std::optional&lt;sf::Vector2f&gt; flow; // how fast its ground, its air or its water goes&#10;</xsl:if>
    <xsl:if test="$fluids">&#9;float halfLife = 0; // it is air or water: the seconds it takes to bring a mass of 1 halfway to its speed&#10;</xsl:if>
    <xsl:if test="$floating and $fluids/air">&#9;bool isWater = false;&#10;</xsl:if>
    <xsl:if test="$floating">&#9;float density = 0; // that of water being 1; none: water does not hold it up&#10;</xsl:if>
    <xsl:if test="$zones">&#9;std::optional&lt;sf::Vector2f&gt; gravity; // what falls in it falls so&#10;</xsl:if>
    <xsl:if test="$felt">&#9;Around around{};&#10;</xsl:if>
  </xsl:template>

  <!-- fan.halfLife = 0.3f; -->
  <xsl:template match="object | group | member" mode="force-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select=". | parent::group[current()/self::member]">
      <xsl:for-each select="air | water">
        <xsl:value-of select="concat($indent, $thing, '.halfLife = ')" />
        <xsl:choose>
          <xsl:when test="drag"><xsl:apply-templates select="drag" mode="value" /></xsl:when>
          <xsl:when test="self::water">0.2f</xsl:when>
          <xsl:otherwise>0.3f</xsl:otherwise>
        </xsl:choose>
        <xsl:text>;&#10;</xsl:text>
        <xsl:if test="self::water and $floating and $fluids/air"><xsl:value-of select="concat($indent, $thing, '.isWater = true;&#10;')" /></xsl:if>
      </xsl:for-each>
      <xsl:for-each select="gravity">
        <xsl:value-of select="concat($indent, $thing, '.gravity = sf::Vector2f{ ')" /><xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if>
        <xsl:text>, </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if><xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="density[$floating]"><xsl:value-of select="concat($indent, $thing, '.density = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- in a frame: pond.flow = { pond.flowX, 0 }; -->
  <xsl:template match="object | group" mode="flow-call">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
    <xsl:choose>
      <xsl:when test="$loop != ''"><xsl:value-of select="concat(substring-before(concat($loop, '&#10;'), '&#10;'), ' { ')" /></xsl:when>
      <xsl:otherwise><xsl:text>&#9;&#9;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat($one, '.flow = { ')" />
    <xsl:call-template name="flow-half"><xsl:with-param name="one" select="$one" /><xsl:with-param name="half" select="'flow-x'" /></xsl:call-template>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="flow-half"><xsl:with-param name="one" select="$one" /><xsl:with-param name="half" select="'flow-y'" /></xsl:call-template>
    <xsl:text> };</xsl:text><xsl:if test="$loop != ''"> }</xsl:if><xsl:text>&#10;</xsl:text>
  </xsl:template>
  <xsl:template name="flow-half">
    <xsl:param name="one" />
    <xsl:param name="half" />
    <xsl:variable name="number" select="variables/variable[@name = $half]" />
    <xsl:choose>
      <xsl:when test="$number"><xsl:value-of select="concat($one, '.')" /><xsl:for-each select="$number"><xsl:call-template name="member-name" /></xsl:for-each></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="mass" mode="verb">
    <xsl:variable name="its"><xsl:choose><xsl:when test="$surfaces">thing->under.drag</xsl:when><xsl:otherwise>thing->drag</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:if test="$felt">
// What each with a mass is in, asked of where it is halfway through the frame.
inline void feel(const std::vector&lt;Thing*&gt;&amp; things, float seconds)
{
	for (Thing* thing : things)
	{
		thing->around = {};
		if (thing->mass &lt;= 0 || !thing->visible) { continue; }
		const sf::Vector2f from = thing->position + thing->velocity * (seconds / 2);
		const sf::Vector2f to = from + thing->size;
<xsl:if test="$zones">		const sf::Vector2f middle = from + thing->size / 2.0f;
</xsl:if>		for (const Thing* other : things)
		{
			if (other == thing || !other->visible) { continue; }
			const sf::Vector2f end = other->position + other->size;
<xsl:if test="$zones">			if (other->gravity &amp;&amp; middle.x >= other->position.x &amp;&amp; middle.y >= other->position.y &amp;&amp; middle.x &lt; end.x &amp;&amp; middle.y &lt; end.y) { thing->around.gravity = other->gravity; }
</xsl:if><xsl:if test="$fluids">			const float across = std::min(to.x, end.x) - std::max(from.x, other->position.x);
			const float down = std::min(to.y, end.y) - std::max(from.y, other->position.y);
			if (other->halfLife &lt;= 0 || across &lt;= 0 || down &lt;= 0) { continue; }
			const float share = across * down / (thing->size.x * thing->size.y);
			const float rate = std::numbers::ln2_v&lt;float&gt; / other->halfLife * share / thing->mass;
			thing->around.rate += rate;
<xsl:if test="$fluids/*/flow">			thing->around.push += other->flow.value_or(sf::Vector2f{}) * rate;
</xsl:if><xsl:if test="$floating">			if (thing->density > 0<xsl:if test="$fluids/air"> &amp;&amp; other->isWater</xsl:if>) { thing->around.lift = std::min(thing->around.lift + share, 1.0f); }
</xsl:if></xsl:if>		}
	}
}

// What is pushed gains speed, and what drags, or is in the air or the water, loses half
// of it every so many seconds.
inline void changeSpeeds(const std::vector&lt;Thing*&gt;&amp; things, float <xsl:choose><xsl:when test="$gains-when = 'each'">whole, bool before</xsl:when><xsl:otherwise>seconds</xsl:otherwise></xsl:choose>)
{
	for (Thing* thing : things)
	{
<xsl:if test="$gains-when = 'each'">		const float seconds = shareOf(*thing, whole, before);
</xsl:if><xsl:if test="$rubbing">		thing->rest.ago += seconds;
		if (lies(*thing)) { continue; }
</xsl:if><xsl:if test="$footed">		if (thing->grounded<xsl:if test="$climbs"> || thing->climbing</xsl:if>) { continue; }
</xsl:if><xsl:if test="$gaining or $zones">		sf::Vector2f push = <xsl:choose>
  <xsl:when test="$zones and $gaining">thing->around.gravity.value_or(thing->acceleration)</xsl:when>
  <xsl:when test="$zones">thing->around.gravity.value_or(sf::Vector2f{})</xsl:when>
  <xsl:otherwise>thing->acceleration</xsl:otherwise></xsl:choose>;
<xsl:if test="$floating">		if (thing->density > 0) { push *= 1 - thing->around.lift / thing->density; } // it floats, or sinks more slowly
</xsl:if>		push += thing->around.push;
</xsl:if><xsl:if test="not($gaining or $zones)">		const sf::Vector2f push = thing->around.push;
</xsl:if>		const float rate = thing->around.rate<xsl:if test="//object/drag | //group/drag"> + (<xsl:value-of select="$its" /> > 0 ? std::numbers::ln2_v&lt;float&gt; / <xsl:value-of select="$its" /> : 0)</xsl:if>;
		if (rate &lt;= 0)
		{
			thing->velocity += push * seconds;
			continue;
		}
		const float felt = -std::expm1(-rate * seconds) / rate; // those seconds, fewer as it nears that speed
		thing->velocity += (push - thing->velocity * rate) * felt;
	}
}
</xsl:if>
  </xsl:template>

  <!-- throwOff(banger, other, blast, reach); -->
  <xsl:template match="throw" mode="knows">
    <xsl:choose>
      <xsl:when test="@who = 'other' and ancestor::found" />
      <xsl:when test="$objects[not(ancestor::map)]/@name = @object" />
      <xsl:otherwise>of what is no one thing</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="throw/fade | throw/@who | throw/@object" mode="knows" priority="2" />
  <xsl:template match="throw" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('throwOff(', $thing, ', ')" />
    <xsl:choose>
      <xsl:when test="@object"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /></xsl:when>
      <xsl:otherwise>other</xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template>
    <xsl:for-each select="fade"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="throw" mode="verb">
    <xsl:variable name="fades" select="boolean(//throw/fade)" />
// Sends another straight away from a thing, the heavier the slower<xsl:if test="$fades">; with a `fade`, the
// slower the further off it is, and not at all from there on</xsl:if>.
inline void throwOff(const Thing&amp; thing, Thing&amp; other, float speed<xsl:if test="$fades">, float fade = std::numeric_limits&lt;float&gt;::infinity()</xsl:if>)
{
	if (other.mass &lt;= 0 || !other.visible) { return; }
	const sf::Vector2f way = other.position + other.size / 2.0f - thing.position - thing.size / 2.0f;
	const float apart = <xsl:call-template name="how-long" />;
	other.velocity += (apart > 0 ? <xsl:call-template name="one-long"><xsl:with-param name="way" select="'way'" /><xsl:with-param name="length" select="'apart'" /></xsl:call-template> : sf::Vector2f{ 0, -1 }) * (speed<xsl:if test="$fades"> * std::max(0.0f, 1 - apart / fade)</xsl:if> / other.mass);
}
</xsl:template>
</xsl:stylesheet>
