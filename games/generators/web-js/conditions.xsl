<?xml version="1.0" encoding="UTF-8"?>
<!-- conditions.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <condition> as a test in JavaScript (mode "test"), and what it runs. In a
     rule, one that names no object is about the thing the rule is of. Those of a
     state are looked at each frame, and the first that holds runs and no other;
     so each ends with a return. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/conditions" mode="knows" />
  <xsl:template match="conditions/condition | condition/condition | rules/condition | computer/condition | any/condition | any/any
      | action/condition | timer/condition | collision/condition | collision/any | condition/any" mode="knows" />
  <xsl:template match="condition/@variable" mode="knows">
    <xsl:variable name="of-lines"><xsl:apply-templates select="self::node()[. = 'claimed' or . = 'drawing' or . = 'fused']" mode="of-lines" /></xsl:variable>
    <xsl:if test="not($of-lines = 'true' or . = //variable/@name or . = //timer/@name or contains(., '@') or contains(' x y width height velocity.x velocity.y heading speed altitude rise opacity stream filled talking ', concat(' ', ., ' ')) or $bodies and (. = 'resting' or . = 'struck') or $ties and (. = 'pull' or . = 'tied') or . = 'blink' and $blinking or . = //objects//*[self::columns or self::rows]/@name or (. = 'moves' or $moved and (. = 'taking' or . = 'supply' or . = 'repeats' or . = 'quiet' or . = 'arrived' or . = 'covered')) and $board or . = 'worth' and ($thrown/@name = substring-before(../@object, '.') or not(../@object or ../@class) and count(ancestor::group[1] | $thrown) = count($thrown)) or . = 'untyped' and $worded or . = 'length' and $wordy or . = 'turn' and $turn-takers or . = 'tricks' and $tricks and ../@object = $owning/owns/@object or (. = 'deadwood' or . = 'laidoff') and ../@object = $melding/@name or (. = 'pattern' or . = 'strength' or . = 'odds') and ../@object = $scoring/@name or . = 'person' and ../@object = $turn-takers/member/@name or . = 'selected' and $selecting and (../@object = $seen-holders/@name or ../@class = $seen-holders/@class) or ../@object = $holders/@name and (. = 'held' or . = 'cards' or . = 'hidden' and $seen-holders or (. = 'calling' or . = 'called') and $wild or . = $holders/holds/counts/@variable or starts-with(., 'top.') and (. = 'top.worth' or substring-after(., '.') = $packs/*/variables/variable/@name or substring-after(., '.') = $packs/variables/variable/@name or substring-after(., '.') = $packs/*[self::columns or self::rows]/@name)))">of a number it does not have</xsl:if>
  </xsl:template>
  <!-- how fast a thing goes, where it has no number of that name -->
  <xsl:variable name="numbered-speed" select="//*[self::object or self::group or self::member][variables/variable/@name = 'speed']" />
  <xsl:variable name="speed-tests" select="//condition[@variable = 'speed'][not(ancestor::*[count(. | $numbered-speed) = count($numbered-speed)] and not(@object or @class) or @object = $numbered-speed/descendant-or-self::*/@name or @class = $numbered-speed/descendant-or-self::*/@class)]" />
  <xsl:variable name="live-speed" select="$speed-tests or $objects[not(ancestor-or-self::*[count(. | $numbered-speed) = count($numbered-speed)])][concat(@name, '.speed') = //text()[contains(., '.speed')]]" />
  <xsl:template name="speed-function">
    <xsl:if test="$live-speed"><xsl:text>
