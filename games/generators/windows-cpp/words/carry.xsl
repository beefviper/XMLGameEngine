<?xml version="1.0" encoding="UTF-8"?>
<!-- carry.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <carry />: picks up what it touched, one thing at a time, and takes it along where it
     was held until a <drop /> or until either starts again. What is carried goes as
     its carrier does, so it still meets what is on the way. A carrier that swings takes it
     round its hinge, as fast as that point of it goes. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="carries" select="($kinds[not(parent::map)] | $outer-groups)/collisions//carry" />
  <xsl:variable name="drops" select="($kinds[not(parent::map)] | $outer-groups)[not(.//pick)]//drop" />
  <!-- what may be let go as it starts again: the carriers, and what they carry -->
  <xsl:variable name="carried-about" select="$carries/ancestor::collision/@class | $carries/ancestor::collision/@object" />
  <xsl:variable name="held-things" select="($objects | $grids)[(. | ancestor::group)/collisions//carry or (@name | @class | ancestor::group/@name | ancestor::group/@class) = $carried-about]" />

  <xsl:template match="collision[not(@edge)]/carry" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">in a map</xsl:when>
      <xsl:when test="$swinging and not($carries[not(ancestor::*[self::object or self::group][last()]/descendant-or-self::*[count(. | $swinging) = count($swinging)])])" />
      <xsl:when test="(ancestor::object | ancestor::group)/heading or $swinging">by one that turns</xsl:when>
      <xsl:when test="not(ancestor::collision/@class or ancestor::collision/@object)">of whatever it touches</xsl:when>
      <xsl:when test="$copied[(@name | @class | ancestor::group/@name | ancestor::group/@class) = current()/ancestor::collision/@*[name() = 'class' or name() = 'object']] or ancestor::group[@copies]">of or by copies</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="drop" mode="knows">
    <xsl:if test="not((ancestor::object | ancestor::group)/collisions//carry) or ancestor::map">by one that carries nothing</xsl:if>
  </xsl:template>

  <xsl:template match="carry" mode="statement"><xsl:param name="thing" />
    <!-- not taken, nothing more is done -->
    <xsl:choose>
      <xsl:when test="following-sibling::*"><xsl:value-of select="concat('if (!pickUp(', $thing, ', other)) { return; }')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('pickUp(', $thing, ', other);')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="drop" mode="statement"><xsl:param name="thing" /><xsl:value-of select="concat('putDown(', $thing, ');')" /></xsl:template>

  <!-- as it starts again -->
  <xsl:template name="let-go-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:if test="(self::object | self::member | self::group/descendant-or-self::group | self::group//member)[count(. | $held-things) = count($held-things)]"><xsl:value-of select="concat($indent, 'letGo(', $thing, ');&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template name="carry-fields">
    <xsl:if test="$carries">
      <xsl:text>	Thing* carries = nullptr; // what it takes along, and how far off
	sf::Vector2f carriedAt;
	Thing* carrier = nullptr; // what takes it along
</xsl:text>
      <xsl:if test="$drops">&#9;const Thing* dropped = nullptr; // not picked up again until it is left&#10;</xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- in a frame, before the move and after it -->
  <xsl:template name="take-along">
    <xsl:param name="list" />
    <xsl:value-of select="concat('&#9;&#9;takeAlong(', $list, ');&#10;')" />
  </xsl:template>
  <xsl:template name="hold-carried">
    <xsl:param name="list" />
    <xsl:value-of select="concat('&#9;&#9;holdCarried(', $list, ');&#10;')" />
  </xsl:template>

  <xsl:template match="carry" mode="verb">
    <xsl:text>
// Neither carries nor is carried any more.
inline void letGo(Thing&amp; thing)
{
	if (thing.carrier) { thing.carrier->carries = nullptr; }
	if (thing.carries) { thing.carries->carrier = nullptr; }
	thing.carrier = nullptr;
	thing.carries = nullptr;
</xsl:text><xsl:if test="$drops">&#9;thing.dropped = nullptr;&#10;</xsl:if><xsl:text>}

// Picked up and taken along, held where it is now: one at a time, and by one;
// false when it was carried already, or not yet left.
inline bool pickUp(Thing&amp; thing, Thing&amp; other)
{
	if (thing.carries == &amp;other</xsl:text><xsl:if test="$drops"> || thing.dropped == &amp;other</xsl:if><xsl:text>) { return false; }
	if (thing.carries) { thing.carries->carrier = nullptr; }
	if (other.carrier) { other.carrier->carries = nullptr; }
	thing.carries = &amp;other;
	thing.carriedAt = </xsl:text><xsl:choose><xsl:when test="$swinging">turnedBy(other.position + other.size / 2.0f - hingeOf(thing), -thing.heading)</xsl:when><xsl:otherwise>other.position - thing.position</xsl:otherwise></xsl:choose><xsl:text>;
	other.carrier = &amp;thing;
	return true;
}

// What is carried goes as its carrier does, so that it meets what is on the way.
inline void takeAlong(const std::vector&lt;Thing*>&amp; things)
{
	for (Thing* thing : things)
	{
		if (!thing->carries) { continue; }
		if (thing->visible &amp;&amp; thing->carries->visible) { thing->carries->riding = </xsl:text><xsl:choose><xsl:when test="$whole-speeds">thing->velocity<xsl:if test="$striders"> * thing->stride</xsl:if> + thing->riding</xsl:when><xsl:otherwise>motion(*thing)</xsl:otherwise></xsl:choose><xsl:text> - thing->carries->velocity; }
		else { letGo(*thing); }
	}
}

// Exactly where it is held, its carrier stopped on the way or not</xsl:text><xsl:if test="$swinging">: round its hinge, and
// as fast as that point of it goes</xsl:if><xsl:text>.
inline void holdCarried(const std::vector&lt;Thing*>&amp; things)
{
	for (Thing* thing : things)
	{
</xsl:text><xsl:choose><xsl:when test="$swinging">		if (thing->carries)
		{
			const sf::Vector2f middle = hingeOf(*thing) + turnedBy(thing->carriedAt, thing->heading);
			thing->carries->position = middle - thing->carries->size / 2.0f;
			thing->carries->velocity = speedAt(*thing, middle);
		}
</xsl:when><xsl:otherwise>		if (thing->carries) { thing->carries->position = thing->position + thing->carriedAt; }
</xsl:otherwise></xsl:choose><xsl:if test="$drops">&#9;&#9;if (thing->dropped &amp;&amp; !overlapping(*thing, *thing->dropped)) { thing->dropped = nullptr; }&#10;</xsl:if><xsl:text>	}
}
</xsl:text>
  </xsl:template>
  <xsl:template match="drop" mode="verb">
    <xsl:if test="$drops">
// Puts down what it carries, not picked up again until the two are apart.
inline void putDown(Thing&amp; thing)
{
	if (!thing.carries) { return; }
	thing.dropped = thing.carries;
	thing.carries->carrier = nullptr;
	thing.carries = nullptr;
}
</xsl:if>
  </xsl:template>
  <xsl:template name="overlapping-verb">
    <xsl:if test="$drops or //condition/@touching">
// Whether their boxes overlap now.
inline bool overlapping(const Thing&amp; one, const Thing&amp; other)
{
	return one.position.x &lt; other.position.x + other.size.x &amp;&amp; other.position.x &lt; one.position.x + one.size.x
		&amp;&amp; one.position.y &lt; other.position.y + other.size.y &amp;&amp; other.position.y &lt; one.position.y + one.size.y;
}
</xsl:if><xsl:if test="$asks-what-is-on-it">
// Whether any of those in the game is on it now.
template &lt;typename Things&gt;
bool isOnAny(const Thing&amp; thing, const Things&amp; things)
{
	return std::any_of(things.begin(), things.end(), [&amp;thing](const auto&amp; each)
		{
			const Thing&amp; other = itself(each);
			return other.visible<xsl:if test="$rooms"> &amp;&amp; other.here</xsl:if> &amp;&amp; &amp;other != &amp;thing &amp;&amp; overlapping(thing, other);
		});
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
