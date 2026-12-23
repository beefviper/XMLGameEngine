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
  <xsl:variable name="new-game" select="//state/inputs//reset[not(@*)] | //state/conditions//reset[not(@*)] | //state//demo" />
  <!-- and those a new game does -->
  <xsl:variable name="again" select="$restarted | $objects[$new-game][velocity or parent::group/velocity or actions or parent::group/actions
      or .//random or @name = $changed-owners
      or (. | parent::group)//*[self::inc or self::dec or self::set][not(contains(@variable, '.'))]][not(@name = /game/keeps/keep/@object)]" />
  <xsl:variable name="changed-owners" select="$objects[//*[self::inc or self::dec or self::set][starts-with(@variable, concat(current()/@name, '.'))]]/@name" />

  <xsl:template match="object/collisions/collision/reset[not(@*)] | collision/reset[@object] | reset/@object
      | state/inputs//reset[not(@*)] | state/conditions/condition/reset[not(@*)]" mode="knows" />
  <xsl:template match="reset[@object]" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not(parent::collision or parent::condition)">unknown</xsl:when>
      <xsl:when test="not(@object = $objects[self::object]/@name)">of a group or a member of one</xsl:when>
      <xsl:when test="@object = $bare-restarted/@name">of an object that also starts again with a bare &lt;reset /&gt;</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="reset" mode="statement">
    <xsl:choose>
      <xsl:when test="@object">
        <xsl:text>start</xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="title" /><xsl:text>();</xsl:text>
      </xsl:when>
      <xsl:when test="ancestor::object">
        <xsl:text>start</xsl:text><xsl:apply-templates select="ancestor::object" mode="title" /><xsl:text>();</xsl:text>
      </xsl:when>
      <xsl:otherwise>newGame();</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
