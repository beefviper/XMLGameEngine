<?xml version="1.0" encoding="UTF-8"?>
<!-- inputs.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Keys and actions. An action is a function of the object that has it
     (paddleUp); an input runs it. A <move> is held: as its key goes down or up
     the object's speed along that line is made again from the keys held (steer),
     and a speed it had there is gone. Anything else is done once, as the key goes
     down (press): of an action with a <move> too, in a function of its own
     (playerUpPressed). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/inputs | states/inputs | inputs/input[not(ancestor::seat)] | input/@button | input/button" mode="knows" />
  <xsl:template match="actions | actions/action | action/@name" mode="knows" />
  <!-- The mouse: an input of where it is, each way of its own. -->
  <xsl:template match="input/@axis" mode="knows">
    <xsl:variable name="as-mouse" select="../../input[@axis = concat('mouse', substring-after(current(), 'pad1'))]/trigger" />
    <xsl:choose>
      <xsl:when test=". = 'mouse.x' or . = 'mouse.y'" />
      <!-- the stick does what the mouse does -->
      <xsl:when test="starts-with(., 'pad1.') and $as-mouse/@object = ../trigger/@object and $as-mouse/@action = ../trigger/@action" />
      <xsl:otherwise><xsl:value-of select="concat('the axis ', .)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="parent::input[button or @button or *[not(self::trigger)]]">with something other than an action</xsl:if>
    <xsl:if test="ancestor::seat and not($in-turn) or not(ancestor::state)">of a seat, or in the inputs of every state</xsl:if>
  </xsl:template>
  <xsl:template match="input[@axis]/trigger" mode="knows" priority="2">
    <xsl:if test="not(//objects//*[self::object or self::member or self::group[turns]][@name = current()/@object]/ancestor-or-self::*[self::object or self::group]/actions/action[@name = current()/@action][track and not(*[not(self::track)])])">of an action that does more than track</xsl:if>
  </xsl:template>
  <xsl:template match="input[not(@axis)]/trigger[//action[@name = current()/@action]/track]" mode="knows" priority="2">of a &lt;track /&gt; by a key</xsl:template>

  <!-- The moment a key answers at: as it goes down, all the while it is down, or as
       it is let go. -->
  <xsl:template match="input/@on" mode="knows">
    <xsl:choose>
      <xsl:when test=". != 'hold' and . != 'release' and . != 'press'"><xsl:value-of select="." /></xsl:when>
      <xsl:when test="not($staged)">with one state only</xsl:when>
      <xsl:when test=". != 'press' and ../trigger/@action = $holding/@name">of a &lt;move&gt;, which goes on while a key is held</xsl:when>
      <xsl:when test=". = 'hold' and ../trigger[@action = $inputs[count(.. | $while-down) != count($while-down) and count(. | $while-down) != count($while-down)]/trigger/@action][//action[@name = current()/../trigger/@action][inc or dec]]">that adds as long as it is held, and does something else as another key goes down</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="while-down" select="$inputs/../input[@on = 'hold']" />
  <!-- what these add is so much a second -->
  <xsl:variable name="adding" select="//actions/action[inc or dec][@name = $while-down/trigger/@action]" />
  <xsl:template match="inc | dec" mode="a-second"><xsl:if test="count(.. | $adding | $while-down) = count($adding | $while-down)"> * seconds</xsl:if></xsl:template>
  <xsl:variable name="let-go" select="$inputs/../input[@on = 'release'] | $inputs[trigger/@action = $key-steps/@name]" />

  <!-- An action a touch or a timer of its own runs, of the thing itself. -->
  <xsl:template match="hears/trigger[not(@object)] | collision/trigger[not(@object)] | timer/trigger[not(@object)] | action/trigger[not(@object)] | condition/trigger[not(@object)] | otherwise/trigger[not(@object)]" mode="knows">
    <xsl:variable name="doer" select="ancestor::*[self::object or self::group][not(current()/@who = 'other')] | $kinds[current()/@who = 'other'][ancestor-or-self::*[@class][1]/@class = current()/ancestor::collision/@class or ancestor-or-self::*/@name = current()/ancestor::collision/@object]/ancestor-or-self::*" />
    <xsl:if test="not($doer/actions/action[@name = current()/@action][not(move or track)]) and not(count(. | $each-its-own) = count($each-its-own))">of an action it cannot find, or one held</xsl:if>
    <xsl:variable name="lacks"><xsl:if test="count(. | $each-its-own) = count($each-its-own)"><xsl:apply-templates select="." mode="each-lacks" /></xsl:if></xsl:variable>
    <xsl:if test="$lacks = 'true'">of an action that some of them do not have</xsl:if>
  </xsl:template>

  <!-- An action that each kind in a family has of its own: every record says which
       function that is (scatter: gingerScatter). -->
  <xsl:variable name="one-each" select="$families/*[self::group or self::object][not(group or object)]/actions/action[@name = (../../preceding-sibling::* | ../../following-sibling::*)/actions/action/@name]" />
  <xsl:variable name="each-its-own" select="//trigger[@object = $families/@name][@action = $one-each/@name] | $families/*[self::actions or self::collisions]//trigger[not(@object or @who or @class)][@action = $one-each/@name]" />
  <xsl:template match="trigger[@object]" mode="each-lacks"><xsl:value-of select="boolean(//objects//group[@name = current()/@object]//*[self::group or self::object][not(group or object)][not(actions/action/@name = current()/@action)])" /></xsl:template>
  <xsl:template match="trigger" mode="each-lacks"><xsl:value-of select="boolean(ancestor::group[1]//*[self::group or self::object][not(group or object)][not(actions/action/@name = current()/@action)])" /></xsl:template>
  <xsl:template match="object | group" mode="own-actions">
    <xsl:param name="indent" />
    <xsl:variable name="kind" select="." />
    <xsl:for-each select="actions/action[@name = $each-its-own/@action]">
      <xsl:value-of select="$indent" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>: </xsl:text><xsl:apply-templates select="$kind" mode="function-name"><xsl:with-param name="does" select="@name" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="input/trigger | hears/trigger[@object] | timer/trigger[@object] | collision/trigger[@object] | action/trigger[@object] | condition/trigger[@object] | otherwise/trigger[@object]" mode="knows">
    <xsl:if test="not(//objects//*[@name = current()/@object]/ancestor-or-self::*[self::object or self::group]/actions/action[@name = current()/@action]) and not(count(. | $each-its-own) = count($each-its-own))">of an action or an object it cannot find</xsl:if>
    <xsl:if test="//action[@name = current()/@action][move] and //action[@name = current()/@action][not(move)]">of an action held for one object and not for another</xsl:if>
    <xsl:if test="not(parent::input) and //action[@name = current()/@action][move]">of a &lt;move&gt;, which goes on while a key is held</xsl:if>
  </xsl:template>
  <xsl:template match="trigger/@object | trigger/@action" mode="knows" />
  <!-- object="dice.3": the third of a group -->
  <xsl:template match="trigger[number(substring-after(@object, '.')) &gt;= 1][not(@from or @who)]" mode="knows" priority="3">
    <xsl:if test="not($kinds/self::group[columns or rows][not(columns and rows)][@name = substring-before(current()/@object, '.')]/actions/action[@name = current()/@action][not(move or track)])">of an action or an object it cannot find</xsl:if>
  </xsl:template>
  <xsl:template match="trigger[number(substring-after(@object, '.')) &gt;= 1][not(@from or @who)]" mode="do" priority="3">
    <xsl:variable name="group" select="$kinds/self::group[@name = substring-before(current()/@object, '.')]" />
    <xsl:apply-templates select="$group" mode="function-name"><xsl:with-param name="does" select="@action" /></xsl:apply-templates>
    <xsl:text>(</xsl:text><xsl:apply-templates select="$group" mode="called" /><xsl:value-of select="concat('[', substring-after(@object, '.') - 1, ']);')" />
  </xsl:template>
  <!-- from=: only while it shows that look -->
  <xsl:template match="trigger[@object]/@from" mode="knows">
    <xsl:if test="count(.. | $held | $going-on) = count($held | $going-on) or ../@action = //action[thrust]/@name">of what goes on while a key is held</xsl:if>
    <xsl:if test="$driven[@object = current()/../@object][not(@from = current())] and ../@action = $driving/@name">for some of what the keys that are held do to it</xsl:if>
    <xsl:if test="not(//objects//*[@name = current()/../@object][sprite[2] or .//sprite[2]])">of what has one look only</xsl:if>
  </xsl:template>
  <!-- who="other": the action of what is touched, one of a single kind -->
  <xsl:template match="trigger/@who[. = 'group']" mode="knows" priority="2">
    <xsl:if test="not(ancestor::group)">of no group</xsl:if>
  </xsl:template>
  <xsl:template match="collision/trigger/@who | collision//condition/trigger/@who" mode="knows">
    <xsl:variable name="has" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/ancestor::collision/@class or ancestor-or-self::*/@name = current()/ancestor::collision/@object]/ancestor-or-self::*/actions/action[@name = current()/../@action]" />
    <xsl:if test=". != 'other'"><xsl:value-of select="." /></xsl:if>
    <xsl:if test="count($has) &gt; 1">that is a different one for each</xsl:if>
  </xsl:template>

  <!-- The keys of the state, and those every state shares that it does not take. -->
  <xsl:variable name="bound" select="$states/inputs//input[not(@axis)]" />
  <xsl:variable name="pointed" select="$states/inputs//input[@axis]" />
  <xsl:variable name="pointed-by-stick" select="$pointed[starts-with(@axis, 'pad')]" />
  <xsl:variable name="shared" select="/game/states/inputs/input[not(@button = $bound/@button or @button = $bound/button or button = $bound/@button or button = $bound/button)]" />
  <xsl:variable name="inputs" select="$bound | $shared" />
  <xsl:template match="states/inputs/input[@button = //state/inputs//button or @button = //state/inputs//input/@button or button = //state/inputs//button or button = //state/inputs//input/@button]" mode="knows" priority="2">
    <xsl:if test="$staged">of a key that a state takes too</xsl:if>
  </xsl:template>
  <xsl:template match="states/inputs/input/trigger" mode="knows" priority="2">
    <xsl:if test="$staged">in the inputs of every state</xsl:if>
  </xsl:template>

  <xsl:variable name="pads" select="boolean($entries or $menus or $talks or $pointed-by-stick or $inputs/@button[starts-with(., 'pad')] or $inputs/button[starts-with(., 'pad')])" />

  <!-- What a held key goes on doing, and what a press does once. -->
  <xsl:variable name="holding" select="//action[move][not(ancestor::map[cells])]" />
  <xsl:variable name="held" select="$inputs/trigger[@action = $holding/@name]" />
  <!-- held, and something else that is done once -->
  <xsl:variable name="held-and-more" select="//action[move][*[not(self::move)]][not(ancestor::map[cells])]" />
  <xsl:variable name="pressed" select="$inputs[not(@on = 'hold' or @on = 'release')]/*[not(self::button or self::letters or self::people and not($people-asked))][count(. | $held) != count($held) or @action = $held-and-more/@name][count(. | $driven) != count($driven)]" />
  <!-- keys that move what a rule puts back, or stops one way of two, while they are down -->
  <xsl:variable name="stopped-one-way" select="$objects[ancestor-or-self::*/collisions/collision[not(@edge)]//stick][ancestor-or-self::*/actions/action/move[@direction = 'left' or @direction = 'right']][ancestor-or-self::*/actions/action/move[@direction = 'up' or @direction = 'down']]" />
  <xsl:variable name="put-back" select="//reset/@object | $pushed-out/@name | $stopped-one-way/@name" />
  <xsl:variable name="steering-on" select="$held[@object = //*[self::object or self::group or self::member][@name = $put-back]/descendant-or-self::*/@name]" />
  <!-- A way told to what walks a map, told again while its key is down. -->
  <xsl:variable name="going-on" select="$inputs[not(@on = 'hold' or @on = 'release')]/trigger[@action = $walkers/ancestor-or-self::*/actions/action[go]/@name]" />
  <xsl:template match="action[move[@direction = 'left' or @direction = 'right']][move[@direction = 'up' or @direction = 'down']]" mode="knows" priority="3">going both across and up or down</xsl:template>
  <xsl:template match="action[move][thrust or turn or go or climb or swing or track]" mode="knows" priority="2">with a &lt;move&gt; and something else that is held</xsl:template>

  <xsl:template name="actions">
    <xsl:for-each select="//actions/action[count(. | $driving) != count($driving)]">
      <xsl:choose>
        <xsl:when test="count(. | $held-and-more) = count($held-and-more)">
          <xsl:apply-templates select="." mode="action-function"><xsl:with-param name="does" select="@name" /><xsl:with-param name="things" select="move" /></xsl:apply-templates>
          <xsl:apply-templates select="." mode="action-function"><xsl:with-param name="does" select="concat(@name, ' pressed')" /><xsl:with-param name="things" select="*[not(self::move)]" /></xsl:apply-templates>
        </xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="action-function"><xsl:with-param name="does" select="@name" /></xsl:apply-templates></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="action" mode="action-function">
    <xsl:param name="does" />
    <xsl:param name="things" select="*" />
    <xsl:variable name="kind" select="../.." />
    <xsl:variable name="one"><xsl:apply-templates select="$kind" mode="one" /></xsl:variable>
    <xsl:text>&#10;function </xsl:text>
    <xsl:apply-templates select="$kind" mode="function-name"><xsl:with-param name="does" select="$does" /></xsl:apply-templates>
    <xsl:value-of select="concat('(', $one, substring(', axis, at', 1, 10 * boolean(track)), substring(', seconds', 1, 9 * (count(. | $adding) = count($adding))), substring(', letter', 1, 8 * boolean(type)), ') {&#10;')" />
    <xsl:choose>
      <xsl:when test="$inputs/trigger[otherwise]/@action = @name"><xsl:apply-templates select="." mode="telling"><xsl:with-param name="things" select="$things" /><xsl:with-param name="it" select="$one" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:call-template name="commands"><xsl:with-param name="things" select="$things" /><xsl:with-param name="it" select="$one" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- every one of its group, itself too -->
  <xsl:template match="trigger[@who = 'group']" mode="do" priority="4">
    <xsl:param name="it" />
    <xsl:text>for (const mate of </xsl:text><xsl:call-template name="mates-of"><xsl:with-param name="it" select="$it" /></xsl:call-template><xsl:text>) </xsl:text>
    <xsl:variable name="may-be-out"><xsl:apply-templates select="." mode="may-be-out"><xsl:with-param name="object" select="ancestor::group[1]" /></xsl:apply-templates></xsl:variable>
    <xsl:if test="$may-be-out = 'true'">if (mate.visible) </xsl:if>
    <xsl:apply-templates select="ancestor::group[actions/action[@name = current()/@action]][1]" mode="function-name"><xsl:with-param name="does" select="@action" /></xsl:apply-templates>
    <xsl:text>(mate);</xsl:text>
  </xsl:template>

  <!-- The list of the group a thing is in: of several groups that share a rule, each
       of them says which is its own. -->
  <xsl:variable name="mated" select="$kinds/self::group[ancestor-or-self::group[.//*[@who = 'group']][.//group]]" />
  <xsl:template name="mates-of">
    <xsl:param name="it" />
    <xsl:variable name="group" select="ancestor::*[self::object or self::group][1]" />
    <xsl:choose>
      <xsl:when test="$group/group or $group/object"><xsl:value-of select="concat($it, '.mates()')" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$group" mode="called" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="collision//trigger[@who = 'other']" mode="do" priority="3">
    <xsl:apply-templates select="($kinds[ancestor-or-self::*[@class][1]/@class = current()/ancestor::collision/@class or ancestor-or-self::*/@name = current()/ancestor::collision/@object]/ancestor-or-self::*[actions/action[@name = current()/@action]])[1]" mode="function-name"><xsl:with-param name="does" select="@action" /></xsl:apply-templates>
    <xsl:text>(other);</xsl:text>
  </xsl:template>
  <!-- <trigger class> with <here /> or <around>: the action of those in the cell it
       is in, or in those about it. What they do may lead on to it again, and ends
       only as each asks first whether it is to. -->
  <xsl:template match="action//trigger[@class][here or around or beside]" mode="knows" priority="4">
    <xsl:variable name="others" select="$maps/*[@class = current()/@class]" />
    <xsl:variable name="its" select="$others/actions/action[@name = current()/@action]" />
    <xsl:choose>
      <xsl:when test="not(ancestor::map)">by a thing that stands in no cell</xsl:when>
      <xsl:when test="beside and ancestor::map/cells/*">beside a cell that is not square</xsl:when>
      <xsl:when test="count($its) != 1 or count($others) != 1">of an action it cannot find</xsl:when>
      <xsl:when test="(around or beside) and $its/*[not(self::condition)]">of what does not ask first</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="trigger[here or around or beside]/@class | trigger/here | trigger/around" mode="knows" />
  <xsl:template match="trigger[@class][here or around or beside]" mode="do" priority="5">
    <xsl:param name="it" />
    <xsl:variable name="others" select="$maps/*[@class = current()/@class]" />
    <xsl:variable name="one"><xsl:apply-templates select="$others" mode="one" /></xsl:variable>
    <xsl:variable name="each"><xsl:choose><xsl:when test="$one = $it">each</xsl:when><xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:value-of select="concat('for (const ', $each, ' of ')" />
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$others" /></xsl:call-template>
    <xsl:value-of select="concat('.filter(', $each, ' =&gt; ')" />
    <xsl:apply-templates select="." mode="counts-if"><xsl:with-param name="each" select="$each" /><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:text>)) </xsl:text>
    <xsl:apply-templates select="$others" mode="function-name"><xsl:with-param name="does" select="@action" /></xsl:apply-templates>
    <xsl:value-of select="concat('(', $each, ');')" />
  </xsl:template>
  <xsl:template match="trigger[not(@object)]" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:choose>
      <xsl:when test="count(. | $each-its-own) = count($each-its-own)"><xsl:value-of select="concat($it, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@action" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="ancestor::*[self::object or self::group][actions/action[@name = current()/@action]][1]" mode="function-name"><xsl:with-param name="does" select="@action" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('(', $it, ');')" />
  </xsl:template>

  <!-- All that one key does, a line each; after <out /> only once everyone is. -->
  <xsl:template name="done-together">
    <xsl:param name="does" />
    <xsl:choose>
      <xsl:when test="$does/self::out"><xsl:call-template name="commands"><xsl:with-param name="things" select="$does" /><xsl:with-param name="indent" select="'    '" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:for-each select="$does"><xsl:text>    </xsl:text><xsl:apply-templates select="." mode="do" /><xsl:text>&#10;</xsl:text></xsl:for-each></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- <trigger>: the action's function, given the object, or each of a group. One
       that is out of play does nothing. -->
  <xsl:template match="input/trigger/otherwise" mode="knows"><xsl:if test="../@from and (../following-sibling::* | ../preceding-sibling::*[not(self::button)])[not(self::trigger[@from][not(@object = current()/../@object and @from = current()/../@from)])] or ../../@axis">beside something else</xsl:if></xsl:template>
  <xsl:template match="trigger" mode="may-be-out">
    <xsl:param name="object" select="//objects//*[self::object or self::member or self::group][@name = current()/@object]" />
    <xsl:value-of select="boolean($object/descendant-or-self::*[count((. | self::member/parent::group) | $dying) = count($dying) or count(. | $dying) = count($dying)])" />
  </xsl:template>
  <xsl:template match="trigger" mode="do">
    <xsl:param name="object" select="//objects//*[self::object or self::member or self::group][@name = current()/@object]" />
    <xsl:param name="asked" select="false()" />
    <xsl:param name="look-asked" select="false()" />
    <xsl:param name="steering" select="false()" />
    <xsl:param name="joined" select="false()" />
    <xsl:variable name="may-be-out"><xsl:apply-templates select="." mode="may-be-out"><xsl:with-param name="object" select="$object" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="one"><xsl:apply-templates select="$object[self::group]" mode="one" /></xsl:variable>
    <!-- of players, the one that answers (turns.xsl) -->
    <xsl:variable name="player" select="ancestor::input and $object/turns" />
    <xsl:variable name="answers" select="$player and not(@from or $asked or parent::otherwise)" />
    <xsl:if test="$answers"><xsl:value-of select="concat('if (', $one, substring(') ', 1, 2 * not(otherwise)))" /></xsl:if>
    <xsl:if test="$object[self::group] and not($player)">
      <xsl:value-of select="concat('for (const ', $one, ' of ')" /><xsl:choose><xsl:when test="$object/shape"><xsl:value-of select="concat($in-play, '()')" /></xsl:when><xsl:when test="count($object | $whole-kinds) = count($whole-kinds)"><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$object" /></xsl:call-template></xsl:when><xsl:otherwise><xsl:apply-templates select="$object" mode="called" /></xsl:otherwise></xsl:choose><xsl:text>) </xsl:text>
    </xsl:if>
    <xsl:if test="$may-be-out = 'true' and not($asked) and not($steering)">
      <xsl:text>if (</xsl:text>
      <xsl:choose>
        <xsl:when test="$one != ''"><xsl:value-of select="$one" /></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="$object" mode="called" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>.visible) </xsl:text>
    </xsl:if>
    <!-- the next one is of another look: { } about this one's own if -->
    <xsl:variable name="another-look" select="boolean(otherwise and @from and not($look-asked) and following-sibling::*[1]/self::trigger[@from != current()/@from][@object = current()/@object])" />
    <xsl:if test="@from and not($look-asked)">
      <!-- the look it has as the key is pressed: not one that the trigger before gave it -->
      <xsl:if test="($one = '' or $player) and $may-be-out != 'true' and preceding-sibling::*[1]/self::trigger[@from != current()/@from][@object = current()/@object]">else </xsl:if>
      <xsl:text>if (</xsl:text>
      <xsl:choose>
        <xsl:when test="$one != ''"><xsl:value-of select="concat($one, substring($if-any, 1, number(boolean($player))), '.look')" /></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="$object" mode="called" />.look</xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat(&quot; === '&quot;, @from, &quot;'&quot;, substring(') ', 1, 2 * (not(otherwise) or $another-look)), substring('{ if (!', 1, 7 * $another-look))" />
    </xsl:if>
    <xsl:if test="otherwise and not($another-look)"><xsl:choose><xsl:when test="$joined or $answers or @from and not($look-asked)"> &amp;&amp; !</xsl:when><xsl:otherwise>if (!</xsl:otherwise></xsl:choose></xsl:if>
    <xsl:if test="count(. | $each-its-own) = count($each-its-own)"><xsl:value-of select="concat($one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@action" /></xsl:call-template></xsl:if>
    <xsl:apply-templates select="$object[count(current() | $each-its-own) != count($each-its-own)]/ancestor-or-self::*[self::object or self::group][actions/action[@name = current()/@action]][1]" mode="function-name"><xsl:with-param name="does" select="concat(@action, substring(' pressed', 1, 8 * (not($steering) and @action = $held-and-more/@name)))" /></xsl:apply-templates>
    <xsl:text>(</xsl:text>
    <xsl:choose>
      <xsl:when test="$one != ''"><xsl:value-of select="$one" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$object" mode="called" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$adding[@name = current()/@action]">, seconds</xsl:if>
    <xsl:if test="//action[@name = current()/@action]/type"><xsl:choose><xsl:when test="ancestor::action/type">, letter</xsl:when><xsl:otherwise>, key.at(-1)</xsl:otherwise></xsl:choose></xsl:if>
    <xsl:text>)</xsl:text>
    <xsl:choose>
      <xsl:when test="otherwise/*[2]">
        <xsl:text>) {&#10;</xsl:text>
        <xsl:call-template name="commands"><xsl:with-param name="things" select="otherwise/*" /><xsl:with-param name="indent" select="'    '" /></xsl:call-template>
        <xsl:text>  }</xsl:text>
      </xsl:when>
      <xsl:when test="otherwise"><xsl:text>) </xsl:text><xsl:apply-templates select="otherwise/*" mode="do" /></xsl:when>
      <xsl:otherwise>;</xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$another-look"> }</xsl:if>
  </xsl:template>

  <!-- Every key that moves an object, for its reset: 'KeyA', 'ArrowLeft' -->
  <xsl:template match="object | member" mode="steering-keys">
    <xsl:param name="among" select="$held" />
    <xsl:variable name="names" select="@name | parent::group/@name" />
    <xsl:call-template name="key-list"><xsl:with-param name="triggers" select="$among[@object = $names]" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="key-list">
    <xsl:param name="triggers" />
    <xsl:for-each select="$triggers/../@button | $triggers/../button">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>'</xsl:text><xsl:apply-templates select="." mode="key-code" /><xsl:text>'</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- One object along one line: its speed from the keys now held. -->
  <xsl:template match="object | member" mode="steer">
    <xsl:param name="among" />
    <xsl:param name="speed" />
    <xsl:param name="one-way" />
    <xsl:param name="other-way" />
    <xsl:variable name="it" select="." />
    <xsl:variable name="names" select="@name | parent::group/@name" />
    <xsl:variable name="actions" select="(. | ancestor::group)/actions/action[move[@direction = $one-way or @direction = $other-way]]" />
    <xsl:variable name="triggers" select="$among[@object = $names][@action = $actions/@name]" />
    <xsl:if test="$triggers">
      <xsl:variable name="moving"><xsl:call-template name="key-list"><xsl:with-param name="triggers" select="$triggers" /></xsl:call-template></xsl:variable>
      <xsl:text>  if (</xsl:text>
      <xsl:choose>
        <xsl:when test="contains($moving, ',')"><xsl:value-of select="concat('[', $moving, '].includes(key)')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('key === ', $moving)" /></xsl:otherwise>
      </xsl:choose>
      <xsl:variable name="footed" select="$one-way = 'left' and count((self::object | self::member/parent::group) | $footed) = count($footed)" />
      <xsl:if test="count((. | self::member/parent::group) | $dying) = count($dying) or count(. | $dying) = count($dying)">
        <xsl:text> &amp;&amp; </xsl:text>
        <!-- one that is out wants nothing any more once its key is let go -->
        <xsl:choose>
          <xsl:when test="$footed">(<xsl:apply-templates select="." mode="called" />.visible || !held.has(key))</xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." mode="called" />.visible</xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:text>) {&#10;    </xsl:text>
      <xsl:apply-templates select="." mode="called" />
      <xsl:choose>
        <xsl:when test="$footed">.wantedX = 0;&#10;</xsl:when>
        <xsl:when test="$one-way = 'left' and (. | ancestor::group)/body/upright">.body.walks = 0;&#10;</xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('.', $speed, ' = 0;&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:for-each select="$triggers">
        <xsl:text>    if (</xsl:text>
        <xsl:for-each select="../@button | ../button">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:text>held.has('</xsl:text><xsl:apply-templates select="." mode="key-code" /><xsl:text>')</xsl:text>
        </xsl:for-each>
        <xsl:text>) </xsl:text><xsl:apply-templates select="." mode="do"><xsl:with-param name="object" select="$it" /><xsl:with-param name="steering" select="true()" /></xsl:apply-templates><xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="$footed and not((. | parent::group)/grip)">
        <xsl:variable name="called"><xsl:apply-templates select="." mode="called" /></xsl:variable>
        <xsl:value-of select="concat('    if (!', $called, '.jumping) ', $called, '.velocityX = ', $called, '.wantedX;&#10;')" />
      </xsl:if>
      <xsl:text>  }&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- A key went down or up: what each thing it moves does now. -->
  <xsl:template name="steering">
    <xsl:param name="among" />
    <xsl:for-each select="$objects">
      <xsl:apply-templates select="." mode="steer"><xsl:with-param name="among" select="$among" /><xsl:with-param name="speed" select="'velocityX'" /><xsl:with-param name="one-way" select="'left'" /><xsl:with-param name="other-way" select="'right'" /></xsl:apply-templates>
      <xsl:apply-templates select="." mode="steer"><xsl:with-param name="among" select="$among" /><xsl:with-param name="speed" select="'velocityY'" /><xsl:with-param name="one-way" select="'up'" /><xsl:with-param name="other-way" select="'down'" /></xsl:apply-templates>
    </xsl:for-each>
  </xsl:template>

  <!-- Of two that are down the later one has its say last: the letters go by the
       alphabet. -->
  <!-- if (held.has('KeyA') || held.has('ArrowLeft')) what it does while it is down -->
  <xsl:template match="input" mode="if-down">
    <xsl:param name="keys" />
    <xsl:variable name="does" select="*[not(self::button or self::letters)][count(. | $entered-next) != count($entered-next)]" />
    <xsl:variable name="look"><xsl:apply-templates select="." mode="look-needed"><xsl:with-param name="does" select="$does" /></xsl:apply-templates></xsl:variable>
    <xsl:variable name="several" select="$look != '' and count(@button | button) &gt; 1" />
    <xsl:text>  if (</xsl:text><xsl:if test="$several">(</xsl:if>
    <xsl:for-each select="@button | button">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="concat($keys, &quot;.has('&quot;)" /><xsl:apply-templates select="." mode="key-code" /><xsl:text>')</xsl:text>
    </xsl:for-each>
    <xsl:if test="$several">)</xsl:if><xsl:value-of select="$look" />
    <xsl:text>) </xsl:text>
    <xsl:choose>
      <xsl:when test="$does[2]">
        <xsl:text>{&#10;</xsl:text>
        <xsl:call-template name="done-together"><xsl:with-param name="does" select="$does" /></xsl:call-template>
        <xsl:text>  }</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$does" mode="do"><xsl:with-param name="look-asked" select="$look != ''" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:text>&#10;</xsl:text>
  </xsl:template>
  <!-- && arrow.look === 'ready' -->
  <xsl:template match="input" mode="look-needed">
    <xsl:param name="does" />
    <xsl:variable name="object" select="//objects//*[self::object or self::member or self::group[turns]][@name = $does[self::trigger]/@object]" />
    <xsl:if test="count($does) = 1 and $does/@from and $object">
      <xsl:text> &amp;&amp; </xsl:text><xsl:choose><xsl:when test="$object/turns"><xsl:value-of select="concat($player, $if-any)" /></xsl:when><xsl:otherwise><xsl:apply-templates select="$object" mode="called" /></xsl:otherwise></xsl:choose><xsl:value-of select="concat(&quot;.look === '&quot;, $does/@from, &quot;'&quot;)" />
    </xsl:if>
  </xsl:template>

  <!-- if (key === 'KeyA') what it does as it goes down, or as it is let go -->
  <xsl:template match="input" mode="press">
    <xsl:param name="let-go" select="false()" />
    <xsl:variable name="does" select="(*[count(. | $pressed) = count($pressed)] | *[$let-go][not(self::button or self::letters)])[count(. | $entered-next) != count($entered-next)]" />
    <xsl:if test="$does">
      <!-- key === 'Space' && player.visible -->
      <xsl:variable name="object" select="//objects//*[self::object or self::member][not($does[2])][@name = $does[self::trigger]/@object]" />
      <xsl:variable name="out"><xsl:if test="$object"><xsl:apply-templates select="$does" mode="may-be-out" /></xsl:if></xsl:variable>
      <xsl:variable name="look"><xsl:apply-templates select="." mode="look-needed"><xsl:with-param name="does" select="$does" /></xsl:apply-templates></xsl:variable>
      <!-- key === 'Space' && !handLay(hand)) what it does otherwise -->
      <xsl:variable name="joined" select="count($does) = 1 and $does/otherwise and $does/@object = ($object | $turn-takers)/@name" />
      <xsl:variable name="by-player" select="count($does) = 1 and $does/@object = $turn-takers/@name and $look = ''" />
      <xsl:variable name="several" select="($out = 'true' or $look != '' or $joined or $by-player) and count(@button | button) &gt; 1" />
      <xsl:text>  if (</xsl:text><xsl:if test="$several">(</xsl:if>
      <xsl:for-each select="@button | button">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:text>key === '</xsl:text><xsl:apply-templates select="." mode="key-code" /><xsl:text>'</xsl:text>
      </xsl:for-each>
      <xsl:if test="letters">/^Key[A-Z]$/.test(key)</xsl:if>
      <xsl:if test="$several">)</xsl:if>
      <xsl:if test="$out = 'true'"> &amp;&amp; <xsl:apply-templates select="$object" mode="called" />.visible</xsl:if>
      <xsl:if test="$by-player"><xsl:value-of select="concat(' &amp;&amp; ', $player)" /></xsl:if>
      <xsl:value-of select="$look" />
      <xsl:if test="not($joined)"><xsl:text>) </xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$joined"><xsl:apply-templates select="$does" mode="do"><xsl:with-param name="asked" select="true()" /><xsl:with-param name="look-asked" select="true()" /><xsl:with-param name="joined" select="true()" /></xsl:apply-templates></xsl:when>
        <xsl:when test="$out = 'true' or $look != '' or $by-player"><xsl:apply-templates select="$does" mode="do"><xsl:with-param name="asked" select="$out = 'true' or $by-player" /><xsl:with-param name="look-asked" select="$look != ''" /></xsl:apply-templates></xsl:when>
        <xsl:when test="$does[2]">
          <xsl:text>{&#10;</xsl:text>
          <xsl:call-template name="done-together"><xsl:with-param name="does" select="$does" /></xsl:call-template>
          <xsl:text>  }</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:apply-templates select="$does" mode="do" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="keys">
    <xsl:if test="$inputs or $menus or $talks">
      <xsl:text>&#10;// The keys that are down, by where they are on the keyboard.&#10;const held = new Set();&#10;</xsl:text>
      <xsl:if test="$while-down or $let-go"><xsl:text>// Those of them pressed while the state played now was: only they do something as
