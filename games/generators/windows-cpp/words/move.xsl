<?xml version="1.0" encoding="UTF-8"?>
<!-- move.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <move direction="up">step</move> in an action: a velocity while its key is
     held. The action is a bool of its record, on while a key of its is down;
     steerX and steerY make the velocity of those held, when that changes. What
     else an action does, it does once, in a function of its own (dotStop). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/actions | group/actions | action | action/move/@direction" mode="knows" />
  <xsl:template match="action/@name" mode="knows">
    <xsl:if test="../../../variables/variable/@name = string(.) and (../*[self::move or self::thrust or self::turn or self::swing or self::play] or $held-on[count(. | current()/..) = 1])">an action and a variable both called <xsl:value-of select="." /></xsl:if>
  </xsl:template>
  <xsl:template match="action/move" mode="knows">
    <xsl:if test="wait">a &lt;move&gt; from cell to cell</xsl:if>
    <xsl:if test="count(ancestor::actions/action/move[@direction = current()/@direction]) &gt; 1">two actions that move the same way</xsl:if>
  </xsl:template>

  <xsl:template match="action[not(move)]" mode="held" />
  <xsl:template match="action[move]" mode="held">
    <xsl:text>&#9;&#9;bool </xsl:text><xsl:call-template name="member-name" /><xsl:text> = false;&#10;</xsl:text>
  </xsl:template>

  <!-- void dotStop(); void paddleServe(Paddle& paddle); -->
  <xsl:variable name="doing" select="($kinds | $outer-groups)/actions/action[*[not(self::move or self::climb[not(count(. | $climbs-once) = count($climbs-once))] or self::track or self::thrust or self::turn or self::swing or self::play[@sound = $loops/@name])]]" />
  <xsl:template name="action-head">
    <xsl:param name="named" select="true()" />
    <xsl:variable name="does" select="@name" />
    <xsl:for-each select="../..">
      <xsl:call-template name="rule-name"><xsl:with-param name="what"><xsl:call-template name="capital"><xsl:with-param name="name" select="$does" /></xsl:call-template></xsl:with-param></xsl:call-template>
      <xsl:text>(</xsl:text>
      <xsl:if test="self::group"><xsl:apply-templates select="." mode="type" /><xsl:text>&amp;</xsl:text><xsl:if test="$named"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="one" /></xsl:if></xsl:if>
      <xsl:call-template name="by-elapsed"><xsl:with-param name="action" select="actions/action[@name = $does]" /><xsl:with-param name="says" select="concat(substring(', ', 1, 2 * boolean(self::group)), 'float elapsed')" /></xsl:call-template>
      <xsl:text>)</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- those that say whether they were done: <trigger ...><otherwise> -->
  <xsl:variable name="answering" select="$doing[@name = //trigger[otherwise]/@action]" />
  <xsl:template name="action-returns"><xsl:choose><xsl:when test="count(. | $answering) = count($answering)">bool </xsl:when><xsl:otherwise>void </xsl:otherwise></xsl:choose></xsl:template>
  <xsl:template name="action-names">
    <xsl:for-each select="$doing"><xsl:text>&#9;&#9;</xsl:text><xsl:call-template name="action-returns" /><xsl:call-template name="action-head" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="action-functions">
    <xsl:for-each select="$doing">
      <xsl:variable name="one"><xsl:apply-templates select="../.." mode="one" /></xsl:variable>
      <xsl:variable name="answers" select="count(. | $answering) = count($answering)" />
      <xsl:variable name="body">
      <!-- what is out of the game answers no key -->
      <xsl:for-each select="ancestor::*[2][descendant-or-self::*[count(. | $dying) = count($dying)]]"><xsl:text>&#9;&#9;if (!</xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>.visible) { return</xsl:text><xsl:if test="$answers"> false</xsl:if><xsl:text>; }&#10;</xsl:text></xsl:for-each>
      <xsl:if test="$answers"><xsl:call-template name="answered"><xsl:with-param name="commands" select="*" /><xsl:with-param name="thing" select="string($one)" /></xsl:call-template></xsl:if>
      <xsl:if test="not($answers)">
      <xsl:call-template name="when">
        <xsl:with-param name="test" select="''" /><xsl:with-param name="commands" select="*[not(self::move or self::climb[not(count(. | $climbs-once) = count($climbs-once))] or self::thrust or self::turn or self::swing or self::play[@sound = $loops/@name])]" />
        <xsl:with-param name="thing" select="string($one)" />
      </xsl:call-template>
      </xsl:if>
      </xsl:variable>
      <!-- what it does may be the same whichever does it -->
      <xsl:text>&#10;&#9;</xsl:text><xsl:call-template name="action-returns" /><xsl:text>Game::</xsl:text><xsl:call-template name="action-head"><xsl:with-param name="named" select="contains(translate($body, '.,()&amp;;*&#9;&#10;', '          '), concat(' ', $one, ' '))" /></xsl:call-template><xsl:text>&#10;&#9;{&#10;</xsl:text>
      <xsl:value-of select="$body" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- if (!type(...)) { return false; } play(...); return true; -->
  <xsl:template name="answered">
    <xsl:param name="commands" />
    <xsl:param name="thing" />
    <xsl:for-each select="$commands">
      <xsl:variable name="refusable"><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:variable>
      <xsl:choose>
        <xsl:when test="$refusable != '' and position() = last()"><xsl:value-of select="concat('&#9;&#9;return ', $refusable, ';&#10;')" /></xsl:when>
        <xsl:when test="$refusable != ''"><xsl:value-of select="concat('&#9;&#9;if (!', $refusable, ') { return false; }&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="lines"><xsl:with-param name="commands" select="." /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$refusable = '' and position() = last()"><xsl:text>&#9;&#9;return true;&#10;</xsl:text></xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- those of an axis, in the order of the file -->
  <xsl:key name="steers" match="action[move[@direction = 'left' or @direction = 'right']]" use="concat(generate-id(../..), ' x')" />
  <xsl:key name="steers" match="action[move[@direction = 'up' or @direction = 'down']]" use="concat(generate-id(../..), ' y')" />

  <xsl:template match="object | group" mode="steer">
    <xsl:call-template name="steer-axis">
      <xsl:with-param name="axis" select="'x'" />
      <xsl:with-param name="on" select="actions/action/move[@direction = 'right']" /><xsl:with-param name="back" select="actions/action/move[@direction = 'left']" />
    </xsl:call-template>
    <xsl:call-template name="steer-axis">
      <xsl:with-param name="axis" select="'y'" />
      <xsl:with-param name="on" select="actions/action/move[@direction = 'down']" /><xsl:with-param name="back" select="actions/action/move[@direction = 'up']" />
    </xsl:call-template>
    <xsl:if test="count(. | $lookers) = count($lookers)"><xsl:apply-templates select="." mode="look-ahead" /></xsl:if>
  </xsl:template>

  <xsl:template name="steer-axis">
    <xsl:param name="axis" />
    <xsl:param name="on" />
    <xsl:param name="back" />
    <xsl:variable name="steers" select="key('steers', concat(generate-id(), ' ', $axis))" />
    <xsl:if test="$steers">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;&#9;// The way its keys held move it, when they change.&#10;&#9;static void steer</xsl:text>
      <xsl:value-of select="translate($axis, 'xy', 'XY')" />
      <xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one)" />
      <xsl:for-each select="$steers"><xsl:text>, bool </xsl:text><xsl:call-template name="held-name" /></xsl:for-each>
      <xsl:text>)&#10;&#9;{&#10;&#9;&#9;if (</xsl:text>
      <xsl:for-each select="$steers">
        <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
        <xsl:call-template name="held-name" /><xsl:value-of select="concat(' == ', $one, '.')" /><xsl:call-template name="member-name" />
      </xsl:for-each>
      <xsl:text>) { return; }&#10;</xsl:text>
      <xsl:for-each select="$steers">
        <xsl:value-of select="concat('&#9;&#9;', $one, '.')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:call-template name="held-name" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:variable name="waits" select="$axis = 'x' and count(. | $footed) = count($footed)" />
      <xsl:choose>
        <xsl:when test="$waits"><xsl:value-of select="concat('&#9;&#9;', $one, '.across = ')" /></xsl:when>
        <!-- what walks upright goes by what it stands on (bodies.xsl) -->
        <xsl:when test="$axis = 'x' and (. | ancestor::*[self::object or self::group])/body/upright"><xsl:value-of select="concat('&#9;&#9;', $one, '.body->walks = ')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $one, '.velocity.', $axis, ' = ')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$on"><xsl:apply-templates select="$on" mode="steer"><xsl:with-param name="alone" select="not($back)" /></xsl:apply-templates></xsl:if>
      <xsl:if test="$back">
        <xsl:choose>
          <xsl:when test="$on"><xsl:text> - </xsl:text></xsl:when>
          <xsl:otherwise>-</xsl:otherwise>
        </xsl:choose>
        <xsl:apply-templates select="$back" mode="steer" />
      </xsl:if>
      <xsl:text>;&#10;</xsl:text>
      <xsl:if test="$waits and count(. | $slithering) != count($slithering)"><xsl:text>&#9;&#9;</xsl:text><xsl:if test="$jumps"><xsl:value-of select="concat('if (!', $one, '.jumping) { ')" /></xsl:if><xsl:value-of select="concat($one, '.velocity.x = ', $one, '.across;')" /><xsl:if test="$jumps"> }</xsl:if><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- up, as steerY is given it -->
  <xsl:template name="held-name">
    <xsl:call-template name="number-name">
      <xsl:with-param name="name">
        <xsl:value-of select="@name" />
        <xsl:if test="@name = /game/variables/variable/@name">Held</xsl:if>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="move" mode="steer">
    <xsl:param name="alone" select="false()" />
    <xsl:if test="not($alone)">(</xsl:if>
    <xsl:for-each select=".."><xsl:call-template name="held-name" /></xsl:for-each>
    <xsl:text> ? </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text> : 0.0f</xsl:text>
    <xsl:if test="not($alone)">)</xsl:if>
  </xsl:template>
</xsl:stylesheet>
