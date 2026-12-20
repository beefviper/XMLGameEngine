<?xml version="1.0" encoding="UTF-8"?>
<!-- scenes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 25, 2026 -->

<!-- The scenes of the played state (kinds.xsl) are a table: a struct of
     their numbers, Wave, and a row of them each, waves, the first first.
     The game keeps which it is at (waveAt) and reads the numbers of that
     one (wave().pace). Starting one starts the things it takes anew; its
     tests run when none of the state's own holds, and scenes whose tests
     are written the same share them. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:variable name="scene-word"><xsl:call-template name="scene-word" /></xsl:variable>
  <!-- Wave, waves, waveAt, startWave -->
  <xsl:variable name="scene-type"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$scene-word" /></xsl:call-template></xsl:variable>
  <xsl:variable name="scene-list"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($scene-word, 's')" /></xsl:call-template></xsl:variable>
  <xsl:variable name="scene-at"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($scene-word, ' at')" /></xsl:call-template></xsl:variable>
  <xsl:variable name="scene-one"><xsl:call-template name="camel"><xsl:with-param name="name" select="$scene-word" /></xsl:call-template></xsl:variable>
  <xsl:variable name="scene-time"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($scene-word, ' time')" /></xsl:call-template></xsl:variable>
  <xsl:variable name="scene-start" select="concat('start', $scene-type)" />

  <!-- One scene with nothing of its own to say is no table at all. -->
  <xsl:variable name="scene-table-text"><xsl:if test="count($scenes) = 1"><xsl:call-template name="scene-table" /></xsl:if></xsl:variable>
  <xsl:variable name="scene-start-text"><xsl:if test="count($scenes) = 1"><xsl:call-template name="scene-start-function" /></xsl:if></xsl:variable>
  <xsl:variable name="bare-scene" select="count($scenes) = 1 and contains($scene-table-text, concat('struct ', $scene-type, '&#10;&#9;{&#10;&#9;};')) and substring-after($scene-start-text, concat($scene-at, ' = at;&#10;')) = '&#9;}&#10;'" />
  <xsl:variable name="tabled-scenes" select="$scenes[not($bare-scene)]" />

  <!-- struct Wave { ... }; and the table of them. -->
  <xsl:template name="scene-table">
    <xsl:value-of select="concat('&#10;&#9;// A ', $scene-word, ': its ')" />
    <xsl:if test="$scene-numbers">numbers</xsl:if>
    <xsl:for-each select="$looked-squads | $sped-squads">
      <xsl:value-of select="concat(', the ', @name, $quote, substring('s', 1, number(substring(@name, string-length(@name)) != 's')), ' ')" />
      <xsl:variable name="looked" select="count(. | $looked-squads) = count($looked-squads)" />
      <xsl:variable name="sped" select="count(. | $sped-squads) = count($sped-squads)" />
      <xsl:if test="$looked">look</xsl:if>
      <xsl:if test="$looked and $sped"> and </xsl:if>
      <xsl:if test="$sped">way</xsl:if>
    </xsl:for-each>
    <xsl:for-each select="$scene-looked">
      <xsl:value-of select="concat(', the ', @name, $quote, 's look')" />
    </xsl:for-each>
    <xsl:for-each select="$courses">
      <xsl:value-of select="concat(', its ', @name, $quote, 's walls')" />
    </xsl:for-each>
    <xsl:for-each select="$grounds">
      <xsl:value-of select="concat(', its ', @name, $quote, 's corners')" />
    </xsl:for-each>
    <xsl:for-each select="$scene-placed">
      <xsl:value-of select="concat(', its ', @name, $quote, 's place')" />
    </xsl:for-each>
    <xsl:for-each select="$scene-lists">
      <xsl:value-of select="concat(', its ', @name, 's')" />
    </xsl:for-each>
    <xsl:if test="$scene-numbers and $scene-maps"> and </xsl:if>
    <xsl:for-each select="$scene-maps">
      <xsl:if test="position() &gt; 1"> and </xsl:if>
      <xsl:value-of select="concat(@name, &quot;'s rows&quot;)" />
    </xsl:for-each>
    <xsl:value-of select="concat(', a row each in ', $scene-list, ', the first first.&#10;&#9;struct ', $scene-type, '&#10;&#9;{&#10;')" />
    <xsl:for-each select="$scene-numbers">
      <xsl:variable name="whole"><xsl:call-template name="scene-number-whole" /></xsl:variable>
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:choose>
        <xsl:when test="$whole = 'yes'">int </xsl:when>
        <xsl:otherwise>float </xsl:otherwise>
      </xsl:choose>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="squad-scene-fields" />
    <xsl:for-each select="$scene-looked">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="type-name" />
      <xsl:text>::Look </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' look')" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$scene-maps">
      <xsl:text>&#9;&#9;std::vector&lt;std::string&gt; </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="scene-own-fields" />
    <xsl:choose>
      <xsl:when test="$scene-maps or $scene-owns"><xsl:value-of select="concat('&#9;};&#10;&#10;&#9;inline const ', $scene-type, ' ', $scene-list, '[]{&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;};&#10;&#10;&#9;inline constexpr ', $scene-type, ' ', $scene-list, '[]{&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:for-each select="$scenes">
      <xsl:variable name="scene" select="." />
      <xsl:choose>
        <xsl:when test="$scene-owns">
          <xsl:call-template name="scene-own-row"><xsl:with-param name="scene" select="$scene" /></xsl:call-template>
        </xsl:when>
        <xsl:when test="$scene-maps">
          <!-- a scene's rows, each map's as the file draws it -->
          <xsl:text>&#9;&#9;{&#10;</xsl:text>
          <xsl:if test="$scene-numbers">
            <xsl:text>&#9;&#9;&#9;</xsl:text>
            <xsl:for-each select="$scene-numbers">
              <xsl:call-template name="name-or-number"><xsl:with-param name="text"><xsl:call-template name="scene-number"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="named" select="@name" /></xsl:call-template></xsl:with-param></xsl:call-template>
              <xsl:text>, </xsl:text>
            </xsl:for-each>
            <xsl:text>&#10;</xsl:text>
          </xsl:if>
          <xsl:for-each select="$scene-maps">
            <xsl:text>&#9;&#9;&#9;{&#10;</xsl:text>
            <xsl:for-each select="$scene/objects/map[@name = current()/@name]/row">
              <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&quot;', ., '&quot;,&#10;')" />
            </xsl:for-each>
            <xsl:text>&#9;&#9;&#9;},&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>&#9;&#9;},&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>&#9;&#9;{ </xsl:text>
          <xsl:for-each select="$scene-numbers">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:call-template name="name-or-number"><xsl:with-param name="text"><xsl:call-template name="scene-number"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="named" select="@name" /></xsl:call-template></xsl:with-param></xsl:call-template>
          </xsl:for-each>
          <xsl:call-template name="squad-scene-values"><xsl:with-param name="scene" select="$scene" /></xsl:call-template>
          <xsl:for-each select="$scene-looked">
            <xsl:text>, </xsl:text>
            <xsl:call-template name="look-name">
              <xsl:with-param name="object" select="." />
              <xsl:with-param name="look"><xsl:call-template name="scene-look"><xsl:with-param name="piece" select="." /><xsl:with-param name="scene" select="$scene" /></xsl:call-template></xsl:with-param>
            </xsl:call-template>
          </xsl:for-each>
          <xsl:text> },&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&#9;};&#10;</xsl:text>
  </xsl:template>

  <!-- startWave(): which one it is, and what it takes as it starts. -->
  <xsl:template name="scene-start-function">
    <xsl:value-of select="concat('&#10;&#9;// A ', $scene-word, ' starts: the things it takes, anew.&#10;&#9;void ', $class, '::', $scene-start, '(std::size_t at)&#10;&#9;{&#10;&#9;&#9;', $scene-at, ' = at;&#10;')" />
    <xsl:call-template name="scene-timer-starts" />
    <xsl:if test="$scene-once-timers"><xsl:value-of select="concat('&#9;&#9;', $scene-time, ' = 0;&#10;')" /></xsl:if>
    <xsl:for-each select="$taken[count(. | $started) = count($started)]">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$scene-looked">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>.look = </xsl:text>
      <xsl:value-of select="concat($scene-one, '().')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' look')" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$taken-squads | $taken-grids">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$crawlers">
      <xsl:text>&#9;&#9;start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <!-- a scene's own groups: those of the others gone, its own started -->
    <xsl:for-each select="$scene-squads">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>.clear();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$scene-squads">
      <xsl:value-of select="concat('&#9;&#9;switch (', $scene-at, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="$scenes[objects/group[count(. | $scene-squads) = count($scene-squads)]]">
        <xsl:value-of select="concat('&#9;&#9;case ', count(preceding-sibling::scene), ':')" />
        <xsl:for-each select="objects/group[count(. | $scene-squads) = count($scene-squads)]">
          <xsl:text> </xsl:text>
          <xsl:call-template name="start-name" />
          <xsl:text>();</xsl:text>
        </xsl:for-each>
        <xsl:text> break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="$scenes[not(objects/group[count(. | $scene-squads) = count($scene-squads)])]"><xsl:text>&#9;&#9;default: break;&#10;</xsl:text></xsl:if>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="$scene-maps">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="map-start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="scene-own-starts" />
    <!-- words of one scene's own: in play while it is, their timers anew -->
    <xsl:for-each select="$scene-only">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $named, '.inPlay = ', $scene-at, ' == ', count(../../preceding-sibling::scene), ';&#10;')" />
      <xsl:for-each select="timers/timer[after]">
        <xsl:value-of select="concat('&#9;&#9;', $named, '.')" />
        <xsl:call-template name="timer-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="after" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:call-template name="scene-start-conditions" />
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- What the scenes' condition testing nothing with on="start" does
       (the first scene's, which the others are from): as a scene starts. -->
  <xsl:template name="scene-start-conditions">
    <xsl:for-each select="$scenes[1]/conditions/condition[@on = 'start']/*">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:apply-templates select="." mode="do" />
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The scenes' tests, after the state's own (`else` when it has some):
       scenes one after another whose tests are written the same, each run
       of them behind a test of which it is at. -->
  <xsl:template name="scene-tests">
    <xsl:param name="after" />
    <xsl:variable name="written">
      <xsl:for-each select="$scenes">
        <xsl:variable name="every-id"><xsl:call-template name="scene-conditions"><xsl:with-param name="scene" select="." /></xsl:call-template></xsl:variable>
        <!-- (one on="start" runs as the scene starts) -->
        <xsl:variable name="ids">
          <xsl:for-each select="exsl:node-set($every-id)/c">
            <xsl:variable name="id" select="@id" />
            <xsl:if test="not($scenes/conditions/condition[generate-id() = $id]/@on)"><xsl:copy-of select="." /></xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="conditions" select="$scenes/conditions/condition[generate-id() = exsl:node-set($ids)/c/@id]" />
        <scene at="{position() - 1}" ids="{exsl:node-set($ids)/c/@id}">
          <xsl:attribute name="code">
            <xsl:for-each select="exsl:node-set($ids)/c">
              <xsl:variable name="id" select="@id" />
              <xsl:for-each select="$conditions[generate-id() = $id]">
                <xsl:call-template name="state-condition"><xsl:with-param name="before" select="''" /></xsl:call-template>
              </xsl:for-each>
            </xsl:for-each>
          </xsl:attribute>
          <xsl:copy-of select="exsl:node-set($ids)/c" />
        </scene>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="all" select="exsl:node-set($written)/scene" />
    <xsl:variable name="count" select="count($all)" />
    <xsl:if test="$all[@code != ''] and $after">
      <xsl:value-of select="concat('&#9;&#9;// then the ', $scene-word, $quote, 's own&#10;')" />
    </xsl:if>
    <xsl:for-each select="$all[@code != ''][not(preceding-sibling::scene[1]/@code = @code)]">
      <xsl:variable name="from" select="number(@at)" />
      <xsl:variable name="code" select="@code" />
      <!-- where the run of the same ends -->
      <xsl:variable name="ends" select="following-sibling::scene[@code != $code][1]/@at" />
      <xsl:variable name="to">
        <xsl:choose>
          <xsl:when test="$ends"><xsl:value-of select="$ends - 1" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$count - 1" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="test">
        <xsl:choose>
          <xsl:when test="$from = 0 and $to = $count - 1" />
          <xsl:when test="$from = $to"><xsl:value-of select="concat($scene-at, ' == ', $from)" /></xsl:when>
          <xsl:when test="$from = 0"><xsl:value-of select="concat($scene-at, ' &lt; ', $to + 1)" /></xsl:when>
          <xsl:when test="$to = $count - 1"><xsl:value-of select="concat($scene-at, ' &gt;= ', $from)" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($scene-at, ' &gt;= ', $from, ' &amp;&amp; ', $scene-at, ' &lt; ', $to + 1)" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="first-run" select="not(preceding-sibling::scene[@code != ''])" />
      <xsl:for-each select="c">
        <xsl:variable name="id" select="@id" />
        <xsl:variable name="nth" select="position()" />
        <xsl:for-each select="$scenes/conditions/condition[generate-id() = $id]">
          <xsl:if test="$to = $count - 1 and .//enter">
            <xsl:message terminate="yes">windows-cpp-shape cannot write the last scene entering another yet; use windows-engine for this game</xsl:message>
          </xsl:if>
          <xsl:call-template name="state-condition">
            <xsl:with-param name="before">
              <xsl:if test="$after or not($first-run) or $nth &gt; 1">else </xsl:if>
            </xsl:with-param>
            <xsl:with-param name="tests" select="$test" />
          </xsl:call-template>
        </xsl:for-each>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- The scenes' timers: untilLaunch, wound up as a scene starts, by its
       own every, the same in each. -->
  <xsl:template name="scene-timer-starts">
    <xsl:for-each select="$scene-timers">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- Each of the scenes' timers counted down; what it does, scenes one
       after another that do the same sharing it, each run behind a test of
       which it is at. -->
  <xsl:template name="scene-timer-lines">
    <xsl:for-each select="$scene-timers">
      <xsl:variable name="timer" select="." />
      <xsl:variable name="until"><xsl:call-template name="timer-name" /></xsl:variable>
      <xsl:variable name="written">
        <xsl:for-each select="$scenes">
          <xsl:variable name="id"><xsl:call-template name="scene-timer-id"><xsl:with-param name="scene" select="." /><xsl:with-param name="named" select="$timer/@name" /></xsl:call-template></xsl:variable>
          <xsl:variable name="lines">
            <xsl:for-each select="$scenes/timers/timer[generate-id() = $id]/*[not(self::every)]">
              <line><xsl:apply-templates select="." mode="do" /></line>
            </xsl:for-each>
          </xsl:variable>
          <scene at="{position() - 1}">
            <xsl:attribute name="code"><xsl:for-each select="exsl:node-set($lines)/line"><xsl:value-of select="concat(., '|')" /></xsl:for-each></xsl:attribute>
            <xsl:copy-of select="exsl:node-set($lines)/line" />
          </scene>
        </xsl:for-each>
      </xsl:variable>
      <xsl:variable name="all" select="exsl:node-set($written)/scene" />
      <xsl:variable name="runs" select="$all[not(preceding-sibling::scene[1]/@code = @code)]" />
      <xsl:value-of select="concat('&#9;&#9;', $until, ' -= elapsed;&#10;&#9;&#9;while (', $until, ' &lt;= 0)&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="$runs">
        <xsl:variable name="code" select="@code" />
        <xsl:variable name="ends" select="following-sibling::scene[@code != $code][1]/@at" />
        <xsl:choose>
          <xsl:when test="count($runs) = 1">
            <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="line" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
          </xsl:when>
          <xsl:otherwise>
            <xsl:variable name="header">
              <xsl:if test="position() &gt; 1">else </xsl:if>
              <xsl:choose>
                <xsl:when test="position() = last()" />
                <xsl:when test="@at = 0"><xsl:value-of select="concat('if (', $scene-at, ' &lt; ', $ends, ')')" /></xsl:when>
                <xsl:when test="$ends - 1 = @at"><xsl:value-of select="concat('if (', $scene-at, ' == ', @at, ')')" /></xsl:when>
                <xsl:otherwise><xsl:value-of select="concat('if (', $scene-at, ' &gt;= ', @at, ' &amp;&amp; ', $scene-at, ' &lt; ', $ends, ')')" /></xsl:otherwise>
              </xsl:choose>
            </xsl:variable>
            <xsl:call-template name="write-block">
              <xsl:with-param name="header" select="normalize-space($header)" />
              <xsl:with-param name="lines" select="line" />
              <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
            </xsl:call-template>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $until, ' += ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /></xsl:call-template>
      <xsl:text>;&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- The scenes' timers that go off once: each as the scene's time
       passes it, a scene's own and those of the scene it is from= -->
  <xsl:template name="scene-once-lines">
    <xsl:if test="$scene-once-timers">
      <xsl:value-of select="concat('&#9;&#9;const float ', $scene-one, 'Was = ', $scene-time, ';&#10;&#9;&#9;', $scene-time, ' += elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;auto passes = [&amp;](float at) { return ', $scene-one, 'Was &lt; at &amp;&amp; ', $scene-time, ' &gt;= at; };&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;switch (', $scene-at, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="$scenes">
        <xsl:variable name="lines"><xsl:call-template name="scene-once-of"><xsl:with-param name="scene" select="." /></xsl:call-template></xsl:variable>
        <xsl:if test="exsl:node-set($lines)/line">
          <xsl:value-of select="concat('&#9;&#9;case ', position() - 1, ':&#10;')" />
          <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($lines)/line" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
          <xsl:text>&#9;&#9;&#9;break;&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:text>&#9;&#9;default: break;&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="scene-once-of">
    <xsl:param name="scene" />
    <xsl:if test="$scene/@from"><xsl:call-template name="scene-once-of"><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /></xsl:call-template></xsl:if>
    <xsl:for-each select="$scene/timers/timer[count(. | $scene-once-timers) = count($scene-once-timers)]">
      <xsl:variable name="lines">
        <xsl:for-each select="*[not(self::after)]"><line><xsl:apply-templates select="." mode="do" /></line></xsl:for-each>
      </xsl:variable>
      <xsl:call-template name="block-lines">
        <xsl:with-param name="header">
          <xsl:text>if (passes(</xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="after" /></xsl:call-template>
          <xsl:text>))</xsl:text>
        </xsl:with-param>
        <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- A scene's own things in its row (Putt Park's holes): its course's
       walls, where its thing of the first scene is, and its pieces of each
       list, each its own or the one its scene is from='s. -->
  <xsl:template name="scene-own-fields">
    <xsl:call-template name="ground-scene-fields" />
    <xsl:for-each select="$courses">
      <xsl:text>&#9;&#9;std::vector&lt;Wall&gt; </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$scene-placed">
      <xsl:text>&#9;&#9;sf::Vector2f </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' position')" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$scene-lists">
      <xsl:text>&#9;&#9;std::vector&lt;Thing&gt; </xsl:text>
      <xsl:call-template name="scene-list-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="scene-own-row">
    <xsl:param name="scene" />
    <xsl:text>&#9;&#9;{&#10;&#9;&#9;&#9;</xsl:text>
    <xsl:for-each select="$scene-numbers">
      <xsl:call-template name="name-or-number"><xsl:with-param name="text"><xsl:call-template name="scene-number"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="named" select="@name" /></xsl:call-template></xsl:with-param></xsl:call-template>
      <xsl:text>,</xsl:text>
      <xsl:if test="position() != last()"><xsl:text> </xsl:text></xsl:if>
    </xsl:for-each>
    <xsl:text>&#10;</xsl:text>
    <xsl:call-template name="ground-scene-row"><xsl:with-param name="scene" select="$scene" /></xsl:call-template>
    <xsl:for-each select="$courses">
      <xsl:variable name="id"><xsl:call-template name="scene-own-id"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="named" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;&#9;{ // ', @name, '&#10;')" />
      <xsl:for-each select="$scenes/objects/object[generate-id() = $id]/sprite/line">
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;{ { ', normalize-space(from/x), ', ', normalize-space(from/y), ' }, { ', normalize-space(to/x), ', ', normalize-space(to/y), ' } },&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;&#9;&#9;},&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$scene-placed">
      <xsl:variable name="id"><xsl:call-template name="scene-own-id"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="named" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:variable name="place" select="$scenes/objects/object[generate-id() = $id]/position" />
      <xsl:value-of select="concat('&#9;&#9;&#9;{ ', normalize-space($place/x), ', ', normalize-space($place/y), ' }, // ', @name, '&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$scene-lists">
      <xsl:variable name="piece" select="." />
      <xsl:variable name="ones" select="$scene/objects/object[@from = $piece/@name]" />
      <xsl:variable name="named"><xsl:call-template name="scene-list-name" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="not($ones)"><xsl:value-of select="concat('&#9;&#9;&#9;{}, // no ', $named, '&#10;')" /></xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('&#9;&#9;&#9;{ // ', $named, '&#10;')" />
          <xsl:for-each select="$ones">
            <xsl:value-of select="concat('&#9;&#9;&#9;&#9;{ { ', normalize-space(position/x), ', ', normalize-space(position/y), ' }, {}, ')" />
            <xsl:choose>
              <xsl:when test="sprite/rectangle"><xsl:value-of select="concat('{ ', normalize-space(sprite/rectangle/width), ', ', normalize-space(sprite/rectangle/height), ' }')" /></xsl:when>
              <xsl:when test="$piece/sprite/rectangle"><xsl:value-of select="concat('{ ', normalize-space($piece/sprite/rectangle/width), ', ', normalize-space($piece/sprite/rectangle/height), ' }')" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat('{ ', 2 * number($piece/sprite/circle/radius), ', ', 2 * number($piece/sprite/circle/radius), ' }')" /></xsl:otherwise>
            </xsl:choose>
            <xsl:text> },&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>&#9;&#9;&#9;},&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&#9;&#9;},&#10;</xsl:text>
  </xsl:template>
  <!-- and taken as the scene starts -->
  <xsl:template name="scene-own-starts">
    <xsl:call-template name="ground-scene-starts" />
    <xsl:for-each select="$courses">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $named, ' = ', $scene-one, '().', $named, ';&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$scene-placed">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $named, '.position = ', $scene-one, '().')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' position')" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$scene-lists">
      <xsl:variable name="named"><xsl:call-template name="scene-list-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $named, ' = ', $scene-one, '().', $named, ';&#10;')" />
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
