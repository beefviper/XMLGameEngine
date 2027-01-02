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

  <xsl:variable name="bare-restarted" select="$objects[(. | ancestor::group)/*[self::collisions or self::actions]/*/reset[not(@*)]][not(self::object and @name = //reset/@object)]" />
  <!-- and where another starts all of it again, in one beside that -->
  <xsl:variable name="put-back" select="$objects[self::object][@name = //reset/@object][*[self::collisions or self::actions]/*/reset[not(@*)]]" />
  <!-- the groups whose rules start one of them again, a function for any one -->
  <xsl:variable name="ones-restarted" select="($kinds | $outer-groups)[self::group][*[self::collisions or self::actions]/*/reset[not(@*)]]" />
  <!-- the objects a rule starts again, in a function each -->
  <xsl:variable name="restarted" select="$bare-restarted | $objects[@name = //reset/@object]" />
  <xsl:variable name="new-game" select="//state/inputs//reset[not(@*)] | //state/conditions//reset[not(@*)] | //state/timers//reset[not(@*)] | //entry/done//reset[not(@*)] | //talks//reset[not(@*)] | //state//demo | $scenes" />
  <!-- and those a new game does -->
  <xsl:variable name="again" select="$restarted | $objects[$new-game][count(. | $dying) = count($dying) or velocity or parent::group/velocity or sprite/bitmap/@scene or @looks or (. | parent::group)/actions/action/*[not(self::fire or self::spawn or self::play)] or light or opacity or sprite/text[page or paragraph] or parent::group/opacity or (. | parent::group)/dark[normalize-space(.) = 'unseen'] or count((. | parent::group) | $held-things) = count($held-things) + count(parent::group[count(. | $held-things) != count($held-things)]) or timers or ancestor::group/timers or (position | velocity | variables | parent::group/position | parent::group/velocity)/descendant::*[not(*)][key('scene-number', normalize-space(.))] or count(. | $untouching) = count($untouching) or tie or (. | ancestor::group)/body and (. | ancestor::group)/mass
      or count(. | $wordy-changing) = count($wordy-changing) or .//random or key('changed-by-name', @name) or key('counted-by-name', @name) or key('become-by-name', @name) or .//become
      or (. | parent::group)//*[self::inc or self::dec or self::set][not(contains(@variable, '.'))]][not(@name = /game/keeps/keep/@object)][not(parent::map)]" />
  <!-- of many that each have a place, those that nothing ever changes -->
  <xsl:variable name="standing" select="$starts-staying[count(. | $dying) != count($dying)] | $grids-staying[not(sprite[2] or sprite/bitmap/@scene or (. | ancestor::group)/*[self::timers or self::variables or self::heading or self::facing or self::altitude or self::actions]
      or key('changed-by-name', @name) or key('become-by-name', @name) or .//become or .//untouchable or collisions/off)]" />
  <!-- groups started again together, and those of rows a new game does -->
  <xsl:variable name="groups-again" select="($kinds[self::group] | $outer-groups)[count(. | $kept-rows) != count($kept-rows)][$new-game][not(parent::group)][descendant-or-self::group[columns | rows][not(block)][@many and not(count(. | $standing) = count($standing)) or count(. | $dying) = count($dying) and not(@most and count(. | $standing) = count($standing)) or velocity or row/velocity or timers and not(@many) or collisions/collision/hole]]" />
  <xsl:variable name="groups-restarted" select="($kinds[self::group][not(@copies or parent::map)] | $outer-groups)[@name = //reset/@object] | $groups-again" />
  <!-- those whose look a rule changes -->
  <xsl:key name="changed-by-name" match="inc | dec | set | dial" use="substring-before(@variable, '.')" />
  <xsl:key name="counted-by-name" match="count[@into]" use="substring-before(@into, '.')" />
  <xsl:key name="become-by-name" match="become" use="@object" />
  <xsl:variable name="looked" select="$objects[(. | parent::group)/sprite[2]][key('become-by-name', @name) or @looks or (. | parent::group)//become[not(@object)]]" />

  <xsl:template match="reset | reset/@object" mode="knows" />
  <xsl:template match="reset[@object]" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="($kinds | $outer-groups)[self::group][@name = current()/@object][not(parent::map)]" />
      <xsl:when test="@object = $map-groups/@name"><xsl:if test="not(ancestor::timer or ancestor::condition)">of a map's group, as things move</xsl:if></xsl:when>
      <xsl:when test="@object = $held-maps/@name" />
      <xsl:when test="not(@object = $objects/@name)">of what is in no screen</xsl:when>
      <xsl:when test="@object = $maps/object[not(@char) or chain or actions/action//go]/@name">of what stands in a map's cells</xsl:when>
      <xsl:when test="@object = $bare-restarted/@name">of an object that also starts again with a bare &lt;reset /&gt;</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- a scene as it started: all it is, where it is entered next, or that of a way back to itself -->
  <xsl:template match="reset/@way | reset/@scene" mode="knows">
    <xsl:variable name="entered" select="../following-sibling::enter[1]/@*[name() = name(current())] = ." />
    <xsl:if test="$scenes/@rooms or $scenes/scene[2] and not($entered) and (name() = 'scene' or $scenes/scene[not(ways/way[@name = current()]/@scene = @name)])">of one that is not entered with it</xsl:if>
  </xsl:template>
  <xsl:template match="reset[@way or @scene]" mode="statement" priority="1">
    <xsl:if test="not(following-sibling::enter[1][@way = current()/@way or @scene = current()/@scene])">
      <xsl:apply-templates select="$scenes" mode="scene-enter" /><xsl:text>(</xsl:text><xsl:if test="$scenes/scene[2]"><xsl:apply-templates select="$scenes" mode="scene-now" /></xsl:if><xsl:text>);</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="group//reset[not(@*)]" mode="knows"><xsl:if test="ancestor::map">of one of a map's group</xsl:if></xsl:template>

  <xsl:template match="reset" mode="verb">
    <xsl:if test="$ones-restarted[group[@many]] or $looked-together//group[columns or rows] or //collision/@among">
