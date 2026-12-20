<?xml version="1.0" encoding="UTF-8"?>
<!-- fallers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 7, 2026 -->

<!-- What is fired and falls (Scaffold's tyres and embers; kinds.xsl,
     $fallers), as windows-cpp-shape/fallers.xsl writes it: each carries its
     look, its numbers and how it stands; pulled down each frame unless it
     is on a ladder, it lands on what its rules say, and a rule may start
     it up or down the ladder it is at, which it climbs to the end and lets
     go:

       if (tyre.climb !== 0) { ... up or down the ladder it is at ... }
       if (!tyre.climbing) { tyre.velocity.y += pull * elapsed; }
       tyre.position.x += tyre.velocity.x * elapsed;

     Its rules by look and side are tests on its look and on how it met,
     sideways(ember, ladder); an action of its own is a function of it,
     descend(tyre). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- In a new one: its look, how it stands, its numbers drawn and its timers. -->
  <xsl:template name="faller-fields">
    <xsl:param name="piece" />
    <xsl:param name="tab" select="''" />
    <xsl:for-each select="$piece">
      <xsl:value-of select="concat($tab, '&#9;look: ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="." /><xsl:with-param name="look" select="(animation[1] | sprite[not(@name = ../animation/frame/@sprite)][not(current()/animation)])[1]/@name" /></xsl:call-template>
      <xsl:text>,&#10;</xsl:text>
      <xsl:value-of select="concat($tab, '&#9;grounded: false, // standing on something&#10;')" />
      <xsl:value-of select="concat($tab, '&#9;climbing: false, // on a ladder, nothing pulling it&#10;')" />
      <xsl:value-of select="concat($tab, '&#9;climb: 0, // how fast the climb its rule started takes it, down from up; 0 when none&#10;')" />
      <xsl:for-each select="variables/variable">
        <xsl:value-of select="concat($tab, '&#9;')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
        <xsl:text>,&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="timers/timer">
        <xsl:value-of select="concat($tab, '&#9;')" />
        <xsl:call-template name="faller-timer-name" />
        <xsl:text>: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
        <xsl:text>, // till it goes off</xsl:text>
        <xsl:if test="@sprite"><xsl:value-of select="concat(', counting while it shows ', @sprite)" /></xsl:if>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- untilTurn: a timer's time to go, by what it does first -->
  <xsl:template name="faller-timer-name">
    <xsl:variable name="first" select="local-name(*[not(self::every)][1])" />
    <xsl:choose>
      <xsl:when test="$first = 'reverse'">untilTurn</xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until ', $first)" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="faller-action-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
  </xsl:template>

  <!-- descend(tyre): its numbers set, its look, and the climb it starts -->
  <xsl:template name="faller-functions">
    <xsl:for-each select="$fallers/actions/action">
      <xsl:variable name="piece" select="../.." />
      <xsl:variable name="one"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
      <xsl:text>&#10;// </xsl:text>
      <xsl:choose>
        <xsl:when test="climb/@direction = 'down'">Down</xsl:when>
        <xsl:otherwise>Up</xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat(' the ladder the ', $piece/@name, ' is at, then on its way.&#10;function ')" />
      <xsl:call-template name="faller-action-name" />
      <xsl:value-of select="concat('(', $one, ') {&#10;')" />
      <xsl:for-each select="*">
        <xsl:text>&#9;</xsl:text>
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
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- sideways(): met at its left or right -->
  <xsl:template name="faller-helpers">
    <xsl:if test="$fallers/collisions/collision/@side or $crawlers">
      <part>// Met at one of its sides, left or right: it reaches into the other less
