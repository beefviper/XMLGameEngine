<?xml version="1.0" encoding="UTF-8"?>
<!-- prepare.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Run on the game before generate.xsl: what a thing takes from around it is
     written out where it is (../words/prepare.xsl). Then a group whose members
     are all alike, though they have names, is also only counted when no rule names
     one (many="8"). Nor do those that only start each at a place or a speed of
     their own: that is a <start> each. And what is counted is an array of so many, as rows of things
     are: it has <columns>8</columns>. Rows that do more than stand there are
     counted so too, and are placed="rows": each starts at its place among them.

     Walls and the like, still blocks of one color, are one array too, a <block> each.

     A thing whose picture is another in each scene shows the scene's:
     <bitmap scene="raiders" />, and each scene has <look name="raiders"><bitmap>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:import href="../words/prepare.xsl" />

  <xsl:variable name="enters-afresh" select="true()" />
  <xsl:variable name="groups-of-one" select="true()" />
  <xsl:variable name="made-by-turns" select="true()" />
  <xsl:variable name="told-by-cell" select="false()" />
  <xsl:variable name="told-by-variables" select="false()" />
  <xsl:variable name="one-on-a-map" select="false()" />
  <xsl:variable name="shared-maps-laid" select="false()" />

  <!-- a style for the marked choice stays one: no row of words has looks -->
  <xsl:template match="group[menu/marked/@style]/sprite | group[menu/marked/@style]/*[self::row or self::column or self::cell or self::member]/sprite | menu/marked/@style" mode="menus">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="menus" /></xsl:copy>
  </xsl:template>

  <!-- a condition says itself what it does first -->
  <xsl:template match="condition/first" mode="animated"><first><xsl:apply-templates select="node()" mode="animated" /></first></xsl:template>

  <!-- twice: first two of a name in different states are told apart -->
  <xsl:template match="/">
    <xsl:param name="apart" select="false()" />
    <xsl:choose>
      <xsl:when test="$apart">
        <xsl:variable name="prepared"><xsl:apply-imports /></xsl:variable>
        <xsl:variable name="alike"><xsl:apply-templates select="exsl:node-set($prepared)/node()" mode="alike" /></xsl:variable>
        <xsl:choose>
          <xsl:when test="exsl:node-set($alike)//group[@kind-of]"><xsl:apply-templates select="exsl:node-set($alike)/node()" mode="as-one" /></xsl:when>
          <xsl:otherwise><xsl:copy-of select="$alike" /></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="ordered"><xsl:if test="/game/deeds or //talks"><xsl:apply-templates select="node()" mode="orders" /></xsl:if></xsl:variable>
        <xsl:variable name="asked"><xsl:apply-templates select="node()[not(/game/deeds or //talks)] | exsl:node-set($ordered)/node()" mode="places" /></xsl:variable>
        <xsl:variable name="named"><xsl:if test="//object/holds"><xsl:apply-templates select="exsl:node-set($asked)/node()" mode="told-by-number" /></xsl:if></xsl:variable>
        <xsl:variable name="stated"><xsl:apply-templates select="exsl:node-set($asked)/node()[not(//object/holds)] | exsl:node-set($named)/node()" mode="states" /></xsl:variable>
        <xsl:variable name="told"><xsl:apply-templates select="exsl:node-set($stated)/node()" mode="apart" /></xsl:variable>
        <xsl:apply-templates select="exsl:node-set($told)"><xsl:with-param name="apart" select="true()" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- columns or rows side by side that are of one piece are the groups of a group of
       its name, so they are of one kind -->
  <xsl:key name="piece-in-rows" match="/game/objects/group[columns or rows][actions]" use="@name" />
  <xsl:template match="state/objects/group[key('piece-in-rows', @from) and @from = (preceding-sibling::*[1] | following-sibling::*[1])/@from]" mode="told-by-number">
    <group piece="{@from}"><xsl:apply-templates select="@* | node()" mode="told-by-number" /></group>
  </xsl:template>
  <xsl:template match="objects/group[@piece]" mode="alike" priority="9">
    <xsl:if test="not(@piece = preceding-sibling::*[1]/@piece)">
      <xsl:variable name="piece" select="@piece" />
      <group name="{@piece}">
        <xsl:copy-of select="@class" />
        <xsl:apply-templates select="actions" mode="alike" />
        <xsl:for-each select=". | following-sibling::group[@piece = $piece]"><xsl:apply-templates select="." mode="in-rows" /></xsl:for-each>
      </group>
    </xsl:if>
  </xsl:template>

  <!-- a few that are held, when one is told apart by its number: dice.3 is dice3, a
       member with the number of its column -->
  <xsl:key name="held-class" match="holds/@class" use="." />
  <xsl:key name="numbered-of" match="@object[string(number(substring-after(., '.'))) != 'NaN']" use="substring-before(., '.')" />
  <xsl:template match="@* | node()" mode="told-by-number"><xsl:copy><xsl:apply-templates select="@* | node()" mode="told-by-number" /></xsl:copy></xsl:template>
  <xsl:template match="@object[contains(., '.')] | @variable[contains(., '.')] | @into[contains(., '.')] | text()[contains(., '.')]" mode="told-by-number">
    <xsl:variable name="said" select="normalize-space(.)" />
    <xsl:variable name="group" select="substring-before($said, '.')" />
    <xsl:variable name="number" select="substring-before(concat(substring-after($said, '.'), '.'), '.')" />
    <xsl:variable name="known" select="string(number($number)) != 'NaN' and //objects//group[@name = $group][columns][key('held-class', @class)]" />
    <xsl:variable name="now"><xsl:choose>
      <xsl:when test="$known"><xsl:value-of select="concat($group, $number, substring-after($said, concat($group, '.', $number)))" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="." /></xsl:otherwise>
    </xsl:choose></xsl:variable>
    <xsl:choose>
      <xsl:when test="self::text()"><xsl:value-of select="$now" /></xsl:when>
      <xsl:otherwise><xsl:attribute name="{name()}"><xsl:value-of select="$now" /></xsl:attribute></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="objects//group[columns and not(rows) and key('held-class', @class) and key('numbered-of', @name)]" mode="told-by-number">
    <group>
      <xsl:apply-templates select="@* | *[not(self::columns or self::position)]" mode="told-by-number" />
      <xsl:call-template name="numbered-members"><xsl:with-param name="many" select="number(columns)" /></xsl:call-template>
    </group>
  </xsl:template>
  <xsl:template name="numbered-members">
    <xsl:param name="many" />
    <xsl:param name="number" select="1" />
    <member name="{@name}{$number}">
      <position><x>0</x><y>0</y></position>
      <variables>
        <xsl:if test="//order/by/@variable = 'column'"><variable name="column"><xsl:value-of select="$number" /></variable></xsl:if>
        <xsl:if test="not(variables/variable/@name = 'worth')"><variable name="worth"><xsl:value-of select="$number" /></variable></xsl:if>
      </variables>
    </member>
    <xsl:if test="$number &lt; $many"><xsl:call-template name="numbered-members"><xsl:with-param name="many" select="$many" /><xsl:with-param name="number" select="$number + 1" /></xsl:call-template></xsl:if>
  </xsl:template>
  <!-- the look of a holder that has none -->
  <xsl:template match="object[holds]/sprite[not(*)]" mode="told-by-number" />

  <!-- the message of the state over, when another has one too, is over-message -->
  <!-- one of every state that does things is of the state whose keys have it do them -->
  <xsl:key name="told-by-keys" match="states/state[inputs//trigger/@object]" use="inputs//trigger/@object" />
  <xsl:template match="states/objects/*[(velocity or actions or collisions or .//random) and key('told-by-keys', @name)]" mode="apart" />
  <xsl:template match="state[inputs//trigger/@object = ../objects/*[velocity or actions or collisions or .//random]/@name]/objects" mode="apart">
    <xsl:variable name="state" select=".." />
    <objects>
      <xsl:for-each select="../../objects/*[velocity or actions or collisions or .//random][key('told-by-keys', @name)]"><xsl:if test="generate-id(key('told-by-keys', @name)[1]) = generate-id($state)"><xsl:copy><xsl:apply-templates select="@* | node()" mode="apart" /></xsl:copy></xsl:if></xsl:for-each>
      <xsl:apply-templates select="@* | node()" mode="apart" />
    </objects>
  </xsl:template>
  <xsl:key name="state-things" match="state/objects/*[self::object or self::group]" use="@name" />
  <xsl:template match="@* | node()" mode="apart">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="apart" /></xsl:copy>
  </xsl:template>
  <xsl:template match="state/objects/*[(self::object or self::group) and key('state-things', @name)[2]]/@name" mode="apart">
    <xsl:attribute name="name"><xsl:value-of select="concat(ancestor::state/@name, '-', .)" /></xsl:attribute>
    <xsl:if test="not(../@from) and /game/objects/*/@name = ."><xsl:attribute name="from"><xsl:value-of select="." /></xsl:attribute></xsl:if>
  </xsl:template>
  <!-- groups of a map's group that differ by their letter and the look they start with
       are one, each letter a kind of it -->
  <xsl:template match="objects/map/group[group[@char] and not(group[not(@char) or @*[not(name() = 'name' or name() = 'char')] or *[not(self::sprite[@name])] or count(sprite) != count(../group[1]/sprite) or sprite[not(@name = ../../group[1]/sprite/@name)]])]" mode="apart" priority="1">
    <group>
      <xsl:copy-of select="@*" />
      <xsl:for-each select="group"><kind name="{@name}" char="{@char}" sprite="{sprite[1]/@name}" /></xsl:for-each>
      <xsl:apply-templates select="group[1]/sprite | *[not(self::group)]" mode="apart" />
    </group>
  </xsl:template>
  <!-- What goes over a map as one, <shape>: the groups of one, each a shape, are the
       shapes of that one group, and each letter in them says what of the map it is.
       A step a key holds and a quarter turn are other things there than elsewhere. -->
  <xsl:template match="objects/map/group[(shape or group/shape) and not(group[*[not(self::shape)] or @*[name() != 'name']])]" mode="apart" priority="2">
    <xsl:variable name="group" select="." />
    <group>
      <xsl:copy-of select="@*" />
      <xsl:apply-templates select="*[not(self::group or self::shape)]" mode="shaped" />
      <xsl:for-each select="../group[not(shape or group/shape)]//group[@char] | ../group[not(shape or group/shape)][@char] | ../object[@char]">
        <xsl:if test="$group//shape/row[contains(., current()/@char)]">
          <xsl:variable name="leaves" select=".//group[not(group)]" />
          <letter char="{@char}" group="{ancestor-or-self::*[parent::map]/@name}">
            <xsl:choose>
              <xsl:when test="$leaves"><xsl:attribute name="kind">any</xsl:attribute><xsl:attribute name="of"><xsl:value-of select="count($leaves)" /></xsl:attribute></xsl:when>
              <xsl:when test="parent::group"><xsl:attribute name="kind"><xsl:value-of select="count(preceding-sibling::group) + 1" /></xsl:attribute></xsl:when>
            </xsl:choose>
          </letter>
        </xsl:if>
      </xsl:for-each>
      <xsl:for-each select="shape | group/shape"><shape><xsl:copy-of select="parent::group[parent::group]/@name | node()" /></shape></xsl:for-each>
    </group>
  </xsl:template>
  <xsl:template match="@* | node()" mode="shaped"><xsl:copy><xsl:apply-templates select="@* | node()" mode="shaped" /></xsl:copy></xsl:template>
  <xsl:template match="action/move" mode="shaped"><hold-step><xsl:copy-of select="@* | node()" /></hold-step></xsl:template>
  <xsl:template match="action/turn" mode="shaped"><quarter-turn><xsl:copy-of select="@* | node()" /></quarter-turn></xsl:template>
  <!-- groups taken from one piece by names of their own, that does things: each a kind of
       it, <group kind-of="pest">, and they are the groups of one that has what all of
       them have -->
  <xsl:key name="piece-taken" match="objects/group[@from]" use="@from" />
  <xsl:key name="group-piece" match="/game/objects/group[collisions][actions]" use="@name" />
  <xsl:template match="/game/objects/group[key('group-piece', @from)]/@from" mode="apart">
    <xsl:copy /><xsl:if test="key('piece-taken', .)[@name != current()/../@name]"><xsl:attribute name="kind-of"><xsl:value-of select="." /></xsl:attribute></xsl:if>
  </xsl:template>
  <xsl:key name="kind-of" match="group[@kind-of]" use="@kind-of" />
  <xsl:template match="@* | node()" mode="as-one"><xsl:copy><xsl:apply-templates select="@* | node()" mode="as-one" /></xsl:copy></xsl:template>
  <xsl:template match="group[@kind-of]" mode="as-one">
    <xsl:variable name="all" select="key('kind-of', @kind-of)" />
    <xsl:if test="generate-id() = generate-id($all[1])">
      <xsl:variable name="shared"><xsl:call-template name="rules-alike"><xsl:with-param name="things" select="$all" /></xsl:call-template></xsl:variable>
      <xsl:variable name="named">
        <xsl:for-each select="actions/action">
          <xsl:variable name="its" select="$all/actions/action[@name = current()/@name]" />
          <xsl:variable name="alike"><xsl:call-template name="alike"><xsl:with-param name="things" select="$its" /></xsl:call-template></xsl:variable>
          <xsl:if test="count($its) = count($all) and $alike = 'true'"><xsl:value-of select="concat(' ', @name, ' ')" /></xsl:if>
        </xsl:for-each>
      </xsl:variable>
      <group name="{@kind-of}">
        <xsl:copy-of select="@class | @in" />
        <collisions><xsl:copy-of select="collisions/collision[position() &lt;= $shared]" /></collisions>
        <actions><xsl:copy-of select="actions/action[contains($named, concat(' ', @name, ' '))]" /></actions>
        <xsl:for-each select="$all">
          <group>
            <xsl:copy-of select="@*[not(name() = 'class' or name() = 'in' or name() = 'kind-of')] | *[not(self::collisions or self::actions)]" />
            <xsl:if test="collisions/*[not(self::collision)] or collisions/collision[position() &gt; $shared]"><collisions><xsl:copy-of select="collisions/*[not(self::collision)] | collisions/collision[position() &gt; $shared]" /></collisions></xsl:if>
            <xsl:if test="actions/action[not(contains($named, concat(' ', @name, ' ')))]"><actions><xsl:copy-of select="actions/action[not(contains($named, concat(' ', @name, ' ')))]" /></actions></xsl:if>
          </group>
        </xsl:for-each>
      </group>
    </xsl:if>
  </xsl:template>

  <!-- two of one piece side by side, when a rule does something to whichever it met,
       are a group of it: tam and bess, <group name="keeper"> -->
  <xsl:key name="piece" match="/game/objects/object[@class][actions]" use="@name" />
  <xsl:key name="whichever" match="collision[@class][.//*[@who = 'other'] or ancestor::collision[.//*[@who = 'other']]] | collision[not(@class)]/collision[@class][.//*[@who = 'other']]" use="@class" />
  <xsl:key name="of-its-own-ways" match="state/objects/object[@from][collisions or actions or sprite or animation]" use="@from" />
  <xsl:template match="state/objects/object[key('piece', @from)[key('whichever', @class)] and not(key('of-its-own-ways', @from)) and @from = (preceding-sibling::*[1] | following-sibling::*[1])/@from]" mode="apart" priority="4">
    <xsl:if test="not(@from = preceding-sibling::*[1]/@from)">
      <xsl:variable name="piece" select="@from" />
      <group name="{@from}" from="{@from}">
        <xsl:for-each select=". | following-sibling::object[@from = $piece]">
          <member name="{@name}">
            <xsl:variable name="style" select="timers[count(timer) = 1]/timer[not(@*)][after = 0][count(*) = 2]/become[not(@*[name() != 'style'] or *)]/@style" />
            <xsl:if test="$style"><xsl:attribute name="wears"><xsl:value-of select="$style" /></xsl:attribute></xsl:if>
            <xsl:apply-templates select="*[not($style and self::timers)]" mode="apart" />
          </member>
        </xsl:for-each>
      </group>
    </xsl:if>
  </xsl:template>
  <!-- the third of a group waiting, <reveal object="beetles.3" />, told by its number;
       scenes that have fewer of them have as many, which nothing brings in there -->
  <xsl:key name="brought-in" match="reveal[string(number(substring-after(@object, '.'))) != 'NaN']" use="substring-before(@object, '.')" />
  <xsl:template match="reveal[string(number(substring-after(@object, '.'))) != 'NaN']" mode="apart">
    <reveal object="{substring-before(@object, '.')}" number="{substring-after(@object, '.')}" />
  </xsl:template>
  <xsl:key name="scene-group" match="scene/objects/group[member][not(columns or rows)]" use="@name" />
  <xsl:template match="scene/objects/group[key('brought-in', @name) and member and not(@from or @class or *[not(self::member)])]" mode="apart">
    <xsl:variable name="most"><xsl:for-each select="key('scene-group', @name)"><xsl:sort select="count(member)" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="generate-id()" /></xsl:if></xsl:for-each></xsl:variable>
    <group>
      <xsl:apply-templates select="@* | *" mode="apart" />
      <xsl:apply-templates select="key('scene-group', @name)[generate-id() = $most]/member[position() &gt; count(current()/member)]" mode="apart" />
    </group>
  </xsl:template>
  <!-- how many play, where nothing asks -->
  <!-- players who share one set of keys: those of whoever has the turn -->
  <xsl:template match="seat[@number = '1' and not(@from) and ../seat[@from = '1'][not(*)] and //group[turns]]" mode="apart">
    <seat turns="yes"><xsl:apply-templates select="node()" mode="apart" /></seat>
  </xsl:template>
  <xsl:template match="seat[@from = '1' and not(*) and //group[turns]]" mode="apart" />
  <!-- a computer that is another but for what it says itself -->
  <xsl:template match="computers/computer[@from]" mode="apart">
    <xsl:variable name="own" select="." />
    <computer>
      <xsl:copy-of select="@*[name() != 'from']" />
      <xsl:apply-templates select="*" mode="apart" />
      <xsl:apply-templates select="../computer[@name = $own/@from]/*[not(name() = name($own/*[1]) or name() = name($own/*[2]) or name() = name($own/*[3]))]" mode="apart" />
    </computer>
  </xsl:template>
  <xsl:template match="state/inputs/input[trigger and not(*[not(self::button or self::trigger[@object = //objects/group[turns][member/think]/@name])])]" mode="apart">
    <seat turns="yes"><xsl:copy><xsl:apply-templates select="@* | node()" mode="apart" /></xsl:copy></seat>
  </xsl:template>
  <!-- and what else such a key does is apart from that -->
  <xsl:template match="state/inputs/input[trigger[@object = //objects/group[turns][member/think]/@name] and trigger[not(@object = //objects/group[turns][member/think]/@name)]]" mode="apart">
    <seat turns="yes"><xsl:copy><xsl:apply-templates select="@* | button | trigger[@object = //objects/group[turns]/@name]" mode="apart" /></xsl:copy></seat>
    <xsl:copy><xsl:apply-templates select="@* | node()[not(self::trigger[@object = //objects/group[turns]/@name])]" mode="apart" /></xsl:copy>
  </xsl:template>
  <!-- a holder with looks only to say when it is <selecting> -->
  <xsl:template match="objects/object[holds/selecting/@from and not(sprite/*)]/sprite" mode="apart" />
  <xsl:template match="objects/object[not(sprite/*)]/holds/selecting[@from]" mode="apart">
    <selecting><xsl:copy-of select="@*" /><xsl:attribute name="now"><xsl:value-of select="substring('yes', 1, 3 * (@from = ../../sprite[1]/@name))" /></xsl:attribute><xsl:apply-templates select="node()" mode="apart" /></selecting>
  </xsl:template>
  <xsl:template match="become[@object = //objects/object[holds/selecting/@from][not(sprite/*)]/@name]" mode="apart">
    <selects><xsl:copy-of select="@object" /><xsl:value-of select="@sprite = //objects/object[@name = current()/@object]/holds/selecting/@from" /></selects>
  </xsl:template>
  <!-- the highest is at least so much when any is -->
  <xsl:template match="condition[@class = //objects/group[turns]/@class and (@total = 'highest' and (atleast or above) or @total = 'lowest' and (atmost or below))]/@total" mode="apart" />
  <!-- in any order, and not a number drawn at random -->
  <xsl:template match="picked/empty/order/random" mode="apart"><shuffled /></xsl:template>
  <xsl:template match="input/people[not(//seat or //member/think or //people[not(parent::input)])]" mode="apart" />
  <!-- a number of its own, told by the name of the group it is in -->
  <xsl:template match="objects//group//text/*[(self::number or self::letter) and not(*) and starts-with(normalize-space(.), concat(ancestor::group[1]/@name, '.')) and not(contains(substring-after(normalize-space(.), '.'), '.'))]" mode="apart">
    <xsl:copy><self><xsl:value-of select="substring-after(normalize-space(.), '.')" /></self></xsl:copy>
  </xsl:template>
  <!-- What a path has one do on the way is an action of who sets off on it: dive-way,
       told by the number of the step. How far a step goes that hangs on where
       something is, too. -->
  <xsl:key name="path-named" match="paths/path[step[*[not(self::x or self::y or self::bend or self::stand)] or .//self or .//*[not(*)][contains(., '.')][string(number(.)) = 'NaN']]]" use="@name" />
  <xsl:key name="sets-off" match="objects/*//follow[not(@object)][ancestor::actions]" use="@path" />
  <xsl:template match="objects//actions[key('path-named', action//follow[not(@object)]/@path)]" mode="apart">
    <xsl:variable name="its" select="." />
    <actions>
      <xsl:apply-templates select="@* | node()" mode="apart" />
      <xsl:for-each select="key('path-named', action//follow[not(@object)]/@path)[not($its/../ancestor::group/actions/action//follow[not(@object)]/@path = @name)]">
        <action name="{@name}-way">
          <xsl:for-each select="step">
            <xsl:variable name="live" select="(x | y)[descendant-or-self::*[not(*)][self::self or contains(., '.') and string(number(.)) = 'NaN']]" />
            <xsl:if test="$live or *[not(self::x or self::y or self::bend or self::stand)]">
              <condition who="self" variable="step"><equal><xsl:value-of select="count(preceding-sibling::step | preceding-sibling::home)" /></equal>
                <xsl:if test="$live"><leg><xsl:apply-templates select="$live" mode="apart" /></leg></xsl:if>
                <xsl:apply-templates select="*[not(self::x or self::y or self::bend or self::stand)]" mode="apart" />
              </condition>
            </xsl:if>
          </xsl:for-each>
        </action>
      </xsl:for-each>
    </actions>
  </xsl:template>
  <xsl:template match="paths/path[key('sets-off', @name) and key('path-named', @name)]" mode="apart">
    <path way="{@name}-way"><xsl:apply-templates select="@* | node()" mode="apart" /></path>
  </xsl:template>
  <xsl:template match="paths/path[key('sets-off', @name) and key('path-named', @name)]/step" mode="apart">
    <xsl:variable name="live" select="(x | y)[descendant-or-self::*[not(*)][self::self or contains(., '.') and string(number(.)) = 'NaN']]" />
    <step>
      <xsl:if test="$live"><xsl:attribute name="live"><xsl:value-of select="name($live[1])" /></xsl:attribute></xsl:if>
      <xsl:apply-templates select="(x | y)[count(. | $live) != count($live)] | bend | stand" mode="apart" />
    </step>
  </xsl:template>
  <!-- a step from cell to cell is not a speed -->
  <xsl:template match="objects/map[cells]/object/actions/action/move | objects/map[cells]/group[not(.//shape)]/actions/action/move" mode="apart"><hold-step><xsl:apply-templates select="@* | node()" mode="apart" /></hold-step></xsl:template>
  <!-- what a line is drawn with -->
  <xsl:template match="objects/map/object[not(@char) and @name = ../*/trail/@object]" mode="apart" priority="2">
    <group><xsl:apply-templates select="@* | node()" mode="apart" /></group>
  </xsl:template>
  <!-- groups of a map's group with rules and timers of their own are one too: a kind's
       are for those that look so -->
  <xsl:template match="objects/map/group[group[@char] and group[collisions or timers] and not(group[not(@char) or @*[not(name() = 'name' or name() = 'char')] or *[not(self::sprite[not(@name)] or self::collisions or self::timers)] or count(sprite) != 1])]" mode="apart" priority="2">
    <group>
      <xsl:copy-of select="@*" />
      <xsl:for-each select="group"><kind name="{@name}" char="{@char}" sprite="{@name}" /></xsl:for-each>
      <xsl:for-each select="group"><sprite name="{@name}"><xsl:apply-templates select="sprite/node()" mode="apart" /></sprite></xsl:for-each>
      <xsl:if test="collisions or group/collisions">
        <collisions>
          <xsl:apply-templates select="collisions/node()" mode="apart" />
          <xsl:for-each select="group/collisions/collision"><collision sprite="{../../@name}"><xsl:apply-templates select="@* | node()" mode="apart" /></collision></xsl:for-each>
        </collisions>
      </xsl:if>
      <xsl:if test="timers or group/timers">
        <timers>
          <xsl:apply-templates select="timers/node()" mode="apart" />
          <xsl:for-each select="group/timers/timer"><timer sprite="{../../@name}"><xsl:apply-templates select="@* | node()" mode="apart" /></timer></xsl:for-each>
        </timers>
      </xsl:if>
      <xsl:apply-templates select="*[not(self::group or self::sprite or self::collisions or self::timers)]" mode="apart" />
    </group>
  </xsl:template>
  <!-- a letter only a shape has is none of the map's -->
  <xsl:template match="objects/map[not(row) and (group/shape or group/group/shape)]//*[self::group or self::object]/@char" mode="apart" priority="3" />
  <!-- the marks <marks> puts down are a group of the map they are in -->
  <xsl:template match="objects/map/object[not(@char and ../row) and @name = //marks/*/@object]" mode="apart" priority="3">
    <group marks="yes"><xsl:apply-templates select="@*[name() != 'char'] | node()" mode="apart" /></group>
  </xsl:template>
  <!-- a lone piece of a board is a group of one, as the others are -->
  <xsl:template match="objects/map/object[moves]" mode="apart" priority="2">
    <group><xsl:apply-templates select="@* | node()" mode="apart" /></group>
  </xsl:template>
  <!-- a number only some of a group have: 0 for the others -->
  <xsl:template match="objects/group[member/variables and not(variables or group)]" mode="apart" priority="2">
    <group>
      <xsl:apply-templates select="@*" mode="apart" />
      <variables><xsl:for-each select="member/variables/variable[not(@name = ../../preceding-sibling::member/variables/variable/@name)][not(@name = //objects/*[@name = current()/@from]/variables/variable/@name)]"><variable name="{@name}">0</variable></xsl:for-each></variables>
      <xsl:apply-templates select="node()" mode="apart" />
    </group>
  </xsl:template>
  <xsl:template match="objects/group[variables and member/variables/variable[not(@name = ../../../variables/variable/@name)]]" mode="apart" priority="1.5">
    <group>
      <xsl:apply-templates select="@*" mode="apart" />
      <variables>
        <xsl:apply-templates select="variables/node()" mode="apart" />
        <xsl:for-each select="member/variables/variable[not(@name = ../../../variables/variable/@name)][not(@name = ../../preceding-sibling::member/variables/variable/@name)]"><variable name="{@name}">0</variable></xsl:for-each>
      </variables>
      <xsl:apply-templates select="node()[not(self::variables)]" mode="apart" />
    </group>
  </xsl:template>
  <!-- the pieces a player has still to put are a number of its own -->
  <xsl:template match="objects/group[turns and member/owns/@class = //map/group[moves/supply]/@class]" mode="apart" priority="2">
    <xsl:variable name="supply" select="//map/group[@class = current()/member/owns/@class]/moves/supply" />
    <group>
      <xsl:apply-templates select="@*" mode="apart" />
      <variables><xsl:apply-templates select="variables/variable" mode="apart" /><variable name="supply"><xsl:value-of select="normalize-space($supply[1])" /></variable></variables>
      <xsl:apply-templates select="node()[not(self::variables)]" mode="apart" />
    </group>
  </xsl:template>
  <!-- what makes another in its own cell says so -->
  <xsl:key name="in-map" match="map/group" use="@name" />
  <xsl:template match="map//spawn[key('in-map', @object) and not(@into or free or column or row or key('in-map', @object)[shape or group/shape])]" mode="apart">
    <spawn><xsl:apply-templates select="@* | node()" mode="apart" /><column><self>column</self></column><row><self>row</self></row></spawn>
  </xsl:template>
  <!-- and a map called as an object is, answers-map -->
  <xsl:key name="thing" match="objects//object | objects//group" use="@name" />
  <xsl:key name="map" match="objects/map" use="@name" />
  <xsl:key name="told" match="*[not(*)]" use="normalize-space(.)" />
  <xsl:key name="told" match="@variable" use="." />
  <xsl:template match="objects/map/@name[key('thing', .)] | spawn/@into[key('map', .) and key('thing', .)]" mode="apart" priority="2">
    <xsl:attribute name="{name()}"><xsl:value-of select="concat(., '-map')" /></xsl:attribute>
  </xsl:template>
  <!-- <columns name="place">: a number of each, its column, as if it had said so -->
  <!-- and what its rows say of their own, <row number="2"><variables>: each has one -->
  <xsl:template match="objects//group[not(columns/@name or rows/@name) and row/variables]" mode="apart">
    <group>
      <xsl:apply-templates select="@* | *[not(self::variables)]" mode="apart" />
      <variables>
        <xsl:if test="not(columns) and .//self[normalize-space(.) = 'row']"><variable name="row" counts="rows">0</variable></xsl:if>
        <xsl:apply-templates select="variables/node()" mode="apart" />
        <xsl:for-each select="row/variables/variable[not(@name = ../../../variables/variable/@name)][not(@name = ../../preceding-sibling::row/variables/variable/@name)]"><variable name="{@name}">0</variable></xsl:for-each>
      </variables>
    </group>
  </xsl:template>
  <xsl:template match="objects//group[(columns/@name or rows/@name) and not(columns/* or rows/*)]" mode="apart">
    <group>
      <xsl:apply-templates select="@* | *[not(self::variables)]" mode="apart" />
      <variables>
        <xsl:apply-templates select="variables/node()" mode="apart" />
        <xsl:variable name="group" select="." />
        <xsl:for-each select="(columns | rows)[@name][key('held', $group/@class) or @name = $group//@variable or @name = $group//self or key('told', concat($group/@name, '.', @name))]"><variable name="{@name}" counts="{name()}">0</variable></xsl:for-each>
        <!-- what is held is worth its column, but where one says something else -->
        <xsl:for-each select="(column | row)/variables/variable[not(@name = ../../../variables/variable/@name)][not(@name = ../../preceding-sibling::*[self::column or self::row]/variables/variable/@name)]">
          <variable name="{@name}"><xsl:if test="(@name = 'worth' or @name = 'high' and not($group/*/variables/variable/@name = 'worth')) and key('held', $group/@class)"><xsl:attribute name="counts">columns</xsl:attribute></xsl:if>0</variable>
        </xsl:for-each>
      </variables>
    </group>
  </xsl:template>
  <xsl:template match="@object | @variable | @into | @distance" mode="apart">
    <xsl:attribute name="{name()}"><xsl:call-template name="told-apart" /></xsl:attribute>
  </xsl:template>
  <xsl:template match="states//*[not(*) and contains(., '.')]/text()" mode="apart"><xsl:call-template name="told-apart" /></xsl:template>
  <!-- over.message.x is over-message.x, as message.x is in that state -->
  <xsl:key name="state" match="states/state" use="@name" />
  <xsl:template name="told-apart">
    <xsl:variable name="first" select="substring-before(concat(normalize-space(.), '.'), '.')" />
    <xsl:variable name="rest" select="substring-after(normalize-space(.), '.')" />
    <xsl:variable name="second" select="substring-before(concat($rest, '.'), '.')" />
    <xsl:choose>
      <xsl:when test="key('state-things', $second)[2] and key('state-things', $second)/ancestor::state[@name = $first]"><xsl:value-of select="concat($first, '-', $rest)" /></xsl:when>
      <xsl:when test="key('state-things', $first)[2] and key('state-things', $first)[generate-id(ancestor::state) = generate-id(current()/ancestor::state)]"><xsl:value-of select="concat(ancestor::state/@name, '-', normalize-space(.))" /></xsl:when>
      <!-- down.downed.x is downed.x, where only that state has one -->
      <xsl:when test="$rest != '' and key('state', $first)/objects/*/@name = $second and not(key('thing', $first))"><xsl:value-of select="$rest" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="." /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Groups in a map's group that each look another way and have numbers of their
       own are the kinds of one group too: number="yes", each kind's looks one after
       the other, sides="5" of them, and what it has of its own in <kinds>. Those it
       is <joins>ed with say which looks there are; else each has the one it starts with. -->
  <xsl:template match="map[cells and not(row)]/group[group[2] and not(@char) and group/sprite and not(group[not(@name) or *[not(self::sprite or self::variables)] or @*[not(name() = 'name' or name() = 'char')]]) and (joins or group/variables)]" mode="laid" priority="3">
    <xsl:variable name="outer" select="." />
    <group number="yes">
      <xsl:if test="joins"><xsl:attribute name="sides">5</xsl:attribute></xsl:if>
      <xsl:copy-of select="@*" />
      <xsl:for-each select="group">
        <xsl:variable name="kind" select="@name" />
        <xsl:variable name="all"><xsl:call-template name="sprites"><xsl:with-param name="outer" select="$outer" /></xsl:call-template></xsl:variable>
        <xsl:for-each select="$outer/joins/alone | $outer/joins/left | $outer/joins/right | $outer/joins/up | $outer/joins/down"><xsl:sort select="number(translate(substring(name(), 1, 1), 'alrud', '12345'))" data-type="number" />
          <sprite name="{$kind}-{@sprite}"><xsl:copy-of select="exsl:node-set($all)/sprite[@name = current()/@sprite]/*" /></sprite>
        </xsl:for-each>
        <xsl:if test="not($outer/joins)"><sprite name="{$kind}"><xsl:if test="@char"><xsl:attribute name="letter"><xsl:value-of select="@char" /></xsl:attribute></xsl:if><xsl:copy-of select="exsl:node-set($all)/sprite[1]/*" /></sprite></xsl:if>
      </xsl:for-each>
      <xsl:if test="variables or group/variables"><variables><xsl:copy-of select="variables/variable[not(@name = ../../group/variables/variable/@name)] | group[1]/variables/variable" /></variables></xsl:if>
      <xsl:for-each select="group"><kinds><xsl:copy-of select="variables/variable" /></kinds></xsl:for-each>
      <xsl:copy-of select="*[not(self::group or self::sprite or self::variables)]" />
    </group>
  </xsl:template>

  <xsl:template match="@* | node()" mode="alike">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="alike" /></xsl:copy>
  </xsl:template>

  <!-- playing.table.pot, read by a number of the game's, is table.pot -->
  <xsl:template match="game/variables/variable[@update = 'live']//*[not(*) and substring-before(normalize-space(.), '.') = /game/states/state/@name]/text()" mode="alike" priority="2"><xsl:value-of select="substring-after(normalize-space(.), '.')" /></xsl:template>

  <!-- What holds nothing and scores with another's only asks whether they make a pattern:
       three.pattern is <made patterns="three" of="cup" />, and it is not there itself. -->
  <xsl:key name="judge" match="objects/object[holds/score[with[@object][full = ../best] and count(*) = 2]][not(@name = //send/@into or @name = //send/@from)]" use="@name" />
  <xsl:template match="objects/object[key('judge', @name)]" mode="alike" priority="3" />
  <xsl:template match="states//*[not(*) and substring-after(normalize-space(.), '.') = 'pattern' and key('judge', substring-before(normalize-space(.), '.'))]/text()" mode="alike" priority="2">
    <xsl:for-each select="key('judge', substring-before(normalize-space(.), '.'))/holds/score"><made patterns="{@patterns}" of="{with/@object}" /></xsl:for-each>
  </xsl:template>

  <!-- second.person: whether there are 2 people -->
  <xsl:key name="player" match="objects/group[turns]/member" use="@name" />
  <xsl:template match="objects//variables//*[not(*) and substring-after(normalize-space(.), '.') = 'person' and key('player', substring-before(normalize-space(.), '.'))]/text()" mode="alike" priority="2">
    <compare><value><people /></value><atleast><xsl:value-of select="count(key('player', substring-before(normalize-space(.), '.'))/preceding-sibling::member) + 1" /></atleast></compare>
  </xsl:template>

  <!-- a live number of a thing in rows that goes by its row alone is always the same -->
  <xsl:template match="group[columns or rows]/variables/variable[@update = 'live' and .//self and not(.//*[not(*)][string(number(.)) = 'NaN'][not(self::self[normalize-space(.) = ../ancestor::group[1]/variables/variable[@counts]/@name])])]" mode="alike">
    <variable name="{@name}" own="yes"><xsl:apply-templates select="node()" mode="alike" /></variable>
  </xsl:template>

  <!-- what a rule may ask of a field and who rides it -->
  <xsl:template match="objects/object[field or rides]" mode="alike">
    <object>
      <xsl:copy-of select="@*" />
      <variables>
        <xsl:if test="field"><variable name="claimed" ready="field">0</variable></xsl:if>
        <xsl:if test="rides/draws"><variable name="drawing" ready="field">0</variable></xsl:if>
        <xsl:if test="rides/fuse"><variable name="fused" ready="field">0</variable></xsl:if>
        <xsl:apply-templates select="variables/node()" mode="alike" />
      </variables>
      <xsl:apply-templates select="*[not(self::variables)]" mode="alike" />
    </object>
  </xsl:template>

  <!-- a picture says itself how large its squares are when all who show it say the same -->
  <xsl:key name="shows-picture" match="states//bitmap" use="@from" />
  <xsl:template match="pictures/bitmap[not(scale) and key('shows-picture', @name)/scale and not(key('shows-picture', @name)[normalize-space(scale) != normalize-space(key('shows-picture', @from)[1]/scale)])]" mode="alike">
    <bitmap><xsl:apply-templates select="@* | node()" mode="alike" /><scale><xsl:apply-templates select="key('shows-picture', @name)[1]/scale" mode="worked-out" /></scale></bitmap>
  </xsl:template>
  <xsl:template match="states//bitmap/scale[key('picture-said', ../@from)[not(scale)] and not(key('shows-picture', ../@from)[normalize-space(scale) != normalize-space(key('shows-picture', @from)[1]/scale)])]" mode="alike" priority="2" />
  <xsl:key name="picture-said" match="pictures/bitmap" use="@name" />
  <!-- how large a square is, as a number -->
  <xsl:template match="bitmap/scale[*] | bitmap/scale[string(number(.)) = 'NaN']" mode="alike"><scale><xsl:apply-templates select="." mode="worked-out" /></scale></xsl:template>

  <xsl:key name="named" match="@object | @into | @from" use="." />
  <xsl:key name="named" match="@variable[contains(., '.')] | *[not(*)][contains(., '.')]" use="substring-before(normalize-space(.), '.')" />

  <!-- the name of a scene's picture of it: that of the whole group when all of it looks so -->
  <xsl:template match="*" mode="scene-look">
    <xsl:variable name="whole" select="ancestor-or-self::*[@looks][last()]" />
    <xsl:variable name="own"><xsl:apply-templates select="." mode="looks-said" /></xsl:variable>
    <xsl:variable name="others">
      <xsl:for-each select="$whole/descendant::*[@looks][sprite]">
        <xsl:variable name="other"><xsl:apply-templates select="." mode="looks-said" /></xsl:variable>
        <xsl:if test="string($other) != string($own)">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:choose><xsl:when test="$others = ''"><xsl:value-of select="$whole/@name" /></xsl:when><xsl:otherwise><xsl:value-of select="@name" /></xsl:otherwise></xsl:choose>
  </xsl:template>
  <xsl:template match="*" mode="looks-said"><xsl:for-each select="sprite//*"><xsl:value-of select="concat(name(), ' ', @from, ' ', @style, ' ', @char, ' ')" /><xsl:if test="not(*)"><xsl:value-of select="." /></xsl:if></xsl:for-each></xsl:template>
  <xsl:template match="*[@looks and sprite and not(sprite[not(bitmap)])]/sprite" mode="alike">
    <xsl:if test="not(preceding-sibling::sprite)">
      <xsl:variable name="name"><xsl:apply-templates select=".." mode="scene-look" /></xsl:variable>
      <sprite><bitmap scene="{$name}"><xsl:copy-of select="bitmap/*[self::width or self::height]" /></bitmap></sprite>
    </xsl:if>
  </xsl:template>
  <!-- <copy variable="a.b" into="c.d" /> sets the one to the other -->
  <!-- a place, and nothing to see there -->
  <xsl:template match="objects/object[position and not(sprite or animation or holds)]" mode="alike">
    <object><xsl:copy-of select="@*" /><sprite><rectangle><width>0</width><height>0</height></rectangle></sprite><xsl:if test="not(hidden)"><hidden /></xsl:if><xsl:apply-templates select="node()" mode="alike" /></object>
  </xsl:template>
  <xsl:template match="copy[@into][not(@word)]" mode="alike"><set variable="{@into}"><xsl:value-of select="@variable" /></set></xsl:template>
  <xsl:template match="copy[@into and @who = 'self']" mode="alike" priority="1"><set who="self" variable="{@into}"><self><xsl:value-of select="@variable" /></self></set></xsl:template>
  <!-- where a room's ways lead is a number of its own: <variable name="way-east">3 -->
  <xsl:template match="scenes[@rooms]/scene" mode="ways-counted">
    <xsl:for-each select="ways/way"><variable name="way-{@name}"><xsl:value-of select="count(../../../scene[@name = current()/@scene]/preceding-sibling::scene) + 1" /></variable></xsl:for-each>
  </xsl:template>
  <!-- and so is a way of scenes that does not lead to the next one from each, or from
       the last to itself -->
  <xsl:template match="scenes/scene" mode="ways-counted" priority="-1">
    <xsl:for-each select="ways/way[@name = //enter/@way[. = ../preceding-sibling::reset[1]/@way]][@name = ../../../scene/ways/way[not(@scene = ../../following-sibling::scene[1]/@name or @scene = ../../@name and not(../../following-sibling::scene))]/@name]">
      <!-- or to the one before from each -->
      <xsl:if test="../../../scene/ways/way[@name = current()/@name][not(@scene = ../../preceding-sibling::scene[1]/@name)]">
        <variable name="way-{@name}"><xsl:value-of select="count(../../../scene[@name = current()/@scene]/preceding-sibling::scene) + 1" /></variable>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="scene/variables" mode="alike">
    <variables><xsl:apply-templates select="node()" mode="alike" /><xsl:apply-templates select=".." mode="ways-counted" /></variables>
  </xsl:template>
  <xsl:template match="scenes/scene" mode="alike">
    <xsl:variable name="scene" select="@name" />
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="alike" />
      <xsl:if test="not(variables)">
        <xsl:variable name="ways"><xsl:apply-templates select="." mode="ways-counted" /></xsl:variable>
        <xsl:if test="string($ways) != ''"><variables><xsl:copy-of select="$ways" /></variables></xsl:if>
      </xsl:if>
      <xsl:variable name="looks">
        <xsl:for-each select="ancestor::state/objects//*[@looks][sprite][not(sprite[not(bitmap)])]">
          <xsl:variable name="name"><xsl:apply-templates select="." mode="scene-look" /></xsl:variable>
          <look name="{$name}"><xsl:copy-of select="sprite[@name = $scene]/bitmap" /></look>
        </xsl:for-each>
      </xsl:variable>
      <xsl:copy-of select="exsl:node-set($looks)/look[not(@name = preceding-sibling::look/@name)]" />
    </xsl:copy>
  </xsl:template>

  <xsl:template match="objects//group[member[2] and not(member/* or columns or rows) and not(key('named', member/@name))]" mode="alike">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="many"><xsl:value-of select="count(member)" /></xsl:attribute>
      <columns><xsl:value-of select="count(member)" /></columns>
      <xsl:apply-templates select="node()[not(self::member)]" mode="alike" />
    </xsl:copy>
  </xsl:template>
  <xsl:key name="one-again" match="reveal" use="@object" />
  <!-- brought in by its number: one of many that each know where and how fast they start -->
  <xsl:key name="numbered" match="reveal[@number]" use="@object" />
  <xsl:template match="objects//group[member[2] and key('numbered', @name) and not(member[@name or *[not(self::position or self::velocity)]] or columns or rows or ancestor::map)]" mode="alike" priority="2">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="many"><xsl:value-of select="count(member)" /></xsl:attribute>
      <xsl:attribute name="each">yes</xsl:attribute>
      <columns><xsl:value-of select="count(member)" /></columns>
      <xsl:apply-templates select="node()[not(self::member)]" mode="alike" />
      <xsl:for-each select="member"><start><xsl:copy-of select="*" /></start></xsl:for-each>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="objects//group[member[2] and not(member[@name and (translate(@name, '0123456789', '') != translate(../member[1]/@name, '0123456789', '') or key('named', @name) or not(../member[3]) or ..//position//random) or *[not(self::position or self::velocity)] or .//*[self::centered or self::right or self::bottom or self::self]] or columns or rows or ancestor::map)
      and not((. | ancestor::group)/*[self::collisions or self::actions]//reset[not(@object)] or key('one-again', @name) or key('one-again', ../@name))]" mode="alike" priority="1">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="many"><xsl:value-of select="count(member)" /></xsl:attribute>
      <columns><xsl:value-of select="count(member)" /></columns>
      <xsl:apply-templates select="node()[not(self::member)]" mode="alike" />
      <xsl:for-each select="member"><start><xsl:copy-of select="*" /></start></xsl:for-each>
    </xsl:copy>
  </xsl:template>
  <!-- blocks: rectangles of a color, that nothing moves, changes or names -->
  <xsl:key name="done-to" match="*[not(self::collision or self::has)][@object]" use="@object" />
  <xsl:template match="objects//group[member[3] and not(member[count(sprite) != 1 or *[not(self::sprite or self::position)] or position//*[self::centered or self::self or self::random]] or columns or rows or hidden or waiting or variables or ancestor::map)
      and not(member/sprite/*[not(self::rectangle)] or member/sprite/rectangle/color[string(.) != string(../../../../member[1]/sprite/rectangle/color)])
      and not((. | ancestor::group)/*[self::velocity or self::acceleration or self::actions or self::timers or self::heading])
      and not(key('named', member/@name) or key('done-to', @name) or key('done-to', ancestor::group/@name))
      and not((. | ancestor::group)/collisions//collision//*[not(self::play or self::enter or self::collision or @variable[contains(., '.')])])]" mode="alike" priority="3">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="many"><xsl:value-of select="count(member)" /></xsl:attribute>
      <columns><xsl:value-of select="count(member)" /></columns>
      <xsl:apply-templates select="node()[not(self::member or self::sprite)]" mode="alike" />
      <xsl:copy-of select="member[1]/sprite" />
      <xsl:for-each select="member"><block><xsl:copy-of select="position" /><size><x><xsl:copy-of select="sprite/rectangle/width/node()" /></x><y><xsl:copy-of select="sprite/rectangle/height/node()" /></y></size></block></xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <xsl:key name="named-things" match="become[@object] | reveal" use="@object" />
  <xsl:key name="changed-things" match="inc | dec | set | dial" use="substring-before(@variable, '.')" />
  <xsl:template match="objects//group[(columns or rows) and not(group or member or @many or @copies or row[not(../rows) or *[not(self::number or self::odd or self::even or self::padding or self::variables and ../../sprite[2] or self::sprite[text] and not(../../sprite[2]))]] or ancestor::map)
      and string(number((columns | rows)[1])) != 'NaN' and string(number((columns | rows)[last()])) != 'NaN'
      and (sprite[2] or row[sprite/text or padding] or timers or (. | ancestor::group)/actions or (. | ancestor::group)/collisions//*[self::reset[not(@*)] or self::become[not(@object)]] or key('changed-things', @name) or key('named-things', @name)[self::become] or .//random
        or variables/variable[@name = (current() | ancestor::group)/collisions//*[self::inc or self::dec or self::set]/@variable])]" name="in-rows" mode="alike" priority="1">
    <xsl:copy>
      <xsl:copy-of select="@*[name() != 'piece']" />
      <xsl:attribute name="many"><xsl:value-of select="(1 - boolean(columns) + sum(columns)) * (1 - boolean(rows) + sum(rows))" /></xsl:attribute>
      <xsl:attribute name="placed">rows</xsl:attribute>
      <xsl:apply-templates select="node()[not(self::actions and ../@piece)]" mode="alike" />
    </xsl:copy>
  </xsl:template>
  <xsl:template match="group" mode="in-rows"><xsl:call-template name="in-rows" /></xsl:template>
  <!-- groups that differ by their letter only are one, each thing knowing its letter -->
  <xsl:template match="objects//group[@letters and not(key('named', group/@name))]" mode="alike" priority="2">
    <xsl:copy>
      <xsl:copy-of select="@*[not(name() = 'letters')]" />
      <xsl:attribute name="many"><xsl:value-of select="sum(group/@many)" /></xsl:attribute>
      <xsl:copy-of select="group[1]/@map" />
      <xsl:attribute name="char"><xsl:for-each select="group"><xsl:value-of select="@char" /></xsl:for-each></xsl:attribute>
      <xsl:attribute name="placed">tiles</xsl:attribute>
      <columns><xsl:value-of select="sum(group/@many)" /></columns>
      <xsl:apply-templates select="group[1]/node()" mode="alike" />
    </xsl:copy>
  </xsl:template>
  <!-- <despawn /> of what was there from the start: gone, as <die /> says it -->
  <xsl:key name="made" match="spawn | fire | release" use="@object" />
  <xsl:key name="made-into" match="objects//*[self::object or self::group][@copies]" use="@name" />
  <xsl:template match="states/state/objects//despawn[not(@* or node()) and not(ancestor::map or ancestor::*[@copies] or ancestor::group/group[@copies])]" mode="alike"><die /></xsl:template>
  <xsl:template match="despawn[@object and key('thing', @object)[self::object or parent::group] and not(key('thing', @object)[@copies or ancestor::map])]
      | despawn[@object and @object = //group/member/@name]" mode="alike"><die object="{@object}" /></xsl:template>
  <!-- a knock against what has no mass goes through it, to what feels it there -->
  <xsl:key name="felt-through" match="collision[@through]" use="@through" />
  <xsl:key name="massive" match="objects//*[mass]" use="ancestor-or-self::*/@class" />
  <xsl:template match="collision/knock[key('felt-through', ../@class) and not(key('massive', ../@class))]" mode="alike"><knock-through><xsl:apply-templates select="@* | node()" mode="alike" /></knock-through></xsl:template>
  <xsl:template match="collisions/collision[@through and not(@side or @object or @edge)]" mode="alike" priority="1"><felt><xsl:apply-templates select="@* | node()" mode="alike" /></felt></xsl:template>
  <!-- what a rule does first is done before those in it are asked -->
  <xsl:template match="collision/first" mode="alike"><xsl:apply-templates select="node()" mode="alike" /></xsl:template>
  <!-- a rule about one thing between two about its class: of that class, when it is among those -->
  <xsl:key name="of-class" match="objects//group[@name]" use="concat(@name, ' ', ancestor-or-self::group[@class][1]/@class)" />
  <xsl:template match="collisions/collision[@object and preceding-sibling::collision/descendant-or-self::collision[key('of-class', concat(current()/@object, ' ', @class))]]" mode="alike">
    <xsl:variable name="object" select="@object" />
    <xsl:variable name="class" select="preceding-sibling::collision/descendant-or-self::collision[key('of-class', concat($object, ' ', @class))][1]/@class" />
    <collision>
      <xsl:choose>
        <xsl:when test="following-sibling::collision/descendant-or-self::collision[@class = $class]"><xsl:attribute name="class"><xsl:value-of select="$class" /></xsl:attribute><xsl:attribute name="among"><xsl:value-of select="$object" /></xsl:attribute><xsl:apply-templates select="@*[name() != 'object']" mode="alike" /></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="@*" mode="alike" /></xsl:otherwise>
      </xsl:choose>
      <xsl:apply-templates select="node()" mode="alike" />
    </collision>
  </xsl:template>
  <!-- rules in one that says only when: each says so itself -->
  <xsl:template match="collisions/collision[collision and not(@class or @object or @edge) and not(*[not(self::collision[@class or @object or @edge])])]" mode="alike">
    <xsl:variable name="when" select="@*" />
    <xsl:for-each select="collision">
      <xsl:copy>
        <xsl:copy-of select="$when" />
        <xsl:apply-templates select="@* | node()" mode="alike" />
      </xsl:copy>
    </xsl:for-each>
  </xsl:template>
  <!-- each on a tile of its letter: rows of things too, of a map's own making -->
  <!-- a pack that no one sees, each with numbers of its own: a table of them -->
  <xsl:key name="held" match="objects/object[not(position)]/holds" use="@class" />
  <xsl:template match="objects/group[key('held', @class) and columns and column/variables and not(rows[number(.) != 1]) and not(sprite/*)]" mode="alike" priority="9">
    <list name="{@name}" class="{@class}">
      <xsl:for-each select="column"><xsl:sort select="number" data-type="number" /><item><xsl:apply-templates select="variables" mode="alike" /></item></xsl:for-each>
    </list>
  </xsl:template>
  <!-- what each group of a group does in its own way, told to them all, or by a rule they share -->
  <xsl:key name="told" match="trigger" use="concat(@object, ' ', @action)" />
  <xsl:template match="objects//group[group]/actions" mode="alike">
    <xsl:variable name="whole" select=".." />
    <actions>
      <xsl:apply-templates select="@* | node()" mode="alike" />
      <xsl:for-each select="../group[1]/actions/action[not(@name = $whole/actions/action/@name)]">
        <xsl:if test="not($whole/group[not(actions/action/@name = current()/@name)]) and (key('told', concat($whole/@name, ' ', @name)) or $whole/*[self::collisions or self::actions or self::timers]//trigger[not(@object or @who)][@action = current()/@name])">
          <xsl:variable name="name" select="@name" />
          <action name="{@name}"><xsl:for-each select="$whole/group"><its-own of="{@name}" action="{$name}" /></xsl:for-each></action>
        </xsl:if>
      </xsl:for-each>
    </actions>
  </xsl:template>
  <!-- groups of a group that have one tile each: one thing each, of its own name -->
  <xsl:template match="group/group[@many = '1' and @map and (@only or not(ancestor::*/@in)) and not(columns or @placed) and not(../group[not(@many = '1' and @map)])]" mode="alike" priority="9">
    <group>
      <xsl:copy-of select="@*[not(name() = 'many' or name() = 'map' or name() = 'char' or name() = 'between' or name() = 'placed')]" />
      <member><position>
        <x><centered><on-tile axis="x" map="{@map}" char="{@char}"><xsl:copy-of select="@between" /></on-tile></centered></x>
        <y><centered><on-tile axis="y" map="{@map}" char="{@char}"><xsl:copy-of select="@between" /></on-tile></centered></y>
      </position></member>
      <xsl:apply-templates select="*[not(self::columns or self::position)]" mode="alike" />
    </group>
  </xsl:template>
  <xsl:template match="objects//group[@many and @map and not(columns or @placed)]" mode="alike" priority="2">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="placed">tiles</xsl:attribute>
      <columns><xsl:value-of select="@many" /></columns>
      <xsl:apply-templates select="node()" mode="alike" />
    </xsl:copy>
  </xsl:template>
  <xsl:template match="objects//group[@many and not(columns or @placed)]" mode="alike">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <columns><xsl:value-of select="@many" /></columns>
      <xsl:apply-templates select="node()" mode="alike" />
    </xsl:copy>
  </xsl:template>
</xsl:stylesheet>
