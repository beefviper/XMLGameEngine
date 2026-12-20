<?xml version="1.0" encoding="UTF-8"?>
<!-- covers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 13, 2026 -->

<!-- What windows-cpp-shape has words for yet, said as the parts of a game it
     covers; web-js-shape, its twin in JavaScript, walks the game with it too. Before it writes anything the generator walks the game in mode
     covers: a part it covers goes on to its attributes, children and text;
     any other is a gap, and the walk does not go into it. Every gap, once
     each, is listed and the generator stops (generate.xsl), so nothing is
     written half way or approximated. A verb says where it is covered in its
     own file (verbs/). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="quote">'</xsl:variable>

  <!-- One gap: the part, and the object it is in. -->
  <xsl:template name="gap">
    <xsl:param name="what" />
    <xsl:variable name="owner" select="ancestor-or-self::*[self::object or self::group or self::member][1]" />
    <gap>
      <xsl:value-of select="$what" />
      <xsl:if test="$owner">
        <xsl:value-of select="concat(' (', local-name($owner), ' ', $quote, $owner/@name, $quote, ')')" />
      </xsl:if>
    </gap>
  </xsl:template>

  <!-- Not covered: named, and not gone into. -->
  <xsl:template match="*" mode="covers">
    <xsl:call-template name="gap">
      <xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; in &lt;', local-name(..), '&gt;')" />
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="@*" mode="covers">
    <xsl:call-template name="gap">
      <xsl:with-param name="what" select="concat(local-name(), '= on &lt;', local-name(..), '&gt;')" />
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="text()" mode="covers" />

  <!-- Gaps said better than by their tag; one that holds parts like the
       covered ones goes on into them, so they are listed too. -->
  <xsl:template match="game/states" mode="covers" priority="2">
    <xsl:if test="count(state[objects//*[count(. | $things | $grids) = count($things | $grids)][count(. | $screen-fallers) != count($screen-fallers)] or computer or .//trigger[not(parent::timer)]]) &gt; 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'things moving in more than one &lt;state&gt;'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="@* | * | text()" mode="covers" />
  </xsl:template>
  <!-- Looks: texts, rectangles of one colour (only their size differs) or
       pictures; or the pictures of an animation of what is fired. -->
  <xsl:template match="object[count(sprite) &gt; 1] | group[count(sprite) &gt; 1]" mode="covers" priority="2">
    <xsl:choose>
      <xsl:when test="count(. | $thrusters) = count($thrusters)"><xsl:call-template name="thruster-covers" /></xsl:when>
      <xsl:when test="count(. | $posing) = count($posing)"><xsl:call-template name="posing-covers" /></xsl:when>
      <!-- one box or disc in colours of its own -->
      <xsl:when test="count(. | $colored-looks) = count($colored-looks)"><xsl:apply-templates select="@* | * | text()" mode="covers" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="looks-covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="looks-covers">
    <xsl:variable name="color" select="string(sprite[1]/rectangle/color)" />
    <xsl:variable name="animated" select="animation and (count(. | $fired) = count($fired) or count(. | $screen-animated) = count($screen-animated) or count(. | $flapping) = count($flapping))" />
    <!-- or a group of members whose pictures go round and round -->
    <xsl:variable name="flapping-group" select="self::group[member][animation][not(sprite[not(bitmap/@from)])][member[count(. | $flapping) = count($flapping)]]" />
    <xsl:if test="count(. | $timed-looks/..) != count($timed-looks/..) and ((self::group and not($flapping-group) and (count(. | $grids) != count($grids) or group or sprite[not(rectangle or bitmap)] or sprite/rectangle/*[not(self::width or self::height or self::color)]))
        or (self::object and not(not(sprite[node()]) or not(sprite[not(text/content or text/choose)])
        or (not(sprite[not(rectangle)]) and not(sprite/rectangle[string(color) != $color]))
        or (not(sprite[not(bitmap)]) and not(animation))
        or (not(sprite[not(bitmap or rectangle[not(*[not(self::width or self::height or self::color)])])]) and sprite/bitmap and not(animation))
        or ($animated and not(sprite[not(@name = current()/animation/frame/@sprite)]) and not(sprite[not(bitmap)])))))
        or count(. | $timed-looks/..) = count($timed-looks/..) and (sprite[not(@name and bitmap)] or animation[count(. | $timed-looks) != count($timed-looks)])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'looks other than texts, pictures or rectangles of one colour'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="@* | * | text()" mode="covers" />
  </xsl:template>
  <xsl:template match="game/variables/variable[.//random]" mode="covers" priority="2">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;random&gt; in the game variables'" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="group/collisions/collision[not(@edge)]" mode="covers" priority="2">
    <xsl:variable name="grid" select="ancestor::group[parent::objects]" />
    <xsl:choose>
      <!-- a list's rule (tables.xsl) on things or lists, by class or name -->
      <xsl:when test="count(../.. | $member-lists) = count($member-lists)">
        <xsl:if test="@*[not(local-name() = 'class' or local-name() = 'object')] or (@class and @object) or (die and (knock or bounce))
            or not(($things | $member-lists | $fired[current()/die])[(@class | parent::group/@class) = current()/@class or @name = current()/@object])">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a list other than on things or lists by class or name, dying only where it does nothing to them'" /></xsl:call-template>
        </xsl:if>
        <xsl:apply-templates select="*" mode="covers" />
      </xsl:when>
      <xsl:when test="count($grid | $grids) = count($grids) and @object and $things[@name = current()/@object] and *[last()][self::die] and not(ancestor::group[2])">
        <xsl:apply-templates select="@* | * | text()" mode="covers" />
      </xsl:when>
      <xsl:when test="count($grid | $grids) = count($grids) and not($grid/group) and @object and $things[@name = current()/@object] and collision and not(*[not(self::collision[@sprite])])">
        <xsl:for-each select="collision">
          <xsl:if test="@*[local-name() != 'sprite'] or not($grid/sprite[@name = current()/@sprite])">
            <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; in a grid rule other than by one of its looks'" /></xsl:call-template>
          </xsl:if>
          <xsl:apply-templates select="*" mode="covers" />
        </xsl:for-each>
      </xsl:when>
      <xsl:when test="count($grid | $grids) = count($grids) and ($fired[@name = current()/@object] or $fired[@class = current()/@class])">
        <xsl:apply-templates select="@* | * | text()" mode="covers" />
      </xsl:when>
      <!-- a grid meeting a squad in parts, its cell dying last -->
      <xsl:when test="count($grid | $grids) = count($grids) and not(ancestor::group[2]) and count(@*) = 1 and $parted-squads[@class = current()/@class] and *[last()][self::die] and count(die) = 1">
        <xsl:apply-templates select="*[not(self::die)]" mode="covers" />
      </xsl:when>
      <xsl:when test="count($grid | $loose-grids) = count($loose-grids) and not(ancestor::group[2]) and @object and not(@*[local-name() != 'object']) and $things[@name = current()/@object]">
        <xsl:apply-templates select="@* | * | text()" mode="covers" />
      </xsl:when>
      <!-- named members on a table (tables.xsl): rules on things, lists or what is fired -->
      <xsl:when test="../../member[count(. | $table-owners) = count($table-owners)]">
        <xsl:if test="@*[not(local-name() = 'class' or local-name() = 'object')] or (@class and @object) or die
            or not(($things | $member-lists)[(@class | parent::group/@class) = current()/@class or @name = current()/@object] or $fired[@class = current()/@class or @name = current()/@object])">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of members on a table other than on things, lists or what is fired, by class or name'" /></xsl:call-template>
        </xsl:if>
        <xsl:apply-templates select="*" mode="covers" />
      </xsl:when>
      <xsl:when test="../../member and ((@class and ($grids[@class = current()/@class] or $things[@class = current()/@class])) or $things[@name = current()/@object])">
        <xsl:apply-templates select="@* | * | text()" mode="covers" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; on a touch in a group, other than a grid meeting one thing and its cell dying or by its looks, a grid meeting what is fired, or members meeting a grid or a thing'" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="group/collisions/collision[@edge][ancestor::group[parent::objects][not(member)][not(group/member)]][*[not(self::wrap)]]" mode="covers" priority="2">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; at an edge in a grid, other than wrapping round'" /></xsl:call-template>
  </xsl:template>

  <!-- A group in a grid: one kind of its cells, in rows of their own, which
       may give them a colour, a place, numbers and a sound when they meet. -->
  <xsl:template match="objects/group/group" mode="covers" priority="2">
    <xsl:choose>
      <xsl:when test="count(.. | $grids) = count($grids)">
        <xsl:apply-templates select="@* | * | text()" mode="covers" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;group&gt; in a &lt;group&gt; other than a grid'" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- a kind's sound where the grid meets a thing, or its rule on a
       thing while it has one of its own looks -->
  <xsl:template match="group/group/collisions/collision" mode="covers" priority="3">
    <xsl:choose>
      <!-- in a grid whose looks are its own, one rule by look every kind has alike -->
      <xsl:when test="count(../../.. | $kinded-grids) = count($kinded-grids)">
        <xsl:variable name="key"><xsl:call-template name="kind-rule-key" /></xsl:variable>
        <xsl:variable name="unlike">
          <xsl:for-each select="../../../group">
            <xsl:variable name="each"><xsl:call-template name="kind-rule-key"><xsl:with-param name="rule" select="collisions/collision[1]" /></xsl:call-template></xsl:variable>
            <xsl:if test="$each != $key or count(collisions/collision) != 1">x</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:if test="not(@sprite) or @edge or @class or not($things[@name = current()/@object]) or not(../../../sprite[@name = current()/@sprite]) or $unlike != ''">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a kind of a grid with looks of its own other than one rule on a thing by look, alike in every kind'" /></xsl:call-template>
        </xsl:if>
        <xsl:apply-templates select="*" mode="covers" />
      </xsl:when>
      <xsl:when test="@sprite and not(@edge or @class) and $things[@name = current()/@object] and ../../sprite[@name = current()/@sprite]">
        <xsl:apply-templates select="*" mode="covers" />
      </xsl:when>
      <xsl:when test="@edge or not(@object) or *[not(self::play)] or count(*) != 1 or not(../../../collisions/collision[@object = current()/@object])">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; in a grid group other than one sound where the grid meets that thing, or a rule on a thing by look'" /></xsl:call-template>
      </xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- a kind's looks that last a while, each a timer on it -->
  <xsl:template match="group/group/timers" mode="covers" priority="3">
    <xsl:for-each select="timer">
      <xsl:if test="not(@sprite) or @*[local-name() != 'sprite'] or not(after) or *[not(self::after or self::become)] or not(../../sprite[@name = current()/@sprite]) or count(become) != 1
          or not(../../sprite[@name = current()/become/@sprite]) or become/@*[local-name() != 'sprite'] or string(number(after)) = 'NaN'">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;timer&gt; in a grid group other than a look lasting a while'" /></xsl:call-template>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="group/group/rows | group/group/group | group/group/velocity/y | group/group/padding/y" mode="covers" priority="3">
    <xsl:if test="not(self::y and parent::velocity and count(../../.. | $loose-grids) = count($loose-grids))
        and not(self::rows and count(../.. | $ladder-grids) = count($ladder-grids) and not(* or @*) and floor(.) = number(.))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; in a grid group')" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="self::y/node()" mode="covers" />
  </xsl:template>
  <!-- each piece of a row so much lower than the one before it (Scaffold's
       planks), the grid's or a kind's own, in a grid of one row -->
  <xsl:template match="objects/group/slope | objects/group/group/slope" mode="covers" priority="3">
    <xsl:variable name="grid" select="ancestor::group[parent::objects][1]" />
    <xsl:if test="@* or * or string(number(.)) = 'NaN' or count($grid | $placed-grids) != count($placed-grids) or $grid/rows &gt; 1 or ../rows &gt; 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;slope&gt; other than a number, of a grid of one row'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a list of markers nothing draws -->
  <xsl:template match="state/objects/group[member][not(group)]/hidden" mode="covers" priority="3">
    <xsl:if test="@* or node() or ../animation or count(../sprite) != 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hidden /&gt; of a group other than of markers'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a kind's own columns, spacing across and way across: a lane -->
  <xsl:template match="group/group/columns | group/group/padding | group/group/velocity" mode="covers" priority="3">
    <xsl:if test="../rows or ../../rows &gt; 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; in a grid group of more than one row')" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="* | text()" mode="covers" />
  </xsl:template>
  <!-- a kind's look: a colour of the grid's rectangles, or a picture of its
       own or the grid's in a colour of its own -->
  <xsl:template match="group/group/sprite" mode="covers" priority="3">
    <xsl:if test="@*[local-name() != 'name'] or (@name and count(../sprite) = 1) or *[not(self::rectangle or self::bitmap)] or rectangle/*[not(self::color)] or (rectangle and not(../../sprite/rectangle))
        or bitmap/@*[local-name() != 'from'] or bitmap/*[not(self::color or self::scale)] or (bitmap and not(bitmap/@from or ../../sprite/bitmap))
        or (../sprite[2] and not(bitmap/@from))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;sprite&gt; in a grid group other than a colour or a picture'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- Covered: a line from a thing's middle to the middle of one of what
       another fires, by its number, on a screen that draws words; or to
       another thing's middle, as thick as it says -->
  <xsl:template match="state/objects/object/sprite/tether" mode="covers" priority="2">
    <xsl:variable name="piece" select="$fired[@name = substring-before(current()/@to, '.')]" />
    <xsl:variable name="number" select="number(substring-after(@to, '.'))" />
    <xsl:variable name="alone" select="not(../@* or count(../*) != 1 or ../../*[not(self::sprite or self::position)] or count(../../sprite) != 1)" />
    <xsl:variable name="between" select="$things[@name = current()/@to] and not(*[not(self::color or self::thickness)] or thickness[* or string(number(.)) = 'NaN'])" />
    <xsl:variable name="to-fired" select="$piece/most and $number &gt;= 1 and $number &lt;= number($piece/most) and not(*[not(self::color)]) and $texts" />
    <xsl:if test="not($things[@name = current()/@from]) or not($alone) or not($between or $to-fired)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;tether&gt; other than from a thing to another or to one of what is fired, by its number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="tether/@from | tether/@to" mode="covers" />
  <!-- Covered: a thing's heading, a number of degrees clockwise from
       straight up, its one picture turned that far -->
  <xsl:template match="object/heading | group[member]/heading | game/objects/group[group/member]/heading" mode="covers" priority="2">
    <xsl:if test="not(normalize-space(.) = '0' and ../position/*/@update = 'live') and ((@update = 'live' and (count(*) != 1 or @*[local-name() != 'update'])) or (not(@update) and (* or string(number(.)) = 'NaN')) or @update[. != 'live'] or ../sprite[not(bitmap/@from or drawing)] or (count(../sprite) &gt; 1 and ../sprite[not(@name)]) or (../animation and count(.. | $thrusters) != count($thrusters)))
        and not(count(.. | $swingers) = count($swingers) and not(@* or *) and string(number(.)) != 'NaN')">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;heading&gt; other than a number on a thing of one picture'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- and a member's own heading, its group's one picture turned that far -->
  <xsl:template match="member/heading" mode="covers" priority="2">
    <xsl:if test="* or string(number(.)) = 'NaN' or count(../../sprite) != 1 or not(../../sprite/bitmap/@from) or ../../animation or ../animation">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;heading&gt; of a member other than a number, its group of one picture'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- Covered: a member drawn in a colour of its own, and a key's action
       of its own -->
  <xsl:template match="member/sprite[not(@*) and count(*) = 1 and bitmap[not(@*) and count(*) = 1]/color[not(@*) and not(*)]][../../sprite/bitmap/@from]" mode="covers" priority="3" />
  <xsl:template match="member/actions" mode="covers" priority="2">
    <xsl:apply-templates select="*" mode="covers" />
  </xsl:template>
  <!-- Covered: words each at a place of their own, a group of them only
       shown (Touchdown's 5X, 2X, 3X) -->
  <xsl:template match="member/sprite[text]" mode="covers" priority="3">
    <xsl:if test="@* or count(*) != 1 or ../../*[not(self::member)] or ../../@*[local-name() != 'name'] or ../*[not(self::sprite or self::position)] or ../@*[local-name() != 'name']">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;sprite&gt; of a member'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*" mode="covers" />
  </xsl:template>
  <xsl:template match="member/variables | member/sprite" mode="covers" priority="2">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; of a member')" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="text[(number/following-sibling::content and not(*[1][self::content]) and not(count(*[not(self::size or self::color)]) = 2 and *[1][self::number]))
        or (not(content | number | choose) and not(parent::sprite/parent::group[rows]/row/sprite/text/content))] | text[not(@style)][not(parent::sprite/parent::row)][not(size and color)]
      | row/sprite/text[@style or count(content) != 1 or number] | style[not(size) and @name = //text/@style]" mode="covers" priority="2">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'a text other than a &lt;content&gt;, a &lt;number&gt; or the two in a style with a size'" /></xsl:call-template>
  </xsl:template>
  <!-- a row of words a step of its own below the one before -->
  <xsl:template match="row/padding" mode="covers" priority="2">
    <xsl:if test="@* or *[not(self::y)] or y/@* or y/* or string(number(y)) = 'NaN' or not(../sprite/text) or not(../@number) or string(number(../../padding/y)) = 'NaN' or ../../row[not(@number) or string(number(@number)) = 'NaN']">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;padding&gt; of a row other than the step above a row of words by number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- one font for every style that has words -->
  <xsl:template match="style/font" mode="covers" priority="2">
    <xsl:if test="@* or * or normalize-space(.) != $font-file or /game/styles/style[@name = //text/@style][not(font)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;font&gt; other than one for every style of words'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- A sound that loops: the played screen's music, played nowhere else,
       or one only played by actions of the played screen's held keys,
       sounding while any of them is held (Tank Duel's engines). -->
  <xsl:template match="sound/loop" mode="covers" priority="2">
    <xsl:variable name="plays" select="//play[@sound = current()/../@name]" />
    <xsl:variable name="held" select="$plays[parent::action[not(@name = $pressed/@name)][@name = $played/inputs//input/trigger/@action]]" />
    <!-- or one a rule plays and a <silence> stops (Scaffold's clatter) -->
    <xsl:if test="count(.. | $rule-looped) != count($rule-looped) and (@* or node() or (not($played/music/@sound = ../@name) or $plays) and not($plays and count($held) = count($plays) and not(//music/@sound = ../@name)))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;sound&gt; that loops other than the music of the played screen'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- The played screen's music: a sound that loops while it is on top. -->
  <xsl:template match="state/music" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'sound'] or node() or (count(.. | $played) = 1) != boolean(/game/sounds/sound[@name = current()/@sound]/loop)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;music&gt; other than a sound that loops on the played screen'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="sound/rest | part/rest" mode="covers" priority="2">
    <xsl:if test="@* or * or string(number(.)) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;rest&gt; other than a number of seconds'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="sound[*[not(self::note or self::volume or self::part or self::rest or self::loop or self::decay[preceding-sibling::*[1][self::volume]][not(@* or *)])] or (part and note) or part/@*[local-name() != 'wave'] or part/*[not(self::note or self::rest)] or (note | part/note)/@*[not(local-name() = 'pitch' or local-name() = 'to' or local-name() = 'wave')]
      or (@wave | part/@wave | (note | part/note)/@wave)[not(. = 'square' or . = 'triangle' or . = 'sine' or . = 'sawtooth' or . = 'noise')] or @*[not(local-name() = 'name' or local-name() = 'wave')]]" mode="covers" priority="2">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;sound&gt; other than notes of the usual waves'" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="keeps/keep" mode="covers" priority="2">
    <xsl:if test="not($ranked[@name = current()/@object]) and not($everything[@name = current()/@object][count(. | $things) != count($things)])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;keep&gt; of a thing that moves'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a computer's manner (prepare.xsl): taps paced, by the dice writer only -->
  <xsl:template match="state/computer/manner" mode="covers" priority="2">
    <xsl:if test="count(../.. | $dice-state) != 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;computer&gt; whose &lt;manner&gt; taps keys, other than for dice'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="computer[not(@seat)] | state[count(computer) &gt; 1]/computer" mode="covers" priority="2">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;computer&gt; other than one for a seat'" /></xsl:call-template>
  </xsl:template>
  <!-- a condition first doing something, then testing the ones it holds,
       and doing something else when none holds -->
  <xsl:template match="conditions//condition/first | conditions//condition/otherwise" mode="covers" priority="2">
    <xsl:variable name="tests" select="../*[self::any or self::remaining or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal]" />
    <xsl:if test="@* or not(../condition) or ../*[not(self::condition or self::first or self::otherwise)][count(. | $tests) != count($tests)] or count(../first) &gt; 1 or count(../otherwise) &gt; 1
        or (self::first and preceding-sibling::*[count(. | $tests) != count($tests)]) or (self::otherwise and following-sibling::*) or not(*)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; in &lt;condition&gt; other than what it does first, or when none it holds does')" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*" mode="covers" />
  </xsl:template>
  <xsl:template match="conditions/condition[first or otherwise or (condition and *[not(self::condition or self::any or self::remaining
      or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal)])]" mode="covers" priority="2">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'a state &lt;condition&gt; holding conditions'" /></xsl:call-template>
  </xsl:template>
  <!-- a key that swings a flipper while held, and plays a sound as it is pressed -->
  <xsl:template match="input[not(@on)][count(trigger) = 1][play][not(*[not(self::button or self::trigger or self::play)])]" mode="covers" priority="3">
    <xsl:variable name="object" select="$swingers[@name = current()/trigger/@object]" />
    <xsl:if test="not($object/actions/action[@name = current()/trigger/@action][count(*) = 1]/swing) or trigger/@*[not(local-name() = 'object' or local-name() = 'action')] or count(.. | $played/inputs) != count($played/inputs)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a key that triggers and does more, or on= a moment'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="play" mode="covers" />
  </xsl:template>
  <xsl:template match="input[trigger and *[not(self::button or self::trigger)]] | input[@on]" mode="covers" priority="2">
    <!-- a key of the played state held (its action every frame, what it
         adds by the time) or let go, one action of a thing -->
    <xsl:if test="not(@on = 'hold' or @on = 'release') or *[not(self::button or self::trigger)] or count(trigger) != 1 or count(.. | $played/inputs) != count($played/inputs)
        or (@button | button)[(starts-with(., 'pad') and not(starts-with(., 'pad1.') or starts-with(., 'pad2.'))) or starts-with(., 'mouse')] or not($things[@name = current()/trigger/@object])
        or (@on = 'hold' and $things[@name = current()/trigger/@object]/actions/action[@name = current()/trigger/@action]/*[not(self::inc or self::dec or self::set)])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a key that triggers and does more, or on= a moment'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="trigger/@from" mode="covers" />
  </xsl:template>
  <xsl:template match="input/@on" mode="covers" />
  <!-- The mouse, or pad 1's stick, across the window, steering a thing. -->
  <xsl:template match="input[@axis]" mode="covers" priority="3">
    <xsl:variable name="piece" select="$map-pieces[@name = current()/trigger/@object]" />
    <xsl:if test="* [not(self::trigger)] or count(trigger) != 1
        or ((@axis != 'mouse.x' and @axis != 'pad1.x') and not(@axis = 'mouse.y' and $piece))
        or not(($things | $piece)[@name = current()/trigger/@object]/actions/action[@name = current()/trigger/@action][count(*) = 1]/track[not(node())])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an axis other than mouse.x or pad1.x steering a thing by &lt;track /&gt;'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="centered[offset and *[not(self::offset)]] | centered[count(*[not(self::offset)]) &gt; 1] | centered[not(ancestor::*[sprite][1]/sprite/rectangle or ancestor::*[sprite][1]/sprite/text or ancestor::*[sprite][1]/sprite/bitmap or ancestor::*[sprite][1]/sprite/circle or ancestor::*[sprite][1]/sprite/drawing or ancestor::group[1][not(sprite) and rows]/row/sprite/text)]" mode="covers" priority="2">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;centered&gt; other than on a rectangle, a text or a picture, on the window or on a value'" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="group[not(member) and not(sprite/text or row/sprite/text)][(columns &gt; 1 and position/x//centered) or (rows &gt; 1 and position/y//centered)]" mode="covers" priority="3">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;centered&gt; across a block of more than one'" /></xsl:call-template>
  </xsl:template>

  <!-- A box pulled in from an object's picture's sides, each by a number,
       named or not. -->
  <xsl:template match="object/collisions/hitbox" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::all or self::horizontal or self::vertical or self::top or self::bottom or self::left or self::right)] or *[string(number(.)) = 'NaN'] or ../type">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hitbox&gt; other than one pulled in from the sides by numbers'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- A thing that poses (kinds.xsl): its first look and the pictures of its
       poses, each a picture flipped across or in colours of its own or not;
       each pose played once, a frame's own time and its own box. -->
  <xsl:template name="posing-covers">
    <xsl:if test="sprite[@*[local-name() != 'name'] or *[not(self::bitmap)] or count(bitmap) != 1 or bitmap[not(@from) or @*[local-name() != 'from'] or *[not(self::color[@char] or self::flip)]] or bitmap/flip[normalize-space(.) != 'horizontal']]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'looks of a thing that poses other than pictures, flipped across or in colours of their own'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="@* | *[not(self::sprite)]" mode="covers" />
  </xsl:template>
  <xsl:template name="pose-covers">
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::seconds or self::once or self::frame)] or once/node() or string(number(seconds)) = 'NaN'
        or frame[not(@sprite = ../../sprite/@name)] or frame/@*[local-name() != 'sprite'] or frame/*[not(self::seconds or self::hitbox)] or frame/seconds[string(number(.)) = 'NaN']
        or frame/hitbox[not(@name) or @*[local-name() != 'name'] or *[not(self::rectangle or self::position)] or rectangle/*[not(self::width or self::height)] or position/*[not(self::x or self::y)] or (rectangle | position)/*[string(number(.)) = 'NaN']]
        or frame/hitbox/@name = ../../collisions/hitbox/@name or frame/hitbox/@name = preceding-sibling::animation/frame/hitbox/@name or count(frame/hitbox) &gt; 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a pose other than pictures played once, a frame its own time and one box of its own'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- A rule on a touch with the one other thing of a class: by its box or
       the other's, by name; inside it, rules by its own look as it lands,
       and by its own box. -->
  <xsl:template match="object/collisions/collision[@by or @hitbox or collision][not(@edge)]" mode="covers" priority="3">
    <xsl:variable name="object" select="../.." />
    <xsl:variable name="others" select="$things[@class = current()/@class][generate-id() != generate-id($object)]" />
    <xsl:variable name="looks" select="$object/sprite/@name | $object/animation/@name" />
    <xsl:if test="@*[not(local-name() = 'class' or local-name() = 'by' or local-name() = 'hitbox')] or not(@class) or count($others) != 1 or count($object | $posing) != count($posing)
        or (@by and not($others//hitbox/@name = @by)) or (@hitbox and not($object//hitbox/@name = @hitbox)) or (collision and *[not(self::collision)])
        or collision[@*[not(local-name() = 'sprite' or local-name() = 'hitbox')] or not(@sprite = $looks) or collision or (@hitbox and not($object//hitbox/@name = @hitbox)) or @sprite = preceding-sibling::collision/@sprite]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; by a box other than with the one other thing of a class, inside it by its own looks'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*[not(self::collision)] | collision/*" mode="covers" />
  </xsl:template>
  <!-- a thing that poses taking one of its poses in its own action or rule -->
  <xsl:template match="object/actions/action/become[@sprite and not(@object or @from or node())] | object/collisions/collision//become[@sprite and not(@object or @from or node())]" mode="covers" priority="3">
    <xsl:if test="(count(ancestor::object[1] | $posing | $looping-looks) != count($posing | $looping-looks) or not(@sprite = ancestor::object[1]/animation/@name)) and not(@sprite = $timed-looks[count(.. | current()/ancestor::object[1]) = 1]/@name)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;become&gt; of itself other than a pose of a thing that poses'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a key's action only from one of the thing's looks -->
  <xsl:template match="input/trigger/@from" mode="covers" priority="2">
    <xsl:variable name="object" select="$things[@name = current()/../@object]" />
    <xsl:if test="(not($object/sprite[1]/@name = . or $object/animation/@name = .) or count($object | $posing) != count($posing)) and not(count($object | $posing) != count($posing) and $object/sprite[@name = current()])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'from= on the &lt;trigger&gt; of a key other than a look of a thing that poses'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a thing put a way by so much when it is met -->
  <xsl:template match="object/collisions/collision[not(@edge)]/move[@direction = 'up' or @direction = 'down' or @direction = 'left' or @direction = 'right']" mode="covers" priority="2">
    <xsl:apply-templates select="node()" mode="covers" />
  </xsl:template>

  <!-- A rule passed over while a class (or grid) is touched too. -->
  <!-- only while it shows that look of its own -->
  <xsl:template match="object/collisions/collision[not(@edge)][@object]/@sprite" mode="covers" priority="2">
    <xsl:if test="not(../../../sprite[@name = current()]) or not($things[@name = current()/../@object]) or ../../collision[@object = current()/../@object][2]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'sprite= on &lt;collision&gt; other than a look of its own, in its one rule on a thing'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- or with a kind of a stack's pieces, only while it shows one of its
       looks that go round -->
  <xsl:template match="object/collisions/collision[not(@edge)][@class][not(@object)]/@sprite" mode="covers" priority="2">
    <!-- or one of the round things on a table of flippers, while it shows a look of its own -->
    <xsl:if test="not($rollers[@class = current()/../@class] and ../../../sprite[@name = current()])
        and (count(../../.. | $looping-looks) != count($looping-looks) or not(../../../animation[@name = current()]) or not($stack-lists[@class = current()/../@class] | $stack-lists/group[@class = current()/../@class]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'sprite= on &lt;collision&gt; other than a look of its own, in its one rule on a thing'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object/collisions/collision[not(@edge)]/@unless" mode="covers" priority="2">
    <xsl:if test="not($grids[@class = current() or @name = current()] or $things[(@class | parent::group/@class) = current() or @name = current()])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('unless=', $quote, ., $quote, ', not a class of things or grids')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- A course's lines (kinds.xsl): each from a place to a place, all of
       one colour and thickness, its first scene's. -->
  <xsl:template match="scene/objects/object/sprite/line" mode="covers" priority="3">
    <xsl:variable name="first" select="$courses[@name = current()/../../@name]/sprite/line[1]" />
    <xsl:if test="not($first) or @* or *[not(self::from or self::to or self::color or self::thickness)] or (from | to)/*[not(self::x or self::y)] or (from | to)/*/*[string(number(.)) = 'NaN'] or (from | to)/*[string(number(.)) = 'NaN']
        or normalize-space(color) != normalize-space($first/color) or normalize-space(thickness) != normalize-space($first/thickness) or string(number(thickness)) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;line&gt; in &lt;sprite&gt; other than of a course, from a place to a place, of one colour and thickness'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- A picture of lines only drawn, met by nothing (Baseline's court):
       from a place to a place, one thickness, one colour or none -->
  <xsl:template match="state/objects/object/sprite/line" mode="covers" priority="3">
    <xsl:variable name="first" select="../line[1]" />
    <xsl:choose>
      <xsl:when test="count(../.. | $shaped) = count($shaped)"><xsl:call-template name="shape-line-covers" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="drawn-line-covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="drawn-line-covers">
    <xsl:variable name="first" select="../line[1]" />
    <xsl:if test="../../collisions or ../*[not(self::line)] or @* or *[not(self::from or self::to or self::thickness or self::color)] or (from | to)[@* or *[not(self::x or self::y)]] or (from | to)/*/* or (from | to)/*[string(number(.)) = 'NaN']
        or normalize-space(thickness) != normalize-space($first/thickness) or normalize-space(color) != normalize-space($first/color) or ../../position/*[string(number(.)) = 'NaN']">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;line&gt; in &lt;sprite&gt; other than of a course or of a picture only drawn, from a place to a place, of one colour and thickness'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- How high a thing is (Baseline's ball): where it starts, how fast it
       rises at first and falls, and how much it keeps when it lands, numbers
       or game numbers -->
  <xsl:template match="object/altitude" mode="covers" priority="2">
    <xsl:if test="@* or *[not(self::start or self::rise or self::fall or self::bounce)] or not(fall) or */* or */@*">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;altitude&gt; other than a start, a rise, a fall and a bounce, each a number'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*/text()" mode="covers" />
  </xsl:template>
  <!-- A pull (Touchdown's gravity): how much faster it goes each second,
       across and down, on a thing that moves -->
  <xsl:template match="object/acceleration" mode="covers" priority="2">
    <xsl:if test="@* or *[not(self::x or self::y)] or count(.. | $things) != count($things)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;acceleration&gt; other than of a thing'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*/node()" mode="covers" />
  </xsl:template>
  <!-- and its shadow, kept under it -->
  <xsl:template match="object/shadow" mode="covers" priority="2">
    <xsl:if test="node() or @*[local-name() != 'object'] or not($things[@name = current()/@object]/altitude) or not(../sprite/circle or ../sprite/rectangle)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;shadow&gt; other than a circle or rectangle under a thing with an altitude'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- How many people play, read; a number worked out each time it is
       read from others (update="live") -->
  <xsl:template match="value/people[not(node() or @*)]" mode="covers" priority="2" />
  <xsl:template match="object/variables/variable/@update[. = 'live']" mode="covers" priority="2" />
  <!-- Words chosen by a number (Baseline's LOVE, 15, 30, 40, AD): by a
       variable of a thing, words only -->
  <xsl:template match="text/choose" mode="covers" priority="2">
    <xsl:if test="@* or count(by) != 1 or by/* or *[not(self::by or self::word)] or word/* or word/@* or not(word)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;choose&gt; other than words by a number'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="by/text()" mode="covers" />
  </xsl:template>

  <!-- Touching by the lit pixels of a picture. -->
  <xsl:template match="collisions/type" mode="covers" priority="2">
    <xsl:if test="normalize-space(.) != 'pixel' or not(../../sprite/bitmap or count(../.. | $courses) = count($courses) or count(../.. | $shaped) = count($shaped) or count(../../member | $shaped) = count($shaped))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a collision &lt;type&gt; other than pixel on a picture'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- A grid's rows by number: a way across of their own; or, in a grid
       that marches, its pictures by the names of the grid's, and numbers
       of the grid's. -->
  <xsl:template match="row[number]" mode="covers" priority="2">
    <xsl:variable name="grid" select=".." />
    <xsl:if test="not(../parent::objects) or count(.. | $grids) != count($grids) or *[not(self::number or self::velocity or self::sprite or self::variables)] or velocity/*[not(self::x)] or velocity/x/*
        or ((sprite or variables) and count(.. | $marching) != count($marching))
        or sprite[@*[local-name() != 'name'] or *[not(self::bitmap)] or bitmap/@*[local-name() != 'from'] or bitmap/* or not($grid/sprite/@name = @name)]
        or (sprite and count(sprite) != count($grid/sprite))
        or variables/variable[* or @*[local-name() != 'name'] or not($grid/variables/variable/@name = @name) or string(number(.)) = 'NaN']">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;row&gt; by number other than a way across in a grid, or pictures and numbers of a grid that marches'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- A grid that marches (kinds.xsl): its pictures in turn, every so long,
       each step its sounds; its way across, the way it faces, and at the
       window's sides back, round and down, all together. -->
  <!-- a group of members in play: each its pictures in turn, round and round -->
  <xsl:template match="state/objects/group[member]/animation" mode="covers" priority="3">
    <xsl:if test="not(../member[count(. | $flapping) = count($flapping)]) or @* or *[not(self::seconds or self::frame)] or count(seconds) != 1 or seconds/@* or seconds/* or string(number(seconds)) = 'NaN'
        or frame/@*[local-name() != 'sprite'] or frame[not(../../sprite/@name = @sprite)] or frame/* or count(frame) &lt; 2">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;animation&gt; of a group of members other than its pictures in turn'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a grid whose cells are loose: its pictures in turn, all together -->
  <xsl:template match="group[collisions/collision/reset[not(@* or node())]]/animation" mode="covers" priority="3">
    <xsl:if test="count(.. | $loose-grids) != count($loose-grids) or @* or *[not(self::seconds or self::frame)] or count(seconds) != 1 or seconds/@* or seconds/* or string(number(seconds)) = 'NaN'
        or frame/@*[local-name() != 'sprite'] or frame[not(../../sprite/@name = @sprite)] or frame/* or count(frame) &lt; 2">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;animation&gt; of a grid of loose cells other than its pictures in turn'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a grid that shimmers: its pictures in turn, each as long; rows odd or
       even the same pictures from another one -->
  <xsl:template match="group[rows][not(group or member)][animation[not(stepped)]][not(collisions/collision)]/animation | group/row[even or odd]/animation" mode="covers" priority="3">
    <xsl:variable name="grid" select="ancestor::group[1]" />
    <xsl:variable name="mine" select="frame" />
    <xsl:if test="count($grid | $shimmering) != count($shimmering) or @* or *[not(self::seconds or self::frame)] or count(seconds) != 1 or seconds/@* or seconds/* or string(number(seconds)) = 'NaN'
        or frame/@*[local-name() != 'sprite'] or frame/* or count(frame) &lt; 2 or frame[not($grid/sprite/@name = @sprite)]
        or (parent::row and (number(seconds) != number($grid/animation/seconds) or count(frame) != count($grid/animation/frame) or $grid/animation/frame[not(@sprite = $mine/@sprite)]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;animation&gt; of a still grid other than its pictures in turn, odd or even rows the same from another'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="group/row[even or odd]" mode="covers" priority="3">
    <xsl:if test="count(.. | $shimmering) != count($shimmering) or @* or *[not(self::even or self::odd or self::animation)] or count(even | odd) != 1 or (even | odd)/node() or (even | odd)/@* or count(animation) != 1 or count(../row) != 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;row&gt; by odd or even other than the start of a still grid, its pictures'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="animation" mode="covers" />
  </xsl:template>
  <xsl:template match="group/animation" mode="covers" priority="2">
    <xsl:if test="count(.. | $marching) != count($marching) or @* or *[not(self::seconds or self::stepped or self::frame)] or count(seconds) != 1 or seconds/@*[not(local-name() = 'update' and . = 'live')]
        or stepped/node() or frame/@*[local-name() != 'sprite'] or frame[not(../../sprite/@name = @sprite)] or frame/*[not(self::play)] or (frame/play and frame[count(play) != 1]) or frame/play/@*[local-name() != 'sound']">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;animation&gt; of a grid other than its pictures in turn as it marches, a sound a step or none'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="seconds/node()" mode="covers" />
  </xsl:template>
  <xsl:template match="group/velocity | group/facing | group/collisions/lockstep" mode="covers" priority="2">
    <xsl:if test="(count(ancestor::group[1] | $marching) != count($marching) and not(self::velocity and count(.. | $loose-grids) = count($loose-grids))) or (self::velocity and *[not(self::x)] and count(.. | $loose-grids) != count($loose-grids)) or (self::facing and not(. = 'up' or . = 'down' or . = 'left' or . = 'right')) or (self::lockstep and node())">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; in a group other than a grid that marches')" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="self::velocity/*" mode="covers" />
  </xsl:template>
  <xsl:template match="group/collisions/collision[@edge = 'horizontal'][bounce]" mode="covers" priority="3">
    <xsl:if test="(count(ancestor::group[1] | $loose-grids) = count($loose-grids) and (@*[local-name() != 'edge'] or count(*) != 1)) or (count(ancestor::group[1] | $loose-grids) != count($loose-grids) and count(ancestor::group[1] | $marching) != count($marching)) or @*[local-name() != 'edge'] or *[1][not(self::bounce[not(@* or node())])] or *[position() &gt; 1][not(self::move[@direction = 'down'])]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; at the sides of a grid that marches, other than a bounce and moves down'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="move/node()" mode="covers" />
  </xsl:template>
  <!-- Timers of a grid's cells, each its own, every so often. -->
  <xsl:template match="group/timers" mode="covers" priority="2">
    <xsl:if test="count(.. | $grids) != count($grids) or timer[@* or not(every) or *[not(self::every or self::fire or self::spawn or self::play)]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;timers&gt; in a group other than every so often of a grid'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="timer/*" mode="covers" />
  </xsl:template>

  <!-- The look a thing shows, in a state's condition. -->
  <xsl:template match="conditions/condition/@sprite | conditions/condition/condition/@sprite" mode="covers" priority="2">
    <xsl:variable name="looked" select="$everything[@name = current()/../@object]" />
    <xsl:if test="not($looked/sprite[@name = current()]) or ../@variable or ../@class or ../@distance or ../@total or ../*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'sprite= on &lt;condition&gt; other than a look of a thing'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- No more than so many of a grid's cells left, the grid by name or class. -->
  <xsl:template match="condition/remaining" mode="covers" priority="2">
    <xsl:if test="(not($grids[@name = current()/../@object] or $grids[@class = current()/../@class]) and not(($drift-sizes[@name = current()/../@object] or $drift-sizes[@class = current()/../@class]) and normalize-space(.) = '0') and not(($chain-lists | $squads | $crowds | $swarms)[@class = current()/../@class] and normalize-space(.) = '0') and not($member-lists[@name = current()/../@object] and normalize-space(.) = '0') and not($dying[@name = current()/../@object] and normalize-space(.) = '0') and not($fired[@name = current()/../@object] and normalize-space(.) = '0'))
        or (../@class and ../@object) or string(number(.)) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;remaining&gt; other than of a grid'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- A grid's cells, any of them (highest, lowest) or how many (count). -->
  <!-- on=: a test of the game's own, by itself, its turn marked as it starts
       or ends; or, testing nothing, on="start" in the first scene, which
       the others are from: what a scene does as it starts. -->
  <xsl:template match="conditions/condition/@on" mode="covers" priority="2">
    <xsl:variable name="condition" select=".." />
    <xsl:variable name="own" select="count($condition | $played/conditions/condition) = count($played/conditions/condition)
      and $condition/*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining]
      and not($condition/condition or $condition//*[@who = 'self' or @who = 'others'])" />
    <xsl:variable name="starting" select=". = 'start' and $condition/../.. = $scenes[1]
      and not($condition/@class or $condition/@object or $condition/@who or $condition/@variable or $condition/@total or $condition/@distance or $condition/@sprite)
      and not($condition/*[self::condition or self::first or self::any or self::sees or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining])
      and not($scenes[position() &gt; 1][not(@from)]) and not($scenes[position() &gt; 1]/conditions/condition[@on])" />
    <xsl:if test="not($own) and not($starting)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('on=', $quote, ., $quote, ' on a &lt;condition&gt; holding conditions, naming self or others, or testing nothing outside the first scene')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="conditions//condition/@total" mode="covers" priority="2">
    <xsl:variable name="list" select="$map-lists[@class = current()/../@class]" />
    <xsl:if test="$list">
      <!-- of a map's list: any, every, how many, or a number of theirs added up; a plain list how many -->
      <xsl:if test="(. != 'count' and count($list | $record-lists) != count($record-lists)) or ../@object or not(. = 'highest' or . = 'lowest' or . = 'count' or . = 'sum') or (. = 'count') = boolean(../@variable)
          or (. != 'count' and not($list/variables/variable[@name = current()/../@variable])) or ((. = 'highest' or . = 'lowest') and ../*[self::equal or self::unequal])">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('total=', $quote, ., $quote, ' on a list of a map other than the highest, lowest or sum of a number of its own, or how many')" /></xsl:call-template>
      </xsl:if>
    </xsl:if>
    <xsl:if test="not($list) and not(. = 'lowest' and ../@distance and ../@class = $drift-sizes/@class) and not(. = 'count' and $fired[@name = current()/../@object] and not(../@variable or ../@class))
        and not(. = 'count' and ($things[@name = current()/../@object] or $scene-squads[@name = current()/../@object]) and not(../@variable or ../@class)) and (not($grids[@class = current()/../@class]) or ../@object or not(. = 'highest' or . = 'lowest' or . = 'count') or (. = 'count' and ../@variable) or (. != 'count' and not(../@variable = 'x' or ../@variable = 'y'))
        or ../*[self::equal or self::unequal])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('total=', $quote, ., $quote, ' other than the highest, lowest or count of a grid', $quote, 's cells')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- Scenes: of the state that is played, each from= the one before it
       (or from none, when none takes a piece), its ways leading to the
       next, naming the first's numbers; the first takes the pieces. -->
  <xsl:template match="state/scenes" mode="covers" priority="2">
    <xsl:choose>
      <xsl:when test="count(.. | $played) != 1">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;scenes&gt; in a &lt;state&gt; that is not played'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="@* | * | text()" mode="covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="scenes/scene" mode="covers" priority="2">
    <xsl:variable name="before" select="preceding-sibling::scene[1]" />
    <xsl:variable name="named" select="variables/variable/@name" />
    <xsl:if test="($before and objects/*[not(self::map or self::group[@name = $squads/@name or @name = $parts/@name] or self::object[not(* or @*[local-name() != 'name'])][@name = $scene-looked/@name]
        or self::object[@name = $scene-things/@name] or self::object[@from = $scene-lists/@name])]) or ($before and (@from or $taken or $taken-squads or $scene-maps) and string(@from) != string($before/@name) and string(@from) != string($scenes[1]/@name)) or (not($before) and @from)
        or variables/variable[not(@name = $scene-numbers/@name)] or (not(@from) and $scene-numbers[not(@name = $named)])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;scene&gt; other than one from= the one before it, naming the numbers of the first or taking them from= it, the first with the objects'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="@* | * | text()" mode="covers" />
  </xsl:template>
  <!-- a scene's timers, each named, every so often, each the same often in
       every scene, which has it or takes it from= -->
  <xsl:template match="scene/timers" mode="covers" priority="2">
    <!-- a swarm's scene sending it in, once, as it starts (swarms.xsl) -->
    <xsl:for-each select="timer[after][follow][../../objects/group[count(. | $swarms) = count($swarms)]]">
      <xsl:if test="@* or after/@* or after/* or string(number(after)) = 'NaN' or *[not(self::after or self::follow)] or count(../timer[after]) != 1">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;timer&gt; of the scene of a swarm other than sending it in'" /></xsl:call-template>
      </xsl:if>
      <xsl:apply-templates select="follow" mode="covers" />
    </xsl:for-each>
    <xsl:for-each select="timer[not(after and follow and ../../objects/group[count(. | $swarms) = count($swarms)])]">
      <xsl:variable name="named" select="@name" />
      <xsl:variable name="missing">
        <xsl:for-each select="$scenes">
          <xsl:variable name="id"><xsl:call-template name="scene-timer-id"><xsl:with-param name="scene" select="." /><xsl:with-param name="named" select="$named" /></xsl:call-template></xsl:variable>
          <xsl:if test="$id = ''">x</xsl:if>
        </xsl:for-each>
      </xsl:variable>
      <xsl:if test="not(@name) or @*[local-name() != 'name'] or not(every) or every/@* or count(every) != 1 or after or $missing != ''
          or normalize-space(every) != normalize-space($scene-timers[@name = $named]/every) or every/*">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;timer&gt; of a scene other than one named, every so often, in every scene'" /></xsl:call-template>
      </xsl:if>
      <xsl:apply-templates select="*[not(self::every)]" mode="covers" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="scene/ways/way" mode="covers" priority="2">
    <xsl:if test="string(@scene) != string(../../following-sibling::scene[1]/@name) and string(@scene) != string(../../@name)
        and not(not(../../following-sibling::scene) and string(@scene) = string($scenes[1]/@name))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;way&gt; to a scene other than the next, round from the last to the first, or itself again'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="scene/variables/variable[*]" mode="covers" priority="2">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'a number of a scene other than a plain one'" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="scene/objects/object" mode="covers" priority="2">
    <xsl:variable name="first" select="$scene-things[@name = current()/@name]" />
    <xsl:choose>
      <!-- the first scene's own thing, as any thing of the played state -->
      <xsl:when test="count(. | $scene-things) = count($scene-things)"><xsl:apply-templates select="@* | * | text()" mode="covers" /></xsl:when>
      <!-- a later scene's place for it, or its own lines for a course -->
      <xsl:when test="$first">
        <xsl:if test="@*[local-name() != 'name'] or (count($first | $courses) = count($courses) and (*[not(self::sprite)] or sprite/*[not(self::line)] or sprite/line[normalize-space(color) != normalize-space($first/sprite/line[1]/color) or normalize-space(thickness) != normalize-space($first/sprite/line[1]/thickness)]))
            or (count($first | $courses) != count($courses) and (*[not(self::position)] or position/*/*))">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'an object of a scene other than a piece it takes as it is, a place for a thing of the first, or a course its own lines'" /></xsl:call-template>
        </xsl:if>
      </xsl:when>
      <!-- one of a piece's list: its place, maybe its own size -->
      <xsl:when test="@from = $scene-lists/@name and not(@name = $pieces/@name)">
        <xsl:if test="@*[not(local-name() = 'name' or local-name() = 'from')] or *[not(self::position or self::sprite)] or position/*/* or sprite/*[not(self::rectangle)] or sprite/rectangle/*[not(self::width or self::height)] or sprite[not(rectangle)] or count(sprite/*) &gt; 1 or (sprite and not($scene-lists[@name = current()/@from]/sprite/rectangle))">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'one of a piece a scene takes by from= other than at a place, maybe its own size'" /></xsl:call-template>
        </xsl:if>
      </xsl:when>
      <xsl:when test="* or @*[local-name() != 'name'] or not($pieces[@name = current()/@name])">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'an object of a scene other than a piece it takes as it is'" /></xsl:call-template>
      </xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- the rows of a map of cells, each scene its own -->
  <xsl:template match="scene/objects/map" mode="covers" priority="2">
    <xsl:if test="*[not(self::row)] or not(row) or @*[local-name() != 'name'] or not($scene-maps[@name = current()/@name])
        or $scene-maps[not(@name = current()/../map/@name)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;map&gt; of a scene other than the rows of a map of cells, every scene giving each'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- A piece: one a scene takes, or one that is fired. -->
  <xsl:template match="game/objects/object" mode="covers" priority="2">
    <xsl:choose>
      <!-- one the scenes take by from=, many times: a list of plain shapes -->
      <xsl:when test="count(. | $scene-lists) = count($scene-lists)">
        <xsl:if test="count(. | $taken | $fired) = count($taken | $fired) or @*[not(local-name() = 'name' or local-name() = 'class')] or not(@class) or *[not(self::sprite or self::collisions)] or collisions/node()[normalize-space(.) != ''] or collisions/* or count(sprite/*) != 1 or not(sprite/circle or sprite/rectangle) or sprite/*/*[not(self::radius or self::width or self::height or self::color)]">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'a piece the scenes take by from= other than a plain shape of a class'" /></xsl:call-template>
        </xsl:if>
      </xsl:when>
      <xsl:when test="count(. | $taken | $fired) != count($taken | $fired) or (count(. | $taken) = count($taken) and count(. | $fired) = count($fired))">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a piece other than one the scenes take or one that is fired'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="@* | * | text()" mode="covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- Covered: a squad, its members each at a place, moving with one way,
       facing one way, its rules at the edges and on meeting what is fired,
       its timers every so often; each scene taking it, giving it a picture
       and a way of its own. -->
  <xsl:template match="game/objects/group" mode="covers" priority="3">
    <xsl:choose>
      <!-- a grid every scene takes as it is -->
      <xsl:when test="count(. | $taken-grids) = count($taken-grids)"><xsl:apply-templates select="@* | * | text()" mode="covers" /></xsl:when>
      <xsl:when test="count(. | $squads) != count($squads)">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a group piece other than one of members every scene takes, or a grid'" /></xsl:call-template>
      </xsl:when>
      <!-- in parts: bare members, each part ready or waiting in a scene -->
      <xsl:when test="count(. | $parted-squads) = count($parted-squads) and (*[not(self::sprite or self::velocity or self::position or self::heading or self::collisions or self::timers or self::group)]
          or count(sprite) != 1 or not(sprite/bitmap/@from) or sprite/@* or sprite/*[not(self::bitmap)] or sprite/bitmap/node()
          or group[@*[local-name() != 'name'] or *[not(self::member)] or member[@* or node()]] or $scenes[not(objects/group/@name = current()/@name)])">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a squad in parts other than bare members, one picture, a place, a way, a heading, rules and timers'" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="count(. | $parted-squads) = count($parted-squads)"><xsl:apply-templates select="@* | *[not(self::sprite or self::group or self::position)] | position/*/node()" mode="covers" /></xsl:when>
      <!-- in lanes: all waiting, each lane a place, a facing, rules at the
           edges, timers and bare members -->
      <xsl:when test="group and (*[not(self::sprite or self::velocity or self::position or self::facing or self::collisions or self::timers or self::waiting or self::group)]
          or not(waiting) or waiting/node() or count(sprite) != 1 or not(sprite/bitmap/@from) or sprite/@* or sprite/*[not(self::bitmap)] or sprite/bitmap/node()
          or group[@*[local-name() != 'name'] or *[not(self::position or self::facing or self::collisions or self::timers or self::member)] or not(member) or member[@* or node()] or collisions/collision[not(@edge)]]
          or $scenes[not(objects/group/@name = current()/@name)])">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a squad in lanes other than waiting members, one picture, a way, a facing, rules and timers, each lane its place, facing, edges and timers'" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="group"><xsl:apply-templates select="@* | *[not(self::sprite or self::waiting or self::group or self::position)] | group/*[not(self::member or self::position)] | position/*/node() | group/position/*/node()" mode="covers" /></xsl:when>
      <xsl:when test="*[not(self::sprite or self::velocity or self::facing or self::collisions or self::timers or self::member)] or count(sprite) != 1 or not(sprite/bitmap/@from) or sprite/@* or sprite/*[not(self::bitmap)] or sprite/bitmap/node()
          or member[@* or *[not(self::position)]] or $scenes[not(objects/group/@name = current()/@name)]">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a squad other than members at places, one picture, a way, a facing, rules and timers'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="@* | *[not(self::sprite)]" mode="covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- a lane's: at an edge, round again, or gone and another let in;
       a facing; timers every so often -->
  <xsl:template match="game/objects/group[member or group/member]/group/collisions" mode="covers" priority="4">
    <xsl:for-each select="collision">
      <xsl:if test="@*[local-name() != 'edge'] or not(@edge = 'left' or @edge = 'right' or @edge = 'top' or @edge = 'bottom' or @edge = 'horizontal')
          or (wrap and *[not(self::wrap)]) or *[not(self::wrap or self::die or self::reveal or self::play or self::inc)] or count(die) &gt; 1
          or reveal[not(@object = $lanes/@name)]">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a lane other than at an edge, wrapping round or dying and letting one into a lane'" /></xsl:call-template>
      </xsl:if>
      <xsl:apply-templates select="play | inc" mode="covers" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="game/objects/group[member or group/member]/group/facing" mode="covers" priority="4">
    <xsl:if test="not(. = 'up' or . = 'down' or . = 'left' or . = 'right')">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;facing&gt; of a lane other than a plain one'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="game/objects/group[member or group/member]/group/timers" mode="covers" priority="4">
    <xsl:if test="timer[@* or not(every) or *[not(self::every or self::fire or self::play)]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;timers&gt; of a lane other than every so often'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="timer/*" mode="covers" />
  </xsl:template>
  <xsl:template match="game/objects/group[member or group/member]/velocity | game/objects/group[member or group/member]/facing" mode="covers" priority="3">
    <xsl:if test="(self::velocity and (@* or *[not(self::x or self::y)])) or (self::facing and not(. = 'up' or . = 'down' or . = 'left' or . = 'right'))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('a &lt;', local-name(), '&gt; of a squad other than a plain one')" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="self::velocity/*" mode="covers" />
  </xsl:template>
  <xsl:template match="game/objects/group[member or group/member]/collisions/collision[not(@edge)]" mode="covers" priority="3">
    <xsl:variable name="parted" select="count(../.. | $parted-squads) = count($parted-squads)" />
    <xsl:if test="count(@*) != 1 or not($fired[@name = current()/@object] or $fired[@class = current()/@class] or ($parted and $grids[@class = current()/@class]))
        or *[not(self::inc or self::play or self::die or self::spawn or (self::reset[not(@* or node())] and $parted))] or count(die) &gt; 1">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a squad on a touch other than of what is fired, scoring, sounding, dying and spawning'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*[not(self::die or self::reset)]" mode="covers" />
  </xsl:template>
  <!-- a squad in parts at an edge: scoring, sounding, started again -->
  <xsl:template match="game/objects/group[group/member]/collisions/collision[@edge]" mode="covers" priority="3">
    <xsl:if test="count(../.. | $parted-squads) != count($parted-squads) or @*[local-name() != 'edge'] or not(@edge = 'left' or @edge = 'right' or @edge = 'top' or @edge = 'bottom')
        or *[not(self::inc or self::play or self::reset[not(@* or node())])]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a squad in parts at an edge other than scoring, sounding and starting again'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*[not(self::reset)]" mode="covers" />
  </xsl:template>
  <xsl:template match="game/objects/group[member or group/member]/timers" mode="covers" priority="3">
    <xsl:if test="timer[@* or not(every) or *[not(self::every or self::fire or self::play or self::chase)]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;timers&gt; of a squad other than every so often'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="timer/*" mode="covers" />
  </xsl:template>
  <!-- Covered: a scene's own group of members (kinds.xsl), each at a
       place and with a way of its own; its pictures, by look or in turn;
       a way and a facing; rules at the edges and on meeting what is fired,
       by its looks too; timers every so often. -->
  <xsl:template match="scenes/scene/objects/group[member]" mode="covers" priority="4">
    <xsl:choose>
      <xsl:when test="count(. | $scene-squads) != count($scene-squads) or @*[not(local-name() = 'name' or local-name() = 'class')]
          or *[not(self::sprite or self::animation or self::velocity or self::facing or self::collisions or self::timers or self::member)]
          or sprite[@*[local-name() != 'name'] or *[not(self::bitmap)] or count(bitmap) != 1 or bitmap[node() or @*[local-name() != 'from']]] or (count(sprite) &gt; 1 and sprite[not(@name)])
          or member[@* or *[not(self::position or self::velocity)]] or member/*/*[not(self::x or self::y)]">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a group of a scene other than members at places and ways, its pictures, a way, a facing, rules and timers'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="*[not(self::sprite)] | member/*/*/node()" mode="covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="scenes/scene/objects/group[member]/member" mode="covers" priority="4" />
  <xsl:template match="scenes/scene/objects/group[member]/animation" mode="covers" priority="4">
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::seconds or self::frame)] or count(seconds) != 1 or seconds/@* or frame[@*[local-name() != 'sprite'] or node()] or frame[not(../../sprite/@name = @sprite)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;animation&gt; of a group of a scene other than its pictures in turn'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="seconds/node()" mode="covers" />
  </xsl:template>
  <xsl:template match="scenes/scene/objects/group[member]/velocity | scenes/scene/objects/group[member]/facing" mode="covers" priority="4">
    <xsl:if test="(self::velocity and (@* or *[not(self::x or self::y)])) or (self::facing and not(. = 'up' or . = 'down' or . = 'left' or . = 'right'))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('a &lt;', local-name(), '&gt; of a group of a scene other than a plain one')" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="self::velocity/*/node()" mode="covers" />
  </xsl:template>
  <xsl:template match="scenes/scene/objects/group[member]/collisions/collision[@edge]" mode="covers" priority="4">
    <xsl:if test="not(@edge = 'horizontal' or @edge = 'vertical' or @edge = 'all') or @*[local-name() != 'edge'] or count(*) != 1 or not(bounce[not(@* or node())])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; at the edges of a group of a scene other than a bounce'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="scenes/scene/objects/group[member]/collisions/collision[not(@edge)]" mode="covers" priority="4">
    <xsl:variable name="by-look" select="collision[@sprite]" />
    <xsl:if test="(@class and not(@class = $runners/@class and not(@*[local-name() != 'class']) and not(*[not(self::inc[@who = 'other'] or self::play or self::despawn[not(@* or node())][not(following-sibling::*)])])))
        or (not(@class) and (@*[local-name() != 'object'] or not($fired[@name = current()/@object]) or (collision and *[not(self::collision)])
        or (*|collision/*)[not(self::collision or self::inc or self::play or self::die or self::spawn or self::become)] or collision[@*[local-name() != 'sprite'] or not(../../../sprite/@name = @sprite) or collision]
        or count(die) &gt; 1))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a group of a scene on a touch other than of what is fired, scoring, sounding, dying, spawning and by its looks'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*[not(self::die or self::collision or self::despawn)] | collision/*[not(self::die)]" mode="covers" />
  </xsl:template>
  <xsl:template match="scenes/scene/objects/group[member]/timers" mode="covers" priority="4">
    <xsl:if test="timer[@* or not(every) or *[not(self::every or self::fire or self::play or self::reverse)]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;timers&gt; of a group of a scene other than every so often'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="timer/*" mode="covers" />
  </xsl:template>
  <!-- what a scene gives a squad: a picture, a way; a part of a squad in
       parts, ready or waiting -->
  <xsl:template match="scene/objects/group" mode="covers" priority="2">
    <xsl:if test="$parts[@name = current()/@name] and (@*[local-name() != 'name'] or *[not(self::waiting or self::ready)] or count(*) != 1 or */node() or */@*)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a part of a squad in a scene other than ready or waiting'" /></xsl:call-template>
    </xsl:if>
    <xsl:if test="not($parts[@name = current()/@name]) and ($taken-grids[@name = current()/@name] and (@*[local-name() != 'name'] or node())) or not($parts[@name = current()/@name] or $taken-grids[@name = current()/@name]) and (not($squads[@name = current()/@name]) or @*[local-name() != 'name'] or *[not(self::sprite or self::velocity)] or count(sprite) &gt; 1
        or sprite[@* or *[not(self::bitmap)] or count(bitmap) != 1] or sprite/bitmap[node() or @*[local-name() != 'from'] or not(@from = /game/pictures/bitmap/@name)]
        or velocity[@* or *[not(self::x or self::y)]])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;group&gt; of a scene other than a squad it takes, with a picture and a way of its own, or a grid as it is'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="velocity/*/node()" mode="covers" />
  </xsl:template>

  <!-- Timers of the state that is played, every so often; of another, one
       after a while that ends with leaving it. -->
  <xsl:template match="state/timers" mode="covers" priority="2">
    <xsl:if test="count(.. | $played) != 1 and (count(timer) != 1 or timer[not(after or every) or not(*[last()][self::pop] or (after and ../../conditions//pop))])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;timers&gt; in a &lt;state&gt; that is not played, other than one after a while that pops it'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*" mode="covers" />
  </xsl:template>
  <xsl:template match="state/timers/timer" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'name'] or not(every or after) or (every and after) or *[not(self::every or self::after)][not(self::play or self::inc or self::dec or self::set or self::reveal or self::despawn or self::pop or self::push or self::trigger or self::spawn[@into] or self::reset[@object] or self::become[@object])]
        or after[* or string(number(.)) = 'NaN']">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;timer&gt; of a state other than every so often, or once after a while'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*[not(self::after)]" mode="covers" />
  </xsl:template>
  <!-- A path a thing flies round and round: a speed, then legs each so
       far across and down, nothing done on the way. -->
  <xsl:template match="game/paths" mode="covers" priority="2">
    <xsl:for-each select="path[count(. | $swarm-paths) = count($swarm-paths)]"><xsl:call-template name="swarm-path-covers" /></xsl:for-each>
    <xsl:for-each select="path[count(. | $chase-paths) = count($chase-paths)]"><xsl:call-template name="chase-path-covers" /></xsl:for-each>
    <xsl:for-each select="path[count(. | $swarm-paths | $chase-paths) != count($swarm-paths | $chase-paths)]">
      <xsl:if test="@*[local-name() != 'name'] or *[not(self::speed or self::step)] or not(speed) or speed/* or step[*[not(self::x or self::y)] or count(*) != 2 or */*]
          or not(//timer/follow/@path = @name)">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;path&gt; other than a speed and legs, nothing done on the way'" /></xsl:call-template>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="object/timers/timer[every]/follow" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'path'] or node() or not(/game/paths/path[@name = current()/@path]) or not(ancestor::object[1]/heading)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;follow&gt; other than of a path by a thing with a heading'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- A wheel's grip on a thing with a heading: its speed across the way it points halved in so long. -->
  <xsl:template match="object/grip" mode="covers" priority="2">
    <xsl:if test="@* or * or not(../heading)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;grip&gt; other than a number on a thing with a heading'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- Timers: a thing's, every so often; or an object's of the played
       screen, named, once after a while, its time left read by its name
       (fuel.level). -->
  <xsl:template match="object/timers/timer" mode="covers" priority="2">
    <xsl:choose>
      <!-- of what is fired: each one's own, once -->
      <xsl:when test="after and count(../.. | $fired) = count($fired)">
        <xsl:if test="@* or every or after/@* or after/* or count(../timer) != 1 or *[not(self::after)][not(self::chase or self::play or self::despawn[not(@* or node())][count(../*) = 2])]">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;timer&gt; of what is fired other than once after a while, its own'" /></xsl:call-template>
        </xsl:if>
        <xsl:apply-templates select="*[not(self::after)]" mode="covers" />
      </xsl:when>
      <xsl:when test="after">
        <xsl:if test="@*[local-name() != 'name'] or not(@name or *[2][self::set][substring-before(@variable, '.') = current()/../../@name] or *[2][self::despawn]) or every or after/@* or *[not(self::after)][not(self::trigger or self::play or self::inc or self::dec or self::set or self::despawn[not(@* or node())][count(../*) = 2])]
            or count(ancestor::state[1] | $played) != 1 or count(../timer) != 1">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;timer&gt; once after a while other than one of its own, named, of an object of the played screen'" /></xsl:call-template>
        </xsl:if>
        <xsl:apply-templates select="after/node() | *[not(self::after)]" mode="covers" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:if test="@*[not(local-name() = 'name' or local-name() = 'sprite' and (. = ../../../sprite/@name or . = ../../../animation/@name))] or not(every) or *[not(self::every)][not(self::fire or self::spawn or self::reverse or self::play or self::inc or self::dec or self::set or self::aim or self::chase or self::follow or self::die[not(following-sibling::*)] or self::become[@object = ancestor::object[1]/@name] or self::trigger[not(@object)] or self::hunt[hop] or self::shift)] or count(../.. | $things) != count($things)
            or (follow and count(*) != 2)">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;timer&gt; other than every so often of a thing'" /></xsl:call-template>
        </xsl:if>
        <xsl:apply-templates select="*" mode="covers" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- hunting by hops: the diagonal hop that lands nearest, its hops the
       thing's own (hop.xsl) -->
  <xsl:template match="object/timers/timer/hunt[hop]" mode="covers" priority="2">
    <xsl:variable name="mine" select="ancestor::object[1]/actions/action/hop" />
    <xsl:if test="@*[local-name() != 'object'] or not($things[@name = current()/@object]) or count(*) != 1 or hop/@* or hop/*[not(self::x or self::y or self::seconds or self::arc)] or not(hop/x and hop/y and hop/seconds)
        or count(ancestor::object[1] | $fliers) != count($fliers) or $mine[normalize-space(seconds) != normalize-space(current()/hop/seconds) or normalize-space(arc) != normalize-space(current()/hop/arc)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hunt&gt; other than by hops on the diagonals, as the thing hops'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- drawn the other way round after a hop the other way -->
  <xsl:template match="object/mirror" mode="covers" priority="2">
    <xsl:if test="@* or * or not(normalize-space(.) = 'left' or normalize-space(.) = 'right') or count(.. | $fliers) != count($fliers) or ../actions/action/hop[not(x)] or not(../sprite/bitmap)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;mirror&gt; other than of a thing that hops on the diagonals'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- An animation: of what is fired, its pictures round and round, each as
       long; or once through, each as long as it says, then what it does
       last of all, ending taken away. -->
  <xsl:template match="object/animation" mode="covers" priority="2">
    <xsl:choose>
      <xsl:when test="count(.. | $posing) = count($posing)"><xsl:call-template name="pose-covers" /></xsl:when>
      <xsl:when test="count(. | $timed-looks) = count($timed-looks)"><xsl:call-template name="timed-look-covers" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="animation-covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- a look shown a while, once, then another, and what it does then:
       numbers and sounds -->
  <xsl:template name="timed-look-covers">
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::seconds or self::once or self::frame or self::then)] or frame/@*[local-name() != 'sprite'] or frame/* or not(../sprite[@name = current()/frame/@sprite]) or once/node()
        or then/@*[local-name() != 'sprite'] or not(../sprite[@name = current()/then/@sprite]) or then/*[not(self::set or self::inc or self::dec or self::play or self::silence)] or string(number(seconds)) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;animation&gt; shown once a while other than one picture, then another and numbers and sounds'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="then/*" mode="covers" />
  </xsl:template>
  <xsl:template name="animation-covers">
    <xsl:variable name="on-screen" select="count(.. | $screen-animated) = count($screen-animated)" />
    <xsl:if test="(count(.. | $fired) != count($fired) and count(.. | $flapping) != count($flapping) and (not($on-screen) or (once and then))) or *[not(self::seconds or self::frame or self::once or self::then)] or frame/@*[local-name() != 'sprite'] or not(seconds)
        or frame/*[not(self::seconds)] or (not(once) and (frame/* or then)) or (once and not($on-screen) and not(then/*[last()][self::despawn])) or frame/seconds[string(number(.)) = 'NaN'] or string(number(seconds)) = 'NaN' or once/node()">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;animation&gt; other than of what is fired or shown on a screen that is not played, each picture as long, or once through then taken away or kept on its last'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="seconds | then/*" mode="covers" />
  </xsl:template>
  <!-- A grid whose cells all start out of play, each let in by a <reveal>
       in the order they are laid out. -->
  <xsl:template match="objects/group[not(member)]/waiting" mode="covers" priority="2">
    <xsl:if test="@* or node() or count(.. | $revealed-grids) != count($revealed-grids) or ..//die">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;waiting /&gt; of a grid other than one revealed a cell at a time'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- A thing that starts out of play, waiting for a <reveal>. -->
  <xsl:template match="object/waiting" mode="covers" priority="2">
    <xsl:if test="@* or node() or count(.. | $things) != count($things)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;waiting /&gt; of other than a thing'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- update="live": where a picture on a screen that is not played is
       drawn follows a thing's x or y; or a thing, or what is fired, is
       steered, worked out anew every frame. -->
  <xsl:template match="object/position/x/@update | object/position/y/@update" mode="covers" priority="2">
    <xsl:variable name="named" select="normalize-space(..)" />
    <xsl:if test=". != 'live' or (count(../../.. | $fired) != count($fired) and count(../../.. | $things) != count($things) and (../* or count(../../.. | $screen-animated) != count($screen-animated)
        or not(($things | $chase-heroes)[@name = substring-before($named, '.')] and substring-after($named, '.') = local-name(current()/..))))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('update= on &lt;', local-name(..), '&gt; other than a picture on a screen that is not played at a thing', $quote, 's place')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object/facing" mode="covers" priority="2">
    <xsl:if test="not(. = 'up' or . = 'down' or . = 'left' or . = 'right')">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;facing&gt; other than up, down, left or right'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object/most" mode="covers" priority="2">
    <xsl:if test="count(.. | $fired) != count($fired) or string(number(.)) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;most&gt; other than a number of what is fired'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- Maps of cells (cells.xsl). -->
  <!-- covered: a map of cells in the played state, or one whose rows each
       scene gives, each piece one cell picked by its letter; or a map of
       ground (kinds.xsl, $ground-maps) -->
  <xsl:template match="state/objects/map | game/objects/map" mode="covers" priority="2">
    <xsl:choose>
      <xsl:when test="count(. | $ground-maps) = count($ground-maps)">
        <xsl:if test="@*[local-name() != 'name'] or *[not(self::tile or self::position or self::row or self::group)] or count(row) = 0 or ../../../objects[count(map) &gt; 1]
            or group/collisions[node()][not(../velocity)] or group/surface[@* or *[not(self::drag or self::grip)] or count(*) != 2]
            or group/timers/timer[@* or not(every) or count(*) != 2 or not(reverse[not(@* or node())])] or group[velocity or timers][surface or not(velocity)]">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;map&gt; of ground other than tiles of a colour each, a surface with a drag and a grip or a wall, or pieces moving together'" /></xsl:call-template>
        </xsl:if>
        <xsl:apply-templates select="group/collisions/collision | group/velocity/*/node()" mode="covers" />
      </xsl:when>
      <!-- a stack: lists of pictures or boxes, each its own size in the
           middle of its tile, of looks (a named animation one of them), kinds
           by letter, and rules on things that may ask its look -->
      <xsl:when test="count(. | $stacks) = count($stacks)">
        <xsl:variable name="looks" select="group/sprite/@name | group/animation/@name" />
        <xsl:if test="@*[local-name() != 'name'] or *[not(self::tile or self::position or self::row or self::group)] or count(row) = 0 or ../../../objects[count(map) &gt; 1] or ancestor::scene
            or group[@*[not(local-name() = 'name' or local-name() = 'char' or local-name() = 'class')] or *[not(self::sprite or self::animation or self::collisions or self::hidden or self::group)] or not(@char or group)]
            or group/group[node() or not(@char) or string-length(@char) != 1 or @*[not(local-name() = 'name' or local-name() = 'char' or local-name() = 'class')]]
            or group[string-length(@char) &gt; 1] or group/sprite[@*[local-name() != 'name'] or count(*) != 1 or not(bitmap[@from and not(node() or @*[local-name() != 'from'])] or rectangle[not(@* or *[not(self::width or self::height or self::color)])])]
            or group[count(sprite) &gt; 1][sprite[not(@name)]] or group/hidden[node() or @*] or group[hidden][sprite/bitmap or count(sprite) &gt; 1 or animation]
            or group/animation[not(@name) or @*[local-name() != 'name'] or *[not(self::seconds or self::frame)] or count(seconds) != 1 or string(number(seconds)) = 'NaN' or frame[@*[local-name() != 'sprite'] or node()] or frame[not(../../sprite/@name = @sprite)]]
            or group/collisions/*[not(self::type or self::solid or self::collision)] or group/collisions/type[normalize-space(.) != 'pixel'] or group/collisions/solid[node() or @*[local-name() != 'char'] or string-length(@char) != 1]
            or group/collisions[solid and not(type)] or group/collisions[type][../sprite[not(bitmap)]]
            or group//collision[@*[not(local-name() = 'object' or local-name() = 'class' or local-name() = 'sprite')] or (@object and @class) or (@sprite and not(@sprite = $looks)) or bounce or knock or collision[@object or @class]]
            or group/collisions/collision[not(@object or @class)] or group/collisions/collision/@object[not(. = $things/@name)] or group/collisions/collision/@class[not(. = $things/@class)]">
          <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;map&gt; of pieces other than lists of pictures or boxes, their looks, kinds by letter and rules on things'" /></xsl:call-template>
        </xsl:if>
        <xsl:apply-templates select="group//collision/*[not(self::collision)]" mode="covers" />
      </xsl:when>
      <xsl:when test="not(cells) or cells/node() or cells/@* or count(. | $cell-maps) != count($cell-maps) or *[not(self::tile or self::position or self::cells or self::row or self::columns or self::rows or self::group or self::object)]
          or (count(. | $scene-maps) = count($scene-maps) and (row or columns or rows)) or (count(. | $scene-maps) != count($scene-maps) and boolean(row) = boolean(columns and rows))
          or (columns and rows and (columns/* or rows/* or string(number(columns)) = 'NaN' or string(number(rows)) = 'NaN'))
          or object[not(@char) or string-length(@char) != 1] or group[not(@char) or string-length(@char) != 1][count(group) != 1 or group/node() or group/@*[local-name() != 'name'] or @char][not(chain/@object = @name and group)]">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;map&gt; other than one of cells in the played state or one each scene gives the rows of, its pieces each one cell picked by a letter'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="@* | tile | position | group | object" mode="covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="map/@name | map/group/@char | map/object/@char | map/object/@between | chain/@object" mode="covers" />
  <!-- a list with no letter, only ever spawned: a bare group of it to spawn by name -->
  <xsl:template match="map/group/group[not(node())]" mode="covers" priority="2" />
  <xsl:template match="map/group | map/object | map/tile | tile/width | tile/height | map/position | map/group/sprite | map/object/sprite | map/group/collisions | map/object/collisions | map/object/actions | map/group/actions | map/group/variables" mode="covers" priority="2">
    <xsl:apply-templates select="@* | * | text()" mode="covers" />
  </xsl:template>
  <!-- a piece's look: a rectangle or a circle of one colour -->
  <xsl:template match="map/group[count(sprite) != 1][not(sprite[2]) or sprite[not(@name) or not(rectangle or circle or text[@style and count(*) = 1 and content])]]
      | map/object[count(sprite) != 1]
      | map/*/sprite[not(rectangle or circle or text[@style and count(*) = 1 and number[count(*) = 1 and self]] or text[@style and count(*) = 1 and content][../../sprite[2]] or bitmap[@from and not(node())][parent::sprite/parent::object])
          or count(*) != 1 or @*[local-name() != 'name' or count(../../sprite) = 1]]" mode="covers" priority="3">
    <xsl:call-template name="gap"><xsl:with-param name="what" select="'a piece of a map other than a rectangle or a circle, or the looks of a list other than rectangles alike but for their colour'" /></xsl:call-template>
  </xsl:template>
  <!-- a list of looks each a rectangle, a circle or words in a style
       (Minefield's squares), drawn by its look; a piece a picture -->
  <xsl:template match="map/group[sprite[2]]/sprite/text[@style and count(*) = 1 and content] | map/object/sprite/bitmap[@from and not(node())]" mode="covers" priority="2" />
  <!-- a list never drawn: Minefield's mines -->
  <xsl:template match="map/group/hidden[not(node() or @*)]" mode="covers" priority="2" />
  <!-- or its own number in a style: Doubles' tiles -->
  <xsl:template match="map/group/sprite/text[@style and count(*) = 1 and number[count(*) = 1 and self[not(* or @*)]]][count(../../sprite) = 1]" mode="covers" priority="2" />
  <xsl:template match="map/*/sprite/circle | circle/radius | circle/color" mode="covers" priority="2">
    <xsl:apply-templates select="@* | * | text()" mode="covers" />
  </xsl:template>
  <xsl:template match="map/object/facing" mode="covers" priority="3">
    <xsl:if test="not(. = 'up' or . = 'down' or . = 'left' or . = 'right')">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;facing&gt; other than up, down, left or right'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a chain: the links of a list of the map behind a piece that goes -->
  <xsl:template match="map/object/chain" mode="covers" priority="2">
    <xsl:if test="node() or @*[local-name() != 'object'] or not(../../group[@name = current()/@object]) or count(.. | $goers) != count($goers)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;chain&gt; other than of a list of its map, on a piece that goes'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- a rule of a map's pieces moving together: a list's (tables.xsl) -->
  <xsl:template match="map[not(cells or room)]/group[velocity]/collisions/collision" mode="covers" priority="4">
    <xsl:if test="@*[not(local-name() = 'class' or local-name() = 'object')] or (@class and @object) or knock or bounce
        or not(($things | $member-lists | $fired[current()/die])[(@class | parent::group/@class) = current()/@class or @name = current()/@object])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a list other than on things or lists by class or name, dying only where it does nothing to them'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*" mode="covers" />
  </xsl:template>
  <!-- a rule on stepping into a cell: a piece that goes meeting a class of
       the map, or a list met by one that goes -->
  <xsl:template match="map/*/collisions/collision" mode="covers" priority="3">
    <xsl:variable name="owner" select="../.." />
    <xsl:variable name="classes" select="$owner/../*[self::group or self::object]/@class" />
    <xsl:choose>
      <!-- a list slid, meeting its own class: merged (slide.xsl) -->
      <xsl:when test="count($owner | $slid) = count($slid) and @class = $owner/@class and *[1][self::merge] and not(@*[local-name() != 'class'])">
        <xsl:apply-templates select="*" mode="covers" />
      </xsl:when>
      <xsl:when test="@*[local-name() != 'class'] or not(@class) or (count($owner | $steppers) = count($steppers) and not($classes = @class))
          or (count($owner | $steppers) != count($steppers) and not($steppers/@class = @class))">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; on a map other than by the class of what is stepped into, or of what steps'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="*" mode="covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- A list of chains (chains.xsl): every piece of it can lead a chain of
       its own kind, its kinds each a letter of circles, the heads (the
       kind a trigger names) looking every way the rest do. -->
  <xsl:template match="map/group[chain/@object = @name][group]" mode="covers" priority="3">
    <xsl:variable name="heads" select="group[@name = //trigger/@object]" />
    <xsl:if test="count($heads) != 1 or group[not(@char) or string-length(@char) != 1] or *[not(self::chain or self::collisions or self::actions or self::group)]
        or @*[not(local-name() = 'name' or local-name() = 'class')] or chain/node() or chain/@*[local-name() != 'object']
        or group[*[not(self::sprite)] or @*[not(local-name() = 'name' or local-name() = 'char')]] or group/sprite[not(@name) or @*[local-name() != 'name'] or count(*) != 1 or not(circle)]
        or group/sprite/circle/*[not(self::radius or self::color)] or group/sprite[not(@name = $heads/sprite/@name)] or $states//*[@object = current()/group[count(. | $heads) != 1]/@name]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('a list of chains other than one whose kinds are each a letter of circles, its heads', $quote, ' looks every look of the rest')" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="collisions/collision | actions/action | group/sprite/circle/radius/node()" mode="covers" />
  </xsl:template>
  <!-- its rules: on stepping into a piece of the map or off it, by the
       piece's class or the edge, the side and its look; or on what is
       fired touching it, by its look -->
  <xsl:template match="map/group[chain/@object = @name]/collisions//collision" mode="covers" priority="5">
    <xsl:variable name="list" select="ancestor::group[1]" />
    <xsl:variable name="rule" select="ancestor-or-self::collision" />
    <xsl:variable name="shot" select="boolean($rule/@class = $fired/@class)" />
    <xsl:variable name="spawned" select="spawn/@object" />
    <xsl:if test="@*[not(local-name() = 'class' or local-name() = 'edge' or local-name() = 'side' or local-name() = 'sprite')]
        or (@class and not(@class = $list/../group/@class or @class = $fired/@class)) or (@sprite and not($list/group/sprite/@name = @sprite))
        or (@side and not(contains('|top|bottom|left|right|horizontal|vertical|', concat('|', @side, '|'))))
        or (@edge and not(contains('|top|bottom|left|right|horizontal|vertical|all|', concat('|', @edge, '|'))))
        or count($rule/@class) &gt; 1 or count($rule/@edge) &gt; 1 or ($rule/@class and $rule/@edge) or count($rule/@side) &gt; 1 or count($rule/@sprite) &gt; 1
        or (collision and *[not(self::collision)]) or (*[not(self::collision)] and not($rule/@class or $rule/@edge)) or ($shot and $rule/@side)
        or ($shot and *[not(self::collision or self::inc or self::play or self::split or self::despawn or self::spawn)])
        or (not($shot) and *[not(self::collision or self::trigger or self::through or self::become or self::hop)])
        or trigger[@*[local-name() != 'action'] or node() or not($list/actions/action/@name = @action)] or through[@* or node()] or split[@* or node()] or despawn[@* or node()]
        or become[@*[local-name() != 'sprite'] or node() or not($list/group/sprite/@name = @sprite)] or play[@*[local-name() != 'sound'] or *]
        or hop[@*[local-name() != 'direction'] or node() or not(@direction = 'up' or @direction = 'down' or @direction = 'left' or @direction = 'right')]
        or spawn[@*[local-name() != 'object'] or node()] or ($spawned and not($list/../group[not(chain)]/@name = $spawned))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a list of chains other than on stepping into a piece or off the map, by class, edge, side and look, or on what is fired by look'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="collision | inc" mode="covers" />
  </xsl:template>
  <!-- its actions: off on its way, turned round, a cell that way -->
  <xsl:template match="map/group[chain/@object = @name]/actions/action" mode="covers" priority="5">
    <xsl:if test="@*[local-name() != 'name'] or *[not(self::go or self::reverse or self::hop)] or reverse[@* or node()] or count(go) &gt; 1 or go[*]
        or (go | hop)[@*[local-name() != 'direction'] or not(@direction = 'up' or @direction = 'down' or @direction = 'left' or @direction = 'right')] or hop[node()]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an &lt;action&gt; of a list of chains other than to go, turn round and hop'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="go/node()" mode="covers" />
  </xsl:template>
  <!-- a list's rule on what is fired touching one of it, by its looks -->
  <xsl:template match="map/group[not(chain)]/collisions/collision[collision]" mode="covers" priority="4">
    <xsl:variable name="list" select=".." />
    <xsl:if test="@*[local-name() != 'class'] or not(@class = $fired/@class) or *[not(self::collision)] or collision[@*[local-name() != 'sprite'] or not(@sprite = $list/../sprite/@name) or @sprite = preceding-sibling::collision/@sprite]
        or collision/*[not(self::become or self::despawn or self::inc or self::play)] or collision/become[@*[local-name() != 'sprite'] or node() or not(@sprite = $list/../sprite/@name)]
        or collision/despawn[@* or node()] or collision/play[@*[local-name() != 'sound'] or *]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;collision&gt; of a list of a map on what is fired other than by its looks'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="collision/inc" mode="covers" />
  </xsl:template>
  <!-- a thing held back by a list of a map: put back the way it came -->
  <xsl:template match="object/collisions/collision[@class][not(@edge)]/stick[not(@* or node())]" mode="covers">
    <xsl:if test="not($map-lists[@class = current()/../@class]) or ../@*[local-name() != 'class'] or ../*[2] or count(ancestor::object[1] | $things) != count($things)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;stick&gt; on a touch other than alone, of a thing on a list of a map'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="map/object/actions/action" mode="covers" priority="2">
    <xsl:if test="(go and (*[not(self::go)] or count(go) != 1)) or (hop and (count(hop) != 1 or *[1][not(self::hop)])) or (track and count(*) != 1)
        or (trigger[@class] and *[1][not(self::trigger)]) or not(go or hop or track or trigger[@class])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an action of a piece of a map other than one &lt;go&gt;, a &lt;hop&gt; and what follows it, a &lt;track /&gt;, or a &lt;trigger&gt; of what is in its cell and what follows it'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="@* | *" mode="covers" />
  </xsl:template>
  <!-- an action of a list, its verbs and tests done to one of it -->
  <xsl:template match="map/group/actions/action" mode="covers" priority="2">
    <xsl:if test="count(. | $map-lists/actions/action) != count($map-lists/actions/action) or condition[@*[local-name() != 'variable'] or not(@variable) or condition or any]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'an action of a list of a map other than verbs and tests of its own numbers'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="@* | *" mode="covers" />
  </xsl:template>
  <xsl:template match="map/group/actions/action/condition" mode="covers" priority="2">
    <xsl:apply-templates select="*" mode="covers" />
  </xsl:template>

  <!-- Things on a table (tables.xsl): a circle of a radius and a colour on
       an object or a list; a member of a list in its own colour, or a
       rectangle of its own size; the cloth's drag and a mass, each a number
       or a game number. -->
  <xsl:template match="sprite/circle | circle/radius | circle/color" mode="covers">
    <xsl:choose>
      <xsl:when test="self::circle and not(../parent::object or ../parent::group[count(. | $member-lists) = count($member-lists)])">
        <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;circle&gt; other than on an object or a list'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="@* | * | text()" mode="covers" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="member/sprite[not(@*) and count(*) = 1][../../sprite]
      [circle[not(@*) and count(*) = 1 and color] or rectangle[not(@*) and not(*[not(self::width or self::height or self::color)])]]" mode="covers" priority="3">
    <xsl:choose>
      <xsl:when test="count(../.. | $member-lists) = count($member-lists)"><xsl:apply-templates select="*/*" mode="covers" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;sprite&gt; of a member'" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object/drag | object/mass | group[member]/drag | group[member]/mass" mode="covers">
    <xsl:if test="@* or * or not(string(number(.)) != 'NaN' or /game/variables/variable[@name = normalize-space(current())])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;', local-name(), '&gt; other than a number or a game number')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- Inputs beside the states: keys that fill the screen with the game, or
       put it back in a window (program.xsl). -->
  <xsl:template match="game/states/inputs" mode="covers">
    <xsl:if test="@* or input[@* or *[not(self::button or self::fullscreen)] or not(fullscreen) or button[contains(., '.')]]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'&lt;inputs&gt; in &lt;states&gt; other than keys to &lt;fullscreen /&gt;'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- The parts covered: the game, its window and numbers, its states of
       objects and groups (rectangles, blocks of them and texts), their
       rules, actions and keys, the seats and the computer's, the screens on
       the stack, the sounds and what is kept. -->
  <xsl:template mode="covers" match="
      game | game/window | window/width | window/height | window/scale | window/framerate | window/background | game/objects
      | state/scenes | scenes/scene | scene/ways | scene/variables | scene/objects | scene/conditions
      | object/timers | timer/every | animation/seconds | bitmap/color | style/scale
      | game/variables | variables/variable | game/styles | styles/style | style/size | style/color
      | game/keeps | game/sounds | sounds/sound | sound/note
      | game/states | states/objects | states/state | state/objects | state/inputs | state/shows | shows/show
      | state/conditions | conditions/condition | state/computer | computer/condition | condition/condition
      | objects/object | objects/group | group/member
      | object/sprite | object/position | object/velocity | object/collisions | object/variables | object/actions
      | group/sprite | group/position | group/collisions | group/actions | group/variables
      | group/columns | group/rows | group/padding | padding/x | padding/y | group/group | group/row | row/sprite
      | sound/volume | sound/decay | sound/part | part/note | text/color | x/right | x/left | y/top | y/bottom | right/offset | left/offset | top/offset | bottom/offset
      | member/position | member/velocity
      | sprite/rectangle | rectangle/width | rectangle/height | rectangle/color
      | sprite/text | text/content | text/number | text/size
      | game/pictures | pictures/bitmap | bitmap/row | bitmap/scale | sprite/bitmap
      | position/x | position/y | velocity/x | velocity/y
      | collisions/collision | collision/any | collision/condition | condition/any | any/condition | any/any
      | condition/atleast | condition/atmost | condition/above | condition/below | condition/equal | condition/unequal
      | actions/action | inputs/input | inputs/seat | seat/input | input/button
      | add | subtract | multiply | divide | sign | sine | cosine | ceiling | round | negate | smallest | largest | value
      | clamp | clamp/atleast | clamp/atmost | floor | value/compare | compare/value | compare/atleast | compare/atmost | compare/above | compare/below | compare/equal | compare/unequal
      | random | random/min | random/max | centered | centered/offset
      | value/window | x/window | y/window | width/window | height/window | min/window | max/window
      | atleast/window | atmost/window | above/window | below/window | equal/window | unequal/window
      | window/right | window/bottom | window/x | window/y | window/x/center | window/y/center">
    <xsl:apply-templates select="@* | * | text()" mode="covers" />
  </xsl:template>
  <xsl:template mode="covers" match="
      game/@*[namespace-uri() != ''] | window/@name | variable/@name | state/@name | style/@name | sound/@name | note/@pitch
      | object/@name | object/@piece | group/@name | member/@name | group/@class | object/@class | sprite/@name | text/@style
      | action/@name | collision/@edge | collision/@class | collision/@object | input/@button | seat/@number | computer/@seat
      | row/@number | part/@wave | bitmap/@name | bitmap/@from | note/@to | note/@wave | sound/@wave
      | show/@object | show/@state | condition/@object | condition/@class | condition/@variable
      | scene/@name | scene/@from | condition/@name | color/@char | bitmap/@style" />

  <!-- A name in a value must be one the program has: a number, a
       variable of the game, an object's variable (one drawn at random only
       where it starts), a thing's x, y, velocity.x, velocity.y, width or
       height, or a text's own width or height. -->
  <xsl:template mode="covers" match="text()[normalize-space(.) != ''][parent::width or parent::height or parent::x or parent::y
      or parent::value or parent::min or parent::max or parent::variable or parent::move or parent::bounce or parent::deflect
      or parent::offset or parent::number or parent::set or parent::inc or parent::atleast or parent::atmost or parent::above
      or parent::below or parent::equal or parent::unequal or parent::every or parent::after or parent::seconds or parent::go or parent::radius or parent::start[parent::altitude] or parent::fall or parent::bounce[parent::altitude] or parent::by or parent::letter]">
    <xsl:variable name="text" select="normalize-space(.)" />
    <xsl:variable name="first" select="substring-before($text, '.')" />
    <xsl:variable name="rest" select="substring-after($text, '.')" />
    <xsl:variable name="owner" select="$everything[@name = $first]" />
    <xsl:variable name="variable" select="($owner/variables/variable | $owner/parent::group/variables/variable)[@name = $rest]" />
    <xsl:variable name="here" select="ancestor::*[self::object or self::member or self::group][1]" />
    <xsl:variable name="random-here" select="$variable//random and ($here = $owner or $here/member = $owner) and (ancestor::position or ancestor::velocity or ancestor::variable)" />
    <xsl:if test="not(string(number($text)) != 'NaN'
        or /game/variables/variable[@name = $text]
        or (ancestor::set[@group] and $text = concat(ancestor::set/@group, '.1.1.', ancestor::set/@variable))
        or $scene-numbers[@name = $text]
        or $room-numbers[@name = $text]
        or ($ranked[@name = $first]/variables/variable[@name = substring-after($rest, '.')] and number(substring-before($rest, '.')) &gt;= 1 and number(substring-before($rest, '.')) &lt;= count($ranked[@name = $first]/member))
        or ($school-kinds[@name = $first] and (substring-after($rest, '.') = 'x' or substring-after($rest, '.') = 'y') and number(substring-before($rest, '.')) &gt;= 1 and number(substring-before($rest, '.')) &lt;= count($school-kinds[@name = $first]/member))
        or ($ranked[@name = $first]/variables/variable[@name = $rest] and ancestor::group[1][@name = $first] and ancestor::text)
        or $owner/timers/timer[after][@name = $rest]
        or ($dice-state and ($dice-groups | $judges | $cups | $dice-players/member)/@name = $first)
        or ($variable and (not($variable//random) or $random-here or $written[. = $text]))
        or ($owner and count($owner | $things) = count($things) and ($rest = 'x' or $rest = 'y' or $rest = 'velocity.x' or $rest = 'velocity.y' or $rest = 'width' or $rest = 'height'))
        or ($owner/heading and $rest = 'heading')
        or ($chase-heroes[@name = $first] and ($rest = 'x' or $rest = 'y'))
        or ($owner/light and $rest = 'light')
        or ($owner and count($owner | $texts) = count($texts) and ($rest = 'width' or $rest = 'height') and generate-id($here) = generate-id($owner) and ancestor::position)
        or ($owner and count($owner | $texts) = count($texts) and ($rest = 'width' or $rest = 'height') and ancestor::position and count($here | $things) != count($things)
          and $owner/following-sibling::*[generate-id() = generate-id($here)] and $owner/position/*[right or left or centered]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('the name ', $quote, $text, $quote)" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template mode="covers" match="text()[normalize-space(.) != ''][parent::content or parent::size or parent::color or parent::note or parent::columns or parent::rows or parent::volume
      or parent::row[parent::bitmap] or parent::scale or parent::type or parent::number[parent::row] or parent::background or parent::most
      or parent::variable[ancestor::scene]]" />

  <!-- <self> names one of the object's own variables, or a grid cell's. -->
  <xsl:template mode="covers" match="self">
    <xsl:variable name="self" select="ancestor::*[self::object or self::member or self::group[count(. | $grids | $map-lists) = count($grids | $map-lists)]][1]" />
    <!-- or, on a swarm's path or in its rules, one of its rows' numbers or where it is -->
    <xsl:variable name="swarmed" select="(ancestor::path[count(. | $swarm-paths) = count($swarm-paths)] or ancestor::group[count(. | $swarms) = count($swarms)])
        and ($swarm-rows/variables/variable/@name = normalize-space(.) or normalize-space(.) = 'x' or normalize-space(.) = 'y')" />
    <!-- or a thing's place, size, or heading worked out live -->
    <xsl:variable name="placed" select="(count($self | $things) = count($things) and $self/self::object and (normalize-space(.) = 'x' or normalize-space(.) = 'y' or normalize-space(.) = 'width' or normalize-space(.) = 'height' or (normalize-space(.) = 'heading' and $self/heading/@update = 'live')))
        or (count($self | $fallers) = count($fallers) and (normalize-space(.) = 'velocity.x' or normalize-space(.) = 'velocity.y'))" />
    <xsl:if test="not($swarmed) and not($placed) and not(($self/variables/variable | $self/parent::group/variables/variable | $self/group/variables/variable)[@name = normalize-space(current())])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;self&gt;', normalize-space(.), '&lt;/self&gt;')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- A button: a key, or a pad's in a seat 1 or 2 or named for its pad;
       not the mouse. -->
  <xsl:template mode="covers" match="input/button/text() | input/@button" priority="2">
    <xsl:variable name="button"><xsl:call-template name="button-of"><xsl:with-param name="button" select="(self::text()/.. | self::*)[1] | self::text()/.." /></xsl:call-template></xsl:variable>
    <xsl:variable name="padded" select="starts-with($button, 'pad1.') or starts-with($button, 'pad2.')" />
    <xsl:if test="(starts-with($button, 'mouse') and not(($button = 'mouse.left' or $button = 'mouse.right') and ancestor::input[1][not(trigger) or trigger/@action = $hoppers/actions/action/@name]))
        or (starts-with($button, 'pad') and not($padded))
        or translate($button, concat($lower, $digits, '.'), '') != ''">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('the button ', $quote, $button, $quote)" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
