<?xml version="1.0" encoding="UTF-8"?>
<!-- spawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <spawn>: one more of a map's group, in a free cell of the map. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/spawn[free] | action/spawn[free] | timer/spawn[free] | condition/spawn[free] | input/spawn[free] | spawn/free[not(*)] | otherwise/spawn[free]" mode="knows" />
  <xsl:template match="spawn/@object" mode="knows">
    <xsl:if test="$worded and $copied[@name = current()]/../@alike">of several alike, in a game of words</xsl:if>
    <xsl:if test="not(. = $maps/group/@name or . = $copied/@name)">that is not made while the game runs</xsl:if>
    <xsl:if test=". = $maps/group/@name and (//spawn/@object = $copied/@name or not(../free))">into a map, and no free cell of it</xsl:if>
  </xsl:template>

  <!-- One not of a map: at the middle of the thing that spawns it, but where and
       how the <spawn> says otherwise. -->
  <xsl:template match="spawn[not(free)] | spawn/position | spawn/velocity | spawn/position/x | spawn/position/y | spawn/velocity/x | spawn/velocity/y | spawn/count" mode="knows" />
  <xsl:template match="spawn[not(free)]" mode="asked" priority="2">
    <xsl:param name="it" />
    <xsl:variable name="group" select="$copied[@name = current()/@object]" />
    <xsl:variable name="by"><xsl:if test="ancestor::objects"><xsl:value-of select="$it" /></xsl:if></xsl:variable>
    <!-- where words are drawn, where one goes is drawn before what it is: spawn(makeStone, status, { x: 40 }) -->
    <xsl:variable name="made"><xsl:choose>
      <xsl:when test="$worded and ($by != '' or position or velocity)"><xsl:apply-templates select="$group" mode="maker-name" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$group" mode="made" /></xsl:otherwise>
    </xsl:choose></xsl:variable>
    <xsl:choose>
      <xsl:when test="$by = '' and not(position or velocity)"><xsl:value-of select="$made" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('spawn(', $made, ', ')" />
        <xsl:choose>
          <xsl:when test="$by = ''">undefined</xsl:when>
          <xsl:otherwise><xsl:value-of select="$by" /></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="position or velocity">
          <xsl:text>, { </xsl:text>
          <xsl:for-each select="position/* | velocity/*">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:choose>
              <xsl:when test="parent::position"><xsl:value-of select="name()" /></xsl:when>
              <xsl:when test="self::x">velocityX</xsl:when>
              <xsl:otherwise>velocityY</xsl:otherwise>
            </xsl:choose>
            <xsl:text>: </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$group" /></xsl:apply-templates>
          </xsl:for-each>
          <xsl:text> }</xsl:text>
        </xsl:if>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="spawn[not(free)]" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:if test="count"><xsl:text>for (let i = 0; i &lt; </xsl:text><xsl:apply-templates select="count" mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:text>; ++i) </xsl:text></xsl:if>
    <xsl:apply-templates select="." mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:template match="spawn" mode="do">
    <xsl:variable name="group" select="$maps/group[@name = current()/@object]" />
    <xsl:text>spawn(</xsl:text><xsl:apply-templates select="$group" mode="maker-name" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="$group/.." mode="called" /><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="spawn[not(//spawn/free)]" mode="function-of" priority="2">
    <xsl:variable name="says"><xsl:if test="//spawn[following-sibling::*]"> false</xsl:if></xsl:variable>
    <xsl:if test="//spawn[position or velocity or ancestor::objects]">
      <xsl:text>
// Puts what was made at the middle of the thing it comes from, but where and
// going how it is told otherwise. None may be left to make.
function spawn(</xsl:text><xsl:choose><xsl:when test="$worded">make, thing, told) {
  const made = make();
</xsl:when><xsl:otherwise>made, thing, told) {
</xsl:otherwise></xsl:choose><xsl:text>  if (!made) return</xsl:text><xsl:value-of select="$says" /><xsl:text>;
  if (thing) {
    made.x = thing.x + thing.width / 2 - made.width / 2;
    made.y = thing.y + thing.height / 2 - made.height / 2;
  }
  Object.assign(made, told);
</xsl:text>
      <xsl:if test="$says != ''"><xsl:text>  return true;&#10;</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="spawn" mode="function-of">
    <xsl:text>
// Makes one more, in a free cell of a map. A full map gets no more.
function spawn(make, map) {
  const cell = freeCell(map);
  if (cell) putInCell(make(), map, ...cell);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
