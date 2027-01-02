<?xml version="1.0" encoding="UTF-8"?>
<!-- values.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A value as C++ (../words/values.xsl writes the sums): its numbers, names
     and functions. A function of degrees or signs is a verb of verbs.h, written
     there when the game uses it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:include href="../words/values.xsl" />

  <!-- 45, 0.5f; 800.0f where whole numbers alone would be divided or be
       chosen between as whole ones -->
  <xsl:template match="*" mode="number">
    <xsl:variable name="number" select="normalize-space(.)" />
    <xsl:value-of select="$number" />
    <xsl:choose>
      <xsl:when test="contains($number, '.')">f</xsl:when>
      <xsl:when test="ancestor-or-self::move or parent::clamp or parent::negate/parent::*/parent::clamp or ancestor-or-self::value[parent::divide][not(preceding-sibling::value)]">.0f</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- margin, ball.speed: an object's (or member's) own variable, or
       ball.position.x: a number every thing has -->
  <xsl:template match="*" mode="name">
    <xsl:variable name="name" select="normalize-space(.)" />
    <xsl:choose>
      <xsl:when test="key('scene-number', $name)"><xsl:call-template name="number-of-the-scene"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:when>
      <xsl:when test="$named-randoms/@name = $name"><xsl:call-template name="number-drawn"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:when>
      <xsl:when test="/game/variables/variable/@name = $name">
        <!-- <variable name="seconds">seconds</variable> of an object -->
        <xsl:if test="ancestor-or-self::variable[parent::variables[not(parent::game)]]/../variable/@name = $name"><xsl:call-template name="namespace" />::</xsl:if>
        <xsl:call-template name="number-name"><xsl:with-param name="name" select="$name" /></xsl:call-template><xsl:if test="$live-numbers[@name = $name]">()</xsl:if>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="number-of-an-object">
    <xsl:param name="name" />
    <xsl:choose>
      <!-- players.current.won is onTurn->won -->
      <xsl:when test="$players and starts-with($name, concat($players/@name, '.current.'))">
        <xsl:text>onTurn-&gt;</xsl:text>
        <xsl:variable name="part"><xsl:apply-templates select="$players/member[1]" mode="part"><xsl:with-param name="part" select="substring-after($name, '.current.')" /></xsl:apply-templates></xsl:variable>
        <xsl:value-of select="substring($part, 2)" />
      </xsl:when>
      <xsl:when test="substring-after($name, '.') = 'marked' and $menus/@name = substring-before($name, '.')"><xsl:call-template name="menu-number"><xsl:with-param name="group" select="substring-before($name, '.')" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="number-of-a-named"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="number-of-a-named">
    <xsl:param name="name" />
    <xsl:variable name="named" select="($objects[@name][starts-with($name, concat(@name, '.'))] | $kinds/member[starts-with($name, concat(../@name, '.', count(preceding-sibling::member) + 1, '.'))])[1]" />
    <!-- or the one of a room that says it, of those of that name -->
    <xsl:variable name="its-own" select="ancestor::member[not($named)][starts-with($name, concat(../@name, '.'))]" />
    <xsl:variable name="owner" select="$named | $its-own" />
    <!-- or grouper.2, as its group counts it -->
    <xsl:variable name="said" select="$owner/@name[starts-with($name, concat(., '.'))] | $its-own/../@name" />
    <xsl:variable name="part" select="substring-after($name, concat($said, substring(concat($owner/../@name, '.', count($owner/preceding-sibling::member) + 1), 1, 200 * not($said)), '.'))" />
    <!-- dials.3.1.hue is dials[2].hue -->
    <xsl:variable name="grid" select="$grids[not($owner)][not(@copies)][starts-with($name, concat(@name, '.'))][1]" />
    <xsl:variable name="cell" select="substring-after($name, concat($grid/@name, '.'))" />
    <xsl:variable name="cell-column" select="substring-before($cell, '.')" />
    <xsl:variable name="cell-row" select="substring-before(substring-after($cell, '.'), '.')" />
    <xsl:variable name="clock" select="($owner | $owner/parent::group)/timers/timer[@name = $part]" />
    <!-- and table.5.score is table[4].score -->
    <xsl:variable name="of-row" select="$grid[number($cell-column) &gt; 0][$cell-row = '']/variables/variable[@name = substring-after($cell, '.')]" />
    <xsl:if test="not($owner or $of-row or number($cell-column) &gt; 0 and number($cell-row) &gt; 0)">
      <xsl:message terminate="yes">windows-cpp cannot write the number <xsl:value-of select="$name" /> yet</xsl:message>
    </xsl:if>
    <xsl:choose>
      <!-- whether it is its turn, and how far its pieces have to go -->
      <xsl:when test="$owner/parent::group/turns and $part = 'turn'">static_cast&lt;float&gt;(onTurn == &amp;<xsl:apply-templates select="$owner" mode="field" />)</xsl:when>
      <xsl:when test="$owner/parent::group/turns and $part = 'pips' and $racing"><xsl:value-of select="concat('static_cast&lt;float&gt;(boardNow().stillToGo(', count($owner/preceding-sibling::member) + 1, '))')" /></xsl:when>
      <xsl:when test="$cell-row != ''">
        <xsl:for-each select="$grid">
          <xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat('[', (number($cell-row) - 1) * number(concat('0', columns) + not(columns)) + number($cell-column) - 1, ']')" />
          <xsl:variable name="its" select="substring-after(substring-after($cell, '.'), '.')" />
          <xsl:text>.</xsl:text>
          <xsl:choose>
            <xsl:when test="variables/variable/@name = $its"><xsl:for-each select="variables/variable[@name = $its]"><xsl:call-template name="member-name" /></xsl:for-each></xsl:when>
            <xsl:when test="$its = 'x' or $its = 'y'"><xsl:value-of select="concat('position.', $its)" /></xsl:when>
            <xsl:when test="$its = 'velocity.x' or $its = 'velocity.y'"><xsl:value-of select="$its" /></xsl:when>
            <xsl:otherwise><xsl:message terminate="yes">windows-cpp cannot write the number <xsl:value-of select="$name" /> yet</xsl:message></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
      </xsl:when>
      <xsl:when test="$of-row">
        <xsl:apply-templates select="$grid" mode="field" /><xsl:value-of select="concat('[', $cell-column - 1, '].')" /><xsl:for-each select="$of-row"><xsl:call-template name="member-name" /></xsl:for-each>
      </xsl:when>
      <!-- fuel.level: what is left of its timer named level -->
      <xsl:when test="$clock">
        <xsl:variable name="whole"><xsl:apply-templates select="ancestor-or-self::*[self::inc or self::dec or self::set][1]" mode="whole" /></xsl:variable>
        <xsl:variable name="cast" select="ancestor-or-self::*[self::inc or self::dec or self::set or self::position or self::velocity or self::width or self::height] and $whole = ''" />
        <xsl:if test="$cast">static_cast&lt;float&gt;(</xsl:if>
        <xsl:text>secondsLeft(</xsl:text><xsl:apply-templates select="$owner" mode="field" />.<xsl:apply-templates select="$clock[1]" mode="clock" /><xsl:text>)</xsl:text>
        <xsl:if test="$cast">)</xsl:if>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="$owner" mode="field" />
        <xsl:apply-templates select="$owner" mode="part"><xsl:with-param name="part" select="$part" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- bests.@scene: the one with the name of the scene that is played -->
  <xsl:variable name="of-scenes" select="$objects[@name = //condition[@variable = '@scene']/@object] | $objects[concat(@name, '.@scene') = //@variable]" />
  <xsl:template name="of-scene">
    <xsl:if test="count(. | $of-scenes) = count($of-scenes)">
      <xsl:variable name="own" select="." />
      <xsl:variable name="count"><xsl:apply-templates select="variables/variable[@name = $scenes/scene/@name][1]" mode="is-count" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;&#9;// That of a ', $scenes/@one, ', counted from 1.&#10;&#9;&#9;', substring('float', 1, 5 * ($count = '')), substring('int', 1, 3 * ($count != '')), '&amp; of')" /><xsl:apply-templates select="$scenes" mode="scene-title" />
      <xsl:text>(int number) { return *std::array{ </xsl:text>
      <xsl:for-each select="$scenes/scene"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>&amp;</xsl:text><xsl:for-each select="$own/variables/variable[@name = current()/@name]"><xsl:call-template name="member-name" /></xsl:for-each></xsl:for-each>
      <xsl:text> }.at(static_cast&lt;std::size_t&gt;(number - 1)); }&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- .speed or .position.x, after the object it is of -->
  <xsl:template match="object | member | group" mode="part">
    <xsl:param name="part" />
    <xsl:variable name="variable" select="(. | parent::group | self::group/ancestor::group[last()]//group)/variables/variable[@name = $part] | self::group[not(parent::group)]//group/variables/variable[@name = $part]" />
    <xsl:text>.</xsl:text>
    <xsl:choose>
      <xsl:when test="$part = 'step' and /game/paths/path/@way and not(variables/variable/@name = 'step')">step</xsl:when>
      <xsl:when test="$variable"><xsl:for-each select="$variable[1]"><xsl:call-template name="member-name" /></xsl:for-each></xsl:when>
      <xsl:when test="$part = 'x' or $part = 'y'"><xsl:value-of select="concat('position.', $part)" /></xsl:when>
      <xsl:when test="$part = 'velocity.x' or $part = 'velocity.y'"><xsl:value-of select="$part" /></xsl:when>
      <xsl:when test="($part = 'column' or $part = 'row') and parent::map"><xsl:value-of select="concat('cell.', $part)" /></xsl:when>
      <xsl:when test="contains(' page pages unread talking ', concat(' ', $part, ' ')) and count(. | $readers) = count($readers)"><xsl:value-of select="$part" /></xsl:when>
      <xsl:when test="$part = 'carried' and called">carried</xsl:when>
      <xsl:when test="$part = '@scene'"><xsl:text>of</xsl:text><xsl:apply-templates select="$scenes" mode="scene-title" /><xsl:text>(</xsl:text><xsl:apply-templates select="$scenes" mode="scene-now" /><xsl:text>)</xsl:text></xsl:when>
      <xsl:when test="$part = 'width'">size.x</xsl:when>
      <xsl:when test="$part = 'height'">size.y</xsl:when>
      <xsl:when test="$part = 'untyped' and words">word.size()</xsl:when>
      <xsl:when test="$part = 'length' and count((. | parent::group) | $wordy) = count($wordy)">length()</xsl:when>
      <xsl:when test="($part = 'angle' or $part = 'reach') and (. | parent::group)/sight"><xsl:value-of select="$part" /></xsl:when>
      <xsl:when test="($part = 'resting' or $part = 'struck') and (. | ancestor::group)/body"><xsl:value-of select="concat('body->', $part)" /></xsl:when>
      <xsl:when test="($part = 'pull' or $part = 'tied') and tie"><xsl:value-of select="concat('tie->', $part)" /></xsl:when>
      <xsl:when test="$part = 'heading' or $part = 'light' or $part = 'opacity' or $part = 'stream' or $part = 'filled' or $part = 'altitude' or $part = 'rise' or $part = 'blink'"><xsl:value-of select="$part" /></xsl:when>
      <xsl:otherwise><xsl:message terminate="yes">windows-cpp cannot write the number <xsl:value-of select="$part" /> of <xsl:value-of select="@name" /> yet</xsl:message></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- An object's variable that only counts: whole at the start, changed by
       whole numbers and other counts, and read by no sum. It is an int, and any
       other a float. $asked are those being asked about, so two set from each
       other end. -->
  <xsl:key name="leaf" match="*[not(*)]" use="normalize-space(.)" />
  <xsl:key name="changed" match="inc | dec | set" use="@variable" />
  <xsl:template match="variable" mode="is-count">
    <xsl:param name="asked" select="/.." />
    <xsl:variable name="name" select="@name" />
    <xsl:variable name="owner" select="../.." />
    <!-- with those of its name in the groups beside it, one record's -->
    <xsl:variable name="whole" select="$owner[not(parent::group)] | $owner/ancestor::group[last()]" />
    <xsl:variable name="same" select=". | $whole[self::group]//group/variables/variable[@name = $name]" />
    <xsl:variable name="names" select="$owner/@name | $owner/member/@name" />
    <!-- players.current.won is of whoever's turn it is -->
    <xsl:variable name="of-current" select="//*[@variable = concat($owner[turns]/@name, '.current.', $name)]" />
    <xsl:variable name="changes" select="key('changed', $name)[ancestor::*[generate-id() = generate-id($whole)]] | //*[@variable][self::inc or self::dec or self::set or self::dial][substring-after(@variable, '.') = $name][substring-before(@variable, '.') = $names] | //set[@variable = $name][@group = $whole/descendant-or-self::group/@name] | //found[@class = $whole/@class or @object = $whole/@name]//*[@who = 'other'][@variable = $name] | $of-current[self::inc or self::dec or self::set]" />
    <xsl:variable name="counted" select="$whole//count[@into = $name] | //match[substring-after(@into, '.') = $name][substring-before(@into, '.') = $names]" />
    <xsl:variable name="read" select="key('leaf', $name)[ancestor::*[generate-id() = generate-id($whole)]] | //*[not(*)][substring-after(normalize-space(.), '.') = $name][substring-before(normalize-space(.), '.') = $names]" />
    <xsl:choose>
      <!-- a row of the best is as what is put among them -->
      <xsl:when test="$owner[self::group]/@name = //rank/@into">
        <xsl:variable name="from" select="substring-before(//rank[@into = $owner/@name]/@variable, '.')" />
        <xsl:apply-templates select="$objects[@name = $from]/variables/variable[@name = $name]" mode="is-count"><xsl:with-param name="asked" select="$asked | ." /></xsl:apply-templates>
      </xsl:when>
      <xsl:when test="concat($owner/@name, '.', $name) = //rank/@variable and not($changes or * or contains(., '.') or string(number(.)) = 'NaN')">yes</xsl:when>
      <xsl:when test="count(. | $asked) = count($asked) or $owner/kinds and not($changes or $owner/kinds/variable[contains(., '.') or string(number(.)) = 'NaN'])">yes</xsl:when>
      <!-- of what piles hold, and how many are sent: whole when all it is ever told is -->
      <xsl:when test="($owner[count(. | $seen-pack) = count($seen-pack)][$accepting or $counting/atmost] or $read[self::send or self::most]) and not(($same | $same/ancestor::group//variables/variable[@name = $name] | $changes)[* or contains(., '.') or string(number(.)) = 'NaN'])">yes</xsl:when>
      <xsl:when test="not($changes or $counted or $read[self::self] or @counts) or $same[* or contains(., '.') or string(number(.)) = 'NaN'] or $changes[.//*[not(self::min or self::max or self::step or self::self or self::smallest or self::largest or self::add or self::subtract or self::multiply or self::value or self::count or self::floor or self::remainder or self::bits or self::bit or ancestor::floor)] or .//*[not(*)][string(number(.)) != 'NaN' and contains(., '.')] or (string(number(.)) != 'NaN' and contains(., '.'))]
          or $names[key('lead', concat(., '.', $name))] or $owner//thrust/@burn = $name or $owner//*[count(. | key('lead', $name)) = count(key('lead', $name))]
          or $read[not(self::value[ancestor::*[self::set or self::inc or self::dec][1][not(.//*[not(self::self or self::smallest or self::largest or self::add or self::subtract or self::multiply or self::value or self::floor or self::remainder or self::bits or self::bit or ancestor::floor)])]] or self::value[ancestor::spawn[column]] or self::column or self::row or self::member or self::number[parent::text] or self::letter[parent::text] or self::self[parent::*/parent::text] or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::inc or self::dec or self::set or self::self[ancestor::*[self::set or self::inc or self::dec][1][not(.//*[not(self::self or self::smallest or self::largest or self::add or self::subtract or self::multiply or self::value or self::floor or self::remainder or self::bits or self::bit or ancestor::floor)])]])]" />
      <xsl:otherwise>
        <!-- the others it is changed by, and those changed by it -->
        <xsl:variable name="now-asked" select="$asked | $same" />
        <xsl:variable name="broken">
          <xsl:for-each select="($changes[not(*)] | $changes//value[not(*)][not(ancestor::floor)])[string(number(.)) = 'NaN' and normalize-space(.) != '']">
            <xsl:variable name="other"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space(.)" /><xsl:with-param name="asked" select="$now-asked" /></xsl:call-template></xsl:variable>
            <xsl:if test="$other = ''">no</xsl:if>
          </xsl:for-each>
          <xsl:for-each select="$changes//self">
            <xsl:variable name="other"><xsl:apply-templates select="(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable[@name = normalize-space(current())])[1]" mode="is-count"><xsl:with-param name="asked" select="$now-asked" /></xsl:apply-templates></xsl:variable>
            <xsl:if test="$other = ''">no</xsl:if>
          </xsl:for-each>
          <xsl:for-each select="current()[@counts]/../..//condition[@variable = $name]/*[not(*)][contains(., '.')]">
            <xsl:variable name="other"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space(.)" /><xsl:with-param name="asked" select="$now-asked" /></xsl:call-template></xsl:variable>
            <xsl:if test="$other = ''">no</xsl:if>
          </xsl:for-each>
          <!-- those it is weighed against -->
          <xsl:for-each select="$read[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal]/parent::*[@variable or not(@total)]">
            <xsl:variable name="other"><xsl:apply-templates select="(($kinds | $kinds/member | $outer-groups)[@name = current()/@object or @class = current()/@class] | ancestor::*[self::object or self::group][1][not(current()/@object or current()/@class)])/descendant-or-self::*/ancestor-or-self::*/variables/variable[@name = current()/@variable][1]" mode="is-count"><xsl:with-param name="asked" select="$now-asked" /></xsl:apply-templates></xsl:variable>
            <xsl:if test="$other = ''">no</xsl:if>
          </xsl:for-each>
          <xsl:if test="$kinds and ($read[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal] | //condition[@variable = $name or substring-after(@variable, '.') = $name][(@object | @class) = ($names | $owner/@class) or ancestor::*[generate-id() = generate-id($whole)]]/*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal])[normalize-space(.) = /game/variables/variable[count(. | $limits) != count($limits)]/@name]">no</xsl:if>
          <xsl:for-each select="$read[self::inc or self::dec or self::set] | $read[self::self or self::value]/ancestor::*[self::inc or self::dec or self::set][1]">
            <xsl:variable name="other">
              <xsl:choose>
                <xsl:when test="contains(@variable, '.')"><xsl:call-template name="count-named"><xsl:with-param name="name" select="@variable" /><xsl:with-param name="asked" select="$now-asked" /></xsl:call-template></xsl:when>
                <xsl:otherwise><xsl:apply-templates select="(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable[@name = current()/@variable])[1]" mode="is-count"><xsl:with-param name="asked" select="$now-asked" /></xsl:apply-templates></xsl:otherwise>
              </xsl:choose>
            </xsl:variable>
            <xsl:if test="$other = ''">no</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:if test="$broken = ''">yes</xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- "yes" where what it changes is one -->
  <xsl:template match="inc | dec | set" mode="whole">
    <xsl:choose>
      <xsl:when test="contains(@variable, '.')"><xsl:call-template name="count-named"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:when>
      <xsl:when test="@group"><xsl:apply-templates select="(($kinds | $outer-groups)[@name = current()/@group]/descendant-or-self::*/variables/variable[@name = current()/@variable])[1]" mode="is-count" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable[@name = current()/@variable])[1]" mode="is-count" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- and where what a number is weighed against is whole, a sum of counts -->
  <xsl:template match="atleast | atmost | above | below | equal | unequal" mode="whole">
    <xsl:variable name="broken">
      <xsl:if test=".//*[not(self::smallest or self::largest or self::add or self::subtract or self::multiply or self::value or self::scene)]">no</xsl:if>
      <xsl:for-each select=".//*[not(*)][not(self::scene)]">
        <xsl:choose>
          <xsl:when test="string(number(.)) != 'NaN'"><xsl:if test="contains(., '.')">no</xsl:if></xsl:when>
          <xsl:otherwise>
            <xsl:variable name="one"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template></xsl:variable>
            <xsl:if test="$one = ''">no</xsl:if>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="$broken = ''">yes</xsl:if>
  </xsl:template>
  <!-- "yes" where paddle1.score names one -->
  <xsl:template name="count-named">
    <xsl:param name="name" />
    <xsl:param name="asked" select="/.." />
    <xsl:if test="$limits[@name = $name] or $named-randoms/@name = $name">yes</xsl:if>
    <xsl:if test="key('scene-number', $name)"><xsl:call-template name="scene-count"><xsl:with-param name="name" select="$name" /><xsl:with-param name="asked" select="$asked" /></xsl:call-template></xsl:if>
    <xsl:if test="$trick and substring-after($name, '.') = 'winner' and $trick/@name = substring-before($name, '.')">yes</xsl:if>
    <xsl:if test="starts-with($name, concat($players/@name, '.current.'))"><xsl:apply-templates select="$players/variables/variable[@name = substring-after($name, '.current.')]" mode="is-count"><xsl:with-param name="asked" select="$asked" /></xsl:apply-templates></xsl:if>
    <xsl:if test="contains(' held cards hidden ', concat(' ', substring-after($name, '.'), ' ')) and $seen-holders[@name = substring-before($name, '.')] or $counting/atmost and substring-after($name, '.') = 'worth' and $seen-holders[holds/counts][@name = substring-before($name, '.')]">yes</xsl:if>
    <xsl:for-each select="$objects[@name = substring-before($name, '.')]">
      <xsl:apply-templates select="(. | parent::group)/variables/variable[@name = substring-after($name, '.')]" mode="is-count"><xsl:with-param name="asked" select="$asked" /></xsl:apply-templates>
      <xsl:if test="(. | parent::group)/timers/timer[@name = substring-after($name, '.')]">yes</xsl:if>
    </xsl:for-each>
    <xsl:if test="number(substring-before(substring-after($name, '.'), '.')) &gt; 0"><xsl:apply-templates select="$grids[@name = substring-before($name, '.')]/variables/variable[@name = substring-after(substring-after($name, '.'), '.')]" mode="is-count"><xsl:with-param name="asked" select="$asked" /></xsl:apply-templates></xsl:if>
  </xsl:template>

  <xsl:template name="window-width">windowWidth</xsl:template>
  <xsl:template name="window-height">windowHeight</xsl:template>

  <xsl:template match="random" mode="between">
    <xsl:param name="low" />
    <xsl:param name="high" />
    <xsl:value-of select="concat('between(', $low, ', ', $high, ')')" />
  </xsl:template>

  <!-- std::floor(x), and as a whole number where one is wanted -->
  <xsl:template match="absolute | squareroot" mode="knows" />
  <xsl:template match="absolute | squareroot" mode="function">
    <xsl:param name="of" />
    <xsl:value-of select="concat(substring('std::abs(', 1, 9 * boolean(self::absolute)), substring('std::sqrt(', 1, 10 * boolean(self::squareroot)), $of, ')')" />
  </xsl:template>
  <xsl:template match="floor | ceiling | round" mode="knows" />
  <xsl:template match="floor | ceiling | round" mode="function">
    <xsl:param name="of" />
    <xsl:variable name="whole"><xsl:apply-templates select="ancestor::*[self::inc or self::dec or self::set][1]" mode="whole" /></xsl:variable>
    <xsl:if test="$whole != ''">static_cast&lt;int&gt;(</xsl:if><xsl:value-of select="concat('std::', substring('floor', 1, 5 * boolean(self::floor)), substring('ceil', 1, 4 * boolean(self::ceiling)), substring('round', 1, 5 * boolean(self::round)), '(', $of, ')')" /><xsl:if test="$whole != ''">)</xsl:if>
  </xsl:template>
  <!-- gem.hue % 6, and std::fmod(x, 6) of what is no count -->
  <xsl:template match="remainder | remainder/value[1]" mode="knows" />
  <xsl:template match="remainder/value[preceding-sibling::value]" mode="knows">
    <xsl:variable name="named" select="/game/variables/variable[not(*)][@name = normalize-space(current())]" />
    <xsl:if test="* or not(number(.) &lt; 0 or number(.) &gt; 0 or number($named) &lt; 0 or number($named) &gt; 0)">of what may be 0</xsl:if>
  </xsl:template>
  <xsl:template match="remainder" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:param name="wrap" select="0" />
    <xsl:variable name="whole"><xsl:apply-templates select="ancestor::*[self::inc or self::dec or self::set][1]" mode="whole" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$whole != ''">
        <xsl:call-template name="chain">
          <xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="$wrap" />
          <xsl:with-param name="sign" select="' % '" /><xsl:with-param name="binds" select="3" /><xsl:with-param name="rest" select="4" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>std::fmod(</xsl:text><xsl:apply-templates select="value[1]" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
        <xsl:text>, </xsl:text><xsl:apply-templates select="value[2]" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates><xsl:if test="floor(value[2]) = number(value[2])">.0f</xsl:if><xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="sign | sine | cosine | tangent" mode="knows" />
  <!-- what is never 0: the greater of something and 1, a cosine squared (no angle in degrees
       is exactly on 90), and any of these times each other -->
  <xsl:template match="divide/value[preceding-sibling::value][largest/value[number(.) &gt; 0] or power/value[1]/cosine
      or multiply[not(value[not(number(.) &gt; 0 or largest/value[number(.) &gt; 0] or power/value[1]/cosine)])]]" mode="knows" priority="1" />
  <!-- squared(x), std::pow(x, 3.0f) -->
  <xsl:template match="power" mode="knows"><xsl:if test="count(value) != 2 or string(number(value[2])) = 'NaN'">to what is worked out</xsl:if></xsl:template>
  <xsl:template match="power/value" mode="knows" />
  <xsl:template match="power" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:variable name="of"><xsl:apply-templates select="value[1]" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:variable>
    <xsl:choose>
      <xsl:when test="number(value[2]) = 2"><xsl:value-of select="concat('squared(', $of, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('std::pow(', $of, ', static_cast&lt;float&gt;(', number(value[2]), '))')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="power" mode="verb"><xsl:if test="//power/value[2] = 2">
inline float squared(float number) { return number * number; }
</xsl:if></xsl:template>
  <xsl:template match="sign | sine | cosine | tangent" mode="function">
    <xsl:param name="of" />
    <xsl:value-of select="concat(name(), '(', $of, ')')" />
  </xsl:template>
  <xsl:template match="sign" mode="verb">
// 1 above nothing, -1 below it.
inline float sign(float number) { return number > 0 ? 1.0f : number &lt; 0 ? -1.0f : 0.0f; }
</xsl:template>
  <xsl:template match="sine" mode="verb">
inline float sine(float degrees) { return <xsl:choose><xsl:when test="$tabled">sineOf(directionOf(degrees))</xsl:when><xsl:otherwise>std::sin(degrees * std::numbers::pi_v&lt;float&gt; / 180)</xsl:otherwise></xsl:choose>; }
</xsl:template>
  <xsl:template match="tangent" mode="verb">
inline float tangent(float degrees) { return std::tan(degrees * std::numbers::pi_v&lt;float&gt; / 180); }
</xsl:template>
  <xsl:template match="cosine" mode="verb">
inline float cosine(float degrees) { return <xsl:choose><xsl:when test="$tabled">cosineOf(directionOf(degrees))</xsl:when><xsl:otherwise>std::cos(degrees * std::numbers::pi_v&lt;float&gt; / 180)</xsl:otherwise></xsl:choose>; }
</xsl:template>

  <!-- <self>worth</self>: a number of the thing whose rule it is, $self being
       what that is called there -->
  <xsl:template match="self" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::*[count(. | $players-picked) = count($players-picked)]"><xsl:if test="not(normalize-space(.) = $players/variables/variable/@name)">a number no player has</xsl:if></xsl:when>
      <xsl:when test="ancestor::*[count(. | $picking) = count($picking)]"><xsl:if test="not(contains(' x y width height velocity.x velocity.y ', concat(' ', normalize-space(.), ' ')))">a number of its own</xsl:if></xsl:when>
      <xsl:when test="(ancestor::spawn/column or ancestor::spawn/row) and (normalize-space(.) = 'column' or normalize-space(.) = 'row') and ancestor::map" />
      <xsl:when test="ancestor::variable/@update = 'live' or ancestor::map//sprite/text/number[count(. | current()/..) = 1] or parent::*[parent::text]/ancestor::group[1][count(. | $written-rows | $written-looks) = count($written-rows | $written-looks)] or ancestor::variable/@own" />
      <xsl:when test="ancestor::heading/@update = 'live' or ancestor::spawn[not(ancestor::map)]/ancestor::action" />
      <xsl:when test="not(ancestor::inc or ancestor::dec or ancestor::set or ancestor::condition) or not(ancestor::collision or ancestor::action or ancestor::timer)">where no rule of a thing changes a number</xsl:when>
      <xsl:when test="not(contains(' x y width height velocity.x velocity.y ', concat(' ', normalize-space(.), ' '))) and not(normalize-space(.) = 'opacity' and $faint) and not(normalize-space(.) = 'stream' and $streams) and not(normalize-space(.) = 'light' and $lights) and not(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable[@name = normalize-space(current())])">a number it has not</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="self" mode="operation">
    <xsl:param name="self" />
    <xsl:value-of select="$self" />
    <xsl:call-template name="whose-part"><xsl:with-param name="part" select="normalize-space(.)" /></xsl:call-template>
  </xsl:template>
  <!-- <other>worth</other>: of what it met -->
  <xsl:template match="other" mode="knows">
    <xsl:variable name="rule" select="ancestor::collision[last()]" />
    <xsl:choose>
      <xsl:when test="not($rule[not(@edge)]) or not(ancestor::inc or ancestor::dec or ancestor::set)">where nothing is met</xsl:when>
      <xsl:when test="contains(' x y width height ', concat(' ', normalize-space(.), ' '))" />
      <xsl:when test="($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object][not(variables/variable/@name = normalize-space(current()))]">a number not all it can meet have</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="other" mode="operation">
    <xsl:variable name="part" select="normalize-space(.)" />
    <xsl:variable name="rule" select="ancestor::collision[last()]" />
    <xsl:text>other.</xsl:text>
    <xsl:choose>
      <xsl:when test="$part = 'x' or $part = 'y'"><xsl:value-of select="concat('position.', $part)" /></xsl:when>
      <xsl:when test="$part = 'width'">size.x</xsl:when>
      <xsl:when test="$part = 'height'">size.y</xsl:when>
      <xsl:otherwise><xsl:for-each select="(($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object]/variables/variable[@name = $part])[1]"><xsl:call-template name="member-name" /></xsl:for-each></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- <others>x</others>: of the other one it is done to -->
  <xsl:template match="others" mode="knows"><xsl:if test="not(ancestor::*[@who = 'others'][count(.. | $picking) = count($picking)]) or not(contains(' x y width height velocity.x velocity.y ', concat(' ', normalize-space(.), ' ')))">where nothing is done to the others</xsl:if></xsl:template>
  <xsl:template match="others" mode="operation">
    <xsl:text>other</xsl:text><xsl:call-template name="whose-part"><xsl:with-param name="part" select="normalize-space(.)" /></xsl:call-template>
  </xsl:template>

  <!-- (builder.y - tyre.y > 20 ? 1.0f : 0.0f) -->
  <xsl:template match="compare | compare/value | compare/above | compare/below | compare/atleast | compare/atmost | compare/equal | compare/unequal" mode="knows" />
  <xsl:template match="compare" mode="operation">
    <xsl:param name="self" />
    <xsl:text>(</xsl:text>
    <xsl:for-each select="*[not(self::value)]">
      <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
      <xsl:apply-templates select="../value" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="1" /></xsl:apply-templates>
      <xsl:choose>
        <xsl:when test="self::above"> &gt; </xsl:when><xsl:when test="self::below"> &lt; </xsl:when><xsl:when test="self::atleast"> &gt;= </xsl:when>
        <xsl:when test="self::atmost"> &lt;= </xsl:when><xsl:when test="self::equal"> == </xsl:when><xsl:otherwise> != </xsl:otherwise>
      </xsl:choose>
      <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="1" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:text> ? 1.0f : 0.0f)</xsl:text>
  </xsl:template>

  <!-- std::min(6, player.lives + 1), and of what is no count std::min<float> -->
  <xsl:template match="smallest | largest | smallest/value | largest/value" mode="knows" />
  <xsl:template match="smallest | largest" mode="operation">
    <xsl:param name="self" />
    <xsl:variable name="whole"><xsl:apply-templates select="ancestor::*[self::inc or self::dec or self::set or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal][1]" mode="whole" /></xsl:variable>
    <xsl:choose><xsl:when test="self::smallest">std::min</xsl:when><xsl:otherwise>std::max</xsl:otherwise></xsl:choose>
    <xsl:if test="$whole = ''">&lt;float&gt;</xsl:if>
    <xsl:text>(</xsl:text><xsl:if test="value[3]">{ </xsl:if>
    <xsl:for-each select="value"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:for-each>
    <xsl:if test="value[3]"> }</xsl:if><xsl:text>)</xsl:text>
  </xsl:template>

  <!-- std::clamp(speed, -most, most) -->
  <xsl:template match="clamp | clamp/value | clamp/atleast | clamp/atmost" mode="knows" />
  <xsl:template match="clamp" mode="operation">
    <xsl:param name="self" />
    <xsl:text>std::clamp(</xsl:text><xsl:apply-templates select="value" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
    <xsl:text>, </xsl:text><xsl:apply-templates select="atleast" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
    <xsl:text>, </xsl:text><xsl:apply-templates select="atmost" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <!-- <right><offset>40</offset></right>: that side of it on the window's, or so
       far in -->
  <xsl:template match="position/*/*[self::left or self::right or self::top or self::bottom]" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:choose>
      <xsl:when test="self::left or self::top">
        <xsl:choose>
          <xsl:when test="offset"><xsl:apply-templates select="offset" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise>
        <xsl:choose><xsl:when test="self::right">windowWidth - </xsl:when><xsl:otherwise>windowHeight - </xsl:otherwise></xsl:choose>
        <xsl:choose>
          <xsl:when test="$self[columns | rows]"><xsl:text>(</xsl:text><xsl:apply-templates select="$self" mode="extent"><xsl:with-param name="axis" select="name(..)" /></xsl:apply-templates><xsl:text>)</xsl:text></xsl:when>
          <xsl:otherwise><xsl:apply-templates select="$self" mode="field" /><xsl:value-of select="concat('.size.', name(..))" /></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="offset"><xsl:text> - </xsl:text><xsl:apply-templates select="offset" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="2" /></xsl:apply-templates></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- <centered />: its middle on the window's, or off it by an <offset>;
       <centered>margin</centered>: on that -->
  <xsl:template match="position/x/centered | position/y/centered | centered/offset" mode="knows" />
  <xsl:template match="centered[offset][*[not(self::offset)] or text()[normalize-space(.) != '']]" mode="knows" priority="1">on a value and off it</xsl:template>
  <xsl:template match="centered" mode="middle">
    <xsl:param name="self" select="/.." />
    <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="1" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="centered" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:variable name="on" select="not(offset) and (* or normalize-space(.) != '')" />
    <xsl:choose>
      <xsl:when test="$on"><xsl:apply-templates select="." mode="middle"><xsl:with-param name="self" select="$self" /></xsl:apply-templates> - </xsl:when>
      <xsl:when test="parent::x">(windowWidth - </xsl:when>
      <xsl:otherwise>(windowHeight - </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$on and $self[columns | rows]">(</xsl:if>
    <xsl:choose>
      <xsl:when test="$self[columns | rows]"><xsl:apply-templates select="$self" mode="extent"><xsl:with-param name="axis" select="name(..)" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$self" mode="field" /><xsl:value-of select="concat('.size.', name(..))" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="not($on) or $self[columns | rows]">)</xsl:if>
    <xsl:text> / 2</xsl:text>
    <xsl:choose>
      <xsl:when test="offset[not(*)] &lt; 0"><xsl:value-of select="concat(' - ', -offset)" /></xsl:when>
      <xsl:when test="offset"><xsl:text> + </xsl:text><xsl:apply-templates select="offset" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="1" /></xsl:apply-templates></xsl:when>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
