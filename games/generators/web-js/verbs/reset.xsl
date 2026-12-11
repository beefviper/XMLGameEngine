<?xml version="1.0" encoding="UTF-8"?>
<!-- reset.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 13, 2026 -->

<!-- <reset /> at an edge: the object starts again (its start function,
     game.xsl), its <random>s drawn anew; on a touch, a thing with numbers
     of its own only goes back where it started; <reset object /> that
     object; and on a key, a new game, what is kept written first. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, in an object's rule at an edge or on a key; naming an
       object that starts again, anywhere -->
  <xsl:template match="object/collisions/collision[@edge]/reset[not(@* or node())] | input/reset[not(@* or node())]" mode="covers" />
  <!-- and bare in an object's rule on a touch: it starts again, cueball = startCueball(); -->
  <xsl:template match="object/collisions/collision[not(@edge)]/reset[not(@* or node())]" mode="covers" />
  <!-- and bare in a rule of a group of members that start still: each back
       where it started (its start, kept in its record) -->
  <xsl:template match="group[member][not(velocity or member/velocity)]/collisions/collision/reset[not(@* or node())]" mode="covers" />
  <!-- and bare in a grid's rule on a touch: that cell started again, startRock(rock) -->
  <xsl:template match="objects/group[not(member)]/collisions/collision[not(@edge)]/reset[not(@* or node())]" mode="covers" />
  <!-- and bare in a thing's action: back where it started (its start) -->
  <xsl:template match="object/actions/action/reset[not(@* or node())]" mode="covers" />
  <xsl:template match="reset[@object and not(node())]" mode="covers">
    <xsl:if test="not($everything[@name = current()/@object] | $grids[@name = current()/@object] | $chain-lists[@name = current()/@object] | $fired[@name = current()/@object] | $ground-maps[@name = current()/@object])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;reset&gt; of ', $quote, @object, $quote, ', not an object')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="reset/@object" mode="covers" />
  <!-- covered: by a way on a key of the played screen, every scene's way
       of that name leading back to itself: the scene again, startRoom(roomAt) -->
  <xsl:template match="input/reset[@way and not(@object or @scene or node())]" mode="covers">
    <xsl:if test="count(ancestor::state[1] | $played) != 1 or $scenes[not(ways/way[@name = current()/@way][@scene = ../../@name])]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;reset way&gt; other than of every scene back to itself, on a key of the played screen'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="reset/@way" mode="covers" />
  <!-- covered: by a way in an action, just before it is entered, which
       starts it anew anyway: nothing to write -->
  <xsl:template match="object/actions/action/reset[@way and not(@object or @scene or node())] | object/collisions/collision[not(@edge)]/reset[@way and not(@object or @scene or node())] | state/conditions//condition/reset[@way and not(@object or @scene or node())]" mode="covers">
    <xsl:if test="not(following-sibling::*[1][self::enter[@way = current()/@way]])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;reset way&gt; in an action or a rule other than just before entering it'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="reset[not(@object)][ancestor::group[member]]" mode="edge">
    <xsl:param name="of" />
    <xsl:value-of select="concat($of, 'position = { ...', $of, 'start };&#10;', $of, 'velocity = { x: 0, y: 0 };')" />
  </xsl:template>
  <xsl:template match="reset[not(@object)][ancestor::group[member]]" mode="touch">
    <xsl:param name="who" />
    <xsl:value-of select="concat($who, '.position = { ...', $who, '.start };&#10;', $who, '.velocity = { x: 0, y: 0 };')" />
  </xsl:template>

  <!-- a thing with numbers of its own that it keeps: only back where it
       started, still (the builder at the kitten) -->
  <xsl:template match="reset[not(@object)][parent::collision[not(@edge)]][not(ancestor::group)]" mode="touch">
    <xsl:variable name="object" select="ancestor::object[1]" />
    <xsl:choose>
      <xsl:when test="$object/variables/variable and count($object | $returners) = count($returners)">
        <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat($thing, '.position = { ...', $thing, '.start };&#10;', $thing, '.velocity = { x: 0, y: 0 };')" />
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="restart"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="reset[not(@object)][ancestor::group[not(member)]]" mode="touch">
    <xsl:param name="who" />
    <xsl:call-template name="cell-start-name"><xsl:with-param name="grid" select="ancestor::group[parent::objects]" /></xsl:call-template>
    <xsl:value-of select="concat('(', $who, ');')" />
  </xsl:template>
  <!-- one of a squad in parts at an edge: started again, startMeteor(meteor) -->
  <xsl:template match="reset[not(@object)][ancestor::group[group/member][parent::objects]]" mode="edge">
    <xsl:param name="of" />
    <xsl:call-template name="cell-start-name"><xsl:with-param name="grid" select="ancestor::group[parent::objects]" /></xsl:call-template>
    <xsl:value-of select="concat('(', substring($of, 1, string-length($of) - 1), ');')" />
  </xsl:template>
  <!-- by a way, in a rule just before entering it: nothing to write -->
  <xsl:template match="reset[@way]" mode="touch" priority="3" />
  <xsl:template match="reset" mode="edge">
    <xsl:call-template name="restart"><xsl:with-param name="object" select="($everything[@name = current()/@object] | ../../parent::*[not(current()/@object)])[1]" /></xsl:call-template>
  </xsl:template>

  <!-- ball = startBall(); or clock = { time: time }; -->
  <xsl:template name="restart">
    <xsl:param name="object" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template>
    <xsl:text> = </xsl:text>
    <xsl:for-each select="$object"><xsl:call-template name="start-value" /></xsl:for-each>
    <xsl:text>;</xsl:text>
  </xsl:template>

  <xsl:template match="reset" mode="do">
    <xsl:param name="self" />
    <xsl:choose>
      <xsl:when test="@way and (parent::action or parent::collision or (parent::condition and following-sibling::*[1][self::enter]))" />
      <xsl:when test="not(@object) and parent::action">
        <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat($thing, '.position = { ...', $thing, '.start };&#10;', $thing, '.velocity = { x: 0, y: 0 };')" />
      </xsl:when>
      <xsl:when test="@way"><xsl:value-of select="concat($scene-start, '(', $scene-at, ');')" /></xsl:when>
      <!-- a list of chains: as the map draws them -->
      <xsl:when test="$chain-lists[@name = current()/@object]">
        <xsl:text>start</xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chain-lists[@name = current()/@object]" /></xsl:call-template></xsl:with-param></xsl:call-template>
        <xsl:text>();</xsl:text>
      </xsl:when>
      <!-- what is fired: none of it left -->
      <xsl:when test="$fired[@name = current()/@object]">
        <xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$fired[@name = current()/@object]" /></xsl:call-template>
        <xsl:text> = [];</xsl:text>
      </xsl:when>
      <!-- a map of ground: its lists as its rows draw them -->
      <xsl:when test="$ground-maps[@name = current()/@object]">
        <xsl:for-each select="$ground-maps[@name = current()/@object]/group[count(. | $member-lists) = count($member-lists)]">
          <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
          <xsl:call-template name="object-name" />
          <xsl:text> = </xsl:text>
          <xsl:call-template name="start-name" />
          <xsl:text>();</xsl:text>
        </xsl:for-each>
      </xsl:when>
      <!-- pictures a screen shows by how long it has been on top start again as it comes back: nothing to do -->
      <xsl:when test="$screen-animated[@name = current()/@object]" />
      <xsl:when test="@object">
        <xsl:call-template name="restart"><xsl:with-param name="object" select="$everything[@name = current()/@object] | $grids[@name = current()/@object]" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$kept">keep(); newGame();</xsl:when>
      <xsl:otherwise>newGame();</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
