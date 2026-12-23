<?xml version="1.0" encoding="UTF-8"?>
<!-- hop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <hop>: a step made at once, judged where it lands, refused where that is out
     of the window. In a rule <move> is such a step too, never refused.

     What puts a thing somewhere has moved it: it meets what is there, though
     neither goes anywhere. So each thing knows where the last frame left it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="placing" select="($kinds[not(parent::map)] | $outer-groups)[actions/action/hop or collisions/collision/move or .//timer//move]
      | //*[self::set or self::inc or self::dec][@variable = 'x' or @variable = 'y' or contains(@variable, '.x') and not(contains(@variable, 'velocity.')) or contains(@variable, '.y') and not(contains(@variable, 'velocity.'))] | $reshaped | //touchable
      | $copied[not(velocity)][@class = //collision/@class or @name = //collision/@object][not(//*[self::fire or self::spawn][@object = current()/@name][velocity])]" />

  <xsl:template match="action/hop | hop/@direction | collision/move | collision/move/@direction" mode="knows" />
  <xsl:template match="hop" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="ancestor::map">from cell to cell</xsl:when>
      <xsl:when test="not(ancestor::action)">unknown</xsl:when>
      <xsl:when test="*[self::seconds or self::arc or self::onto]">that takes a while</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hop/x | hop/y" mode="knows" />

  <!-- hop(hedgehog, { 0, -cell }), true when it is made -->
  <xsl:template match="hop" mode="refusable">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('hop(', $thing, ', ')" />
    <xsl:call-template name="step"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="hop" mode="statement">
    <xsl:param name="thing" />
    <xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>;</xsl:text>
  </xsl:template>

  <!-- { 0, -cell }: up, or up-left by its <x> and <y> -->
  <xsl:template name="step">
    <xsl:param name="thing" />
    <xsl:text>{ </xsl:text>
    <xsl:choose>
      <xsl:when test="contains(@direction, 'left')"><xsl:text>-</xsl:text><xsl:apply-templates select="(. | x)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="wrap" select="4" /></xsl:apply-templates></xsl:when>
      <xsl:when test="contains(@direction, 'right')"><xsl:apply-templates select="(. | x)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:choose>
      <xsl:when test="contains(@direction, 'up')"><xsl:text>-</xsl:text><xsl:apply-templates select="(. | y)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="wrap" select="4" /></xsl:apply-templates></xsl:when>
      <xsl:when test="contains(@direction, 'down')"><xsl:apply-templates select="(. | y)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
    <xsl:text> }</xsl:text>
  </xsl:template>
  <xsl:template match="*" mode="step">
    <xsl:param name="thing" />
    <xsl:param name="wrap" select="0" />
    <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /><xsl:with-param name="wrap" select="$wrap" /></xsl:apply-templates>
  </xsl:template>

  <!-- hedgehog.position.y += cell; -->
  <xsl:template match="collision/move" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat($thing, '.position.')" />
    <xsl:choose>
      <xsl:when test="@direction = 'left'">x -= </xsl:when>
      <xsl:when test="@direction = 'right'">x += </xsl:when>
      <xsl:when test="@direction = 'up'">y -= </xsl:when>
      <xsl:otherwise>y += </xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
    <xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:template match="hop" mode="verb">
// A step made at once: false, and none, where that would be out of the window.
inline bool hop(Thing&amp; thing, sf::Vector2f step)
{
	const sf::Vector2f there = thing.position + step;
	if (there.x &lt; 0 || there.y &lt; 0 || there.x + thing.size.x > windowWidth || there.y + thing.size.y > windowHeight) { return false; }
	thing.position = there;
	return true;
}
</xsl:template>
</xsl:stylesheet>
