<?xml version="1.0" encoding="UTF-8"?>
<!-- arcade.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- What the arcade games brought (Swarm Dive's swarm, sky, table of the
     best and players taking turns), covered and named the same for both
     targets; each target's swarms.xsl, skies.xsl, ranks.xsl and turns.xsl
     write them. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- the paths a swarm flies, and those of them whose legs work something out or do something -->
  <xsl:variable name="swarm-paths" select="/game/paths/path[@name = ($swarms | $swarms/ancestor::scene)//follow/@path]" />
  <xsl:variable name="leg-paths" select="$swarm-paths[step[* [not(self::x or self::y)]] or step/*[self::x or self::y][.//self or .//value[contains(., '.') and string(number(.)) = 'NaN']]]" />

  <!-- Covered: a swarm of rows in columns, each its picture, place and
       numbers, the swarm's rules at the bottom (wrapping) and on meeting
       a thing or what is fired, its actions sending it along a path (a
       row's own in its place), and a timer every so often; a <follow>
       of a row or a holder of rows; a <shift> of the swarm; a path out
       and home. -->
  <xsl:template match="scenes/scene/objects/group[group[columns]][not(member)]" mode="covers" priority="5">
    <xsl:choose>
      <xsl:when test="count(. | $swarms) != count($swarms) or @*[not(local-name() = 'name' or local-name() = 'class')] or not(@class)
          or *[not(self::collisions or self::actions or self::timers or self::group)]
          or group[@*[local-name() != 'name'] or *[not(self::columns or self::rows or self::padding or self::sprite or self::position or self::variables or self::actions or self::within)]
            or not(columns and sprite and position) or sprite[@* or count(*) != 1 or not(bitmap[@from][not(node())])] or count(sprite) != 1
            or (columns | rows)[@* or * or string(number(.)) = 'NaN'] or padding/*[not(self::x or self::y)] or position/*[not(self::x or self::y)]
            or variables/variable[not(@name = ../../../group[1]/variables/variable/@name)] or ../group[1]/variables/variable[not(@name = current()/group/variables/variable/@name)]]">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a swarm other than rows in columns, each a picture, a place and numbers, with rules, actions and timers'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="collisions/collision | actions/action | timers/timer | group/actions/action | group/position/*/node() | group/padding/*/node() | group/variables/variable/node()" mode="swarm-covers" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="*" mode="swarm-covers">
    <xsl:apply-templates select="." mode="covers" />
  </xsl:template>
  <xsl:template match="text()" mode="swarm-covers" />
  <!-- at the bottom: back in at the top, and its own numbers set -->
  <xsl:template match="collision[@edge]" mode="swarm-covers">
    <xsl:if test="@edge != 'bottom' or @*[local-name() != 'edge'] or not(*[1][self::wrap[not(@* or node())]]) or *[position() &gt; 1][not(self::set[@who = 'self'][not(contains(@variable, '.'))])]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a swarm at an edge other than wrapping at the bottom'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="set/node()" mode="covers" />
  </xsl:template>
  <!-- on meeting a thing or what is fired: dying, scoring, sounding, spawning -->
  <xsl:template match="collision[not(@edge)]" mode="swarm-covers">
    <xsl:if test="@*[local-name() != 'object'] or not(($things | $fired)[@name = current()/@object]) or *[not(self::die or self::inc or self::play or self::spawn)] or count(die) != 1 or spawn[@*[local-name() != 'object'] or node() or not(@object = $fired/@name)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a swarm other than with a thing or what is fired, dying, scoring, sounding and spawning'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*[not(self::die or self::spawn)]" mode="covers" />
  </xsl:template>
  <xsl:template match="action" mode="swarm-covers">
    <xsl:if test="*[not(self::follow)] or follow[@object][not(nearest) or stagger or @object = current()/../../@name]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an action of a swarm other than following paths, itself or the nearest of a row'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="follow/nearest/node()" mode="covers" />
  </xsl:template>
  <xsl:template match="timer" mode="swarm-covers">
    <xsl:if test="@* or not(every) or *[not(self::every or self::trigger)] or count(trigger) != 1 or trigger[@*[local-name() != 'action'] or node()] or not(../../actions/action/@name = trigger/@action)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;timer&gt; of a swarm other than one of its actions every so often'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="every/node()" mode="covers" />
  </xsl:template>
  <xsl:template match="group/within" mode="covers" priority="5" />

  <!-- Covered: a school of kinds, each a group of members swimming from a
       place of its own (a speed across), its own colours and numbers; its
       looks pictures, which way it swims; at the sides, turning about; on
       meeting a thing, a test of its own numbers or the thing's, then
       numbers set and added, a thing put back, stopping or an action of
       its own; its actions setting numbers, sounding and putting it back
       (schools.xsl). -->
  <xsl:template match="states/state/objects/group[@class][collisions][not(member)][group[member]][not(group[not(member) or member/@name or group])][not(.//rows or .//columns)][sprite/bitmap]" mode="covers" priority="5">
    <xsl:variable name="school" select="." />
    <xsl:variable name="own" select="variables/variable/@name" />
    <xsl:choose>
      <xsl:when test="count(. | $schools) != count($schools) or @*[not(local-name() = 'name' or local-name() = 'class')]
          or *[not(self::sprite or self::collisions or self::actions or self::variables or self::group)]
          or sprite[not(@name) or @*[local-name() != 'name'] or count(*) != 1 or not(bitmap[@from][not(node())])]
          or variables/variable[@* [local-name() != 'name'] or * or string(number(.)) = 'NaN']
          or group[@*[local-name() != 'name'] or *[not(self::sprite or self::variables or self::member)]
            or sprite[not(@name = $school/sprite/@name) or @*[local-name() != 'name'] or count(*) != 1 or bitmap[@* or *[not(self::color[not(@char)])] or count(color) != 1]]
            or variables/variable[not(@name = $own) or @*[local-name() != 'name'] or * or string(number(.)) = 'NaN']
            or member[@* or *[not(self::position or self::velocity)] or not(position/x and position/y) or position/*[not(self::x or self::y)] or velocity/*[not(self::x)]]]">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a school other than kinds of members swimming across, each its colour and numbers, with rules and actions'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="collisions/collision | actions/action" mode="school-covers" />
        <xsl:apply-templates select="group/member/*/*/node()" mode="covers" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- at a side: turning about, and the look that way -->
  <xsl:template match="collision[@edge]" mode="school-covers">
    <xsl:if test="not(@edge = 'left' or @edge = 'right') or @*[local-name() != 'edge'] or *[not(self::bounce[not(@* or node())] or self::become[@sprite][not(@object or @from or node())])] or count(bounce) != 1 or become[not(@sprite = ../../../sprite/@name)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a school at a side other than turning about'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="collision[not(@edge)]" mode="school-covers">
    <xsl:variable name="own" select="../../variables/variable/@name" />
    <xsl:variable name="test" select="condition[1]" />
    <xsl:if test="@*[local-name() != 'object'] or not($things[@name = current()/@object]) or count(condition) &gt; 1 or (condition and not(*[1][self::condition]))
        or $test[@*[not(local-name() = 'object' or local-name() = 'variable')] or count(*) != 1 or not(equal[not(*) and string(number(.)) != 'NaN']) or (@object and not($things[@name = current()/condition/@object]/variables/variable/@name = $test/@variable)) or (not(@object) and not($test/@variable = $own))]
        or *[not(self::condition or self::set or self::inc or self::stop or self::reset or self::trigger or self::play)]
        or set[not((@who = 'self' and @variable = $own) or (not(@who) and $things/@name = substring-before(@variable, '.'))) or * or string(number(.)) = 'NaN']
        or inc[@*[local-name() != 'variable'] or not($things/@name = substring-before(@variable, '.')) or not(self[normalize-space(.) = $own] or (not(*) and string(number(.)) != 'NaN')) or count(*) &gt; 1]
        or stop[@* or node()] or reset[@*[local-name() != 'object'] or node() or not($things/@name = @object)]
        or trigger[@*[local-name() != 'action'] or node() or not(@action = ../../../actions/action/@name)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a school other than with a thing, a test of a number, then numbers, putting back, stopping, sounding or an action of its own'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="action" mode="school-covers">
    <xsl:variable name="own" select="../../variables/variable/@name" />
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::set or self::play or self::reset)] or reset[@* or node() or following-sibling::*]
        or set[not((@who = 'self' and @variable = $own and not(*) and string(number(.)) != 'NaN') or (not(@who) and $things/@name = substring-before(@variable, '.')))]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an action of a school other than setting numbers, sounding and putting it back'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="set[not(@who)]/node() | play" mode="covers" />
  </xsl:template>


  <!-- Covered: a chase (chases.xsl). Its map: walls of pictures or boxes
       by letter, food eaten on the walker's touch, slow ground, marks and
       pieces with looks; the walker steered by <go> along the maze, the
       hunters a group of kinds, each its colour, corner, chase and way
       out, their moods looks with timers of their own. -->
  <xsl:template match="states/state/objects/map[object/maze][group/maze]" mode="covers" priority="6">
    <xsl:variable name="hero" select="object[maze]" />
    <xsl:variable name="hunters" select="group[maze]" />
    <xsl:if test="count(. | $chase-maps) != count($chase-maps) or count($hero) != 1 or count($hunters) != 1 or count(../../objects/map) != 1
        or @*[local-name() != 'name'] or *[not(self::tile or self::position or self::row or self::group or self::object)]
        or $hero/actions/action[not(go and count(*) = 1) and not(die and count(*) = 1)]
        or $hunters/group[not(@char) or string-length(@char) != 1 or *[not(self::sprite or self::actions or self::timers)] or count(sprite) != 1 or sprite/bitmap/@* or sprite/bitmap/*[not(self::color[not(@char)])]]
        or $hunters/group/actions/action[not(@name = 'out' or @name = 'scatter' or @name = 'chase') or count(*) != 1 or not(follow or hunt)]
        or $hunters/group/timers/timer[not(after) or count(*) != 2 or not(trigger[@action = 'out'][not(@object)])]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a map walked other than one walker by keys and one group of kinds hunting it'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- A table of dice (dice.xsl): the cup and its judges, the patterns
       they score by, the players taking turns, the dice and the columns of
       boxes; the actions there of the verbs dice.xsl writes, the timers,
       keys by seat and the computer. -->
  <xsl:template match="state[objects/object/holds/counts]/objects/object[holds]" mode="covers" priority="7">
    <xsl:if test="*[not(self::sprite or self::position or self::holds)] or holds/*[not(self::spread or self::counts or self::order or self::score)] or holds/score[not(@patterns = /game/patterns/@name)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a holder of dice other than a cup that counts them or a judge that scores them'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="game[states/state/objects/object/holds/counts]/patterns" mode="covers" priority="7">
    <xsl:if test="count(pattern) != 1 or pattern/*[not(self::alike or self::run)] or pattern/*/@variable != (pattern/*/@variable)[1]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a set of patterns other than one of alike dice and runs'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="state[objects/object/holds/counts]/objects/group[turns]" mode="covers" priority="7">
    <xsl:if test="*[not(self::sprite or self::position or self::turns or self::member)] or member/*">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'players taking turns other than members with nothing of their own'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="state[objects/object/holds/counts]/starts" mode="covers" priority="7">
    <xsl:if test="*[not(self::send[all][@into = ../../objects/object/@name][@from = ../../objects/group/@name])]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a start of the dice other than sending them all to the cup'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="state[objects/object/holds/counts]/objects/group[@class = ../object/holds/@class or (rows and @class and not(member) and (@class = preceding-sibling::group/@class or @class = following-sibling::group/@class))]" mode="covers" priority="7">
    <xsl:if test="*[not(self::sprite or self::position or self::actions or self::variables or self::columns or self::rows or self::padding or self::row)] or row/*[not(self::padding or self::variables)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'dice or a column of boxes with more than looks, numbers and actions'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="actions" mode="covers" />
  </xsl:template>
  <xsl:template match="state[objects/object/holds/counts]/objects/*/actions | state[objects/object/holds/counts]/objects/object/timers" mode="covers" priority="7">
    <xsl:apply-templates select="*/*[not(self::every)]" mode="dice-covers" />
  </xsl:template>
  <xsl:template match="condition" mode="dice-covers">
    <xsl:if test="@*[not(local-name() = 'object' or local-name() = 'variable')]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a condition in an action other than of a number'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal)]" mode="dice-covers" />
  </xsl:template>
  <xsl:template match="set | inc | dec | copy | play | become[not(@object) or @sprite] | trigger[not(node())] | pass[@object]" mode="dice-covers" />
  <xsl:template match="*" mode="dice-covers">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; in an action at the dice')" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="state[objects/object/holds/counts]/computer" mode="covers" priority="7">
    <xsl:if test=".//condition[@*[not(local-name() = 'object' or local-name() = 'variable' or local-name() = 'sprite' or local-name() = 'total')]] or .//condition/@total[. != 'sum'] or .//hold[not(@button = ancestor::state[1]/inputs/seat/input/button)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('a computer at the dice other than one holding its seat', $quote, 's keys')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="state[objects/object/holds/counts]/inputs/seat/@from | state[objects/object/holds/counts]/objects/object/position/*/@update" mode="covers" priority="7" />
  <xsl:template match="state[objects/object/holds/counts]/objects/group/row/padding" mode="covers" priority="7" />
  <!-- what runs the chase beside its map -->
  <xsl:template match="state/objects/object[holds] | state/objects/object[timers/timer/send] | state/objects/group[@class = ../object/holds/@class] | state/objects/object[not(sprite)][timers][not(variables)][../map/object/maze] | state/objects/group[hidden][member][../map/object/maze]" mode="covers" priority="6">
    <xsl:if test="count(. | $chase-parts) != count($chase-parts)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; in &lt;objects&gt; other than what runs a chase')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="state[objects/map/object/maze]/starts" mode="covers" priority="6">
    <xsl:if test="@* or count(*) != 1 or not(send[@from = $chase-waves/@name][all][count(*) = 1][@into = $chase-parts/@name])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;starts&gt; other than the waves of a chase into what holds them'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- the chase's pieces asked for by name: the walker's keys in a timer,
       a hunter let out, a list or the walker or the hunters or the mode
       put back, a piece given a look; a test on what is left of a list -->
  <xsl:template match="state/timers/timer/trigger[@object = ancestor::states//map[group/maze]/object[maze]/@name]" mode="covers" priority="7">
    <xsl:if test="@*[not(local-name() = 'object' or local-name() = 'action')] or node() or not(ancestor::states//map/object[@name = current()/@object]/actions/action[@name = current()/@action]/go)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;trigger&gt; of the walker of a chase other than a way it goes'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="conditions//condition/trigger[@object = ancestor::state/objects/map[group/maze]/group[maze]/group/@name]" mode="covers" priority="7">
    <xsl:if test="@*[not(local-name() = 'object' or local-name() = 'action')] or node() or @action != 'out'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;trigger&gt; of a hunter other than letting it out'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="reset[@object = ancestor::states//map[group/maze]/group/@name or @object = ancestor::states//map[group/maze]/object/@name or @object = ancestor::states//objects/object[timers/timer/send]/@name]" mode="covers" priority="7">
    <xsl:if test="@*[local-name() != 'object'] or node()">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;reset&gt; of a chase other than as it is'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="become[@object = ancestor::states//map[group/maze]/object/@name]" mode="covers" priority="7">
    <xsl:if test="@*[not(local-name() = 'object' or local-name() = 'sprite')] or node() or not(ancestor::states//map/object[@name = current()/@object]/*[self::sprite or self::animation]/@name = @sprite)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;become&gt; of a piece of a chase other than a look of its own'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="conditions//condition[@class = ancestor::state/objects/map[group/maze]/group/@class]" mode="covers" priority="7">
    <xsl:if test="@*[not(local-name() = 'class' or local-name() = 'total' or local-name() = 'on' or local-name() = 'name')] or @total[. != 'count'] or (remaining and (@total or remaining/@* or remaining/* or normalize-space(remaining) != '0'))
        or (@total and not(atmost[not(*)]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a test of a list of a chase other than none left, or at most so many'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="@on | *[not(self::remaining or self::atmost)]" mode="covers" />
  </xsl:template>

  <!-- a hunter's way out: home, then legs -->
  <xsl:template name="chase-path-covers">
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::speed or self::home or self::step)] or not(*[2][self::home]) or count(home) != 1 or step[@* or count(*) != 2 or not(x and y)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;path&gt; out of a chase other than home first, then legs'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- a <follow> of a row, or a holder of rows, in turn so far apart; a swarm's own -->
  <xsl:template match="follow" mode="covers" priority="3">
    <xsl:variable name="swarm" select="ancestor::scene[1]/objects/group[count(. | $swarms) = count($swarms)] | ancestor::group[count(. | $swarms) = count($swarms)]" />
    <xsl:if test="not($swarm) and (not(parent::timer[every]/parent::timers/parent::object) or @*[local-name() != 'path'] or node() or not(/game/paths/path[@name = current()/@path]) or not(ancestor::object[1]/heading))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;follow&gt; other than of a path by a thing with a heading'" /></xsl:call-template>
    </xsl:if>
    <xsl:if test="$swarm and not($swarm-paths[@name = current()/@path]) or @*[not(local-name() = 'path' or local-name() = 'object')]
        or (@object and not($swarm/group[@name = current()/@object or within/@name = current()/@object]))
        or *[not(self::stagger or self::nearest)] or (stagger | nearest)[@* or *] or (nearest and not(ancestor::actions))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;follow&gt; other than of a swarm or its rows'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="stagger/node() | nearest/node()" mode="covers" />
  </xsl:template>
  <!-- a path a swarm flies: a speed, where it starts, legs, and home last -->
  <xsl:template name="swarm-path-covers">
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::speed or self::start or self::step or self::home)] or not(speed) or not(*[last()][self::home]) or count(home) != 1
        or start[@* or *[not(self::x or self::y)]] or step[@* or not(x and y) or *[not(self::x or self::y or self::play or self::set[@who = 'self'][not(contains(@variable, '.'))] or self::fire)]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;path&gt; other than a speed, a start, legs that set numbers, sound and fire, and home'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="speed/node() | start/*/node() | step/*[self::x or self::y]/node() | step/*[not(self::x or self::y)]" mode="covers" />
  </xsl:template>
  <xsl:template match="path/step/set | path/step/fire" mode="covers" priority="3">
    <xsl:apply-templates select="node()" mode="covers" />
  </xsl:template>

  <!-- a swarm's scene started again from a test -->
  <xsl:template match="condition/reset[@scene]" mode="covers" priority="3">
    <xsl:if test="@*[local-name() != 'scene'] or node() or not($scenes[@name = current()/@scene]/objects/group[count(. | $swarms) = count($swarms)])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;reset scene&gt; other than of the scene of a swarm'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="reset[@scene]" mode="do" priority="3">
    <xsl:for-each select="$scenes[@name = current()/@scene]/objects/group[count(. | $swarms) = count($swarms)]">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('start', translate(substring($named, 1, 1), $lower, $upper), substring($named, 2), '();')" />
    </xsl:for-each>
  </xsl:template>
  <!-- follows in a test: the same as the scene's sending, that again -->
  <xsl:template match="condition/follow" mode="do" priority="3">
    <xsl:variable name="swarm" select="ancestor::scene[1]/objects/group[count(. | $swarms) = count($swarms)]" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$swarm" /></xsl:call-template></xsl:variable>
    <xsl:if test="not(preceding-sibling::follow)">
      <xsl:value-of select="concat('send', translate(substring($named, 1, 1), $lower, $upper), substring($named, 2), '();')" />
    </xsl:if>
  </xsl:template>
  <xsl:template match="condition[follow]" mode="covers" priority="3">
    <xsl:variable name="mine"><xsl:for-each select="follow"><xsl:value-of select="concat(@path, ' ', @object, ' ', normalize-space(stagger), ';')" /></xsl:for-each></xsl:variable>
    <xsl:variable name="sent"><xsl:for-each select="ancestor::scene[1]/timers/timer[after]/follow"><xsl:value-of select="concat(@path, ' ', @object, ' ', normalize-space(stagger), ';')" /></xsl:for-each></xsl:variable>
    <xsl:if test="$mine != $sent">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;follow&gt; in a test other than the scene sending its swarm in again'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*[not(self::follow)] | @*" mode="covers" />
  </xsl:template>

  <!-- names: hornet, Hornet, untilDive, untilSendSwarm, diveLeg -->
  <xsl:template name="swarm-one">
    <xsl:param name="swarm" select="$swarms[1]" />
    <xsl:call-template name="camel"><xsl:with-param name="name"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$swarm/@class" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>
  <xsl:template name="swarm-type">
    <xsl:param name="swarm" select="$swarms[1]" />
    <xsl:call-template name="record-name"><xsl:with-param name="object" select="$swarm" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="leg-name">
    <xsl:param name="path" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($path, ' leg')" /></xsl:call-template>
  </xsl:template>
  <!-- untilDive: a swarm's timer, by the action it triggers -->
  <xsl:template name="swarm-timer-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until ', trigger/@action)" /></xsl:call-template>
  </xsl:template>
  <!-- untilSwarm: the time until the swarm's scene sends it in -->
  <xsl:template name="sending-name">
    <xsl:param name="swarm" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until send ', $swarm/@name)" /></xsl:call-template>
  </xsl:template>

  <!-- Covered: a map of one group of kinds by letter, each kind a colour
       of its own and its own animation if it likes, drifting and wrapping. -->
  <xsl:template match="game/states/objects/map" mode="covers" priority="2">
    <xsl:variable name="motes" select="group" />
    <xsl:if test="count(. | $skies) != count($skies) or @*[local-name() != 'name'] or *[not(self::tile or self::position or self::row or self::group)] or count(group) != 1
        or $motes/@* [local-name() != 'name'] or $motes/*[not(self::sprite or self::animation or self::velocity or self::collisions or self::group)]
        or $motes/sprite[not(@name) or count(*) != 1 or not(bitmap[@from][not(node())])] or not($motes/animation) or $motes/animation[@* or *[not(self::seconds or self::frame)]]
        or $motes/velocity/*[not(self::x or self::y)] or $motes/collisions/*[not(self::collision[@edge][count(@*) = 1][count(*) = 1][wrap[not(@* or node())]])]
        or $motes/group[not(@char) or string-length(@char) != 1 or *[not(self::sprite or self::animation)] or count(sprite) != 1 or not(sprite/@name = $motes/sprite/@name) or not(sprite/bitmap[not(@from)][count(*) = 1]/color)]
        or ($motes/animation | $motes/group/animation)/frame[@*[local-name() != 'sprite'] or node() or not(@sprite = $motes/sprite/@name)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a map shared by the states other than motes of colours drifting'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="tile/*/node() | position/*/node() | $motes/velocity/*/node()" mode="covers" />
  </xsl:template>

  <!-- Covered: places of a place each, one text of letters and numbers of
       their own, a size and a colour, at an x of the group's. -->
  <xsl:template match="game/states/objects/group[member]" mode="covers" priority="3">
    <xsl:if test="count(. | $ranked) != count($ranked) or @*[local-name() != 'name'] or *[not(self::sprite or self::position or self::variables or self::member)]
        or count(sprite) != 1 or sprite[@* or count(*) != 1] or sprite/text[@* or *[not(self::letter or self::number or self::size or self::color)]] or (sprite/text/letter | sprite/text/number)[* or not(starts-with(normalize-space(.), concat(current()/@name, '.')))]
        or position/*[not(self::x)] or member[@* or *[not(self::position)] or position/*[not(self::y)]] or variables/variable[*]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a group shared by the states other than a table of the best'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="position/x/node() | member/position/y/node() | sprite/text/*/node()" mode="covers" />
  </xsl:template>
  <!-- letters of a thing's text: entry.first as a letter -->
  <xsl:template match="text[letter][not(content or choose)]" mode="covers" priority="3">
    <xsl:if test="*[not(self::letter or self::number or self::size or self::color)] or not(@style or size) or letter/* or number/*">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a text of letters other than letters and numbers'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*/node()" mode="covers" />
  </xsl:template>
  <!-- the entry into a table, on a key -->
  <xsl:template match="input/rank" mode="covers" priority="2">
    <xsl:variable name="entry" select="$everything[@name = substring-before(current()/@variable, '.')]" />
    <xsl:if test="not($ranked[@name = current()/@into]) or @*[not(local-name() = 'variable' or local-name() = 'into')] or node() or not($entry)
        or $ranked[@name = current()/@into]/variables/variable[not(@name = $entry/variables/variable/@name)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;rank&gt; other than of an entry with the numbers of a table'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:variable name="alternates" select="//input/alternate" />
  <!-- players sharing one field, taking turns (prepare.xsl: Cannon Hill's barrels) -->
  <xsl:variable name="turn-takers" select="$states/turns" />

  <xsl:template match="state/turns" mode="covers" priority="2">
    <xsl:variable name="off" select="@sprite" />
    <xsl:variable name="unlooked"><xsl:for-each select="member"><xsl:if test="not($things[@name = current()/@name]/sprite[@name = $off])">x</xsl:if></xsl:for-each></xsl:variable>
    <xsl:if test="count($turn-takers) != 1 or @*[not(local-name() = 'name' or local-name() = 'sprite')] or not(@sprite) or *[not(self::member)] or $unlooked != ''">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'players taking turns other than things with an off-turn look'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="condition/pass[@object]" mode="covers" priority="3">
    <xsl:if test="@*[local-name() != 'object'] or node() or not($turn-takers[@name = current()/@object])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;pass object&gt; other than of players taking turns on one field'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- Covered: on a key, each player a screen pushed as their turn
       begins; passing in a test; out on a key, what follows it the game
       once no one is left. -->
  <xsl:template match="input/alternate" mode="covers" priority="2">
    <xsl:if test="@* or *[not(self::player)] or player[@*[local-name() != 'state'] or node() or not(@state = $states/@name)] or count(player) &lt; 2 or count($alternates) != 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;alternate&gt; other than players each with a screen'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="condition/pass | action/pass[not(ancestor::group[turns])]" mode="covers" priority="2">
    <xsl:if test="@* or node() or not($alternates)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;pass /&gt; other than of players taking turns'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="input/out" mode="covers" priority="2">
    <xsl:if test="@* or node()">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;out /&gt; other than bare'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- a ground's corners in a scene's row (grounds.xsl): groundCorners -->
  <xsl:template name="corners-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' corners')" /></xsl:call-template>
  </xsl:template>

  <!-- its size: as far as any scene's corners reach -->
  <xsl:template name="ground-size">
    <xsl:param name="axis" />
    <xsl:variable name="named" select="@name" />
    <xsl:for-each select="$scenes/objects/object[@name = $named]/sprite/polygon/point/*[local-name() = $axis]">
      <xsl:sort select="number(.)" data-type="number" order="descending" />
      <xsl:if test="position() = 1"><xsl:value-of select="normalize-space(.)" /></xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- Ground (grounds.xsl): one polygon of a colour, at the top left, met
       by its pixels, a hole blown in it by what it meets; a later scene's
       own corners, the same colour. -->
  <xsl:template match="sprite/polygon" mode="covers" priority="2">
    <xsl:variable name="ground" select="$grounds[@name = current()/ancestor::object[1]/@name]" />
    <xsl:if test="not($ground) or @* or *[not(self::point or self::color)] or count(color) != 1 or count(point) &lt; 3 or point[@* or *[not(self::x or self::y)] or count(*) != 2 or string(number(x)) = 'NaN' or string(number(y)) = 'NaN' or number(x) &lt; 0 or number(y) &lt; 0]
        or normalize-space(color) != normalize-space($ground/sprite/polygon/color) or ../@* or ../preceding-sibling::sprite or ../following-sibling::sprite">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;polygon&gt; other than the ground of a scene, met by its pixels'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="color/text()" mode="covers" />
  </xsl:template>
  <xsl:template match="object/collisions/collision/hole" mode="covers" priority="2">
    <xsl:if test="not($grounds[@name = current()/ancestor::object[1]/@name]) or @* or *[not(self::rough)] or rough/* or rough/@* or string(number(normalize-space(text()))) = 'NaN' and not(/game/variables/variable[@name = normalize-space(current()/text())]) or (rough and string(number(rough)) = 'NaN')
        or ../@object or not($fired[@class = current()/../@class])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hole&gt; other than in the ground, by what is fired'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="scene/objects/object[sprite/polygon]" mode="covers" priority="3">
    <xsl:if test="not($grounds[@name = current()/@name]) or (count(. | $scene-things) != count($scene-things) and (@*[local-name() != 'name'] or *[not(self::sprite)]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('an object of a later scene other than its ground', $quote, 's own corners')" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="@* | * | text()" mode="covers" />
  </xsl:template>

  <!-- table[4].score: a place's number -->
  <xsl:template name="ranked-name">
    <xsl:param name="table" />
    <xsl:param name="place" />
    <xsl:param name="variable" />
    <xsl:param name="in" select="''" />
    <xsl:value-of select="$in" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$table" /></xsl:call-template>
    <xsl:value-of select="concat('[', $place - 1, '].')" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="$variable" /></xsl:call-template>
  </xsl:template>

  <!-- mote, startSky: one of a sky, and its start -->
  <xsl:template name="sky-one">
    <xsl:call-template name="singular"><xsl:with-param name="name" select="group/@name" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="sky-start-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('start ', @name)" /></xsl:call-template>
  </xsl:template>


  <!-- Covered: a drift (drifts.xsl). Each size of shard a group of members
       drawn by lines, at places and going ways of numbers or draws, all
       wrapping round the edges, one class met by its outline; each rule of
       a meeting takes the shard away first, then counts, sounds and cracks
       it into two of another size, the shapes in turn. -->
  <xsl:template match="objects/group[member][sprite/drawing][collisions/collision[@edge = 'all']/wrap][collisions/collision[not(@edge)]/*[self::die or self::despawn]]" mode="covers" priority="6">
    <xsl:variable name="sizes" select="/game/objects/group[member][sprite/drawing][collisions/collision[@edge = 'all']/wrap] | /game/states/state/objects/group[member][sprite/drawing][collisions/collision[@edge = 'all']/wrap]" />
    <xsl:if test="count(. | $drift-sizes) != count($drift-sizes) or @*[not(local-name() = 'name' or local-name() = 'class')] or not(@class)
        or *[not(self::position or self::velocity or self::sprite or self::collisions or self::member)] or count(sprite) != 1 or sprite/@* or count(sprite/*) != 1
        or position/*[* and not(self::x or self::y)] or member[@*[local-name() != 'name'] or *[not(self::position or self::velocity or self::sprite)] or count(sprite) &gt; 1 or sprite/@* or sprite[count(*) != 1]]
        or collisions/*[not(self::type[. = 'pixel'] or self::collision[@edge = 'all'][count(*) = 1][wrap] or self::collision[not(@edge)][count(@*) = 1][@class or @object])]
        or collisions/collision[not(@edge)][not(*[1][self::die or self::despawn][not(@* or node())]) or *[position() &gt; 1][not(self::inc[@variable][not(@who)] or self::play or self::spawn[count(*) = 1][count(@*) = 1][count | $sizes/@name = @object][number(count) = count] )]]
        or (parent::objects/parent::game and not(@name = //spawn/@object)) or (parent::objects/parent::state and @name = //spawn/@object)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a drift of shards other than sizes of drawn members that wrap and crack into one another where they are met'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="(position | velocity | member/position | member/velocity)/*/node() | collisions/collision/inc/node() | collisions/collision/play" mode="covers" />
  </xsl:template>
  <!-- a size of a drift put back as it starts -->
  <xsl:template match="reset[@object = /game/states/state/objects/group[member][sprite/drawing][collisions/collision[@edge = 'all']/wrap]/@name]" mode="covers" priority="7">
    <xsl:if test="@*[local-name() != 'object'] or node()">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;reset&gt; of a drift other than as it starts'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- Covered: what falls (fallers.xsl). Fired or spawned, pulled down,
       its looks pictures or pictures going round; its rules on meeting by
       class or thing, by look and by side, land on what it meets, test its
       own numbers, change them, count, sound, spawn, take it away last,
       give it a look or start an action of its own; each action sets its
       numbers, gives it a look and climbs a ladder; its timers by look
       every while turn it round and set its numbers. -->
  <xsl:template match="/game/objects/object[acceleration][collisions/collision/land]" mode="covers" priority="6">
    <xsl:variable name="looks" select="sprite/@name | animation/@name" />
    <xsl:variable name="own" select="variables/variable/@name" />
    <xsl:variable name="mine" select="actions/action/@name" />
    <xsl:if test="count(. | $fallers) != count($fallers) or @*[not(local-name() = 'name' or local-name() = 'class')]
        or *[not(self::sprite or self::animation or self::velocity or self::acceleration or self::most or self::collisions or self::actions or self::variables or self::timers)]
        or sprite[not(@name) or @*[local-name() != 'name'] or count(*) != 1 or not(bitmap/@from) or bitmap/@*[local-name() != 'from'] or bitmap/*]
        or animation[not(@name) or @*[local-name() != 'name'] or *[not(self::seconds or self::frame)] or frame[@*[local-name() != 'sprite'] or * or not(@sprite = current()/sprite/@name)] or string(number(seconds)) = 'NaN']
        or acceleration/*[not(self::x[normalize-space(.) = '0'] or self::y)] or velocity/*[not(self::x or self::y)]
        or collisions/*[not(self::hitbox[count(*) = 1][all][not(all/* or all/@*)] or self::collision)]
        or collisions/collision[not(@edge)][@*[not(local-name() = 'class' or local-name() = 'object' or local-name() = 'sprite' or local-name() = 'side')] or count(@class | @object) != 1 or (@sprite and not(@sprite = $looks)) or (@side and @side != 'horizontal')
          or land[preceding-sibling::* or @* or node()]
          or *[not(self::land or self::condition or self::set or self::inc or self::play or self::despawn or self::spawn or self::become or self::trigger
            or self::any[../@object = $grids//group/@name][not(@*)][not(*[not(self::condition[not(@*[local-name() != 'variable'])][@variable = 'x' or @variable = 'y'][count(*) = 1])])])]
          or condition[@*[not(local-name() = 'variable' or local-name() = 'object')] or not(@variable) or (not(@object) and not(@variable = $own or @variable = 'velocity.x' or @variable = 'velocity.y')) or count(*) != 1]
          or set[@*[not(local-name() = 'who' or local-name() = 'variable')] or @who != 'self' or not(@variable = $own or @variable = 'velocity.x')]
          or despawn[@* or node() or following-sibling::*] or become[@*[local-name() != 'sprite'] or node() or not(@sprite = $looks)]
          or trigger[@*[local-name() != 'action'] or node() or not(@action = $mine)] or spawn[@*[local-name() != 'object'] or not(@object = $fired/@name) or *[not(self::position)]]]
        or actions/action/*[not(self::set[@who = 'self'][@variable = $own][not(@*[not(local-name() = 'who' or local-name() = 'variable')])] or self::become[not(@*[local-name() != 'sprite'] or node())][@sprite = $looks]
          or self::climb[@direction = 'up' or @direction = 'down'][@class = $ladder-grids/@class][not(following-sibling::*)])]
        or variables/variable[@*[local-name() != 'name'] or *[not(self::random)]] or variables/variable[not(*)][string(number(.)) = 'NaN']
        or timers/timer[@*[not(local-name() = 'sprite')] or (@sprite and not(@sprite = $looks)) or not(every) or *[not(self::every or self::reverse[not(@* or node())] or self::set[@who = 'self'][@variable = $own])]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a thing that falls other than fired, landing, its rules by look and side, its actions climbing a ladder of a grid'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="(velocity | acceleration)/*/node() | most/node() | collisions/collision[@edge] | collisions/collision[not(@edge)]/*[self::condition or self::set or self::inc or self::play]/node() | collisions/collision[not(@edge)]/any/condition/*/node() | collisions/collision[not(@edge)]/*[self::inc or self::play]
        | collisions/collision/spawn/position/*/node() | actions/action/*[self::set or self::climb]/node() | variables/variable/node() | timers/timer/every/node() | timers/timer/set/node()" mode="covers" />
  </xsl:template>

  <!-- A table of flippers (kinds.xsl): a flipper's hinge, a place on its
       line; the friction of a round thing rolling among them. -->
  <xsl:template match="object/pivot" mode="covers" priority="2">
    <xsl:if test="count(.. | $swingers) != count($swingers) or @* or *[not(self::x or self::y)] or */* or *[string(number(.)) = 'NaN']">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;pivot&gt; other than the hinge of a flipper'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object/friction" mode="covers" priority="2">
    <xsl:if test="count(.. | $rollers) != count($rollers) or @* or * or string(number(.)) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;friction&gt; other than of a round thing on a table of flippers'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a block the keepers bump from below (Cellar Pests' BANG): once a
       bump, what it does to the pests, then a look smaller -->
  <xsl:template match="states/state/objects/object[collisions/collision[@side = 'bottom'][first]]" mode="covers" priority="6">
    <xsl:variable name="looks" select="sprite/@name" />
    <xsl:variable name="rule" select="collisions/collision" />
    <xsl:if test="not($runners) or *[not(self::sprite or self::position or self::collisions)] or @*[not(local-name() = 'name' or local-name() = 'class')]
        or sprite[not(@name) or @* [local-name() != 'name'] or count(*) != 1 or not(bitmap/@from) or bitmap/@*[local-name() != 'from'] or bitmap/*]
        or count($rule) != 1 or collisions/*[not(self::collision)] or $rule/@*[not(local-name() = 'class' or local-name() = 'side')] or $rule/@class != $runners[1]/@class
        or $rule/*[not(self::first or self::collision)] or $rule/first/*[not(self::play or self::trigger[@object = $crawlers/@name][@action][not(node() or @who)])]
        or $rule/collision[@*[local-name() != 'sprite'] or not(@sprite = $looks) or count(*) != 1 or not(become[@sprite = $looks][not(@*[local-name() != 'sprite'] or node())] or die[not(@* or node())])]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a block bumped from below other than shaking the pests and going a look smaller'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="position/*/node() | $rule/first/play" mode="covers" />
  </xsl:template>
  <!-- a phase of pests (scenes.xsl, bumps.xsl): the label, which pests
       wait in it, each let out after a while; or a rush of its own coins
       against a clock, its own label -->
  <xsl:template match="state/scenes[scene/objects/group/@name = /game/objects/group[@from = /game/objects/group[member]/@name]/@name]/scene" mode="covers" priority="6">
    <xsl:variable name="kinds" select="objects/group[count(. | $crawlers) = count($crawlers) or @name = $crawlers/@name]" />
    <xsl:variable name="own" select="objects/*[count(. | $scene-only) = count($scene-only)]" />
    <xsl:if test="not($crawlers) or @*[not(local-name() = 'name' or local-name() = 'from')] or (@from and @from != preceding-sibling::scene[1]/@name)
        or *[not(self::ways or self::variables or self::objects or self::conditions or self::timers)]
        or objects/*[not(count(. | $kinds | $own) = count($kinds | $own) or self::object[not(* or @*[local-name() != 'name'])][@name = $pieces/@name]
          or self::object[@name = $scene-looked/@name][count(*) = 1][position] or count(. | $scene-squads) = count($scene-squads))]
        or $kinds[@*[local-name() != 'name'] or *[not(self::member)]] or $kinds/member[@* or *[not(self::position[count(*) = 1][x] or self::velocity[count(*) = 1][x])]]
        or $own[@*[local-name() != 'name'] or *[not(self::sprite or self::position or self::timers)] or count(sprite) != 1 or sprite/text/*[not(self::number)] or count(timers/timer) &gt; 1 or timers/timer[not(@name and after) or @*[local-name() != 'name'] or *[not(self::after or self::play or self::enter[@way = 'next'][not(node())])]]]
        or timers/timer[@* or not(after) or *[not(self::after or self::reveal[@object][not(node())])] or count(reveal) != 1 or not(substring-before(reveal/@object, '.') = $crawlers/@name)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a phase of pests other than its label, pests let out after a while, or coins of its own against a clock'" /></xsl:call-template>
    </xsl:if>
    <!-- a label of its own words (a look of its own), where the piece puts it -->
    <xsl:for-each select="objects/object[position][@name = $scene-looked/@name]">
      <xsl:if test="normalize-space(position) != normalize-space($pieces[@name = current()/@name]/position) or position/*/*[not(self::centered)] or position/*/centered/*[not(self::offset)]">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a label of a phase other than its own words where its piece puts it'" /></xsl:call-template>
      </xsl:if>
    </xsl:for-each>
    <xsl:apply-templates select="ways | variables | conditions | $kinds/member/*/*/node() | $own/position/*/node() | $own/timers/timer/play | objects/group[count(. | $scene-squads) = count($scene-squads)]" mode="covers" />
  </xsl:template>
  <!-- Pests and keepers (bumps.xsl): a group piece of pests, each kind a
       group from= it, crawling the floors; and the keepers who run, jump
       and bump the floors from below. -->
  <xsl:template match="/game/objects/group[member][@name = /game/objects/group/@from] | /game/objects/group[@from = /game/objects/group[member]/@name]" mode="covers" priority="6">
    <xsl:variable name="rules" select="collisions//collision[not(collision)]" />
    <xsl:variable name="verbs" select="($rules | actions/action | timers/timer)/*" />
    <xsl:if test="count(. | $crawl-pieces | $crawlers) != count($crawl-pieces | $crawlers)
        or @*[not(local-name() = 'name' or local-name() = 'class' or local-name() = 'from')]
        or *[not(self::sprite or self::animation or self::position or self::velocity or self::acceleration or self::mass or self::mirror[. = 'left'] or self::waiting[not(node())] or self::collisions or self::actions or self::variables or self::timers or self::member[not(@* or node())])]
        or sprite[not(@name) or @*[local-name() != 'name'] or count(*) != 1 or not(bitmap/@from) or bitmap/@*[local-name() != 'from'] or bitmap/*]
        or animation[not(@name) or @*[local-name() != 'name'] or *[not(self::seconds or self::once[not(node())] or self::frame[not(*)] or self::then[count(*) = 1][die[not(@* or node())]])]]
        or collisions/*[not(self::hitbox or self::collision)]
        or collisions//collision[@*[not(local-name() = 'edge' or local-name() = 'class' or local-name() = 'object' or local-name() = 'sprite' or local-name() = 'through' or local-name() = 'side')] or (@side and @side != 'horizontal') or (collision and *[not(self::collision)])]
        or $verbs[not(self::become[not(node())][not(@*[not(local-name() = 'sprite' or local-name() = 'from' or local-name() = 'style')])] or self::set[@who = 'self'] or self::inc[@who = 'self' or @who = 'other' or not(@who)] or self::trigger[not(node())][not(@object)]
          or self::jump or self::play or self::spawn or self::reset[not(@* or node())] or self::bounce[not(@* or node())] or self::land[not(@* or node())] or self::wrap[not(@* or node())]
          or self::condition[not(@*[not(local-name() = 'variable' or local-name() = 'who')])] or self::any[not(@*)][not(*[not(self::condition[not(@*[local-name() != 'variable'])])])]
          or self::after or self::every or self::reverse[not(@* or node())])]
        or timers/timer[@*[not(local-name() = 'name' or local-name() = 'sprite')]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a pest other than crawling the floors, its rules by look, bumped through a floor, its timers by look'" /></xsl:call-template>
    </xsl:if>
    <!-- its own numbers (pest.speed) are read in its own functions -->
    <xsl:apply-templates select="((position | velocity | acceleration)/*/node() | mass/node() | variables/variable/node()
        | $verbs[self::set or self::inc or self::jump or self::after or self::every]/node() | $verbs[self::condition]/*/node() | $verbs[self::any]/condition/*/node()
        | $verbs[self::spawn]/position/*/node())[not(descendant-or-self::self)] | $verbs[self::play]" mode="covers" />
  </xsl:template>
  <xsl:template match="states/state/objects/object[poses][grip]" mode="covers" priority="6">
    <xsl:variable name="looks" select="sprite/@name | animation/@name" />
    <xsl:variable name="verbs" select="(collisions/collision | actions/action | timers/timer)/*" />
    <xsl:if test="count(. | $runners) != count($runners)
        or @*[not(local-name() = 'name' or local-name() = 'class')]
        or *[not(self::sprite or self::animation or self::position or self::acceleration or self::facing or self::poses or self::mirror[. = 'left'] or self::grip or self::waiting[not(node())] or self::collisions or self::actions or self::variables or self::timers)]
        or sprite[not(@name) or @*[local-name() != 'name'] or count(*) != 1 or not(bitmap/@from) or bitmap/@*[local-name() != 'from'] or bitmap/*]
        or animation[*[not(self::seconds or self::frame[not(*)][@sprite = current()/sprite/@name])]]
        or poses/*[not(self::standing or self::walking or self::skidding or self::rising or self::falling)] or poses/*[not(@sprite = $looks) or node()]
        or string(number(grip)) = 'NaN' or grip/*
        or collisions/*[not(self::hitbox or self::collision)]
        or collisions/collision[@*[not(local-name() = 'edge' or local-name() = 'class' or local-name() = 'side')] or (@side and @side != 'top') or (@edge and @edge != 'horizontal')]
        or $verbs[not(self::land[not(@* or node())] or self::wrap[not(@* or node())] or self::knock[normalize-space(.) = '0'] or self::bounce[not(@* or node())] or self::play
          or self::move[@direction = 'left' or @direction = 'right'] or self::jump or self::set or self::die[not(@* or node())] or self::after[normalize-space(.) = '0'] or self::become[@style][not(@object or @sprite or node())])]
        or timers/timer[@* or count(*) != 2]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a keeper other than running, jumping and bumping the floors from below, its looks by poses'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="position/*/node() | acceleration/*/node() | variables/variable/node()
        | $verbs[self::move or self::jump]/node() | $verbs[self::play or self::set]" mode="covers" />
  </xsl:template>
</xsl:stylesheet>
