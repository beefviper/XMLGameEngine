<?xml version="1.0" encoding="UTF-8"?>
<!-- dice.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 11, 2026 -->

<!-- A table of dice (Five Dice; kinds.xsl, $dice-state), as windows-cpp-shape's
     dice.xsl writes it: a die and a box are objects in lists, and every
     number worked out live a function:

       function offer(box)    // what the dice would score there
       function housePattern() // 1 when the dice make a full house
       function cardBest()    // the card's best pick

     The actions of the objects there are functions of the one they are
     done to (roll(die), write(box)), and the keys answer the player on
     turn when a person has that seat (seated()). The computer presses
     what a person would. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- die: one of a group -->
  <xsl:template name="dice-one">
    <xsl:param name="group" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="$group/@class" /></xsl:call-template>
  </xsl:template>
  <!-- column for dice in a row, row for boxes in a column -->
  <xsl:template name="dice-place">
    <xsl:param name="group" select="." />
    <xsl:choose>
      <xsl:when test="$group/columns">column</xsl:when>
      <xsl:otherwise>row</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- the styles a die can wear over its pictures' own -->
  <xsl:template name="dice-styles">
    <xsl:param name="group" select="." />
    <xsl:for-each select="$group/actions//become/@style">
      <xsl:if test="not(. = preceding::become[ancestor::group[1] = $group]/@style)"><s><xsl:value-of select="." /></s></xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- A variable worked out live, as a call: cardBest(), offer(box). -->
  <xsl:template name="worked-name">
    <xsl:param name="variable" select="." />
    <xsl:variable name="owner" select="$variable/ancestor::*[self::object or self::group][1]" />
    <xsl:choose>
      <xsl:when test="count($owner | $dice-groups) = count($dice-groups)"><xsl:call-template name="camel"><xsl:with-param name="name" select="$variable/@name" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($owner/@name, ' ', $variable/@name)" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A number of a die or a box, in a function of it: die.worth, offer(box). -->
  <xsl:template name="dice-number">
    <xsl:param name="group" />
    <xsl:param name="name" />
    <xsl:param name="one"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$group" /></xsl:call-template></xsl:param>
    <xsl:variable name="variable" select="$group/variables/variable[@name = $name]" />
    <xsl:choose>
      <xsl:when test="$variable/@update = 'live'">
        <xsl:call-template name="worked-name"><xsl:with-param name="variable" select="$variable" /></xsl:call-template>
        <xsl:value-of select="concat('(', $one, ')')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat($one, '.')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="$name" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A name of the table's: dice.1.worth dice[0].worth, two.10.pick
       pick(two[9]), three.pattern threePattern(), cup.worth cupWorth(),
       second.person 1 while a person has the second seat. -->
  <xsl:template name="dice-name">
    <xsl:param name="first" />
    <xsl:param name="rest" />
    <xsl:param name="in" select="''" />
    <xsl:variable name="group" select="$dice-groups[@name = $first]" />
    <xsl:choose>
      <xsl:when test="$group">
        <xsl:call-template name="dice-number">
          <xsl:with-param name="group" select="$group" />
          <xsl:with-param name="name" select="substring-after($rest, '.')" />
          <xsl:with-param name="one" select="concat($first, '[', number(substring-before($rest, '.')) - 1, ']')" />
        </xsl:call-template>
      </xsl:when>
      <xsl:when test="($judges | $cups)[@name = $first]">
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($first, ' ', $rest)" /></xsl:call-template>
        <xsl:text>()</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('(people &gt;= ', count($dice-players/member[@name = $first]/preceding-sibling::member) + 1, ' ? 1 : 0)')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- An action's function: roll(die); cardRoll() where a die has one of
       that name too. -->
  <xsl:template name="dice-action-name">
    <xsl:param name="action" select="." />
    <xsl:variable name="owner" select="$action/../.." />
    <xsl:choose>
      <xsl:when test="count($owner | $dice-groups) != count($dice-groups) and $dice-groups/actions/action/@name = $action/@name">
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($owner/@name, ' ', $action/@name)" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="$action/@name" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The die's or box's own numbers, those its actions change. -->
  <xsl:template name="dice-fields">
    <xsl:for-each select="variables/variable[not(@update = 'live')]/@name | actions//set[@who = 'self']/@variable">
      <name><xsl:value-of select="." /></name>
    </xsl:for-each>
  </xsl:template>

  <!-- let dice = startDice(); ...: the lists, and who is on turn -->
  <xsl:template name="dice-state">
    <xsl:for-each select="$dice-groups">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$dice-players">
      <xsl:text>let </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' turn')" /></xsl:call-template>
      <xsl:value-of select="concat(' = 1; // which of the ', @name, ' is on turn, from 1&#10;')" />
    </xsl:for-each>
    <xsl:if test="$computer/manner">
      <xsl:text>let computerWaited = 0; // seconds into the computer's turn