// How fast a thing goes, whichever way.
function speedOf(thing) {
  return Math.hypot(thing.velocityX, thing.velocityY);
}
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template match="condition/@object | condition/@class | condition/@who[. = 'self']" mode="knows" />
  <!-- about what is touched, or about those of its own group that are left -->
  <xsl:template match="collision//condition/@who[. = 'other']" mode="knows" />
  <xsl:template match="condition[remaining]/@who[. = 'group']" mode="knows"><xsl:if test="not(ancestor::group)">of no group</xsl:if></xsl:template>
  <xsl:template match="condition/atleast | condition/atmost | condition/above | condition/below | condition/equal | condition/unequal" mode="knows" />
  <xsl:template match="condition/remaining" mode="knows" />

  <!-- canSee(robot, player, walls): nothing of those is on the straight line between -->
  <xsl:template match="condition/sees | sees/@object" mode="knows" />
  <xsl:template match="sees/past | sees/past/@class" mode="knows"><xsl:if test="$kinds[ancestor-or-self::*[@class][1]/@class = current()/descendant-or-self::past/@class][sprite/bitmap or sprite/circle or sprite/text]">that are no rectangles</xsl:if></xsl:template>
  <xsl:template match="sees" mode="test">
    <xsl:param name="it" />
    <xsl:call-template name="one-sees">
      <xsl:with-param name="one" select="$it" />
      <xsl:with-param name="other"><xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:with-param>
      <xsl:with-param name="with-sight" select="boolean((ancestor::*[self::object or self::group][not(current()/../@object or current()/../@class)][1] | $kinds[descendant-or-self::*/@name = current()/../@object or ancestor-or-self::*[@class][1]/@class = current()/../@class])/sight)" />
    </xsl:call-template>
  </xsl:template>

  <!-- One of a state that says self or others runs for each thing that is as it
       asks: those are found first, since what it runs may change them. -->
  <xsl:variable name="each-named" select="($scenes | /game/states/state)/conditions//*[@who = 'self' or @who = 'others' or @as = 'self' or self::self or self::others]" />
  <xsl:variable name="each-found" select="$each-named/ancestor::condition[1][@object or @class][not(remaining or @total or @on)]" />
  <xsl:template match="condition" mode="found">
    <xsl:variable name="matched" select="$kinds[not(current()/@class) or ancestor-or-self::*[@class][1]/@class = current()/@class][not(current()/@object) or ancestor-or-self::*[self::object or self::group]/@name = current()/@object]" />
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="condition" mode="found-one">
    <xsl:variable name="matched" select="$kinds[not(current()/@class) or ancestor-or-self::*[@class][1]/@class = current()/@class][not(current()/@object) or ancestor-or-self::*[self::object or self::group]/@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="count($matched) = 1"><xsl:apply-templates select="$matched" mode="one" /></xsl:when>
      <xsl:otherwise>thing</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="condition" mode="for-each-found">
    <xsl:param name="indent" />
    <xsl:param name="last" />
    <xsl:variable name="one"><xsl:apply-templates select="." mode="found-one" /></xsl:variable>
    <xsl:variable name="found"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@sprite, substring('found', 1, 5 * not(@sprite)), '-', $one, 's')" /></xsl:call-template></xsl:variable>
    <xsl:choose>
    <!-- <lowest /> and <highest />: only that one, the first of a tie -->
    <xsl:when test="lowest or highest">
      <xsl:variable name="number"><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat($indent, 'const ', $one, ' = best(')" /><xsl:apply-templates select="." mode="found" />
      <xsl:value-of select="concat(', ({ ', $number, ' }) =&gt; ', substring('-', 1, count(lowest)), $number, ');&#10;')" />
      <xsl:call-template name="commands"><xsl:with-param name="things" select="*[not(self::lowest or self::highest)]" /><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      <xsl:if test="$last != ''"><xsl:value-of select="concat($indent, $last, '&#10;')" /></xsl:if>
    </xsl:when>
    <!-- one that asks nothing is of every one -->
    <xsl:when test="not(@sprite or @variable or sees or @touching or @distance)">
      <xsl:value-of select="concat($indent, 'for (const ', $one, ' of ')" /><xsl:apply-templates select="." mode="found" /><xsl:text>) {&#10;</xsl:text>
      <xsl:call-template name="commands"><xsl:with-param name="things" select="*" /><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
      <xsl:value-of select="concat($indent, '}&#10;')" />
      <xsl:if test="$last != ''"><xsl:value-of select="concat($indent, $last, '&#10;')" /></xsl:if>
    </xsl:when>
    <xsl:otherwise>
    <xsl:value-of select="concat($indent, 'const ', $found, ' = ')" /><xsl:apply-templates select="." mode="found" />
    <xsl:value-of select="concat('.filter(', $one, ' =&gt; ')" />
    <xsl:apply-templates select="." mode="test-of"><xsl:with-param name="it" select="$one" /><xsl:with-param name="number" select="atleast | atmost | above | below | equal | unequal" /></xsl:apply-templates>
    <xsl:value-of select="concat(');&#10;', $indent, 'for (const ', $one, ' of ', $found, ') {&#10;')" />
    <xsl:call-template name="commands"><xsl:with-param name="things" select="*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::sees)]" /><xsl:with-param name="it" select="$one" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
    <xsl:value-of select="concat($indent, '}&#10;')" />
    <xsl:if test="$last != ''"><xsl:value-of select="concat($indent, 'if (', $found, '.length &gt; 0) ', $last, '&#10;')" /></xsl:if>
    </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="condition/lowest[not(node())] | condition/highest[not(node())]" mode="knows">
    <xsl:choose>
      <xsl:when test="not(count(.. | $each-found) = count($each-found))">of what nothing is done to</xsl:when>
      <xsl:when test="$hides">of things that may be out of play</xsl:when>
      <xsl:when test="../@sprite or ../any or not(../@variable)">beside another test</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- The lowest of them is that much when every one is, the highest when any is. -->
  <xsl:template match="condition/@total" mode="knows">
    <xsl:if test="not(. = 'count' or . = 'sum' or (. = 'lowest' or . = 'highest') and ../*[self::atleast or self::atmost or self::above or self::below])"><xsl:value-of select="concat('the ', .)" /></xsl:if>
    <xsl:if test=". = 'count' and (../@variable or ../@distance or not(../@object or ../@class))">of a number</xsl:if>
    <xsl:if test=". = 'sum' and not(../@variable)">of nothing</xsl:if>
    <xsl:if test="$hides and . != 'count' and not(. = 'highest' and ../*[self::atleast or self::above] or . = 'lowest' and ../*[self::atmost or self::below]) and not(. = 'lowest' and ../@distance = $objects/@name)">of things that may be out of play</xsl:if>
  </xsl:template>
  <xsl:template match="condition[@variable or not(@object or @class or @who = 'group')]/remaining" mode="knows" priority="2">of some that a test picks</xsl:template>
  <!-- how far it is from the nearest of some, middle to middle -->
  <xsl:template match="condition/@distance" mode="knows">
    <xsl:if test="not($kinds/ancestor-or-self::*[self::object or self::group]/@name = current() or $kinds/ancestor-or-self::*[@class][1]/@class = current())">from something it cannot find</xsl:if>
    <xsl:if test="not(../*[self::atleast or self::atmost or self::above or self::below])">with nothing to be more or less than</xsl:if>
  </xsl:template>
  <!-- whether it is on any of a class now -->
  <xsl:template match="condition/@touching" mode="knows">
    <xsl:if test="not($movable/ancestor-or-self::*[@class][1]/@class = current())">of a class nothing has</xsl:if>
    <xsl:if test="not(../equal = 0 or ../atmost = 0 or ../atleast = 1 or ../above = 0 or ../unequal = 0)">that counts how many</xsl:if>
  </xsl:template>
  <!-- with no number to test, showing the look is the test -->
  <xsl:template match="condition/@sprite" mode="knows" />
  <xsl:template match="object/@class | group/@class" mode="knows" />
  <!-- the name of a condition is for a state made from another -->
  <xsl:template match="condition/@name" mode="knows" />

  <!-- What of a condition is tested, the rest being what it runs. -->
  <xsl:template match="atleast | atmost | above | below | equal | unequal" mode="sign">
    <xsl:choose>
      <xsl:when test="self::atleast">&gt;=</xsl:when>
      <xsl:when test="self::atmost">&lt;=</xsl:when>
      <xsl:when test="self::above">&gt;</xsl:when>
      <xsl:when test="self::below">&lt;</xsl:when>
      <xsl:when test="self::equal">===</xsl:when>
      <xsl:otherwise>!==</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="any" mode="test">
    <xsl:param name="it" />
    <xsl:param name="among" select="false()" />
    <xsl:if test="$among and count(*) &gt; 1">(</xsl:if>
    <xsl:for-each select="*">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:apply-templates select="." mode="test"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:if test="$among and count(*) &gt; 1">)</xsl:if>
  </xsl:template>

  <!-- object="dice.3" variable="worth": of the third of a group -->
  <xsl:template match="condition[@variable][not(@total)][number(substring-after(@object, '.')) &gt;= 1]" mode="test" priority="3">
    <xsl:variable name="number" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:call-template name="live"><xsl:with-param name="text" select="concat(@object, '.', @variable)" /></xsl:call-template>
    <xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="value" />
  </xsl:template>

  <xsl:template match="condition" mode="test">
    <xsl:param name="it" />
    <xsl:param name="among" select="false()" />
    <xsl:variable name="matched" select="$kinds[not(current()/@class) or ancestor-or-self::*[@class][1]/@class = current()/@class][not(current()/@object) or ancestor-or-self::*[self::object or self::group]/@name = current()/@object]
        | $objects[self::member][@name = current()/@object]" />
    <xsl:variable name="number" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:choose>
      <!-- how many are still in play -->
      <xsl:when test="remaining">
        <xsl:variable name="mates" select="@who = 'group'" />
        <xsl:variable name="list">
          <xsl:choose>
            <xsl:when test="$mates"><xsl:call-template name="mates-of"><xsl:with-param name="it" select="$it" /></xsl:call-template></xsl:when>
            <xsl:otherwise><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:variable name="one"><xsl:choose><xsl:when test="$mates">mate</xsl:when><xsl:when test="count($matched) = 1"><xsl:apply-templates select="$matched" mode="one" /></xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:variable name="there">
          <xsl:value-of select="concat($one, ' =&gt; ')" />
          <xsl:apply-templates select="." mode="counted"><xsl:with-param name="one" select="$one" /><xsl:with-param name="matched" select="$matched[not($mates)] | $kinds[$mates][ancestor-or-self::group[generate-id() = generate-id(current()/ancestor::group[1])]]" /></xsl:apply-templates>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="number(remaining) = 0 and $hides and count($matched) = 1 and not($matched/self::group)"><xsl:text>!</xsl:text><xsl:apply-templates select="$matched" mode="called" />.visible</xsl:when>
          <xsl:when test="$there = concat($one, ' =&gt; true')">
            <xsl:if test="number(remaining) = 0"><xsl:value-of select="concat('!', $list, '.length')" /></xsl:if>
            <xsl:if test="not(number(remaining) = 0)"><xsl:value-of select="concat($list, '.length &lt;= ')" /><xsl:apply-templates select="remaining" mode="value" /></xsl:if>
          </xsl:when>
          <xsl:when test="number(remaining) = 0"><xsl:value-of select="concat('!', $list, '.some(', $there, ')')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($list, '.filter(', $there, ').length &lt;= ')" /><xsl:apply-templates select="remaining" mode="value" /></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <!-- the nearest of them to one thing is as far off as that is from the nearest: howFar(centre, shards) -->
      <xsl:when test="@total = 'lowest' and @distance = $objects/@name">
        <xsl:variable name="middle" select="$objects[@name = current()/@distance]" />
        <xsl:if test="count(($middle/self::object | $middle/self::member/parent::group) | $dying) = count($dying)"><xsl:apply-templates select="$middle" mode="called" />.visible &amp;&amp; </xsl:if>
        <xsl:text>howFar(</xsl:text><xsl:apply-templates select="$middle" mode="called" /><xsl:text>, </xsl:text>
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template>
        <xsl:text>) </xsl:text><xsl:apply-templates select="$number" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="value" />
      </xsl:when>
      <xsl:when test="@total = 'count'">
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template>
        <xsl:variable name="counted"><xsl:apply-templates select="." mode="counted"><xsl:with-param name="one" select="'thing'" /><xsl:with-param name="matched" select="$matched" /></xsl:apply-templates></xsl:variable>
        <xsl:if test="$counted != 'true'"><xsl:value-of select="concat('.filter(thing =&gt; ', $counted, ')')" /></xsl:if>
        <xsl:text>.length </xsl:text><xsl:apply-templates select="$number" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="value" />
      </xsl:when>
      <xsl:when test="@total = 'sum'">
        <xsl:variable name="one"><xsl:choose><xsl:when test="count($matched) = 1"><xsl:apply-templates select="$matched" mode="one" /></xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template>
        <xsl:value-of select="concat('.reduce((sum, ', $one, ') =&gt; sum + ')" />
        <xsl:choose>
          <xsl:when test="$matched[count(. | $seen-holders) = count($seen-holders)]"><xsl:call-template name="held-number"><xsl:with-param name="it" select="$one" /><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($one, '.')" /><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
        <xsl:text>, 0) </xsl:text><xsl:apply-templates select="$number" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="value" />
      </xsl:when>
      <xsl:when test="any and not(@object or @class or @variable)"><xsl:apply-templates select="any" mode="test"><xsl:with-param name="it" select="$it" /><xsl:with-param name="among" select="$among" /></xsl:apply-templates></xsl:when>
      <xsl:when test="not(@object or @class)">
        <xsl:variable name="about"><xsl:choose><xsl:when test="@who = 'other'">other</xsl:when><xsl:otherwise><xsl:value-of select="$it" /></xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:apply-templates select="." mode="test-of"><xsl:with-param name="it" select="$about" /><xsl:with-param name="number" select="$number" /></xsl:apply-templates>
      </xsl:when>
      <xsl:when test="count($matched) = 1 and not($matched/self::group)">
        <xsl:variable name="name"><xsl:apply-templates select="$matched" mode="called" /></xsl:variable>
        <xsl:apply-templates select="." mode="test-of"><xsl:with-param name="it" select="$name" /><xsl:with-param name="number" select="$number" /></xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="one">
          <xsl:choose>
            <xsl:when test="count($matched) = 1"><xsl:apply-templates select="$matched" mode="one" /></xsl:when>
            <xsl:otherwise>thing</xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:variable name="list"><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template></xsl:variable>
        <xsl:variable name="every" select="@total = 'lowest' and (atleast or above) or @total = 'highest' and (atmost or below)" />
        <!-- there is no lowest of nothing -->
        <xsl:variable name="empty">
          <xsl:for-each select="$matched[parent::map]">
            <xsl:if test="//despawn or not(../@in or ../row[contains(., current()/@char)]) or $scenes/map[@name = current()/../@name][not(contains(., current()/@char))]">so</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:if test="$every and $empty != ''"><xsl:value-of select="concat($list, '.length &gt; 0 &amp;&amp; ')" /></xsl:if>
        <xsl:value-of select="$list" />
        <xsl:choose>
          <xsl:when test="$every">.every(</xsl:when>
          <xsl:otherwise>.some(</xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat($one, ' =&gt; ')" />
        <!-- what is out of play is not the highest of them -->
        <xsl:if test="@total and $matched[count(. | $dying) = count($dying)]"><xsl:value-of select="concat($one, '.visible &amp;&amp; ')" /></xsl:if>
        <xsl:apply-templates select="." mode="test-of"><xsl:with-param name="it" select="$one" /><xsl:with-param name="number" select="$number" /></xsl:apply-templates>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- what a side can do on a board: !movesOf(boardNow(), 'white').length -->
  <xsl:template match="condition[@class and @variable = 'moves'][@total]" mode="test" priority="2">
    <xsl:value-of select="concat('!movesOf(boardNow(), ', $quote, @class, $quote, ').length')" />
  </xsl:template>
  <xsl:template match="condition[@variable = 'moves'][@total]/@total" mode="knows" priority="2"><xsl:if test="$board and not(. = 'sum' and ../equal = 0 and ../@class = $sides)">of moves other than none</xsl:if></xsl:template>

  <!-- Whether one of them counts: it is there, and shows the look asked for. -->
  <xsl:template match="condition" mode="counted">
    <xsl:param name="one" />
    <xsl:param name="matched" />
    <xsl:variable name="may-be-out" select="$hides and ($matched[count(. | $dying) = count($dying)] or $unseen or not(@sprite))" />
    <xsl:if test="$may-be-out"><xsl:value-of select="concat($one, '.visible')" /></xsl:if>
    <xsl:if test="$may-be-out and @sprite"> &amp;&amp; </xsl:if>
    <xsl:if test="@sprite"><xsl:value-of select="concat($one, &quot;.look === '&quot;, @sprite, &quot;'&quot;)" /></xsl:if>
    <xsl:if test="not($may-be-out or @sprite)">true</xsl:if>
  </xsl:template>

  <!-- paddles, or [ball, ...paddles] -->
  <xsl:template name="list-of">
    <xsl:param name="matched" />
    <xsl:variable name="names"><xsl:call-template name="listed"><xsl:with-param name="things" select="$matched" /></xsl:call-template></xsl:variable>
    <xsl:variable name="whole" select="$whole-kinds[generate-id() = generate-id($matched)] | $whole-kinds[count(.//group[not(group)]) = count($matched) and count(.//group[not(group)] | $matched) = count($matched)]" />
    <xsl:choose>
      <xsl:when test="$whole"><xsl:apply-templates select="$whole" mode="called" />()</xsl:when>
      <xsl:when test="$seen-holders and count($matched) = count($seen-holders) and count($matched | $seen-holders) = count($matched)">piles</xsl:when>
      <xsl:when test="starts-with($names, '...') and not(contains($names, ','))"><xsl:value-of select="substring($names, 4)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('[', $names, ']')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="condition" mode="test-of">
    <xsl:param name="it" />
    <xsl:param name="number" />
    <xsl:if test="seen">
      <xsl:variable name="seer" select="$objects[@name = current()/seen/@object] | ancestor::*[self::object or self::group][1][current()/seen[not(@object)]]" />
      <xsl:for-each select="seen">
        <xsl:call-template name="one-sees">
          <xsl:with-param name="one"><xsl:choose><xsl:when test="@object"><xsl:apply-templates select="$seer" mode="called" /></xsl:when><xsl:otherwise><xsl:apply-templates select="$seer" mode="one" /></xsl:otherwise></xsl:choose></xsl:with-param>
          <xsl:with-param name="other" select="$it" />
          <xsl:with-param name="with-sight" select="boolean(($seer | $seer/self::member/parent::group)/sight)" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:if test="@sprite or $number"> &amp;&amp; </xsl:if>
    </xsl:if>
    <xsl:if test="distance/remembered">
      <xsl:value-of select="concat($it, '.mind &amp;&amp; wayTo(', $it, ', ', $it, '.mind).distance ')" />
      <xsl:apply-templates select="distance/*[not(self::remembered)]" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="distance/*[not(self::remembered)]" mode="value" />
      <xsl:if test="@sprite or $number"> &amp;&amp; </xsl:if>
    </xsl:if>
    <xsl:if test="sees">
      <xsl:apply-templates select="sees" mode="test"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:if test="@sprite"> &amp;&amp; </xsl:if>
    </xsl:if>
    <xsl:if test="@sprite"><xsl:value-of select="concat($it, &quot;.look === '&quot;, @sprite, &quot;'&quot;)" /></xsl:if>
    <xsl:if test="@sprite and $number"> &amp;&amp; </xsl:if>
    <xsl:if test="@touching">
      <xsl:if test="$number[self::equal or self::atmost]">!</xsl:if>
      <xsl:value-of select="concat('touchesAny(', $it, ', ')" />
      <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$movable[ancestor-or-self::*[@class][1]/@class = current()/@touching]" /></xsl:call-template>
      <xsl:text>)</xsl:text>
    </xsl:if>
    <xsl:if test="@variable = 'calling' and equal = 1 and @object = $holders/@name"><xsl:value-of select="concat('isCalling(', $it, ')')" /></xsl:if>
    <xsl:if test="@variable = 'person' and $number"><xsl:apply-templates select="." mode="sits" /></xsl:if>
    <xsl:if test="$number and not(@touching or @variable = 'person' or @variable = 'calling' and equal = 1 and @object = $holders/@name)">
      <xsl:choose>
        <xsl:when test="@distance">
          <xsl:value-of select="concat('howFar(', $it, ', ')" />
          <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[self::object or self::group]/@name = current()/@distance or ancestor-or-self::*[@class][1]/@class = current()/@distance]" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:when>
        <xsl:when test="count(. | $speed-tests) = count($speed-tests)">
          <xsl:variable name="kept"><xsl:apply-templates select="ancestor::collisions" mode="speed-kept"><xsl:with-param name="rules" select="ancestor::collision[last()]" /></xsl:apply-templates></xsl:variable>
          <xsl:choose>
            <xsl:when test="$kept = 'true' and not(@object or @class or @who)">speed</xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('speedOf(', $it, ')')" /></xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:when test="@variable = 'untyped'"><xsl:value-of select="concat($it, '.word.length')" /></xsl:when>
        <xsl:when test="@object = $holders/@name and (@variable = 'held' or @variable = 'cards' or @variable = 'hidden' or @variable = 'calling' or @variable = 'called' or @variable = 'selected' or @variable = 'tricks' or @variable = 'deadwood' or @variable = 'laidoff' or (@variable = 'pattern' or @variable = 'strength' or @variable = 'odds') and @object = $scoring/@name or @variable = $holders[@name = current()/@object]/holds/counts/@variable or starts-with(@variable, 'top.'))"><xsl:call-template name="held-number"><xsl:with-param name="it" select="$it" /><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:value-of select="$it" /><xsl:call-template name="field-of"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="sign" /><xsl:text> </xsl:text>
      <xsl:apply-templates select="$number" mode="value" />
    </xsl:if>
  </xsl:template>

  <!-- A condition that only holds one more, with another case after it: both tests are
       asked at once, since the next case is tried when either fails. -->
  <xsl:key name="tested-with" match="condition/condition[not(@on or condition or any or ../any or ../@on or remaining or ../remaining or found or ../found or @total or ../@total)][@variable and ../@variable][count(../*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal)]) = 1][../following-sibling::condition or ../following-sibling::otherwise][not(ancestor::conditions or ancestor::computer)]" use="generate-id(..)" />

  <!-- if (it holds) { its commands }; one of several cases, else if. One that tests
       nothing only picks the first of those it holds. -->
  <xsl:template match="condition" mode="if">
    <xsl:param name="indent" select="'  '" />
    <xsl:param name="it" />
    <xsl:param name="last" select="''" />
    <xsl:param name="after" select="/.." />
    <xsl:param name="chained" select="false()" />
    <xsl:variable name="inner" select="key('tested-with', generate-id())" />
    <xsl:variable name="runs" select="*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining or self::sees or self::seen or self::distance or self::among or self::same or self::any)][not($inner)] | $inner/*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining or self::sees or self::seen or self::distance or self::among or self::same or self::any)]" />
    <xsl:variable name="before"><xsl:if test="$after"><xsl:apply-templates select="$after" mode="on-one-line"><xsl:with-param name="last" select="$last" /></xsl:apply-templates></xsl:if></xsl:variable>
    <xsl:choose>
      <xsl:when test="count(. | $each-found) = count($each-found)"><xsl:apply-templates select="." mode="for-each-found"><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="last" select="$last" /></xsl:apply-templates></xsl:when>
      <!-- about one thing that is always there, and asks nothing of it -->
      <xsl:when test="@object and not(@variable or @sprite or @on or @distance or @touching or @total or $inner or *[self::condition or self::otherwise]) and count(*) = count($runs) and $objects[@name = current()/@object][count(. | $dying) != count($dying)]">
        <xsl:call-template name="commands"><xsl:with-param name="things" select="$runs" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="not(@object or @class or @variable or @sprite or @word or @on or $inner or count(*) != count($runs))">
        <xsl:call-template name="cases"><xsl:with-param name="things" select="$runs" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="last" select="$last" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:choose>
          <xsl:when test="$before = 'true'"><xsl:value-of select="concat($indent, 'else ')" /></xsl:when>
          <xsl:when test="$before = 'false'"><xsl:text> else </xsl:text></xsl:when>
          <xsl:otherwise><xsl:value-of select="$indent" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text>if (</xsl:text>
        <xsl:choose>
          <xsl:when test="@on"><xsl:apply-templates select="." mode="watch-name" /><xsl:text>.began</xsl:text></xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." mode="test"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:otherwise>
        </xsl:choose>
        <xsl:for-each select="$inner"><xsl:text> &amp;&amp; </xsl:text><xsl:apply-templates select="." mode="test"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:for-each>
        <xsl:text>) </xsl:text>
        <xsl:variable name="short"><xsl:apply-templates select="." mode="on-one-line"><xsl:with-param name="last" select="$last" /></xsl:apply-templates></xsl:variable>
        <xsl:choose>
          <xsl:when test="$short = 'true'"><xsl:apply-templates select="$runs" mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>&#10;</xsl:text></xsl:when>
          <xsl:otherwise>
            <xsl:text>{&#10;</xsl:text>
            <xsl:if test="@on"><xsl:value-of select="concat($indent, '  ')" /><xsl:apply-templates select="." mode="watch-name" /><xsl:text>.began = false;&#10;</xsl:text></xsl:if>
            <xsl:if test="not($runs) and $last = '' and not(@on)"><xsl:value-of select="concat($indent, '  // nothing then&#10;')" /></xsl:if>
            <xsl:choose>
              <xsl:when test="$runs/self::condition"><xsl:call-template name="cases"><xsl:with-param name="things" select="$runs" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '  ')" /><xsl:with-param name="last" select="$last" /></xsl:call-template></xsl:when>
              <xsl:otherwise><xsl:call-template name="commands"><xsl:with-param name="things" select="$runs" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template></xsl:otherwise>
            </xsl:choose>
            <xsl:if test="$last != '' and not($runs/self::condition)"><xsl:value-of select="concat($indent, '  ', $last, '&#10;')" /></xsl:if>
            <xsl:value-of select="concat($indent, '}')" />
            <xsl:if test="not($chained)"><xsl:text>&#10;</xsl:text></xsl:if>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- if (it holds) one thing; -->
  <xsl:template match="condition" mode="on-one-line">
    <xsl:param name="last" select="''" />
    <xsl:variable name="inner" select="key('tested-with', generate-id())" />
    <xsl:variable name="runs" select="*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining or self::sees or self::seen or self::distance or self::among or self::same or self::any)][not($inner)] | $inner/*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining or self::sees or self::seen or self::distance or self::among or self::same or self::any)]" />
    <xsl:value-of select="count($runs) = 1 and $last = '' and not($runs/self::condition or $runs/self::found or $runs/self::answers or $runs/self::enter[otherwise or @way and $scenes[not(ways/way/@name = current()/enter/@way)]] or @on)" />
  </xsl:template>

  <!-- The conditions in one: the first that holds runs, and what is <otherwise>
       when none does. -->
  <xsl:template name="cases">
    <xsl:param name="things" />
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:param name="last" />
    <xsl:variable name="cases" select="$things/self::condition" />
    <!-- one whose own conditions may all fail leaves it to the next; a computer does
         all that hold -->
    <xsl:variable name="chain" select="$last = '' and not($things/ancestor::computer) and not($cases[condition and not(otherwise) and not(key('tested-with', generate-id()))][following-sibling::condition or following-sibling::otherwise])" />
    <xsl:for-each select="$things[not(self::otherwise)]">
      <xsl:choose>
        <xsl:when test="self::condition">
          <xsl:apply-templates select="." mode="if">
            <xsl:with-param name="indent" select="$indent" /><xsl:with-param name="last" select="$last" /><xsl:with-param name="it" select="$it" />
            <xsl:with-param name="after" select="preceding-sibling::*[1][$chain]/self::condition" />
            <xsl:with-param name="chained" select="$chain and following-sibling::*[1][self::condition or self::otherwise]" />
          </xsl:apply-templates>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="$indent" /><xsl:apply-templates select="." mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="$things/self::otherwise">
      <xsl:choose>
        <xsl:when test="$chain">
          <xsl:variable name="short"><xsl:apply-templates select="preceding-sibling::condition[1]" mode="on-one-line" /></xsl:variable>
          <xsl:choose>
            <xsl:when test="$short = 'true'"><xsl:value-of select="$indent" /></xsl:when>
            <xsl:otherwise><xsl:text> </xsl:text></xsl:otherwise>
          </xsl:choose>
          <xsl:text>else </xsl:text>
          <xsl:choose>
            <xsl:when test="count(*) = 1 and not(condition or found or answers)"><xsl:apply-templates select="*" mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>&#10;</xsl:text></xsl:when>
            <xsl:otherwise>
              <xsl:text>{&#10;</xsl:text>
              <xsl:call-template name="commands"><xsl:with-param name="things" select="*" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
              <xsl:value-of select="concat($indent, '}&#10;')" />
            </xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:otherwise>
          <xsl:call-template name="commands"><xsl:with-param name="things" select="*" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
          <xsl:value-of select="concat($indent, $last, '&#10;')" />
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="condition/otherwise" mode="knows">
    <xsl:if test="not(../condition)">of one that holds no conditions</xsl:if>
    <xsl:if test="../condition[condition and not(otherwise)] and not(ancestor::conditions)">where a condition in it may leave it to the next</xsl:if>
  </xsl:template>

  <!-- One that runs only as it comes to hold, on="start", is watched each frame,
       whether or not one before it runs. -->
  <xsl:template match="scene/conditions/condition/@on | state/conditions/condition/@on" mode="knows">
    <xsl:if test=". != 'start'">for the moment it ends</xsl:if>
    <xsl:if test="../*[@who = 'self'] or ..//self">for each thing on its own</xsl:if>
    <xsl:if test="$watching[2] or generate-id(../../../self::state) = generate-id($states[1])">in more than one state, or in the first</xsl:if>
  </xsl:template>
  <xsl:variable name="watched" select="//condition[@on]" />
  <xsl:variable name="watched-rooms" select="$rooms and $scenes/conditions/condition/@on" />
  <xsl:variable name="watching" select="$states[conditions/condition/@on or scenes/scene/conditions/condition/@on]" />
  <xsl:template match="condition" mode="watch-name">
    <xsl:variable name="words">
      <xsl:choose>
        <xsl:when test="@name"><xsl:value-of select="@name" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat(@object, @class, substring('beginning', 1, 9 * not(@object or @class or @variable)), ' ', translate(@variable, '@', ''), ' ', count(preceding-sibling::condition) + 1)" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:call-template name="own-name"><xsl:with-param name="words" select="$words" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="condition" mode="watch">
    <xsl:variable name="name"><xsl:apply-templates select="." mode="watch-name" /></xsl:variable>
    <xsl:value-of select="concat('  const ', $name, &quot; = watch('&quot;, $name, &quot;', &quot;)" /><xsl:choose>
      <!-- one that tests nothing comes to hold as its scene begins -->
      <xsl:when test="not(*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining or self::sees or self::seen or self::distance or self::any] or @sprite)">true</xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="test" /></xsl:otherwise>
    </xsl:choose><xsl:if test="$watched-rooms and ancestor::scene">, watchedHere</xsl:if><xsl:text>);&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="conditions">
    <xsl:if test="(//throw or //found[distance or @nearest] or //distance[not(*) or remembered] or $watchers or $hearers or $kinds/light/angle and ($dark or $darknesses)) and not(//aim or //chase or //flock or //seek or //pull)"><xsl:call-template name="aiming" /></xsl:if>
    <xsl:call-template name="sensing" />
    <xsl:call-template name="looking" />
    <xsl:if test="//sees | //seen | //noise/past">
      <xsl:text>