// across than up or down.
function sideways(thing, other) {
	const across = Math.min(thing.position.x + thing.size.x - other.position.x, other.position.x + other.size.x - thing.position.x);
	const down = Math.min(thing.position.y + thing.size.y - other.position.y, other.position.y + other.size.y - thing.position.y);
	return across &lt; down;
}
</part>
    </xsl:if>
  </xsl:template>

  <!-- ember.look === "burning" && sideways(...): what a rule of one asks
       of how it met, beside its own tests -->
  <xsl:template name="faller-guard">
    <xsl:param name="rule" />
    <xsl:param name="piece" />
    <xsl:param name="me" />
    <xsl:param name="met" />
    <xsl:if test="$rule/@sprite">
      <xsl:value-of select="concat($me, '.look === ')" />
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
      <xsl:variable name="ladders"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$ladder-grids[@class = current()/actions/action/climb/@class][1]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $list, ') {&#10;')" />
      <xsl:if test="actions/action/climb">
        <xsl:value-of select="concat('&#9;&#9;// up or down the ladder it is at, as its rule started it, then off its end&#10;&#9;&#9;if (', $one, '.climb !== 0) {&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;const at = ', $ladders, '.find((ladder) =&gt; atLadder(', $one, ', ladder));&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;const feet = ', $one, '.position.y + ', $one, '.size.y;&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;if (!at) { ', $one, '.climbing = false; }&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;else if (', $one, '.climbing || (', $one, '.grounded &amp;&amp; ((', $one, '.climb &lt; 0 &amp;&amp; feet &gt; at.position.y + 0.5) || (', $one, '.climb &gt; 0 &amp;&amp; feet &lt; at.position.y + at.size.y - 0.5)))) {&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (!', $one, '.climbing) {&#10;&#9;&#9;&#9;&#9;&#9;', $one, '.climbing = true;&#10;&#9;&#9;&#9;&#9;&#9;', $one, '.position.x = at.position.x + at.size.x / 2 - ', $one, '.size.x / 2;&#10;&#9;&#9;&#9;&#9;}&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const to = Math.min(Math.max(feet + ', $one, '.climb * elapsed, at.position.y), at.position.y + at.size.y);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.velocity = { x: 0, y: elapsed &gt; 0 ? (to - feet) / elapsed : 0 };&#10;')" />
        <xsl:text>&#9;&#9;&#9;&#9;if (to &lt;= at.position.y || to &gt;= at.position.y + at.size.y) {&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $one, '.climbing = false;&#10;&#9;&#9;&#9;&#9;&#9;', $one, '.climb = 0;&#10;&#9;&#9;&#9;&#9;&#9;', $one, '.velocity.x = 0;&#10;&#9;&#9;&#9;&#9;}&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;')" />
      </xsl:if>
      <xsl:value-of select="concat('&#9;&#9;', $one, '.grounded = false;&#10;')" />
      <xsl:variable name="pull">
        <xsl:call-template name="value"><xsl:with-param name="node" select="acceleration/y" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="5" /></xsl:call-template>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="actions/action/climb"><xsl:value-of select="concat('&#9;&#9;if (!', $one, '.climbing) { ', $one, '.velocity.y += ', $pull, ' * elapsed; }&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $one, '.velocity.y += ', $pull, ' * elapsed;&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat('&#9;&#9;', $one, '.position.x += ', $one, '.velocity.x * elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.position.y += ', $one, '.velocity.y * elapsed;&#10;')" />
      <xsl:if test="animation"><xsl:value-of select="concat('&#9;&#9;', $one, '.age += elapsed;&#10;')" /></xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The timers: each one's, while it shows the look they count in. -->
  <xsl:template name="faller-timer-lines">
    <xsl:for-each select="$fallers[timers/timer]">
      <xsl:variable name="piece" select="." />
      <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $list, ') {&#10;')" />
      <xsl:for-each select="timers/timer">
        <xsl:variable name="until"><xsl:call-template name="faller-timer-name" /></xsl:variable>
        <xsl:variable name="lines">
          <line><xsl:value-of select="concat($one, '.', $until, ' -= elapsed;')" /></line>
          <line><xsl:value-of select="concat('while (', $one, '.', $until, ' &lt;= 0) {')" /></line>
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
                  <xsl:value-of select="concat('if (', $one, '.look === ')" />
                  <xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
                  <xsl:text>)</xsl:text>
                </xsl:with-param>
                <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
              </xsl:call-template>
            </xsl:when>
            <xsl:otherwise><xsl:copy-of select="exsl:node-set($lines)/line" /></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($block)/line" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- Drawn: each one by its look, an animation's pictures by its age. -->
  <xsl:template name="faller-draw-lines">
    <xsl:variable name="piece" select="." />
    <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
    <line><xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') {')" /></line>
    <xsl:if test="animation">
      <line depth="1">
        <xsl:text>const frame = </xsl:text>
        <!-- one count when every animation goes at one pace through as many pictures -->
        <xsl:variable name="alike" select="not(animation[normalize-space(seconds) != normalize-space(../animation[1]/seconds) or count(frame) != count(../animation[1]/frame)])" />
        <xsl:for-each select="animation[not($alike) or position() = 1]">
          <xsl:if test="position() &lt; last()">
            <xsl:value-of select="concat($one, '.look === ')" />
            <xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
            <xsl:text> ? </xsl:text>
          </xsl:if>
          <xsl:value-of select="concat('Math.floor(', $one, '.age / ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="seconds" /><xsl:with-param name="self" select="$piece" /><xsl:with-param name="wrap" select="4" /></xsl:call-template>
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
          <xsl:if test="count($piece/animation) &gt; 1 or $piece/sprite[not(@name = ../animation/frame/@sprite)]"><xsl:value-of select="concat($one, '.look === ', $look, ' &amp;&amp; ')" /></xsl:if>
          <xsl:value-of select="concat('frame === ', count(preceding-sibling::frame))" />
        </xsl:variable>
        <look test="{$test}" at="{count(../../sprite[@name = current()/@sprite]/preceding-sibling::sprite) + 1}" />
      </xsl:for-each>
      <xsl:for-each select="sprite[not(@name = ../animation/frame/@sprite)]">
        <look at="{count(preceding-sibling::sprite) + 1}">
          <xsl:attribute name="test">
            <xsl:value-of select="concat($one, '.look === ')" />
            <xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
          </xsl:attribute>
        </look>
      </xsl:for-each>
    </xsl:variable>
    <line depth="1"><xsl:call-template name="pixels-call"><xsl:with-param name="looks" select="exsl:node-set($looks)/look" /><xsl:with-param name="thing" select="$one" /></xsl:call-template></line>
    <line>}</line>
  </xsl:template>
</xsl:stylesheet>