// long as they are down, or when let go.
const pressedHere = new Set();
</xsl:text></xsl:if>
      <xsl:call-template name="standing" />
      <xsl:choose>
        <xsl:when test="$staged"><xsl:call-template name="keys-by-state" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="keys-of-one" /></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>

  <xsl:key name="button" match="input/@button | input/button" use="normalize-space(.)" />

  <!-- The keys the browser is not to have: 'KeyW', 'KeyS' -->
  <xsl:template name="own-keys">
    <xsl:text>
// The game's own keys do nothing else in the browser.
const keys = [</xsl:text>
    <xsl:for-each select="($inputs/@button | $inputs/button)[not(starts-with(., 'pad') or starts-with(., 'mouse.'))][generate-id() = generate-id(key('button', normalize-space(.))[1])]">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>'</xsl:text><xsl:apply-templates select="." mode="key-code" /><xsl:text>'</xsl:text>
    </xsl:for-each>
    <xsl:if test="$inputs/letters">, ...Array.from('ABCDEFGHIJKLMNOPQRSTUVWXYZ', letter =&gt; `Key${letter}`)</xsl:if>
    <xsl:text>];
</xsl:text>
    <xsl:if test="$menus"><xsl:text>const menuKeys = ['KeyW', 'KeyA', 'KeyS', 'KeyD', 'ArrowUp', 'ArrowLeft', 'ArrowDown', 'ArrowRight', 'Space', 'Enter'</xsl:text><xsl:if test="$menus-numbered">, ...Array.from('1234567890', digit =&gt; [`Digit${digit}`, `Numpad${digit}`]).flat()</xsl:if><xsl:text>];
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="keys-of-one">
    <xsl:if test="$held">
      <xsl:text>&#10;// A key went down or up: what it moves goes by the keys now held.&#10;function steer(key) {&#10;</xsl:text>
      <xsl:call-template name="steering"><xsl:with-param name="among" select="$held" /></xsl:call-template>
      <xsl:call-template name="face-ahead"><xsl:with-param name="among" select="$held" /></xsl:call-template>
      <xsl:text>}&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$pressed">
      <xsl:text>&#10;// What a key does as it goes down.&#10;function press(key) {&#10;</xsl:text>
      <xsl:apply-templates select="$inputs" mode="press" />
      <xsl:text>}&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="own-keys" />
    <xsl:text>addEventListener('keydown', event => {
  if (!keys.includes(event.code)) return;
  event.preventDefault();
  if (held.has(event.code)) return; // the keyboard repeating
  held.add(event.code);
</xsl:text>
    <xsl:if test="$held"><xsl:text>  steer(event.code);&#10;</xsl:text></xsl:if>
    <xsl:if test="$pressed"><xsl:text>  press(event.code);&#10;</xsl:text></xsl:if>
    <xsl:text>});
