<?xml version="1.0" encoding="UTF-8"?>
<!-- trigger.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Keys: an <input> of a state, or of every state. A <trigger> of a <move>
     holds an action while a key of its is down: steer() says which are, whenever
     a key or the screen changes. Any other action or command runs as the key goes down. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- Every key a state answers: its own, and those beside the states that no
       state has for its own. -->
  <xsl:variable name="own-buttons" select="$states/inputs//input/@button | $states/inputs//input/*[self::button or self::letters]" />
  <xsl:variable name="shared-buttons" select="/game/states/inputs/input/@button | /game/states/inputs/input/button" />
  <xsl:variable name="buttons" select="$own-buttons | $shared-buttons[not(. = $own-buttons)]" />
  <xsl:variable name="pads" select="$buttons[starts-with(normalize-space(.), 'pad') and contains(., '.')]" />
  <xsl:variable name="has-pads" select="$pads or $entries or $menus or $talks" />
  <xsl:variable name="holds" select="$buttons[../trigger[@action = ($kinds | $outer-groups)/actions/action[move or count(. | $held-on) = count($held-on)]/@name]]" />

  <!-- what walks a map is asked again by those still down -->
  <xsl:variable name="asking" select="$own-buttons[../trigger[@object = ($walkers/@name | $walkers/member/@name)][@action = $walkers/actions/action[go]/@name]]" />
  <xsl:variable name="kept-down" select="$holds | $asking" />

  <xsl:template match="states/inputs | state/inputs | input | trigger" mode="knows" />
  <xsl:template match="trigger/@who" mode="knows" />
  <xsl:template match="collision//trigger[@who = 'other']" mode="knows" priority="2">
    <xsl:variable name="rule" select="ancestor::collision[last()]" />
    <xsl:variable name="met"><xsl:apply-templates select="." mode="the-other" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$met = ''">of whichever it met</xsl:when>
      <xsl:when test="not(($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object or member/@name = $rule/@object]/ancestor-or-self::*/actions/action[@name = current()/@action])">of an action it has not</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- all of its own group: of its letter -->
  <xsl:template match="trigger[@who = 'group']" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(count(ancestor::group[1] | $grids | $by-letter) = count($grids | $by-letter))">of a group not in rows</xsl:when>
      <xsl:when test="not(ancestor::group[1]/actions/action[@name = current()/@action])">of an action it has not</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="trigger[@who = 'group']" mode="statement" priority="2">
    <xsl:param name="thing" />
    <xsl:variable name="does"><xsl:call-template name="capital"><xsl:with-param name="name" select="@action" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="ancestor::group[1]">
      <xsl:variable name="letter" select="count(. | $by-letter) = count($by-letter)" />
      <xsl:apply-templates select="." mode="loop"><xsl:with-param name="called" select="'each'" /><xsl:with-param name="end" select="' { '" /></xsl:apply-templates>
      <xsl:if test="$letter"><xsl:value-of select="concat('if (each', substring('.', 1, number(not(group))), substring('->', 1, 2 * boolean(group)), 'letter == ', $thing, '.letter) { ')" /></xsl:if>
      <xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template><xsl:value-of select="concat('(', substring('*', 1, number(boolean(group))), 'each);')" />
      <xsl:if test="$letter"> }</xsl:if><xsl:text> }</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- every one of a class that is in its cell, or about it -->
  <xsl:template match="trigger[@class][here or around or beside][not(*[not(self::here or self::around or self::beside)])]" mode="knows" priority="2">
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:choose>
      <xsl:when test="not($map and (ancestor::action or ancestor::collision))">by a thing that stands in no cell</xsl:when>
      <xsl:when test="count($maps/group[@class = current()/@class][actions/action/@name = current()/@action]) != 1 or $maps/object/@class = @class">of a class that is on no map, or of several kinds</xsl:when>
      <xsl:when test="beside and $map/cells/*">beside a cell that is not square</xsl:when>
      <xsl:when test="$maps[*/@class = current()/@class][normalize-space(tile) != normalize-space($map/tile) or normalize-space(position) != normalize-space($map/position)]">over a map laid in another place</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="trigger/@class | trigger/here | trigger/around | trigger/beside | trigger/beside/@direction" mode="knows" />
  <xsl:template match="trigger[@class][here or around or beside]" mode="statement" priority="2">
    <xsl:param name="thing" />
    <xsl:variable name="trigger" select="." />
    <xsl:variable name="does"><xsl:call-template name="capital"><xsl:with-param name="name" select="@action" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="$maps/group[@class = current()/@class]">
      <xsl:variable name="own"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="each"><xsl:choose><xsl:when test="string($own) = string($thing)">each</xsl:when><xsl:otherwise><xsl:value-of select="$own" /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:apply-templates select="." mode="loop"><xsl:with-param name="called" select="string($each)" /><xsl:with-param name="end" select="' { if ('" /></xsl:apply-templates>
      <xsl:for-each select="$trigger"><xsl:call-template name="about-it"><xsl:with-param name="each" select="string($each)" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:for-each>
      <xsl:text>) { </xsl:text><xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template><xsl:value-of select="concat('(', $each, '); } }')" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="trigger" mode="knows" priority="1">
    <xsl:variable name="action" select="($map-groups[kind/@name = current()/@object] | $objects[@name = current()/@object] | $objects[@name = current()/@object]/ancestor::group | ($kinds | $outer-groups)[@name = current()/@object]/ancestor-or-self::group | $kinds[@name = current()/@object] | ancestor::*[self::object or self::group][not(current()/@object)])/actions/action[@name = current()/@action]" />
    <xsl:choose>
      <xsl:when test="not($action)">of an action or an object that is not there</xsl:when>
      <xsl:when test="not(parent::input) and $action[move or thrust or turn or swing or play/@sound = $loops/@name]">of a move that no key holds</xsl:when>
      <xsl:when test="$action/track"><xsl:if test="not(parent::input[@axis])">of a &lt;track /&gt; that no mouse leads</xsl:if></xsl:when>
      <xsl:when test="$action[move] and ($kinds | $outer-groups)/actions/action[@name = current()/@action][not(move)]">of an action that moves one thing and not another</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="states/inputs/input" mode="knows">
    <xsl:choose>
      <xsl:when test="$screens and *[not(self::button or self::fullscreen)]">a key of every state that does more than fill the screen</xsl:when>
      <xsl:when test="$screens and (@button | button) = $own-buttons">a key of every state that one of them has for its own</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="input/@button | input/button" mode="knows">
    <xsl:variable name="key"><xsl:call-template name="key"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template></xsl:variable>
    <xsl:if test="$key = ''"><xsl:value-of select="." /></xsl:if>
  </xsl:template>
  <xsl:template match="trigger/@object | trigger/@action" mode="knows" />
  <!-- only while it looks so -->
  <xsl:template match="trigger/@from" mode="knows">
    <xsl:if test="not(../@object = $whole-triggered[.//sprite/@name = current()]/@name and not(ancestor::input)) and (not(../@object = ($objects | $players)/@name) or $holds/../trigger[count(. | current()/..) = 1][@action = ($kinds | $outer-groups)/actions/action[move]/@name or $holds/../trigger[@object = current()/../@object][@action = current()/../@action][not(@from = current())]] or not(($objects | $players)[@name = current()/../@object]/descendant-or-self::*/sprite[@name = current()]))">of a move, or of a look that is not there</xsl:if>
  </xsl:template>
  <xsl:template match="trigger[@from]" mode="statement" priority="1">
    <xsl:variable name="from" select="@from" />
    <xsl:variable name="one" select="@object = ($objects | $players)/@name" />
    <xsl:if test="preceding-sibling::*[1][self::trigger[@from][@object = current()/@object][otherwise or ancestor::inputs and @from != current()/@from]]">else </xsl:if>
    <xsl:if test="$one">if (</xsl:if>
    <xsl:for-each select="$objects[@name = current()/@object]"><xsl:apply-templates select="." mode="field" /><xsl:text>.look == </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$from" /></xsl:call-template></xsl:for-each>
    <!-- the one whose turn it is -->
    <xsl:for-each select="$players[@name = current()/@object]"><xsl:text>onTurn-&gt;look == </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$from" /></xsl:call-template></xsl:for-each>
    <xsl:if test="$one">) { </xsl:if><xsl:apply-templates select="." mode="does" /><xsl:if test="$one"> }</xsl:if>
  </xsl:template>
  <xsl:template match="trigger" mode="does"><xsl:param name="thing" /><xsl:call-template name="act"><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:template>

  <!-- if (&cat == &ginger) { gingerScatter(cat); }, of all that do it each in its own way -->
  <xsl:template match="its-own | its-own/@*" mode="knows" />
  <xsl:template match="its-own" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="does"><xsl:call-template name="capital"><xsl:with-param name="name" select="@action" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="$kinds[@name = current()/@of]">
      <xsl:choose>
        <xsl:when test="count(member) = 1"><xsl:value-of select="concat('if (&amp;', $thing, ' == &amp;')" /><xsl:apply-templates select="member" mode="field" /><xsl:text>) { </xsl:text></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('if (among(', $thing, ', ')" /><xsl:apply-templates select="." mode="field" /><xsl:text>)) { </xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template><xsl:value-of select="concat('(', $thing, '); }')" />
    </xsl:for-each>
  </xsl:template>

  <!-- if (!gardenerKey(letter)) { play(Sound::Miss); } -->
  <xsl:template match="trigger/otherwise" mode="knows">
    <xsl:variable name="done" select="$doing[@name = current()/../@action]" />
    <xsl:if test="not(ancestor::input) or count($done) != 1 or $done/*[self::condition[.//pick or .//place or .//pass or .//hop] or self::collision or self::fire or self::spawn or self::aim]">of an action that chooses, or not by a key</xsl:if>
  </xsl:template>
  <xsl:template match="trigger[otherwise][@from]" mode="does" priority="2">
    <xsl:call-template name="done-or" />
  </xsl:template>
  <xsl:template match="trigger[otherwise][not(@from)]" mode="statement" priority="2" name="done-or">
    <xsl:variable name="call"><xsl:call-template name="act" /></xsl:variable>
    <xsl:value-of select="concat('if (!', substring-before($call, ';'), ') {')" />
    <xsl:for-each select="otherwise/*"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="statement" /></xsl:for-each>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <!-- dotStop(); paddleServe(paddle1); -->
  <xsl:template match="trigger" mode="statement">
    <xsl:param name="thing" />
    <xsl:call-template name="act"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="act">
    <xsl:param name="thing" />
    <xsl:variable name="does-of" select="@action" />
    <xsl:variable name="does"><xsl:call-template name="capital"><xsl:with-param name="name" select="@action" /></xsl:call-template></xsl:variable>
    <!-- what it met does -->
    <xsl:if test="@who = 'other'">
      <xsl:variable name="rule" select="(ancestor::collision[last()] | ancestor::found[1])[last()]" />
      <xsl:variable name="met"><xsl:apply-templates select="." mode="the-other" /></xsl:variable>
      <xsl:for-each select="($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object or member/@name = $rule/@object][1]/ancestor-or-self::*[actions/action/@name = $does-of][1]">
        <xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template>
        <xsl:text>(</xsl:text><xsl:if test="self::group"><xsl:value-of select="$met" /></xsl:if><xsl:text>);</xsl:text>
      </xsl:for-each>
      <!-- each group in the one found has its own: found.xsl, which goes over them, puts its name in -->
      <xsl:if test="$rule[self::found] and not(($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object][1]/ancestor-or-self::*[actions/action/@name = $does-of])"><xsl:value-of select="concat('&#xE000;', $does, '&#xE001;(', $met, ');')" /></xsl:if>
    </xsl:if>
    <!-- by a rule of its own -->
    <xsl:for-each select="ancestor::*[self::object or self::group][actions/action/@name = $does-of][1][not(current()/@object or current()/@who = 'other')]">
      <xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template>
      <xsl:text>(</xsl:text><xsl:if test="self::group"><xsl:value-of select="$thing" /></xsl:if><xsl:text>);</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$objects[@name = current()/@object]">
      <xsl:for-each select="(. | ancestor::group)[actions/action/@name = $does-of][last()]"><xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template></xsl:for-each>
      <xsl:text>(</xsl:text><xsl:if test="self::member"><xsl:apply-templates select="." mode="field" /></xsl:if>
      <xsl:call-template name="by-elapsed"><xsl:with-param name="action" select="(. | ancestor::group)/actions/action[@name = $does-of]" /><xsl:with-param name="says" select="concat(substring(', ', 1, 2 * boolean(self::member)), 'elapsed')" /></xsl:call-template>
      <xsl:text>);</xsl:text>
    </xsl:for-each>
    <!-- for (Worm& each : worm) { if (each.letter == '@') { wormStart(each); } } -->
    <xsl:for-each select="$map-groups/kind[@name = current()/@object]">
      <xsl:variable name="letter" select="@char" />
      <xsl:for-each select="..">
        <xsl:apply-templates select="." mode="loop"><xsl:with-param name="called" select="'each'" /><xsl:with-param name="end" select="' { if ('" /></xsl:apply-templates>
        <xsl:value-of select="concat(&quot;each.letter == '&quot;, $letter, &quot;') { &quot;)" /><xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template><xsl:text>(each); } }</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <!-- a key is heard by the one whose turn it is, and only that one looks unlike those who wait -->
    <xsl:for-each select="$players[@name = current()/@object][current()/ancestor::input or turns/@sprite != current()/@from]">
      <xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template>
      <xsl:text>(*onTurn</xsl:text>
      <xsl:call-template name="by-elapsed"><xsl:with-param name="action" select="actions/action[@name = $does-of]" /><xsl:with-param name="says" select="', elapsed'" /></xsl:call-template>
      <xsl:text>);</xsl:text>
    </xsl:for-each>
    <!-- for (Gate* gate : northwestThings) { gateSwing(*gate); } -->
    <xsl:variable name="from" select="@from[not(current()/@object = ($objects | $players)/@name)]" />
    <xsl:for-each select="$whole-triggered[@name = current()/@object][not(turns and (current()/ancestor::input or turns/@sprite != current()/@from))]">
      <xsl:variable name="its-name"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="called"><xsl:choose><xsl:when test="parent::map and string($its-name) = string($thing)">each</xsl:when><xsl:otherwise><xsl:value-of select="$its-name" /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="call">
        <xsl:for-each select="ancestor-or-self::group[actions/action/@name = $does-of][1]"><xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template></xsl:for-each>
        <xsl:value-of select="concat('(', substring('*', 1, number(boolean(group | shape))), $called)" />
        <xsl:call-template name="by-elapsed"><xsl:with-param name="action" select="ancestor-or-self::group/actions/action[@name = $does-of]" /><xsl:with-param name="says" select="', elapsed'" /></xsl:call-template>
        <xsl:text>);</xsl:text>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="group or columns or rows or parent::map">
          <xsl:apply-templates select="." mode="loop"><xsl:with-param name="called" select="string($called)" /><xsl:with-param name="end" select="' { '" /></xsl:apply-templates>
          <xsl:if test="$from"><xsl:value-of select="concat('if (', $called, substring('.', 1, number(not(group | shape))), substring('->', 1, 2 * boolean(group | shape)), 'look == ')" /><xsl:call-template name="look"><xsl:with-param name="sprite" select="$from" /></xsl:call-template><xsl:text>) { </xsl:text></xsl:if>
          <xsl:value-of select="$call" /><xsl:if test="$from"> }</xsl:if><xsl:text> }</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="one" select="string($called)" />
          <xsl:for-each select="member"><xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if><xsl:value-of select="substring-before($call, concat('(', $one))" />(<xsl:apply-templates select="." mode="field" /><xsl:value-of select="substring-after($call, concat('(', $one))" /></xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
  <!-- the groups all of which are told to at once -->
  <xsl:variable name="whole-triggered" select="($kinds | $outer-groups)[self::group][@name = //trigger[not(@action = ($kinds | $outer-groups)/actions/action[move or count(. | $held-on) = count($held-on)]/@name)]/@object]" />

  <!-- steerY(paddle1, held(1, Key::W), held(1, Key::S)); for each thing whose
       actions keys hold -->
  <xsl:template name="steer-calls">
    <xsl:for-each select="$objects">
      <xsl:variable name="thing" select="." />
      <xsl:variable name="names" select="@name | ancestor::group/@name" />
      <xsl:if test="$holds/../trigger/@object = $names">
        <xsl:for-each select="(. | ancestor::group)[actions]">
          <xsl:variable name="kind" select="." />
          <xsl:variable name="looks" select="count(. | $lookers) = count($lookers)" />
          <xsl:variable name="before"><xsl:apply-templates select="$thing" mode="field" />Before</xsl:variable>
          <xsl:if test="$looks"><xsl:text>&#9;&#9;const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat(' ', $before, ' = ')" /><xsl:apply-templates select="$thing" mode="field" /><xsl:text>;&#10;</xsl:text></xsl:if>
          <xsl:call-template name="steer-call"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="names" select="$names" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
          <xsl:call-template name="steer-call"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="names" select="$names" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
          <xsl:if test="$looks"><xsl:text>&#9;&#9;lookAhead(</xsl:text><xsl:apply-templates select="$thing" mode="field" /><xsl:value-of select="concat(', ', $before, ');&#10;')" /></xsl:if>
          <xsl:call-template name="hold-calls"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="names" select="$names" /></xsl:call-template>
        </xsl:for-each>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="steer-call">
    <xsl:param name="thing" />
    <xsl:param name="names" />
    <xsl:param name="axis" />
    <xsl:variable name="steers" select="key('steers', concat(generate-id(), ' ', $axis))" />
    <xsl:if test="$steers">
      <xsl:value-of select="concat('&#9;&#9;steer', translate($axis, 'xy', 'XY'), '(')" />
      <xsl:apply-templates select="$thing" mode="field" />
      <xsl:for-each select="$steers">
        <xsl:text>, </xsl:text>
        <xsl:call-template name="its-keys"><xsl:with-param name="names" select="$names" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- onPlaying && (held(1, Key::W) || held(1, Pad::Up)): the keys of an action -->
  <xsl:template name="its-keys">
    <xsl:param name="names" />
    <xsl:variable name="its" select="$holds[../trigger[@object = $names and @action = current()/@name]]" />
    <xsl:if test="not($its)">false</xsl:if>
    <xsl:variable name="state" select="$its/ancestor::state" />
    <xsl:if test="$screens and $its"><xsl:text>on</xsl:text><xsl:apply-templates select="$state" mode="screen-title" /> &amp;&amp; </xsl:if>
    <xsl:if test="$screens and $its[2]">(</xsl:if>
    <xsl:for-each select="$its">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:apply-templates select="." mode="is-down" />
    </xsl:for-each>
    <xsl:if test="$screens and $its[2]">)</xsl:if>
  </xsl:template>
  <xsl:template match="input/@button | input/button" mode="is-down">
    <xsl:variable name="button" select="normalize-space(.)" />
    <xsl:variable name="seat" select="ancestor::seat/@number" />
    <xsl:variable name="key"><xsl:call-template name="key"><xsl:with-param name="button" select="$button" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="$seat and (starts-with($button, 'pad.') or not(contains($button, '.')))"><xsl:value-of select="concat('held(', $seat, ', ', $key, ')')" /></xsl:when>
      <xsl:when test="contains($button, '.')"><xsl:value-of select="concat('pads[', number(substring(substring-before($button, '.'), 4)) - 1, '].contains(', $key, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('keys.contains(', $key, ')')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What a key does as it goes down: a line an input, for $buttons of $state -->
  <xsl:template name="pressed">
    <xsl:param name="state" />
    <xsl:param name="its" />
    <xsl:param name="indent" />
    <xsl:for-each select="($state/inputs//input | /game/states/inputs/input)[(@button | button | letters)[count(. | $its) = count($its)]]">
      <xsl:variable name="commands" select="*[not(self::button or self::letters or self::fullscreen or self::trigger[not(@action = $doing/@name)])]" />
      <xsl:variable name="mine" select="(@button | button | letters)[count(. | $its) = count($its)]" />
      <!-- number == 1, when they are all of one pad -->
      <xsl:variable name="pad" select="substring-before(normalize-space($mine[1]), '.')" />
      <xsl:variable name="one-pad" select="starts-with($pad, 'pad') and not($mine[substring-before(normalize-space(.), '.') != $pad])" />
      <xsl:variable name="on-pad"><xsl:value-of select="concat('number == ', substring($pad, 4))" /><xsl:if test="$pad = 'pad'"><xsl:value-of select="ancestor::seat/@number" /></xsl:if><xsl:if test="$pad = 'pad' and ancestor::seat/@turns">seat()</xsl:if></xsl:variable>
      <xsl:variable name="test">
        <!-- a person's seat: the first always is, unless the computer may have both -->
        <xsl:variable name="sat" select="ancestor::seat[@turns or number(@number) &gt; 1 or //people[not(number(.) &gt;= 1)]]" />
        <xsl:if test="$sat"><xsl:value-of select="concat(substring('people &gt;= ', 1, 10 * not($sat/@turns)), $sat/@number, substring('onTurn &amp;&amp; ', 1, 10 * boolean($sat/@turns and $nobodys)), substring('seat() &lt;= people', 1, 16 * boolean($sat/@turns)), ' &amp;&amp; ')" /><xsl:if test="$mine[2] and not($one-pad)">(</xsl:if></xsl:if>
        <xsl:if test="$one-pad and $mine[2]"><xsl:value-of select="concat($on-pad, ' &amp;&amp; (')" /></xsl:if>
        <xsl:if test="letters">const char letter = letterOf(key)</xsl:if>
        <xsl:for-each select="$mine[not(self::letters)]">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:variable name="button" select="normalize-space(.)" />
          <xsl:choose>
            <xsl:when test="$one-pad"><xsl:if test="not($mine[2])"><xsl:value-of select="concat($on-pad, ' &amp;&amp; ')" /></xsl:if>button == </xsl:when>
            <xsl:when test="starts-with($button, 'mouse.')">button == </xsl:when>
            <xsl:when test="contains($button, '.')"><xsl:value-of select="concat('(number == ', substring(substring-before($button, '.'), 4), ancestor::seat[starts-with($button, 'pad.')]/@number, substring('seat()', 1, 6 * boolean(ancestor::seat/@turns and starts-with($button, 'pad.'))), ' &amp;&amp; button == ')" /></xsl:when>
            <xsl:otherwise>key == </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="key"><xsl:with-param name="button" select="$button" /></xsl:call-template>
          <xsl:if test="starts-with($button, 'pad') and contains($button, '.') and not($one-pad)">)</xsl:if>
        </xsl:for-each>
        <xsl:if test="($sat or $one-pad) and $mine[2]">)</xsl:if>
      </xsl:variable>
      <xsl:if test="$commands">
        <xsl:value-of select="concat($indent, 'if (', $test, ') {')" />
        <xsl:for-each select="$commands[count(. | $entered-next) != count($entered-next)]"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="statement" /></xsl:for-each>
        <xsl:text> }&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <!-- the same in every screen: a case each -->
  <xsl:template name="pressed-by-screen">
    <xsl:param name="its" />
    <xsl:variable name="doing" select="$its[../*[not(self::button or self::letters or self::fullscreen or self::trigger[not(@action = $doing/@name)])]]" />
    <xsl:choose>
      <xsl:when test="not($doing)" />
      <xsl:when test="$screens">
        <xsl:text>		if (pressed)
		{
</xsl:text><xsl:call-template name="step-begins" /><xsl:text>			switch (screen())
			{
</xsl:text>
        <xsl:for-each select="$states[count(.//input[(@button | button | letters)[count(. | $doing) = count($doing)]]) &gt; 0]">
          <xsl:text>&#9;&#9;&#9;case </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>:&#10;</xsl:text>
          <xsl:call-template name="pressed"><xsl:with-param name="state" select="." /><xsl:with-param name="its" select="$doing" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
          <xsl:text>&#9;&#9;&#9;&#9;break;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:if test="$states[not(.//input[(@button | button | letters)[count(. | $doing) = count($doing)]])]">&#9;&#9;&#9;default: break;&#10;</xsl:if>
        <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text><xsl:call-template name="step-ends" /><xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#9;&#9;if (pressed)&#10;&#9;&#9;{&#10;</xsl:text>
        <xsl:call-template name="pressed"><xsl:with-param name="state" select="$states" /><xsl:with-param name="its" select="$doing" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- key(), pad(), held() and steer() -->
  <xsl:template name="key-functions">
    <xsl:variable name="demo" select="//state//demo" />
    <xsl:if test="$demo">
      <xsl:text>
	// Any key ends the demo, and does nothing else.
	void Game::key(Key key, bool pressed)
	{
		if (!demoPlaying) { press(key, pressed); }
		else if (pressed) { endDemo(); }
	}
</xsl:text>
    </xsl:if>
    <xsl:choose>
      <xsl:when test="$demo">&#10;&#9;void Game::press(Key key, bool pressed)&#10;</xsl:when>
      <xsl:otherwise>&#10;&#9;void Game::key(Key key, bool pressed)&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>&#9;{&#10;</xsl:text>
    <xsl:if test="$entries">&#9;&#9;if (isForWord(entryKeyOf(key, entering.isTurned()), pressed, false)) { return; }&#10;</xsl:if>
    <xsl:call-template name="talk-key-asked" />
    <xsl:call-template name="menu-key-asked" />
    <xsl:if test="$kept-down">
      <xsl:text>		if (pressed) { keys.insert(key); }
		else { keys.erase(key); }
</xsl:text>
      <xsl:if test="$asking and $screens">&#9;&#9;const Screen before = screen();&#10;</xsl:if>
      <xsl:if test="$stopped-steering">&#9;&#9;if (!pressed) { standing.erase(key); goOn(); }&#10;</xsl:if>
      <xsl:if test="not($moment-buttons[not(contains(., '.'))])"><xsl:text>&#10;</xsl:text></xsl:if>
    </xsl:if>
    <xsl:if test="$moment-buttons[not(contains(., '.'))]">&#9;&#9;if (pressed) { pressedHere.insert(key); }&#10;&#10;</xsl:if>
    <xsl:call-template name="pressed-by-screen"><xsl:with-param name="its" select="$buttons[not(contains(., '.'))][not($moment-buttons) or count(. | $moment-buttons) != count($moment-buttons)]" /></xsl:call-template>
    <xsl:call-template name="let-go"><xsl:with-param name="its" select="$buttons[not(contains(., '.'))]" /><xsl:with-param name="here" select="'pressedHere.contains(key)'" /></xsl:call-template>
    <xsl:call-template name="shapes-let-go"><xsl:with-param name="its" select="$buttons[not(contains(., '.'))]" /></xsl:call-template>
    <xsl:if test="$moment-buttons[not(contains(., '.'))]">&#9;&#9;if (!pressed) { pressedHere.erase(key); }&#10;</xsl:if>
    <xsl:if test="$holds">&#9;&#9;steer();&#10;</xsl:if>
    <xsl:if test="$asking">&#9;&#9;if (!pressed<xsl:if test="$screens"> || screen() != before</xsl:if>) { askAgain(); }&#10;</xsl:if>
    <xsl:text>&#9;}&#10;</xsl:text>
    <xsl:if test="$has-pads">
      <xsl:text>
	void Game::pad(</xsl:text><xsl:choose><xsl:when test="$pads or $kept-down">int number</xsl:when><xsl:otherwise>int</xsl:otherwise></xsl:choose><xsl:text>, Pad button, bool pressed)
	{
</xsl:text>
      <xsl:if test="$demo">
        <xsl:text>		if (demoPlaying)
		{
			if (pressed) { endDemo(); }
			return;
		}
</xsl:text>
      </xsl:if>
      <xsl:if test="$entries">&#9;&#9;if (isForWord(entryKeyOf(button), pressed, true)) { return; }&#10;</xsl:if>
      <xsl:call-template name="talk-key-asked"><xsl:with-param name="pad" select="true()" /></xsl:call-template>
      <xsl:call-template name="menu-key-asked"><xsl:with-param name="pad" select="true()" /></xsl:call-template>
      <xsl:if test="$kept-down">
        <xsl:text>		std::set&lt;Pad&gt;&amp; held = pads.at(static_cast&lt;std::size_t&gt;(number - 1));
		if (pressed) { held.insert(button); }
		else { held.erase(button); }
</xsl:text>
        <xsl:if test="$asking and $screens">&#9;&#9;const Screen before = screen();&#10;</xsl:if>
        <xsl:if test="$stopped-steering">
          <xsl:text>&#9;&#9;if (!pressed) { </xsl:text>
          <xsl:if test="$stopped-by-pads">standingPads.at(static_cast&lt;std::size_t&gt;(number - 1)).erase(button); </xsl:if>
          <xsl:text>goOn(); }&#10;</xsl:text>
        </xsl:if>
        <xsl:if test="not($moment-pads)"><xsl:text>&#10;</xsl:text></xsl:if>
      </xsl:if>
      <xsl:if test="$moment-pads">&#9;&#9;if (pressed) { padsPressedHere.at(static_cast&lt;std::size_t&gt;(number - 1)).insert(button); }&#10;&#10;</xsl:if>
      <xsl:call-template name="pressed-by-screen"><xsl:with-param name="its" select="$pads[not($moment-buttons) or count(. | $moment-buttons) != count($moment-buttons)]" /></xsl:call-template>
      <xsl:call-template name="let-go"><xsl:with-param name="its" select="$pads" /><xsl:with-param name="here" select="'padsPressedHere.at(static_cast&lt;std::size_t&gt;(number - 1)).contains(button)'" /></xsl:call-template>
    <xsl:call-template name="shapes-let-go"><xsl:with-param name="its" select="$pads" /></xsl:call-template>
      <xsl:if test="$moment-pads">&#9;&#9;if (!pressed) { padsPressedHere.at(static_cast&lt;std::size_t&gt;(number - 1)).erase(button); }&#10;</xsl:if>
      <xsl:if test="$holds">&#9;&#9;steer();&#10;</xsl:if>
      <xsl:if test="$asking">&#9;&#9;if (!pressed<xsl:if test="$screens"> || screen() != before</xsl:if>) { askAgain(); }&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="held-functions" />
    <xsl:if test="$asking">
      <xsl:text>
	// What the keys still down ask for, now that another is up or the screen is another.
	void Game::askAgain()
	{
</xsl:text>
      <xsl:for-each select="$states[.//input/@button[count(. | $asking) = count($asking)] or .//input/button[count(. | $asking) = count($asking)]]">
        <xsl:variable name="state" select="." />
        <xsl:variable name="in" select="substring('&#9;', 1, 1 * boolean($screens))" />
        <xsl:if test="$screens"><xsl:text>&#9;&#9;if (screen() == </xsl:text><xsl:apply-templates select="." mode="screen" />)<xsl:text>&#10;&#9;&#9;{&#10;</xsl:text></xsl:if>
        <xsl:for-each select="$walkers/actions/action[go]">
          <xsl:variable name="names" select="../../@name | ../../member/@name" />
          <xsl:variable name="its" select="$asking[ancestor::state[1][generate-id() = generate-id($state)]][../trigger[@object = $names and @action = current()/@name]]" />
          <xsl:if test="$its">
            <xsl:value-of select="concat($in, '&#9;&#9;if (')" />
            <xsl:for-each select="$its"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:apply-templates select="." mode="is-down" /></xsl:for-each>
            <xsl:text>) { </xsl:text><xsl:apply-templates select="$its[1]/../trigger[@object = $names and @action = current()/@name]" mode="statement" /><xsl:text> }&#10;</xsl:text>
          </xsl:if>
        </xsl:for-each>
        <xsl:if test="$screens">&#9;&#9;}&#10;</xsl:if>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$holds">
    <xsl:text>
	// What the keys that are down make things do.
	void Game::steer()
	{
</xsl:text>
    <xsl:variable name="calls"><xsl:call-template name="steer-calls" /><xsl:call-template name="heard-again" /></xsl:variable>
    <xsl:if test="$screens">
      <xsl:for-each select="$states[.//seat/input/trigger or inputs/input/trigger]">
        <xsl:variable name="on"><xsl:text>on</xsl:text><xsl:apply-templates select="." mode="screen-title" /></xsl:variable>
        <xsl:if test="contains(translate($calls, '()!,;', '     '), concat(' ', $on, ' '))"><xsl:value-of select="concat('&#9;&#9;const bool ', $on, ' = screen() == ')" /><xsl:apply-templates select="." mode="screen" /><xsl:text>;&#10;</xsl:text></xsl:if>
      </xsl:for-each>
    </xsl:if>
    <xsl:value-of select="$calls" />
    <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- Key::W, or Pad::Up for pad.up, pad1.up; nothing for one there is no name for -->
  <xsl:template name="key">
    <xsl:param name="button" />
    <xsl:variable name="part" select="substring-after($button, '.')" />
    <xsl:variable name="name">
      <xsl:choose>
        <xsl:when test="starts-with($button, 'pad') and $part != ''">
          <xsl:if test="contains(' a b x y lb rb back start up down left right up2 down2 left2 right2 ', concat(' ', $part, ' '))">
            <xsl:choose>
              <xsl:when test="$part = 'lb' or $part = 'rb'"><xsl:value-of select="translate($part, $lower, $upper)" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat(translate(substring($part, 1, 1), $lower, $upper), substring($part, 2))" /></xsl:otherwise>
            </xsl:choose>
          </xsl:if>
        </xsl:when>
        <xsl:when test="$button = 'mouse.left' or $button = 'mouse.right' or $button = 'mouse.middle'"><xsl:value-of select="concat(translate(substring($part, 1, 1), $lower, $upper), substring($part, 2))" /></xsl:when>
        <xsl:when test="$part = ''"><xsl:call-template name="key-name"><xsl:with-param name="button" select="$button" /></xsl:call-template></xsl:when>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$name != ''">
      <xsl:choose><xsl:when test="starts-with($button, 'mouse')">Button::</xsl:when><xsl:when test="$part != ''">Pad::</xsl:when><xsl:otherwise>Key::</xsl:otherwise></xsl:choose>
      <xsl:value-of select="$name" />
    </xsl:if>
  </xsl:template>

  <!-- SFML's name for a key of the file; nothing for one it has none for. -->
  <xsl:template name="key-name">
    <xsl:param name="button" />
    <xsl:variable name="named" select="concat(
        ' escape:Escape lcontrol:LControl lshift:LShift lalt:LAlt rcontrol:RControl rshift:RShift ralt:RAlt menu:Menu',
        ' space:Space enter:Enter backspace:Backspace tab:Tab pageup:PageUp pagedown:PageDown end:End home:Home insert:Insert delete:Delete',
        ' add:Add subtract:Subtract multiply:Multiply divide:Divide left:Left right:Right up:Up down:Down pause:Pause ')" />
    <xsl:choose>
      <xsl:when test="string-length($button) = 1 and contains($lower, $button)"><xsl:value-of select="translate($button, $lower, $upper)" /></xsl:when>
      <xsl:when test="contains($named, concat(' ', $button, ':'))"><xsl:value-of select="substring-before(substring-after($named, concat(' ', $button, ':')), ' ')" /></xsl:when>
      <xsl:when test="starts-with($button, 'numpad')"><xsl:value-of select="concat('Numpad', substring($button, 7))" /></xsl:when>
      <xsl:when test="starts-with($button, 'num')"><xsl:value-of select="concat('Num', substring($button, 4))" /></xsl:when>
      <xsl:when test="starts-with($button, 'f') and string(number(substring($button, 2))) != 'NaN'"><xsl:value-of select="concat('F', substring($button, 2))" /></xsl:when>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
