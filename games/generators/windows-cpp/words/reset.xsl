<?xml version="1.0" encoding="UTF-8"?>
<!-- reset.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <reset />: an object starts again (things.xsl writes how), or, said by a
     state, the whole game: newGame(). <reset object="..."> starts its numbers
     again too. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="bare-restarted" select="$objects[collisions/collision/reset[not(@*)]]" />
  <!-- the objects a rule starts again, in a function each -->
  <xsl:variable name="restarted" select="$bare-restarted | $objects[@name = //reset/@object]" />
  <xsl:variable name="new-game" select="//state/inputs//reset[not(@*)] | //state/conditions//reset[not(@*)] | //state/timers//reset[not(@*)] | //state//demo" />
  <!-- and those a new game does -->
  <xsl:variable name="again" select="$restarted | $objects[$new-game][count(. | $dying) = count($dying) or velocity or parent::group/velocity or actions or parent::group/actions
      or .//random or key('changed-by-name', @name) or key('become-by-name', @name) or .//become
      or (. | parent::group)//*[self::inc or self::dec or self::set][not(contains(@variable, '.'))]][not(@name = /game/keeps/keep/@object)][not(parent::map)]" />
  <!-- groups started again together, and those of rows a new game does -->
  <xsl:variable name="groups-again" select="($kinds[self::group] | $outer-groups)[$new-game][not(parent::group)][descendant-or-self::group[columns | rows][count(. | $dying) = count($dying)]]" />
  <xsl:variable name="groups-restarted" select="($kinds[self::group] | $outer-groups)[@name = //reset/@object] | $groups-again" />
  <!-- those whose look a rule changes -->
  <xsl:key name="changed-by-name" match="inc | dec | set" use="substring-before(@variable, '.')" />
  <xsl:key name="become-by-name" match="become" use="@object" />
  <xsl:variable name="looked" select="$objects[(. | parent::group)/sprite[2]][key('become-by-name', @name) or (. | parent::group)//become[not(@object)]]" />

  <xsl:template match="reset | reset/@object" mode="knows" />
  <xsl:template match="reset[@object]" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="($kinds | $outer-groups)[self::group][@name = current()/@object][not(parent::map)][not(descendant-or-self::group[velocity or actions or .//random or key('changed-by-name', @name)[contains(@variable, '.x') or contains(@variable, '.y')]])]" />
      <xsl:when test="not(@object = $objects[self::object]/@name)">of a group that moves, or a member of one</xsl:when>
      <xsl:when test="@object = $maps/object/@name">of what stands in a map's cells</xsl:when>
      <xsl:when test="@object = $bare-restarted/@name">of an object that also starts again with a bare &lt;reset /&gt;</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="group//reset[not(@*)]" mode="knows">of one of a group</xsl:template>
  <xsl:template match="action/reset[not(@*)]" mode="knows">by an action</xsl:template>

  <xsl:template match="reset" mode="statement">
    <xsl:choose>
      <xsl:when test="@object">
        <xsl:text>start</xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="title" />
        <xsl:for-each select="$groups-restarted[@name = current()/@object]"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:for-each>
        <xsl:text>();</xsl:text>
      </xsl:when>
      <xsl:when test="ancestor::object">
        <xsl:text>start</xsl:text><xsl:apply-templates select="ancestor::object" mode="title" /><xsl:text>();</xsl:text>
      </xsl:when>
      <xsl:otherwise>newGame();</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