let computerSinceTap = Infinity; // seconds since its last key
let computerLastKey = 0; // which that was, by its place in the seat
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- Each list as it starts, from newGame(). -->
  <xsl:template name="dice-starts">
    <xsl:for-each select="$dice-groups">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$dice-players">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' turn')" /></xsl:call-template>
      <xsl:text> = 1;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The few small functions the patterns are judged with. -->
  <xsl:template name="dice-helpers">
    <xsl:variable name="group" select="$dice[@class = $judges[1]/holds/@class]" />
    <xsl:variable name="one"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$group" /></xsl:call-template></xsl:variable>
    <xsl:variable name="number"><xsl:call-template name="camel"><xsl:with-param name="name" select="/game/patterns//*[@variable][1]/@variable" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('// How many dice show each number.&#10;function facesOf(dice) {&#10;&#9;const faces = new Array(', count($group/sprite) + 1, ').fill(0);&#10;&#9;for (const ', $one, ' of dice) { ++faces[', $one, '.', $number, ']; }&#10;&#9;return faces;&#10;}&#10;')" />
    <xsl:text>
// Whether the faces show each of `sizes` alike, the biggest first, each a
// number of its own: the fewest dice of a number that are enough.
function makesAlike(faces, sizes) {
	const left = [...faces];
	for (const size of sizes) {
		let fit = 0;
		for (let face = 1; face &lt; left.length; ++face) {
			if (left[face] &gt;= size &amp;&amp; (fit === 0 || left[face] &lt; left[fit])) { fit = face; }
		}
		if (fit === 0) { return false; }
		left[fit] = 0;
	}
	return true;
}

