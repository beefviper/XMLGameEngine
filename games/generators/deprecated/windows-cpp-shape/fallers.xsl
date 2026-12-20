<?xml version="1.0" encoding="UTF-8"?>
<!-- fallers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 7, 2026 -->

<!-- What is fired and falls (Scaffold's tyres and embers; kinds.xsl,
     $fallers). Written out, each is a record of its look, its numbers and
     how it stands: pulled down each frame unless it is on a ladder, it
     lands on what its rules say, and a rule may start it up or down the
     ladder it is at, which it climbs to the end and lets go:

       if (tyre.climb != 0) { ... up or down the ladder it is at ... }
       if (!tyre.climbing) { tyre.velocity.y += pull * elapsed; }
       tyre.position += tyre.velocity * elapsed;

     Its rules by look and side are tests on its look and on how it met,
     sideways(ember, *ladder); an action of its own is a function of it,
     descend(tyre). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- its looks: its animations, then its pictures no animation shows;
       the first is the one it starts with -->
  <xsl:template name="faller-looks">
    <xsl:param name="piece" select="." />
    <xsl:for-each select="$piece/animation"><l><xsl:value-of select="@name" /></l></xsl:for-each>
    <xsl:for-each select="$piece/sprite[not(@name = ../animation/frame/@sprite)]"><l><xsl:value-of select="@name" /></l></xsl:for-each>
  </xsl:template>

  <!-- struct Tyre : Thing { its look, how it stands, its numbers, its timers }. -->
  <xsl:template name="faller-record">
    <xsl:variable name="piece" select="." />
    <xsl:variable name="type"><xsl:call-template name="fired-type" /></xsl:variable>
    <xsl:variable name="looks"><xsl:call-template name="faller-looks" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// A ', @name, ': it falls, lands on what it meets, and climbs a ladder when its rules say.&#10;&#9;struct ', $type, ' : Thing&#10;&#9;{&#10;&#9;&#9;enum class Look { ')" />
    <xsl:for-each select="exsl:node-set($looks)/l">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="." /></xsl:call-template>
    </xsl:for-each>
    <xsl:text> };&#10;&#9;&#9;Look look{ Look::</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="exsl:node-set($looks)/l[1]" /></xsl:call-template>
    <xsl:text> };&#10;</xsl:text>
    <xsl:if test="animation"><xsl:text>&#9;&#9;float age{ 0 }; // how long, for the picture it shows&#10;</xsl:text></xsl:if>
    <xsl:text>		bool grounded{ false }; // standing on something
		bool climbing{ false }; // on a ladder, nothing pulling it
		float climb{ 0 }; // how fast the climb its rule started takes it, down from up; 0 when none
