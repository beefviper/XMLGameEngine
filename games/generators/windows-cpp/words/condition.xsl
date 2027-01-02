<?xml version="1.0" encoding="UTF-8"?>
<!-- condition.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <condition>: a test, and what is done when it holds. A state's are looked at
     when all has moved, and the first that holds is the only one that runs. One in
     a rule of a touch only says when the rule runs. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="exsl">

  <xsl:template match="state/conditions | conditions/condition | condition/@object | condition/@class | condition/@variable | condition/@sprite | condition/@distance | condition/@touching
      | condition/atleast | condition/atmost | condition/above | condition/below | condition/equal | condition/unequal
      | rules/condition | condition/condition | any/condition | condition/any | timer/condition | collision/any | collision/condition | condition/remaining" mode="knows" />
  <xsl:template match="condition/first | condition/otherwise" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::scene and not(ancestor::told) or ancestor::any">in a scene</xsl:when>
      <xsl:when test="self::first and (.//*[self::set or self::inc or self::dec]/@variable = ../condition/@variable or .//*[self::set or self::inc or self::dec]/@variable[contains(., '.')][substring-after(., '.') = ../../../condition/@variable] or .//become/@object = ../condition[@sprite]/@object or .//become[not(@object)] and ../condition[@sprite][not(@object)])"><xsl:if test="count(../condition) != 1 or ../otherwise">that changes what is then asked</xsl:if></xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="condition/@who" mode="knows"><xsl:if test=". != 'self' or not(ancestor::object or ancestor::group)">of another</xsl:if></xsl:template>
  <!-- who="group": of any of the group the rule is in; none of them with <remaining> 0 -->
  <xsl:template match="condition/@who[. = 'group' or . = 'other']" mode="knows" priority="1" />
  <!-- who="other": of what it met -->
  <xsl:template match="condition[@who = 'other']" mode="knows" priority="3">
    <xsl:variable name="met"><xsl:if test="ancestor::collision[not(@edge)]"><xsl:apply-templates select="." mode="the-other" /></xsl:if></xsl:variable>
    <xsl:choose>
      <xsl:when test="$met = ''">of whichever it met</xsl:when>
      <xsl:when test="@distance or @touching or @total or remaining or not(@sprite or @variable)">of what else is so of what it met</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="condition[@who = 'group']" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="not(count(ancestor::group[1] | $grids | $by-letter) = count($grids | $by-letter))">of a group not in rows</xsl:when>
      <xsl:when test="@object or @class or @distance or @touching or not(@sprite or @variable)">of what else is so of its group</xsl:when>
      <xsl:when test="remaining and (@variable or not(number(remaining) = 0))">of how many of its group are left</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- one that only holds others: what of them has none of its own to do is asked at once -->
  <xsl:template match="condition[not(@*)][condition][not(*[not(self::condition or self::first or self::otherwise)])]" mode="knows" priority="2" />
  <xsl:template match="condition" mode="knows" priority="1"><xsl:apply-templates select="." mode="knows-picking" /></xsl:template>
  <!-- of the one that asks, in one of its timers or actions: whether any of a class is on it -->
  <xsl:variable name="asks-what-is-on-it" select="//condition[@touching][not(@object or @class or @who)]" />
  <xsl:template match="condition[@touching][not(@object or @class or @who)]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="not(ancestor::action or ancestor::timer[parent::timers[parent::object or parent::group]])">of nothing</xsl:when>
      <xsl:when test="@sprite or @variable or not(equal = 0 or above = 0 or atleast = 1)">of how many it is on, or more</xsl:when>
      <xsl:when test="not($kinds[not(ancestor::map)][not(.//sprite/circle)]/@class = @touching)">on what is not there, or no box</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="condition" mode="knows-picking">
    <xsl:variable name="tests" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:choose>
      <xsl:when test="any" />
      <xsl:when test="seen or distance"><xsl:if test="count(*[self::seen or self::sees or self::distance]) != 1 or @sprite or @variable or $tests">of a place and more</xsl:if></xsl:when>
      <xsl:when test="sees"><xsl:if test="@* or not(ancestor::*[self::object or self::group])">by what its rule is not about</xsl:if></xsl:when>
      <xsl:when test="@sprite and not(@object or @class) and ancestor::*[self::object or self::group][1][descendant-or-self::*[count(. | $with-looks) = count($with-looks)]]" />
      <xsl:when test="@sprite and not((@object | @class) = ($with-looks/@name | $with-looks/@class))">of the look of no named object with several</xsl:when>
      <xsl:when test="$picking[count(. | current()) = 1] and not(@object or @class)">of nothing it names, for each of them</xsl:when>
      <xsl:when test="$picking[count(. | current()) = 1] and (not($grids[@many][@name = current()/@object or @class = current()/@class]) or $kinds[not(@many)][@class = current()/@class] or ../../condition)">for each of a few that differ</xsl:when>
      <xsl:when test="not($tests) and @sprite" />
      <xsl:when test="remaining and (@variable or @sprite or not(@object or @class))">of some that a test picks</xsl:when>
      <xsl:when test="remaining and not(($kinds[not(parent::map) or self::group and ($dying or $moving-pieces or .//despawn[not(@object)])] | $outer-groups)[@name = current()/@object or @class = current()/@class])">of what is not there, or in a map</xsl:when>
      <xsl:when test="remaining" />
      <xsl:when test="@distance and $tests and not(@class or @variable) and (@object = $objects[not(ancestor::map)]/@name or not(@object) and ancestor::*[self::object or self::group][1]) and ($objects | $kinds | $outer-groups)[not(ancestor::map)][@name = current()/@distance]" />
      <xsl:when test="@touching and (equal = 0 or above = 0 or atleast = 1) and @object = $objects[not(ancestor::map)]/@name and not(@variable or @class or @sprite and equal) and $objects[not(ancestor::map)][@class = current()/@touching]" />
      <xsl:when test="not(@variable and $tests)">unknown</xsl:when>
      <xsl:when test="@object and @class">an object of a class</xsl:when>
      <xsl:when test="@object and not(($grids | $lists)/@name = @object or $objects[@name = current()/@object or parent::group/@name = current()/@object])">of an object that is not in the game's screens</xsl:when>
      <xsl:when test="not(@object or @class) and not(ancestor::collision or ancestor::action or ancestor::*[self::object or self::group][1]//timer)">of no object</xsl:when>
      <xsl:when test="not(@object or @class) and not(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable/@name = @variable or @variable = 'step' and ancestor::action/@name = /game/paths/path/@way or contains(' x y velocity.x velocity.y ', concat(' ', @variable, ' ')) or @variable = 'length' and ancestor::*/entry or @variable = 'filled' and ancestor::*/filled or @variable = 'speed' and $speeding or @variable = 'heading' and (ancestor::*/heading or ancestor::*[self::object or self::group][1]//heading) or contains(' altitude rise ', concat(' ', @variable, ' ')) and ancestor::*/altitude or contains(' resting struck ', concat(' ', @variable, ' ')) and ancestor::*/body or contains(' pull tied ', concat(' ', @variable, ' ')) and ancestor::*/tie)">how its own object moves</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- about one thing that is always there, and asks nothing of it -->
  <xsl:template match="conditions/condition[@object][count(@*) = 1][not(atleast or atmost or above or below or equal or unequal or remaining or any or condition or otherwise or first or sees or seen or distance)]" mode="knows" priority="7">
    <xsl:if test="not(@object = $objects[not(ancestor::map)][count(. | $dying) != count($dying)]/@name)">of what may be out of play, and nothing more</xsl:if>
  </xsl:template>
  <xsl:template match="conditions/condition[@object][count(@*) = 1][not(atleast or atmost or above or below or equal or unequal or remaining or any or condition or otherwise or first or sees or seen or distance)]" mode="test" priority="7" />

  <!-- <condition on="start"> of nothing: once, as its state or its scene begins -->
  <xsl:variable name="begun" select="($states | $states/scenes/scene)/conditions[condition[@on = 'start'][not(@object or @class)]]" />
  <xsl:template match="condition/@on" mode="knows" />
  <xsl:template match="condition[@on]" mode="knows" priority="2">
    <xsl:if test="@on != 'start' or any or not(count(. | $beginning) = count($beginning) or count(.. | $begun) = count($begun))">of when a test stops holding, or in another</xsl:if>
  </xsl:template>
  <!-- of something: once each time that begins to be so -->
  <xsl:variable name="beginning" select="($states | $states/scenes/scene)/conditions/condition[@on = 'start'][@object or @class]" />
  <xsl:key name="beginning-named" match="condition[@on = 'start'][@object or @class][@name]" use="@name" />
  <!-- one for all the scenes' of a name -->
  <xsl:variable name="beginnings" select="$beginning[not(@name) or generate-id() = generate-id(key('beginning-named', @name)[1])]" />
  <xsl:template name="beginning-name">
    <xsl:call-template name="camel"><xsl:with-param name="name"><xsl:value-of select="@name" /><xsl:if test="not(@name)"><xsl:value-of select="concat(../../@name, ' ', count(preceding-sibling::condition) + 1)" /></xsl:if> begins</xsl:with-param></xsl:call-template>
  </xsl:template>
  <xsl:template name="beginning-type">
    <xsl:if test="$beginning">
