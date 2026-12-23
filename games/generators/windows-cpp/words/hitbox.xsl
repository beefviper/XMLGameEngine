<?xml version="1.0" encoding="UTF-8"?>
<!-- hitbox.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <hitbox>: the part of a thing that touches others, so far in from each side of its
     picture. The edge of the window is met by all of it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="boxed" select="$kinds[not($parted)][ancestor-or-self::*[self::object or self::group][collisions/hitbox]]" />

  <!-- all of both touches where a rule of one about the other stands on it, stops at it,
       bounces off it or rides it: feet drawn in never sink into the floor -->
  <xsl:variable name="solid-rules" select="($kinds | $outer-groups)/collisions/collision[not(@edge)][.//land or .//stick or .//stop or .//bounce or .//ride or .//knock or .//deflect or .//shove]" />
  <xsl:variable name="wholly" select="$boxed and not($pixels) and $solid-rules[count((../.. | ../..//group) | $boxed) &lt; count(../.. | ../..//group) + count($boxed) or (@class | @object) = ($boxed/@class | $boxed/@name | $boxed/ancestor::group/@class)]" />
  <!-- "yes" for two that touch so -->
  <xsl:template name="touch-wholly">
    <xsl:param name="one" />
    <xsl:param name="other" />
    <xsl:if test="$wholly">
      <xsl:variable name="ones" select="$one/ancestor-or-self::*[self::object or self::group or self::member]" />
      <xsl:variable name="others" select="$other/ancestor-or-self::*[self::object or self::group or self::member]" />
      <xsl:if test="count($ones | $others | $boxed) &lt; count($ones | $others) + count($boxed) and ($ones/collisions/collision[count(. | $solid-rules) = count($solid-rules)][@class = $others/@class or @object = ($others/@name | $other/member/@name)] or $others/collisions/collision[count(. | $solid-rules) = count($solid-rules)][@class = $ones/@class or @object = ($ones/@name | $one/member/@name)])">yes</xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template match="hitbox" mode="knows-one">
    <xsl:choose>
      <xsl:when test="ancestor::map">of what is in a map</xsl:when>
      <xsl:when test="boolean(circle) != boolean(../..//sprite/circle)">of what is round and of what is not</xsl:when>
      <xsl:when test="circle and ($kinds | $outer-groups)[collisions/type]/collisions/collision[not(@edge)][@class = current()/../../@class or @object = current()/../../@name or not(@class or @object)]">that is round, met by what is touched by what is drawn</xsl:when>
      <xsl:when test="circle" />
      <xsl:when test="rectangle" />
      <xsl:when test="../..//sprite[2]/*[string(width) != string(../../sprite[1]/*/width) or string(height) != string(../../sprite[1]/*/height)] or ../..//sprite[not(*/width)]">of looks that are not all as big</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hitbox/all[not(*)] | hitbox/horizontal[not(*)] | hitbox/vertical[not(*)] | hitbox/left[not(*)] | hitbox/right[not(*)] | hitbox/top[not(*)] | hitbox/bottom[not(*)]" mode="knows">
    <xsl:if test="string(number(.)) = 'NaN'">worked out</xsl:if>
  </xsl:template>

  <xsl:template match="hitbox/circle | hitbox/circle/radius" mode="knows" />

  <!-- player.hitbox = Box{ { 3, 6 }, { 33, 15 } }; -->
  <xsl:template match="object | group | member" mode="its-hitbox">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:variable name="shape" select="(sprite | parent::group[current()/self::member]/sprite)[1]/*[width]" />
    <xsl:variable name="whose" select="ancestor-or-self::*[self::object or self::group][collisions/hitbox][1]" />
    <xsl:if test="$parted and $whose">
      <xsl:value-of select="concat($indent, $thing, '.hitboxes = { ')" />
      <xsl:for-each select="$whose/collisions/hitbox"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="part"><xsl:with-param name="shape" select="$shape" /></xsl:apply-templates></xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="$whose[not($parted)]/collisions/hitbox">
      <xsl:value-of select="concat($indent, $thing, '.hitbox = Box{ ')" />
      <xsl:choose>
        <!-- a round one, by the box round it -->
        <xsl:when test="circle">
          <xsl:variable name="across"><xsl:text>2 * </xsl:text><xsl:apply-templates select="circle/radius" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:variable>
          <xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template><xsl:value-of select="concat(', { ', $across, ', ', $across, ' }')" />
        </xsl:when>
        <xsl:when test="rectangle">
          <xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template>
          <xsl:text>, { </xsl:text><xsl:apply-templates select="rectangle/width" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="rectangle/height" mode="value" /><xsl:text> }</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="inset"><xsl:with-param name="shape" select="$shape" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- { 3, 6 }, { 33, 15 }: so far in from each side of $shape -->
  <xsl:template name="inset">
    <xsl:param name="shape" />
    <xsl:variable name="left" select="sum((left | horizontal[not(../left)] | all[not(../left or ../horizontal)])[1])" />
    <xsl:variable name="right" select="sum((right | horizontal[not(../right)] | all[not(../right or ../horizontal)])[1])" />
    <xsl:variable name="top" select="sum((top | vertical[not(../top)] | all[not(../top or ../vertical)])[1])" />
    <xsl:variable name="bottom" select="sum((bottom | vertical[not(../bottom)] | all[not(../bottom or ../vertical)])[1])" />
    <xsl:text>{ </xsl:text>
    <xsl:call-template name="literal"><xsl:with-param name="number" select="$left" /></xsl:call-template><xsl:text>, </xsl:text><xsl:call-template name="literal"><xsl:with-param name="number" select="$top" /></xsl:call-template>
    <xsl:text> }, { </xsl:text>
    <xsl:apply-templates select="$shape/width" mode="less"><xsl:with-param name="by" select="$left + $right" /></xsl:apply-templates>
    <xsl:text>, </xsl:text>
    <xsl:apply-templates select="$shape/height" mode="less"><xsl:with-param name="by" select="$top + $bottom" /></xsl:apply-templates>
    <xsl:text> }</xsl:text>
  </xsl:template>
  <xsl:template name="literal"><xsl:param name="number" /><xsl:value-of select="$number" /><xsl:if test="contains($number, '.')">f</xsl:if></xsl:template>
  <xsl:template match="width | height" mode="less">
    <xsl:param name="by" />
    <xsl:choose>
      <xsl:when test="string(number(.)) != 'NaN'"><xsl:call-template name="literal"><xsl:with-param name="number" select=". - $by" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:text> - </xsl:text><xsl:call-template name="literal"><xsl:with-param name="number" select="$by" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="box-type">
    <xsl:if test="$pixels or $boxed or $parted">
      <xsl:text>
// A place on the screen, or in a picture, and how big it is.
struct Box
{
	sf::Vector2f position;
	sf::Vector2f size;
};
</xsl:text>
    </xsl:if>
    <xsl:call-template name="part-types" />
  </xsl:template>
  <xsl:template name="touched-part">
    <xsl:if test="$boxed">// Where the part of it is that touches others.
inline Box touched(const Thing&amp; thing)
{
	if (thing.hitbox) { return { thing.position + thing.hitbox->position, thing.hitbox->size }; }
	return { thing.position, thing.size };
}

</xsl:if>
  </xsl:template>
</xsl:stylesheet>
