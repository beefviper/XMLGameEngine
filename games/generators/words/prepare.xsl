<?xml version="1.0" encoding="UTF-8"?>
<!-- prepare.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The game said more plainly before it is written: the same game, with what a
     thing takes from around it written out where it is.

     - A question about where things are is asked of a number (places.xsl).
     - What takes a piece has all of it (pieces.xsl), a state made from another all
       of that (states.xsl), and what every scene has is written once (scenes.xsl).
     - What stands on the tiles of a map stands beside it (tiles.xsl).
     - An animation is a look (animations.xsl), and a piece only ever spawned or
       fired a group of copies (copies.xsl).
     - A group in a group has all it takes from the outer one: its sprite, its
       place, its columns and rows, its numbers, its timers. The rules stay with the group
       they are written in, for they are one function for all it holds.
     - A member that changes a look of its group's has it whole, and so have the
       others of that group.
     - A row with something of its own, in a group of rows only, is a member at
       its own place.
     - Members with nothing of their own are only counted: many="3".
     - What is drawn with lines is a picture (lines.xsl).
     - A picture written as text says how big it comes out. That of a thing with a
       heading is turned in a square, which is as big as it is at any heading.
     - A picture for one view of a map stands apart from the looks (states.xsl).
     - A font is its file, the engine's own too.
     - What a state holds is named without the state (over.message is message).

     What cannot be said so is left as it was, for the list of gaps. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:include href="animations.xsl" />
  <xsl:include href="copies.xsl" />
  <xsl:include href="drawings.xsl" />
  <xsl:include href="holders.xsl" />
  <xsl:include href="images.xsl" />
  <xsl:include href="lines.xsl" />
  <xsl:include href="menus.xsl" />
  <xsl:include href="orders.xsl" />
  <xsl:include href="outlines.xsl" />
  <xsl:include href="pieces.xsl" />
  <xsl:include href="places.xsl" />
  <xsl:include href="scenes.xsl" />
  <xsl:include href="states.xsl" />
  <xsl:include href="talks.xsl" />
  <xsl:include href="things.xsl" />
  <xsl:include href="tiles.xsl" />

  <!-- The pieces and the scenes first. Then the sizes of the pictures, for places
       are worked out from them, and again of what was put together since. -->
  <xsl:template match="/">
    <xsl:variable name="stated"><xsl:apply-templates select="node()" mode="states" /></xsl:variable>
    <xsl:variable name="whole"><xsl:apply-templates select="exsl:node-set($stated)/node()" mode="pieces" /></xsl:variable>
    <xsl:variable name="listed"><xsl:if test="exsl:node-set($whole)//menu"><xsl:apply-templates select="exsl:node-set($whole)/node()" mode="menus" /></xsl:if></xsl:variable>
    <xsl:variable name="drawn"><xsl:apply-templates select="exsl:node-set($whole)/node()[not(//menu)] | exsl:node-set($listed)/node()" mode="drawn" /></xsl:variable>
    <xsl:variable name="animated"><xsl:apply-templates select="exsl:node-set($drawn)/node()" mode="animated" /></xsl:variable>
    <xsl:variable name="laid"><xsl:apply-templates select="exsl:node-set($animated)/node()" mode="laid" /></xsl:variable>
    <xsl:variable name="ordered"><xsl:apply-templates select="exsl:node-set($laid)/node()" mode="ordered" /></xsl:variable>
    <xsl:variable name="scened"><xsl:apply-templates select="exsl:node-set($ordered)/node()" mode="together" /></xsl:variable>
    <xsl:variable name="copied"><xsl:apply-templates select="exsl:node-set($scened)/node()" mode="copied" /></xsl:variable>
    <xsl:variable name="sized"><xsl:apply-templates select="exsl:node-set($copied)/node()" mode="sized" /></xsl:variable>
    <xsl:variable name="prepared"><xsl:apply-templates select="exsl:node-set($sized)/node()" /></xsl:variable>
    <xsl:apply-templates select="exsl:node-set($prepared)/node()" mode="sized" />
  </xsl:template>

  <!-- what a condition does <first>, before it chooses among those it holds, stands
       before them -->
  <xsl:template match="condition/first" mode="animated"><xsl:apply-templates select="node()" mode="animated" /></xsl:template>

  <!-- what is done with a word once it is entered is done as by a key -->
  <xsl:template match="entry/done[not(input)]" mode="animated"><done><input><xsl:apply-templates select="node()" mode="animated" /></input></done></xsl:template>

  <!-- and what comes of a choice -->
  <xsl:template match="chosen[not(input)]" mode="animated"><chosen><input><xsl:apply-templates select="node()" mode="animated" /></input></chosen></xsl:template>

  <xsl:template match="@* | node()" mode="sized">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="sized" /></xsl:copy>
  </xsl:template>
  <xsl:template match="objects//bitmap/width | objects//bitmap/height | sprite/animation/width | sprite/animation/height" mode="sized" />
  <xsl:template match="objects//bitmap[@from or @drawing or row or polygon]" mode="sized">
    <xsl:copy>
      <!-- of a body that turns, as it is drawn upright in its square -->
      <xsl:if test="ancestor::*[self::object or self::group]/body/@turns">
        <xsl:variable name="size"><xsl:apply-templates select="." mode="size" /></xsl:variable>
        <xsl:attribute name="drawn-width"><xsl:value-of select="exsl:node-set($size)/width" /></xsl:attribute>
        <xsl:attribute name="drawn-height"><xsl:value-of select="exsl:node-set($size)/height" /></xsl:attribute>
      </xsl:if>
      <xsl:apply-templates select="@* | node()" mode="sized" />
      <xsl:apply-templates select="." mode="room" />
    </xsl:copy>
  </xsl:template>
  <!-- One that turns has a square of the picture's diagonal for its room. -->
  <xsl:template match="bitmap" mode="room">
    <xsl:param name="turns" select="ancestor::sprite/../heading" />
    <xsl:variable name="size"><xsl:apply-templates select="." mode="size" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$turns">
        <xsl:variable name="width" select="exsl:node-set($size)/width" />
        <xsl:variable name="height" select="exsl:node-set($size)/height" />
        <xsl:variable name="side">
          <xsl:call-template name="root-above">
            <xsl:with-param name="square" select="$width * $width + $height * $height" />
            <xsl:with-param name="from" select="ceiling(($width + $height) div 2)" />
          </xsl:call-template>
        </xsl:variable>
        <width><xsl:value-of select="$side" /></width>
        <height><xsl:value-of select="$side" /></height>
      </xsl:when>
      <xsl:otherwise><xsl:copy-of select="$size" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="objects//sprite[../sprite[2]]/circle[not(width)]" mode="sized">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="sized" />
      <xsl:if test="../../sprite[not(circle)] or ../../sprite/circle[normalize-space(radius) != normalize-space(current()/radius)]">
        <width><multiply><value>2</value><value><xsl:copy-of select="radius/node()" /></value></multiply></width>
        <height><multiply><value>2</value><value><xsl:copy-of select="radius/node()" /></value></multiply></height>
      </xsl:if>
    </xsl:copy>
  </xsl:template>
  <!-- the first whole number whose square is as much -->
  <xsl:template name="root-above">
    <xsl:param name="square" />
    <xsl:param name="from" />
    <xsl:choose>
      <xsl:when test="$from * $from &gt;= $square"><xsl:value-of select="$from" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="root-above"><xsl:with-param name="square" select="$square" /><xsl:with-param name="from" select="$from + 1" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- the engine's fonts are files again: what is written has no engine -->
  <xsl:template match="font[smooth]" mode="sized"><font>assets/fonts/tuffy.ttf</font></xsl:template>
  <xsl:template match="font[pixel]" mode="sized"><font>assets/fonts/pressstart2p.ttf</font></xsl:template>
  <!-- all its pictures are of one size -->
  <xsl:template match="objects//sprite/animation" mode="sized">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="sized" />
      <xsl:apply-templates select="(. | /game/pictures/animation[@name = current()/@from])/frame[1]/bitmap" mode="room"><xsl:with-param name="turns" select="ancestor::sprite/../heading" /></xsl:apply-templates>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="bitmap" mode="size">
    <xsl:variable name="from" select="/game/pictures/bitmap[@name = current()/@from]" />
    <xsl:variable name="rows" select="row | $from/row[not(current()/row)]" />
    <xsl:variable name="styles" select="/game/styles/style[@name = current()/@style or @name = $from/@style and not(current()/@style)]" />
    <xsl:variable name="said" select="scale | $from/scale[not(current()/scale)] | $styles/scale[not(current()/scale or $from/scale)]" />
    <xsl:variable name="scale">
      <xsl:choose>
        <!-- a number of the game's, by its name -->
        <xsl:when test="$said"><xsl:apply-templates select="$said" mode="worked-out" /></xsl:when>
        <xsl:otherwise>1</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <width><xsl:value-of select="$scale * string-length(normalize-space($rows[1]))" /></width>
    <height><xsl:value-of select="$scale * count($rows)" /></height>
  </xsl:template>

  <!-- a number, or what a sum of the game's own numbers comes to -->
  <xsl:template match="*" mode="worked-out"><xsl:value-of select="normalize-space(.)" /></xsl:template>
  <xsl:template match="*[*]" mode="worked-out"><xsl:apply-templates select="*[1]" mode="worked-out" /></xsl:template>
  <xsl:template match="*[not(*) and string(number(.)) = 'NaN']" mode="worked-out" priority="2"><xsl:apply-templates select="/game/variables/variable[@name = normalize-space(current())]" mode="worked-out" /></xsl:template>
  <xsl:template match="add | subtract | multiply | divide" mode="worked-out" priority="1">
    <xsl:variable name="first"><xsl:apply-templates select="value[1]" mode="worked-out" /></xsl:variable>
    <xsl:variable name="second"><xsl:apply-templates select="value[2]" mode="worked-out" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="value[3]">NaN</xsl:when>
      <xsl:when test="self::add"><xsl:value-of select="$first + $second" /></xsl:when>
      <xsl:when test="self::subtract"><xsl:value-of select="$first - $second" /></xsl:when>
      <xsl:when test="self::multiply"><xsl:value-of select="$first * $second" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$first div $second" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="@* | node()">
    <xsl:copy><xsl:apply-templates select="@* | node()" /></xsl:copy>
  </xsl:template>

  <!-- over.message -->
  <xsl:template match="@object[contains(., '.')]">
    <xsl:variable name="state" select="/game/states/state[@name = substring-before(current(), '.')]" />
    <xsl:variable name="rest" select="substring-after(., '.')" />
    <xsl:attribute name="object">
      <xsl:choose>
        <xsl:when test="$state/objects//*[@name = $rest]"><xsl:value-of select="$rest" /></xsl:when>
        <!-- one scene's, of a name others have too -->
        <xsl:when test="/game/states/state[scenes/scene/@name = substring-before(current(), '.')]/objects//*[@name = concat(substring-before(current(), '.'), '-', $rest)]"><xsl:value-of select="concat(substring-before(., '.'), '-', $rest)" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="." /></xsl:otherwise>
      </xsl:choose>
    </xsl:attribute>
  </xsl:template>

  <xsl:template match="objects/group | map/group[group]"><xsl:apply-templates select="." mode="whole" /></xsl:template>

  <!-- A rule for a look with some of an edge in it: each of those on its own, for that look. -->
  <xsl:template match="collisions/collision[@sprite and not(@edge or @class or @object) and collision[@edge]]">
    <xsl:variable name="outer" select="." />
    <xsl:for-each select="collision[@edge]">
      <collision><xsl:copy-of select="$outer/@*" /><xsl:apply-templates select="@* | ../condition | ../any | node()" /></collision>
    </xsl:for-each>
    <xsl:if test="*[not(self::condition or self::any or self::collision[@edge])]">
      <collision><xsl:apply-templates select="@* | node()[not(self::collision[@edge])]" /></collision>
    </xsl:if>
  </xsl:template>

  <!-- A group with all it has taken from those around it. -->
  <xsl:template match="group" mode="whole">
    <xsl:param name="outer" select="/.." />
    <xsl:variable name="made">
      <group>
        <xsl:copy-of select="$outer/@looks" />
        <xsl:apply-templates select="@*" />
        <xsl:apply-templates select="." mode="taken"><xsl:with-param name="outer" select="$outer" /></xsl:apply-templates>
        <xsl:if test="$outer/collisions and not(collisions)"><collisions /></xsl:if>
        <xsl:apply-templates select="collisions | actions | *[not(self::collisions or self::actions or self::group or self::sprite or self::position
            or self::velocity or self::padding or self::columns or self::rows or self::slope or self::variables or self::hidden or self::waiting or self::drag or self::mass or self::density or self::acceleration
            or self::heading or self::pivot or self::facing or self::maze or self::timers or self::ready)]" />
      </group>
    </xsl:variable>
    <xsl:variable name="group" select="exsl:node-set($made)/group" />
    <xsl:choose>
      <xsl:when test="group">
        <group>
          <xsl:copy-of select="$group/@* | $group/collisions | $group/actions" />
          <xsl:copy-of select="$group/*[not(self::collisions or self::actions or self::sprite or self::position or self::velocity
              or self::padding or self::columns or self::rows or self::slope or self::variables or self::hidden or self::waiting or self::drag or self::mass or self::density or self::acceleration
              or self::heading or self::pivot or self::facing or self::maze or self::timers)]" />
          <xsl:apply-templates select="group" mode="whole"><xsl:with-param name="outer" select="$group" /></xsl:apply-templates>
        </group>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$group" mode="rows-apart" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What an inner group has of its own takes the place of the outer's. -->
  <xsl:template match="group | row" mode="taken">
    <xsl:param name="outer" />
    <xsl:copy-of select="(columns | $outer/columns[not(current()/columns)]) | (rows | $outer/rows[not(current()/rows)]) | (slope | $outer/slope[not(current()/slope)]) | (hidden | $outer/hidden[not(current()/hidden)])
        | (waiting | $outer/waiting[not(current()/waiting or current()/ready)])
        | (heading | $outer/heading[not(current()/heading)]) | (pivot | $outer/pivot[not(current()/pivot)]) | (facing | $outer/facing[not(current()/facing)])
        | (maze | $outer/maze[not(current()/maze)])
        | (drag | $outer/drag[not(current()/drag)]) | (mass | $outer/mass[not(current()/mass)]) | (density | $outer/density[not(current()/density)])
        | (acceleration | $outer/acceleration[not(current()/acceleration)])" />
    <xsl:call-template name="sprites"><xsl:with-param name="outer" select="$outer" /></xsl:call-template>
    <xsl:call-template name="parts"><xsl:with-param name="own" select="position" /><xsl:with-param name="outer" select="$outer/position" /></xsl:call-template>
    <xsl:call-template name="parts"><xsl:with-param name="own" select="velocity" /><xsl:with-param name="outer" select="$outer/velocity" /></xsl:call-template>
    <xsl:call-template name="parts"><xsl:with-param name="own" select="padding" /><xsl:with-param name="outer" select="$outer/padding" /></xsl:call-template>
    <xsl:if test="timers or $outer/timers">
      <timers>
        <xsl:copy-of select="$outer/timers/timer[not(@name and @name = current()/timers/timer/@name)] | timers/timer" />
      </timers>
    </xsl:if>
    <xsl:if test="variables or $outer/variables">
      <variables>
        <xsl:copy-of select="$outer/variables/variable[not(@name = current()/variables/variable/@name)] | variables/variable" />
      </variables>
    </xsl:if>
  </xsl:template>

  <!-- The outer looks, each with what the inner one of that name changes, then
       those only the inner one has. -->
  <xsl:template name="sprites">
    <xsl:param name="outer" />
    <xsl:variable name="own" select="." />
    <xsl:for-each select="$outer/sprite">
      <xsl:choose>
        <xsl:when test="$own/sprite[string(@name) = string(current()/@name)]">
          <xsl:apply-templates select="$own/sprite[string(@name) = string(current()/@name)]" mode="changing"><xsl:with-param name="outer" select="." /></xsl:apply-templates>
        </xsl:when>
        <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:for-each select="sprite">
      <xsl:if test="not($outer/sprite[string(@name) = string(current()/@name)])"><xsl:copy-of select="." /></xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- <x> of one and <y> of the other -->
  <xsl:template name="parts">
    <xsl:param name="own" />
    <xsl:param name="outer" />
    <xsl:for-each select="($own | $outer)[1]">
      <xsl:copy>
        <xsl:copy-of select="$own/@*" />
        <xsl:copy-of select="$outer/*[not(name() = $own/*[name() = name(current())]) and not($own/*[name() = 'x'] and name() = 'x') and not($own/*[name() = 'y'] and name() = 'y')] | $own/*" />
      </xsl:copy>
    </xsl:for-each>
  </xsl:template>

  <!-- A look changed: its shape the same with another color, or its words. -->
  <xsl:template match="sprite" mode="changing">
    <xsl:param name="outer" />
    <xsl:variable name="shape" select="$outer/*[name() = name(current()/*[1])]" />
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:choose>
        <xsl:when test="$shape">
          <xsl:for-each select="*[1]">
            <xsl:variable name="own" select="." />
            <xsl:copy>
              <xsl:copy-of select="$shape/@*" /><xsl:copy-of select="@*" />
              <xsl:for-each select="$shape/*">
                <xsl:variable name="words" select="self::content or self::number" />
                <xsl:if test="not($own/*[name() = name(current()) and string(@char) = string(current()/@char)]) and not($words and $own/*[self::content or self::number])"><xsl:copy-of select="." /></xsl:if>
              </xsl:for-each>
              <!-- another picture, with what it leaves unsaid as the one before it had it -->
              <xsl:if test="@from and $shape/@from != @from"><xsl:call-template name="of-picture"><xsl:with-param name="own" select="." /><xsl:with-param name="shape" select="$shape" /></xsl:call-template></xsl:if>
              <xsl:copy-of select="*" />
            </xsl:copy>
          </xsl:for-each>
        </xsl:when>
        <xsl:otherwise><xsl:copy-of select="*" /></xsl:otherwise>
      </xsl:choose>
    </xsl:copy>
  </xsl:template>

  <xsl:variable name="pictures" select="/game/pictures/bitmap" />
  <xsl:template name="of-picture">
    <xsl:param name="own" />
    <xsl:param name="shape" />
    <xsl:variable name="its" select="$own/* | $pictures[@name = $own/@from]/*" />
    <xsl:variable name="rows" select="$own/row | $pictures[@name = $own/@from][not($own/row)]/row" />
    <xsl:variable name="unsaid">
      <xsl:for-each select="$pictures[@name = $shape/@from]/*[self::scale or self::color]">
        <xsl:if test="(not(@char) or $rows[contains(., current()/@char)]) and not($its[name() = name(current()) and string(@char) = string(current()/@char)]) and not($shape/*[name() = name(current()) and string(@char) = string(current()/@char)])"><xsl:copy-of select="." /></xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <!-- it is a picture of its own then, rows and all -->
    <xsl:if test="string($unsaid) != '' and not($own/row)"><xsl:copy-of select="$pictures[@name = $own/@from]/row" /></xsl:if>
    <xsl:copy-of select="$unsaid" />
  </xsl:template>

  <!-- Rows that say something, in a group of rows only: a member each. -->
  <xsl:template match="group" mode="rows-apart">
    <xsl:choose>
      <xsl:when test="@single"><object><xsl:copy-of select="@*[name() != 'single'] | *" /></object></xsl:when>
      <xsl:when test="row and not(columns) and not(column or cell or member) and not(row[not(@number)]) and not(row/*[not(self::sprite or self::dial or self::chosen or self::padding[y and not(*[2]) and string(number(y)) != 'NaN' and string(number(current()/padding/y)) != 'NaN'])]) and not(position//@object) and string(number(rows)) != 'NaN'">
        <group>
          <xsl:copy-of select="@*" />
          <xsl:copy-of select="*[not(self::row or self::rows or self::padding or self::sprite or self::position)]" />
          <xsl:call-template name="row-members"><xsl:with-param name="number" select="1" /></xsl:call-template>
        </group>
      </xsl:when>
      <xsl:when test="sprite and member/sprite">
        <xsl:variable name="outer" select="." />
        <group>
          <xsl:copy-of select="@* | *[not(self::sprite or self::member)]" />
          <xsl:for-each select="member">
            <member>
              <xsl:copy-of select="@*" />
              <xsl:call-template name="sprites"><xsl:with-param name="outer" select="$outer" /></xsl:call-template>
              <xsl:copy-of select="*[not(self::sprite)]" />
            </member>
          </xsl:for-each>
        </group>
      </xsl:when>
      <xsl:when test="member[2] and not(member/* | member/@* | columns | rows)">
        <group many="{count(member)}"><xsl:copy-of select="@* | *[not(self::member)]" /></group>
      </xsl:when>
      <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="row-members">
    <xsl:param name="number" />
    <xsl:if test="$number &lt;= rows">
      <xsl:variable name="own"><xsl:choose><xsl:when test="row[@number = $number]"><xsl:copy-of select="row[@number = $number]" /></xsl:when><xsl:otherwise><row /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="outer" select="." />
      <xsl:variable name="made"><xsl:apply-templates select="exsl:node-set($own)/row" mode="taken"><xsl:with-param name="outer" select="$outer" /></xsl:apply-templates></xsl:variable>
      <member>
        <xsl:copy-of select="exsl:node-set($made)/sprite" />
        <position>
          <xsl:copy-of select="position/x" />
          <xsl:choose>
            <xsl:when test="$number = 1"><xsl:copy-of select="position/y" /></xsl:when>
            <!-- turned to, they are all in one place -->
            <xsl:when test="menu/@method = 'turned'"><xsl:copy-of select="position/y" /></xsl:when>
            <xsl:otherwise><xsl:call-template name="further-down"><xsl:with-param name="rows" select="$number - 1" /></xsl:call-template></xsl:otherwise>
          </xsl:choose>
        </position>
        <xsl:copy-of select="row[@number = $number]/dial | row[@number = $number]/chosen" />
      </member>
      <xsl:call-template name="row-members"><xsl:with-param name="number" select="$number + 1" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- The group's <y>, so many rows on. From one row to the next is the height
       and the padding, or for words the padding alone. -->
  <xsl:template name="further-down">
    <xsl:param name="rows" />
    <xsl:variable name="step">
      <xsl:choose>
        <xsl:when test="sprite[1]/text"><xsl:copy-of select="padding/y/node()" /></xsl:when>
        <xsl:when test="not(padding/y)"><xsl:copy-of select="sprite[1]/*/height/node()" /></xsl:when>
        <xsl:otherwise>
          <add>
            <value><xsl:copy-of select="sprite[1]/*/height/node()" /></value>
            <value><xsl:copy-of select="padding/y/node()" /></value>
          </add>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="plain" select="not(exsl:node-set($step)/*) and string(number($step)) != 'NaN'" />
    <xsl:variable name="on">
      <xsl:choose>
        <!-- a row's own padding is the way to it from the one before -->
        <xsl:when test="$plain and row/padding"><xsl:value-of select="$rows * $step + sum(row[@number &gt; 1 and @number &lt;= $rows + 1]/padding/y) - count(row[@number &gt; 1 and @number &lt;= $rows + 1]/padding/y) * padding/y" /></xsl:when>
        <xsl:when test="$plain"><xsl:value-of select="$rows * $step" /></xsl:when>
        <xsl:when test="$rows = 1"><xsl:copy-of select="$step" /></xsl:when>
        <xsl:otherwise><multiply><value><xsl:value-of select="$rows" /></value><value><xsl:copy-of select="$step" /></value></multiply></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="side" select="position/y/*[self::centered or self::top][not(text()[normalize-space(.) != ''])]" />
    <xsl:variable name="from" select="position/y[not($side)] | $side/offset" />
    <xsl:variable name="further">
      <xsl:choose>
        <xsl:when test="not($from)"><xsl:copy-of select="$on" /></xsl:when>
        <xsl:when test="string(number($from)) != 'NaN' and not($from/*) and string(number($on)) != 'NaN'"><xsl:value-of select="$from + $on" /></xsl:when>
        <xsl:otherwise><add><value><xsl:copy-of select="$from/node()" /></value><value><xsl:copy-of select="$on" /></value></add></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <y>
      <xsl:choose>
        <xsl:when test="$side">
          <xsl:element name="{name($side)}"><offset><xsl:copy-of select="$further" /></offset></xsl:element>
        </xsl:when>
        <xsl:otherwise><xsl:copy-of select="$further" /></xsl:otherwise>
      </xsl:choose>
    </y>
  </xsl:template>
</xsl:stylesheet>
