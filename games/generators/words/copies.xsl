<?xml version="1.0" encoding="UTF-8"?>
<!-- copies.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A piece that is only ever made while the game runs, by a <spawn> or a <fire>:
     a group of its copies, as many as there may be (copies="10", its <most>, or
     copies="any"). It goes last among the things of the state it is made in, for a
     copy is drawn over what was there before it, and is a scene's (in="scenes")
     when what makes it is. One made only by another such piece goes where that
     one goes. A group piece whose members are made by their names is a group of
     such groups (alike="yes" when the members have nothing of their own). One whose
     members have no names, and only a place or a speed of their own, is made by its
     own name, each in turn: <x><each><value>-96</value><value>84</value></each></x>,
     or for a target that writes it so ($made-by-turns) has a <turn> for each member,
     what is that member's own.
     What cannot be said so is left, for the list of gaps.

     A thing of a map that no letter stands for, and that something there leaves or
     puts into cells, is a group of as many as there come to be.

     Mode "copied" is done after the scenes are laid together (prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- whether the target writes the members made in turn as a <turn> each: its own
       stylesheet says true() -->
  <xsl:variable name="made-by-turns" select="false()" />

  <xsl:template match="@* | node()" mode="copied">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="copied" /></xsl:copy>
  </xsl:template>

  <xsl:template match="/game/objects" mode="copied">
    <xsl:variable name="left">
      <xsl:for-each select="*">
        <xsl:variable name="home"><xsl:apply-templates select="." mode="home" /></xsl:variable>
        <xsl:if test="$home = ''"><xsl:value-of select="concat(' ', @name, ' ')" /></xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="$left != ''"><objects><xsl:copy-of select="*[contains($left, concat(' ', @name, ' '))]" /></objects></xsl:if>
  </xsl:template>

  <xsl:template match="state[objects]/objects | state[not(objects)]" mode="copied">
    <xsl:variable name="state" select="ancestor-or-self::state" />
    <xsl:variable name="copies">
      <xsl:for-each select="/game/objects/*">
        <xsl:variable name="home"><xsl:apply-templates select="." mode="home" /></xsl:variable>
        <xsl:if test="starts-with($home, concat(generate-id($state), ' '))">
          <xsl:apply-templates select="." mode="copies"><xsl:with-param name="in" select="substring-after($home, ' ')" /></xsl:apply-templates>
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:copy>
      <xsl:apply-templates select="@*" mode="copied" />
      <xsl:if test="self::objects"><xsl:apply-templates select="*" mode="copied" /></xsl:if>
      <xsl:choose>
        <xsl:when test="self::objects"><xsl:copy-of select="$copies" /></xsl:when>
        <xsl:when test="string($copies) != ''"><objects><xsl:copy-of select="$copies" /></objects></xsl:when>
      </xsl:choose>
      <xsl:if test="self::state"><xsl:apply-templates select="*" mode="copied" /></xsl:if>
    </xsl:copy>
  </xsl:template>

  <!-- What is among the state's own is not shown there besides. -->
  <xsl:template match="state/shows/show[@object = /game/objects/*/@name]" mode="copied">
    <xsl:variable name="home"><xsl:apply-templates select="/game/objects/*[@name = current()/@object]" mode="home" /></xsl:variable>
    <xsl:if test="not(starts-with($home, concat(generate-id(ancestor::state), ' ')))"><xsl:copy-of select="." /></xsl:if>
  </xsl:template>

  <xsl:template match="map/object[not(@char) and (@name = //trail/@object or @name = //fill/@object)]" mode="copied">
    <group><xsl:apply-templates select="@* | node()" mode="copied" /></group>
  </xsl:template>

  <xsl:template match="object" mode="copies">
    <xsl:param name="in" />
    <group>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="copies">
        <xsl:choose>
          <xsl:when test="most"><xsl:value-of select="normalize-space(most)" /></xsl:when>
          <xsl:otherwise>any</xsl:otherwise>
        </xsl:choose>
      </xsl:attribute>
      <xsl:if test="$in != ''"><xsl:attribute name="in"><xsl:value-of select="$in" /></xsl:attribute></xsl:if>
      <xsl:copy-of select="*[not(self::most)]" />
    </group>
  </xsl:template>

  <xsl:template match="group" mode="copies"><xsl:param name="in" /><xsl:apply-templates select="." mode="named-members"><xsl:with-param name="in" select="$in" /></xsl:apply-templates></xsl:template>
  <xsl:template match="group" mode="named-members">
    <xsl:param name="in" />
    <xsl:variable name="most"><xsl:choose><xsl:when test="most"><xsl:value-of select="normalize-space(most)" /></xsl:when><xsl:otherwise>any</xsl:otherwise></xsl:choose></xsl:variable>
    <group>
      <xsl:copy-of select="@*" />
      <xsl:if test="not(member/*)"><xsl:attribute name="alike">yes</xsl:attribute></xsl:if>
      <xsl:if test="$in != ''"><xsl:attribute name="in"><xsl:value-of select="$in" /></xsl:attribute></xsl:if>
      <xsl:copy-of select="*[not(self::most or self::member)]" />
      <xsl:for-each select="member"><group copies="{$most}"><xsl:copy-of select="@* | *" /></group></xsl:for-each>
    </group>
  </xsl:template>

  <!-- One made by its own name, a member each time: as the target writes it. -->
  <xsl:key name="made" match="spawn | fire" use="@object" />
  <xsl:template match="group[key('made', @name)] | group[member[not(@name)]]" mode="copies" priority="1">
    <xsl:param name="in" />
    <xsl:choose>
      <xsl:when test="$made-by-turns"><xsl:apply-templates select="." mode="by-turns"><xsl:with-param name="in" select="$in" /></xsl:apply-templates></xsl:when>
      <xsl:when test="member[not(@name)]"><xsl:apply-templates select="." mode="with-each"><xsl:with-param name="in" select="$in" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="named-members"><xsl:with-param name="in" select="$in" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="group" mode="by-turns">
    <xsl:param name="in" />
    <group>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="copies">any</xsl:attribute>
      <xsl:if test="$in != ''"><xsl:attribute name="in"><xsl:value-of select="$in" /></xsl:attribute></xsl:if>
      <xsl:if test="not(sprite)"><xsl:copy-of select="member[1]/sprite" /></xsl:if>
      <xsl:copy-of select="*[not(self::member)][not((self::position or self::velocity) and ../member/*[name() = name(current())])]" />
      <xsl:for-each select="member">
        <xsl:variable name="all" select=".." />
        <turn>
          <xsl:copy-of select="@*" />
          <xsl:if test="../member/sprite"><xsl:copy-of select="sprite | ../sprite[not(current()/sprite)]" /></xsl:if>
          <xsl:if test="../member/position"><position><xsl:copy-of select="position/x | ../position/x[not(current()/position/x)] | position/y | ../position/y[not(current()/position/y)]" /></position></xsl:if>
          <xsl:if test="../member/velocity"><velocity><xsl:copy-of select="velocity/x | ../velocity/x[not(current()/velocity/x)] | velocity/y | ../velocity/y[not(current()/velocity/y)]" /></velocity></xsl:if>
        </turn>
      </xsl:for-each>
    </group>
  </xsl:template>
  <xsl:template match="group" mode="with-each">
    <xsl:param name="in" />
    <xsl:variable name="group" select="." />
    <group>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="copies">any</xsl:attribute>
      <xsl:attribute name="turns"><xsl:value-of select="count(member)" /></xsl:attribute>
      <xsl:if test="$in != ''"><xsl:attribute name="in"><xsl:value-of select="$in" /></xsl:attribute></xsl:if>
      <xsl:copy-of select="*[not(self::member or self::position[../member/position] or self::velocity[../member/velocity])]" />
      <xsl:for-each select="member/position | member/velocity">
        <xsl:variable name="what" select="name()" />
        <xsl:if test="not(../preceding-sibling::member/*[name() = $what])">
          <xsl:copy>
            <xsl:for-each select="$group/member/*[name() = $what]/*[name() = 'x'][1] | $group/member/*[name() = $what]/*[name() = 'y'][1]">
              <xsl:variable name="axis" select="name()" />
              <xsl:if test="not(../../preceding-sibling::member/*[name() = $what]/*[name() = $axis])">
                <xsl:copy><each>
                  <xsl:for-each select="$group/member">
                    <xsl:variable name="own" select="*[name() = $what]/*[name() = $axis]" />
                    <value><xsl:copy-of select="($own | $group/*[name() = $what]/*[name() = $axis][not($own)])/node()" /><xsl:if test="not($own | $group/*[name() = $what]/*[name() = $axis])">0</xsl:if></value>
                  </xsl:for-each>
                </each></xsl:copy>
              </xsl:if>
            </xsl:for-each>
          </xsl:copy>
        </xsl:if>
      </xsl:for-each>
    </group>
  </xsl:template>

  <!-- The state a piece's copies are in, and "scenes" when they are a scene's;
       nothing for a group with more to it than named members, or one made in more states than one. -->
  <xsl:template match="*" mode="home" />
  <xsl:template match="object[not(most/*)] | group[member and not(most/* | member/most | columns | rows | group)]" mode="home">
    <xsl:param name="asked" select="' '" />
    <xsl:variable name="by-turns" select="self::group and (not(member[not(@name)]) or key('made', @name))
        and (not(key('made', @name)) or not(most or key('made', member/@name) or member/*[not(self::sprite or self::position or self::velocity)] or member[count(sprite) &gt; 1]))" />
    <xsl:variable name="with-each" select="self::group and not(member[not(@name)][../member[@name] or *[not(self::position or self::velocity)]] | self::group[most][member[not(@name)]])" />
    <xsl:if test="self::object or $made-by-turns and $by-turns or not($made-by-turns) and $with-each">
    <xsl:variable name="makers" select="(//spawn | //fire)[@object = current()/descendant-or-self::*[self::object or self::group or self::member]/@name]" />
    <!-- made on a path: where it is flown -->
    <xsl:variable name="flying" select="//follow[@path = $makers/ancestor::path/@name]" />
    <xsl:variable name="states" select="($makers | $flying)/ancestor::state" />
    <xsl:choose>
      <xsl:when test="count($states) = 1">
        <xsl:value-of select="concat(generate-id($states), ' ')" />
        <xsl:if test="($makers | $flying)/ancestor::scene or $makers/ancestor::objects/*[@in]/descendant-or-self::*[count(. | $makers) = count($makers)]">scenes</xsl:if>
      </xsl:when>
      <!-- made by what several states share, but shown in one -->
      <xsl:when test="not($states) and count(/game/states/state[shows/show/@object = current()/@name]) = 1"><xsl:value-of select="concat(generate-id(/game/states/state[shows/show/@object = current()/@name]), ' ')" /></xsl:when>
      <xsl:when test="not($states) and not(contains($asked, concat(' ', @name, ' ')))">
        <xsl:apply-templates select="($makers/ancestor::*[self::object or self::group][parent::objects/parent::game][@name != current()/@name])[1]" mode="home"><xsl:with-param name="asked" select="concat($asked, @name, ' ')" /></xsl:apply-templates>
      </xsl:when>
    </xsl:choose>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
