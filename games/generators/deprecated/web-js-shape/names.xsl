<?xml version="1.0" encoding="UTF-8"?>
<!-- names.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 24, 2026 -->

<!-- What the parts of a game are called in its JavaScript: the objects (a
     group's members each one of their own, taking the group's sprite, rules
     and actions) and the keys. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- A game number's name: its own, or theFloat for one named as a word of
       the language is (float, new). -->
  <xsl:template name="number-name">
    <xsl:param name="name" />
    <xsl:call-template name="camel">
      <xsl:with-param name="name" select="concat(substring('the ', 1, 4 * number(contains(' auto bool break case char class const continue default delete do double else enum false float for if int long new private public return short static struct switch this true union var void while let ', concat(' ', $name, ' ')))), $name)" />
    </xsl:call-template>
  </xsl:template>

  <!-- An object's (or member's) name: ball, paddle1. -->
  <xsl:template name="object-name">
    <xsl:param name="object" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name">
        <xsl:choose>
          <!-- a list of chains, each a record: worms -->
          <xsl:when test="$object and count($object | $chain-lists) = count($chain-lists) and substring($object/@name, string-length($object/@name)) != 's'"><xsl:call-template name="plural"><xsl:with-param name="name" select="$object/@name" /></xsl:call-template></xsl:when>
          <!-- a scene's own group: wave2Moths -->
          <xsl:when test="$object and count($object | $scene-squads) = count($scene-squads)"><xsl:value-of select="concat($object/../../@name, ' ', $object/@name)" /></xsl:when>
          <!-- one named as the page's own functions or a game number are: theKey, theSurface -->
          <xsl:when test="$object/@name = 'key' or $object/@name = 'frame' or $object/@name = 'screen' or ($object/self::object and /game/variables/variable/@name = $object/@name)"><xsl:value-of select="concat('the ', $object/@name)" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$object/@name" /></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- An object's variable that nothing changes: ballSize, or paddleSpeed
       for a group's. -->
  <xsl:template name="constant-name">
    <xsl:param name="variable" select="." />
    <xsl:variable name="owner" select="$variable/../.." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name">
        <xsl:choose>
          <xsl:when test="$owner/self::group">
            <xsl:call-template name="singular"><xsl:with-param name="name" select="$owner/@name" /></xsl:call-template>
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="$owner/@name" /></xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat(' ', $variable/@name)" />
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- One cell of a grid, as a loop names it: brick, or cell (one when cell is
       taken too) when the game has a number of that name. -->
  <xsl:template name="cell-name">
    <xsl:param name="grid" select="." />
    <xsl:variable name="named"><xsl:call-template name="cell-word"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="not(/game/variables/variable[@name = $named] or $everything[@name = $named] or $grid/@name = $named)"><xsl:value-of select="$named" /></xsl:when>
      <!-- a squad's member: a piece of junk -->
      <xsl:when test="count($grid | $squads) = count($squads) and not(/game/variables/variable[@name = 'piece'] or $everything[@name = 'piece'])">piece</xsl:when>
      <xsl:when test="/game/variables/variable[@name = 'cell'] or $everything[@name = 'cell']">one</xsl:when>
      <xsl:otherwise>cell</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The array a grid's start function fills: bricks, or cells when its
     cells' word already ends in an s (debris). -->
  <xsl:template name="cells-name">
    <xsl:param name="grid" select="." />
    <xsl:variable name="word"><xsl:call-template name="cell-word"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="substring($word, string-length($word)) = 's'">cells</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($word, 's')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What a loop over a group calls the one it is at: a grid's cell, or
     one of its members (rocket for rockets). -->
  <xsl:template name="loop-name">
    <xsl:param name="group" />
    <xsl:choose>
      <xsl:when test="$group/member">
        <xsl:variable name="one"><xsl:call-template name="singular"><xsl:with-param name="name" select="$group/@name" /></xsl:call-template></xsl:variable>
        <xsl:choose>
          <!-- not a member's own name (players, a player): its class's, or one -->
          <xsl:when test="$group/member[@name = $one] and $group/@class"><xsl:call-template name="camel"><xsl:with-param name="name" select="$group/@class" /></xsl:call-template></xsl:when>
          <xsl:when test="$group/member[@name = $one]">one</xsl:when>
          <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="$one" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$group" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The list of a fired piece in flight: embers, splashes. -->
  <!-- startRock: the function that starts one of a grid's loose cells again. -->
  <xsl:template name="cell-start-name">
    <xsl:param name="grid" select="." />
    <xsl:text>start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>

  <xsl:template name="fired-list-name">
    <xsl:param name="piece" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name"><xsl:call-template name="plural"><xsl:with-param name="name" select="$piece/@name" /></xsl:call-template></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- A timer's count down: untilFire, by its name or its first verb;
       a screen's own, untilTick, or by what its first verb is done to,
       untilComet. -->
  <xsl:template name="timer-name">
    <xsl:param name="timer" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name">
        <xsl:choose>
          <!-- an object's, once, named: its time left by its name (fuel.level) -->
          <xsl:when test="$timer/after and $timer/@name and $timer/parent::timers/parent::object"><xsl:value-of select="$timer/@name" /></xsl:when>
          <xsl:otherwise><xsl:text>until </xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:choose>
          <xsl:when test="$timer/after and $timer/@name and $timer/parent::timers/parent::object" />
          <xsl:when test="$timer/@name"><xsl:value-of select="$timer/@name" /></xsl:when>
          <!-- an object's, once, making a number of its own so: by the number (untilReady) -->
          <xsl:when test="$timer/after and $timer/parent::timers/parent::object and $timer/*[2][self::set][substring-before(@variable, '.') = $timer/../../@name]"><xsl:value-of select="substring-after($timer/set/@variable, '.')" /></xsl:when>
          <xsl:when test="$timer/../parent::state and $timer/*[not(self::every or self::after)][1][self::trigger]"><xsl:value-of select="$timer/trigger[1]/@action" /></xsl:when>
          <!-- bringing back a grid's kinds: the grid's (untilFliers) -->
          <xsl:when test="$timer/../parent::state and $timer/*[not(self::every or self::after)][1][self::reveal] and $grids/group[@name = $timer/reveal[1]/@object]"><xsl:value-of select="$grids/group[@name = $timer/reveal[1]/@object]/../@name" /></xsl:when>
          <xsl:when test="($timer/../parent::state or $timer/../parent::room) and $timer/*[not(self::every or self::after)][1]/@object"><xsl:value-of select="$timer/*[not(self::every or self::after)][1]/@object" /></xsl:when>
          <xsl:when test="$timer/../parent::state">tick</xsl:when>
          <!-- one of a thing's timers that set off actions: by the action (untilLeft) -->
          <xsl:when test="$timer/parent::timers/parent::object and $timer/*[not(self::every or self::after)][1][self::trigger] and $timer/../timer[count(. | $timer) != 1]/*[not(self::every or self::after)][1][self::trigger]"><xsl:value-of select="$timer/trigger[1]/@action" /></xsl:when>
          <!-- a look's, ending it: until its next look (untilOpen) -->
          <xsl:when test="$timer/@sprite and $timer/*[not(self::every or self::after)][1][self::become][@sprite]"><xsl:value-of select="$timer/become[1]/@sprite" /></xsl:when>
          <!-- taking itself away: until it is gone (untilGone) -->
          <xsl:when test="$timer/after and $timer/despawn[not(@* or node())]">gone</xsl:when>
          <xsl:otherwise><xsl:value-of select="local-name($timer/*[not(self::every)][1])" /></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- How long a screen has been on top: crackedTime. -->
  <xsl:template name="screen-time">
    <xsl:param name="state" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($state/@name, ' time')" /></xsl:call-template>
  </xsl:template>


  <!-- A picture's pixels: rocketsPicture. -->
  <xsl:template name="picture-name">
    <xsl:param name="bitmap" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($bitmap/@name, ' picture')" /></xsl:call-template>
  </xsl:template>

  <!-- What a grid's cells are: its class, or its name made one: brick. -->
  <xsl:template name="cell-word">
    <xsl:param name="grid" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name">
        <xsl:choose>
          <xsl:when test="$grid/@class"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$grid/@class" /></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:call-template name="singular"><xsl:with-param name="name" select="$grid/@name" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- An action written as a function of its own: faster. -->
  <!-- An action's function: faster(); workerLeft() when the game has a
       number of that name (left); fireGun1() when it is one member's own. -->
  <xsl:template name="action-name">
    <xsl:param name="action" />
    <!-- whose action: the action's own owner, or what a trigger names, or
         the one the trigger is in -->
    <xsl:param name="owner" select="self::action/../.. | ($everything | $map-pieces | $map-lists)[@name = current()[self::trigger]/@object] | self::trigger[not(@object)]/ancestor::*[actions][1]" />
    <xsl:choose>
      <xsl:when test="/game/variables/variable[@name = $action]">
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat((//actions/action[@name = $action])[1]/../../@name, ' ', $action)" /></xsl:call-template>
      </xsl:when>
      <!-- a thing's action named as one of a map's lists' is named for its owner too: cursorOpen() beside open(square) -->
      <xsl:when test="$owner and count($owner | $map-lists) != count($map-lists) and $map-lists/actions/action[@name = $action]">
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($owner/@name, ' ', $action)" /></xsl:call-template>
      </xsl:when>
      <!-- a member's own: named for it too, fireGun1() -->
      <xsl:when test="$owner/self::member[actions/action[@name = $action]]">
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($action, ' ', $owner/@name)" /></xsl:call-template>
      </xsl:when>
      <!-- one of several things' each with its own of that name: named for it too, fireLeftpost();
           things of one class share one, jab(boxer1) -->
      <xsl:when test="$owner/self::object[actions/action[@name = $action]] and count($everything[actions/action[@name = $action]]) &gt; 1 and count($owner | $classed) != count($classed)">
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($action, ' ', $owner/@name)" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="$action" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- " r: " in a palette's letters, the letter in quotes when it is not one
       a name can be: " "#": ". -->
  <xsl:template name="letter-key">
    <xsl:variable name="plain" select="translate(@char, 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_', '') = ''" />
    <xsl:choose>
      <xsl:when test="$plain"><xsl:value-of select="concat(' ', @char, ': ')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(' &quot;', @char, '&quot;: ')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A words' style is called by its name, with Style after it where one of
       a map's lists' actions or the page's drawing functions has that name:
       flagStyle beside flag(square), textStyle beside text(). -->
  <xsl:template name="style-name">
    <xsl:param name="style" />
    <xsl:if test="string($style) != ''">
      <xsl:call-template name="camel"><xsl:with-param name="name" select="$style" /></xsl:call-template>
      <xsl:if test="$map-lists/actions/action[@name = $style] or $dice-worked/@name = $style or contains(' text box measure pixels ', concat(' ', $style, ' '))">Style</xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- A screen, a sound and a look are each called by their name in the
       file: "playing", "wall", "smart". -->
  <xsl:template name="screen-name">
    <xsl:param name="state" />
    <xsl:value-of select="concat('&quot;', $state, '&quot;')" />
  </xsl:template>
  <xsl:template name="sound-name">
    <xsl:param name="sound" />
    <xsl:value-of select="concat('&quot;', $sound, '&quot;')" />
  </xsl:template>
  <!-- revealRaider: one of a squad in lanes let into a lane. -->
  <xsl:template name="reveal-name">
    <xsl:param name="squad" select="." />
    <xsl:text>reveal</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$squad" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>

  <!-- "lane1": a lane of a squad. -->
  <xsl:template name="lane-name">
    <xsl:param name="lane" select="." />
    <xsl:value-of select="concat('&quot;', $lane/@name, '&quot;')" />
  </xsl:template>

  <xsl:template name="look-name">
    <xsl:param name="object" />
    <xsl:param name="look" />
    <xsl:value-of select="concat('&quot;', $look, '&quot;')" />
  </xsl:template>

  <!-- wHeld, pad2UpHeld: whether that button is down. -->
  <xsl:template name="held-name">
    <xsl:param name="button" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="$button" /></xsl:call-template>
    <xsl:text>Held</xsl:text>
  </xsl:template>

  <!-- A pad's button (pad2.up) as the test in pad(): pad 2 and button "up". -->
  <xsl:template name="pad-test">
    <xsl:param name="button" />
    <xsl:value-of select="concat('pad === ', substring-before(substring-after($button, 'pad'), '.'), ' &amp;&amp; button === &quot;', substring-after($button, '.'), '&quot;')" />
  </xsl:template>

  <!-- A key's name as the page's KeyboardEvent.code ("KeyW", "ArrowUp",
       "Digit1", "ShiftLeft", "PageUp", "Numpad4", "F1"); a mouse button, a
       pad or a sign key not yet. -->
  <xsl:template name="key-code">
    <xsl:param name="button" />
    <xsl:variable name="first" select="substring($button, 1, 1)" />
    <xsl:variable name="rest" select="substring($button, 2)" />
    <xsl:variable name="named" select="exsl:node-set($key-names)/key[@button = $button]" />
    <xsl:text>"</xsl:text>
    <xsl:choose>
      <xsl:when test="$named"><xsl:value-of select="$named" /></xsl:when>
      <xsl:when test="string-length($button) = 1 and contains($digits, $button)">
        <xsl:value-of select="concat('Digit', $button)" />
      </xsl:when>
      <xsl:when test="string-length($button) = 1 and contains($lower, $button)">
        <xsl:value-of select="concat('Key', translate($button, $lower, $upper))" />
      </xsl:when>
      <xsl:when test="starts-with($button, 'num') and string-length($button) = 4 and contains($digits, substring($button, 4))">
        <xsl:value-of select="concat('Digit', substring($button, 4))" />
      </xsl:when>
      <xsl:when test="starts-with($button, 'numpad') and string-length($button) = 7 and contains($digits, substring($button, 7))">
        <xsl:value-of select="concat('Numpad', substring($button, 7))" />
      </xsl:when>
      <xsl:when test="$first = 'f' and string(number($rest)) != 'NaN'">
        <xsl:value-of select="concat('F', $rest)" />
      </xsl:when>
      <xsl:when test="($first = 'l' or $first = 'r') and contains('|control|shift|alt|system|', concat('|', $rest, '|'))">
        <xsl:choose>
          <xsl:when test="$rest = 'system'">Meta</xsl:when>
          <xsl:otherwise><xsl:value-of select="concat(translate(substring($rest, 1, 1), $lower, $upper), substring($rest, 2))" /></xsl:otherwise>
        </xsl:choose>
        <xsl:choose>
          <xsl:when test="$first = 'l'">Left</xsl:when>
          <xsl:otherwise>Right</xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise>
        <xsl:message terminate="yes">web-js-shape cannot write the button '<xsl:value-of select="$button" />' yet; use web-asm for this game</xsl:message>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>"</xsl:text>
  </xsl:template>

  <!-- The keys whose page names are not made from the game's. -->
  <xsl:variable name="key-names">
    <key button="up">ArrowUp</key>
    <key button="down">ArrowDown</key>
    <key button="left">ArrowLeft</key>
    <key button="right">ArrowRight</key>
    <key button="space">Space</key>
    <key button="enter">Enter</key>
    <key button="escape">Escape</key>
    <key button="tab">Tab</key>
    <key button="backspace">Backspace</key>
    <key button="pageup">PageUp</key>
    <key button="pagedown">PageDown</key>
    <key button="home">Home</key>
    <key button="end">End</key>
    <key button="insert">Insert</key>
    <key button="delete">Delete</key>
    <key button="pause">Pause</key>
  </xsl:variable>
</xsl:stylesheet>