function letGo(key) {
  held.delete(key);
</xsl:text>
    <xsl:if test="$held"><xsl:text>  steer(key);&#10;</xsl:text></xsl:if>
    <xsl:text>}
addEventListener('keyup', event => letGo(event.code));
addEventListener('blur', () => held.forEach(letGo));
</xsl:text>
  </xsl:template>

  <xsl:variable name="letter-too" select="substring(', letter', 1, 8 * boolean($entries))" />
  <!-- Each state has its own: playingSteer, playingPress. -->
  <xsl:template name="keys-by-state">
    <xsl:for-each select="$states">
      <xsl:variable name="moves" select="inputs//trigger[count(. | $held) = count($held)]" />
      <xsl:if test="$moves">
        <xsl:text>&#10;// A key went down or up: what it moves goes by the keys now held.&#10;function </xsl:text>
        <xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'steer'" /></xsl:apply-templates><xsl:text>(key) {&#10;</xsl:text>
        <xsl:call-template name="steering"><xsl:with-param name="among" select="$moves" /></xsl:call-template>
        <xsl:call-template name="face-ahead"><xsl:with-param name="among" select="$moves" /></xsl:call-template>
        <xsl:text>}&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="inputs//input/@axis">
        <xsl:text>&#10;// The mouse</xsl:text><xsl:if test="inputs//input[starts-with(@axis, 'pad')]"> or the stick</xsl:if><xsl:text> has moved along an axis, to so many pixels.&#10;function </xsl:text>
        <xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'point'" /></xsl:apply-templates><xsl:text>(axis, at) {&#10;</xsl:text>
        <xsl:if test="inputs/seat/input/@axis"><xsl:value-of select="concat('  if (', $players, '.indexOf(onTurn()) &gt;= people) return; // the computer has the turn&#10;')" /></xsl:if>
        <xsl:call-template name="who-answers"><xsl:with-param name="triggers" select="inputs//input[@axis]/trigger" /></xsl:call-template>
        <xsl:for-each select="inputs//input[starts-with(@axis, 'mouse')]/trigger">
          <xsl:variable name="object" select="//objects//*[self::object or self::member or self::group[turns]][@name = current()/@object]" />
          <xsl:variable name="its"><xsl:choose><xsl:when test="$object/turns"><xsl:value-of select="$player" /></xsl:when><xsl:otherwise><xsl:apply-templates select="$object" mode="called" /></xsl:otherwise></xsl:choose></xsl:variable>
          <xsl:value-of select="concat(&quot;  if (axis === '&quot;, substring-after(../@axis, '.'), &quot;'&quot;, substring(concat(' &amp;&amp; ', $its), 1, 99 * boolean($object/turns)), ') ')" />
          <xsl:apply-templates select="$object/ancestor-or-self::*[self::object or self::group][actions/action[@name = current()/@action]][1]" mode="function-name"><xsl:with-param name="does" select="@action" /></xsl:apply-templates>
          <xsl:value-of select="concat('(', $its, ', axis, at);&#10;')" />
        </xsl:for-each>
        <xsl:text>}&#10;</xsl:text>
      </xsl:if>
      <xsl:variable name="goes-on" select="inputs//input[trigger[count(. | $going-on) = count($going-on)]]" />
      <xsl:if test="$goes-on">
        <xsl:text>&#10;// Another key was let go, or another state is played: what the keys still down do.&#10;function </xsl:text>
        <xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'hold'" /></xsl:apply-templates><xsl:text>() {&#10;</xsl:text>
        <xsl:apply-templates select="$goes-on" mode="if-down"><xsl:sort select="string-length((@button | button)[1]) != 1" /><xsl:sort select="substring((@button | button)[1], 1, string-length((@button | button)[1]) = 1)" /><xsl:sort select="string-length(substring-before(' space left right up down ', concat(' ', (@button | button)[1], ' ')))" data-type="number" /><xsl:with-param name="keys" select="'held'" /></xsl:apply-templates>
        <xsl:text>}&#10;</xsl:text>
      </xsl:if>
      <xsl:variable name="lasts" select="inputs//input[@on = 'hold']" />
      <xsl:if test="$lasts">
        <xsl:text>&#10;// Each frame: what a key does all the while it is down.&#10;function </xsl:text>
        <xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'while down'" /></xsl:apply-templates><xsl:text>(</xsl:text><xsl:if test="$adding or $while-down[inc or dec]">seconds</xsl:if><xsl:text>) {&#10;</xsl:text>
        <xsl:call-template name="who-answers"><xsl:with-param name="triggers" select="$lasts/trigger[@object = $turn-takers/@name]" /></xsl:call-template>
        <xsl:apply-templates select="$lasts" mode="if-down"><xsl:sort select="string-length((@button | button)[1]) != 1" /><xsl:sort select="substring((@button | button)[1], 1, string-length((@button | button)[1]) = 1)" /><xsl:sort select="string-length(substring-before(' space left right up down ', concat(' ', (@button | button)[1], ' ')))" data-type="number" /><xsl:with-param name="keys" select="'pressedHere'" /></xsl:apply-templates>
        <xsl:text>}&#10;</xsl:text>
      </xsl:if>
      <xsl:variable name="ends" select="inputs//input[@on = 'release']" />
      <xsl:variable name="steps" select="inputs//input[count(. | $let-go) = count($let-go)][not(@on)]" />
      <xsl:if test="$ends | $steps">
        <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'let go'" /></xsl:apply-templates><xsl:text>(key) {&#10;</xsl:text>
        <xsl:call-template name="who-answers"><xsl:with-param name="triggers" select="$ends/trigger" /></xsl:call-template>
        <xsl:apply-templates select="$ends" mode="press"><xsl:with-param name="let-go" select="true()" /></xsl:apply-templates>
        <xsl:for-each select="$steps">
          <xsl:variable name="object" select="$objects[@name = current()/trigger/@object]" />
          <xsl:value-of select="'  if ('" />
          <xsl:for-each select="@button | button">
            <xsl:if test="position() &gt; 1"> || </xsl:if>
            <xsl:text>key === '</xsl:text><xsl:apply-templates select="." mode="key-code" /><xsl:text>'</xsl:text>
          </xsl:for-each>
          <xsl:choose>
            <xsl:when test="$object">
              <xsl:text>) stepOff(</xsl:text><xsl:apply-templates select="$object" mode="called" />
              <xsl:value-of select="concat(&quot;, '&quot;, $object/actions/action[@name = current()/trigger/@action]/move/@direction, &quot;');&#10;&quot;)" />
            </xsl:when>
            <xsl:otherwise><xsl:value-of select="concat(&quot;) endSteps('&quot;, $pieced/actions/action[@name = current()/trigger/@action]/move/@direction, &quot;');&#10;&quot;)" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:text>}&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="inputs//input/*[count(. | $pressed) = count($pressed)]">
        <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'press'" /></xsl:apply-templates><xsl:text>(key) {&#10;</xsl:text>
        <xsl:call-template name="who-answers"><xsl:with-param name="triggers" select="inputs//input//trigger[count(ancestor-or-self::trigger[last()] | $pressed) = count($pressed)]" /></xsl:call-template>
        <xsl:apply-templates select="inputs//input" mode="press" />
        <xsl:text>}&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:if test="$steering-on or $stood"><xsl:text>