// Something that is done once each time it begins to be so.
struct Beginning
{
	bool held = false;
	bool due = false;

	void see(bool holds)
	{
		due = due || (holds &amp;&amp; !held);
		held = holds;
	}
	bool now() { return std::exchange(due, false); }
};
</xsl:if>
  </xsl:template>
  <xsl:template name="beginning-fields">
    <xsl:for-each select="$beginnings"><xsl:text>&#9;&#9;Beginning </xsl:text><xsl:call-template name="beginning-name" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="beginnings-again">
    <xsl:param name="of" select="$beginnings" />
    <xsl:for-each select="$of"><xsl:text>&#9;&#9;</xsl:text><xsl:call-template name="beginning-name" /><xsl:text> = {};&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="new-name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, self::scenes/@one, ' new')" /></xsl:call-template></xsl:template>

  <!-- variable="speed": how fast it goes, where nothing has a number called that -->
  <xsl:variable name="speeding" select="//condition[@variable = 'speed'][not(//variable/@name = 'speed')]" />
  <xsl:template name="speed-of">
    <xsl:if test="$speeding">
      <xsl:text>
// How fast it goes, whichever way.
inline float speedOf(const Thing&amp; thing) { return std::hypot(thing.velocity.x, thing.velocity.y); }
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- those that do something to each it holds for, or to the others of them -->
  <xsl:variable name="picking" select="$states/conditions//condition[*[not(self::condition)][@who = 'self' or @who = 'others' or @as = 'self' or .//self or .//others]][not(@class) or not(@class = $players/@class) or @total]" />

  <!-- paddle1.score >= 11 || paddle2.score >= 11: any of the things it is about -->
  <xsl:template match="condition" mode="test">
    <xsl:param name="thing" />
    <xsl:param name="wrap" select="false()" />
    <xsl:param name="which" select="false()" />
    <xsl:param name="seen" select="false()" />
    <xsl:variable name="variable" select="@variable" />
    <xsl:variable name="sprite" select="@sprite" />
    <xsl:variable name="number" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:variable name="none-left" select="remaining" />
    <xsl:variable name="against">
      <xsl:choose>
        <xsl:when test="atleast"> &gt;= </xsl:when>
        <xsl:when test="atmost"> &lt;= </xsl:when>
        <xsl:when test="above"> &gt; </xsl:when>
        <xsl:when test="below"> &lt; </xsl:when>
        <xsl:when test="equal"> == </xsl:when>
        <xsl:otherwise> != </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$number"><xsl:apply-templates select="$number" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:if>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="count(. | $beginning) = count($beginning) and not($seen)"><xsl:call-template name="beginning-name" />.now()</xsl:when>
      <xsl:when test="@on and not(@object or @class)"><xsl:for-each select="(ancestor::state | ancestor::scenes)[last()]"><xsl:call-template name="new-name" /></xsl:for-each></xsl:when>
      <xsl:when test="count(. | $nearest-of-class) = count($nearest-of-class)"><xsl:apply-templates select="." mode="nearest-of-class" /></xsl:when>
      <xsl:when test="count(. | $extremes) = count($extremes)"><xsl:apply-templates select="." mode="extreme" /></xsl:when>
      <xsl:when test="count(. | $totals) = count($totals)"><xsl:apply-templates select="." mode="total" /></xsl:when>
      <!-- other.look == Mouse::Look::Run -->
      <xsl:when test="@who = 'other'">
        <xsl:variable name="rule" select="ancestor::collision[last()]" />
        <xsl:variable name="met"><xsl:apply-templates select="." mode="the-other" /></xsl:variable>
        <xsl:for-each select="($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object or member/@name = $rule/@object][1]">
          <xsl:if test="$sprite"><xsl:value-of select="concat($met, '.look == ')" /><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template><xsl:if test="$number"> &amp;&amp; </xsl:if></xsl:if>
          <xsl:if test="$number"><xsl:value-of select="$met" /><xsl:apply-templates select="." mode="part"><xsl:with-param name="part" select="$variable" /></xsl:apply-templates><xsl:value-of select="$against" /></xsl:if>
        </xsl:for-each>
      </xsl:when>
      <!-- !any(boulders, [const Boulder&amp; each) { return each.look == Look::Round; }) -->
      <xsl:when test="@who = 'group'">
        <xsl:for-each select="ancestor::group[1]">
          <xsl:variable name="each"><xsl:choose><xsl:when test="group">each-></xsl:when><xsl:otherwise>each.</xsl:otherwise></xsl:choose></xsl:variable>
          <xsl:value-of select="substring('!', 1, number(boolean($none-left)))" /><xsl:text>any(</xsl:text><xsl:apply-templates select="self::*[not(group)]" mode="field" /><xsl:apply-templates select="self::*[group]" mode="list" /><xsl:text>, [</xsl:text><xsl:if test="$number[* or string(number(.)) = 'NaN']">this</xsl:if><xsl:if test="count(. | $by-letter) = count($by-letter)"><xsl:if test="$number[* or string(number(.)) = 'NaN']">, </xsl:if><xsl:value-of select="concat('&amp;', $thing)" /></xsl:if><xsl:text>](const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat(substring('&amp;', 1, number(not(group))), substring('*', 1, number(boolean(group))))" /><xsl:text> each) { return </xsl:text>
          <xsl:if test="(. | .//group)[count(. | $dying) = count($dying)]"><xsl:value-of select="concat($each, 'visible &amp;&amp; ')" /></xsl:if>
          <xsl:if test="count(. | $by-letter) = count($by-letter)"><xsl:value-of select="concat($each, 'letter == ', $thing, '.letter &amp;&amp; ')" /></xsl:if>
          <xsl:if test="$sprite"><xsl:value-of select="$each" /><xsl:text>look == </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template><xsl:if test="$number"> &amp;&amp; </xsl:if></xsl:if>
          <xsl:if test="$number"><xsl:value-of select="$each" /><xsl:variable name="part"><xsl:apply-templates select="." mode="part"><xsl:with-param name="part" select="$variable" /></xsl:apply-templates></xsl:variable><xsl:value-of select="concat(substring($part, 2), $against)" /></xsl:if>
          <xsl:text>; })</xsl:text>
        </xsl:for-each>
      </xsl:when>
      <xsl:when test="remaining"><xsl:call-template name="remaining" /></xsl:when>
      <xsl:when test="seen | distance"><xsl:apply-templates select="seen | distance" mode="test"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:when test="sees"><xsl:apply-templates select="sees" mode="test"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:when test="@distance">
        <!-- distance(lamb, shepherd) &lt; calling -->
        <xsl:variable name="one" select="$objects[@name = current()/@distance]" />
        <xsl:variable name="from"><xsl:choose><xsl:when test="@object"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /></xsl:when><xsl:otherwise><xsl:value-of select="$thing" /></xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:variable name="nearest"><xsl:call-template name="nearest-of"><xsl:with-param name="name" select="@distance" /><xsl:with-param name="thing" select="string($from)" /></xsl:call-template></xsl:variable>
        <xsl:choose>
          <xsl:when test="$one">
            <xsl:if test="count($one | $dying) = count($dying)"><xsl:value-of select="concat(substring-after($nearest, '&amp;'), '.visible &amp;&amp; ')" /></xsl:if>
            <xsl:if test="count($one | $roomed/descendant-or-self::*) = count($roomed/descendant-or-self::*)"><xsl:value-of select="concat(substring-after($nearest, '&amp;'), '.here &amp;&amp; ')" /></xsl:if>
            <xsl:value-of select="concat('distance(', $from, ', ', substring-after($nearest, '&amp;'), ')', $against)" />
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('distanceToN', substring($nearest, 2), $against)" /></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <!-- isOnAny(cabbage, starlings) -->
      <xsl:when test="@touching and not(@object or @class or @who)">
        <xsl:variable name="its" select="$kinds[@class = current()/@touching]" />
        <xsl:variable name="none" select="boolean(equal)" />
        <xsl:if test="$its[2]"><xsl:value-of select="concat(substring('!', 1, 1 * $none), '(')" /></xsl:if>
        <xsl:for-each select="$its">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:if test="$none and not($its[2])">!</xsl:if>
          <xsl:value-of select="concat('isOnAny(', $thing, ', ')" /><xsl:call-template name="all-of-kind" /><xsl:text>)</xsl:text>
        </xsl:for-each>
        <xsl:if test="$its[2]">)</xsl:if>
      </xsl:when>
      <!-- !overlapping(hero, reeds): none of that class; of a look too: drain.look == Drain::Look::Open && ... -->
      <xsl:when test="@touching">
        <xsl:variable name="object"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /></xsl:variable>
        <xsl:variable name="none" select="boolean(equal)" />
        <xsl:variable name="its" select="$objects[@class = current()/@touching]" />
        <xsl:if test="@sprite">
          <xsl:variable name="shown" select="@sprite" />
          <xsl:value-of select="concat($object, '.look == ')" />
          <xsl:for-each select="$objects[@name = current()/@object]"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$shown" /></xsl:call-template></xsl:for-each>
          <xsl:text> &amp;&amp; </xsl:text>
        </xsl:if>
        <xsl:if test="not($none) and $its[2]">(</xsl:if>
        <xsl:for-each select="$its">
          <xsl:if test="position() &gt; 1"><xsl:choose><xsl:when test="$none"> &amp;&amp; </xsl:when><xsl:otherwise> || </xsl:otherwise></xsl:choose></xsl:if>
          <xsl:if test="$none">!</xsl:if><xsl:value-of select="concat('overlapping(', $object, ', ')" /><xsl:apply-templates select="." mode="field" /><xsl:text>)</xsl:text>
        </xsl:for-each>
        <xsl:if test="not($none) and $its[2]">)</xsl:if>
      </xsl:when>
      <xsl:when test="any"><xsl:apply-templates select="any" mode="test"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="wrap" select="$wrap" /></xsl:apply-templates></xsl:when>
      <xsl:when test="@object or @class">
        <xsl:variable name="about" select="$objects[@name = current()/@object or parent::group/@name = current()/@object or @class = current()/@class or parent::group/@class = current()/@class] | ($grids | $lists)[@name = current()/@object or @class = current()/@class]" />
        <xsl:if test="$wrap and count($about) &gt; 1">(</xsl:if>
        <xsl:for-each select="$about">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:variable name="it"><xsl:apply-templates select="." mode="one" /></xsl:variable>
          <xsl:variable name="field"><xsl:choose>
            <xsl:when test="self::group"><xsl:value-of select="$it" /></xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="field" /></xsl:otherwise>
          </xsl:choose></xsl:variable>
          <xsl:if test="self::group">
            <xsl:choose><xsl:when test="$which">which(</xsl:when><xsl:otherwise>any(</xsl:otherwise></xsl:choose>
            <xsl:apply-templates select="." mode="field" /><xsl:text>, [</xsl:text><xsl:if test="$number"><xsl:if test="$number[* or string(number(.)) = 'NaN']">this</xsl:if></xsl:if><xsl:text>](const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $it, ') { return ')" />
          </xsl:if>
          <xsl:if test="$sprite">
            <xsl:value-of select="$field" /><xsl:text>.look == </xsl:text>
            <xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template>
            <xsl:if test="$number"> &amp;&amp; </xsl:if>
          </xsl:if>
          <xsl:if test="$number">
            <xsl:choose>
              <xsl:when test="$variable = 'speed' and $speeding"><xsl:value-of select="concat('speedOf(', $field, ')')" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="$field" /><xsl:apply-templates select="." mode="part"><xsl:with-param name="part" select="$variable" /></xsl:apply-templates></xsl:otherwise>
            </xsl:choose>
            <xsl:value-of select="$against" />
          </xsl:if>
          <xsl:if test="self::group">; })</xsl:if>
        </xsl:for-each>
        <xsl:if test="$wrap and count($about) &gt; 1">)</xsl:if>
      </xsl:when>
      <xsl:otherwise>
        <xsl:if test="$sprite">
          <xsl:value-of select="$thing" /><xsl:text>.look == </xsl:text>
          <xsl:for-each select="ancestor::*[self::object or self::group][1]"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
          <xsl:if test="$variable"> &amp;&amp; </xsl:if>
        </xsl:if>
        <xsl:choose>
          <xsl:when test="not($variable)" />
          <xsl:when test="$variable = 'speed' and $speeding"><xsl:value-of select="concat('speedOf(', $thing, ')')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$thing" /><xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="part"><xsl:with-param name="part" select="$variable" /></xsl:apply-templates></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="$number"><xsl:value-of select="$against" /></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="any" mode="test">
    <xsl:param name="thing" />
    <xsl:param name="wrap" select="false()" />
    <!-- none of them near is so of none at all too -->
    <xsl:variable name="asked" select="condition[not(number(remaining) = 0 and @class = ../condition[@total = 'lowest'][@distance][above or atleast]/@class)]" />
    <xsl:if test="$wrap and $asked[2]">(</xsl:if>
    <xsl:for-each select="$asked">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:apply-templates select="." mode="test"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:if test="$wrap and $asked[2]">)</xsl:if>
  </xsl:template>

  <!-- every test of a rule: all must hold -->
  <xsl:template match="collision" mode="tests">
    <xsl:param name="thing" />
    <xsl:variable name="tests">
      <!-- which part of each: what its rule in this one says too -->
      <xsl:if test="@by or @hitbox">
        <test>
          <xsl:value-of select="concat('partsTouch(', $thing, ', ')" />
          <xsl:choose><xsl:when test="ancestor-or-self::collision/@hitbox"><xsl:apply-templates select="ancestor-or-self::collision[@hitbox][1]/@hitbox" mode="part-name" /></xsl:when><xsl:otherwise>Part::Any</xsl:otherwise></xsl:choose>
          <xsl:text>, other, </xsl:text>
          <xsl:choose><xsl:when test="ancestor-or-self::collision/@by"><xsl:apply-templates select="ancestor-or-self::collision[@by][1]/@by" mode="part-name" /></xsl:when><xsl:otherwise>Part::Any</xsl:otherwise></xsl:choose>
          <xsl:text>)</xsl:text>
        </test>
      </xsl:if>
      <xsl:if test="@sprite">
        <test>
          <!-- as they touched, when a rule for that touch changes it -->
          <xsl:variable name="rule" select="ancestor-or-self::collision[last()]" />
          <xsl:if test="not($rule/../collision[string(@class) = string($rule/@class) and string(@object) = string($rule/@object) and boolean(@edge) = boolean($rule/@edge)]//become[not(@object)])"><xsl:value-of select="concat($thing, '.')" /></xsl:if>
          <xsl:text>look == </xsl:text>
          <xsl:variable name="sprite" select="@sprite" />
          <xsl:for-each select="ancestor::*[self::object or self::group][1]"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
        </test>
      </xsl:if>
      <xsl:if test="@among"><test><xsl:text>among(other, </xsl:text><xsl:apply-templates select="($kinds | $outer-groups)[@name = current()/@among]" mode="field" /><xsl:text>)</xsl:text></test></xsl:if>
      <xsl:if test="@unless"><test><xsl:apply-templates select="@unless" mode="test"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></test></xsl:if>
      <xsl:for-each select="condition | any">
        <test><xsl:apply-templates select="." mode="test"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="wrap" select="last() &gt; 1 or ../@sprite or ../@unless or ../@among or ../@by or ../@hitbox" /></xsl:apply-templates></test>
      </xsl:for-each>
    </xsl:variable>
    <xsl:for-each select="exsl:node-set($tests)/test"><xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if><xsl:value-of select="." /></xsl:for-each>
  </xsl:template>

  <!-- what is done first would change what is then asked: that is asked before it -->
  <xsl:key name="asked-before" match="condition/first[.//*[self::set or self::inc or self::dec]/@variable = ../condition/@variable or .//*[self::set or self::inc or self::dec]/@variable[contains(., '.')][substring-after(., '.') = ../../../condition/@variable] or .//become/@object = ../condition[@sprite]/@object or .//become[not(@object)] and ../condition[@sprite][not(@object)]]" use="generate-id(..)" />
  <!-- One that holds others: what is done first, then the first of them that holds,
       or what is done otherwise. Those that only hold others themselves are asked
       together with what they hold. -->
  <xsl:template match="condition" mode="choices">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="depth" select="count(ancestor-or-self::condition[first or otherwise])" />
    <xsl:variable name="above" select="count(ancestor-or-self::condition)" />
    <xsl:variable name="apart" select="count(ancestor::otherwise | ancestor::answers)" />
    <xsl:variable name="before" select="boolean(key('asked-before', generate-id()))" />
    <xsl:if test="$before"><xsl:for-each select="condition"><xsl:value-of select="concat($indent, 'const bool goesOn = ')" /><xsl:call-template name="tests-below"><xsl:with-param name="above" select="$above" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template><xsl:text>; // as it was before&#10;</xsl:text></xsl:for-each></xsl:if>
    <xsl:call-template name="lines"><xsl:with-param name="commands" select="first/*" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:for-each select=".//condition[not(ancestor::any)][not(condition) or first or otherwise][count(ancestor::condition[first or otherwise]) = $depth][count(ancestor::otherwise | ancestor::answers) = $apart]">
      <xsl:variable name="test"><xsl:choose><xsl:when test="$before">goesOn</xsl:when><xsl:otherwise><xsl:call-template name="tests-below"><xsl:with-param name="above" select="$above" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:apply-templates select="." mode="if"><xsl:with-param name="test" select="string($test)" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="word" select="substring('else ', 1, 5 * (position() &gt; 1))" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:if test="otherwise">
      <xsl:choose>
        <xsl:when test="count(otherwise/*) = 1 and not(otherwise/*[self::condition or self::found or self::answers])"><xsl:value-of select="concat($indent, 'else { ')" /><xsl:apply-templates select="otherwise/*" mode="statement"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text> }&#10;</xsl:text></xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat($indent, 'else&#10;', $indent, '{&#10;')" />
          <xsl:call-template name="lines"><xsl:with-param name="commands" select="otherwise/*" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:call-template>
          <xsl:value-of select="concat($indent, '}&#10;')" />
        </xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>
  <xsl:template name="tests-below">
    <xsl:param name="above" />
    <xsl:param name="thing" />
    <xsl:variable name="tests" select="ancestor-or-self::condition[count(ancestor-or-self::condition) &gt; $above][@* or *[not(self::condition or self::first or self::otherwise)]][count(. | $some-player) != count($some-player)]" />
    <xsl:for-each select="$tests">
      <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
      <xsl:apply-templates select="." mode="test"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="wrap" select="last() &gt; 1" /></xsl:apply-templates>
    </xsl:for-each>
  </xsl:template>
  <!-- if ($test) and what it does, or what the others it holds do -->
  <xsl:template match="condition" mode="if"><xsl:param name="test" /><xsl:param name="thing" /><xsl:param name="indent" select="'&#9;&#9;'" /><xsl:param name="word" select="''" /><xsl:apply-templates select="." mode="if-any"><xsl:with-param name="test" select="$test" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="word" select="$word" /></xsl:apply-templates></xsl:template>
  <xsl:template match="condition" mode="if-any">
    <xsl:param name="test" />
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:param name="word" select="''" />
    <xsl:choose>
      <xsl:when test="condition and $test = '' and $word = ''">
        <xsl:apply-templates select="." mode="choices"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
      </xsl:when>
      <xsl:when test="condition">
        <xsl:value-of select="concat($indent, $word)" /><xsl:if test="$test != ''"><xsl:value-of select="concat('if (', $test, ')')" /></xsl:if><xsl:value-of select="concat('&#10;', $indent, '{&#10;')" />
        <xsl:apply-templates select="." mode="choices"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:apply-templates>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="when">
          <xsl:with-param name="test" select="$test" />
          <xsl:with-param name="commands" select="@on[not(../@object or ../@class)] | *[not(self::any or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining or self::sees or self::seen or self::distance or self::among or self::same)]" />
          <xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="word" select="$word" />
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- if ($test) { one; two; }, a line each when there are more; no if when
       $test is nothing. $word goes before the if (else). -->
  <xsl:template name="when">
    <xsl:param name="test" />
    <xsl:param name="commands" />
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:param name="word" select="''" />
    <xsl:choose>
      <xsl:when test="$test = ''">
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="count($commands) &lt; 2 and not($commands[self::condition or self::collision or self::found or self::answers or self::enter/otherwise])">
        <xsl:value-of select="concat($indent, $word, 'if (', $test, ') { ')" />
        <xsl:apply-templates select="$commands" mode="statement"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>
        <xsl:text> }&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat($indent, $word, 'if (', $test, ')&#10;', $indent, '{&#10;')" />
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:call-template>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A line each. What follows one that can be refused, in an action or a timer,
       is done only when it is not: if (hop(...)) { play(...); } -->
  <xsl:template name="lines">
    <xsl:param name="commands" />
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="refusable"><xsl:if test="$commands[2]/ancestor::*[self::action or self::timer[not(../parent::state)] or self::then] or $commands[2] and $commands[1][self::shove or self::merge or self::send or self::bounce[../@edge][ancestor::collisions/lockstep]]"><xsl:apply-templates select="$commands[1]" mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:if></xsl:variable>
    <xsl:variable name="then"><xsl:apply-templates select="$commands[1]" mode="then" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="not($commands)" />
      <xsl:when test="$then != ''">
        <xsl:value-of select="$indent" /><xsl:apply-templates select="$commands[1]" mode="made-one" />
        <xsl:value-of select="concat('&#10;', $indent, '{&#10;', $indent, '&#9;')" />
        <xsl:variable name="puts"><xsl:apply-templates select="$commands[1]" mode="puts"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:variable><xsl:value-of select="str:replace(normalize-space($puts), '; ', concat(';&#10;', $indent, '&#9;'))" /><xsl:text>&#10;</xsl:text>
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands[position() &gt; 1]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:call-template>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:when>
      <xsl:when test="$commands[1][self::found or self::answers]">
        <xsl:apply-templates select="$commands[1]" mode="lines"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands[position() &gt; 1]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$commands[1][self::collision]">
        <xsl:for-each select="$commands[1]">
          <xsl:call-template name="when">
            <xsl:with-param name="test"><xsl:apply-templates select="." mode="tests"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:with-param>
            <xsl:with-param name="commands" select="*[not(self::condition or self::any)]" />
            <xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands[position() &gt; 1]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <!-- into a scene if there is one, and what is done where there is none -->
      <xsl:when test="$commands[1][self::enter/otherwise or self::read/otherwise]">
        <xsl:choose>
          <xsl:when test="$commands[1]/self::read"><xsl:value-of select="concat($indent, 'if (!')" /><xsl:apply-templates select="$commands[1]" mode="asked"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>)</xsl:text></xsl:when>
          <xsl:when test="$commands[1]/@numbered"><xsl:value-of select="concat($indent, 'if (!')" /><xsl:apply-templates select="$commands[1]" mode="entered" /><xsl:text>)</xsl:text></xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat($indent, 'if (')" /><xsl:apply-templates select="$commands[1]" mode="there" /><xsl:text>) { </xsl:text><xsl:apply-templates select="$commands[1]" mode="entered" />
            <xsl:value-of select="concat(' }&#10;', $indent, 'else')" />
          </xsl:otherwise>
        </xsl:choose>
        <xsl:variable name="others" select="$commands[1]/otherwise/*[count(. | $entered-next) != count($entered-next)]" />
        <xsl:choose>
          <xsl:when test="count($others) = 1 and not($others[self::condition or self::enter/otherwise or self::read/otherwise])"><xsl:text> { </xsl:text><xsl:apply-templates select="$others" mode="statement"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text> }&#10;</xsl:text></xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('&#10;', $indent, '{&#10;')" />
            <xsl:call-template name="lines"><xsl:with-param name="commands" select="$others" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:call-template>
            <xsl:value-of select="concat($indent, '}&#10;')" />
          </xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands[position() &gt; 1]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <!-- in a timer: what is in it is done if it holds, and then what comes after it -->
      <xsl:when test="$commands[1][self::condition]">
        <xsl:for-each select="$commands[1]">
          <xsl:variable name="test"><xsl:call-template name="tests-below"><xsl:with-param name="above" select="count(ancestor::condition)" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:variable>
          <xsl:apply-templates select="." mode="if"><xsl:with-param name="test" select="string($test)" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
        </xsl:for-each>
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands[position() &gt; 1]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <!-- some that come one after the other: if (spawnPeg(...) && spawnPeg(...)) -->
      <xsl:when test="$refusable != '' and ($commands[1][self::spawn[column]] and $commands[2][self::spawn[column]] or $commands[1][self::send] and $commands[2][self::send] and $commands[last()][not(self::send)])">
        <xsl:variable name="next" select="$commands[not(self::spawn[column][not(count)] or self::send)][1]" />
        <xsl:variable name="rest" select="count($next/following-sibling::*[count(. | $commands) = count($commands)]) + boolean($next)" />
        <xsl:variable name="run" select="$commands[position() &lt;= count($commands) - $rest]" />
        <xsl:call-template name="when">
          <xsl:with-param name="test"><xsl:for-each select="$run"><xsl:if test="position() &gt; 1"><xsl:value-of select="concat('&#10;', $indent, '&#9;&amp;&amp; ')" /></xsl:if><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:for-each></xsl:with-param>
          <xsl:with-param name="commands" select="$commands[position() &gt; count($run)]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" />
        </xsl:call-template>
      </xsl:when>
      <xsl:when test="$refusable != ''">
        <xsl:call-template name="when"><xsl:with-param name="test" select="string($refusable)" /><xsl:with-param name="commands" select="$commands[position() &gt; 1]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="statement"><xsl:apply-templates select="$commands[1]" mode="statement"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:variable>
        <xsl:if test="$statement != ''"><xsl:value-of select="concat($indent, $statement, '&#10;')" /></xsl:if>
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands[position() &gt; 1]" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="@* | *" mode="refusable" />
  <xsl:template match="@* | *" mode="then" />
  <xsl:template match="condition/@on" mode="statement"><xsl:for-each select="(ancestor::state | ancestor::scenes)[last()]"><xsl:call-template name="new-name" /></xsl:for-each> = false;</xsl:template>

  <!-- One that is about each it holds for: what is done to the others of them, to
       itself, and then once. -->
  <xsl:template match="condition" mode="for-each">
    <xsl:param name="word" />
    <xsl:variable name="group" select="$grids[@name = current()/@object or @class = current()/@class]" />
    <xsl:variable name="type"><xsl:apply-templates select="$group" mode="type" /></xsl:variable>
    <xsl:variable name="one"><xsl:apply-templates select="$group" mode="one" /></xsl:variable>
    <xsl:variable name="commands" select="*[not(self::any or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining or self::sees or self::seen or self::distance or self::among or self::same)]" />
    <xsl:variable name="others" select="$commands[@who = 'others']" />
    <xsl:variable name="own" select="$commands[@who = 'self' or @as = 'self' or .//self][not(@who = 'others')]" />
    <xsl:value-of select="concat('&#9;&#9;', $word, 'if (const auto found = ')" /><xsl:apply-templates select="." mode="test"><xsl:with-param name="which" select="true()" /></xsl:apply-templates>
    <xsl:value-of select="concat('; !found.empty())&#10;&#9;&#9;{&#10;&#9;&#9;&#9;for (', $type, '&amp; ', $one, ' : found)&#10;&#9;&#9;&#9;{&#10;')" />
    <xsl:if test="$others">
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;for (', $type, '&amp; other : ')" /><xsl:apply-templates select="$group" mode="field" />
      <xsl:value-of select="concat(')&#10;&#9;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;&#9;if (&amp;other == &amp;', $one, ') { continue; }&#10;')" />
      <xsl:call-template name="lines"><xsl:with-param name="commands" select="$others" /><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;&#9;'" /></xsl:call-template>
      <xsl:text>&#9;&#9;&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="lines"><xsl:with-param name="commands" select="$own" /><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
    <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
    <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands[count(. | $own | $others) != count($own | $others)]" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="condition" mode="verb">
    <xsl:variable name="asked" select="($states/conditions | $states/computer | /game/computers | //action | //timer)//condition[@sprite or @variable][@object = ($grids | $lists)/@name or @class = ($grids | $lists)/@class][count(. | $totals) != count($totals) or not($totals)][count(. | $extremes) != count($extremes) or not($extremes) or @total = 'lowest' and (atmost or below) or @total = 'highest' and (atleast or above)]" />
    <xsl:if test="$asked[count(. | $picking) != count($picking)] or //condition[@who = 'group']">
// Whether that is so of any of them.
template &lt;typename Things, typename Test&gt;
bool any(const Things&amp; things, Test test)
{
	return std::any_of(things.begin(), things.end(), test);
}
</xsl:if>
    <xsl:if test="$picking">
// Those of them that is so of.
template &lt;typename Things, typename Test&gt;
auto which(Things&amp; things, Test test)
{
	std::vector&lt;std::reference_wrapper&lt;typename Things::value_type&gt;&gt; found;
	for (auto&amp; thing : things)
	{
		if (test(thing)) { found.push_back(thing); }
	}
	return found;
}
</xsl:if>
  </xsl:template>

  <!-- What the object a rule is about is: the one whose rule it is, or what a
       state's condition looks at. -->
  <xsl:template name="whose-part">
    <xsl:param name="part" />
    <xsl:variable name="condition" select="ancestor::condition[@object or @class][1]" />
    <xsl:variable name="rule" select="(ancestor::collision[last()] | ancestor::found[1])[last()][current()/@who = 'other']" />
    <xsl:choose>
      <xsl:when test="$rule"><xsl:apply-templates select="($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object or member/@name = $rule/@object][1]" mode="part"><xsl:with-param name="part" select="$part" /></xsl:apply-templates></xsl:when>
      <xsl:when test="ancestor::object or ancestor::group"><xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="part"><xsl:with-param name="part" select="$part" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$kinds[@name = $condition/@object or @class = $condition/@class][1]" mode="part"><xsl:with-param name="part" select="$part" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A state's: the first that holds, one inside others when they do too. -->
  <xsl:template match="state" mode="conditions">
    <xsl:param name="first" />
    <xsl:variable name="own" select="conditions//condition[not(ancestor::any)][not(condition) or first or otherwise][not(ancestor::condition[first or otherwise])]" />
    <xsl:variable name="each" select="$own | scenes/scene/conditions//condition[not(ancestor::any)][not(condition)]" />
    <xsl:if test="$each">
      <xsl:if test="not($first)"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:for-each select="$beginnings[generate-id(ancestor::state) = generate-id(current())]"><xsl:text>&#9;&#9;</xsl:text><xsl:call-template name="beginning-name" /><xsl:text>.see(</xsl:text><xsl:apply-templates select="." mode="test"><xsl:with-param name="seen" select="true()" /></xsl:apply-templates><xsl:text>);&#10;</xsl:text></xsl:for-each>
      <xsl:if test="$each[2]">&#9;&#9;// the first of these that holds&#10;</xsl:if>
      <!-- the state's before its scene's -->
      <xsl:for-each select="$each">
        <xsl:sort select="count(ancestor::scene)" data-type="number" />
        <xsl:variable name="test">
          <xsl:variable name="where"><xsl:apply-templates select="ancestor::scene/conditions" mode="where" /></xsl:variable>
          <xsl:value-of select="$where" /><xsl:if test="$where != ''"> &amp;&amp; </xsl:if>
          <xsl:for-each select="ancestor-or-self::condition[@* or *[not(self::condition or self::first or self::otherwise)]][count(. | $some-player) != count($some-player)]">
            <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
            <xsl:apply-templates select="." mode="test"><xsl:with-param name="wrap" select="last() &gt; 1 or $where != ''" /></xsl:apply-templates>
          </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="word"><xsl:if test="position() &gt; 1">else </xsl:if></xsl:variable>
        <xsl:choose>
          <xsl:when test="count(. | $picking) = count($picking)"><xsl:apply-templates select="." mode="for-each"><xsl:with-param name="word" select="string($word)" /></xsl:apply-templates></xsl:when>
          <xsl:otherwise>
            <xsl:apply-templates select="." mode="if"><xsl:with-param name="test" select="string($test)" /><xsl:with-param name="word" select="string($word)" /></xsl:apply-templates>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
