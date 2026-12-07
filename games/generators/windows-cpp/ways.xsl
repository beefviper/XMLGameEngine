<?xml version="1.0" encoding="UTF-8"?>
<!-- ways.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Rooms (rooms.xsl) written out: enum class Room, the one the hero is
     in, a function for each way out (roomEast(): the room east of this
     one) and for each of the rooms' numbers (trollspeed()), and goTo(),
     which puts what is in the room in play and what is in the others
     away, as it was, until the hero is back. A way out is taken once all
     have met, so what the hero does on going through it is done in the
     room it leaves. What is carried goes with what carries it, and into
     the room it is carried to. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- Room::Suntower -->
  <xsl:template name="room-name">
    <xsl:param name="room" select="." />
    <xsl:text>Room::</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$room" /></xsl:call-template>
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

  <xsl:template name="room-enum">
    <xsl:if test="$rooms">
      <xsl:text>&#9;enum class Room { </xsl:text>
      <xsl:for-each select="$rooms">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- Thing's own, with rooms -->
  <xsl:template name="room-thing-fields">
    <xsl:if test="$rooms">
      <xsl:text>		bool inPlay{ true }; // in the room the hero is in, and not taken out
		bool away{ false }; // waiting in another room, as it was, until the hero is back
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- a record's own: what carries, and what is carried -->
  <xsl:template name="room-record-fields">
    <xsl:if test="count(. | $carriers) = count($carriers)">
      <xsl:text>		Thing* carried{ nullptr };
		Thing* dropped{ nullptr }; // put down, not taken up again until walked off
		sf::Vector2f held; // where what it carries is, from where it is
</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $items | $roomed) = count($roomed) and count(. | $items) = count($items)">
      <xsl:text>&#9;&#9;Room room; // the room it is in, the one it is carried to&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="room-public">
    <xsl:if test="$rooms">
      <xsl:text>&#9;&#9;Room room{ </xsl:text>
      <xsl:call-template name="room-name"><xsl:with-param name="room" select="$rooms[1]/@name" /></xsl:call-template>
      <xsl:text> }; // the room the hero is in&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="room-private">
    <xsl:if test="$rooms">
      <part>
        <xsl:text>&#9;&#9;Room going{ </xsl:text>
        <xsl:call-template name="room-name"><xsl:with-param name="room" select="$rooms[1]/@name" /></xsl:call-template>
        <xsl:text> }; // where a way out leads, gone to once all have met&#10;</xsl:text>
        <xsl:text>&#9;&#9;void goTo(Room to);&#10;</xsl:text>
        <xsl:for-each select="$room-ways">
          <xsl:text>&#9;&#9;Room </xsl:text>
          <xsl:call-template name="way-function" />
          <xsl:text>() const;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="$room-numbers">
          <xsl:text>&#9;&#9;float </xsl:text>
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>() const;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="$room-timers">
          <xsl:text>&#9;&#9;float </xsl:text>
          <xsl:call-template name="timer-name" />
          <xsl:text>{ 0 }; // started again in each room&#10;</xsl:text>
        </xsl:for-each>
      </part>
    </xsl:if>
  </xsl:template>

  <!-- in the namespace's helpers -->
  <xsl:template name="room-helpers">
    <xsl:if test="$roomed">
      <part>		// In play only in the room the hero is in; elsewhere away, as it was, until the hero is back.
		void keepToRoom(Thing&amp; thing, bool here)
		{
			if (here &amp;&amp; thing.away) { thing.inPlay = true; thing.away = false; }
			else if (!here &amp;&amp; thing.inPlay) { thing.inPlay = false; thing.away = true; }
		}
</part>
    </xsl:if>
    <xsl:if test="//conditions//condition/@distance or //computer//condition/@distance">
      <part>		// How far apart two things' middles are.
		float distance(const Thing&amp; thing, const Thing&amp; other)
		{
			const sf::Vector2f apart = (other.position + other.size / 2.0f) - (thing.position + thing.size / 2.0f);
			return std::hypot(apart.x, apart.y);
		}