// What was put back or held up goes on as the keys still down say.
function steerOn() {
  for (const key of held) current().steer?.(key);
}
</xsl:text></xsl:if>
    <xsl:text>
// A key goes down or up, whoever presses it: the state played answers it</xsl:text>
    <xsl:if test="$entries">, unless it is
// one of a word being entered. `letter` is what it types</xsl:if>
    <xsl:value-of select="concat('.&#10;function keyChanged(key, down', $letter-too, ') {&#10;')" />
    <xsl:if test="$entries"><xsl:text>  if (askedKey(key, down, letter)) return;&#10;</xsl:text></xsl:if>
    <xsl:if test="$talks and not($seated or $in-turn or $demo)"><xsl:text>  if (talkKey(key, down)) return;&#10;</xsl:text></xsl:if>
    <xsl:if test="$menus and not($seated or $in-turn or $demo)"><xsl:text>  if (menuKey(key, down)) return;&#10;</xsl:text></xsl:if>
    <xsl:text>  if (</xsl:text><xsl:choose><xsl:when test="$stood">(held.has(key) || standing.has(key))</xsl:when><xsl:otherwise>held.has(key)</xsl:otherwise></xsl:choose><xsl:text> === down) return;
  if (down) held.add(key);
  else </xsl:text><xsl:choose><xsl:when test="$stood">{
    moveAgain();
    held.delete(key);
  }
