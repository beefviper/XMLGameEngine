<?xml version="1.0" encoding="UTF-8"?>
<!-- objects.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The game's objects, a record each with the file's names, and a group a list of
     its members' records; one that holds groups is the list of all of theirs. One
     that is put back, or whose start is worked out
     from its own numbers, has a function that starts it (resetBall). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/objects | objects/object | objects/group | object/@name | group/@name | member/@name" mode="knows" />
  <xsl:template match="group/member" mode="knows" />
  <xsl:template match="sprite[not(preceding-sibling::sprite)] | sprite/rectangle | rectangle/width | rectangle/height" mode="knows" />
  <xsl:template match="member[../sprite]/sprite" mode="knows" priority="2">unknown</xsl:template>
  <xsl:template match="sprite[@name][preceding-sibling::sprite] | sprite/@name" mode="knows" />
  <xsl:template match="position | position/x | position/y | velocity | velocity/x | velocity/y" mode="knows" />
  <!-- which way it looks, where nothing turns it -->
  <xsl:template match="object/altitude[not(../heading)] | object/shadow[@object] | altitude/start | altitude/rise | altitude/fall | altitude/bounce" mode="knows" />
  <xsl:template match="shadow/@object" mode="knows"><xsl:if test="not($objects[@name = current()])">of what is not there</xsl:if></xsl:template>
  <xsl:template match="object/facing | group/facing" mode="knows">
    <xsl:if test="../actions/action/move and ../maze">of a thing that a key moves and that walks a map</xsl:if>
  </xsl:template>
  <!-- which way it is turned, in degrees clockwise from up -->
  <xsl:template match="object/heading | group/heading" mode="knows">
    <xsl:choose>
      <xsl:when test="../sprite[not(bitmap or animation[frame/bitmap])]">of what is not a &lt;bitmap&gt;</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object/variables | object/variables/variable | group/member/variables | group/member/variables/variable | group/variables | group/variables/variable" mode="knows" />
  <xsl:template match="object/hidden | group/hidden | member/hidden | object/waiting | group/waiting | member/waiting | object/ready" mode="knows" />
  <xsl:template match="object/@name[. = ../preceding::*[(self::object or self::group or self::member) and ancestor::objects]/@name]" mode="knows" priority="2">that another has already</xsl:template>

  <!-- A group laid out in columns and rows, each cell the same. -->
  <xsl:template match="group/columns[not(*)] | group/rows[not(*)] | group/padding | padding/x | padding/y" mode="knows" />
  <xsl:template match="group[columns or rows]/member" mode="knows" priority="3">laid out in columns and rows</xsl:template>

  <xsl:template match="group[columns or rows]/variables/variable[not(@update = 'live')][* or string(number(.)) = 'NaN' and not(normalize-space(.) = /game/variables/variable[not(@update = 'live')]/@name)]" mode="knows" priority="3">worked out, of a thing laid out in columns and rows</xsl:template>

  <!-- So many of one kind, all alike (../words/prepare.xsl). -->
  <xsl:template match="group/places | places/place | place/position | place/velocity | place/position/x | place/position/y | place/velocity/x | place/velocity/y" mode="knows" />
  <xsl:template match="group/@many | group/@looks | object/@looks | group/@letters" mode="knows" />

  <!-- Rows of it that go each at a speed of its own. -->
  <xsl:template match="group[rows]/row[velocity or variables or padding][not(*[not(self::number or self::odd or self::even or self::velocity or self::variables or self::padding[y][not(x)])])] | row[@number or number]/padding | row/variables | row/variables/variable | row/@number | row/number | row/odd | row/even" mode="knows" />

  <!-- Rows that look each their own way, as prepare.xsl has made them: every row, or
       the odd and the even. -->
  <xsl:template match="group[rows]/row[sprite][not(*[not(self::odd or self::even or self::sprite)])]" mode="knows">
    <xsl:if test="count(sprite) != count(../sprite) or string(sprite/*/width) != string(../sprite/*/width) or string(sprite/*/height) != string(../sprite/*/height)">of another size</xsl:if>
  </xsl:template>

  <!-- That only one scene has. -->
  <xsl:template match="objects//*[self::group or self::object or self::member]/@only" mode="knows" />

  <!-- A group in a group, which has taken what it does from the outer one
       (prepare.xsl). The outer one has the rules they share. -->
  <xsl:template match="objects//group/group | objects//group/object" mode="knows" />
  <xsl:template match="group[group or object]/member" mode="knows" priority="3">of a group that holds groups</xsl:template>

  <!-- In the middle of the window: half its room less half the object (of columns
       and rows, the first). At its right or bottom side: all its room less the
       object. -->
  <xsl:template match="position/x/centered | position/y/centered | centered/offset
      | position/x/right | position/y/bottom | right/offset | bottom/offset" mode="knows" />
  <xsl:template match="centered[offset][text()[normalize-space(.) != ''] or *[not(self::offset)]]" mode="knows" priority="2">on a place of its own and further on</xsl:template>
  <xsl:template match="centered | right | bottom" mode="operation">
    <xsl:param name="self" />
    <xsl:variable name="across" select="boolean(parent::x)" />
    <xsl:choose>
      <xsl:when test="$across">windowWidth</xsl:when>
      <xsl:otherwise>windowHeight</xsl:otherwise>
    </xsl:choose>
    <xsl:if test="self::centered"> / 2</xsl:if>
    <xsl:text> - </xsl:text>
    <xsl:call-template name="own-size"><xsl:with-param name="self" select="$self" /><xsl:with-param name="across" select="$across" /><xsl:with-param name="half" select="boolean(self::centered)" /></xsl:call-template>
    <xsl:variable name="inwards" select="1 - 2 * not(self::centered)" />
    <xsl:choose>
      <xsl:when test="string(number(offset)) != 'NaN' and offset * $inwards &lt; 0"><xsl:value-of select="concat(' - ', -$inwards * offset)" /></xsl:when>
      <xsl:when test="string(number(offset)) != 'NaN'"><xsl:value-of select="concat(' + ', $inwards * offset)" /></xsl:when>
      <xsl:when test="offset">
        <xsl:value-of select="substring(' + - ', 1 + 2 * not(self::centered), 3)" />
        <xsl:apply-templates select="offset" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="1 + not(self::centered)" /></xsl:apply-templates>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- In the middle of a place: that less half the object. -->
  <xsl:template match="centered[not(offset)][* or normalize-space(.) != '']" mode="operation" priority="2">
    <xsl:param name="self" />
    <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="1" /></xsl:apply-templates>
    <xsl:text> - </xsl:text>
    <xsl:call-template name="own-size"><xsl:with-param name="self" select="$self" /><xsl:with-param name="across" select="boolean(parent::x)" /><xsl:with-param name="half" select="true()" /></xsl:call-template>
  </xsl:template>

  <!-- How wide or how high a thing is as it starts, or half that: of a circle, its radius. -->
  <xsl:template name="own-size">
    <xsl:param name="self" />
    <xsl:param name="across" />
    <xsl:param name="half" select="false()" />
    <xsl:variable name="sprites" select="$self/sprite | $self/parent::group/sprite" />
    <xsl:variable name="sprite" select="$sprites[1][* or not($self/position//on-tile)] | $sprites[*][1][not($sprites[1]/*) and $self/position//on-tile]" />
    <xsl:choose>
      <xsl:when test="$sprite/text or $sprites/text and not($sprites/*[not(self::text)])">
        <xsl:apply-templates select="$self" mode="called" />
        <xsl:choose>
          <xsl:when test="$across">.width</xsl:when>
          <xsl:otherwise>.height</xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$sprite/circle"><xsl:if test="not($half)">2 * </xsl:if><xsl:apply-templates select="$sprite/circle/radius" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="2" /></xsl:apply-templates></xsl:when>
      <xsl:when test="$across"><xsl:apply-templates select="$sprite/*/width" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$sprite/*/height" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$half and not($sprite/circle and not($sprite/text))"> / 2</xsl:if>
  </xsl:template>

  <!-- From one column (or row) of a group to the next: (20 + 5) -->
  <xsl:template match="group" mode="step">
    <xsl:param name="across" />
    <xsl:variable name="size" select="sprite[1]/*/*[name() = substring('width height', 1 + 6 * not($across), 5 + not($across))]" />
    <xsl:variable name="radius" select="sprite[1]/circle[not(width)]/radius" />
    <xsl:variable name="padding" select="padding/*[name() = substring('xy', 1 + not($across), 1)]" />
    <xsl:choose>
      <!-- a size that leaves room for the padding: line - gap, then gap -->
      <xsl:when test="$padding and $size/subtract[count(value) = 2]/value[2][not(*)] = normalize-space($padding)">
        <xsl:apply-templates select="$size/subtract/value[1]" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates>
      </xsl:when>
      <!-- padding that is what is left of a step: step - cardwidth, after cardwidth -->
      <xsl:when test="$padding/subtract[count(value) = 2]/value[2][not(*)] = normalize-space($size[not(*)])">
        <xsl:apply-templates select="$padding/subtract/value[1]" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates>
      </xsl:when>
      <!-- words take no room of their own in a group -->
      <xsl:when test="$padding and not($size or $radius)"><xsl:apply-templates select="$padding" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:when>
      <xsl:when test="$padding">
        <xsl:text>(</xsl:text>
        <xsl:choose>
          <xsl:when test="$radius"><xsl:apply-templates select="$radius" mode="twice" /></xsl:when>
          <xsl:otherwise><xsl:apply-templates select="$size" mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates></xsl:otherwise>
        </xsl:choose>
        <xsl:text> + </xsl:text><xsl:apply-templates select="$padding" mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="$radius"><xsl:apply-templates select="$radius" mode="twice" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$size" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="radius" mode="twice"><xsl:param name="self" select="/.." />
    <xsl:choose>
      <xsl:when test="string(number(.)) != 'NaN'"><xsl:value-of select="2 * ." /></xsl:when>
      <xsl:otherwise>2 * <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="2" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The objects and the groups, then every single thing: the objects, and the
       members of the groups. A group that holds groups is a family: the groups
       it holds are the kinds. -->
  <xsl:variable name="written" select="/game/states/objects | /game/states/state/objects" />
  <xsl:variable name="kinds" select="$written/*[not(self::map) and not(group or object)] | $written/group//*[self::group or self::object][not(group or object)] | $maps//*[self::object or self::group][not(group or object)]" />
  <xsl:variable name="families" select="($written | $maps)/group/descendant-or-self::group[group or object]" />
  <xsl:variable name="movable" select="$kinds[not(ancestor::map)]" />
  <!-- Those in the cells of a map that something moving freely touches. -->
  <xsl:variable name="free-rules" select="$movable/ancestor-or-self::*/collisions//collision" />
  <xsl:variable name="met-in-cells" select="$kinds[ancestor::map][ancestor-or-self::*[self::object or self::group]/collisions][ancestor-or-self::*[@class][1]/@class = $free-rules/@class or ancestor-or-self::*/@name = $free-rules/@object
      or ancestor-or-self::*/collisions//collision[@class = $movable/ancestor-or-self::*[@class][1]/@class or @object = $movable/ancestor-or-self::*/@name]]" />
  <xsl:variable name="objects" select="$kinds/self::object | $kinds/self::group/member" />
  <xsl:variable name="grids" select="$kinds/self::group[columns or rows or @many]" />

  <!-- The things whose numbers a verb changes (score, velocity.x). -->
  <xsl:key name="changed" match="inc | dec | set | dial" use="substring-before(@variable, '.')" />
  <xsl:key name="changed" match="set[@group]" use="@group" />
  <!-- and by what touches it -->
  <xsl:key name="changed-by-touch" match="inc[@who = 'other'] | dec[@who = 'other'] | set[@who = 'other']" use="ancestor::collision/@object | ancestor::collision/@class" />
  <!-- or of those a condition is about: <condition class="player" ...><inc who="self" variable="score"> -->
  <xsl:key name="changed-by-touch" match="condition//inc[@who = 'self' or @who = 'others'] | condition//dec[@who = 'self' or @who = 'others'] | condition//set[@who = 'self' or @who = 'others']" use="ancestor::condition/@object | ancestor::condition/@class" />
  <xsl:key name="changed" match="copy | match | count" use="substring-before(@into, '.')" />
  <xsl:variable name="changed-things" select="$objects[key('changed', @name) or ancestor::group[key('changed', @name)]]" />

  <!-- Those sent somewhere other than by the speed they have at first. -->
  <xsl:variable name="sent" select="$grids[count(. | $leaping | $followers) = count($leaping | $followers) or ancestor-or-self::group//*[self::set or self::inc or self::dec][@who = 'self'][@variable = 'x' or @variable = 'y' or starts-with(@variable, 'velocity.')]
      or ancestor-or-self::group[key('changed', @name)[@variable = 'x' or @variable = 'y' or starts-with(@variable, 'velocity.')]]]" />

  <!-- The objects and groups that move or can be met. The rest are only seen,
       where they are. -->
  <xsl:variable name="moving" select="$met-in-cells | $movable[count(. | $felt) = count($felt) or (. | ancestor::group)/body or velocity or acceleration or member/velocity or places/place/velocity or row/velocity or collisions or maze or rides or .//follow[@path] or ancestor-or-self::*/actions/action/move
      or (. | member)[count(. | $changed-things) = count($changed-things)][key('changed', @name)[contains(@variable, '.velocity') or //collision and (contains(concat(@variable, ' '), '.x ') or contains(concat(@variable, ' '), '.y '))]]]" />

  <!-- Those with a function that puts them where they start: every one with a
       <reset /> of its own, or whose start is worked out from its own numbers. -->
  <xsl:variable name="placed" select="$objects[not(ancestor::map)]" />
  <xsl:variable name="revealed" select="($placed | $grids)[ancestor-or-self::*[self::object or self::group or self::member]/@name = //reveal/@object]" />
  <xsl:variable name="reset" select="$placed[(. | ancestor::group)/*[self::collisions or self::actions or self::timers]//reset[not(@*)]] | $placed[count(. | $revealed) = count($revealed)]" />
  <xsl:variable name="each-back" select="$grids[@many][count(. | $revealed) = count($revealed) or (velocity or maze or count(. | $sent) = count($sent)) and not(places) or ancestor-or-self::group/*[self::collisions or self::actions or self::timers]//reset[not(@*)]]
      | $grids[not(@many)][count(. | $revealed) = count($revealed) or ancestor-or-self::group/*[self::collisions or self::actions or self::timers]//reset[not(@*)]]" />
  <xsl:variable name="started" select="$reset | $placed[(. | self::member/parent::group)/pivot][count(. | $begun) != count($begun)] | $placed[sprite or parent::group/sprite][not(sprite/text or parent::group/sprite/text)][count(. | $begun) != count($begun)][variables/variable//random
      or (position | velocity | parent::group/position | parent::group/velocity)//*[not(*)][contains(., '.') and string(number(.)) = 'NaN']]" />

  <!-- Those whose place is a number of the scene. -->
  <xsl:variable name="scene-numbers" select="$scenes/variables/variable/@name" />
  <xsl:variable name="scene-placed" select="($placed | $grids)[(position | parent::group/position)//*[not(*)][normalize-space(.) = $scene-numbers]]" />

  <!-- Those with one that starts them whole, their numbers and looks too: any that
       a <reset object> names, and any that changes where the game starts over. -->
  <xsl:variable name="begun" select="$placed[ancestor-or-self::*[self::object or self::group or self::member]/@name = //reset/@object]
      | $placed[$starts-over or ancestor-or-self::*/@in][not((. | parent::group)/@name = /game/keeps/keep/@object)][(. | self::member/parent::group)/velocity or (. | self::member/parent::group)/maze or (. | ancestor::group)/actions/action[move or track]
        or (. | self::member/parent::group)/variables/variable[not(@update = 'live')] or sprite[2] or sprite/text[page or paragraph] or parent::group/sprite[2] or @name = $changed-things/@name
        or (. | self::member/parent::group)/timers or sprite/animation or parent::group/sprite/animation
        or (. | self::member/parent::group)/mass or tie or (. | self::member/parent::group)/pivot or (. | ancestor::group)/collisions//hole or count(. | $scene-placed) = count($scene-placed) or (. | self::member/parent::group)[count(. | $dying) = count($dying)]]" />

  <!-- In a room, on a tile of its map there. -->
  <xsl:variable name="room-tiled" select="$placed[$rooms][ancestor-or-self::*/@in = 'scenes'][(position | parent::group/position)//on-tile]" />

  <!-- Of those, the ones that never leave their place. -->
  <xsl:variable name="still" select="$begun[not(tie)][count(. | $placed-by-size) != count($placed-by-size)][count((self::object | self::member/parent::group) | $moving) != count($moving)][count(. | $scene-placed) != count($scene-placed)][count(. | $room-tiled) != count($room-tiled)]
      [not((. | self::member/parent::group)/actions/action/track)]
      [not((position | parent::group/position)//*[not(*)][contains(., '.') and string(number(.)) = 'NaN'])][not(concat(@name, '.x') = //@variable or concat(@name, '.y') = //@variable)]" />

  <!-- Those a rule puts out of play, and with them how a group of columns and rows
       starts again: only what can change of each. -->
  <xsl:variable name="dying" select="$kinds[ancestor-or-self::*[self::object or self::group]//die[not(@object)][ancestor::collisions or ancestor::struck or ancestor::actions or ancestor::then] or count(. | $gone) = count($gone) or waiting or ancestor-or-self::group/@name = //spell/@into or @name = $scenes/waiting/@object or $rooms and ancestor-or-self::*/@in = 'scenes' and not(@copies)]" />
  <xsl:variable name="going" select="$grids[velocity or row/velocity or places or maze or count(. | $sent) = count($sent) or count(. | $scene-placed) = count($scene-placed)]" />
  <xsl:variable name="counting" select="$grids[variables/variable[@name = (../.. | ../../ancestor::group)//*[self::inc or self::dec or self::set][@who = 'self']/@variable or @name = (../.. | ../../ancestor::group)//copy[@who = 'self']/@into or @name = key('changed', ../../ancestor-or-self::group/@name)/self::set[@group]/@variable or @name = key('changed-by-touch', ../../ancestor-or-self::*/@*[name() = 'name' or name() = 'class'])/@variable]]" />
  <xsl:variable name="renewed" select="$grids[count(. | $seen-packs) != count($seen-packs)][count(. | $counting) = count($counting) or sprite[2] or timers or sprite/animation or ancestor-or-self::*/collisions//hole or count(. | $dying) = count($dying) or count(. | $untouched) = count($untouched) or count(. | $going) = count($going)]" />
  <xsl:variable name="renewed-whole" select="($renewed | $families[not(.//*[self::group or self::object][not(group or object)][count(. | $renewed) != count($renewed)])])
      [not(ancestor::group[not(.//*[self::group or self::object][not(group or object)][count(. | $renewed) != count($renewed)])][not(group/@only)])][not(group/@only)]" />
  <xsl:variable name="begun-groups" select="($grids | $families[.//group[columns or rows or @many]])[@name = //reset/@object][descendant-or-self::group[count(. | $renewed) = count($renewed)]] | $renewed-whole[$starts-over or ancestor-or-self::*/@in]" />

  <xsl:variable name="begun-going" select="$going[ancestor-or-self::group[count(. | $begun-groups) = count($begun-groups)]]" />

  <!-- Whether a thing has a look of another size. -->
  <xsl:variable name="resized" select="($kinds | $objects)[sprite[1]/* or not(position//on-tile)][sprite[position() &gt; 1]/*[normalize-space(width) != normalize-space(../../sprite[1]/*/width) or normalize-space(height) != normalize-space(../../sprite[1]/*/height)]]" />

  <!-- looks of which some are round -->
  <xsl:variable name="mixed-round" select="//objects//sprite/circle[width]" />

  <xsl:template name="objects">
    <xsl:text>&#10;// The objects: where each is, how big, and how fast it goes in a second.&#10;</xsl:text>
    <xsl:call-template name="tile-maps" />
    <xsl:for-each select="$kinds">
      <xsl:if test="not(ancestor::map and self::group) and preceding-sibling::*[1][self::group and ancestor::map or self::map]"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:apply-templates select="self::object | member" mode="record" />
      <xsl:choose>
        <xsl:when test="@copies"><xsl:apply-templates select="." mode="maker" /></xsl:when>
        <xsl:when test="ancestor::map and self::group"><xsl:apply-templates select="." mode="maker" /></xsl:when>
        <xsl:when test="columns or rows or @many"><xsl:apply-templates select="." mode="grid" /></xsl:when>
        <xsl:when test="self::group">
          <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = [</xsl:text>
          <xsl:for-each select="member">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:apply-templates select="." mode="called" />
          </xsl:for-each>
          <xsl:text>];&#10;</xsl:text>
        </xsl:when>
      </xsl:choose>
      <!-- the last of a group's groups: all of them, one list -->
      <xsl:for-each select="ancestor::group[not(.//group/@copies or ancestor::map)][generate-id((.//*[self::group or self::object][not(group or object)])[last()]) = generate-id(current())]">
        <xsl:sort select="count(ancestor::group)" data-type="number" order="descending" />
        <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = [</xsl:text>
        <xsl:for-each select="group | object"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:if test="self::group">...</xsl:if><xsl:apply-templates select="." mode="called" /></xsl:for-each>
        <xsl:text>];&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:apply-templates select="$maps" mode="record" />
    <xsl:call-template name="patterns" /><xsl:call-template name="ranks" /><xsl:call-template name="made-function" /><xsl:call-template name="palettes" />
    <xsl:call-template name="piles" />
    <xsl:if test="not($staged)">
      <xsl:if test="$maps"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:call-template name="lists">
        <xsl:with-param name="there" select="$kinds[sprite or tie or member/sprite]" />
        <xsl:with-param name="before" select="'const '" /><xsl:with-param name="between" select="' = '" /><xsl:with-param name="after" select="';&#10;'" />
      </xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="$started | $each-back" mode="start" />
    <xsl:apply-templates select="$begun | $begun-groups" mode="begin" />
    <xsl:call-template name="orders" />
    <xsl:call-template name="scenes" />
  </xsl:template>

  <!-- Things in a list: ball, ...paddles; or the group's own list, which grows.
       Groups that are all one group holds go by its name. -->
  <xsl:template name="listed">
    <xsl:param name="things" />
    <xsl:param name="as-lists" select="false()" />
    <xsl:variable name="names">
      <xsl:for-each select="$things">
        <xsl:variable name="whole" select="ancestor::group[group or object][not(.//group/@copies or ancestor::map)][not(.//*[self::group or self::object][not(group or object)][count(. | $things) != count($things)])]" />
        <xsl:if test="not($whole) or generate-id(.) = generate-id(($whole[1]//*[self::group or self::object][not(group or object)])[1])">
          <xsl:text>, </xsl:text>
          <xsl:if test="(self::group or $whole) and not($as-lists)">...</xsl:if>
          <xsl:apply-templates select="($whole | .)[1]" mode="called" />
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:value-of select="substring($names, 3)" />
  </xsl:template>

  <xsl:template match="object | member" mode="record">
    <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = {&#10;</xsl:text>
    <xsl:apply-templates select="." mode="fields" />
    <xsl:text>};&#10;</xsl:text>
  </xsl:template>

  <!-- Groups all of a kind, only so many in each: one function makes one of any. -->
  <xsl:template match="group" mode="made-alike">
    <xsl:variable name="starts"><xsl:apply-templates select="." mode="starts-alike" /></xsl:variable>
    <xsl:if test="$starts = 'true'">
      <xsl:variable name="first"><xsl:apply-templates select="group[1]" mode="fields" /></xsl:variable>
      <xsl:variable name="others">
        <xsl:for-each select="group[position() &gt; 1]">
          <xsl:variable name="other"><xsl:apply-templates select="." mode="fields" /></xsl:variable>
          <xsl:if test="string($other) != string($first)">x</xsl:if>
        </xsl:for-each>
      </xsl:variable>
      <xsl:value-of select="$others = ''" />
    </xsl:if>
  </xsl:template>
  <xsl:template match="group[@many][not(@char)]" mode="grid">
    <xsl:variable name="alike"><xsl:apply-templates select="parent::group" mode="made-alike" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$alike = 'true'">
        <xsl:variable name="make"><xsl:apply-templates select=".." mode="maker-name" /></xsl:variable>
        <xsl:if test="not(preceding-sibling::group)">
          <xsl:value-of select="concat('&#10;function ', $make, '() {&#10;  return {&#10;')" />
          <xsl:apply-templates select="." mode="fields"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
          <xsl:text>  };&#10;}&#10;</xsl:text>
        </xsl:if>
        <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" />
        <xsl:value-of select="concat(' = Array.from({ length: ', @many, ' }, ', $make, ');&#10;')" />
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="cells" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- Groups that differ by their letter only: one function makes the list of any. -->
  <xsl:template match="group[@letters]/group" mode="grid" priority="2">
    <xsl:variable name="make"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('make ', ../@name)" /></xsl:call-template></xsl:variable>
    <xsl:if test="not(preceding-sibling::group)">
      <xsl:value-of select="concat('&#10;function ', $make, '(letter) {&#10;  const made = [];&#10;  for (const at of tilesOf(')" />
      <xsl:apply-templates select="$tiled[@name = current()/@map]" mode="called" /><xsl:text>, letter)) {&#10;    made.push({&#10;</xsl:text>
      <xsl:apply-templates select="." mode="fields"><xsl:with-param name="indent" select="'      '" /></xsl:apply-templates>
      <xsl:text>    });&#10;  }&#10;  return made;&#10;}&#10;</xsl:text>
    </xsl:if>
    <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:value-of select="concat(' = ', $make, '(')" /><xsl:apply-templates select="@char" mode="letter" /><xsl:text>);&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="group" mode="grid"><xsl:apply-templates select="." mode="cells" /></xsl:template>

  <xsl:variable name="self-telling" select="$kinds/self::group[columns or rows][not(ancestor::map)][sprite/text/*/self]" />

  <!-- The cells of a group, row by row. -->
  <xsl:template match="group" mode="cells">
    <xsl:variable name="outer"><xsl:if test="rows &gt; 1"><xsl:text>  </xsl:text></xsl:if></xsl:variable>
    <xsl:variable name="indent"><xsl:value-of select="$outer" /><xsl:if test="columns &gt; 1 or @many"><xsl:text>  </xsl:text></xsl:if></xsl:variable>
    <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = [];&#10;</xsl:text>
    <xsl:if test="rows &gt; 1"><xsl:value-of select="concat('for (let row = 0; row &lt; ', number(rows), '; ++row) {&#10;')" /></xsl:if>
    <xsl:if test="columns &gt; 1"><xsl:value-of select="concat($outer, 'for (let column = 0; column &lt; ', number(columns), '; ++column) {&#10;')" /></xsl:if>
    <xsl:choose>
      <xsl:when test="@char"><xsl:text>for (const at of </xsl:text><xsl:apply-templates select="." mode="its-tiles" /><xsl:text>) {&#10;</xsl:text></xsl:when>
      <xsl:when test="@many"><xsl:value-of select="concat('for (let i = 0; i &lt; ', @many, '; ++i) {&#10;')" /></xsl:when>
    </xsl:choose>
    <!-- its words tell its own numbers: by its name -->
    <xsl:variable name="own"><xsl:if test="$self-telling[generate-id() = generate-id(current())]"><xsl:apply-templates select="." mode="one" /></xsl:if></xsl:variable>
    <xsl:value-of select="$indent" />
    <xsl:choose>
      <xsl:when test="$own != ''"><xsl:value-of select="concat('const ', $own, ' = {&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="called" /><xsl:text>.push({&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="fields"><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:apply-templates>
    <xsl:if test="$own = ''"><xsl:value-of select="concat($indent, '});&#10;')" /></xsl:if>
    <xsl:if test="$own != ''"><xsl:value-of select="concat($indent, '};&#10;', $indent)" /><xsl:apply-templates select="." mode="called" /><xsl:value-of select="concat('.push(', $own, ');&#10;')" /></xsl:if>
    <xsl:if test="columns &gt; 1 or @many"><xsl:value-of select="concat($outer, '}&#10;')" /></xsl:if>
    <xsl:if test="rows &gt; 1"><xsl:text>}&#10;</xsl:text></xsl:if>
  </xsl:template>

  <!-- One with nothing to see has only its numbers, unless it is somewhere. -->
  <xsl:template match="object[not(sprite or position)]" mode="fields" priority="2">
    <xsl:if test="holds"><xsl:text>  has: [],&#10;</xsl:text></xsl:if>
    <xsl:apply-templates select="holds" mode="accept-fields"><xsl:with-param name="indent" select="'  '" /></xsl:apply-templates>
    <xsl:apply-templates select="variables/variable" mode="number-field" />
    <xsl:variable name="self"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:apply-templates select="timers" mode="record"><xsl:with-param name="indent" select="'  '" /><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="object[not(sprite)]/*[not(self::variables or self::timers or self::holds or self::actions or self::position or self::waiting and ../position)]" mode="knows" priority="4">of an object with nothing to see</xsl:template>

  <xsl:template match="object | member | group" mode="fields">
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="kind" select="self::object | self::group | self::member/parent::group" />
    <xsl:variable name="sprites" select="($kind | .)/sprite" />
    <!-- one on a map that shows nothing at first is as big as what it shows next -->
    <xsl:variable name="shape" select="$sprites[1]/* | $sprites[*][1][not($sprites[1]/*) and current()/position//on-tile]/*" />
    <xsl:variable name="starts" select="ancestor::map or count(. | $still) != count($still) and count(. | $started | $begun | $begun-going | $placed-by-size) = count($started | $begun | $begun-going | $placed-by-size)" />
    <xsl:variable name="line" select="concat(',&#10;', $indent)" />
    <xsl:value-of select="$indent" />
    <xsl:choose>
      <xsl:when test="$starts or count(. | $seen-packs) = count($seen-packs)">x: 0, y: 0</xsl:when>
      <xsl:otherwise>
        <xsl:text>x: </xsl:text><xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
        <xsl:text>, y: </xsl:text><xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="$line" />
    <xsl:choose>
      <xsl:when test="$shape/self::text or not($shape)">width: 0, height: 0</xsl:when>
      <xsl:otherwise>
        <xsl:text>width</xsl:text><xsl:apply-templates select="$shape/width | $shape/self::circle[not(width)]/radius" mode="field"><xsl:with-param name="self" select="." /></xsl:apply-templates>
        <xsl:text>, height</xsl:text><xsl:apply-templates select="$shape/height | $shape/self::circle[not(height)]/radius" mode="field"><xsl:with-param name="self" select="." /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="count($kind | $moving) = count($moving)">
      <xsl:value-of select="$line" /><xsl:text>velocityX: </xsl:text>
      <xsl:choose>
        <xsl:when test="$starts">0, velocityY: 0</xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
          <xsl:text>, velocityY: </xsl:text><xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>,&#10;</xsl:text>
    <xsl:if test="$hides"><xsl:value-of select="concat($indent, 'visible: ', not((. | $kind)/waiting), ',&#10;')" /></xsl:if>
    <xsl:if test="(. | $kind)/hidden"><xsl:value-of select="concat($indent, 'unseen: true,&#10;')" /></xsl:if>
    <xsl:choose>
      <xsl:when test="count($kind | $row-pictures) = count($row-pictures)"><xsl:call-template name="look-fields"><xsl:with-param name="sprites" select="$kind/row[sprite][1]/sprite" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:when>
      <xsl:when test="$kind/row/sprite">
        <xsl:value-of select="concat($indent, '...[')" />
        <xsl:for-each select="$kind/row[sprite]">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:text>{&#10;</xsl:text>
          <xsl:call-template name="look-fields"><xsl:with-param name="sprites" select="sprite" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
          <xsl:value-of select="concat($indent, '}')" />
        </xsl:for-each>
        <xsl:value-of select="concat('][row', substring(' % 2', 1, 4 * boolean($kind/row[sprite]/odd)), '],&#10;')" />
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="look-fields"><xsl:with-param name="sprites" select="$sprites" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$sprites[2]/circle[not(width)] or $sprites[2] and $kind[ancestor::map] and not($sprites[not(circle)])"><xsl:value-of select="concat($indent, 'round: true,&#10;')" /></xsl:if>
    <xsl:if test="count($kind | $untouched) = count($untouched)"><xsl:value-of select="concat($indent, 'touchable: ', not($kind/ancestor-or-self::*/collisions/off), ',&#10;')" /></xsl:if>
    <xsl:if test="$sprites/animation"><xsl:value-of select="concat($indent, 'shown: 0,&#10;')" /></xsl:if>
    <xsl:if test="count($sprites/animation | $marching) = count($marching) and $sprites/animation">
      <xsl:value-of select="concat($indent, 'waited: 0,&#10;')" />
      <xsl:if test="$sprites/animation/stepped[count(. | $stepping) = count($stepping)]"><xsl:value-of select="concat($indent, 'sinceStep: 0,&#10;', $indent, 'stride: 0,&#10;')" /></xsl:if>
    </xsl:if>
    <xsl:if test="count($kind | $ripples) = count($ripples)"><xsl:value-of select="concat($indent, 'stride: 0, // it goes in its turn&#10;')" /></xsl:if>
    <xsl:for-each select="$sprites[last() = 1]/animation/then[*]">
      <xsl:variable name="its"><xsl:apply-templates select="$kind" mode="one" /></xsl:variable>
      <xsl:value-of select="concat($indent, 'then(', $its, ') {&#10;')" />
      <xsl:call-template name="commands"><xsl:with-param name="things" select="*" /><xsl:with-param name="it" select="$its" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
      <xsl:value-of select="concat($indent, '},&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$kind/altitude">
      <xsl:value-of select="concat($indent, 'altitude: ')" /><xsl:call-template name="aloft"><xsl:with-param name="part" select="start" /></xsl:call-template>
      <xsl:text>, rise: </xsl:text><xsl:call-template name="aloft"><xsl:with-param name="part" select="rise" /></xsl:call-template>
      <xsl:text>, fall: </xsl:text><xsl:call-template name="aloft"><xsl:with-param name="part" select="fall" /></xsl:call-template>
      <xsl:text>, springs: </xsl:text><xsl:call-template name="aloft"><xsl:with-param name="part" select="bounce" /></xsl:call-template><xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:apply-templates select="$kind" mode="view-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="mirror-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="pose-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="light-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="choice-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="sense-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:if test="$kind/heading"><xsl:value-of select="concat($indent, 'heading: ')" /><xsl:choose><xsl:when test="self::member and $kind/heading/@update = 'live'">0</xsl:when><xsl:otherwise><xsl:apply-templates select="$kind/heading" mode="value" /></xsl:otherwise></xsl:choose><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:apply-templates select="$kind" mode="walk-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="own-actions"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="line-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:if test="$kind/facing and not($kind/maze) and $kind//fire"><xsl:value-of select="concat($indent, &quot;facing: '&quot;, normalize-space($kind/facing), &quot;',&#10;&quot;)" /></xsl:if>
    <xsl:if test="count(. | $placed-by-size) = count($placed-by-size)"><xsl:apply-templates select="." mode="place-function"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:if>
    <xsl:if test="self::group"><xsl:apply-templates select="." mode="pack-numbers"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:if>
    <xsl:variable name="card" select="count(. | $seen-packs) = count($seen-packs)" />
    <xsl:variable name="numbered-rows" select="self::group[not(ancestor::map)] and (.//self[. = 'row'] or row/variables/variable/@name = (variables | row/variables)/variable[@update = 'live']/@name)" />
    <xsl:choose>
      <xsl:when test="$card"><xsl:apply-templates select="." mode="card-numbers"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:when>
      <xsl:when test="self::group">
        <xsl:if test="$numbered-rows"><xsl:value-of select="concat($indent, 'row: row + 1,&#10;')" /></xsl:if>
        <xsl:if test="not(ancestor::map) and .//self[. = 'column']"><xsl:value-of select="concat($indent, 'column: column + 1,&#10;')" /></xsl:if>
        <xsl:call-template name="numbers-by-row"><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:when>
    </xsl:choose>
    <xsl:apply-templates select="self::object | self::group" mode="holder-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="self::object | self::member" mode="name-field"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="self::member" mode="turn-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="self::member" mode="pips-field"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="self::member" mode="supply-field"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="self::member | self::object | self::group" mode="board-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="self::object | self::member" mode="hand-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="variables/variable[not($card)][@update = 'live' or not(@name = current()/row/variables/variable/@name)] | parent::group/variables/variable[not(@name = current()/variables/variable/@name)]" mode="number-field"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="push-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="foot-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="body-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="pull-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="swing-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="ground-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="force-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="blink-field"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:for-each select="$kind/mass | $kind/drag | $kind/grip | $kind/friction">
      <xsl:value-of select="concat($indent, name(), ': ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="count(. | $each-back) = count($each-back) or (self::member or count(. | $revealed) = count($revealed)) and count(. | $reset) = count($reset)"><xsl:value-of select="concat($indent, 'reset: ')" /><xsl:apply-templates select="." mode="start-name" /><xsl:text>,&#10;</xsl:text></xsl:if>
    <!-- the tile it starts on -->
    <xsl:if test="@char and (count(. | $each-back) = count($each-back) or count(. | $begun-going) = count($begun-going))"><xsl:value-of select="concat($indent, 'tile: at,&#10;')" /></xsl:if>
    <xsl:if test="count($kind | $mated) = count($mated)"><xsl:value-of select="concat($indent, 'mates: () =&gt; ', substring('made', 1, 4 * boolean($kind/../@letters)))" /><xsl:if test="not($kind/../@letters)"><xsl:apply-templates select="$kind" mode="called" /></xsl:if><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:if test="chain"><xsl:value-of select="concat($indent, 'links: [],&#10;', $indent, 'growing: 0,&#10;')" /></xsl:if>
    <xsl:variable name="one"><xsl:apply-templates select="$kind" mode="one" /></xsl:variable>
    <xsl:apply-templates select="$kind/timers" mode="record"><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="follow"><xsl:with-param name="member" select="self::member" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="record-rules"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
  </xsl:template>

  <!-- one of a thing that is not seen, worked out from others whenever it is asked for -->
  <xsl:template match="object[not(sprite)]/variables/variable[@update = 'live']" mode="number-field" priority="2">
    <xsl:param name="indent" select="'  '" />
    <xsl:value-of select="concat($indent, 'get ')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
    <xsl:text>() { return </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>; },&#10;</xsl:text>
  </xsl:template>

  <!-- score: 0, one drawn at random being drawn as the thing starts -->
  <xsl:template match="variable" mode="number-field">
    <xsl:param name="indent" select="'  '" />
    <xsl:value-of select="$indent" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
    <xsl:text>: </xsl:text>
    <xsl:choose>
      <xsl:when test=".//random and not(ancestor::group/@copies or ancestor::map)">0</xsl:when>
      <xsl:when test="@update = 'live' and (.//self or .//text()[contains(., '.') and string(number(.)) = 'NaN'])">0</xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="value" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>,&#10;</xsl:text>
  </xsl:template>

  <!-- What is there but never drawn. -->
  <xsl:variable name="unseen" select="$kinds/hidden | $objects/hidden" />
  <xsl:variable name="hides" select="boolean($unseen or $kinds/waiting or $objects/waiting or $dying)" />

  <xsl:template match="rectangle | circle" mode="looks-like">
    <xsl:apply-templates select="." mode="look-size" />
    <xsl:text>color: </xsl:text><xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">'white'</xsl:if>
    <xsl:if test="self::circle[not(../../sprite[2]) or $mixed-round]">, round: true</xsl:if>
  </xsl:template>

  <!-- What it looks like, one way or several. -->
  <xsl:template name="look-fields">
    <xsl:param name="sprites" />
    <xsl:param name="indent" />
    <xsl:variable name="it"><xsl:apply-templates select="self::member" mode="called" /><xsl:apply-templates select="$self-telling[generate-id() = generate-id(current())]" mode="one" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$sprites[2]">
        <xsl:value-of select="concat($indent, 'look: ')" />
        <xsl:choose>
          <!-- made in a scene, it looks as it does there -->
          <xsl:when test="$sprites/../@looks and $sprites/../@copies"><xsl:value-of select="concat($scene-one, '.name')" /></xsl:when>
          <!-- told which as it is made -->
          <xsl:when test="$sprites/../@number"><xsl:text>[</xsl:text><xsl:for-each select="$sprites"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat(&quot;'&quot;, @name, &quot;'&quot;)" /></xsl:for-each><xsl:text>][number - 1]</xsl:text></xsl:when>
          <xsl:when test="$sprites/../@told">look</xsl:when>
          <xsl:when test="$sprites/../@any"><xsl:text>[</xsl:text><xsl:for-each select="$sprites"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat(&quot;'&quot;, @name, &quot;'&quot;)" /></xsl:for-each><xsl:value-of select="concat('][Math.floor(between(0, ', count($sprites), '))]')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat(&quot;'&quot;, $sprites[1]/@name, &quot;'&quot;)" /></xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat(',&#10;', $indent, 'looks: {&#10;')" />
        <xsl:for-each select="$sprites">
          <xsl:value-of select="$indent" /><xsl:text>  </xsl:text>
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:choose>
            <xsl:when test="*"><xsl:text>: { </xsl:text><xsl:apply-templates select="text | rectangle | circle | bitmap | animation | image | cell" mode="looks-like"><xsl:with-param name="indent" select="concat($indent, '  ')" /><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:apply-templates select="animation/then" mode="after-look"><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:apply-templates><xsl:text> },&#10;</xsl:text></xsl:when>
            <xsl:otherwise><xsl:text>: {},&#10;</xsl:text></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:value-of select="concat($indent, '},&#10;')" />
      </xsl:when>
      <xsl:when test="$colored and $sprites/*"><xsl:value-of select="$indent" /><xsl:apply-templates select="$sprites/*" mode="looks-like"><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- , next: 'still', then(bell) { ... } -->
  <xsl:template match="animation/then" mode="after-look">
    <xsl:param name="indent" />
    <xsl:if test="@sprite"><xsl:value-of select="concat(&quot;, next: '&quot;, @sprite, &quot;'&quot;)" /></xsl:if>
    <xsl:if test="*">
      <xsl:variable name="one"><xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="one" /></xsl:variable>
      <xsl:value-of select="concat(', then(', $one, ') {&#10;')" />
      <xsl:call-template name="commands"><xsl:with-param name="things" select="*" /><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
      <xsl:value-of select="concat($indent, '}')" />
    </xsl:if>
  </xsl:template>

  <xsl:template match="rectangle | circle | bitmap | animation" mode="look-size">
    <xsl:if test="count(../.. | $resized) = count($resized)">
      <xsl:text>width: </xsl:text><xsl:apply-templates select="width" mode="value" />
      <xsl:text>, height: </xsl:text><xsl:apply-templates select="height" mode="value" /><xsl:text>, </xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- A variable named as one of a record's own fields. -->
  <xsl:template match="variables/variable[@name = 'under']" mode="knows" priority="2"><xsl:if test="//surface">named as a field of its own</xsl:if></xsl:template>
  <xsl:template match="object[maze]/variables/variable[contains(' map walls walk ladders stands falling ', concat(' ', @name, ' '))] | group[maze]/variables/variable[contains(' map walls walk ladders stands falling ', concat(' ', @name, ' '))]" mode="knows" priority="3">named as a field of its own</xsl:template>
  <xsl:template match="objects//variables/variable[@name = 'aim']" mode="knows" priority="3"><xsl:if test="$aimers or $facing-ahead">named as a field of its own</xsl:if></xsl:template>
  <xsl:template match="object[not(sprite)]/variables/variable[@name = 'place' or @name = 'round']" mode="knows" priority="3" />
  <xsl:template match="object/variables/variable[contains(' x y width height velocityX velocityY visible look looks words style color picture mass drag round mirror toward lift solid place atEdge touches meets drawn reset links growing animation shown waited sinceStep stride steppedFrom facing timers gone kind heading then list reset aim ends thickness number hitbox follow unseen touchable leap mates tile onPath grip ground pivot stroke spin sway swayed held carried dropped friction settled rest ', concat(' ', @name, ' '))] | group/variables/variable[contains(' x y width height velocityX velocityY visible look looks words style color picture mass drag round place atEdge touches meets drawn reset links growing animation shown waited sinceStep stride steppedFrom facing timers gone kind heading then list reset aim ends thickness number hitbox follow unseen touchable leap mates tile onPath grip ground pivot stroke spin sway swayed held carried dropped friction settled rest ', concat(' ', @name, ' '))]" mode="knows" priority="2">named as a field of its own</xsl:template>

  <!-- a card's color is its suit's: what it is drawn in is its looks' -->
  <xsl:template match="group[@class = //holds/@class][sprite[2]]/variables/variable[@name = 'color']" mode="knows" priority="4" />

  <!-- : width, or nothing more when the number is named as the field is. -->
  <xsl:template match="*" mode="field">
    <xsl:param name="self" />
    <xsl:variable name="value"><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:variable>
    <!-- a record cannot name itself while it is being made -->
    <xsl:variable name="number" select="$self/variables/variable[not(*)][concat($self/@name, '.', @name) = normalize-space(current())]" />
    <xsl:choose>
      <xsl:when test="$number"><xsl:text>: </xsl:text><xsl:apply-templates select="$number" mode="value" /></xsl:when>
      <xsl:when test="$value != name()"><xsl:value-of select="concat(': ', $value)" /></xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- a circle is as wide as it is high -->
  <xsl:template match="circle/radius" mode="field">
    <xsl:param name="self" />
    <xsl:text>: </xsl:text><xsl:apply-templates select="." mode="twice"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="sprite/circle | circle/radius | circle/color | circle/width | circle/height" mode="knows" />
  <xsl:template match="sprite[../sprite[2]]/circle" mode="knows" priority="2">
    <xsl:if test="width and ancestor::*/collisions and not(ancestor::map/cells)">of a thing with other looks</xsl:if>
  </xsl:template>

  <!-- Where it starts and how fast, along an axis: a member's own, else its
       group's, else 0; a cell of a group as far on as its column or its row. -->
  <xsl:template match="object | member | group" mode="where">
    <xsl:param name="axis" />
    <xsl:variable name="further" select="self::group and ($axis = 'x' and columns &gt; 1 or $axis = 'y' and rows &gt; 1)" />
    <xsl:variable name="from" select="position/*[name() = $axis]" />
    <xsl:if test="not($further and (not($from) or not($from/*) and number($from) = 0))">
      <xsl:call-template name="along"><xsl:with-param name="own" select="$from" /><xsl:with-param name="shared" select="parent::group/position/*[name() = $axis]" /></xsl:call-template>
      <xsl:if test="$bodies"><xsl:call-template name="square-margin"><xsl:with-param name="axis" select="$axis" /><xsl:with-param name="half" select="$from | parent::group/position/*[name() = $axis]" /></xsl:call-template></xsl:if>
      <xsl:if test="$further"> + </xsl:if>
    </xsl:if>
    <xsl:if test="self::group and $axis = 'x' and columns &gt; 1"><xsl:text>column * </xsl:text><xsl:apply-templates select="." mode="step"><xsl:with-param name="across" select="true()" /></xsl:apply-templates></xsl:if>
    <xsl:if test="self::group and $axis = 'y' and rows &gt; 1"><xsl:text>row * </xsl:text><xsl:apply-templates select="." mode="step"><xsl:with-param name="across" select="false()" /></xsl:apply-templates></xsl:if>
    <!-- a row's own padding is what lies between it and the one before -->
    <xsl:if test="self::group and $axis = 'y' and rows &gt; 1">
      <xsl:for-each select="row[(@number | number) &gt; 1]/padding/y">
        <xsl:value-of select="concat(' + (row &gt;= ', (../../@number | ../../number) - 1, ') * (')" /><xsl:apply-templates select="." mode="value" />
        <xsl:text> - </xsl:text><xsl:apply-templates select="ancestor::group[1]/padding/y" mode="value"><xsl:with-param name="wrap" select="2" /></xsl:apply-templates><xsl:text>)</xsl:text>
      </xsl:for-each>
    </xsl:if>
    <xsl:if test="$axis = 'y' and columns &gt; 1 and slope[not(normalize-space(.) = 0)]"><xsl:text> + column * </xsl:text><xsl:apply-templates select="slope" mode="value"><xsl:with-param name="wrap" select="2" /></xsl:apply-templates></xsl:if>
  </xsl:template>
  <!-- <slope>: each column that much lower than the one before -->
  <xsl:template match="group[columns]/slope" mode="knows" />
  <xsl:template match="object | member | group" mode="speed">
    <xsl:param name="axis" />
    <xsl:choose>
      <xsl:when test="self::group/row/velocity/*[name() = $axis]">
        <xsl:text>[</xsl:text>
        <xsl:call-template name="speed-by-row"><xsl:with-param name="axis" select="$axis" /></xsl:call-template>
        <xsl:text>][row]</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="along"><xsl:with-param name="own" select="velocity/*[name() = $axis]" /><xsl:with-param name="shared" select="parent::group/velocity/*[name() = $axis]" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- [10, 20, 30][row]: a number of each row's own -->
  <xsl:template name="numbers-by-row">
    <xsl:param name="indent" />
    <xsl:variable name="group" select="." />
    <xsl:for-each select="row/variables/variable[not(@name = ../../preceding-sibling::row/variables/variable/@name)][not(@name = $group/variables/variable[@update = 'live']/@name)]">
      <xsl:variable name="name" select="@name" />
      <xsl:value-of select="$indent" /><xsl:call-template name="camel"><xsl:with-param name="name" select="$name" /></xsl:call-template><xsl:text>: [</xsl:text>
      <xsl:for-each select="$group"><xsl:call-template name="number-by-row"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:for-each>
      <xsl:text>][row],&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="number-by-row">
    <xsl:param name="name" />
    <xsl:param name="number" select="1" />
    <xsl:if test="$number &gt; 1">, </xsl:if>
    <xsl:variable name="own" select="row[@number = $number or number = $number or odd and $number mod 2 = 1 or even and $number mod 2 = 0]/variables/variable[@name = $name] | variables/variable[@name = $name]" />
    <xsl:apply-templates select="$own[parent::variables/parent::row][last()] | $own[not($own/parent::variables/parent::row)]" mode="value" /><xsl:if test="not($own)">0</xsl:if>
    <xsl:if test="$number &lt; rows"><xsl:call-template name="number-by-row"><xsl:with-param name="name" select="$name" /><xsl:with-param name="number" select="$number + 1" /></xsl:call-template></xsl:if>
  </xsl:template>
  <!-- 90, -150, 120: that of each row, the last <row> that has it -->
  <xsl:template name="speed-by-row">
    <xsl:param name="axis" />
    <xsl:param name="number" select="1" />
    <xsl:if test="$number &gt; 1">, </xsl:if>
    <xsl:variable name="own" select="row[@number = $number or number = $number or odd and $number mod 2 = 1 or even and $number mod 2 = 0]/velocity/*[name() = $axis]" />
    <xsl:call-template name="along"><xsl:with-param name="own" select="$own[last()]" /><xsl:with-param name="shared" select="velocity/*[name() = $axis]" /></xsl:call-template>
    <xsl:if test="$number &lt; rows">
      <xsl:call-template name="speed-by-row"><xsl:with-param name="axis" select="$axis" /><xsl:with-param name="number" select="$number + 1" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template name="along">
    <xsl:param name="own" />
    <xsl:param name="shared" />
    <xsl:apply-templates select="$own | $shared[not($own)]" mode="value"><xsl:with-param name="self" select="." /></xsl:apply-templates>
    <xsl:if test="not($own or $shared)">0</xsl:if>
  </xsl:template>

  <!-- Where it starts and how it goes, its random numbers drawn again; its
       other numbers are left as they are. -->
  <xsl:template match="object | member" mode="start">
    <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="start-name" /><xsl:text>() {&#10;</xsl:text>
    <xsl:apply-templates select="." mode="back" />
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="group" mode="start">
    <xsl:variable name="shared"><xsl:apply-templates select="parent::group" mode="starts-alike" /></xsl:variable>
    <xsl:if test="not($shared = 'true' and preceding-sibling::group)"><xsl:apply-templates select="." mode="start-function" /></xsl:if>
  </xsl:template>
  <!-- Whether all the groups of one start the same way: then one function starts any. -->
  <xsl:template match="group" mode="starts-alike">
    <xsl:variable name="first"><xsl:apply-templates select="group[1]" mode="places-again"><xsl:with-param name="one" select="'thing'" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="others">
      <xsl:for-each select="group[position() &gt; 1]">
        <xsl:variable name="other"><xsl:apply-templates select="." mode="places-again"><xsl:with-param name="one" select="'thing'" /></xsl:apply-templates></xsl:variable>
        <xsl:if test="string($other) != string($first)">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:value-of select="$others = '' and not(group[not(@many)]) and boolean(group[2])" />
  </xsl:template>
  <xsl:template match="group" mode="start-function">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="start-name" /><xsl:value-of select="concat('(', $one, ') {&#10;')" />
    <xsl:variable name="its-index"><xsl:if test="columns &gt; 1 or rows &gt; 1 or places"><xsl:apply-templates select="." mode="called" /><xsl:value-of select="concat('.indexOf(', $one, ')')" /></xsl:if></xsl:variable>
    <xsl:apply-templates select="places" mode="table" />
    <xsl:variable name="both-ways" select="columns &gt; 1 and rows &gt; 1" />
    <xsl:if test="$both-ways"><xsl:value-of select="concat('  const index = ', $its-index, ';&#10;')" /></xsl:if>
    <xsl:apply-templates select="." mode="places-again"><xsl:with-param name="index"><xsl:choose><xsl:when test="$both-ways">index</xsl:when><xsl:otherwise><xsl:value-of select="$its-index" /></xsl:otherwise></xsl:choose></xsl:with-param><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'  '" /></xsl:apply-templates>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- The whole of it as it started. -->
  <xsl:template match="object | member" mode="begin">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="begin-name" /><xsl:text>() {&#10;</xsl:text>
    <xsl:if test="count((. | self::member/parent::group) | $dying) = count($dying) or parent::group[count(. | $dying) = count($dying)]"><xsl:value-of select="concat('  ', $it, '.visible = ', not((. | self::member/parent::group)/waiting), ';&#10;')" /></xsl:if>
    <xsl:for-each select="(. | self::member/parent::group)/sprite[2]/../sprite[1]">
      <xsl:text>  </xsl:text><xsl:call-template name="show-look"><xsl:with-param name="it" select="$it" /><xsl:with-param name="look" select="@name" /><xsl:with-param name="scenes" select="boolean(../@looks)" /></xsl:call-template><xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="not((. | self::member/parent::group)/sprite[2]) and (. | self::member/parent::group)/sprite/animation"><xsl:apply-templates select="(. | self::member/parent::group)/sprite/animation" mode="from-start"><xsl:with-param name="it" select="concat('  ', $it)" /></xsl:apply-templates></xsl:if>
    <xsl:apply-templates select="self::object | parent::group" mode="whole-again"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:if test="(. | self::member/parent::group)/timers"><xsl:value-of select="concat('  startTimers(', $it, ');&#10;')" /></xsl:if>
    <xsl:if test="count((self::object | self::member/parent::group) | $untouched) = count($untouched)"><xsl:value-of select="concat('  ', $it, '.touchable = ', not(ancestor-or-self::*/collisions/off), ';&#10;')" /></xsl:if>
    <!-- its numbers that something changes -->
    <xsl:for-each select="(variables/variable | parent::group/variables/variable[not(@name = current()/variables/variable/@name)])[not(.//random)][concat(current()/@name, '.', @name) = //*[self::inc or self::dec or self::set]/@variable or concat(current()/@name, '.', @name) = (//copy | //match | //count)/@into
        or @name = (current() | current()/ancestor::group)//*[self::inc or self::dec or self::set][@who = 'self']/@variable or @name = (current() | current()/ancestor::group)//copy[@who = 'self']/@into or @name = key('changed', current()/ancestor::group/@name)/self::set[@group]/@variable or @name = key('changed-by-touch', current()/ancestor-or-self::*/@*[name() = 'name' or name() = 'class'])/@variable]">
      <xsl:value-of select="concat('  ', $it, '.')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:apply-templates select="self::object | parent::group" mode="plain-again"><xsl:with-param name="it" select="concat('  ', $it)" /></xsl:apply-templates>
    <xsl:choose>
      <xsl:when test="count(. | $started) = count($started)"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="start-name" /><xsl:text>();&#10;</xsl:text></xsl:when>
      <xsl:when test="count(. | $still) != count($still)"><xsl:apply-templates select="." mode="back" /></xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="(variables/variable | self::member/parent::group/variables/variable[not(@name = current()/variables/variable/@name)])[.//random]">
          <xsl:sort select="@name" />
          <xsl:value-of select="concat('  ', $it, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:apply-templates select="." mode="turned-back"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
        <xsl:apply-templates select="." mode="carry-back"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
        <xsl:apply-templates select="." mode="foot-back"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="count((self::object | self::member/parent::group) | $walked) = count($walked)"><xsl:value-of select="concat('  ', $it, '.wantedX = 0;&#10;')" /></xsl:if>
    <xsl:if test="count(. | $halted) = count($halted)"><xsl:value-of select="concat('  ', $it, '.stopped = false;&#10;')" /></xsl:if>
    <xsl:apply-templates select="." mode="walk-back"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="line-back"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- A group laid out in columns and rows: how they look and whether they are
       there starts again, and where they are if they go anywhere. -->
  <xsl:template match="group" mode="begin">
    <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="begin-name" /><xsl:text>() {&#10;</xsl:text>
    <xsl:variable name="held" select="descendant-or-self::group[count(. | $renewed) = count($renewed)]" />
    <xsl:choose>
      <xsl:when test="count($held) = count(descendant-or-self::*[self::group or self::object][not(group or object)]) and (not($held/sprite[2] | $held/waiting | $held/timers | $held[count(. | $counting) = count($counting)] | $held[count(. | $untouched) = count($untouched)] | $held[count(. | $going) = count($going)])
          or not($held[count(. | $each-back) != count($each-back) or string(sprite/@name) != string($held[1]/sprite/@name) or count(. | $counting) = count($counting) and string(variables) != string($held[1]/variables) or maze and string(facing) != string($held[1]/facing) or boolean(waiting) != boolean($held[1]/waiting) or boolean(collisions/off) != boolean($held[1]/collisions/off)]))">
        <xsl:apply-templates select="." mode="begin-each" />
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$held" mode="begin-each" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="group" mode="begin-each">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:variable name="kinds-held" select="descendant-or-self::*[self::group or self::object][not(group or object)]" />
    <xsl:variable name="ways-back" select="count($kinds-held[1] | $each-back) = count($each-back)" />
    <xsl:variable name="goes" select="not($ways-back) and count(. | $going) = count($going)" />
    <xsl:if test="count(. | $ripples) = count($ripples)"><xsl:text>  rounds.delete(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>);&#10;</xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="$goes">
        <xsl:apply-templates select="places" mode="table" />
        <xsl:text>  </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:value-of select="concat('.forEach((', $one, ', index) =&gt; {&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  for (const ', $one, ' of ')" /><xsl:apply-templates select="." mode="called" /><xsl:text>) {&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="descendant-or-self::group[count(. | $dying) = count($dying)]"><xsl:value-of select="concat('    ', $one, '.visible = ', not($kinds-held[1]/waiting), ';&#10;')" /></xsl:if>
    <xsl:for-each select="$kinds-held[1]/sprite[2]/../sprite[1]">
      <xsl:text>    </xsl:text><xsl:call-template name="show-look"><xsl:with-param name="it" select="$one" /><xsl:with-param name="look" select="@name" /><xsl:with-param name="scenes" select="boolean(../@looks)" /></xsl:call-template><xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="count($kinds-held[1] | $untouched) = count($untouched)"><xsl:value-of select="concat('    ', $one, '.touchable = ', not($kinds-held[1]/ancestor-or-self::*/collisions/off), ';&#10;')" /></xsl:if>
    <xsl:if test="not($kinds-held[1]/sprite[2]) and $kinds-held[1]/sprite/animation"><xsl:apply-templates select="$kinds-held[1]/sprite/animation" mode="from-start"><xsl:with-param name="it" select="concat('    ', $one)" /></xsl:apply-templates></xsl:if>
    <xsl:apply-templates select="$kinds-held[1]" mode="whole-again"><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:if test="$kinds-held/timers"><xsl:value-of select="concat('    startTimers(', $one, ');&#10;')" /></xsl:if>
    <!-- its numbers that its rules change -->
    <xsl:for-each select="$kinds-held[1]/variables/variable[@name = (../.. | ../../ancestor::group)//*[self::inc or self::dec or self::set][@who = 'self']/@variable or @name = (../.. | ../../ancestor::group)//copy[@who = 'self']/@into or @name = key('changed', ../../ancestor-or-self::group/@name)/self::set[@group]/@variable or @name = key('changed-by-touch', ../../ancestor-or-self::*/@*[name() = 'name' or name() = 'class'])/@variable]">
      <xsl:value-of select="concat('    ', $one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:apply-templates select="$kinds-held[1]" mode="plain-again"><xsl:with-param name="it" select="concat('    ', $one)" /></xsl:apply-templates>
    <xsl:apply-templates select="$kinds-held[1]" mode="walk-back"><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:if test="$ways-back"><xsl:value-of select="concat('    ', $one, '.reset(', $one, ');&#10;')" /></xsl:if>
    <xsl:choose>
      <xsl:when test="$goes"><xsl:apply-templates select="." mode="places-again"><xsl:with-param name="one" select="$one" /></xsl:apply-templates><xsl:text>  });&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  }&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- const mothPlaces = [ { x: 70, y: 70, velocityX: 120, velocityY: 0 }, ... ];
       without the speeds where all go alike. -->
  <xsl:template match="places" mode="places-name">
    <xsl:variable name="one"><xsl:apply-templates select=".." mode="own-one" /></xsl:variable>
    <xsl:variable name="whose"><xsl:choose><xsl:when test="$one = 'thing'"><xsl:value-of select="../@name" /></xsl:when><xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($whose, ' places')" /></xsl:call-template>
  </xsl:template>
  <!-- 2 where every other one starts alike, which the table then says once -->
  <xsl:template match="places" mode="round">
    <xsl:variable name="others"><xsl:for-each select="place[position() &gt; 2]">
      <xsl:variable name="mine"><xsl:apply-templates select="." mode="said" /></xsl:variable>
      <xsl:variable name="its"><xsl:apply-templates select="preceding-sibling::place[2]" mode="said" /></xsl:variable>
      <xsl:if test="$mine != $its">x</xsl:if>
    </xsl:for-each></xsl:variable>
    <xsl:choose><xsl:when test="place[3] and $others = ''">2</xsl:when><xsl:otherwise><xsl:value-of select="count(place)" /></xsl:otherwise></xsl:choose>
  </xsl:template>
  <xsl:template match="places" mode="table">
    <xsl:variable name="round"><xsl:apply-templates select="." mode="round" /></xsl:variable>
    <xsl:variable name="goes" select="count(.. | $moving) = count($moving) and (place/velocity or ../velocity//random)" />
    <xsl:text>  const </xsl:text><xsl:apply-templates select="." mode="places-name" /><xsl:text> = [&#10;</xsl:text>
    <xsl:for-each select="place[position() &lt;= $round]">
      <xsl:variable name="place" select="." />
      <xsl:text>    { x: </xsl:text>
      <xsl:for-each select="../..">
        <xsl:call-template name="along"><xsl:with-param name="own" select="$place/position/x" /><xsl:with-param name="shared" select="position/x" /></xsl:call-template>
        <xsl:text>, y: </xsl:text><xsl:call-template name="along"><xsl:with-param name="own" select="$place/position/y" /><xsl:with-param name="shared" select="position/y" /></xsl:call-template>
        <xsl:if test="$goes">
          <xsl:text>, velocityX: </xsl:text><xsl:call-template name="along"><xsl:with-param name="own" select="$place/velocity/x" /><xsl:with-param name="shared" select="velocity/x" /></xsl:call-template>
          <xsl:text>, velocityY: </xsl:text><xsl:call-template name="along"><xsl:with-param name="own" select="$place/velocity/y" /><xsl:with-param name="shared" select="velocity/y" /></xsl:call-template>
        </xsl:if>
      </xsl:for-each>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>  ];&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="group[places]" mode="places-again" priority="2">
    <xsl:param name="one" />
    <xsl:param name="index" select="'index'" />
    <xsl:param name="indent" select="'    '" />
    <xsl:variable name="round"><xsl:apply-templates select="places" mode="round" /></xsl:variable>
    <xsl:value-of select="concat($indent, 'Object.assign(', $one, ', ')" /><xsl:apply-templates select="places" mode="places-name" /><xsl:value-of select="concat('[', $index, substring(' % 2', 1, 4 * ($round != count(places/place))), ']);&#10;')" />
    <!-- as fast as each other -->
    <xsl:if test="count(. | $moving) = count($moving) and not(places/place/velocity or velocity//random)">
      <xsl:value-of select="concat($indent, $one, '.velocityX = ')" /><xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
      <xsl:value-of select="concat(';&#10;', $indent, $one, '.velocityY = ')" /><xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:apply-templates select="." mode="turned-back"><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="carry-back"><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="foot-back"><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
  </xsl:template>

  <!-- Each back at the place its number says, going as it did. -->
  <xsl:template match="group" mode="places-again">
    <xsl:param name="one" />
    <xsl:param name="index" select="'index'" />
    <xsl:param name="indent" select="'    '" />
    <xsl:if test="@char"><xsl:value-of select="concat($indent, 'const at = ', $one, '.tile;&#10;')" /></xsl:if>
    <xsl:if test="columns &gt; 1">
      <xsl:value-of select="concat($indent, 'const column = ', $index)" /><xsl:if test="rows &gt; 1"><xsl:value-of select="concat(' % ', number(columns))" /></xsl:if><xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="rows &gt; 1">
      <xsl:value-of select="concat($indent, 'const row = ')" />
      <xsl:choose>
        <xsl:when test="columns &gt; 1"><xsl:value-of select="concat('Math.floor(index / ', number(columns), ')')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$index" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat($indent, $one, '.x = ')" /><xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
    <xsl:value-of select="concat(';&#10;', $indent, $one, '.y = ')" /><xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
    <xsl:if test="count(. | $moving) = count($moving)">
      <xsl:value-of select="concat(';&#10;', $indent, $one, '.velocityX = ')" /><xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
      <xsl:value-of select="concat(';&#10;', $indent, $one, '.velocityY = ')" /><xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
    </xsl:if>
    <xsl:text>;&#10;</xsl:text>
    <xsl:apply-templates select="." mode="turned-back"><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="carry-back"><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="foot-back"><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
  </xsl:template>

  <xsl:template match="object | member" mode="back">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:for-each select="(variables/variable | self::member/parent::group/variables/variable[not(@name = current()/variables/variable/@name)])[.//random]">
      <xsl:sort select="@name" />
      <xsl:value-of select="concat('  ', $it, '.')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:choose>
      <xsl:when test="self::object[not(sprite)]" />
      <xsl:when test="(self::object | self::member/parent::group)/pivot"><xsl:apply-templates select="." mode="hang-again"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:when>
      <xsl:when test="count(. | $placed-by-size) = count($placed-by-size)"><xsl:value-of select="concat('  ', $it, '.place();&#10;')" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('  ', $it, '.x = ')" />
        <xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
        <xsl:text>;&#10;</xsl:text>
        <xsl:if test="not(self::member/position/y/@update = 'live')">
          <xsl:value-of select="concat('  ', $it, '.y = ')" />
          <xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
          <xsl:text>;&#10;</xsl:text>
        </xsl:if>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="count((self::object | self::member/parent::group) | $moving) = count($moving)">
      <!-- one a held key moves, put back by a bare <reset />, goes on as the key says -->
      <xsl:variable name="keys"><xsl:if test="(. | ancestor::group)/*[self::collisions or self::actions or self::timers]//reset[not(@*)]"><xsl:apply-templates select="." mode="steering-keys" /></xsl:if></xsl:variable>
      <xsl:variable name="indent">
        <xsl:text>  </xsl:text>
        <xsl:if test="$keys != ''"><xsl:text>  </xsl:text></xsl:if>
      </xsl:variable>
      <xsl:if test="$keys != ''"><xsl:value-of select="concat('  if (![', $keys, '].some(key =&gt; held.has(key))) {&#10;')" /></xsl:if>
      <xsl:value-of select="concat($indent, $it, '.velocityX = ')" />
      <xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
      <xsl:value-of select="concat(';&#10;', $indent, $it, '.velocityY = ')" />
      <xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
      <xsl:text>;&#10;</xsl:text>
      <xsl:if test="$keys != ''"><xsl:text>  }&#10;</xsl:text></xsl:if>
    </xsl:if>
    <xsl:apply-templates select="." mode="turned-back"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="carry-back"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="foot-back"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="body-back"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
  </xsl:template>

  <!-- resetBall, and startBall for the whole of it -->
  <xsl:template match="object | member | group" mode="start-name">
    <xsl:variable name="one"><xsl:if test="self::group"><xsl:apply-templates select="." mode="own-one" /></xsl:if></xsl:variable>
    <xsl:variable name="shared"><xsl:if test="self::group"><xsl:apply-templates select="parent::group" mode="starts-alike" /></xsl:if></xsl:variable>
    <xsl:variable name="it">
      <xsl:choose>
        <xsl:when test="$shared = 'true'"><xsl:apply-templates select=".." mode="one" /></xsl:when>
        <xsl:when test="$one != '' and $one != 'thing'"><xsl:value-of select="$one" /></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="called" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('reset ', $it)" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="object | member | group" mode="begin-name">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('start ', $it)" /></xsl:call-template>
  </xsl:template>

  <!-- As the page loads, each is started once. -->
  <xsl:template name="starting">
    <xsl:text>&#10;</xsl:text>
    <xsl:for-each select="($started | $begun | $begun-groups[descendant-or-self::group[count(. | $going) = count($going)]])[count(. | $scene-things) != count($scene-things)]">
      <xsl:choose>
        <xsl:when test="self::group or count(. | $begun) = count($begun)"><xsl:apply-templates select="." mode="begin-name" /></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="start-name" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:apply-templates select="$maps[not(@in)]" mode="begin" />
    <xsl:call-template name="first-scene" />
    <xsl:if test="$holders"><xsl:text>dealOut();&#10;</xsl:text></xsl:if>
    <xsl:if test="$pips-read"><xsl:text>countPips();&#10;</xsl:text></xsl:if>
    <xsl:if test="$turn-begins"><xsl:text>startTurns();&#10;</xsl:text></xsl:if>
    <xsl:if test="$kept"><xsl:text>remember();&#10;</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
