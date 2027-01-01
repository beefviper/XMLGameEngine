<?xml version="1.0" encoding="UTF-8"?>
<!-- driving.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What goes on as long as a key is down: <turn>, <thrust>, and a sound that goes
     round and round. Once a frame a thing is told which of its keys are down
     (playingDrive), and its own function says what they do to it (tankDrive).
     <acceleration> is a push that never stops. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="driving" select="//actions/action[thrust or swing or climb or turn[node()] or play/@sound = $sounds[loop]/@name][@name = $inputs/trigger/@action]" />
  <xsl:variable name="driven" select="$inputs/trigger[@action = $driving/@name]" />
  <xsl:variable name="thrusting" select="$movable[ancestor-or-self::*[self::object or self::group]/actions/action/thrust]" />
  <xsl:variable name="accelerating" select="$movable[acceleration or ancestor-or-self::*[pull] or @name = //spawn[acceleration]/@object]" />
  <xsl:variable name="hummed" select="$driving/play" />

  <xsl:template match="action/turn | action/thrust" mode="knows">
    <xsl:choose>
      <xsl:when test="not(node())">by a quarter</xsl:when>
      <xsl:when test="count(.. | $driving) != count($driving)">that no key goes on with</xsl:when>
      <xsl:when test="../*[not(self::turn or self::thrust or self::play[@sound = $sounds[loop]/@name])]">with something that is done once</xsl:when>
      <xsl:when test="not(@direction and self::thrust) and $movable[ancestor-or-self::*[self::object or self::group][generate-id() = generate-id(current()/../../..)]][not(heading)]">of what has no heading</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="turn/@direction | thrust/@direction" mode="knows" />
  <xsl:template match="input[@on or @axis]/trigger[@action = //action[thrust or turn or swing or climb]/@name]" mode="knows" priority="4">of what goes on while a key is held</xsl:template>
  <xsl:template match="thrust/@burn" mode="knows"><xsl:if test="not(. = ../../../../variables/variable/@name)">of a number it does not have</xsl:if></xsl:template>
  <!-- pushed always, but not once it has stopped (verbs/stop.xsl) -->
  <xsl:variable name="halted" select="$objects[acceleration][actions/action/thrust][.//stop]" />
  <xsl:template match="object/acceleration | group/acceleration | acceleration/x | acceleration/y" mode="knows" />
  <xsl:template match="acceleration[.//random]" mode="knows" priority="2">drawn at random</xsl:template>

  <!-- accelerationX: 0, accelerationY: 0 -->
  <xsl:template match="object | group" mode="push-fields">
    <xsl:param name="indent" />
    <xsl:if test="count(. | $thrusting | $accelerating) = count($thrusting | $accelerating)">
      <xsl:value-of select="concat($indent, 'accelerationX: ')" /><xsl:apply-templates select="." mode="push"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
      <xsl:text>, accelerationY: </xsl:text><xsl:apply-templates select="." mode="push"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
      <xsl:text>,&#10;</xsl:text>
      <xsl:call-template name="early-field"><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      <xsl:if test="count(. | $halted) = count($halted)"><xsl:value-of select="concat($indent, 'stopped: false,&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object | group" mode="push">
    <xsl:param name="axis" />
    <xsl:apply-templates select="acceleration/*[name() = $axis]" mode="value" />
    <xsl:if test="not(acceleration/*[name() = $axis])">0</xsl:if>
  </xsl:template>

  <!-- What the keys of its that are down do to a thing. -->
  <xsl:template name="drives">
    <xsl:for-each select="//*[self::object or self::group][actions/action[count(. | $driving) = count($driving)]]">
      <xsl:variable name="its" select="actions/action[count(. | $driving) = count($driving)]" />
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;// Each frame: what its keys that are down do to it.&#10;function </xsl:text>
      <xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'drive'" /></xsl:apply-templates>
      <xsl:value-of select="concat('(', $one, ', down', substring(', seconds', 1, 9 * boolean($its/turn or $its/thrust/@burn or $its/swing or $its/climb)), ') {&#10;')" />
      <xsl:apply-templates select="$its/swing" mode="drive"><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
      <xsl:call-template name="climb-drive"><xsl:with-param name="its" select="$its" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
      <!-- it turns first, and goes the way it then faces -->
      <xsl:for-each select="$its/turn">
        <xsl:text>  if (down.</xsl:text><xsl:call-template name="drive-key" /><xsl:value-of select="concat(') turn(', $one, ', ', substring('-', 1, 1 * (@direction = 'counterclockwise')))" />
        <xsl:apply-templates select="." mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:text> * seconds);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="$its/thrust">
        <xsl:variable name="pushed" select="($movable[ancestor-or-self::*[generate-id() = generate-id(current())]])[1]" />
        <xsl:variable name="unless"><xsl:if test="count($pushed | $halted) = count($halted)"><xsl:value-of select="concat($one, '.stopped ? 0 : ')" /></xsl:if></xsl:variable>
        <xsl:value-of select="concat('  ', $one, '.accelerationX = ', substring($unless, 1, 99 * not(number($pushed/acceleration/x) = 0)))" /><xsl:apply-templates select="$pushed" mode="push"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
        <xsl:value-of select="concat(';&#10;  ', $one, '.accelerationY = ', substring($unless, 1, 99 * not(number($pushed/acceleration/y) = 0)))" /><xsl:apply-templates select="$pushed" mode="push"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$its/thrust and poses/thrusting">
        <xsl:value-of select="concat('  ', $one, '.thrusting = ')" />
        <xsl:for-each select="$its/thrust"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:text>down.</xsl:text><xsl:call-template name="drive-key" /></xsl:for-each><xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:for-each select="$its/thrust">
        <xsl:text>  if (down.</xsl:text><xsl:call-template name="drive-key" />
        <xsl:if test="@burn"><xsl:value-of select="concat(' &amp;&amp; burn(', $one, &quot;, '&quot;)" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@burn" /></xsl:call-template><xsl:text>', seconds)</xsl:text></xsl:if>
        <xsl:value-of select="concat(') thrust(', $one, ', ')" />
        <xsl:apply-templates select="." mode="value" />
        <xsl:if test="@direction"><xsl:value-of select="concat(', ', 90 * (@direction = 'right') + 180 * (@direction = 'down') + 270 * (@direction = 'left'))" /></xsl:if>
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$its/play[not(@sound = ../preceding-sibling::action[count(. | $driving) = count($driving)]/play/@sound)]">
        <xsl:text>  if (</xsl:text>
        <xsl:for-each select="$its/play[@sound = current()/@sound]"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:text>down.</xsl:text><xsl:call-template name="drive-key" />
          <xsl:for-each select="../thrust/@burn"><xsl:value-of select="concat(' &amp;&amp; ', $one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="." /></xsl:call-template> &gt; 0</xsl:for-each>
        </xsl:for-each>
        <xsl:value-of select="concat(&quot;) humming.add('&quot;, @sound, &quot;');&#10;&quot;)" />
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="drive-key"><xsl:call-template name="camel"><xsl:with-param name="name" select="../@name" /></xsl:call-template></xsl:template>

  <!-- playingDrive: each thing with the keys of its, by what they do -->
  <xsl:template match="state" mode="drive">
    <xsl:variable name="triggers" select="inputs//trigger[count(. | $driven) = count($driven)]" />
    <xsl:if test="$triggers">
      <xsl:text>&#10;function </xsl:text>
      <xsl:choose>
        <xsl:when test="$staged"><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'drive'" /></xsl:apply-templates></xsl:when>
        <xsl:otherwise>driveAll</xsl:otherwise>
      </xsl:choose>
      <xsl:text>(seconds) {&#10;</xsl:text>
      <xsl:for-each select="$triggers[not(@object = preceding::trigger[count(. | $triggers) = count($triggers)]/@object)]">
        <xsl:variable name="thing" select="//objects//*[self::object or self::member or self::group][@name = current()/@object]" />
        <xsl:variable name="whose" select="$thing/ancestor-or-self::*[self::object or self::group][actions/action[@name = current()/@action]][1]" />
        <xsl:variable name="out"><xsl:apply-templates select="." mode="may-be-out" /></xsl:variable>
        <xsl:variable name="one"><xsl:choose><xsl:when test="$thing/self::group"><xsl:apply-templates select="$thing" mode="one" /></xsl:when><xsl:otherwise><xsl:apply-templates select="$thing" mode="called" /></xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:text>  </xsl:text>
        <xsl:if test="$thing/self::group"><xsl:value-of select="concat('for (const ', $one, ' of ')" /><xsl:apply-templates select="$thing" mode="called" /><xsl:text>) </xsl:text></xsl:if>
        <xsl:if test="$out = 'true'"><xsl:value-of select="concat('if (', $one, '.visible) ')" /></xsl:if>
        <xsl:if test="@from"><xsl:value-of select="concat('if (', $one, &quot;.look === '&quot;, @from, &quot;') &quot;)" /></xsl:if>
        <xsl:apply-templates select="$whose" mode="function-name"><xsl:with-param name="does" select="'drive'" /></xsl:apply-templates>
        <xsl:value-of select="concat('(', $one, ', {&#10;')" />
        <xsl:for-each select="$triggers[@object = current()/@object][not(@action = preceding::trigger[count(. | $triggers) = count($triggers)][@object = current()/@object]/@action)]">
          <xsl:text>    </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@action" /></xsl:call-template><xsl:text>: anyDown(</xsl:text>
          <xsl:call-template name="key-list"><xsl:with-param name="triggers" select="$triggers[@object = current()/@object][@action = current()/@action]" /></xsl:call-template>
          <xsl:text>),&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>  }</xsl:text><xsl:if test="$whose/actions/action[count(. | $driving) = count($driving)][turn or swing or climb or thrust/@burn]">, seconds</xsl:if><xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="driving">
    <xsl:if test="$driven"><xsl:call-template name="drives" /></xsl:if>
    <xsl:if test="$driven">
      <xsl:text>