</part>
    </xsl:if>
  </xsl:template>

  <!-- goTo(), a function for each way out and each of the rooms' numbers -->
  <xsl:template name="room-functions">
    <xsl:if test="$rooms">
      <xsl:value-of select="concat('&#10;&#9;// Into a room: what is there in play, what is in the others away.&#10;&#9;void ', $class, '::goTo(Room to)&#10;&#9;{&#10;&#9;&#9;room = to;&#10;&#9;&#9;going = to;&#10;')" />
      <xsl:for-each select="$carriers">
        <xsl:variable name="carrier"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:for-each select="$items[@class = current()/collisions/collision[carry]/@class][count(. | $roomed) = count($roomed)]">
          <xsl:variable name="item"><xsl:call-template name="object-name" /></xsl:variable>
          <xsl:value-of select="concat('&#9;&#9;if (', $carrier, '.carried == &amp;', $item, ') { ', $item, '.room = to; }&#10;')" />
        </xsl:for-each>
      </xsl:for-each>
      <xsl:for-each select="$roomed">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;keepToRoom(', $thing, ', ')" />
        <xsl:choose>
          <xsl:when test="count(. | $items) = count($items)"><xsl:value-of select="concat($thing, '.room == room')" /></xsl:when>
          <xsl:otherwise>
            <xsl:for-each select="room">
              <xsl:if test="position() &gt; 1"> || </xsl:if>
              <xsl:text>room == </xsl:text>
              <xsl:call-template name="room-name"><xsl:with-param name="room" select="@name" /></xsl:call-template>
            </xsl:for-each>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$room-timers">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:call-template name="timer-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="float-value"><xsl:with-param name="node" select="every" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:call-template name="crowd-going" />
      <xsl:text>&#9;}&#10;</xsl:text>
      <xsl:for-each select="$room-ways">
        <xsl:variable name="way" select="@name" />
        <xsl:value-of select="concat('&#10;&#9;// The room ', $way, ' of this one: this one where there is no way ', $way, '.&#10;&#9;Room ', $class, '::')" />
        <xsl:call-template name="way-function" />
        <xsl:text>() const&#10;&#9;{&#10;&#9;&#9;switch (room)&#10;&#9;&#9;{&#10;</xsl:text>
        <xsl:for-each select="$rooms/ways/way[@name = $way]">
          <xsl:text>&#9;&#9;case </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="../../@name" /></xsl:call-template>
          <xsl:text>: return </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="@scene" /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;&#9;default: return room;&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$room-numbers">
        <xsl:variable name="named" select="@name" />
        <xsl:variable name="camel"><xsl:call-template name="camel"><xsl:with-param name="name" select="$named" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#10;&#9;// The ', $named, ' of the room the hero is in.&#10;&#9;float ', $class, '::', $camel, '() const&#10;&#9;{&#10;&#9;&#9;switch (room)&#10;&#9;&#9;{&#10;')" />
        <xsl:for-each select="$rooms/variables/variable[@name = $named]">
          <xsl:text>&#9;&#9;case </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="../../@name" /></xsl:call-template>
          <xsl:text>: return </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;&#9;default: return 0;&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- the end of newGame(): where each thing carried starts, the first room -->
  <xsl:template name="room-start">
    <xsl:if test="$rooms">
      <xsl:for-each select="$items[count(. | $roomed) = count($roomed)]">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>.room = </xsl:text>
        <xsl:call-template name="room-name"><xsl:with-param name="room" select="room[1]/@name" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;goTo(</xsl:text>
      <xsl:call-template name="room-name"><xsl:with-param name="room" select="$rooms[1]/@name" /></xsl:call-template>
      <xsl:text>);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- after everything moves: what is carried with what carries it -->
  <xsl:template name="carried-moves">
    <xsl:for-each select="$carriers">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.carried) { ', $thing, '.carried-&gt;position = ', $thing, '.position + ', $thing, '.held; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.dropped &amp;&amp; !touching(', $thing, ', *', $thing, '.dropped)) { ', $thing, '.dropped = nullptr; } // walked off&#10;')" />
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
          <xsl:call-template name="float-value"><xsl:with-param name="node" select="every" /></xsl:call-template>
          <xsl:text>;</xsl:text>
        </line>
      </xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $until, ' -= elapsed;&#10;&#9;&#9;while (', $until, ' &lt;= 0)&#10;&#9;&#9;{&#10;')" />
      <xsl:call-template name="print-lines">
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- after all have met: through a way out -->
  <xsl:template name="room-going">
    <xsl:if test="$rooms">
      <xsl:text>		if (going != room) { goTo(going); } // through a way out
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- each room's own tests, in that room -->
  <xsl:template name="room-tests">
    <xsl:for-each select="$rooms[conditions/condition]">
      <xsl:if test="position() = 1"><xsl:text>&#10;&#9;&#9;// each room's own tests&#10;</xsl:text></xsl:if>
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
          <xsl:text>if (room == </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="@name" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:with-param>
        <xsl:with-param name="text" select="$tests" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
