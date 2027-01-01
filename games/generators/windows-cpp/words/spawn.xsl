<?xml version="1.0" encoding="UTF-8"?>
<!-- spawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <spawn object="food"><free /></spawn>: one more of a map's group, in a free
     cell of the map at random. Of a piece, <spawn object="boom" />: one more, its
     middle on that of what makes it, or where a <position> says. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/spawn[free] | action/spawn[free] | timer/spawn[free] | condition/spawn[free] | input/spawn[free] | spawn/free[not(*[not(self::below)] | @*)] | free/below | action//spawn[free] | action//spawn[column and row] | map//collision/spawn[column and row] | spawn/column | spawn/row" mode="knows" />
  <xsl:template match="spawn[column]/member" mode="knows"><xsl:if test="not($map-groups[@name = current()/../@object]/@number)">of a group of one kind</xsl:if></xsl:template>
  <xsl:template match="map/group/@number" mode="knows"><xsl:if test="//spawn[@object = current()/../@name][not(member or random)]">one of which is made of no kind</xsl:if></xsl:template>
  <xsl:template match="spawn/@object" mode="knows">
    <xsl:if test="not(. = ($map-groups | $copied)/@name)">that is no group of a map and no piece</xsl:if>
  </xsl:template>

  <xsl:template match="spawn/@into" mode="knows"><xsl:if test="not(../free or ../column and ../row) or not($map-groups[@name = current()/../@object]/../@name = .)">another map than its own</xsl:if></xsl:template>

  <xsl:key name="copied" match="group[@copies]" use="@name" />
  <xsl:template match="spawn[key('copied', @object)][not(free)]" mode="knows">
    <xsl:choose>
      <xsl:when test="@*[name() != 'object']">with more to it</xsl:when>
      <xsl:when test="position and not(ancestor::*[self::object or self::group]) and not(position/x and position/y)">by nothing, with half a place</xsl:when>
      <xsl:when test="(ancestor::action or ancestor::timer) and following-sibling::* and $copied[@name = current()/@object]/@copies != 'any' and count != 1">of several, and then more</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="spawn/position | spawn/velocity | spawn/count" mode="knows" />
  <xsl:template match="spawn//position//centered[@*]" mode="knows" priority="3">of another thing</xsl:template>

  <!-- the groups more of which come -->
  <xsl:variable name="spawned" select="$map-groups[@name = //spawn/@object]" />
  <xsl:variable name="spawned-free" select="$map-groups[@name = //spawn[free]/@object]" />
  <xsl:variable name="spawned-in" select="$map-groups[@name = //spawn[column]/@object]" />
  <!-- where a step is answered: not in the cell it goes to -->
  <xsl:variable name="spawned-in-steps" select="$spawned-free[../*[count(. | $steppers) = count($steppers)]/collisions/collision or ../*[not(shape)]/collisions/collision]" />

  <!-- spawn(makeBoom(), raider), true when there is one more -->
  <xsl:template match="spawn[key('copied', @object)]" mode="plain">
    <xsl:param name="thing" />
    <xsl:text>spawn(make</xsl:text><xsl:apply-templates select="$copied[@name = current()/@object]" mode="title" /><xsl:value-of select="concat('(), ', $thing, ')')" />
  </xsl:template>
  <xsl:template match="spawn[key('copied', @object)][not(position or velocity or count)]" mode="refusable">
    <xsl:param name="thing" />
    <xsl:if test="$copied[@name = current()/@object]/@copies != 'any' and ancestor::*[self::object or self::group]"><xsl:apply-templates select="." mode="plain"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:if>
  </xsl:template>
  <xsl:template match="spawn[key('copied', @object)]" mode="statement" priority="1">
    <xsl:param name="thing" />
    <xsl:variable name="piece" select="$copied[@name = current()/@object]" />
    <xsl:variable name="by" select="ancestor::*[self::object or self::group]" />
    <xsl:if test="count"><xsl:text>for (int i = 0; i &lt; </xsl:text><xsl:apply-templates select="count" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>; ++i) { </xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="not(position or velocity)">
        <xsl:choose>
          <xsl:when test="$by"><xsl:apply-templates select="." mode="plain"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>make</xsl:text><xsl:apply-templates select="$piece" mode="title" /><xsl:text>();</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="." mode="made-one" /><xsl:text> { </xsl:text><xsl:apply-templates select="." mode="puts"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>
        <xsl:text>}</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="count"> }</xsl:if>
  </xsl:template>

  <!-- if (Flour* flour = makeFlour()) -->
  <xsl:template match="spawn" mode="made-one">
    <xsl:variable name="piece" select="$copied[@name = current()/@object]" />
    <xsl:text>if (</xsl:text><xsl:apply-templates select="$piece" mode="type" /><xsl:text>* </xsl:text><xsl:apply-templates select="." mode="made" /><xsl:text> = make</xsl:text><xsl:apply-templates select="$piece" mode="title" /><xsl:text>())</xsl:text>
  </xsl:template>
  <!-- flour, or otherFlour when it comes with one already -->
  <xsl:template match="spawn" mode="made">
    <xsl:variable name="piece" select="$copied[@name = current()/@object]" />
    <xsl:variable name="before" select="count(preceding-sibling::spawn[@object = current()/@object][position or velocity])" />
    <xsl:choose>
      <xsl:when test="$before = 0"><xsl:apply-templates select="$piece" mode="one" /></xsl:when>
      <xsl:otherwise>
        <xsl:text>other</xsl:text><xsl:apply-templates select="$piece" mode="title" />
        <xsl:if test="$before &gt; 1"><xsl:value-of select="$before" /></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- flour->position.x = cook.position.x - 28; -->
  <xsl:template match="spawn" mode="puts">
    <xsl:param name="thing" />
    <xsl:variable name="by" select="ancestor::*[self::object or self::group]" />
    <xsl:variable name="made"><xsl:apply-templates select="." mode="made" /></xsl:variable>
    <xsl:if test="$by and not(position/x and position/y)"><xsl:value-of select="concat('spawn(', $made, ', ', $thing, '); ')" /></xsl:if>
    <xsl:for-each select="position/* | velocity/* | acceleration/*">
      <xsl:value-of select="concat($made, '->', name(..), '.', name(), ' = ')" />
      <xsl:choose>
        <xsl:when test="centered">
          <xsl:choose>
            <xsl:when test="centered[not(offset)][* or normalize-space(.) != '']"><xsl:apply-templates select="centered" mode="value"><xsl:with-param name="self" select="$thing" /><xsl:with-param name="wrap" select="1" /></xsl:apply-templates></xsl:when>
            <xsl:otherwise>
              <xsl:choose><xsl:when test="self::x">windowWidth / 2</xsl:when><xsl:otherwise>windowHeight / 2</xsl:otherwise></xsl:choose>
              <xsl:if test="centered/offset"><xsl:text> + </xsl:text><xsl:apply-templates select="centered/offset" mode="value"><xsl:with-param name="self" select="$thing" /><xsl:with-param name="wrap" select="1" /></xsl:apply-templates></xsl:if>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:value-of select="concat(' - ', $made, '->size.', name(), ' / 2')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
          <xsl:variable name="half" select="self::*[parent::position]" />
          <xsl:if test="$half"><xsl:for-each select="$copied[@name = current()/../../@object]"><xsl:call-template name="square-margin"><xsl:with-param name="half" select="$half" /><xsl:with-param name="thing" select="string($made)" /><xsl:with-param name="by" select="'->'" /></xsl:call-template></xsl:for-each></xsl:if>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>; </xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- what follows one that may not come is done only when it does -->
  <xsl:template match="spawn[position or velocity][not(count or free)][ancestor::action or ancestor::timer][following-sibling::*][key('copied', @object)[@copies != 'any']]" mode="then" priority="1">so</xsl:template>

  <xsl:template match="spawn" mode="verb">
    <xsl:if test="//spawn[@object = $copied/@name][ancestor::object or ancestor::group][not(position/x and position/y)]">
// In the middle of what made it; false when there is none to put there.
inline bool spawn(Thing* made, const Thing&amp; by)
{
	if (!made) { return false; }
	made->position = by.position + (by.size - made->size) / 2.0f;
	return true;
}
</xsl:if>
  </xsl:template>

  <!-- spawnFood(); putInCell(makeGuard(), mines, cursor.cell); -->
  <xsl:template match="spawn" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="group" select="$map-groups[@name = current()/@object]" />
    <xsl:if test="count"><xsl:text>for (int i = 0; i &lt; </xsl:text><xsl:apply-templates select="count" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>; ++i) { </xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="column"><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>;</xsl:when>
      <xsl:otherwise><xsl:text>spawn</xsl:text><xsl:apply-templates select="$group" mode="title" /><xsl:text>(</xsl:text>
        <xsl:apply-templates select="." mode="kind" /><xsl:if test="$group/@number and free/below">, </xsl:if><xsl:apply-templates select="free/below" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>);</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="count"> }</xsl:if>
  </xsl:template>
  <!-- spawnPeg({ 3, status.tries }, dials[2].hue) -->
  <xsl:template match="spawn[column][not(count)]" mode="refusable" priority="1">
    <xsl:param name="thing" />
    <xsl:variable name="group" select="$map-groups[@name = current()/@object]" />
    <xsl:text>spawn</xsl:text><xsl:apply-templates select="$group" mode="title" /><xsl:text>(</xsl:text>
        <xsl:choose>
          <xsl:when test="normalize-space(column/self) = 'column' and normalize-space(row/self) = 'row'"><xsl:value-of select="concat($thing, '.cell')" /></xsl:when>
          <xsl:otherwise>{ <xsl:apply-templates select="column" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>, <xsl:apply-templates select="row" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates> }</xsl:otherwise>
        </xsl:choose>
    <xsl:if test="$group/@number"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="kind"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <!-- the number of its kind, or any -->
  <xsl:template match="spawn" mode="kind">
    <xsl:param name="thing" />
    <xsl:variable name="group" select="$map-groups[@name = current()/@object]" />
    <xsl:variable name="kinds"><xsl:choose><xsl:when test="$group/kinds"><xsl:value-of select="count($group/kinds)" /></xsl:when><xsl:otherwise><xsl:value-of select="count($group/sprite)" /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:choose>
      <xsl:when test="member"><xsl:apply-templates select="member" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:when test="$group/@number"><xsl:value-of select="concat('std::min(1 + static_cast&lt;int&gt;(between(0, ', $kinds, ')), ', $kinds, ')')" /></xsl:when>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
