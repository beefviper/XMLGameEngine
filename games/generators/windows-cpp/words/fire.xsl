<?xml version="1.0" encoding="UTF-8"?>
<!-- fire.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <fire object="...">: one more of a piece leaves the thing, unless there are as
     many as may be. From the middle of its top, or of the side it looks to
     (<facing>). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="fire/@object" mode="knows" />
  <xsl:template match="fire" mode="knows">
    <xsl:choose>
      <xsl:when test="not($copied/@name = @object)">of what is no piece of this screen</xsl:when>
      <xsl:when test="not(ancestor::*[self::object or self::group])">by nothing</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- asked for only by what fires -->
  <xsl:template match="object/facing | group/facing" mode="knows">
    <xsl:if test="..//fire and (../actions/action[move or hop or go] or ..//chase or ..//aim)">that changes as it goes</xsl:if>
  </xsl:template>
  <xsl:template match="facing" mode="way">
    <xsl:variable name="way" select="normalize-space(.)" />
    <xsl:text>{ </xsl:text><xsl:value-of select="($way = 'right') - ($way = 'left')" /><xsl:text>, </xsl:text><xsl:value-of select="($way = 'down') - ($way = 'up')" /><xsl:text> }</xsl:text>
  </xsl:template>

  <!-- fire(makeEmber(), imp, { 0, 1 }), fireAhead(makeShell(), tank): true when one left -->
  <xsl:template match="fire" mode="refusable">
    <xsl:param name="thing" />
    <xsl:variable name="ahead" select="ancestor::*[self::object or self::group][1]/ancestor-or-self::*/heading" />
    <xsl:variable name="aimed" select="ancestor::*[self::object or self::group]//aim" />
    <xsl:text>fire</xsl:text><xsl:choose><xsl:when test="$aimed">Aimed</xsl:when><xsl:when test="$ahead">Ahead</xsl:when></xsl:choose><xsl:text>(make</xsl:text><xsl:apply-templates select="$copied[@name = current()/@object]" mode="title" /><xsl:value-of select="concat('(), ', $thing)" />
    <xsl:for-each select="ancestor::*[self::object or self::group][1]/facing[not($ahead or $aimed)]"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="way" /></xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="fire" mode="statement">
    <xsl:param name="thing" />
    <xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:template match="fire" mode="verb">
    <xsl:variable name="ahead" select="//fire[ancestor::*[self::object or self::group][1]/ancestor-or-self::*/heading]" />
    <xsl:variable name="facing" select="//fire[count(. | $ahead) != count($ahead)][ancestor::*[self::object or self::group][1]/facing]" />
    <xsl:if test="$ahead">
// Off from the thing's nose, the way it is turned, as fast as the shot goes; false
// when there is none to send.
inline bool fireAhead(Thing* shot, const Thing&amp; from)
{
	if (!shot) { return false; }
	const sf::Vector2f way = ahead(from.heading);
	shot->position = from.position + (from.size - shot->size) / 2.0f + way * (std::max(from.size.x, from.size.y) / 2);
	shot->velocity = way * std::hypot(shot->velocity.x, shot->velocity.y);
	return true;
}
</xsl:if>
    <xsl:if test="count(//fire) &gt; count($facing | $ahead)">
// Off from the middle of the thing's top; false when there is none to send.
inline bool fire(Thing* shot, const Thing&amp; from)
{
	if (!shot) { return false; }
	shot->position = { from.position.x + (from.size.x - shot->size.x) / 2, from.position.y };
	return true;
}
</xsl:if>
    <xsl:if test="$aimers//fire">
// Off the way it is aimed, just clear of the thing, as fast as the shot goes; as
// one that does not aim before it has. False when there is none to send.
inline bool fireAimed(Thing* shot, const Thing&amp; from)
{
	if (from.aim == sf::Vector2f{}) { return fire<xsl:if test="$aimers/heading">Ahead</xsl:if>(shot, from); }
	if (!shot) { return false; }
	const float clear = std::max(std::abs(from.aim.x) * (from.size.x + shot->size.x), std::abs(from.aim.y) * (from.size.y + shot->size.y)) / 2;
	shot->position = from.position + (from.size - shot->size) / 2.0f + from.aim * clear;
	shot->velocity = from.aim * std::hypot(shot->velocity.x, shot->velocity.y);
	return true;
}
</xsl:if>
    <xsl:if test="$facing">
// Off that way, just clear of the thing, as fast as the shot goes; false when
// there is none to send.
inline bool fire(Thing* shot, const Thing&amp; from, sf::Vector2f way)
{
	if (!shot) { return false; }
	const float clear = std::max(std::abs(way.x) * (from.size.x + shot->size.x), std::abs(way.y) * (from.size.y + shot->size.y)) / 2;
	shot->position = from.position + (from.size - shot->size) / 2.0f + way * clear;
	shot->velocity = way * std::hypot(shot->velocity.x, shot->velocity.y);
	return true;
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
