<?xml version="1.0" encoding="UTF-8"?>
<!-- animation.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <animation>: a look that is one picture after another, round and round. A thing
     knows which it is at and how long it has shown that. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="moving-looks" select="//objects//sprite/animation" />

  <xsl:template match="pictures/animation | pictures/animation/@name | sprite/animation | sprite/animation/@from | animation/seconds | animation/frame | frame/bitmap
      | sprite/animation/width | sprite/animation/height | frame/seconds" mode="knows" />
  <xsl:template match="sprite/animation" mode="knows" priority="1">
    <xsl:variable name="named" select="/game/pictures/animation[@name = current()/@from]" />
    <xsl:variable name="its" select="(. | $named)[frame or cell or cells]" />
    <xsl:choose>
      <xsl:when test="not($its)">of nothing</xsl:when>
      <xsl:when test="$its/*[not(self::seconds or self::frame or self::width or self::height)]"><xsl:value-of select="concat('with &lt;', name($its/*[not(self::seconds or self::frame or self::width or self::height)][1]), '&gt;')" /></xsl:when>
      <xsl:when test="$its/frame[not(bitmap) or *[not(self::bitmap or self::seconds)]]">of more than pictures</xsl:when>
      <xsl:when test="($its/seconds | $its/frame/seconds)[string(number(.)) = 'NaN']">at a pace that changes</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- the ones shown, a constant each: those by name, and those of a look alone -->
  <xsl:template match="pictures/animation" mode="called">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' animation')" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="sprite/animation" mode="called">
    <xsl:choose>
      <xsl:when test="@from"><xsl:apply-templates select="/game/pictures/animation[@name = current()/@from]" mode="called" /></xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="camel">
          <xsl:with-param name="name">
            <xsl:value-of select="ancestor::*[self::object or self::member or self::group][1]/@name" />
            <xsl:if test="ancestor::member[not(@name)]"><xsl:value-of select="concat(ancestor::group[1]/@name, count(ancestor::member/preceding-sibling::member) + 1)" /></xsl:if>
            <xsl:if test="../../sprite[2]"><xsl:value-of select="concat(' ', ../@name)" /></xsl:if>
            <xsl:text> animation</xsl:text>
          </xsl:with-param>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:variable name="animated" select="/game/pictures/animation[@name = $moving-looks/@from] | $moving-looks[not(@from)]" />
  <!-- inline const Animation emberAnimation{ { { emberPicture1, 0.1f }, ... } }; -->
  <xsl:template name="animation-constants">
    <xsl:for-each select="$animated">
      <xsl:variable name="seconds" select="seconds" />
      <xsl:text>&#9;inline const Animation </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{</xsl:text>
      <xsl:for-each select="frame">
        <xsl:if test="position() &gt; 1">,</xsl:if>
        <xsl:text> { &amp;</xsl:text><xsl:apply-templates select="bitmap" mode="called" /><xsl:text>, </xsl:text><xsl:apply-templates select="(seconds | $seconds[not(current()/seconds)])[1]" mode="value" /><xsl:text> }</xsl:text>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="animation-type">
    <xsl:if test="$moving-looks">
      <xsl:text>
// Pictures shown one after the other, round and round, each so many seconds.
struct Frame
{
	const Picture* picture;
	float seconds;
};
using Animation = std::vector&lt;Frame&gt;;
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="sprite[animation]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:value-of select="concat($indent, 'show(', $thing, ', ')" /><xsl:apply-templates select="animation" mode="called" /><xsl:text>);&#10;</xsl:text>
  </xsl:template>

  <!-- before the waits: each thing of the screen on top on to its next picture -->
  <xsl:template name="animate">
    <xsl:for-each select="$states[objects//sprite/animation]">
      <xsl:variable name="its" select="$kinds[generate-id(ancestor::state) = generate-id(current())]" />
      <xsl:variable name="indent" select="concat('&#9;&#9;', substring('&#9;', 1, count($screens)))" />
      <xsl:if test="$screens"><xsl:text>&#9;&#9;if (screen() == </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="shows"><xsl:apply-templates select="$its[.//sprite/animation]" mode="animate"><xsl:with-param name="indent" select="string($indent)" /></xsl:apply-templates></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($indent, 'for (Thing* thing : ')" /><xsl:apply-templates select="." mode="list" /><xsl:text>) { animate(*thing, elapsed); }&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$screens">&#9;&#9;}&#10;</xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="object | group" mode="animate">
    <xsl:param name="indent" />
    <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:variable>
    <xsl:choose>
      <xsl:when test="$loop != ''"><xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { ')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$indent" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>animate(</xsl:text><xsl:apply-templates select="." mode="it" /><xsl:text>, elapsed);</xsl:text>
    <xsl:if test="$loop != ''"> }</xsl:if><xsl:text>&#10;</xsl:text>
  </xsl:template>

  <!-- in verbs.h, after how a picture is shown -->
  <xsl:template name="animation-verbs">
    <xsl:if test="$moving-looks">
// Drawn as those pictures, from the first of them.
inline void show(Thing&amp; thing, const Animation&amp; animation)
{
	show(thing, *animation.front().picture);
	thing.animation = &amp;animation;
}

// On to its next picture when this one's time is up.
inline void animate(Thing&amp; thing, float elapsed)
{
	if (!thing.animation || !thing.visible) { return; }
	thing.shownFor += elapsed;
	for (float seconds = (*thing.animation)[thing.at].seconds; thing.shownFor >= seconds - slack; seconds = (*thing.animation)[thing.at].seconds)
	{
		thing.shownFor = std::max(0.0f, thing.shownFor - seconds);
		thing.at = (thing.at + 1) % thing.animation->size();
		thing.picture = (*thing.animation)[thing.at].picture;
	}
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
