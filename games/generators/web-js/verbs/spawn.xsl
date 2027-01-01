<?xml version="1.0" encoding="UTF-8"?>
<!-- spawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <spawn>: one more of a map's group, in a free cell of the map. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/spawn[free] | action/spawn[free] | timer/spawn[free] | condition/spawn[free] | input/spawn[free] | spawn/free[not(*[not(self::below)])] | free/below | spawn[free]/random[not(*)] | otherwise/spawn[free]" mode="knows" />
  <!-- into a cell of a map, that it says or else that of what spawns it -->
  <xsl:template match="spawn/column | spawn/row | spawn[not(free)]/@into" mode="knows" />
  <xsl:template match="spawn[column or row][not(column and row)]" mode="knows" priority="3">into a cell with only its column or its row</xsl:template>
  <xsl:template match="spawn/@object" mode="knows">
    <xsl:if test="$worded and $copied[@name = current()]/../@alike">of several alike, in a game of words</xsl:if>
    <xsl:if test="not(. = $maps//group[not(group)]/@name or . = ($copied | $mixed-makers)/@name or . = $any-of/@name and ../random and ../free)">that is not made while the game runs</xsl:if>
    <xsl:if test=". = $maps//group/@name and not($any-of or $pieced) and (//spawn/@object = $copied/@name and (//spawn/free or //spawn/column) or not(../free or ../column or ancestor::map))">into a map, and no free cell of it</xsl:if>
  </xsl:template>

  <!-- One not of a map: at the middle of the thing that spawns it, but where and
       how the <spawn> says otherwise. -->
  <xsl:template match="spawn[not(free)] | spawn/position | spawn/velocity | spawn/position/x | spawn/position/y | spawn/velocity/x | spawn/velocity/y | spawn/count | spawn/acceleration" mode="knows" />
  <xsl:template match="spawn[not(free)]" mode="asked" priority="2">
    <xsl:param name="it" />
    <xsl:variable name="group" select="($copied | $mixed-makers)[@name = current()/@object]" />
    <xsl:variable name="by"><xsl:if test="ancestor::objects and not(ancestor::object[1][not(sprite or animation)])"><xsl:value-of select="$it" /></xsl:if></xsl:variable>
    <!-- where words are drawn, where one goes is drawn before what it is: spawn(makeStone, status, { x: 40 }) -->
    <xsl:variable name="made"><xsl:choose>
      <xsl:when test="$worded and ($by != '' or position or velocity)"><xsl:apply-templates select="$group" mode="maker-name" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$group" mode="made" /></xsl:otherwise>
    </xsl:choose></xsl:variable>
    <xsl:choose>
      <xsl:when test="$by = '' and not(position or velocity or acceleration)"><xsl:value-of select="$made" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('spawn(', $made, ', ')" />
        <xsl:choose>
          <xsl:when test="$by = ''">undefined</xsl:when>
          <xsl:otherwise><xsl:value-of select="$by" /></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="position or velocity or acceleration">
          <!-- many of them, each on a line -->
          <xsl:variable name="between"><xsl:choose><xsl:when test="acceleration"><xsl:text>&#10;    </xsl:text></xsl:when><xsl:otherwise><xsl:text> </xsl:text></xsl:otherwise></xsl:choose></xsl:variable>
          <xsl:value-of select="concat(', {', $between)" />
          <xsl:for-each select="position/* | velocity/* | acceleration/*">
            <xsl:if test="position() &gt; 1"><xsl:value-of select="concat(',', $between)" /></xsl:if>
            <xsl:choose>
              <xsl:when test="parent::position"><xsl:value-of select="name()" /></xsl:when>
              <xsl:when test="self::x"><xsl:value-of select="name(..)" />X</xsl:when>
              <xsl:otherwise><xsl:value-of select="name(..)" />Y</xsl:otherwise>
            </xsl:choose>
            <xsl:text>: </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$group" /></xsl:apply-templates>
            <xsl:if test="$bodies and parent::position"><xsl:variable name="half" select="." /><xsl:for-each select="$group"><xsl:call-template name="square-margin"><xsl:with-param name="axis" select="name($half)" /><xsl:with-param name="half" select="$half" /></xsl:call-template></xsl:for-each></xsl:if>
          </xsl:for-each>
          <xsl:if test="acceleration"><xsl:text>,&#10;  </xsl:text></xsl:if><xsl:if test="not(acceleration)"><xsl:text> </xsl:text></xsl:if><xsl:text>}</xsl:text>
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

  <!-- only into the map it is a piece of -->
  <xsl:template match="spawn/@into" mode="knows" priority="2"><xsl:if test="not(. = $maps[group/@name = current()/../@object]/@name)">into another map than its own</xsl:if></xsl:template>
  <!-- spawnAt(makeGuard, mines, cursor.column, cursor.row) -->
  <xsl:template match="spawn[column]" mode="asked" priority="3">
    <xsl:variable name="group" select="$maps/group[@name = current()/@object]" />
    <xsl:text>spawnAt(</xsl:text><xsl:apply-templates select="$group" mode="maker-name" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="$group/.." mode="called" />
    <xsl:apply-templates select="column" mode="told" /><xsl:apply-templates select="row" mode="told" /><xsl:apply-templates select="member" mode="told" /><xsl:text>)</xsl:text>
  </xsl:template>
  <!-- in the cell of what spawns it: spawnAt(makeStone, worm.map, worm.column, worm.row) -->
  <xsl:template match="map//spawn[not(free or column)]" mode="asked" priority="3">
    <xsl:param name="it" />
    <xsl:text>spawnAt(</xsl:text><xsl:apply-templates select="$maps//group[@name = current()/@object]" mode="maker-name" />
    <xsl:value-of select="concat(', ', $it, '.map, ', $it, '.column, ', $it, '.row)')" />
  </xsl:template>
  <xsl:template match="map//spawn[not(free or column)]/@object" mode="knows" priority="2"><xsl:if test="not(. = ancestor::map//group[not(group)]/@name)">that is not of its map</xsl:if></xsl:template>
  <xsl:template match="spawn/*" mode="told"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:template>
  <!-- which of its looks one has, by its number -->
  <xsl:template match="spawn[column]/member" mode="knows"><xsl:if test="not($maps/group[@name = current()/../@object]/@number)">of a group of one kind</xsl:if></xsl:template>
  <xsl:template match="spawn[column]" mode="do" priority="3"><xsl:param name="it" /><xsl:apply-templates select="." mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>;</xsl:text></xsl:template>

  <xsl:template match="spawn" mode="do">
    <xsl:if test="count"><xsl:text>for (let i = 0; i &lt; </xsl:text><xsl:apply-templates select="count" mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:text>; ++i) </xsl:text></xsl:if>
    <xsl:apply-templates select="." mode="asked" /><xsl:text>;</xsl:text></xsl:template>
  <xsl:template match="spawn" mode="asked">
    <xsl:variable name="group" select="$maps/group[@name = current()/@object]" />
    <xsl:text>spawn(</xsl:text><xsl:apply-templates select="$group" mode="maker-name" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="$group/.." mode="called" /><xsl:for-each select="free/below"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each><xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template match="spawn[not(//spawn/free or //spawn/column)]" mode="function-of" priority="2">
    <xsl:variable name="says"><xsl:if test="//spawn[following-sibling::*]"> false</xsl:if></xsl:variable>
    <xsl:call-template name="spawn-at" />
    <xsl:if test="//spawn[position or velocity or acceleration or ancestor::objects and not(ancestor::map)]">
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

  <xsl:template name="spawn-at">
    <xsl:if test="//spawn[not(@object = $pieced/@name)][column or ancestor::map and not(free)]"><xsl:text>
// Makes one more, in a cell of a map if there is nothing in it</xsl:text><xsl:if test="//spawn[column]/member">, with the look of
// that number</xsl:if><xsl:text>.
function spawnAt(make, map, column, row</xsl:text><xsl:if test="//spawn[column]/member">, number</xsl:if><xsl:text>) {
  if (!map.rows[row - 1]?.[column - 1] || inCell(map, column, row)) return false;
  putInCell(make(</xsl:text><xsl:if test="//spawn[column]/member">number</xsl:if><xsl:text>), map, column, row);
  return true;
}
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template match="spawn" mode="function-of">
    <xsl:call-template name="spawn-at" />
    <xsl:if test="//spawn/free"><xsl:text>
// Makes one more, in a free cell of a map</xsl:text><xsl:if test="//free/below">, under a row if one is told</xsl:if><xsl:text>. A full map gets no more.
function spawn(make, map</xsl:text><xsl:if test="//free/below">, below</xsl:if><xsl:text>) {
  const free = freeCells(map</xsl:text><xsl:if test="//free/below">, below</xsl:if><xsl:text>);
  if (!free.length) return</xsl:text><xsl:if test="//spawn[free][following-sibling::*]"> false</xsl:if><xsl:text>;
  putInCell(make(), map, ...free[Math.floor(between(0, free.length))]);
</xsl:text><xsl:if test="//spawn[free][following-sibling::*]"><xsl:text>  return true;
</xsl:text></xsl:if><xsl:text>}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
