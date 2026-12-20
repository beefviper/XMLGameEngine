<?xml version="1.0" encoding="UTF-8"?>
<!-- ways.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Rooms (windows-cpp-shape's rooms.xsl) written out: the room the hero is
     in by its name ("meadow"), a function for each way out (roomEast():
     the room east of this one) and for each of the rooms' numbers
     (trollspeed()), and goTo(), which puts what is in the room in play
     and what is in the others away, as it was, until the hero is back. A
     way out is taken once all have met, so what the hero does on going
     through it is done in the room it leaves. What is carried goes with
     what carries it, and into the room it is carried to. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- "suntower" -->
  <xsl:template name="room-name">
    <xsl:param name="room" select="." />
    <xsl:value-of select="concat('&quot;', $room, '&quot;')" />
  </xsl:template>
  <!-- roomEast -->
  <xsl:template name="way-function">
    <xsl:param name="way" select="@name" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('room ', $way)" /></xsl:call-template>
  </xsl:template>
  <!-- the rooms' timers, each room's alike (rooms.xsl): one count for all -->
  <xsl:variable name="room-timers" select="$rooms[1]/timers/timer" />
  <!-- the ways out the rooms have, each once -->
  <xsl:variable name="room-ways" select="$rooms/ways/way[not(@name = preceding::way[ancestor::rooms]/@name)]" />

  <!-- a thing's own as it starts: away, the room it is in, what it carries -->
  <xsl:template name="room-start-parts">
    <xsl:if test="count(. | $roomed) = count($roomed)">
      <xsl:text>&#9;&#9;away: false, // waiting in another room, as it was, until the hero is back&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $items | $roomed) = count($roomed) and count(. | $items) = count($items)">
      <xsl:text>&#9;&#9;room: </xsl:text>
      <xsl:call-template name="room-name"><xsl:with-param name="room" select="room[1]/@name" /></xsl:call-template>
      <xsl:text>, // the room it is in, the one it is carried to&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $carriers) = count($carriers)">
      <xsl:text>		carried: null,
		dropped: null, // put down, not taken up again until walked off
		held: { x: 0, y: 0 }, // where what it carries is, from where it is
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in the helpers -->
  <xsl:template name="room-helpers">
    <xsl:if test="$roomed">
      <part>// In play only in the room the hero is in; elsewhere away, as it was, until the hero is back.
function keepToRoom(thing, here) {
	if (here &amp;&amp; thing.away) { thing.inPlay = true; thing.away = false; }
	else if (!here &amp;&amp; thing.inPlay) { thing.inPlay = false; thing.away = true; }
}
</part>
    </xsl:if>
    <xsl:if test="//conditions//condition/@distance or //computer//condition/@distance">
      <part>// How far apart two things' middles are.
function distance(thing, other) {
	return Math.hypot(other.position.x + other.size.x / 2 - (thing.position.x + thing.size.x / 2), other.position.y + other.size.y / 2 - (thing.position.y + thing.size.y / 2));
}
</part>
    </xsl:if>
  </xsl:template>

  <!-- the room, goTo(), a function for each way out and each of the rooms' numbers -->
  <xsl:template name="room-functions">
    <xsl:if test="$rooms">
      <xsl:variable name="first"><xsl:call-template name="room-name"><xsl:with-param name="room" select="$rooms[1]/@name" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// The room the hero is in, and where a way out leads, gone to once all have met.&#10;let room = ', $first, ';&#10;let going = ', $first, ';&#10;')" />
      <xsl:for-each select="$room-timers">
        <xsl:text>let </xsl:text>
        <xsl:call-template name="timer-name" />
        <xsl:text> = 0; // started again in each room&#10;</xsl:text>
      </xsl:for-each>
      <xsl:call-template name="crowd-state" />
      <xsl:text>&#10;// Into a room: what is there in play, what is in the others away.&#10;function goTo(to) {&#10;&#9;room = to;&#10;&#9;going = to;&#10;</xsl:text>
      <xsl:for-each select="$carriers">
        <xsl:variable name="carrier"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;if (', $carrier, '.carried) { ', $carrier, '.carried.room = to; }&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$roomed">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;keepToRoom(', $thing, ', ')" />
        <xsl:choose>
          <xsl:when test="count(. | $items) = count($items)"><xsl:value-of select="concat($thing, '.room === room')" /></xsl:when>
          <xsl:otherwise>
            <xsl:for-each select="room">
              <xsl:if test="position() &gt; 1"> || </xsl:if>
              <xsl:text>room === </xsl:text>
              <xsl:call-template name="room-name"><xsl:with-param name="room" select="@name" /></xsl:call-template>
            </xsl:for-each>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$room-timers">
        <xsl:text>&#9;</xsl:text>
        <xsl:call-template name="timer-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="every" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:call-template name="crowd-going" />
      <xsl:text>}&#10;</xsl:text>
      <xsl:call-template name="crowd-functions" />
      <xsl:for-each select="$room-ways">
        <xsl:variable name="way" select="@name" />
        <xsl:value-of select="concat('&#10;// The room ', $way, ' of this one: this one where there is no way ', $way, '.&#10;function ')" />
        <xsl:call-template name="way-function" />
        <xsl:text>() {&#10;&#9;switch (room) {&#10;</xsl:text>
        <xsl:for-each select="$rooms/ways/way[@name = $way]">
          <xsl:text>&#9;case </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="../../@name" /></xsl:call-template>
          <xsl:text>: return </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="@scene" /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;default: return room;&#10;&#9;}&#10;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$room-numbers">
        <xsl:variable name="named" select="@name" />
        <xsl:variable name="camel"><xsl:call-template name="camel"><xsl:with-param name="name" select="$named" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#10;// The ', $named, ' of the room the hero is in.&#10;function ', $camel, '() {&#10;&#9;switch (room) {&#10;')" />
        <xsl:for-each select="$rooms/variables/variable[@name = $named]">
          <xsl:text>&#9;case </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="../../@name" /></xsl:call-template>
          <xsl:text>: return </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;default: return 0;&#10;&#9;}&#10;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('goTo(', $first, ');&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- in newGame(): the first room -->
  <xsl:template name="room-start">
    <xsl:if test="$rooms">
      <xsl:text>&#9;goTo(</xsl:text>
      <xsl:call-template name="room-name"><xsl:with-param name="room" select="$rooms[1]/@name" /></xsl:call-template>
      <xsl:text>);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- after everything moves: what is carried with what carries it -->
  <xsl:template name="carried-moves">
    <xsl:for-each select="$carriers">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;if (', $thing, '.carried) { ', $thing, '.carried.position = { x: ', $thing, '.position.x + ', $thing, '.held.x, y: ', $thing, '.position.y + ', $thing, '.held.y }; }&#10;')" />
      <xsl:value-of select="concat('&#9;if (', $thing, '.dropped &amp;&amp; !touching(', $thing, ', ', $thing, '.dropped)) { ', $thing, '.dropped = null; } // walked off&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- the rooms' timers, in whichever the hero is -->
  <xsl:template name="room-timer-lines">
    <xsl:for-each select="$room-timers">
      <xsl:variable name="until"><xsl:call-template name="timer-name" /></xsl:variable>
      <xsl:variable name="body">
        <xsl:for-each select="*[not(self::every)]">
          <line><xsl:apply-templates select="." mode="do" /></line>
        </xsl:for-each>
        <line>
          <xsl:value-of select="concat($until, ' += ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="every" /></xsl:call-template>
          <xsl:text>;</xsl:text>
        </line>
      </xsl:variable>
      <xsl:value-of select="concat('&#9;', $until, ' -= elapsed;&#10;&#9;while (', $until, ' &lt;= 0) {&#10;')" />
      <xsl:call-template name="print-lines">
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- after all have met: through a way out -->
  <xsl:template name="room-going">
    <xsl:if test="$rooms">
      <xsl:text>	if (going !== room) { goTo(going); } // through a way out
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- each room's own tests, in that room -->
  <xsl:template name="room-tests">
    <xsl:for-each select="$rooms[conditions/condition]">
      <xsl:if test="position() = 1"><xsl:text>&#10;&#9;// each room's own tests&#10;</xsl:text></xsl:if>
      <xsl:variable name="tests">
        <xsl:for-each select="conditions/condition">
          <xsl:call-template name="state-condition">
            <xsl:with-param name="before">
              <xsl:if test="position() &gt; 1">else </xsl:if>
            </xsl:with-param>
          </xsl:call-template>
        </xsl:for-each>
      </xsl:variable>
      <xsl:call-template name="wrapped">
        <xsl:with-param name="header">
          <xsl:text>if (room === </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="@name" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:with-param>
        <xsl:with-param name="text" select="$tests" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