// Whether the straight line from the middle of a thing to that of another goes
// through none of the walls.
function canSee(thing, other, walls) {
  if (!other) return false;
  const x = thing.x + thing.width / 2;
  const y = thing.y + thing.height / 2;
  const across = other.x + other.width / 2 - x;
  const down = other.y + other.height / 2 - y;
  return !walls.some(wall => {
    if (</xsl:text><xsl:if test="$hides">!wall.visible || </xsl:if><xsl:text>wall === thing || wall === other) return false;
    return isAcross(wall, x, y, across, down);
  });
}
</xsl:text>
    </xsl:if>
    <xsl:if test="//sees or //seen or //noise/past or $glowing or ($dark or $darknesses) and $shaded or $darknesses and $beams">
      <xsl:text>
// Whether a wall lies on the straight way from a place, so far across and down.
function isAcross(wall, x, y, across, down) {
  const [inX, outX] = stretch(x, across, wall.x, wall.x + wall.width);
  const [inY, outY] = stretch(y, down, wall.y, wall.y + wall.height);
  return Math.max(inX, inY) &lt; Math.min(outX, outY);
}

// What part of the way from a place is between two others: from 0, all of it still
// ahead, to 1.
function stretch(from, way, one, other) {
  if (way === 0) return from &gt; one &amp;&amp; from &lt; other ? [0, 1] : [1, 0];
  const ends = [(one - from) / way, (other - from) / way];
  return [Math.max(0, Math.min(...ends)), Math.min(1, Math.max(...ends))];
}
</xsl:text>
    </xsl:if>
    <xsl:if test="//condition[@distance]">
      <xsl:text>
