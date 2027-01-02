<?xml version="1.0" encoding="UTF-8"?>
<!-- scenes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <scenes>, laid together (../../words/scenes.xsl): what is another in each is a
     row of a table, and the game knows which is played. Entering one starts what
     every scene has again; so far that is said of the scenes that are gone through
     in one direction only, for the engine keeps one that is come back to as it was
     left. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="scenes" select="$states/scenes[@one]" />
  <xsl:key name="scene-number" match="scene/variables/variable" use="@name" />

  <xsl:template match="state/scenes" mode="knows">
    <xsl:choose>
      <xsl:when test="@apart">where not all have the same <xsl:value-of select="@apart" /></xsl:when>
      <xsl:when test="count($scenes) &gt; 1">of more than one state</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="scenes/@one | scenes/@many | scenes/scene | scene/@name | scene/ways | scene/variables | scene/conditions | conditions/@like | condition/@name
      | objects//*/@only | objects/*/@in[. = 'scenes'] | ways/way | way/@name | way/@scene | objects//*/@looks" mode="knows" />
  <xsl:template match="scene/variables/variable" mode="knows">
    <xsl:choose>
      <xsl:when test=".//random">a scene's number drawn at &lt;random&gt;</xsl:when>
      <xsl:when test="descendant-or-self::*[not(*)][string(number(.)) = 'NaN' and (contains(., '.') or key('scene-number', normalize-space(.)))]">a scene's number that hangs on another</xsl:when>
      <xsl:when test="$objects/variables/variable/@name = @name or /game/variables/variable/@name = @name">a scene's number of a name something else has</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- where a way or a name leads: a scene's place among them, from 1 -->
  <xsl:template match="scene" mode="place-of"><xsl:value-of select="count(preceding-sibling::scene) + 1" /></xsl:template>
  <!-- ways that lead to the next one, whichever scene it is -->
  <xsl:variable name="onward" select="$scenes/scene/ways/way[@scene = ../../following-sibling::scene[1]/@name]" />
  <!-- the last's, back to itself: entering the scene that is played does nothing -->
  <xsl:variable name="stays" select="$scenes/scene[last()][preceding-sibling::scene]/ways/way[@scene = ../../@name]" />
  <!-- and those that lead to the one before -->
  <xsl:variable name="backward" select="$scenes/scene/ways/way[@scene = ../../preceding-sibling::scene[1]/@name]" />
  <xsl:template match="enter[@way or @scene] | enter/@way | enter/@scene | enter/@numbered | enter/number | reset/@numbered | reset/number" mode="knows" />
  <!-- a scene started again and then entered: entering starts it -->
  <xsl:variable name="entered-next" select="//reset[@way = following-sibling::enter[1]/@way or @scene = following-sibling::enter[1]/@scene or @numbered = following-sibling::enter[1]/@numbered]" />
  <!-- enterRoomNumber(first.room); -->
  <xsl:template match="enter[@numbered]" mode="knows" priority="3"><xsl:if test="not($scenes/@rooms or preceding-sibling::reset[1]/@numbered = @numbered)">of one that may have been there before</xsl:if></xsl:template>
  <xsl:template match="reset[@numbered]" mode="knows" priority="3"><xsl:if test="$scenes/@rooms or not(following-sibling::enter[1]/@numbered = @numbered)">of one that is not entered with it</xsl:if></xsl:template>
  <xsl:template match="reset[@numbered]" mode="statement" priority="3" />
  <xsl:template match="enter[@numbered]" mode="entered" priority="3">
    <xsl:text>enter</xsl:text><xsl:apply-templates select="$scenes" mode="scene-title" /><xsl:text>Number(</xsl:text><xsl:apply-templates select="number" mode="value" /><xsl:text>)</xsl:text><xsl:if test="not(otherwise)">;</xsl:if>
  </xsl:template>
  <xsl:template match="enter[@numbered]/otherwise" mode="knows" priority="1" />
  <xsl:template match="enter[@numbered][otherwise]" mode="statement" priority="4">
    <xsl:text>if (!</xsl:text><xsl:apply-templates select="." mode="entered" /><xsl:text>) {</xsl:text><xsl:for-each select="otherwise/*"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="statement" /></xsl:for-each><xsl:text> }</xsl:text>
  </xsl:template>
  <xsl:template name="enter-by-number">
    <xsl:if test="//enter[@numbered]">
      <xsl:variable name="enter">enter<xsl:apply-templates select="$scenes" mode="scene-title" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The first of the ', $scenes/@many, ' is 1. Says whether there is one of that number.&#10;&#9;bool Game::', $enter, 'Number(float number)&#10;&#9;{&#10;&#9;&#9;const int which = static_cast&lt;int&gt;(std::round(number));&#10;&#9;&#9;if (which &lt; 1 || which &gt; ', count($scenes/scene), ') { return false; }&#10;&#9;&#9;', $enter, '(which);&#10;&#9;&#9;return true;&#10;&#9;}&#10;')" />
    </xsl:if>
  </xsl:template>
  <xsl:template match="enter" mode="knows" priority="1">
    <!-- a rule of a scene's, or one of a thing in every scene -->
    <xsl:variable name="from" select="ancestor::scene/@name" />
    <xsl:variable name="ways" select="$scenes/scene[not($from) or @name = $from or conditions/@like = $from]/ways/way[@name = current()/@way]" />
    <xsl:choose>
      <xsl:when test="@way and not($ways)">by no way</xsl:when>
      <xsl:when test="@scene and not($scenes/scene/@name = @scene)">of no scene</xsl:when>
      <!-- where it leads is in the table of the scenes -->
      <xsl:when test="key('scene-number', concat('way-', @way)) and (preceding-sibling::reset[1]/@way = @way or preceding-sibling::reset[1]/@scene = @scene)" />
      <xsl:when test="@scene and preceding-sibling::reset[1]/@scene = @scene" />
      <xsl:when test="@way and preceding-sibling::reset[1]/@way = @way and not($ways[count(. | $backward) != count($backward)])" />
      <xsl:when test="@way and $ways[count(. | $stays) != count($stays) or not($stays)][not(@scene = ../../following-sibling::scene/@name)] or @scene and not(ancestor::scene/following-sibling::scene/@name = @scene)">of one that was there before</xsl:when>
      <xsl:when test="$ways[count(. | $onward | $stays) != count($onward | $stays)]">that skips some</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- which scenes have that way, as a test; nothing where all have, of those this can
       be run in -->
  <xsl:template match="enter" mode="there">
    <xsl:variable name="from" select="ancestor::scene/@name" />
    <xsl:variable name="its" select="$scenes/scene[ways/way/@name = current()/@way]" />
    <xsl:if test="@way and $scenes/scene[not($from) or @name = $from or conditions/@like = $from][count(. | $its) != count($its)]">
      <xsl:variable name="where"><xsl:call-template name="where"><xsl:with-param name="its" select="$its" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="substring($where, 1 + starts-with($where, '('), string-length($where) - 2 * starts-with($where, '('))" />
    </xsl:if>
  </xsl:template>
  <xsl:template match="enter/otherwise" mode="knows">
    <xsl:variable name="there"><xsl:apply-templates select=".." mode="there" /></xsl:variable>
    <xsl:if test="$there = ''">where there is always one to enter</xsl:if>
  </xsl:template>
  <xsl:template match="enter[@numbered or contains(' next previous scene-next scene-previous ', concat(' ', @way, ' '))][not(otherwise)][following-sibling::*[not(self::otherwise)]]" mode="knows" priority="4">
    <xsl:variable name="there"><xsl:apply-templates select="." mode="there" /></xsl:variable>
    <xsl:if test="$there != '' or @numbered">that may not be there, with more after it</xsl:if>
  </xsl:template>
  <!-- if (caveNow <= 2) { enterCave(caveNow + 1); } else { ... } -->
  <xsl:template match="enter" mode="statement" priority="2">
    <xsl:variable name="there"><xsl:apply-templates select="." mode="there" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$there = ''"><xsl:apply-templates select="." mode="entered" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('if (', $there, ') { ')" /><xsl:apply-templates select="." mode="entered" /><xsl:text> }</xsl:text>
        <xsl:if test="otherwise"><xsl:text> else {</xsl:text><xsl:for-each select="otherwise/*"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="statement" /></xsl:for-each><xsl:text> }</xsl:text></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="enter" mode="entered">
    <xsl:variable name="in-table" select="boolean(key('scene-number', concat('way-', @way)))" />
    <xsl:variable name="to-the-last" select="@way = $stays/@name and not($in-table)" />
    <xsl:if test="$to-the-last"><xsl:text>if (</xsl:text><xsl:apply-templates select="$scenes" mode="scene-now" /><xsl:value-of select="concat(' &lt; ', count($scenes/scene), ') { ')" /></xsl:if>
    <xsl:text>enter</xsl:text><xsl:apply-templates select="$scenes" mode="scene-title" /><xsl:text>(</xsl:text>
    <xsl:choose>
      <xsl:when test="$in-table"><xsl:call-template name="number-of-the-scene"><xsl:with-param name="name" select="concat('way-', @way)" /></xsl:call-template></xsl:when>
      <xsl:when test="@way = $backward/@name"><xsl:apply-templates select="$scenes" mode="scene-now" /> - 1</xsl:when>
      <xsl:when test="@way"><xsl:apply-templates select="$scenes" mode="scene-now" /> + 1</xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$scenes/scene[@name = current()/@scene]" mode="place-of" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text><xsl:if test="$to-the-last"> }</xsl:if>
  </xsl:template>

  <!-- enterWave, or startHive where there is no other to enter -->
  <xsl:template match="scenes" mode="scene-enter"><xsl:choose><xsl:when test="scene[2]">enter</xsl:when><xsl:otherwise>start</xsl:otherwise></xsl:choose><xsl:apply-templates select="." mode="scene-title" /></xsl:template>
  <!-- Wave, waves, wave(), waveNow -->
  <xsl:template match="scenes" mode="scene-title"><xsl:call-template name="capital"><xsl:with-param name="name" select="@one" /></xsl:call-template></xsl:template>
  <xsl:template match="scenes" mode="scene-type"><xsl:call-template name="free-name"><xsl:with-param name="name"><xsl:apply-templates select="." mode="scene-title" /></xsl:with-param></xsl:call-template></xsl:template>
  <xsl:template match="scenes" mode="scene-one"><xsl:call-template name="cpp-name"><xsl:with-param name="name" select="@one" /></xsl:call-template></xsl:template>
  <xsl:template match="scenes" mode="scene-all"><xsl:call-template name="cpp-name"><xsl:with-param name="name" select="@many" /></xsl:call-template></xsl:template>
  <xsl:template match="scenes" mode="scene-now"><xsl:call-template name="camel"><xsl:with-param name="name" select="@one" /></xsl:call-template>Now</xsl:template>

  <!-- <scene /> in a value: waveNow -->
  <xsl:template match="scene[not(parent::scenes)]" mode="knows"><xsl:if test="not($scenes)">where there are none</xsl:if></xsl:template>
  <xsl:template match="scene" mode="operation">
    <xsl:variable name="whole"><xsl:if test="ancestor::text">yes</xsl:if><xsl:apply-templates select="ancestor::*[self::inc or self::dec or self::set or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal][1]" mode="whole" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="not($scenes/scene[2])">1</xsl:when>
      <xsl:when test="$whole != ''"><xsl:apply-templates select="$scenes" mode="scene-now" /></xsl:when>
      <xsl:otherwise><xsl:text>static_cast&lt;float&gt;(</xsl:text><xsl:apply-templates select="$scenes" mode="scene-now" /><xsl:text>)</xsl:text></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- wave().pace -->
  <xsl:template name="number-of-the-scene">
    <xsl:param name="name" />
    <xsl:apply-templates select="$scenes" mode="scene-one" /><xsl:text>().</xsl:text>
    <xsl:for-each select="key('scene-number', $name)[1]"><xsl:call-template name="member-name" /></xsl:for-each>
  </xsl:template>

  <!-- a value said before a verb's own parts: <chase>pace<near> -->
  <xsl:key name="lead" match="*[*][text()[normalize-space(.) != '']]" use="normalize-space(text()[normalize-space(.) != ''][1])" />
  <!-- "yes" where a scene's number only counts: whole in every scene, read only
       by words, tests and changes of what counts too -->
  <xsl:template name="scene-count">
    <xsl:param name="name" />
    <xsl:param name="asked" select="/.." />
    <xsl:variable name="all" select="key('scene-number', $name)" />
    <xsl:variable name="read" select="key('leaf', $name)" />
    <xsl:choose>
      <xsl:when test="count($all | $asked) = count($asked)">yes</xsl:when>
      <xsl:when test="key('lead', $name)" />
      <xsl:when test="$all[* or contains(., '.') or string(number(.)) = 'NaN']
          or $read[not(self::number[parent::text] or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::inc or self::dec or self::set or self::value[ancestor::*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal][1][not(.//*[not(self::smallest or self::largest or self::add or self::subtract or self::multiply or self::value)])]])]" />
      <xsl:otherwise>
        <xsl:variable name="broken">
          <xsl:for-each select="$read[self::inc or self::dec or self::set]">
            <xsl:variable name="other">
              <xsl:choose>
                <xsl:when test="contains(@variable, '.')"><xsl:call-template name="count-named"><xsl:with-param name="name" select="@variable" /><xsl:with-param name="asked" select="$asked | $all" /></xsl:call-template></xsl:when>
                <xsl:otherwise><xsl:apply-templates select="(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable[@name = current()/@variable])[1]" mode="is-count"><xsl:with-param name="asked" select="$asked | $all" /></xsl:apply-templates></xsl:otherwise>
              </xsl:choose>
            </xsl:variable>
            <xsl:if test="$other = ''">no</xsl:if>
          </xsl:for-each>
          <xsl:for-each select="$read/ancestor-or-self::*[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal][1]/..">
            <xsl:variable name="other"><xsl:apply-templates select="(($kinds | $kinds/member | $outer-groups)[@name = current()/@object or @class = current()/@class] | ancestor::*[self::object or self::group][1][not(current()/@object or current()/@class)])/descendant-or-self::*/ancestor-or-self::*/variables/variable[@name = current()/@variable][1]" mode="is-count"><xsl:with-param name="asked" select="$asked | $all" /></xsl:apply-templates></xsl:variable>
            <xsl:if test="$other = ''">no</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:if test="$broken = ''">yes</xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- a scene's picture of a thing: raiders, or raidersPicture where a number has the name -->
  <xsl:template name="scene-look-name">
    <xsl:param name="name" />
    <xsl:call-template name="camel"><xsl:with-param name="name"><xsl:value-of select="$name" /><xsl:if test="key('scene-number', $name)"> picture</xsl:if></xsl:with-param></xsl:call-template>
  </xsl:template>

  <!-- struct Wave and the table of them -->
  <xsl:template name="scene-types">
    <xsl:for-each select="$scenes">
      <xsl:variable name="numbers" select="scene/variables/variable[generate-id() = generate-id(key('scene-number', @name)[1])]" />
      <xsl:variable name="looks" select="scene[1]/look" />
      <xsl:if test="$numbers or $looks">
        <xsl:value-of select="concat('&#10;&#9;// What is another in each ', @one, '.&#10;&#9;struct ')" /><xsl:apply-templates select="." mode="scene-type" /><xsl:text>&#10;&#9;{&#10;</xsl:text>
        <xsl:for-each select="$numbers">
          <xsl:variable name="count"><xsl:call-template name="scene-count"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
          <xsl:text>&#9;&#9;</xsl:text><xsl:choose><xsl:when test="$count != ''">int </xsl:when><xsl:otherwise>float </xsl:otherwise></xsl:choose>
          <xsl:call-template name="member-name" /><xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="$looks"><xsl:text>&#9;&#9;const Picture* </xsl:text><xsl:call-template name="scene-look-name"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>;&#10;</xsl:text></xsl:for-each>
        <xsl:text>&#9;};&#10;&#9;</xsl:text><xsl:choose><xsl:when test="$looks">inline const</xsl:when><xsl:otherwise>constexpr</xsl:otherwise></xsl:choose><xsl:text> std::array&lt;</xsl:text><xsl:apply-templates select="." mode="scene-type" /><xsl:value-of select="concat(', ', count(scene), '&gt; ')" /><xsl:apply-templates select="." mode="scene-all" /><xsl:text>{ {&#10;</xsl:text>
        <xsl:for-each select="scene">
          <xsl:variable name="scene" select="." />
          <xsl:text>&#9;&#9;{ </xsl:text>
          <xsl:for-each select="$numbers">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:variable name="its" select="$scene/variables/variable[@name = current()/@name]" />
            <xsl:apply-templates select="$its" mode="value" /><xsl:if test="not($its)">0</xsl:if>
          </xsl:for-each>
          <xsl:for-each select="$looks">
            <xsl:if test="position() &gt; 1 or $numbers">, </xsl:if>
            <xsl:text>&amp;</xsl:text><xsl:apply-templates select="$scene/look[@name = current()/@name]/bitmap" mode="called" />
          </xsl:for-each>
          <xsl:text> },</xsl:text>
          <xsl:if test="translate(@name, '0123456789', '') != $scenes/@one"><xsl:value-of select="concat(' // ', @name)" /></xsl:if>
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;} };&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="scene-names">
    <xsl:for-each select="$scenes">
      <xsl:if test="scene/variables/variable or scene/look"><xsl:text>&#9;&#9;const </xsl:text><xsl:apply-templates select="." mode="scene-type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="scene-one" /><xsl:text>() const { return </xsl:text><xsl:apply-templates select="." mode="scene-all" /><xsl:text>.at(static_cast&lt;std::size_t&gt;(</xsl:text><xsl:apply-templates select="." mode="scene-now" /><xsl:text> - 1)); }&#10;</xsl:text></xsl:if>
      <xsl:text>&#9;&#9;void </xsl:text><xsl:apply-templates select="." mode="scene-enter" /><xsl:text>(</xsl:text><xsl:if test="scene[2]">int number</xsl:if><xsl:text>);&#10;</xsl:text>
      <xsl:if test="//enter[@numbered]"><xsl:text>&#9;&#9;bool enter</xsl:text><xsl:apply-templates select="." mode="scene-title" /><xsl:text>Number(float number);&#10;</xsl:text></xsl:if>
      <xsl:for-each select="$rooms-of-maps"><xsl:text>&#9;&#9;const Map&amp; </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text> const { return </xsl:text><xsl:apply-templates select="." mode="of-rooms" /><xsl:text>.at(static_cast&lt;std::size_t&gt;(</xsl:text><xsl:apply-templates select="$scenes" mode="scene-now" /><xsl:text> - 1)); }&#10;</xsl:text></xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="scene-fields">
    <xsl:for-each select="$scenes[scene[2]]"><xsl:text>&#9;&#9;int </xsl:text><xsl:apply-templates select="." mode="scene-now" /><xsl:value-of select="concat(' = 1; // of the ', @many, ', counted from 1&#10;')" /></xsl:for-each>
    <xsl:call-template name="room-fields" />
    <xsl:for-each select="$scene-timers"><xsl:text>&#9;&#9;float </xsl:text><xsl:apply-templates select="." mode="clock" /><xsl:text> = 0;&#10;</xsl:text></xsl:for-each>
  </xsl:template>

  <!-- A scene's timers: waveLaunchTimer, one for all that have one of that name,
       or that place among its own. It is whole as the scene is entered. -->
  <xsl:key name="scene-timer" match="scene/timers/timer" use="concat(@name, ' ', (count(preceding-sibling::timer) + 1) * not(@name))" />
  <xsl:variable name="scene-timers" select="$scenes/scene/timers/timer[generate-id() = generate-id(key('scene-timer', concat(@name, ' ', (count(preceding-sibling::timer) + 1) * not(@name)))[1])]" />
  <xsl:template match="scene/timers | scene/timers/timer" mode="knows" priority="1">
    <xsl:if test="@sprite">of a look, in a scene</xsl:if>
  </xsl:template>
  <xsl:template match="scene/timers/timer" mode="clock">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($scenes/@one, ' ', @name)" /></xsl:call-template>
    <xsl:text>Timer</xsl:text>
    <xsl:if test="not(@name) and $scenes/scene/timers/timer[2]"><xsl:value-of select="count(preceding-sibling::timer) + 1" /></xsl:if>
  </xsl:template>
  <xsl:template match="timer" mode="scenes-alike">
    <xsl:param name="part" select="'all'" />
    <xsl:variable name="key" select="concat(@name, ' ', (count(preceding-sibling::timer) + 1) * not(@name))" />
    <xsl:variable name="own"><xsl:apply-templates select="self::*[$part = 'all'] | (after | every)[$part != 'all']" mode="said" /></xsl:variable>
    <xsl:for-each select="key('scene-timer', $key)">
      <xsl:variable name="other"><xsl:apply-templates select="self::*[$part = 'all'] | (after | every)[$part != 'all']" mode="said" /></xsl:variable>
      <xsl:if test="string($other) = string($own)"><xsl:value-of select="concat(' ', generate-id(../..), ' ')" /></xsl:if>
    </xsl:for-each>
  </xsl:template>
  <!-- if (waveNow <= 2) { }, for each way that timer is said -->
  <xsl:template match="timer" mode="in-scenes">
    <xsl:param name="indent" />
    <xsl:param name="part" select="'all'" />
    <xsl:for-each select="key('scene-timer', concat(@name, ' ', (count(preceding-sibling::timer) + 1) * not(@name)))">
      <xsl:variable name="alike"><xsl:apply-templates select="." mode="scenes-alike"><xsl:with-param name="part" select="$part" /></xsl:apply-templates></xsl:variable>
      <xsl:if test="starts-with($alike, concat(' ', generate-id(../..), ' '))">
        <xsl:variable name="there"><xsl:call-template name="where"><xsl:with-param name="its" select="$scenes/scene[contains($alike, concat(' ', generate-id(), ' '))]" /></xsl:call-template></xsl:variable>
        <xsl:variable name="where" select="substring($there, 1 + starts-with($there, '('), string-length($there) - 2 * starts-with($there, '('))" />
        <xsl:variable name="inner" select="concat($indent, substring('&#9;', 1, $where != ''))" />
        <xsl:choose>
          <xsl:when test="$part = 'all'">
            <xsl:if test="$where != ''"><xsl:value-of select="concat($indent, 'if (', $where, ')&#10;', $indent, '{&#10;')" /></xsl:if>
            <xsl:apply-templates select="." mode="run"><xsl:with-param name="indent" select="$inner" /></xsl:apply-templates>
            <xsl:if test="$where != ''"><xsl:value-of select="concat($indent, '}&#10;')" /></xsl:if>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="$indent" /><xsl:if test="$where != ''"><xsl:value-of select="concat('if (', $where, ') { ')" /></xsl:if>
            <xsl:apply-templates select="." mode="set-off" /><xsl:if test="$where != ''"> }</xsl:if><xsl:text>&#10;</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="@* | node()" mode="said" />
  <xsl:template match="text()" mode="said"><xsl:value-of select="normalize-space(.)" /></xsl:template>
  <xsl:template match="*" mode="said"><xsl:value-of select="concat('&lt;', name())" /><xsl:for-each select="@*"><xsl:value-of select="concat(' ', name(), '=', .)" /></xsl:for-each><xsl:text>&gt;</xsl:text><xsl:apply-templates mode="said" /><xsl:text>&lt;/&gt;</xsl:text></xsl:template>

  <!-- what every scene has, and starts as it is entered -->
  <xsl:template name="scene-functions">
    <xsl:call-template name="room-functions" />
    <xsl:for-each select="$scenes[not(@rooms)]">
      <xsl:choose>
        <xsl:when test="scene[2]"><xsl:value-of select="concat('&#10;&#9;// What every ', @one, ' has, as it starts in that one.&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#10;&#9;// The ', @one, ', as it starts.&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#9;void Game::</xsl:text><xsl:apply-templates select="." mode="scene-enter" /><xsl:text>(</xsl:text><xsl:if test="scene[2]">int number</xsl:if><xsl:text>)&#10;&#9;{&#10;</xsl:text><xsl:call-template name="undo-forgotten"><xsl:with-param name="entering" select="true()" /></xsl:call-template>
      <xsl:if test="scene[2]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="scene-now" /><xsl:text> = number;&#10;</xsl:text></xsl:if>
      <xsl:call-template name="particles-gone" />
      <xsl:call-template name="lay-again" />
      <xsl:call-template name="beginnings-again"><xsl:with-param name="of" select="$beginnings[ancestor::scene]" /></xsl:call-template>
      <xsl:if test="scene/conditions[count(. | $begun) = count($begun)]"><xsl:text>&#9;&#9;</xsl:text><xsl:call-template name="new-name" /><xsl:text> = true;&#10;</xsl:text></xsl:if>
      <xsl:apply-templates select="$scene-timers" mode="in-scenes"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="part" select="'wait'" /></xsl:apply-templates>
      <xsl:apply-templates select="($again | $groups-again)[ancestor-or-self::*/@in]" mode="new-game" />
      <xsl:for-each select="$rooms-of-maps"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="start" /></xsl:for-each>
      <xsl:for-each select="$cleared[ancestor-or-self::*/@in]"><xsl:text>&#9;&#9;despawn</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="enter-by-number" />
  </xsl:template>

  <!-- the scenes with these conditions, or with a timer that says the same, as a
       test: nothing when all have -->
  <xsl:template match="scene/conditions" mode="where"><xsl:call-template name="where"><xsl:with-param name="its" select="$scenes/scene[count(. | current()/..) = 1 or conditions/@like = current()/../@name]" /></xsl:call-template></xsl:template>
  <xsl:template name="where">
    <xsl:param name="its" />
    <xsl:variable name="now"><xsl:apply-templates select="$scenes" mode="scene-now" /></xsl:variable>
    <xsl:variable name="all" select="count($scenes/scene)" />
    <xsl:variable name="first" select="count($its[1]/preceding-sibling::scene) + 1" />
    <xsl:variable name="last" select="count($its[last()]/preceding-sibling::scene) + 1" />
    <xsl:choose>
      <xsl:when test="count($its) = $all" />
      <xsl:when test="$first = $last"><xsl:value-of select="concat($now, ' == ', $first)" /></xsl:when>
      <xsl:when test="$last - $first + 1 = count($its) and $first = 1"><xsl:value-of select="concat($now, ' &lt;= ', $last)" /></xsl:when>
      <xsl:when test="$last - $first + 1 = count($its) and $last = $all"><xsl:value-of select="concat($now, ' &gt;= ', $first)" /></xsl:when>
      <xsl:when test="count($its) = $all - 1">
        <xsl:value-of select="concat($now, ' != ')" /><xsl:for-each select="$scenes/scene[count(. | $its) != count($its)]"><xsl:value-of select="count(preceding-sibling::scene) + 1" /></xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>(</xsl:text>
        <xsl:for-each select="$its"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat($now, ' == ')" /><xsl:apply-templates select="." mode="place-of" /></xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
