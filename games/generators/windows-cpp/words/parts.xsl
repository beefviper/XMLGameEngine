<?xml version="1.0" encoding="UTF-8"?>
<!-- parts.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <hitbox name="fist">, on a thing or on a picture of its animation: several parts of
     it touch others, and a rule says which, <collision by="fist" hitbox="body">. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="parted" select="($kinds | $outer-groups)/collisions/hitbox[@name or ../hitbox[2]] | $kinds//frame/hitbox" />

  <!-- some of them come and go with the picture -->
  <xsl:variable name="reshaped" select="$parted[parent::frame]" />

  <xsl:template match="hitbox/@name | frame/hitbox | hitbox/rectangle | hitbox/position | hitbox/position/x | hitbox/position/y" mode="knows" />
  <xsl:template match="hitbox" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not($parted)"><xsl:apply-templates select="." mode="knows-one" /></xsl:when>
      <xsl:when test="ancestor::map">of what is in a map</xsl:when>
      <xsl:when test="$pixels or $round">beside things touched by what is drawn</xsl:when>
      <xsl:when test="$unlesses or //condition/@touching">beside rules about what a thing is on</xsl:when>
      <xsl:when test="*[not(self::rectangle or self::position or self::left or self::right or self::top or self::bottom or self::all or self::horizontal or self::vertical)]">that is no box</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="collision/@by | collision/@hitbox" mode="knows">
    <xsl:if test="not($parted/@name = string(.))">that nothing has</xsl:if>
  </xsl:template>

  <!-- the parts by name -->
  <xsl:variable name="part-names" select="$parted/@name[not(. = ancestor::*/preceding::hitbox[count(. | $parted) = count($parted)]/@name) and not(. = ../preceding-sibling::hitbox/@name)]" />
  <xsl:template name="part-types">
    <xsl:if test="$parted">
      <xsl:text>
// The parts of things that touch others.
enum class Part { Any</xsl:text>
      <xsl:for-each select="$part-names"><xsl:text>, </xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="string(.)" /></xsl:call-template></xsl:for-each>
      <xsl:text> };
struct Hitbox
{
	Part part;
	Box box;
};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- Part::Fist -->
  <xsl:template match="@by | @hitbox | hitbox/@name" mode="part-name">Part::<xsl:call-template name="capital"><xsl:with-param name="name" select="string(.)" /></xsl:call-template></xsl:template>

  <!-- { Part::Fist, { { 52, 12 }, { 12, 12 } } } -->
  <xsl:template match="hitbox" mode="part">
    <xsl:param name="shape" />
    <xsl:text>{ </xsl:text>
    <xsl:choose><xsl:when test="@name"><xsl:apply-templates select="@name" mode="part-name" /></xsl:when><xsl:otherwise>Part::Any</xsl:otherwise></xsl:choose>
    <xsl:text>, { </xsl:text>
    <xsl:choose>
      <xsl:when test="rectangle">
        <xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template>
        <xsl:text>, { </xsl:text><xsl:apply-templates select="rectangle/width" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="rectangle/height" mode="value" /><xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="inset"><xsl:with-param name="shape" select="$shape" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text> } }</xsl:text>
  </xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="parts-touching">
// The first moment that a part of one meets a part of the other in the next
// `seconds`, if any does. Two standing still do not.
inline std::optional&lt;Meeting&gt; meeting(const Thing&amp; one, const Thing&amp; other, float seconds)
{
<xsl:if test="$dying">	if (!one.visible || !other.visible) { return std::nullopt; } // out of the game
</xsl:if><xsl:if test="$rooms">	if (!one.here || !other.here) { return std::nullopt; }
</xsl:if><xsl:if test="$untouched">	if (!one.touchable || !other.touchable) { return std::nullopt; }
</xsl:if>	if (<xsl:call-template name="still"><xsl:with-param name="thing" select="'one'" /></xsl:call-template> &amp;&amp; <xsl:call-template name="still"><xsl:with-param name="thing" select="'other'" /></xsl:call-template>) { return std::nullopt; }
	const sf::Vector2f speed = <xsl:call-template name="motion"><xsl:with-param name="thing" select="'one'" /></xsl:call-template> - <xsl:call-template name="motion"><xsl:with-param name="thing" select="'other'" /></xsl:call-template>;
	std::optional&lt;Meeting&gt; first;
	eachPart(one, [&amp;](Part, const Box&amp; its)
	{
		eachPart(other, [&amp;](Part, const Box&amp; others)
		{
			const auto met = meeting(its, others, speed, seconds);
			if (met &amp;&amp; (!first || met->time &lt; first->time)) { first = met; }
		});
	});
	return first;
}

// Whether that part of one touches that part of the other, side by side too.
inline bool partsTouch(const Thing&amp; one, Part part, const Thing&amp; other, Part others)
{
	constexpr float hair = 0.01f;
	bool found = false;
	eachPart(one, [&amp;](Part its, const Box&amp; box)
	{
		if (part != Part::Any &amp;&amp; its != part) { return; }
		eachPart(other, [&amp;](Part theirs, const Box&amp; there)
		{
			if (others != Part::Any &amp;&amp; theirs != others) { return; }
			const Span across = overlap(box.position.x - hair, box.size.x + 2 * hair, there.position.x, there.size.x, 0);
			const Span down = overlap(box.position.y - hair, box.size.y + 2 * hair, there.position.y, there.size.y, 0);
			if (across.from &lt; 0 &amp;&amp; down.from &lt; 0) { found = true; }
		});
	});
	return found;
}
</xsl:template>
  <xsl:template name="each-part">
// Goes over the parts of it that touch others, where they are: its own, or all of
// it, and those of the picture it shows.
template &lt;typename Use&gt;
void eachPart(const Thing&amp; thing, Use use)
{
	if (thing.hitboxes.empty()) { use(Part::Any, Box{ thing.position, thing.size }); }
	for (const Hitbox&amp; its : thing.hitboxes) { use(its.part, Box{ thing.position + its.box.position, its.box.size }); }
<xsl:if test="$parted[parent::frame]">	if (!thing.animation) { return; }
	for (const Hitbox&amp; its : thing.animation->frames[thing.at].hitboxes) { use(its.part, Box{ thing.position + its.box.position, its.box.size }); }
</xsl:if>}

</xsl:template>
</xsl:stylesheet>