</xsl:text>
    <xsl:for-each select="variables/variable">
      <xsl:text>&#9;&#9;float </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>{ </xsl:text>
      <xsl:choose>
        <xsl:when test="*">0</xsl:when>
        <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$piece" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="timers/timer">
      <xsl:text>&#9;&#9;float </xsl:text>
      <xsl:call-template name="faller-timer-name" />
      <xsl:text>{ 0 }; // till it goes off</xsl:text>
      <xsl:if test="@sprite"><xsl:value-of select="concat(', counting while it shows ', @sprite)" /></xsl:if>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;};&#10;</xsl:text>
  </xsl:template>

  <!-- untilTurn: a timer's time to go, by what it does first -->
  <xsl:template name="faller-timer-name">
    <xsl:variable name="first" select="local-name(*[not(self::every)][1])" />
    <xsl:choose>
      <xsl:when test="$first = 'reverse'">untilTurn</xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until ', $first)" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A new one's numbers and timers drawn: tyre.luck = between(0, 1); -->
  <xsl:template name="faller-draws">
    <xsl:param name="piece" />
    <xsl:param name="one" />
    <xsl:for-each select="$piece/variables/variable[*]">
      <xsl:value-of select="concat('&#10;', $one, '.')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
      <xsl:text>;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$piece/timers/timer">
      <xsl:value-of select="concat('&#10;', $one, '.')" />
      <xsl:call-template name="faller-timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
      <xsl:text>;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- private: each action of one, a function of it -->
  <xsl:template name="faller-private">
    <xsl:for-each select="$fallers/actions/action">
      <xsl:variable name="type"><xsl:call-template name="fired-type"><xsl:with-param name="piece" select="../.." /></xsl:call-template></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="object-name"><xsl:with-param name="object" select="../.." /></xsl:call-template></xsl:variable>
      <xsl:text>&#9;&#9;void </xsl:text>
      <xsl:call-template name="faller-action-name" />
      <xsl:value-of select="concat('(', $type, '&amp; ', $one, ');&#10;')" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="faller-action-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
  </xsl:template>

  <!-- descend(tyre): its numbers set, its look, and the climb it starts -->
  <xsl:template name="faller-functions">
    <xsl:for-each select="$fallers/actions/action">
      <xsl:variable name="piece" select="../.." />
      <xsl:variable name="type"><xsl:call-template name="fired-type"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
      <xsl:text>&#10;&#9;// </xsl:text>
      <xsl:choose>
        <xsl:when test="climb/@direction = 'down'">Down</xsl:when>
        <xsl:otherwise>Up</xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat(' the ladder the ', $piece/@name, ' is at, then on its way.&#10;&#9;void ', $class, '::')" />
      <xsl:call-template name="faller-action-name" />
      <xsl:value-of select="concat('(', $type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
      <xsl:for-each select="*">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:choose>
          <xsl:when test="self::climb">
            <xsl:value-of select="concat($one, '.climb = ')" />
            <xsl:if test="@direction = 'up'">-</xsl:if>
            <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$piece" /><xsl:with-param name="wrap" select="5" /></xsl:call-template>
            <xsl:text>;</xsl:text>
          </xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$piece" /></xsl:apply-templates></xsl:otherwise>
        </xsl:choose>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- sideways(): met at its left or right -->
  <xsl:template name="faller-helpers">
    <xsl:if test="$fallers/collisions/collision/@side or $crawlers">
      <part>		// Met at one of its sides, left or right: it reaches into the other less
		// across than up or down.
		bool sideways(const Thing&amp; thing, const Thing&amp; other)
		{
			const float across = std::min(thing.position.x + thing.size.x - other.position.x, other.position.x + other.size.x - thing.position.x);
			const float down = std::min(thing.position.y + thing.size.y - other.position.y, other.position.y + other.size.y - thing.position.y);
			return across &lt; down;
		}