// Whether it is one of those.
template &lt;typename Things&gt;
bool among(const Thing&amp; thing, const Things&amp; things)
{
	return std::any_of(things.begin(), things.end(), [&amp;thing](const Thing&amp; its) { return &amp;its == &amp;thing; });
}
</xsl:if>
  </xsl:template>
  <xsl:template match="reset" mode="statement">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="@object">
        <xsl:apply-templates select="$objects[@name = current()/@object]" mode="start-one" />
        <xsl:for-each select="$held-maps[@name = current()/@object]"><xsl:apply-templates select="." mode="start-name" /><xsl:text>();</xsl:text></xsl:for-each>
        <xsl:for-each select="$map-groups[@name = current()/@object]"><xsl:text>start</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>(); listThings();</xsl:text></xsl:for-each>
        <!-- none of what is made while the game runs was there -->
        <xsl:for-each select="$copied[@name = current()/@object]"><xsl:text>despawn</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>();</xsl:text></xsl:for-each>
        <xsl:for-each select="$groups-restarted[@name = current()/@object]"><xsl:text>start</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>();</xsl:text></xsl:for-each>
      </xsl:when>
      <xsl:when test="ancestor::group"><xsl:apply-templates select="ancestor::group[1]" mode="start-one"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:when test="ancestor::object and not(ancestor::entry)">
        <xsl:choose><xsl:when test="$put-back[count(. | current()/ancestor::object) = 1]">putBack</xsl:when><xsl:otherwise>start</xsl:otherwise></xsl:choose><xsl:apply-templates select="ancestor::object" mode="title" /><xsl:text>();</xsl:text>
      </xsl:when>
      <xsl:otherwise>newGame();</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- startBall(); startRocket(rocket1); of a member by the group whose rule it is -->
  <xsl:template match="object" mode="start-one">start<xsl:apply-templates select="." mode="title" />();</xsl:template>
  <xsl:template match="member" mode="start-one">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <!-- startLight(); of one that a rule names -->
    <xsl:if test="not(ancestor::group[count(. | $ones-restarted) = count($ones-restarted)])"><xsl:text>start</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>();</xsl:text></xsl:if>
    <xsl:apply-templates select="ancestor::group[count(. | $ones-restarted) = count($ones-restarted)][1]" mode="start-one"><xsl:with-param name="thing" select="string($field)" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="group" mode="start-one">
    <xsl:param name="thing" />
    <xsl:text>start</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', $thing, ');')" />
  </xsl:template>

  <!-- One of many: at its place again, and at its first speed. -->
  <xsl:template match="group[@many]" mode="start-any" priority="1">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:text>&#10;&#9;void Game::start</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one, ')&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $one, '.position = ')" /><xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /><xsl:with-param name="thing" select="$one" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;', $one, '.velocity = ')" /><xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /><xsl:with-param name="thing" select="$one" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    <xsl:call-template name="off-feet"><xsl:with-param name="thing" select="$one" /></xsl:call-template>
    <xsl:call-template name="heading-again"><xsl:with-param name="bare" select="true()" /><xsl:with-param name="thing" select="$one" /></xsl:call-template><xsl:call-template name="let-go-again"><xsl:with-param name="thing" select="string($one)" /></xsl:call-template><xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- One of many in groups of a group: as those of its own do. -->
  <xsl:template match="group[group[@many]]" mode="start-any" priority="2">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:text>&#10;&#9;void Game::start</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one, ')&#10;&#9;{&#10;')" />
    <xsl:for-each select="position | velocity | group[1]/position[not(../../position)] | group[1]/velocity[not(../../velocity)]">
      <xsl:variable name="part" select="name()" />
      <xsl:for-each select="ancestor::group[last()]/group">
        <xsl:variable name="its"><xsl:call-template name="pair"><xsl:with-param name="part" select="$part" /><xsl:with-param name="thing" select="$one" /></xsl:call-template></xsl:variable>
        <xsl:variable name="before"><xsl:for-each select="preceding-sibling::group"><xsl:text>|</xsl:text><xsl:call-template name="pair"><xsl:with-param name="part" select="$part" /><xsl:with-param name="thing" select="$one" /></xsl:call-template><xsl:text>|</xsl:text></xsl:for-each></xsl:variable>
        <xsl:if test="not(contains($before, concat('|', $its, '|')))">
          <xsl:text>&#9;&#9;</xsl:text>
          <xsl:if test="preceding-sibling::group"><xsl:value-of select="concat('if (among(', $one, ', ')" /><xsl:apply-templates select="." mode="field" /><xsl:text>)) { </xsl:text></xsl:if>
          <xsl:value-of select="concat($one, '.', $part, ' = ', $its, ';')" /><xsl:if test="preceding-sibling::group"> }</xsl:if><xsl:text>&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:if test="not(velocity or group/velocity)"><xsl:value-of select="concat('&#9;&#9;', $one, '.velocity = {};&#10;')" /></xsl:if>
    <xsl:for-each select="group[1]"><xsl:call-template name="heading-again"><xsl:with-param name="bare" select="true()" /><xsl:with-param name="thing" select="$one" /></xsl:call-template></xsl:for-each>
    <xsl:call-template name="let-go-again"><xsl:with-param name="thing" select="string($one)" /></xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- its speed and its heading -->
  <xsl:template match="member" mode="going-again">
    <xsl:param name="one" />
    <xsl:param name="in" />
    <xsl:value-of select="$in" /><xsl:apply-templates select="." mode="speed-again"><xsl:with-param name="field" select="$one" /></xsl:apply-templates>
    <xsl:call-template name="heading-again"><xsl:with-param name="bare" select="true()" /><xsl:with-param name="thing" select="$one" /><xsl:with-param name="indent" select="concat($in, '&#9;&#9;')" /></xsl:call-template>
  </xsl:template>

  <!-- One of a group started again: each member's own place, and what they
       share once. -->
  <xsl:template match="group" mode="start-any">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:text>&#10;&#9;void Game::start</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one, ')&#10;&#9;{&#10;')" />
    <xsl:variable name="members" select="descendant::member" />
    <xsl:variable name="speed"><xsl:apply-templates select="$members[1]" mode="going-again"><xsl:with-param name="one" select="string($one)" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="others">
      <xsl:for-each select="$members">
        <xsl:variable name="its"><xsl:apply-templates select="." mode="going-again"><xsl:with-param name="one" select="string($one)" /></xsl:apply-templates></xsl:variable>
        <xsl:if test="string($its) != string($speed)">yes</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:for-each select="$members">
      <xsl:variable name="place"><xsl:apply-templates select="." mode="put-in-place"><xsl:with-param name="field" select="string($one)" /></xsl:apply-templates></xsl:variable>
      <xsl:if test="$members[2]"><xsl:value-of select="concat('&#9;&#9;if (&amp;', $one, ' == &amp;')" /><xsl:apply-templates select="." mode="field" /></xsl:if>
      <xsl:choose>
        <xsl:when test="not($members[2])"><xsl:value-of select="$place" /></xsl:when>
        <xsl:when test="$others = ''"><xsl:value-of select="concat(') { ', normalize-space($place), ' }&#10;')" /></xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat(')&#10;&#9;&#9;{&#10;&#9;', $place)" />
          <xsl:apply-templates select="." mode="going-again"><xsl:with-param name="one" select="string($one)" /><xsl:with-param name="in" select="'&#9;'" /></xsl:apply-templates>
          <xsl:text>&#9;&#9;}&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="$others = ''"><xsl:value-of select="$speed" /></xsl:if>
    <xsl:call-template name="let-go-again"><xsl:with-param name="thing" select="string($one)" /></xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