function anyDown(...some) {
  return some.some(key => held.has(key));
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$driven"><xsl:apply-templates select="$states" mode="drive" /></xsl:if>
  </xsl:template>

  <xsl:template match="turn" mode="function-of">
    <xsl:text>
// Turns a thing so many degrees, clockwise.
function turn(thing, degrees) {
  thing.heading = (thing.heading + degrees + 360) % 360;
</xsl:text>
    <xsl:if test="$newcomers"><xsl:text>  newcomers.add(thing);&#10;</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>

  <xsl:template match="thrust" mode="function-of">
    <xsl:if test="//thrust/@burn"><xsl:text>
// Takes 60 a second of what a thing burns, or says that it has none left.
function burn(thing, fuel, seconds) {
  if (thing[fuel] &lt;= 0) return false;
  thing[fuel] = Math.max(0, thing[fuel] - 60 * seconds);
  return true;
}
</xsl:text></xsl:if>
    <xsl:text>
// Pushes a thing the way it is turned</xsl:text><xsl:if test="//thrust/@direction">, or another way</xsl:if><xsl:text>: what it gains in speed each second.
function thrust(thing, push</xsl:text><xsl:if test="//thrust/@direction">, heading = thing.heading</xsl:if><xsl:text>) {
  thing.accelerationX += push * sine(</xsl:text><xsl:if test="not(//thrust/@direction)">thing.</xsl:if><xsl:text>heading);
  thing.accelerationY -= push * cosine(</xsl:text><xsl:if test="not(//thrust/@direction)">thing.</xsl:if><xsl:text>heading);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