</xsl:when><xsl:otherwise>held.delete(key);
</xsl:otherwise></xsl:choose>
    <xsl:if test="$while-down or $let-go"><xsl:text>  if (down) pressedHere.add(key);
  else </xsl:text><xsl:if test="$let-go">if (</xsl:if>pressedHere.delete(key<xsl:if test="$let-go">)) current().letGo?.(key</xsl:if><xsl:text>);
</xsl:text></xsl:if>
    <xsl:if test="$held"><xsl:text>  current().steer?.(key);&#10;</xsl:text></xsl:if>
    <xsl:if test="$steering-on or $stood"><xsl:text>  if (!down) steerOn();
</xsl:text></xsl:if>
    <xsl:if test="$pressed">
      <xsl:choose>
        <xsl:when test="$going-on"><xsl:text>  if (!down) {
    current().hold?.();
    return;
  }
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  if (!down) return;&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:apply-templates select="$shared" mode="press" />
      <xsl:text>  current().press?.(key);&#10;</xsl:text>
    </xsl:if>
    <xsl:text>}
</xsl:text>
    <xsl:variable name="person" select="$seated or $in-turn or $demo" />
    <xsl:variable name="change">
      <xsl:choose>
        <xsl:when test="$person">personKey</xsl:when>
        <xsl:otherwise>keyChanged</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$person">
      <xsl:text>&#10;// A person's key.</xsl:text>
      <xsl:if test="$seated"> One of a seat nobody has does nothing.</xsl:if>
      <xsl:if test="$in-turn"> Those of a turn that is the computer's do nothing.</xsl:if>
      <xsl:if test="$demo"> Any key ends the demo.</xsl:if>
      <xsl:value-of select="concat('&#10;function personKey(key, down', $letter-too, ') {&#10;')" />
      <xsl:if test="$demo"><xsl:text>  if (demoPlaying) {
    if (down) stopDemo();
    return;
  }
