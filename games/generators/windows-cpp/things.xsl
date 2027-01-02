<?xml version="1.0" encoding="UTF-8"?>
<!-- things.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The game's numbers and its objects: a constant for each number, a record
     for each object with variables or actions of its own, and where each starts. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="states" select="/game/states/state" />
  <!-- more than one screen, so the game is told which is on top -->
  <xsl:variable name="screens" select="$states[2]" />

  <!-- The objects and groups of the game and its states, those of its maps too, and each thing among
       them: an object, or a group's member (rows of things are an array). -->
  <xsl:variable name="kinds" select="(/game/states/objects | $states/objects | /game/states/objects/map | $states/objects/map)/*[self::object or self::group[not(group)]] | (/game/states/objects | $states/objects | /game/states/objects/map[not(cells)])/group//group[not(group)]" />
  <!-- The groups that hold groups: the rules and the record all of theirs share. -->
  <xsl:variable name="outer-groups" select="(/game/states/objects | $states/objects)//group[group]" />
  <xsl:variable name="objects" select="$kinds[self::object] | $kinds/member" />

  <xsl:template match="game/window | game/window/scale[number(.) > 0] | game/window/@name | game/window/width | game/window/height | game/window/framerate[number(.) > 0]
      | game/variables | variable/@name
      | states | states/objects | state | state/@name | state/objects
      | object/@name | object/@class | member/@name | object/position | group/position | member/position | position/x | position/y
      | object/velocity | group/velocity | member/velocity | velocity/x | velocity/y
      | object/variables | group/variables | group | group/@name | group/@class | member
      | object/hidden | group/hidden | member/hidden | position/x/left | position/x/right | position/y/top | position/y/bottom
      | position/*/*[self::left or self::right or self::top or self::bottom]/offset | group[not(group)]/@class" mode="knows" />
  <xsl:template match="game/physics | physics/@method | physics/rate | physics/nearby | physics/nearby/@method | physics/nearby/cell | physics/fraction | physics/nearby/row" mode="knows" />
  <xsl:template match="object" mode="knows">
    <xsl:choose>
      <xsl:when test="not(sprite or tie) and (not(variables/variable) and not(timers) and not(holds) or *[not(self::variables or self::timers or self::actions or self::holds)])">an object with no &lt;sprite&gt; that has more than numbers and timers</xsl:when>
      <xsl:when test="$kinds[@name = current()/@name][2]">two of one name</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="states/objects/*[self::object or self::group]" mode="knows" priority="1">
    <xsl:if test="velocity | actions[not(../entry)] | collisions | .//random">one of every state that does more than stand there</xsl:if>
  </xsl:template>
  <xsl:template match="game/variables/variable" mode="knows"><xsl:if test=".//random">a game number drawn at &lt;random&gt;</xsl:if></xsl:template>
  <!-- A variable starts as its number, or is drawn as its object starts. -->
  <xsl:template match="object/variables/variable | group/variables/variable" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::group[not(@copies or parent::map or member)] and .//random">a group's variable drawn at &lt;random&gt;</xsl:when>
      <xsl:when test="not(@update = 'live') and descendant-or-self::*[not(*)][string(number(.)) = 'NaN' and contains(., '.')]">a variable that starts as another object's</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:key name="named-variable" match="variable" use="@name" />
  <!-- whole ones that things are only counted by, or weighed against -->
  <xsl:variable name="limits" select="/game/variables/variable[not(*)][string(number(.)) != 'NaN'][not(contains(., '.'))][key('leaf', @name)][not(key('leaf', @name)[not((self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal) and (parent::condition/@variable or parent::condition/@total = 'count') or (self::inc or self::dec or self::set) and key('named-variable', concat(substring-after(@variable, '.'), substring(@variable, 1, 200 * not(contains(@variable, '.')))))[not(* or contains(., '.'))] and not(ancestor::action[count(. | $going-on) = count($going-on)]))])][not(key('lead', @name))]" />

  <!-- constexpr float margin = 30; -->
  <xsl:template match="game/variables/variable[@update = 'live']" mode="constant" priority="1" />
  <xsl:template match="game/variables/variable" mode="constant">
    <xsl:choose>
      <xsl:when test=".//sine | .//cosine | .//sign">&#9;const float </xsl:when>
      <xsl:when test="count(. | $limits) = count($limits)">&#9;constexpr int </xsl:when>
      <xsl:otherwise>&#9;constexpr float </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="number-name" />
    <xsl:text> = </xsl:text>
    <xsl:apply-templates select="." mode="value" />
    <xsl:text>;&#10;</xsl:text>
  </xsl:template>

  <xsl:key name="shared-number" match="group/variables/variable" use="concat(@name, ' ', generate-id(ancestor::group[last()]))" />
  <!-- struct Ball : Thing, its variables and the actions a key holds. -->
  <xsl:template match="group/group" mode="record" />
  <xsl:template match="object | group" mode="record">
    <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
    <xsl:variable name="base"><xsl:apply-templates select="." mode="base" /></xsl:variable>
    <xsl:if test="$type != $base">
      <xsl:text>&#10;&#9;struct </xsl:text>
      <xsl:value-of select="$type" />
      <xsl:if test="$base != ''"><xsl:value-of select="concat(' : ', $base)" /></xsl:if>
      <xsl:text>&#10;&#9;{&#10;</xsl:text>
      <xsl:apply-templates select="." mode="look-enum" />
      <xsl:if test="count(. | $by-letter) = count($by-letter)">&#9;&#9;char letter = 0; // of its tile, one for all of a group of them&#10;</xsl:if>
      <xsl:call-template name="joined-field" />
      <xsl:call-template name="held-step-fields" />
      <xsl:call-template name="hand-fields" />
      <xsl:call-template name="owner-fields" />
      <xsl:call-template name="trick-field" />
      <xsl:call-template name="selected-field" />
      <xsl:if test="count(. | $told-by-letter) = count($told-by-letter)">&#9;&#9;char letter = 0; // of the map, that it started as&#10;</xsl:if>
      <xsl:variable name="numbers" select="variables/variable | self::group//group/variables/variable" />
      <xsl:for-each select="$numbers[not(ancestor::group[group]) or generate-id() = generate-id(key('shared-number', concat(@name, ' ', generate-id(ancestor::group[last()])))[1])]">
        <xsl:variable name="count"><xsl:apply-templates select="." mode="is-count" /></xsl:variable>
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:choose>
          <xsl:when test="$count != ''">int </xsl:when>
          <xsl:otherwise>float </xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="member-name" />
        <xsl:text> = </xsl:text>
        <xsl:choose>
          <xsl:when test=".//random or .//people or descendant-or-self::*[not(*)][key('scene-number', normalize-space(.))] or $numbers[@name = current()/@name][2][* or normalize-space(.) != normalize-space($numbers[@name = current()/@name][1])] or @own or @update = 'live' and (.//self or descendant-or-self::*[not(*)][contains(., '.') and string(number(.)) = 'NaN'])">0</xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." mode="value" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:variable name="clocks" select="timers/timer | self::group//group/timers/timer" />
      <xsl:for-each select="$clocks">
        <xsl:variable name="at" select="position()" />
        <xsl:variable name="clock"><xsl:apply-templates select="." mode="clock" /></xsl:variable>
        <xsl:variable name="before"><xsl:text> </xsl:text><xsl:for-each select="$clocks[position() &lt; $at]"><xsl:apply-templates select="." mode="clock" /><xsl:text> </xsl:text></xsl:for-each></xsl:variable>
        <xsl:if test="not(contains($before, concat(' ', $clock, ' ')))">
          <xsl:text>&#9;&#9;float </xsl:text>
          <xsl:choose>
            <xsl:when test="$at = 1 and count($clocks[1]/../timer) = count($clocks)"><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="whole" select="true()" /></xsl:apply-templates></xsl:when>
            <xsl:when test="ancestor::group[2]"><xsl:value-of select="concat($clock, ' = 0;')" /></xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="whole" select="true()" /></xsl:apply-templates></xsl:otherwise>
          </xsl:choose><xsl:text>&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:call-template name="merge-field" />
      <xsl:call-template name="mind-field" />
      <xsl:apply-templates select="self::group[words][@copies]" mode="word-fields" />
      <xsl:apply-templates select="." mode="word-held" />
      <xsl:call-template name="of-scene" />
      <xsl:apply-templates select="actions/action" mode="held" />
      <xsl:call-template name="same-field"><xsl:with-param name="type" select="string($type)" /></xsl:call-template>
      <xsl:text>&#9;};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- What it looks like, and where it starts: in a function of its own when
       a rule starts it again, in newGame() when a new game does. -->
  <xsl:template match="object | member" mode="create">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:variable name="hangs"><xsl:apply-templates select="." mode="hangs-on-size" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="(. | parent::group)/sprite[2]">
        <xsl:text>&#9;&#9;become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text>
        <xsl:if test="self::member"><xsl:value-of select="concat($field, ', ')" /></xsl:if>
        <xsl:value-of select="concat($field, '.look);&#10;')" />
      </xsl:when>
      <xsl:when test="sprite/text[number or choose] or $written[count(. | current()) = 1]" />
      <!-- as it starts again -->
      <xsl:when test="$again[generate-id() = generate-id(current())] and not($bare-restarted[generate-id() = generate-id(current())]) and sprite/animation" />
      <xsl:otherwise><xsl:apply-templates select="(sprite | parent::group/sprite)[1]" mode="look"><xsl:with-param name="thing" select="$field" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="weights"><xsl:with-param name="thing" select="$field" /></xsl:apply-templates>
    <xsl:if test="$pixels-or-boxes and (. | ancestor::group)/collisions/type"><xsl:value-of select="concat('&#9;&#9;', $field, '.byPixels = true;&#10;')" /></xsl:if>
    <!-- a number no rule changes, of its own among the members of its group -->
    <xsl:for-each select="self::member/variables/variable[normalize-space(.) != normalize-space(../../../variables/variable[@name = current()/@name])]
        | self::member/../variables/variable[@name = ../../member/variables/variable/@name][not(@name = current()/variables/variable/@name)]">
      <xsl:if test="not(.//random or @update = 'live') and not(//count/@into[substring-after(., '.') = current()/@name] or //*[self::inc or self::dec or self::set][@variable = current()/@name or substring-after(@variable, '.') = current()/@name][not(substring-before(@variable, '.') = $objects[not(parent::group/@name = current()/ancestor::group[1]/@name)]/@name)])">
        <xsl:value-of select="concat('&#9;&#9;', $field, '.')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <!-- a number no rule changes, of its own among the groups its group is one of -->
    <xsl:for-each select="self::member/parent::group[parent::group]/variables/variable">
      <xsl:if test="key('shared-number', concat(@name, ' ', generate-id(ancestor::group[last()])))[2] and not(.//random)
          and not(//*[self::inc or self::dec or self::set][@variable = current()/@name or substring-after(@variable, '.') = current()/@name])">
        <xsl:value-of select="concat('&#9;&#9;', $field, '.')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:if test="hidden | parent::group/hidden"><xsl:value-of select="concat('&#9;&#9;', $field)" /><xsl:call-template name="unseen" /><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="parent::map" />
      <xsl:when test="$again[generate-id() = generate-id(current())] and ($restarted[generate-id() = generate-id(current())] or velocity or parent::group/velocity or actions or ancestor::group/actions or .//random)">
        <xsl:if test="not($new-game)"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="start-one" /><xsl:text>&#10;</xsl:text></xsl:if>
      </xsl:when>
      <!-- placed with its words -->
      <xsl:when test="$hangs != '' and sprite/text and (sprite[2] or sprite/text[number or choose] or $written[count(. | current()) = 1])" />
      <xsl:otherwise><xsl:apply-templates select="." mode="start" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- In newGame(): what play changes, back as it started. -->
  <xsl:template match="object | member" mode="new-game">
    <xsl:choose>
      <xsl:when test="$restarted[generate-id() = generate-id(current())]">
        <xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="start-one" /><xsl:text>&#10;</xsl:text>
        <!-- a bare <reset /> leaves its counts, and the way it looks -->
        <xsl:if test="$bare-restarted[generate-id() = generate-id(current())]">
          <xsl:apply-templates select="." mode="variables-again" />
          <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
          <xsl:call-template name="facing-again"><xsl:with-param name="thing" select="$field" /></xsl:call-template>
        </xsl:if>
      </xsl:when>
      <xsl:when test="parent::*[count(. | $owners) = count($owners)][turns/@sprite]"><xsl:call-template name="numbers-again" /></xsl:when> <!-- its look with the first turn -->
      <!-- where a hand is comes of what it points at -->
      <xsl:when test="count(. | $hands) = count($hands)"><xsl:apply-templates select="." mode="variables-again" /></xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="." mode="variables-again" />
        <!-- one that never moves, nor is elsewhere in each scene, is where it was -->
        <xsl:variable name="set" select="key('changed-by-name', @name)/@variable" />
        <xsl:if test="velocity | parent::group/velocity | actions | ancestor::group/actions | .//random | .//follow | .//chase | .//flock | .//hunt | .//wander | .//go | .//hop | .//knock | ancestor::group/collisions//knock | (. | parent::group)/dark[normalize-space(.) = 'unseen'] | sprite/bitmap/@scene | self::*[count(. | $held-things) = count($held-things)] | (position | parent::group/position)//*[not(*)][key('scene-number', normalize-space(.))]
            | $set[contains(., '.x') or contains(., '.y')] | tie | self::*[(. | ancestor::group)/body]/mass | ancestor::group[body]/mass"><xsl:apply-templates select="." mode="start" /></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- its first look, and paddle1.score = 0; for each number a rule changes -->
  <xsl:template match="object | member" mode="variables-again">
    <xsl:variable name="here" select="." />
    <xsl:if test="count(. | $looked) = count($looked)">
      <xsl:text>&#9;&#9;become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text>
      <xsl:if test="self::member"><xsl:apply-templates select="." mode="field" />, </xsl:if>
      <xsl:choose>
        <!-- that of the scene -->
        <xsl:when test="(. | parent::group)/@looks"><xsl:text>static_cast&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>::Look&gt;(number - 1)</xsl:text></xsl:when>
        <xsl:otherwise><xsl:call-template name="look"><xsl:with-param name="sprite" select="(. | parent::group)/sprite[1]/@name" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text>);&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $dying) = count($dying)"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.visible = </xsl:text><xsl:apply-templates select="." mode="there" /><xsl:text>;&#10;</xsl:text></xsl:if>
    <xsl:if test="count(. | $untouching) = count($untouching)"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.touchable = </xsl:text><xsl:apply-templates select="." mode="touchable" /><xsl:text>;&#10;</xsl:text></xsl:if>
    <xsl:variable name="clocks" select="(. | ancestor::group)/timers/timer[not(@sprite)]" />
    <!-- how long some wait hangs on a number of the game: those are set after it -->
    <xsl:variable name="hanging" select="$clocks[(after | every)/descendant-or-self::*[not(*)][contains(., '.') and string(number(.)) = 'NaN']]" />
    <xsl:for-each select="$clocks[count(. | $hanging) != count($hanging)]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="thing"><xsl:apply-templates select="$here" mode="field" /></xsl:with-param></xsl:apply-templates><xsl:text>&#10;</xsl:text></xsl:for-each>
    <xsl:call-template name="numbers-again" />
    <xsl:for-each select="$hanging"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="thing"><xsl:apply-templates select="$here" mode="field" /></xsl:with-param></xsl:apply-templates><xsl:text>&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="numbers-again">
    <xsl:variable name="here" select="." />
    <xsl:if test="count(. | $wordy-changing) = count($wordy-changing)"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.word = </xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space(words/word)" /></xsl:call-template><xsl:text>;&#10;</xsl:text></xsl:if>
    <xsl:variable name="names" select="@name | parent::group/@name" />
    <xsl:variable name="thing" select=". | parent::group" />
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:for-each select="$thing/variables/variable[not(.//random)][not(../parent::group and @name = $here[self::member]/variables/variable/@name)]">
      <xsl:variable name="name" select="@name" />
      <xsl:if test="//count/@into[. = concat($names[1], '.', $name) or . = concat($names[2], '.', $name)] or //*[self::inc or self::dec or self::set][(substring-after(@variable, '.') = $name and substring-before(@variable, '.') = $names)
          or @variable = concat($players[count(. | $thing) = count($thing)]/@name, '.current.', $name) or @variable = $name and count(.. | $players-picked) = count($players-picked) and $here/parent::group[count(. | $players) = count($players)]
          or (@variable = $name and ancestor::*[generate-id() = generate-id($thing[self::object or self::group])])]">
        <xsl:value-of select="concat('&#9;&#9;', $field, '.')" /><xsl:call-template name="member-name" />
        <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- something when where it is hangs on how big it is: a place centred, or by
       its own width -->
  <xsl:template match="object | member" mode="hangs-on-size">
    <xsl:variable name="place" select="position | parent::group/position" />
    <xsl:if test="$place//centered or $place/x/right or $place/y/bottom or $place//*[not(*)][normalize-space(.) = concat(current()/@name, '.width') or normalize-space(.) = concat(current()/@name, '.height')]">yes</xsl:if>
  </xsl:template>

  <xsl:template match="object | member" mode="put-in-place">
    <xsl:param name="field"><xsl:apply-templates select="." mode="field" /></xsl:param>
    <xsl:value-of select="concat('&#9;&#9;', $field, '.position = ')" />
    <xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template>
    <xsl:text>;&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="object | member" mode="start">
    <xsl:param name="whole" select="false()" />
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:variable name="moved" select="(actions | ancestor::group/actions)/action/move" />
    <xsl:variable name="again-here" select="$again[generate-id() = generate-id(current())]" />
    <xsl:variable name="bare" select="$bare-restarted[generate-id() = generate-id(current())]" />
    <xsl:if test="$restarted[generate-id() = generate-id(current())] and not($bare)"><xsl:apply-templates select="." mode="variables-again" /></xsl:if>
    <xsl:for-each select="(. | parent::group)/variables/variable[.//random]">
      <xsl:value-of select="concat('&#9;&#9;', $field, '.')" /><xsl:call-template name="member-name" />
      <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="sprite/bitmap/@scene or $again-here and not($bare) and sprite/animation and not(sprite[2])"><xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="$field" /></xsl:apply-templates></xsl:if>
    <xsl:if test="sprite | parent::group/sprite"><xsl:apply-templates select="self::*[not(pivot or parent::group/pivot)]" mode="put-in-place" /><xsl:call-template name="heading-again"><xsl:with-param name="thing" select="$field" /><xsl:with-param name="bare" select="$bare" /></xsl:call-template></xsl:if>
    <xsl:if test="(sprite | parent::group/sprite) and (velocity | parent::group/velocity or (. | ancestor::group)/body or acceleration | ancestor::group/acceleration or ($whole or $again-here) and (count(. | $held-things) = count($held-things) or (. | ancestor::group)/*[self::actions or self::timers or self::collisions]//*[self::move or self::chase or self::flock or self::hop or self::go or self::hunt or self::wander or self::bounce or self::knock or self::thrust or self::follow or self::reset[not(@*)]] or //*[starts-with(@variable, concat(current()/@name, '.velocity'))]))">
      <xsl:apply-templates select="." mode="speed-again" />
      <xsl:call-template name="let-go-again"><xsl:with-param name="thing" select="$field" /></xsl:call-template>
      <xsl:call-template name="off-feet"><xsl:with-param name="thing" select="$field" /></xsl:call-template>
      <!-- steer() finds the keys still held -->
      <xsl:if test="not($bare or rides) and $moved and ($whole or $restarted[generate-id() = generate-id(current())] or ($again-here and $holds/ancestor::state[not(preceding-sibling::state)]))">
        <xsl:for-each select="$moved/..">
          <xsl:value-of select="concat('&#9;&#9;', $field, '.')" /><xsl:call-template name="member-name" /><xsl:text> = false;&#10;</xsl:text>
        </xsl:for-each>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- ball.velocity = { speed, 0 }; -->
  <xsl:template match="object | member" mode="speed-again">
    <xsl:param name="field"><xsl:apply-templates select="." mode="field" /></xsl:param>
    <xsl:param name="bare" select="$bare-restarted[generate-id() = generate-id(current())]" />
    <xsl:variable name="moved" select="(actions | ancestor::group/actions)/action/move" />
    <xsl:text>&#9;&#9;</xsl:text>
    <xsl:if test="$bare and $moved">
      <!-- a key that moves it goes on moving it -->
      <xsl:variable name="several" select="count($moved) &gt; 1" />
      <xsl:text>if (!</xsl:text><xsl:if test="$several">(</xsl:if>
      <xsl:for-each select="$moved/..">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:value-of select="concat($field, '.')" /><xsl:call-template name="member-name" />
      </xsl:for-each>
      <xsl:if test="$several">)</xsl:if><xsl:text>) { </xsl:text>
    </xsl:if>
    <xsl:value-of select="concat($field, '.velocity = ')" />
    <xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /></xsl:call-template>
    <xsl:text>;</xsl:text>
    <xsl:if test="$bare and $moved"> }</xsl:if>
    <xsl:text>&#10;</xsl:text>
  </xsl:template>

  <!-- { x, y } of its position or velocity, a half it leaves out taken from
       its group, or 0. -->
  <xsl:template name="pair">
    <xsl:param name="part" />
    <!-- of a group of rows: the corner of them all, or where $thing of them starts -->
    <xsl:param name="corner" select="false()" />
    <xsl:param name="thing" />
    <xsl:variable name="placed" select="@placed and $part = 'position'" />
    <xsl:variable name="own" select="*[name() = $part]" />
    <xsl:variable name="group" select="parent::group/*[name() = $part]" />
    <xsl:variable name="x" select="$own/x | $group[not($own/x)]/x" />
    <xsl:variable name="y" select="$own/y | $group[not($own/y)]/y" />
    <xsl:choose>
      <xsl:when test="@each and $thing != ''"><xsl:value-of select="concat($thing, substring('.start', 1, 6 * ($part = 'position')), substring('.startVelocity', 1, 14 * ($part = 'velocity')))" /></xsl:when>
      <xsl:when test="$placed and not($corner) and not($x//random or $y//random)"><xsl:value-of select="concat($thing, '.start')" /></xsl:when>
      <xsl:when test="$part = 'position' and $own/x/centered/on-tile"><xsl:apply-templates select="$own" mode="on-tile"><xsl:with-param name="thing"><xsl:apply-templates select="." mode="field" /></xsl:with-param></xsl:apply-templates></xsl:when>
      <xsl:when test="$x | $y">
        <xsl:text>{ </xsl:text>
        <xsl:choose>
          <xsl:when test="$placed and $corner and $x//random">0</xsl:when>
          <xsl:when test="$placed and not($corner)"><xsl:apply-templates select="." mode="its-half"><xsl:with-param name="half" select="$x" /><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:when>
          <xsl:when test="$x"><xsl:apply-templates select="$x" mode="value"><xsl:with-param name="self" select="." /></xsl:apply-templates><xsl:if test="$part = 'position'"><xsl:call-template name="square-margin"><xsl:with-param name="half" select="$x" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:if></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
        <xsl:text>, </xsl:text>
        <xsl:choose>
          <xsl:when test="$placed and $corner and $y//random">0</xsl:when>
          <xsl:when test="$placed and not($corner)"><xsl:apply-templates select="." mode="its-half"><xsl:with-param name="half" select="$y" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates></xsl:when>
          <xsl:when test="$y"><xsl:apply-templates select="$y" mode="value"><xsl:with-param name="self" select="." /></xsl:apply-templates><xsl:if test="$part = 'position'"><xsl:call-template name="square-margin"><xsl:with-param name="half" select="$y" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:if></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:otherwise>{}</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- rock.start.x, or between(-600, -40) as each is drawn, further on by its row -->
  <xsl:template match="group" mode="its-half">
    <xsl:param name="half" />
    <xsl:param name="thing" />
    <xsl:param name="axis" select="'x'" />
    <xsl:if test="$half//random"><xsl:apply-templates select="$half" mode="value"><xsl:with-param name="self" select="." /></xsl:apply-templates></xsl:if>
    <xsl:variable name="on" select="(columns[$axis = 'x'] | rows[$axis = 'y']) &gt; 1" />
    <xsl:if test="$half//random and $on"> + </xsl:if>
    <xsl:if test="not($half//random) or $on"><xsl:value-of select="concat($thing, '.start.', $axis)" /></xsl:if>
  </xsl:template>

  <!-- What goes round a line said of each thing of a group: its loop. -->
  <xsl:template match="object | member" mode="loop" />
  <xsl:template match="group[count(member) = 1]" mode="loop" priority="1" />
  <xsl:template match="group" mode="loop">
    <xsl:param name="indent" />
    <xsl:param name="called"><xsl:apply-templates select="." mode="one" /></xsl:param>
    <xsl:param name="end" select="'&#10;'" />
    <xsl:value-of select="concat($indent, 'for (')" />
    <xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('* ', $called)" />
    <xsl:text> : { </xsl:text>
    <xsl:for-each select="member">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>&amp;</xsl:text><xsl:apply-templates select="." mode="field" />
    </xsl:for-each>
    <xsl:value-of select="concat(' })', $end)" />
  </xsl:template>
  <!-- $line, in braces after the loops there are -->
  <xsl:template name="in-loop">
    <xsl:param name="loops" />
    <xsl:param name="line" />
    <xsl:param name="indent" select="'&#9;&#9;&#9;'" />
    <xsl:choose>
      <xsl:when test="$loops"><xsl:value-of select="concat($indent, '{&#10;', $indent, '&#9;', $line, $indent, '}&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($indent, $line)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Things of a group started again together: startWall(). -->
  <xsl:template match="group" mode="new-game">
    <xsl:text>&#9;&#9;start</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>();&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="group" mode="start-all">
    <xsl:variable name="named" select="@name = //reset/@object" />
    <xsl:for-each select="descendant::member">
      <xsl:apply-templates select="." mode="variables-again" />
      <xsl:if test="$named and (velocity or parent::group/velocity or ancestor::group/actions or parent::group/timers or parent::group/collisions//reset[not(@*)] or parent::group/mass or .//random or key('changed-by-name', @name)[contains(@variable, '.x') or contains(@variable, '.y')])"><xsl:apply-templates select="." mode="start"><xsl:with-param name="whole" select="true()" /></xsl:apply-templates></xsl:if>
    </xsl:for-each>
    <xsl:for-each select="descendant-or-self::group[@many]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:if test="@placed and position//*[not(*)][key('scene-number', normalize-space(.))]"><xsl:apply-templates select="." mode="arrange" /></xsl:if>
      <xsl:variable name="each"><xsl:apply-templates select="." mode="start-each"><xsl:with-param name="thing" select="string($one)" /></xsl:apply-templates></xsl:variable>
      <xsl:if test="$each != ''">
        <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates>
        <xsl:value-of select="concat('&#9;&#9;{&#10;', $each, '&#9;&#9;}&#10;')" />
      </xsl:if>
      <xsl:apply-templates select="." mode="places" />
    </xsl:for-each>
    <xsl:for-each select="descendant-or-self::group[columns | rows][not(@many)][not(@most)][count(. | $dying) = count($dying) or velocity or row/velocity or timers or count(. | $holed) = count($holed)]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:if test="velocity or row/velocity"><xsl:apply-templates select="." mode="arrange" /></xsl:if>
      <xsl:variable name="there"><xsl:apply-templates select="." mode="there" /></xsl:variable>
      <xsl:variable name="body">
        <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat(' ', $one, '.visible = ', $there, ';')" /></xsl:if>
        <xsl:if test="count(. | $holed) = count($holed) or sprite/animation and not(sprite[2] or row/sprite)"><xsl:variable name="shows"><xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="$one" /><xsl:with-param name="indent" select="' '" /></xsl:apply-templates></xsl:variable><xsl:value-of select="translate($shows, '&#10;', '')" /></xsl:if>
        <xsl:for-each select="timers/timer"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="thing" select="$one" /></xsl:apply-templates></xsl:for-each>
      </xsl:variable>
      <xsl:if test="$body != ''"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="end" select="concat(' {', $body, ' }&#10;')" /></xsl:apply-templates></xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- the thing itself: ball, or *paddle in a loop -->
  <xsl:template match="object" mode="it"><xsl:apply-templates select="." mode="one" /></xsl:template>
  <xsl:template match="group[count(member) = 1]" mode="it" priority="1"><xsl:apply-templates select="member" mode="field" /></xsl:template>
  <xsl:template match="group" mode="it">*<xsl:apply-templates select="." mode="one" /></xsl:template>
  <xsl:template match="member" mode="it"><xsl:apply-templates select="." mode="field" /></xsl:template>
</xsl:stylesheet>