</part>
    </xsl:if>
  </xsl:template>

  <!-- if (ember.look == Ember::Look::Burning && sideways(...)): what a
       rule of one asks of how it met, beside its own tests -->
  <xsl:template name="faller-guard">
    <xsl:param name="rule" />
    <xsl:param name="piece" />
    <xsl:param name="me" />
    <xsl:param name="met" />
    <xsl:variable name="one">
      <xsl:choose>
        <xsl:when test="starts-with($me, '*')"><xsl:value-of select="concat(substring($me, 2), '-&gt;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($me, '.')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$rule/@sprite">
      <xsl:value-of select="concat($one, 'look == ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="$rule/@sprite" /></xsl:call-template>
    </xsl:if>
    <xsl:if test="$rule/@sprite and $rule/@side"> &amp;&amp; </xsl:if>
    <xsl:if test="$rule/@side">
      <xsl:text>sideways(</xsl:text>
      <xsl:for-each select="$piece"><xsl:call-template name="faller-box"><xsl:with-param name="me" select="$me" /></xsl:call-template></xsl:for-each>
      <xsl:value-of select="concat(', ', $met, ')')" />
    </xsl:if>
  </xsl:template>

  <!-- the box it meets by: its hitbox, or its picture when the pair's
       rules stand it on the other -->
  <xsl:template name="faller-box">
    <xsl:param name="me" />
    <xsl:param name="landing" select="false()" />
    <xsl:choose>
      <xsl:when test="collisions/hitbox and not($landing)"><xsl:call-template name="body"><xsl:with-param name="thing" select="$me" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$me" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Everything moves: each one up or down its ladder or pulled down,
       then on its way. -->
  <xsl:template name="faller-move-lines">
    <xsl:for-each select="$fallers">
      <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="fired-type" /></xsl:variable>
      <xsl:variable name="ladders"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$ladder-grids[@class = current()/actions/action/climb/@class][1]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $list, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:if test="actions/action/climb">
        <xsl:value-of select="concat('&#9;&#9;&#9;// up or down the ladder it is at, as its rule started it, then off its end&#10;&#9;&#9;&#9;if (', $one, '.climb != 0)&#10;&#9;&#9;&#9;{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const auto at = std::find_if(', $ladders, '.begin(), ', $ladders, '.end(), [&amp;](const Thing&amp; ladder) { return atLadder(', $one, ', ladder); });&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const float feet = ', $one, '.position.y + ', $one, '.size.y;&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (at == ', $ladders, '.end()) { ', $one, '.climbing = false; }&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;else if (', $one, '.climbing || (', $one, '.grounded &amp;&amp; ((', $one, '.climb &lt; 0 &amp;&amp; feet &gt; at-&gt;position.y + 0.5f) || (', $one, '.climb &gt; 0 &amp;&amp; feet &lt; at-&gt;position.y + at-&gt;size.y - 0.5f))))&#10;&#9;&#9;&#9;&#9;{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;if (!', $one, '.climbing)&#10;&#9;&#9;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;&#9;&#9;', $one, '.climbing = true;&#10;&#9;&#9;&#9;&#9;&#9;&#9;', $one, '.position.x = at-&gt;position.x + at-&gt;size.x / 2 - ', $one, '.size.x / 2;&#10;&#9;&#9;&#9;&#9;&#9;}&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;const float to = std::clamp(feet + ', $one, '.climb * elapsed, at-&gt;position.y, at-&gt;position.y + at-&gt;size.y);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $one, '.velocity = { 0, elapsed &gt; 0 ? (to - feet) / elapsed : 0 };&#10;')" />
        <xsl:text>&#9;&#9;&#9;&#9;&#9;if (to &lt;= at-&gt;position.y || to &gt;= at-&gt;position.y + at-&gt;size.y)&#10;&#9;&#9;&#9;&#9;&#9;{&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;&#9;', $one, '.climbing = false;&#10;&#9;&#9;&#9;&#9;&#9;&#9;', $one, '.climb = 0;&#10;&#9;&#9;&#9;&#9;&#9;&#9;', $one, '.velocity.x = 0;&#10;&#9;&#9;&#9;&#9;&#9;}&#10;&#9;&#9;&#9;&#9;}&#10;&#9;&#9;&#9;}&#10;')" />
      </xsl:if>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.grounded = false;&#10;')" />
      <xsl:variable name="pull">
        <xsl:call-template name="value"><xsl:with-param name="node" select="acceleration/y" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="5" /></xsl:call-template>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="actions/action/climb"><xsl:value-of select="concat('&#9;&#9;&#9;if (!', $one, '.climbing) { ', $one, '.velocity.y += ', $pull, ' * elapsed; }&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.velocity.y += ', $pull, ' * elapsed;&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.position += ', $one, '.velocity * elapsed;&#10;')" />
      <xsl:if test="animation"><xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.age += elapsed;&#10;')" /></xsl:if>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The timers: each one's, while it shows the look they count in. -->
  <xsl:template name="faller-timer-lines">
    <xsl:for-each select="$fallers[timers/timer]">
      <xsl:variable name="piece" select="." />
      <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="fired-type" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $list, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="timers/timer">
        <xsl:variable name="until"><xsl:call-template name="faller-timer-name" /></xsl:variable>
        <xsl:variable name="lines">
          <line><xsl:value-of select="concat($one, '.', $until, ' -= elapsed;')" /></line>
          <line><xsl:value-of select="concat('while (', $one, '.', $until, ' &lt;= 0)')" /></line>
          <line>{</line>
          <xsl:for-each select="*[not(self::every)]">
            <line depth="1"><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$piece" /></xsl:apply-templates></line>
          </xsl:for-each>
          <line depth="1">
            <xsl:value-of select="concat($one, '.', $until, ' += ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
            <xsl:text>;</xsl:text>
          </line>
          <line>}</line>
        </xsl:variable>
        <xsl:variable name="block">
          <xsl:choose>
            <xsl:when test="@sprite">
              <xsl:call-template name="block-lines">
                <xsl:with-param name="header">
                  <xsl:value-of select="concat('if (', $one, '.look == ')" />
                  <xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
                  <xsl:text>)</xsl:text>
                </xsl:with-param>
                <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
              </xsl:call-template>
            </xsl:when>
            <xsl:otherwise><xsl:copy-of select="exsl:node-set($lines)/line" /></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($block)/line" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- main.cpp: each one by its look, an animation's pictures by its age -->
  <xsl:template name="faller-draw-lines">
    <xsl:variable name="piece" select="." />
    <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="fired-type" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
    <xsl:variable name="frame" select="'frame'" />
    <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $list, ')')" /></line>
    <line>{</line>
    <xsl:if test="animation">
      <line depth="1">
        <xsl:value-of select="concat('const int ', $frame, ' = ')" />
        <!-- one count when every animation goes at one pace through as many pictures -->
        <xsl:variable name="alike" select="not(animation[normalize-space(seconds) != normalize-space(../animation[1]/seconds) or count(frame) != count(../animation[1]/frame)])" />
        <xsl:for-each select="animation[not($alike) or position() = 1]">
          <xsl:if test="position() &lt; last()">
            <xsl:value-of select="concat($one, '.look == ')" />
            <xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
            <xsl:text> ? </xsl:text>
          </xsl:if>
          <xsl:value-of select="concat('static_cast&lt;int&gt;(', $one, '.age / ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="seconds" /><xsl:with-param name="self" select="$piece" /><xsl:with-param name="in" select="'game.'" /><xsl:with-param name="wrap" select="4" /></xsl:call-template>
          <xsl:value-of select="concat(') % ', count(frame))" />
          <xsl:if test="position() &lt; last()"> : </xsl:if>
        </xsl:for-each>
        <xsl:text>;</xsl:text>
      </line>
    </xsl:if>
    <xsl:variable name="looks">
      <xsl:for-each select="animation/frame">
        <xsl:variable name="look"><xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="../@name" /></xsl:call-template></xsl:variable>
        <xsl:variable name="test">
          <xsl:if test="count($piece/animation) &gt; 1 or $piece/sprite[not(@name = ../animation/frame/@sprite)]"><xsl:value-of select="concat($one, '.look == ', $look, ' &amp;&amp; ')" /></xsl:if>
          <xsl:value-of select="concat($frame, ' == ', count(preceding-sibling::frame))" />
        </xsl:variable>
        <look test="{$test}" at="{count(../../sprite[@name = current()/@sprite]/preceding-sibling::sprite) + 1}" />
      </xsl:for-each>
      <xsl:for-each select="sprite[not(@name = ../animation/frame/@sprite)]">
        <look at="{count(preceding-sibling::sprite) + 1}">
          <xsl:attribute name="test">
            <xsl:value-of select="concat($one, '.look == ')" />
            <xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
          </xsl:attribute>
        </look>
      </xsl:for-each>
    </xsl:variable>
    <line depth="1"><xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($looks)/look" /><xsl:with-param name="thing" select="$one" /></xsl:call-template></line>
    <line>}</line>
  </xsl:template>
</xsl:stylesheet>