// Whether the faces hold `length` numbers in a row.
function makesRun(faces, length) {
	let inRow = 0;
	for (let face = 1; face &lt; faces.length; ++face) {
		inRow = faces[face] &gt; 0 ? inRow + 1 : 0;
		if (inRow &gt;= length) { return true; }
	}
	return false;
}
</xsl:text>
  </xsl:template>

  <xsl:template name="dice-functions">
    <!-- each list as it starts -->
    <xsl:for-each select="$dice-groups">
      <xsl:variable name="one"><xsl:call-template name="dice-one" /></xsl:variable>
      <xsl:variable name="place"><xsl:call-template name="dice-place" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="looks" select="sprite[@name]" />
      <xsl:variable name="styles"><xsl:call-template name="dice-styles" /></xsl:variable>
      <xsl:variable name="group" select="." />
      <xsl:value-of select="concat('&#10;// The ', @name, ' as they start, a ', @class, ' each: its place, its look and its numbers.&#10;function ')" />
      <xsl:call-template name="start-name" />
      <xsl:value-of select="concat('() {&#10;&#9;const ', $named, ' = [];&#10;&#9;for (let at = 0; at &lt; ', normalize-space(columns | rows), '; ++at) {&#10;&#9;&#9;', $named, '.push({ ', $place, ': at + 1')" />
      <xsl:if test="count($looks) &gt; 1"><xsl:value-of select="concat(', look: &quot;', $looks[1]/@name, '&quot;')" /></xsl:if>
      <xsl:if test="exsl:node-set($styles)/s"><xsl:text>, colors: "own"</xsl:text></xsl:if>
      <xsl:variable name="fields"><xsl:call-template name="dice-fields" /></xsl:variable>
      <xsl:for-each select="exsl:node-set($fields)/name[not(. = preceding-sibling::name)]">
        <xsl:variable name="declared" select="$group/variables/variable[@name = current()]" />
        <xsl:text>, </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="." /></xsl:call-template>
        <xsl:text>: </xsl:text>
        <xsl:choose>
          <xsl:when test="$declared"><xsl:value-of select="normalize-space($declared)" /></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:value-of select="concat(' });&#10;&#9;}&#10;&#9;return ', $named, ';&#10;}&#10;')" />
    </xsl:for-each>
    <!-- the cup's worth, the judges' patterns -->
    <xsl:for-each select="$cups">
      <xsl:variable name="group" select="$dice[@class = current()/holds/@class]" />
      <xsl:variable name="one"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$group" /></xsl:call-template></xsl:variable>
      <xsl:variable name="number"><xsl:call-template name="camel"><xsl:with-param name="name" select="holds/counts/@variable" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', holds/counts/@variable, ' of the dice the ', @name, ' holds, added up.&#10;function ')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' ', holds/counts/@variable)" /></xsl:call-template>
      <xsl:value-of select="concat('() {&#10;&#9;let ', $number, ' = 0;&#10;&#9;for (const ', $one, ' of ')" />
      <xsl:call-template name="object-name"><xsl:with-param name="object" select="$group" /></xsl:call-template>
      <xsl:value-of select="concat(') { ', $number, ' += ', $one, '.', $number, '; }&#10;&#9;return ', $number, ';&#10;}&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$judges">
      <xsl:variable name="pattern" select="/game/patterns[@name = current()/holds/score/@patterns]/pattern" />
      <xsl:value-of select="concat('&#10;// 1 when the dice make ', @name, '.&#10;function ')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' pattern')" /></xsl:call-template>
      <xsl:text>() {&#10;&#9;return </xsl:text>
      <xsl:if test="$pattern/alike">
        <xsl:text>makesAlike(facesOf(dice), [</xsl:text>
        <xsl:for-each select="$pattern/alike">
          <xsl:sort select="number(.)" data-type="number" order="descending" />
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:value-of select="normalize-space(.)" />
        </xsl:for-each>
        <xsl:text>])</xsl:text>
      </xsl:if>
      <xsl:if test="$pattern/alike and $pattern/run"> &amp;&amp; </xsl:if>
      <xsl:for-each select="$pattern/run">
        <xsl:value-of select="concat('makesRun(facesOf(dice), ', normalize-space(.), ')')" />
      </xsl:for-each>
      <xsl:text> ? 1 : 0;&#10;}&#10;</xsl:text>
    </xsl:for-each>
    <!-- every number worked out live -->
    <xsl:for-each select="$dice-worked[not(@name = preceding::variable[@update = 'live'][ancestor::group[1][count(. | $box-columns) = count($box-columns)]]/@name and ancestor::group[1][count(. | $box-columns) = count($box-columns)])]">
      <xsl:call-template name="worked-function" />
    </xsl:for-each>
    <xsl:for-each select="$dice-state//condition[@total = 'sum']">
      <xsl:variable name="group" select="$dice-groups[@name = current()/@object]" />
      <xsl:variable name="one"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$group" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', @variable, ' of the ', @object, ', added up.&#10;function ')" />
      <xsl:call-template name="dice-total-name" />
      <xsl:value-of select="concat('() {&#10;&#9;let total = 0;&#10;&#9;for (const ', $one, ' of ', @object, ') { total += ')" />
      <xsl:call-template name="worked-name"><xsl:with-param name="variable" select="$group/variables/variable[@name = current()/@variable]" /></xsl:call-template>
      <xsl:value-of select="concat('(', $one, '); }&#10;&#9;return total;&#10;}&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$dice-players">
      <xsl:text>&#10;// Whether a person plays the one on turn.&#10;function seated() {&#10;&#9;return </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' turn')" /></xsl:call-template>
      <xsl:text> &lt;= people;&#10;}&#10;</xsl:text>
    </xsl:for-each>
    <!-- the actions -->
    <xsl:for-each select="$dice-records/actions/action | $dice-actions">
      <xsl:call-template name="dice-action-function" />
    </xsl:for-each>
    <xsl:if test="$computer"><xsl:call-template name="dice-computer-function" /></xsl:if>
  </xsl:template>
  <xsl:template name="dice-total-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@object, ' ', @variable, ' total')" /></xsl:call-template>
  </xsl:template>

  <!-- A number worked out live: return what it says; a box's rows that
       say otherwise each a case of their own. -->
  <xsl:template name="worked-function">
    <xsl:variable name="owner" select="ancestor::*[self::object or self::group][1]" />
    <xsl:variable name="variable" select="." />
    <xsl:variable name="rows" select="$owner/row[variables/variable[@name = current()/@name]]" />
    <xsl:variable name="grouped" select="count($owner | $dice-groups) = count($dice-groups)" />
    <xsl:variable name="one"><xsl:if test="$grouped"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$owner" /></xsl:call-template></xsl:if></xsl:variable>
    <xsl:text>&#10;function </xsl:text>
    <xsl:call-template name="worked-name" />
    <xsl:value-of select="concat('(', $one, ') {&#10;')" />
    <xsl:choose>
      <xsl:when test="$rows">
        <xsl:value-of select="concat('&#9;switch (', $one, '.row) {&#10;')" />
        <xsl:for-each select="$rows">
          <xsl:value-of select="concat('&#9;case ', @number, ': return ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="variables/variable[@name = $variable/@name]" /><xsl:with-param name="self" select="$owner" /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;default: return </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$owner" /></xsl:call-template>
        <xsl:text>;&#10;&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#9;return </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$owner" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- who an action is done to: die, or card for an object -->
  <xsl:template name="dice-who">
    <xsl:param name="self" />
    <xsl:choose>
      <xsl:when test="count($self | $dice-groups) = count($dice-groups)"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$self" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="dice-action-function">
    <xsl:variable name="owner" select="../.." />
    <xsl:variable name="grouped" select="count($owner | $dice-groups) = count($dice-groups)" />
    <xsl:choose>
      <xsl:when test="$grouped"><xsl:value-of select="concat('&#10;// A ', $owner/@class, $quote, 's ', @name, '.&#10;function ')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#10;// The ', $owner/@name, $quote, 's ', @name, '.&#10;function ')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="dice-action-name" />
    <xsl:text>(</xsl:text>
    <xsl:if test="$grouped"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$owner" /></xsl:call-template></xsl:if>
    <xsl:text>) {&#10;</xsl:text>
    <xsl:variable name="lines">
      <xsl:apply-templates select="*" mode="dice"><xsl:with-param name="self" select="$owner" /></xsl:apply-templates>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
      <xsl:with-param name="indent" select="'&#9;'" />
    </xsl:call-template>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- A test of an action's condition, or the computer's: its number
       against what it says; a look it shows; a column's numbers added up. -->
  <xsl:template name="dice-test">
    <xsl:param name="self" />
    <xsl:variable name="compare" select="*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal][1]" />
    <xsl:variable name="target" select="$everything[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="@sprite">
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$target" /></xsl:call-template>
        <xsl:value-of select="concat('.look === &quot;', @sprite, '&quot;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:choose>
          <xsl:when test="@total = 'sum'"><xsl:call-template name="dice-total-name" /><xsl:text>()</xsl:text></xsl:when>
          <xsl:when test="$dice-groups[@name = current()/@object]">
            <!-- any of a column -->
            <xsl:variable name="group" select="$dice-groups[@name = current()/@object]" />
            <xsl:variable name="one"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$group" /></xsl:call-template></xsl:variable>
            <xsl:value-of select="concat(@object, '.some((', $one, ') =&gt; ')" />
            <xsl:call-template name="dice-number"><xsl:with-param name="group" select="$group" /><xsl:with-param name="name" select="@variable" /></xsl:call-template>
          </xsl:when>
          <xsl:when test="@object">
            <xsl:call-template name="name-or-number"><xsl:with-param name="text" select="concat(@object, '.', @variable)" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
          </xsl:when>
          <xsl:otherwise>
            <xsl:variable name="own"><self><xsl:value-of select="@variable" /></self></xsl:variable>
            <xsl:call-template name="value"><xsl:with-param name="node" select="exsl:node-set($own)" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:choose>
          <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
          <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
          <xsl:when test="$compare/self::above"> &gt; </xsl:when>
          <xsl:when test="$compare/self::below"> &lt; </xsl:when>
          <xsl:when test="$compare/self::equal"> === </xsl:when>
          <xsl:otherwise> !== </xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
        <xsl:if test="not(@total) and $dice-groups[@name = current()/@object]">)</xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Verbs in an action there, a line each. -->
  <xsl:template match="condition" mode="dice">
    <xsl:param name="self" />
    <xsl:variable name="test"><xsl:call-template name="dice-test"><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
    <xsl:variable name="body">
      <xsl:apply-templates select="*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal)]" mode="dice"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
    </xsl:variable>
    <xsl:call-template name="block-lines">
      <xsl:with-param name="header" select="concat('if (', $test, ')')" />
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
    </xsl:call-template>
  </xsl:template>

  <!-- a variable it changes: die.kept, card.rolls -->
  <xsl:template name="dice-target">
    <xsl:param name="self" />
    <xsl:param name="path" select="@variable" />
    <xsl:choose>
      <xsl:when test="not(contains($path, '.'))">
        <xsl:call-template name="dice-who"><xsl:with-param name="self" select="$self" /></xsl:call-template>
        <xsl:text>.</xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="$path" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="name-or-number"><xsl:with-param name="text" select="$path" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="set[@group]" mode="dice">
    <xsl:variable name="group" select="$dice-groups[@name = current()/@group]" />
    <xsl:variable name="one"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$group" /></xsl:call-template></xsl:variable>
    <line>
      <xsl:value-of select="concat('for (const ', $one, ' of ', @group, ') { ', $one, '.')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template>
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$group" /></xsl:call-template>
      <xsl:text>; }</xsl:text>
    </line>
  </xsl:template>
  <xsl:template match="set" mode="dice">
    <xsl:param name="self" />
    <line>
      <xsl:call-template name="dice-target"><xsl:with-param name="self" select="$self" /></xsl:call-template>
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template>
      <xsl:text>;</xsl:text>
    </line>
  </xsl:template>
  <xsl:template match="inc | dec" mode="dice">
    <xsl:param name="self" />
    <xsl:variable name="target"><xsl:call-template name="dice-target"><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
    <line>
      <xsl:choose>
        <xsl:when test="normalize-space(.) = '' and self::inc"><xsl:value-of select="concat('++', $target, ';')" /></xsl:when>
        <xsl:when test="normalize-space(.) = ''"><xsl:value-of select="concat('--', $target, ';')" /></xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="$target" />
          <xsl:choose>
            <xsl:when test="self::inc"> += </xsl:when>
            <xsl:otherwise> -= </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template>
          <xsl:text>;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </line>
  </xsl:template>
  <xsl:template match="copy" mode="dice">
    <xsl:param name="self" />
    <xsl:variable name="from"><self><xsl:value-of select="@variable" /></self></xsl:variable>
    <line>
      <xsl:call-template name="dice-target"><xsl:with-param name="self" select="$self" /><xsl:with-param name="path" select="@into" /></xsl:call-template>
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="exsl:node-set($from)" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
      <xsl:text>;</xsl:text>
    </line>
  </xsl:template>
  <xsl:template match="play" mode="dice">
    <line><xsl:call-template name="play-line" /></line>
  </xsl:template>
  <xsl:template match="become" mode="dice">
    <xsl:param name="self" />
    <xsl:variable name="group" select="$dice-groups[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="$group">
        <!-- every one of a column that shows the look from= names -->
        <xsl:variable name="one"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$group" /></xsl:call-template></xsl:variable>
        <line>
          <xsl:value-of select="concat('for (const ', $one, ' of ', @object, ') { ')" />
          <xsl:if test="@from"><xsl:value-of select="concat('if (', $one, '.look === &quot;', @from, '&quot;) { ')" /></xsl:if>
          <xsl:value-of select="concat($one, '.look = &quot;', @sprite, '&quot;;')" />
          <xsl:if test="@from"> }</xsl:if>
          <xsl:text> }</xsl:text>
        </line>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="who"><xsl:call-template name="dice-who"><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
        <line>
          <xsl:choose>
            <xsl:when test="@style"><xsl:value-of select="concat($who, '.colors = &quot;', @style, '&quot;;')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat($who, '.look = &quot;', @sprite, '&quot;;')" /></xsl:otherwise>
          </xsl:choose>
        </line>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="trigger" mode="dice">
    <xsl:param name="self" />
    <xsl:variable name="group" select="$dice-groups[@name = current()/@object]" />
    <xsl:variable name="of" select="$dice-groups[@name = substring-before(current()/@object, '.')]" />
    <xsl:variable name="action" select="($group | $of | $everything[@name = current()/@object] | $self[not(current()/@object)])/actions/action[@name = current()/@action]" />
    <xsl:variable name="call"><xsl:call-template name="dice-action-name"><xsl:with-param name="action" select="$action" /></xsl:call-template></xsl:variable>
    <line>
      <xsl:choose>
        <xsl:when test="$group">
          <xsl:variable name="one"><xsl:call-template name="dice-one"><xsl:with-param name="group" select="$group" /></xsl:call-template></xsl:variable>
          <xsl:value-of select="concat('for (const ', $one, ' of ', @object, ') { ', $call, '(', $one, '); }')" />
        </xsl:when>
        <xsl:when test="$of">
          <xsl:value-of select="concat($call, '(', $of/@name, '[', number(substring-after(@object, '.')) - 1, ']);')" />
        </xsl:when>
        <xsl:when test="not(@object) and count($self | $dice-groups) = count($dice-groups)">
          <xsl:value-of select="concat($call, '(')" />
          <xsl:call-template name="dice-one"><xsl:with-param name="group" select="$self" /></xsl:call-template>
          <xsl:text>);</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($call, '();')" /></xsl:otherwise>
      </xsl:choose>
    </line>
  </xsl:template>
  <xsl:template match="pass" mode="dice">
    <xsl:variable name="players" select="$dice-players[@name = current()/@object]" />
    <xsl:variable name="turn"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($players/@name, ' turn')" /></xsl:call-template></xsl:variable>
    <line><xsl:value-of select="concat($turn, ' = ', $turn, ' % ', count($players/member), ' + 1;')" /></line>
  </xsl:template>

  <!-- The keys of the screen the dice are on: a person's, while a person
       plays the one on turn. -->
  <xsl:template name="dice-key-lines">
    <xsl:param name="kind" select="'key'" />
    <xsl:variable name="first" select="$dice-state/inputs/seat[input][1]" />
    <xsl:variable name="turn"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($dice-players/@name, ' turn')" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="$first/input">
      <xsl:variable name="input" select="." />
      <xsl:variable name="action" select="$everything[@name = current()/trigger/@object]/actions/action[@name = current()/trigger/@action]" />
      <xsl:variable name="call"><xsl:call-template name="dice-action-name"><xsl:with-param name="action" select="$action" /></xsl:call-template></xsl:variable>
      <xsl:choose>
        <xsl:when test="$kind = 'key' and button[not(starts-with(., 'pad'))]">
          <line>
            <xsl:text>if (seated() &amp;&amp; (</xsl:text>
            <xsl:for-each select="button[not(starts-with(., 'pad'))]">
              <xsl:if test="position() &gt; 1"> || </xsl:if>
              <xsl:text>code === </xsl:text>
              <xsl:call-template name="key-code"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template>
            </xsl:for-each>
            <xsl:value-of select="concat(')) { ', $call, '(); }')" />
          </line>
        </xsl:when>
        <xsl:when test="$kind = 'pad' and button[starts-with(., 'pad')]">
          <!-- each seat's pad, on its turn -->
          <xsl:for-each select="$dice-state/inputs/seat[input or @from = $first/@number]">
            <xsl:variable name="seat" select="@number" />
            <line>
              <xsl:value-of select="concat('if (seated() &amp;&amp; ', $turn, ' === ', $seat, ' &amp;&amp; (')" />
              <xsl:for-each select="$input/button[starts-with(., 'pad')]">
                <xsl:if test="position() &gt; 1"> || </xsl:if>
                <xsl:text>(</xsl:text>
                <xsl:call-template name="pad-test"><xsl:with-param name="button" select="concat('pad', $seat, substring(normalize-space(.), 4))" /></xsl:call-template>
                <xsl:text>)</xsl:text>
              </xsl:for-each>
              <xsl:value-of select="concat(')) { ', $call, '(); }')" />
            </line>
          </xsl:for-each>
        </xsl:when>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- In frame(): the objects' timers there, and the computer's turn. -->
  <xsl:template name="dice-frame-lines">
    <xsl:for-each select="$everything[count(ancestor::state[1] | $dice-state) = 1]/timers/timer[every]">
      <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="../.." /></xsl:call-template></xsl:variable>
      <xsl:variable name="timer"><xsl:value-of select="concat($named, '.')" /><xsl:call-template name="timer-name" /></xsl:variable>
      <xsl:variable name="every"><xsl:call-template name="value"><xsl:with-param name="node" select="every" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;// the ', ../../@name, $quote, 's timer: every ', normalize-space(every), ' seconds&#10;&#9;', $timer, ' -= elapsed;&#10;&#9;while (', $timer, ' &lt;= 0) {&#10;&#9;&#9;', $timer, ' += ', $every, ';&#10;')" />
      <xsl:variable name="lines">
        <xsl:apply-templates select="*[not(self::every)]" mode="dice"><xsl:with-param name="self" select="../.." /></xsl:apply-templates>
      </xsl:variable>
      <xsl:call-template name="print-lines">
        <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$computer">
      <xsl:choose>
        <xsl:when test="$computer/manner"><xsl:text>&#9;if (seated()) { computerWaited = 0; }&#10;&#9;else { computerPlays(elapsed); }&#10;&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>&#9;if (!seated()) { computerPlays(); }&#10;&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>

  <!-- computerPlays(): for the one on turn when nobody has its seat, each
       of its conditions that holds presses what it holds. -->
  <xsl:template name="dice-computer-function">
    <xsl:choose>
      <xsl:when test="$computer/manner">
        <xsl:value-of select="concat('&#10;// The computer in seat ', $computer/@seat, ': it presses what a person would, as a person would.&#10;function computerPlays(elapsed) {&#10;&#9;computerWaited += elapsed;&#10;&#9;computerSinceTap += elapsed;&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#10;// The computer in seat ', $computer/@seat, ': it presses what a person would.&#10;function computerPlays() {&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="body">
      <xsl:for-each select="$computer/condition"><xsl:call-template name="dice-computer-condition" /></xsl:for-each>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;'" />
    </xsl:call-template>
    <xsl:text>}&#10;</xsl:text>
    <xsl:if test="$computer/manner">
      <xsl:variable name="pause"><xsl:call-template name="dice-manner"><xsl:with-param name="part" select="$computer/manner/pause" /></xsl:call-template></xsl:variable>
      <xsl:variable name="pace"><xsl:call-template name="dice-manner"><xsl:with-param name="part" select="$computer/manner/pace" /></xsl:call-template></xsl:variable>
      <xsl:variable name="beat"><xsl:call-template name="dice-manner"><xsl:with-param name="part" select="$computer/manner/beat" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// Whether the computer', $quote, 's key may go down now: not for ', $pause, ' seconds into its turn,&#10;// then ', $beat, ' after its last key, or ', $pace, ' when it is the same key again.&#10;function computerTaps(key) {&#10;')" />
      <xsl:value-of select="concat('&#9;const wait = key === computerLastKey ? ', $pace, ' : ', $beat, ';&#10;')" />
      <xsl:value-of select="concat('&#9;if (computerWaited &lt; ', $pause, ' || computerSinceTap &lt; wait) { return false; }&#10;')" />
      <xsl:text>	computerLastKey = key;
	computerSinceTap = 0;
	return true;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- a part of the computer's manner, in seconds: 0 when left out -->
  <xsl:template name="dice-manner">
    <xsl:param name="part" />
    <xsl:choose>
      <xsl:when test="$part"><xsl:value-of select="normalize-space($part)" /></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="dice-computer-condition">
    <xsl:param name="before" select="''" />
    <xsl:variable name="test"><xsl:call-template name="dice-test" /></xsl:variable>
    <xsl:variable name="tests">
      <xsl:if test="$before != ''"><xsl:value-of select="concat($before, ' &amp;&amp; ')" /></xsl:if>
      <xsl:value-of select="$test" />
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="count(condition) = 1 and not(hold)">
        <xsl:for-each select="condition">
          <xsl:call-template name="dice-computer-condition"><xsl:with-param name="before" select="$tests" /></xsl:call-template>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="body">
          <xsl:for-each select="hold">
            <xsl:variable name="button" select="@button" />
            <xsl:variable name="input" select="$dice-state/inputs/seat[input][1]/input[button = $button]" />
            <line>
              <xsl:if test="$computer/manner"><xsl:value-of select="concat('if (computerTaps(', count($input/preceding-sibling::input) + 1, ')) { ')" /></xsl:if>
              <xsl:call-template name="dice-action-name"><xsl:with-param name="action" select="$everything[@name = $input/trigger/@object]/actions/action[@name = $input/trigger/@action]" /></xsl:call-template>
              <xsl:text>();</xsl:text>
              <xsl:if test="$computer/manner"><xsl:text> return; }</xsl:text></xsl:if>
            </line>
          </xsl:for-each>
          <xsl:for-each select="condition">
            <xsl:call-template name="dice-computer-condition" />
          </xsl:for-each>
        </xsl:variable>
        <xsl:call-template name="block-lines">
          <xsl:with-param name="header" select="concat('if (', $tests, ')')" />
          <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- const dieKeptColors = ..., each style a die can wear over its
       pictures' own; and diePicture(die), its picture by look. -->
  <xsl:template name="dice-pictures">
    <xsl:for-each select="$dice-records[sprite/bitmap]">
      <xsl:variable name="group" select="." />
      <xsl:variable name="one"><xsl:call-template name="dice-one" /></xsl:variable>
      <xsl:variable name="own" select="$all-styles[@name = $pictures[@name = current()/sprite[1]/bitmap/@from]/@style]" />
      <xsl:variable name="styles"><xsl:call-template name="dice-styles" /></xsl:variable>
      <xsl:for-each select="exsl:node-set($styles)/s">
        <xsl:text>const </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($one, ' ', ., ' colors')" /></xsl:call-template>
        <xsl:text> = </xsl:text>
        <xsl:call-template name="palette-of"><xsl:with-param name="style" select="$own" /><xsl:with-param name="over" select="$all-styles[@name = current()]" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#10;// A ', $one, $quote, 's picture, by its look.&#10;function ', $one, 'Picture(', $one, ') {&#10;&#9;switch (', $one, '.look) {&#10;')" />
      <xsl:for-each select="sprite[@name]">
        <xsl:value-of select="concat('&#9;case &quot;', @name, '&quot;: return ')" />
        <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = current()/bitmap/@from]" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;&#9;return </xsl:text>
      <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $group/sprite[1]/bitmap/@from]" /></xsl:call-template>
      <xsl:text>;&#10;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The dice in the cup, each in its place; a column of boxes, each row
       its words by its look. -->
  <xsl:template name="dice-draw-lines">
    <xsl:variable name="group" select="." />
    <xsl:variable name="first" select="$dice-records[@class = current()/@class]" />
    <xsl:variable name="one"><xsl:call-template name="dice-one" /></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="place"><xsl:call-template name="dice-place" /></xsl:variable>
    <line><xsl:value-of select="concat('for (const ', $one, ' of ', $named, ') {')" /></line>
    <xsl:choose>
      <xsl:when test="$first/sprite/bitmap">
        <xsl:variable name="cup" select="$cups[holds/@class = current()/@class]" />
        <xsl:variable name="bitmap" select="$pictures[@name = $first/sprite[1]/bitmap/@from]" />
        <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="$cup/position/x" /><xsl:with-param name="self" select="$cup" /></xsl:call-template></xsl:variable>
        <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="$cup/position/y" /><xsl:with-param name="self" select="$cup" /></xsl:call-template></xsl:variable>
        <xsl:variable name="w"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="h"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
        <xsl:variable name="styles"><xsl:call-template name="dice-styles"><xsl:with-param name="group" select="$first" /></xsl:call-template></xsl:variable>
        <xsl:variable name="colors">
          <xsl:for-each select="exsl:node-set($styles)/s">
            <xsl:value-of select="concat($one, '.colors === &quot;', ., '&quot; ? ')" />
            <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($one, ' ', ., ' colors')" /></xsl:call-template>
            <xsl:text> : </xsl:text>
          </xsl:for-each>
          <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
        </xsl:variable>
        <line depth="1">
          <xsl:value-of select="concat('pixels(', $one, 'Picture(', $one, '), ', $x, ' + ', normalize-space($cup/holds/spread/x), ' * (', $one, '.', $place, ' - 1), ', $y)" />
          <xsl:if test="$cup/holds/spread/y"><xsl:value-of select="concat(' + ', normalize-space($cup/holds/spread/y), ' * (', $one, '.', $place, ' - 1)')" /></xsl:if>
          <xsl:value-of select="concat(', ', $w, ', ', $h, ', ', $colors, ');')" />
        </line>
      </xsl:when>
      <xsl:otherwise>
        <!-- each row its offset below the first -->
        <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="padding" select="padding/y" />
        <line depth="1"><xsl:value-of select="concat('let at = ', $y, ' + (', $one, '.', $place, ' - 1) * ')" /><xsl:call-template name="value"><xsl:with-param name="node" select="$padding" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="3" /></xsl:call-template><xsl:text>;</xsl:text></line>
        <xsl:for-each select="row[padding/y]">
          <line depth="1">
            <xsl:value-of select="concat('if (', $one, '.', $place, ' &gt;= ', @number, ') { at += ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="padding/y" /><xsl:with-param name="self" select="$group" /><xsl:with-param name="wrap" select="1" /></xsl:call-template>
            <xsl:text> - </xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="$padding" /><xsl:with-param name="self" select="$group" /><xsl:with-param name="wrap" select="2" /></xsl:call-template>
            <xsl:text>; }</xsl:text>
          </line>
        </xsl:for-each>
        <xsl:for-each select="$first/sprite[text]">
          <xsl:variable name="words">
            <xsl:text>String(</xsl:text>
            <xsl:call-template name="dice-number"><xsl:with-param name="group" select="$first" /><xsl:with-param name="name" select="normalize-space(text/number/self)" /></xsl:call-template>
            <xsl:text>)</xsl:text>
          </xsl:variable>
          <xsl:variable name="style"><xsl:call-template name="style-name"><xsl:with-param name="style" select="text/@style" /></xsl:call-template></xsl:variable>
          <line depth="1">
            <xsl:if test="position() &gt; 1">else </xsl:if>
            <xsl:value-of select="concat('if (', $one, '.look === &quot;', @name, '&quot;) { text(', $words, ', ', $style, ', ', $x, ', at); }')" />
          </line>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
    <line>}</line>
  </xsl:template>
</xsl:stylesheet>