</xsl:text></xsl:if>
      <xsl:if test="$entries and ($in-turn or $seated)"><xsl:text>  if (asked()) {
    keyChanged(key, down, letter);
    return;
  }
</xsl:text></xsl:if>
      <xsl:if test="$talks"><xsl:text>  if (talkKey(key, down)) return;&#10;</xsl:text></xsl:if>
      <xsl:if test="$menus"><xsl:text>  if (menuKey(key, down)) return;&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$in-turn">
          <xsl:if test="//seat/input/@button[starts-with(., 'pad.')] or //seat/input/button[starts-with(., 'pad.')]">
            <xsl:text>  // PadUp is up on the pad of the one whose turn it is
  const onPad = key.replace(/^Pad\d/, 'Pad');
  if (turnKeys.includes(onPad) &amp;&amp; (!down || key.startsWith(`Pad${</xsl:text><xsl:value-of select="$players" /><xsl:text>.indexOf(onTurn()) + 1}`))) key = onPad;
</xsl:text>
          </xsl:if>
          <xsl:text>  if (down &amp;&amp; </xsl:text>
          <xsl:if test="$states[not(inputs/seat)]/inputs/input[@button = //seat/input/@button or @button = //seat/input/button or button = //seat/input/@button or button = //seat/input/button]"><xsl:text>current() === </xsl:text><xsl:apply-templates select="$states[inputs/seat]" mode="called" /><xsl:text> &amp;&amp; </xsl:text></xsl:if>
          <xsl:value-of select="concat('turnKeys.includes(key) &amp;&amp; ', $players, '.indexOf(onTurn()) &gt;= people) return;&#10;')" />
        </xsl:when>
        <xsl:when test="$computers"><xsl:text>  if (seats[key] &gt; people &amp;&amp; (down || holding.has(key))) return;&#10;</xsl:text></xsl:when>
        <xsl:when test="$seated"><xsl:text>  if (seats[key] &gt; people &amp;&amp; down) return;&#10;</xsl:text></xsl:when>
      </xsl:choose>
      <xsl:value-of select="concat('  keyChanged(key, down', $letter-too, ');&#10;}&#10;')" />
    </xsl:if>
    <xsl:call-template name="own-keys" />
    <xsl:text>addEventListener('keydown', event => {
</xsl:text>
    <xsl:if test="$menus"><xsl:text>  const isForMenu = menuKeys.includes(event.code) &amp;&amp; menuNow();&#10;</xsl:text></xsl:if>
    <xsl:if test="$talks"><xsl:text>  const isForTalk = ['Space', 'Enter'].includes(event.code) &amp;&amp; talk;&#10;</xsl:text></xsl:if>
    <xsl:variable name="unless-menus"><xsl:if test="$menus"> &amp;&amp; !isForMenu</xsl:if><xsl:if test="$talks"> &amp;&amp; !isForTalk</xsl:if></xsl:variable>
    <xsl:if test="$entries"><xsl:text>  const isForWord = asked() &amp;&amp; !event.ctrlKey &amp;&amp; !event.metaKey &amp;&amp; !/^(F\d+|Tab|Escape)$/.test(event.code);&#10;</xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="$entries"><xsl:text>  if (!keys.includes(event.code) &amp;&amp; !isForWord</xsl:text><xsl:value-of select="$unless-menus" /><xsl:if test="$demo"> &amp;&amp; !demoPlaying</xsl:if><xsl:text>) return;&#10;</xsl:text></xsl:when>
      <xsl:when test="$demo"><xsl:text>  if (!keys.includes(event.code) &amp;&amp; !demoPlaying</xsl:text><xsl:value-of select="$unless-menus" /><xsl:text>) return;&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  if (!keys.includes(event.code)</xsl:text><xsl:value-of select="$unless-menus" /><xsl:text>) return;&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>  event.preventDefault();
  if (!event.repeat) </xsl:text><xsl:value-of select="$change" /><xsl:text>(event.code, true</xsl:text><xsl:if test="$entries">, event.key</xsl:if><xsl:text>);
});
addEventListener('keyup', event => </xsl:text><xsl:value-of select="$change" /><xsl:text>(event.code, false));
addEventListener('blur', () => </xsl:text><xsl:choose><xsl:when test="$stood">[...held, ...standing]</xsl:when><xsl:otherwise>held</xsl:otherwise></xsl:choose><xsl:text>.forEach(key => </xsl:text><xsl:value-of select="$change" /><xsl:text>(key, false)));
</xsl:text>
    <xsl:if test="$clicked">
      <xsl:text>
// The buttons of the mouse are keys too.
const mouseButtons = ['MouseLeft', 'MouseMiddle', 'MouseRight'];
addEventListener('mousedown', event => </xsl:text><xsl:value-of select="$change" /><xsl:text>(mouseButtons[event.button], true));
addEventListener('mouseup', event => </xsl:text><xsl:value-of select="$change" /><xsl:text>(mouseButtons[event.button], false));
addEventListener('contextmenu', event => event.preventDefault());
</xsl:text>
    </xsl:if>
    <xsl:if test="$pads">
      <xsl:text>
// The two pads, each button a key of its own (Pad1Start) and the left stick,
// pushed past halfway, the same as the directions. The numbers are the
// browser's own for each button.
const padButtons = {
  A: 0, B: 1, X: 2, Y: 3, Lb: 4, Rb: 5, Back: 8, Start: 9, Up: 12, Down: 13, Left: 14, Right: 15,</xsl:text><xsl:if test="$second-sticks">
  Up2: undefined, Down2: undefined, Left2: undefined, Right2: undefined, // the right stick's ways</xsl:if><xsl:text>
};
const padDown = new Set();
</xsl:text>
      <xsl:if test="$pointed-by-stick"><xsl:text>
// How far across the window the first pad's stick points, a way at a time.
const stickAt = {};

function readStick(pad) {
  const [across, down] = pad?.axes ?? [];
  if (down === undefined</xsl:text><xsl:if test="$demo"> || demoPlaying</xsl:if><xsl:text>) return;
  const pointed = { x: (across + 1) / 2 * windowWidth, y: (down + 1) / 2 * windowHeight };
  for (const [axis, at] of Object.entries(pointed)) {
    if (Math.abs(at - (stickAt[axis] ?? at)) &gt; 0.4) current().point?.(axis, at);
    stickAt[axis] = at;
  }
}
</xsl:text></xsl:if>
      <xsl:text>
function readPads() {
  [0, 1].forEach(index => {
    const pad = navigator.getGamepads()[index];
    const [across = 0, down = 0</xsl:text><xsl:if test="$second-sticks">, across2 = 0, down2 = 0</xsl:if><xsl:text>] = pad?.axes ?? [];
    const stick = { Up: down &lt; -0.5, Down: down &gt; 0.5, Left: across &lt; -0.5, Right: across &gt; 0.5</xsl:text><xsl:if test="$second-sticks">,
      Up2: down2 &lt; -0.5, Down2: down2 &gt; 0.5, Left2: across2 &lt; -0.5, Right2: across2 &gt; 0.5</xsl:if><xsl:text> };
    for (const [button, number] of Object.entries(padButtons)) {
      const key = `Pad${index + 1}${button}`;
      const isDown = Boolean(pad?.buttons[number]?.pressed || stick[button]);
      if (isDown === padDown.has(key)) continue;
      if (isDown) padDown.add(key);
      else padDown.delete(key);
      </xsl:text><xsl:value-of select="$change" /><xsl:text>(key, isDown);
    }
  });
</xsl:text>
      <xsl:if test="$pointed-by-stick"><xsl:text>  readStick(navigator.getGamepads()[0]);&#10;</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- the right stick, its ways four more buttons -->
  <xsl:variable name="second-sticks" select="($inputs/@button | $inputs/button)[starts-with(normalize-space(.), 'pad') and contains(' up2 down2 left2 right2 ', concat(' ', substring-after(normalize-space(.), '.'), ' '))]" />

  <xsl:template name="pointing">
    <xsl:if test="$pointed">
      <xsl:text>
// The mouse over the picture, in its own pixels however large it is shown. Only
// as it moves, so the keys work while it lies still.
const mouse = {};
canvas.addEventListener('mousemove', event => {
</xsl:text>
      <xsl:if test="$demo"><xsl:text>  if (demoPlaying) return;&#10;</xsl:text></xsl:if>
      <xsl:text>  const scale = Math.min(canvas.clientWidth / windowWidth, canvas.clientHeight / windowHeight);
  const x = (event.offsetX - canvas.clientWidth / 2) / scale + windowWidth / 2;
  const y = (event.offsetY - canvas.clientHeight / 2) / scale + windowHeight / 2;
  if (x &lt; 0 || y &lt; 0 || x &gt;= windowWidth || y &gt;= windowHeight) return;
  for (const [axis, at] of Object.entries(</xsl:text><xsl:choose><xsl:when test="$viewed">onGround(groundSeen(), x, y)</xsl:when><xsl:otherwise>{ x, y }</xsl:otherwise></xsl:choose><xsl:text>)) {
    if (at !== mouse[axis]) current().point?.(axis, at);
    mouse[axis] = at;
  }
});
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- A key as the browser names it: KeyW, ArrowUp, F11. -->
  <xsl:template match="@button[starts-with(., 'pad')] | button[starts-with(., 'pad')]" mode="key-code" priority="2">
    <!-- pad.up is the seat's own pad -->
    <xsl:variable name="button" select="substring-after(., '.')" />
    <xsl:variable name="number" select="substring(concat(substring-before(substring(., 4), '.'), ancestor::seat/@number), 1, 1)" />
    <xsl:if test="$button != '' and contains(' a b x y lb rb back start up down left right up2 down2 left2 right2 ', concat(' ', $button, ' ')) and ($number = 1 or $number = 2)">
      <xsl:value-of select="concat('Pad', substring($number, 1, not($in-turn and ancestor::seat)), translate(substring($button, 1, 1), $lower, $upper), substring($button, 2))" />
    </xsl:if>
  </xsl:template>
  <!-- the mouse's are keys too, of names of our own -->
  <xsl:template match="@button[starts-with(., 'mouse.')] | button[starts-with(., 'mouse.')]" mode="key-code" priority="2">
    <xsl:if test=". = 'mouse.left' or . = 'mouse.right' or . = 'mouse.middle'"><xsl:value-of select="concat('Mouse', translate(substring(., 7, 1), $lower, $upper), substring(., 8))" /></xsl:if>
  </xsl:template>
  <xsl:variable name="clicked" select="boolean($entered-by-typing or $menus or $talks or $inputs/@button[starts-with(., 'mouse.')] or $inputs/button[starts-with(., 'mouse.')])" />
  <xsl:template match="@button | button" mode="key-code">
    <xsl:variable name="key" select="normalize-space(.)" />
    <xsl:variable name="named" select="concat(' ', $key, '=')" />
    <xsl:variable name="names" select="' left=ArrowLeft right=ArrowRight up=ArrowUp down=ArrowDown space=Space enter=Enter escape=Escape backspace=Backspace tab=Tab home=Home end=End pageup=PageUp pagedown=PageDown insert=Insert delete=Delete pause=Pause lshift=ShiftLeft rshift=ShiftRight lcontrol=ControlLeft rcontrol=ControlRight lalt=AltLeft ralt=AltRight add=NumpadAdd subtract=NumpadSubtract multiply=NumpadMultiply divide=NumpadDivide '" />
    <xsl:choose>
      <xsl:when test="contains($names, $named)"><xsl:value-of select="substring-before(substring-after($names, $named), ' ')" /></xsl:when>
      <xsl:when test="string-length($key) = 1 and contains($lower, $key)"><xsl:value-of select="concat('Key', translate($key, $lower, $upper))" /></xsl:when>
      <xsl:when test="starts-with($key, 'numpad')"><xsl:value-of select="concat('Numpad', substring($key, 7))" /></xsl:when>
      <xsl:when test="starts-with($key, 'num')"><xsl:value-of select="concat('Digit', substring($key, 4))" /></xsl:when>
      <xsl:when test="starts-with($key, 'f') and number(substring($key, 2)) &gt; 0"><xsl:value-of select="concat('F', substring($key, 2))" /></xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="input/@button | input/button" mode="knows" priority="2">
    <xsl:variable name="code"><xsl:apply-templates select="." mode="key-code" /></xsl:variable>
    <xsl:if test="$code = ''"><xsl:value-of select="concat('the button ', .)" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