// How far the middle of a thing is from that of the nearest of some that are there.
function howFar(thing, others) {
  let least;
  for (const other of others) {
    if (other === thing</xsl:text><xsl:if test="$hides"> || !other.visible</xsl:if><xsl:text>) continue;
    const far = </xsl:text><xsl:value-of select="$how-far" /><xsl:text>(
      other.x + other.width / 2 - thing.x - thing.width / 2,
      other.y + other.height / 2 - thing.y - thing.height / 2,
    );
    least = Math.min(far, least ?? far);
  }
  return least;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$watched">
      <xsl:text>
// Whether something holds, and whether it came to and that has not been
// answered yet (began).
let watched = {};
</xsl:text><xsl:if test="$watched-rooms"><xsl:text>let watchedHere = {}; // what the </xsl:text><xsl:value-of select="$scene-one" /><xsl:text> played watches, anew each time it is entered
</xsl:text></xsl:if><xsl:text>
function watch(name, holds</xsl:text><xsl:if test="$watched-rooms">, among = watched</xsl:if><xsl:text>) {
  const it = </xsl:text><xsl:choose><xsl:when test="$watched-rooms">among</xsl:when><xsl:otherwise>watched</xsl:otherwise></xsl:choose><xsl:text>[name] ??= { holds: false, began: false };
  if (holds &amp;&amp; !it.holds) it.began = true;
  it.holds = holds;
  return it;
}
</xsl:text>
    </xsl:if>
    <xsl:for-each select="$scenes[conditions/condition]">
      <xsl:text>&#10;// The first of these that holds runs, and no other in that frame.&#10;function </xsl:text>
      <xsl:apply-templates select="." mode="conditions-name" /><xsl:text>() {&#10;</xsl:text>
      <xsl:apply-templates select="conditions/condition[@on]" mode="watch" />
      <xsl:for-each select="conditions/condition">
        <xsl:apply-templates select="." mode="if"><xsl:with-param name="last" select="substring('return;', 1, 7 * (position() != last() or boolean(.//condition[count(. | $each-found) = count($each-found)][following-sibling::*[self::condition or self::otherwise]]) or boolean(descendant-or-self::condition/condition[condition and not(otherwise)][following-sibling::condition]) or boolean(.//otherwise[../condition[condition and not(otherwise)]])))" /></xsl:apply-templates>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="/game/states/state[conditions/condition]">
      <xsl:text>&#10;// The first of these that holds runs, and no other in that frame.&#10;function </xsl:text>
      <xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'conditions'" /></xsl:apply-templates>
      <xsl:text>() {&#10;</xsl:text>
      <xsl:apply-templates select="conditions/condition[@on]" mode="watch" />
      <xsl:for-each select="conditions/condition">
        <xsl:apply-templates select="." mode="if"><xsl:with-param name="last" select="substring('return;', 1, 7 * (position() != last() or boolean(.//condition[count(. | $each-found) = count($each-found)][following-sibling::*[self::condition or self::otherwise]]) or boolean(descendant-or-self::condition/condition[condition and not(otherwise)][following-sibling::condition]) or boolean(.//otherwise[../condition[condition and not(otherwise)]] or ../../scenes/scene/conditions)))" /></xsl:apply-templates>
      </xsl:for-each>
      <xsl:if test="scenes/scene/conditions"><xsl:value-of select="concat('  ', $scene-one, '.conditions', substring('?.', 1, 2 * boolean(scenes/scene[not(conditions)])), '();&#10;')" /></xsl:if>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
