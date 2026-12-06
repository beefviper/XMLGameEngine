<?xml version="1.0" encoding="UTF-8"?>
<!-- crowds.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Room maps and crowds (Robot Halls) written out; kinds.xsl says which
     they are, rooms.xsl what of them is covered. A room map is a list of
     boxes, the rows of the room the hero goes into read into it
     (startWalls()). A crowd is a list of a record of its own (Robot): its
     kind, the inner group it is of, and its timers. On going into a room
     its members there are put in (startRobots()); each action is a
     function of the one it runs for, and its rules on meeting are run for
     each in play, those out of play swept away after. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- robot: one of a crowd -->
  <xsl:template name="crowd-one">
    <xsl:param name="crowd" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$crowd/@class" /></xsl:call-template></xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <!-- Robot -->
  <xsl:template name="crowd-type">
    <xsl:param name="crowd" select="." />
    <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="crowd-one"><xsl:with-param name="crowd" select="$crowd" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>
  <!-- untilShoot: a crowd's timer, by the action it runs or its verb -->
  <xsl:template name="crowd-timer-name">
    <xsl:call-template name="camel">
      <xsl:with-param name="name">
        <xsl:text>until </xsl:text>
        <xsl:choose>
          <xsl:when test="*[not(self::every)][1][self::trigger]"><xsl:value-of select="trigger/@action" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="local-name(*[not(self::every)][1])" /></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <!-- the timers of a crowd's kinds, each once (the kinds' are alike) -->
  <xsl:template name="kind-timers">
    <xsl:param name="crowd" select="." />
    <xsl:copy-of select="$crowd/group[timers][1]/timers/timer" />
  </xsl:template>

  <!-- robot.kind != Robot::Kind::Quiet: of the kinds that have it, or none when all do -->
  <xsl:template name="kind-test">
    <xsl:param name="crowd" />
    <xsl:param name="kinds" />
    <xsl:param name="one" />
    <xsl:variable name="type"><xsl:call-template name="crowd-type"><xsl:with-param name="crowd" select="$crowd" /></xsl:call-template></xsl:variable>
    <xsl:variable name="others" select="$crowd/group[count(. | $kinds) != count($kinds)]" />
    <xsl:choose>
      <xsl:when test="not($others)" />
      <xsl:when test="count($others) &lt; count($kinds)">
        <xsl:for-each select="$others">
          <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
          <xsl:value-of select="concat($one, '.kind != ', $type, '::Kind::')" />
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$kinds">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:value-of select="concat($one, '.kind == ', $type, '::Kind::')" />
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- In the header: each room map's tile, place and rows, and each crowd's record. -->
  <xsl:template name="crowd-constants">
    <xsl:for-each select="$room-maps">
      <xsl:variable name="map" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ', a tile a letter: ')" />
      <xsl:for-each select="group/descendant-or-self::group[@char]">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat(@char, ' ', @name)" />
      </xsl:for-each>
      <xsl:text>; each room its own rows.&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;constexpr sf::Vector2f ', $named, 'Tile{ ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/width" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/height" /></xsl:call-template>
      <xsl:text> }; // a tile's size&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;constexpr sf::Vector2f ', $named, 'Position{ ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
      <xsl:text> }; // its top left&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;inline const std::vector&lt;std::string&gt; ', $named, 'Rows[]{&#10;')" />
      <xsl:for-each select="$rooms">
        <xsl:variable name="room" select="@name" />
        <xsl:value-of select="concat('&#9;&#9;{ // ', $room, '&#10;')" />
        <xsl:for-each select="$map/room[@name = $room]/row">
          <xsl:value-of select="concat('&#9;&#9;&#9;&quot;', ., '&quot;,&#10;')" />
        </xsl:for-each>
        <xsl:text>&#9;&#9;},&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$crowds">
      <xsl:variable name="type"><xsl:call-template name="crowd-type" /></xsl:variable>
      <xsl:variable name="kind-timers"><xsl:call-template name="kind-timers" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ': ')" />
      <xsl:if test="group">its kind, and </xsl:if>
      <xsl:text>how long until each of its timers goes off.&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;struct ', $type, ' : Thing&#10;&#9;{&#10;')" />
      <xsl:if test="group">
        <xsl:text>&#9;&#9;enum class Kind { </xsl:text>
        <xsl:for-each select="group">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text> };&#10;&#10;&#9;&#9;Kind kind{ Kind::</xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="group[1]/@name" /></xsl:call-template>
        <xsl:text> };&#10;</xsl:text>
      </xsl:if>
      <xsl:for-each select="timers/timer | exsl:node-set($kind-timers)/timer">
        <xsl:text>&#9;&#9;float </xsl:text>
        <xsl:call-template name="crowd-timer-name" />
        <xsl:text>{ 0 };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The class's own: each room map's list, each crowd's, and the time its pictures have taken turns. -->
  <xsl:template name="crowd-members">
    <xsl:for-each select="$room-lists">
      <xsl:text>&#9;&#9;std::vector&lt;Thing&gt; </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>; // the room's, from its rows&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$crowds">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:text>&#9;&#9;std::vector&lt;</xsl:text>
      <xsl:call-template name="crowd-type" />
      <xsl:value-of select="concat('&gt; ', $named, '; // the room', $quote, 's, while in play&#10;')" />
      <xsl:if test="animation">
        <xsl:value-of select="concat('&#9;&#9;float ', $named, 'Time{ 0 }; // how long the ', @name, $quote, ' pictures have taken turns&#10;')" />
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- the actions of a crowd and its kinds, each once by name -->
  <xsl:template name="crowd-actions">
    <xsl:param name="crowd" select="." />
    <xsl:copy-of select="($crowd/actions/action | $crowd/group/actions/action)[not(@name = preceding::action[ancestor::group[count(. | $crowd) = 1]]/@name)]" />
  </xsl:template>

  <xsl:template name="crowd-private">
    <xsl:if test="$room-lists or $crowds">
      <part>
        <xsl:for-each select="$room-lists | $crowds">
          <xsl:text>&#9;&#9;void start</xsl:text>
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>();&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="$crowds">
          <xsl:variable name="type"><xsl:call-template name="crowd-type" /></xsl:variable>
          <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
          <xsl:variable name="actions"><xsl:call-template name="crowd-actions" /></xsl:variable>
          <xsl:for-each select="exsl:node-set($actions)/action">
            <xsl:text>&#9;&#9;void </xsl:text>
            <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
            <xsl:value-of select="concat('(', $type, '&amp; ', $one, ');&#10;')" />
          </xsl:for-each>
        </xsl:for-each>
        <xsl:if test="$crowd-sights">
          <xsl:text>&#9;&#9;bool sees(const Thing&amp; thing, const Thing&amp; other) const;&#10;</xsl:text>
        </xsl:if>
      </part>
    </xsl:if>
  </xsl:template>
  <!-- what a crowd sees past -->
  <xsl:variable name="crowd-sights" select="$crowds//action/condition/sees" />

  <!-- in the namespace's helpers -->
  <xsl:template name="crowd-helpers">
    <xsl:if test="$crowds//action/condition/aim[lined]">
      <part>		// The way from `thing`'s middle to `other`'s when it is lined up with it, across, up or down or on a diagonal, within `within`; none when it is not.
		std::optional&lt;sf::Vector2f&gt; linedUp(const Thing&amp; thing, const Thing&amp; other, float within)
		{
			const sf::Vector2f apart = (other.position + other.size / 2.0f) - (thing.position + thing.size / 2.0f);
			const float across = std::abs(apart.x);
			const float upDown = std::abs(apart.y);
			const sf::Vector2f signs{ apart.x &lt; 0 ? -1.0f : 1.0f, apart.y &lt; 0 ? -1.0f : 1.0f };
			if (upDown &lt;= within) { return sf::Vector2f{ signs.x, 0 }; }
			if (across &lt;= within) { return sf::Vector2f{ 0, signs.y }; }
			if (std::abs(across - upDown) &lt;= within) { return signs / std::sqrt(2.0f); }
			return std::nullopt;
		}
</part>
    </xsl:if>
    <xsl:if test="$crowd-sights or $light-past">
      <part>		// Whether the line from `from` to `to` crosses `box`.
		bool crosses(sf::Vector2f from, sf::Vector2f to, const Thing&amp; box)
		{
			const float starts[]{ from.x, from.y };
			const float ways[]{ to.x - from.x, to.y - from.y };
			const float lows[]{ box.position.x, box.position.y };
			const float highs[]{ box.position.x + box.size.x, box.position.y + box.size.y };
			float enters = 0;
			float leaves = 1;
			for (int axis = 0; axis &lt; 2; ++axis)
			{
				if (ways[axis] == 0)
				{
					if (starts[axis] &lt; lows[axis] || starts[axis] &gt; highs[axis]) { return false; }
					continue;
				}
				float first = (lows[axis] - starts[axis]) / ways[axis];
				float last = (highs[axis] - starts[axis]) / ways[axis];
				if (first &gt; last) { std::swap(first, last); }
				enters = std::max(enters, first);
				leaves = std::min(leaves, last);
				if (enters &gt; leaves) { return false; }
			}
			return true;
		}
</part>
    </xsl:if>
  </xsl:template>

  <!-- Lines of a test on each of some things: `test` with @ the thing,
       while it is in play, and `then` when it holds. -->
  <xsl:template name="thing-lines">
    <xsl:param name="things" />
    <xsl:param name="one" />
    <xsl:param name="test" />
    <xsl:param name="then" />
    <xsl:choose>
      <xsl:when test="count($things) = 1">
        <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things" /></xsl:call-template></xsl:variable>
        <line>
          <xsl:text>if (</xsl:text>
          <xsl:if test="count($things | $dying) = count($dying)"><xsl:value-of select="concat($named, '.inPlay &amp;&amp; ')" /></xsl:if>
          <xsl:call-template name="replace"><xsl:with-param name="text" select="$test" /><xsl:with-param name="from" select="'@'" /><xsl:with-param name="to" select="$named" /></xsl:call-template>
          <xsl:value-of select="concat(') { ', $then, ' }')" />
        </line>
      </xsl:when>
      <xsl:when test="$things">
        <xsl:variable name="first"><xsl:call-template name="type-name"><xsl:with-param name="object" select="$things[1]" /></xsl:call-template></xsl:variable>
        <xsl:variable name="unlike">
          <xsl:for-each select="$things">
            <xsl:variable name="each"><xsl:call-template name="type-name" /></xsl:variable>
            <xsl:if test="$each != $first">x</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <line>
          <xsl:text>for (const </xsl:text>
          <xsl:choose>
            <xsl:when test="$unlike = ''"><xsl:value-of select="$first" /></xsl:when>
            <xsl:otherwise>Thing</xsl:otherwise>
          </xsl:choose>
          <xsl:value-of select="concat('* ', $one, ' : ')" />
          <xsl:if test="$unlike != ''">std::initializer_list&lt;const Thing*&gt;</xsl:if>
          <xsl:text>{ </xsl:text>
          <xsl:for-each select="$things">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:text>&amp;</xsl:text>
            <xsl:call-template name="object-name" />
          </xsl:for-each>
          <xsl:text> })</xsl:text>
        </line>
        <line>{</line>
        <line depth="1">
          <xsl:text>if (</xsl:text>
          <xsl:if test="$things[count(. | $dying) = count($dying)]"><xsl:value-of select="concat($one, '-&gt;inPlay &amp;&amp; ')" /></xsl:if>
          <xsl:call-template name="replace"><xsl:with-param name="text" select="$test" /><xsl:with-param name="from" select="'@'" /><xsl:with-param name="to" select="concat('*', $one)" /></xsl:call-template>
          <xsl:value-of select="concat(') { ', $then, ' }')" />
        </line>
        <line>}</line>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- The functions: each list started from the rows of the room, each
       crowd from its members in it, each crowd's actions, and what it sees. -->
  <xsl:template name="crowd-functions">
    <xsl:for-each select="$room-lists">
      <xsl:variable name="list" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="map"><xsl:call-template name="object-name"><xsl:with-param name="object" select=".." /></xsl:call-template></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="singular"><xsl:with-param name="name" select="$named" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', ../@name, $quote, 's ', @name, ' in the room the hero is in, each a box in the middle of its tile.&#10;&#9;void ', $class, '::start')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;', $named, '.clear();&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const std::vector&lt;std::string&gt;&amp; rows = ', $map, 'Rows[static_cast&lt;std::size_t&gt;(room)];&#10;')" />
      <xsl:text>		for (std::size_t row = 0; row &lt; rows.size(); ++row)
		{
			for (std::size_t column = 0; column &lt; rows[row].size(); ++column)
			{
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;Thing ', $one, ';&#10;&#9;&#9;&#9;&#9;switch (rows[row][column])&#10;&#9;&#9;&#9;&#9;{&#10;')" />
      <xsl:for-each select="descendant-or-self::group[@char]">
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;case ', $quote, @char, $quote, ': ', $one, '.size = { ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="(sprite/rectangle/width | $list/sprite/rectangle/width)[last()]" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="(sprite/rectangle/height | $list/sprite/rectangle/height)[last()]" /></xsl:call-template>
        <xsl:text> }; break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>				default: continue; // nothing, or a piece of its own
				}
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.position = ', $map, 'Position + sf::Vector2f{ (static_cast&lt;float&gt;(column) + 0.5f) * ', $map, 'Tile.x, (static_cast&lt;float&gt;(row) + 0.5f) * ', $map, 'Tile.y } - ', $one, '.size / 2.0f;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $named, '.push_back(', $one, ');&#10;')" />
      <xsl:text>			}
		}
	}
</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$crowds">
      <xsl:variable name="crowd" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="crowd-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
      <xsl:variable name="kind-timers"><xsl:call-template name="kind-timers" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' of the room the hero is in, as they start.&#10;&#9;void ', $class, '::start')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>()&#10;&#9;{&#10;&#9;&#9;struct Start&#10;&#9;&#9;{&#10;&#9;&#9;&#9;Room in;&#10;</xsl:text>
      <xsl:if test="group"><xsl:value-of select="concat('&#9;&#9;&#9;', $type, '::Kind kind;&#10;')" /></xsl:if>
      <xsl:text>&#9;&#9;&#9;sf::Vector2f at;&#10;&#9;&#9;};&#10;&#9;&#9;static const Start starts[]{&#10;</xsl:text>
      <xsl:for-each select="$rooms">
        <xsl:variable name="room" select="@name" />
        <xsl:for-each select="$crowd//member[room/@name = $room]">
          <xsl:text>&#9;&#9;&#9;{ </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="$room" /></xsl:call-template>
          <xsl:text>, </xsl:text>
          <xsl:if test="$crowd/group">
            <xsl:value-of select="concat($type, '::Kind::')" />
            <xsl:call-template name="type-word"><xsl:with-param name="name" select="ancestor::group[parent::group[count(. | $crowd) = 1]]/@name" /></xsl:call-template>
            <xsl:text>, </xsl:text>
          </xsl:if>
          <xsl:text>{ </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
          <xsl:text>, </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
          <xsl:text> } },&#10;</xsl:text>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text>&#9;&#9;};&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;', $named, '.clear();&#10;&#9;&#9;for (const Start&amp; start : starts)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (start.in != room) { continue; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $type, ' ', $one, ';&#10;')" />
      <xsl:if test="group"><xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.kind = start.kind;&#10;')" /></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.size = ')" />
      <xsl:call-template name="size" />
      <xsl:text>;&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.position = start.at;&#10;')" />
      <xsl:for-each select="timers/timer">
        <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.')" />
        <xsl:call-template name="crowd-timer-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="float-value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$crowd" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="exsl:node-set($kind-timers)/timer">
        <xsl:variable name="test"><xsl:call-template name="kind-test"><xsl:with-param name="crowd" select="$crowd" /><xsl:with-param name="kinds" select="$crowd/group[timers]" /><xsl:with-param name="one" select="$one" /></xsl:call-template></xsl:variable>
        <xsl:text>&#9;&#9;&#9;</xsl:text>
        <xsl:if test="$test != ''"><xsl:value-of select="concat('if (', $test, ') { ')" /></xsl:if>
        <xsl:value-of select="concat($one, '.')" />
        <xsl:call-template name="crowd-timer-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="float-value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$crowd" /></xsl:call-template>
        <xsl:text>;</xsl:text>
        <xsl:if test="$test != ''"> }</xsl:if>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $named, '.push_back(', $one, ');&#10;&#9;&#9;}&#10;')" />
      <xsl:if test="animation"><xsl:value-of select="concat('&#9;&#9;', $named, 'Time = 0;&#10;')" /></xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
      <!-- each action, a function of the one it is run for -->
      <xsl:variable name="actions"><xsl:call-template name="crowd-actions" /></xsl:variable>
      <xsl:for-each select="exsl:node-set($actions)/action">
        <xsl:value-of select="concat('&#10;&#9;// A', substring('n', 1, number(contains('aeiou', substring($one, 1, 1)))), ' ', $one, $quote, 's ', @name)" />
        <xsl:if test="condition/sees">
          <xsl:value-of select="concat(': only when it sees the ', condition/sees/@object, ' past the ', condition/sees/past/@class, 's')" />
          <xsl:if test="condition/aim[lined]">, lined up with it</xsl:if>
        </xsl:if>
        <xsl:value-of select="concat('.&#10;&#9;void ', $class, '::')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
        <xsl:variable name="lines">
          <xsl:apply-templates select="*" mode="crowd-action">
            <xsl:with-param name="crowd" select="$crowd" />
            <xsl:with-param name="one" select="$one" />
          </xsl:apply-templates>
        </xsl:variable>
        <xsl:variable name="all" select="exsl:node-set($lines)/line" />
        <xsl:choose>
          <!-- a test first: it holds only for one in play -->
          <xsl:when test="$all[1]/@test">
            <xsl:value-of select="concat('&#9;&#9;if (!', $one, '.inPlay || ', substring-after(substring-before($all[1], ') { return; }'), 'if ('), ') { return; }&#10;')" />
            <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="$all[position() &gt; 1]" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('&#9;&#9;if (!', $one, '.inPlay) { return; }&#10;')" />
            <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="$all" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:for-each select="$crowd-sights[1]">
      <xsl:variable name="past" select="past/@class" />
      <xsl:value-of select="concat('&#10;&#9;// Whether `thing` sees `other`: the line between their middles crosses no ', $past, ' in play.&#10;&#9;bool ', $class, '::sees(const Thing&amp; thing, const Thing&amp; other) const&#10;&#9;{&#10;')" />
      <xsl:text>		const sf::Vector2f from = thing.position + thing.size / 2.0f;
		const sf::Vector2f to = other.position + other.size / 2.0f;
</xsl:text>
      <xsl:variable name="one"><xsl:call-template name="camel"><xsl:with-param name="name" select="$past" /></xsl:call-template></xsl:variable>
      <xsl:variable name="lines">
        <xsl:for-each select="$room-lists[@class = $past]">
          <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
          <line><xsl:value-of select="concat('for (const Thing&amp; ', $one, ' : ', $list, ')')" /></line>
          <line>{</line>
          <line depth="1"><xsl:value-of select="concat('if (crosses(from, to, ', $one, ')) { return false; }')" /></line>
          <line>}</line>
        </xsl:for-each>
        <xsl:call-template name="thing-lines">
          <xsl:with-param name="things" select="$things[(@class | parent::group/@class) = $past]" />
          <xsl:with-param name="one" select="$one" />
          <xsl:with-param name="test" select="'crosses(from, to, @)'" />
          <xsl:with-param name="then" select="'return false;'" />
        </xsl:call-template>
      </xsl:variable>
      <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($lines)/line" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
      <xsl:text>&#9;&#9;return true;&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- A crowd's action's verbs, for the one it is run for. -->
  <xsl:template match="die" mode="crowd-action">
    <xsl:param name="one" />
    <line><xsl:value-of select="concat($one, '.inPlay = false;')" /></line>
  </xsl:template>
  <!-- a test: what it sees, and where it aims, each turning it back when it does not hold -->
  <xsl:template match="condition" mode="crowd-action">
    <xsl:param name="crowd" />
    <xsl:param name="one" />
    <xsl:for-each select="sees">
      <xsl:variable name="other"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = current()/@object]" /></xsl:call-template></xsl:variable>
      <line test="yes"><xsl:value-of select="concat('if (!sees(', $one, ', ', $other, ')) { return; }')" /></line>
    </xsl:for-each>
    <xsl:for-each select="aim">
      <xsl:variable name="other"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = current()/@object]" /></xsl:call-template></xsl:variable>
      <line>
        <xsl:value-of select="concat('const auto aim = linedUp(', $one, ', ', $other, ', ')" />
        <xsl:call-template name="float-value"><xsl:with-param name="node" select="lined" /><xsl:with-param name="self" select="$crowd" /></xsl:call-template>
        <xsl:text>);</xsl:text>
      </line>
      <line>if (!aim) { return; }</line>
    </xsl:for-each>
    <xsl:for-each select="*[not(self::sees or self::aim)]">
      <line>
        <xsl:apply-templates select="." mode="do">
          <xsl:with-param name="self" select="$crowd" />
          <xsl:with-param name="who" select="$one" />
        </xsl:apply-templates>
      </line>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="*" mode="crowd-action">
    <xsl:param name="crowd" />
    <xsl:param name="one" />
    <line>
      <xsl:apply-templates select="." mode="do">
        <xsl:with-param name="self" select="$crowd" />
        <xsl:with-param name="who" select="$one" />
      </xsl:apply-templates>
    </line>
  </xsl:template>

  <!-- in goTo(): the room's lists and crowds, as they start -->
  <xsl:template name="crowd-going">
    <xsl:for-each select="$room-lists | $crowds">
      <xsl:text>&#9;&#9;start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- Each of a crowd's timers, and its kinds', for each of it; and the time its pictures take turns. -->
  <xsl:template name="crowd-timer-lines">
    <xsl:for-each select="$crowds[timers or group/timers]">
      <xsl:variable name="crowd" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="crowd-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
      <xsl:variable name="kind-timers"><xsl:call-template name="kind-timers" /></xsl:variable>
      <xsl:variable name="lines">
        <xsl:for-each select="timers/timer | exsl:node-set($kind-timers)/timer">
          <xsl:variable name="left"><xsl:value-of select="concat($one, '.')" /><xsl:call-template name="crowd-timer-name" /></xsl:variable>
          <xsl:variable name="test">
            <xsl:if test="not(ancestor::group[count(. | $crowd) = 1])">
              <xsl:call-template name="kind-test"><xsl:with-param name="crowd" select="$crowd" /><xsl:with-param name="kinds" select="$crowd/group[timers]" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
            </xsl:if>
          </xsl:variable>
          <xsl:variable name="timer">
            <line><xsl:value-of select="concat($left, ' -= elapsed;')" /></line>
            <line><xsl:value-of select="concat('while (', $left, ' &lt;= 0)')" /></line>
            <line>{</line>
            <xsl:for-each select="*[not(self::every)]">
              <line depth="1">
                <xsl:choose>
                  <xsl:when test="self::trigger">
                    <xsl:call-template name="camel"><xsl:with-param name="name" select="@action" /></xsl:call-template>
                    <xsl:value-of select="concat('(', $one, ');')" />
                  </xsl:when>
                  <xsl:otherwise>
                    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$crowd" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates>
                  </xsl:otherwise>
                </xsl:choose>
              </line>
            </xsl:for-each>
            <line depth="1">
              <xsl:value-of select="concat($left, ' += ')" />
              <xsl:call-template name="float-value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$crowd" /></xsl:call-template>
              <xsl:text>;</xsl:text>
            </line>
            <line>}</line>
          </xsl:variable>
          <xsl:choose>
            <xsl:when test="$test != ''">
              <xsl:call-template name="block-lines">
                <xsl:with-param name="header" select="concat('if (', $test, ')')" />
                <xsl:with-param name="lines" select="exsl:node-set($timer)/line" />
              </xsl:call-template>
            </xsl:when>
            <xsl:otherwise><xsl:copy-of select="$timer" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
      </xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $named, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($lines)/line" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$crowds[animation]">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>Time += elapsed;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="crowd-moves">
    <xsl:for-each select="$crowds">
      <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
      <xsl:text>&#9;&#9;for (</xsl:text>
      <xsl:call-template name="crowd-type" />
      <xsl:value-of select="concat('&amp; ', $one, ' : ')" />
      <xsl:call-template name="object-name" />
      <xsl:value-of select="concat(') { ', $one, '.position += ', $one, '.velocity * elapsed; }&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- Each of a crowd in play, its rules on what it meets; then those out of play swept away. -->
  <xsl:template name="crowd-meetings">
    <xsl:for-each select="$crowds">
      <xsl:variable name="crowd" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="crowd-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
      <xsl:variable name="lines">
        <xsl:for-each select="collisions/collision">
          <xsl:variable name="rule" select="." />
          <xsl:variable name="mine"><xsl:apply-templates select="*" mode="crowd-rule"><xsl:with-param name="one" select="$one" /></xsl:apply-templates></xsl:variable>
          <xsl:variable name="then"><xsl:for-each select="exsl:node-set($mine)/line[. != '']"><xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if><xsl:value-of select="." /></xsl:for-each></xsl:variable>
          <xsl:choose>
            <!-- one another: the rule for each of the two -->
            <xsl:when test="@class = $crowd/@class">
              <xsl:variable name="theirs"><xsl:apply-templates select="*" mode="crowd-rule"><xsl:with-param name="one" select="'other'" /></xsl:apply-templates></xsl:variable>
              <line><xsl:value-of select="concat('for (', $type, '&amp; other : ', $named, ')')" /></line>
              <line>{</line>
              <line depth="1">
                <xsl:value-of select="concat('if (&amp;other != &amp;', $one, ' &amp;&amp; other.inPlay &amp;&amp; touching(', $one, ', other)) { ', $then)" />
                <xsl:for-each select="exsl:node-set($theirs)/line[. != '']"><xsl:value-of select="concat(' ', .)" /></xsl:for-each>
                <xsl:text> }</xsl:text>
              </line>
              <line>}</line>
            </xsl:when>
            <!-- what is fired: each of it, taken away when the rule does -->
            <xsl:when test="$fired[@name = $rule/@object or ($rule/@class and @class = $rule/@class)]">
              <xsl:for-each select="$fired[@name = $rule/@object or ($rule/@class and @class = $rule/@class)]">
                <xsl:variable name="shot"><xsl:call-template name="object-name" /></xsl:variable>
                <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="." /></xsl:call-template></xsl:variable>
                <xsl:choose>
                  <xsl:when test="$rule/despawn/@object = @name">
                    <line><xsl:value-of select="concat('for (auto ', $shot, ' = ', $list, '.begin(); ', $shot, ' != ', $list, '.end();)')" /></line>
                    <line>{</line>
                    <line depth="1"><xsl:value-of select="concat('if (', $one, '.inPlay &amp;&amp; touching(', $one, ', *', $shot, '))')" /></line>
                    <line depth="1">{</line>
                    <xsl:for-each select="exsl:node-set($mine)/line[. != '']"><line depth="2"><xsl:value-of select="." /></line></xsl:for-each>
                    <line depth="2"><xsl:value-of select="concat($shot, ' = ', $list, '.erase(', $shot, ');')" /></line>
                    <line depth="1">}</line>
                    <line depth="1"><xsl:value-of select="concat('else { ++', $shot, '; }')" /></line>
                    <line>}</line>
                  </xsl:when>
                  <xsl:otherwise>
                    <line><xsl:value-of select="concat('for (const Thing&amp; ', $shot, ' : ', $list, ')')" /></line>
                    <line>{</line>
                    <line depth="1"><xsl:value-of select="concat('if (touching(', $one, ', ', $shot, ')) { ', $then, ' }')" /></line>
                    <line>}</line>
                  </xsl:otherwise>
                </xsl:choose>
              </xsl:for-each>
            </xsl:when>
            <xsl:otherwise>
              <xsl:for-each select="$room-lists[@class = $rule/@class]">
                <line>
                  <xsl:value-of select="concat('if (touchingAny(', $one, ', ')" />
                  <xsl:call-template name="object-name" />
                  <xsl:value-of select="concat(')) { ', $then, ' }')" />
                </line>
              </xsl:for-each>
              <xsl:call-template name="thing-lines">
                <xsl:with-param name="things" select="$things[(@name | parent::group/@name) = $rule/@object or ($rule/@class and (@class | parent::group/@class) = $rule/@class)]" />
                <xsl:with-param name="one">
                  <xsl:call-template name="camel"><xsl:with-param name="name" select="($rule/@class | $rule/@object)[1]" /></xsl:call-template>
                </xsl:with-param>
                <xsl:with-param name="test" select="concat('touching(', $one, ', @)')" />
                <xsl:with-param name="then" select="$then" />
              </xsl:call-template>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
      </xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $named, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (!', $one, '.inPlay) { continue; }&#10;')" />
      <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($lines)/line" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;std::erase_if(', $named, ', [](const ', $type, '&amp; ', $one, ') { return !', $one, '.inPlay; });&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- A verb of a crowd's rule on meeting, for the one it is of. -->
  <xsl:template match="trigger" mode="crowd-rule">
    <xsl:param name="one" />
    <line>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@action" /></xsl:call-template>
      <xsl:value-of select="concat('(', $one, ');')" />
    </line>
  </xsl:template>
  <xsl:template match="reverse" mode="crowd-rule">
    <xsl:param name="one" />
    <line><xsl:value-of select="concat($one, '.velocity = -', $one, '.velocity;')" /></line>
  </xsl:template>
  <!-- (taking away what is fired is the loop's) -->
  <xsl:template match="despawn" mode="crowd-rule" />

  <!-- main.cpp: each room map's list, and each crowd in its kind's colours, its picture by the time they take turns -->
  <xsl:template name="room-map-draw-lines">
    <xsl:for-each select="group">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="singular"><xsl:with-param name="name" select="$named" /></xsl:call-template></xsl:variable>
      <xsl:variable name="color">
        <!-- a colour each room gives it of its own: that there -->
        <xsl:for-each select="room">
          <xsl:text>game.room == </xsl:text>
          <xsl:call-template name="room-name"><xsl:with-param name="room" select="@name" /></xsl:call-template>
          <xsl:text> ? </xsl:text>
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(color)" /></xsl:call-template>
          <xsl:text> : </xsl:text>
        </xsl:for-each>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template>
      </xsl:variable>
      <xsl:variable name="hue">
        <xsl:choose>
          <xsl:when test="room"><xsl:value-of select="concat($one, 'Color')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$color" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:if test="room">
        <line><xsl:value-of select="concat('const sf::Color ', $hue, ' = ', $color, ';')" /></line>
      </xsl:if>
      <xsl:choose>
        <xsl:when test="normalize-space(dark) = 'unlit'">
          <line><xsl:value-of select="concat('for (const Thing&amp; ', $one, ' : game.', $named, ')')" /></line>
          <line>{</line>
          <line depth="1"><xsl:value-of select="concat('if (game.lit(', $one, ')) { ', $canvas-name, '.box(', $one, '.position, ', $one, '.size, ', $hue, '); }')" /></line>
          <line>}</line>
        </xsl:when>
        <xsl:otherwise>
          <line><xsl:value-of select="concat('for (const Thing&amp; ', $one, ' : game.', $named, ') { ', $canvas-name, '.box(', $one, '.position, ', $one, '.size, ', $hue, '); }')" /></line>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="crowd-palettes-name">
    <xsl:call-template name="crowd-one" />
    <xsl:text>Colors</xsl:text>
  </xsl:template>

  <!-- const Colors robotColors[]: a kind's colours, in the kinds' order -->
  <xsl:template name="crowd-palettes">
    <xsl:for-each select="$crowds">
      <xsl:variable name="crowd" select="." />
      <xsl:variable name="bitmap" select="$pictures[@name = $crowd/sprite[1]/bitmap/@from]" />
      <xsl:text>&#9;const Colors </xsl:text>
      <xsl:call-template name="crowd-palettes-name" />
      <xsl:choose>
        <xsl:when test="group">
          <xsl:text>[]{ </xsl:text>
          <xsl:for-each select="group">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:text>{ </xsl:text>
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space((sprite[1]/bitmap/color | $bitmap/color[not(@char)])[1])" /></xsl:call-template>
            <xsl:text>, {} }</xsl:text>
          </xsl:for-each>
          <xsl:text> }; // a kind's&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>{ </xsl:text>
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($bitmap/color[not(@char)])" /></xsl:call-template>
          <xsl:text>, {} };&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="crowd-draw-lines">
    <xsl:variable name="crowd" select="." />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="crowd-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="crowd-one" /></xsl:variable>
    <xsl:variable name="palette"><xsl:call-template name="crowd-palettes-name" /></xsl:variable>
    <xsl:variable name="frames" select="animation/frame" />
    <xsl:variable name="look">
      <xsl:choose>
        <xsl:when test="$frames">
          <xsl:for-each select="$frames[position() &gt; 1]">
            <xsl:value-of select="concat($one, 'Frame == ', position(), ' ? ')" />
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $crowd/sprite[@name = current()/@sprite]/bitmap/@from]" /></xsl:call-template>
            <xsl:text> : </xsl:text>
          </xsl:for-each>
          <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $crowd/sprite[@name = $frames[1]/@sprite]/bitmap/@from]" /></xsl:call-template>
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $crowd/sprite[1]/bitmap/@from]" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$frames">
      <line>
        <xsl:value-of select="concat('const int ', $one, 'Frame = static_cast&lt;int&gt;(game.', $named, 'Time / ')" />
        <xsl:call-template name="float-literal"><xsl:with-param name="number" select="number(animation/seconds)" /></xsl:call-template>
        <xsl:if test="floor(number(animation/seconds)) = number(animation/seconds)">.0f</xsl:if>
        <xsl:value-of select="concat(') % ', count($frames), ';')" />
      </line>
    </xsl:if>
    <line>
      <xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $named, ') { ', $canvas-name, '.pixels(', $look, ', ', $one, '.position, ', $one, '.size, ', $palette)" />
      <xsl:if test="group"><xsl:value-of select="concat('[static_cast&lt;std::size_t&gt;(', $one, '.kind)]')" /></xsl:if>
      <xsl:text>); }</xsl:text>
    </line>
  </xsl:template>
</xsl:stylesheet>
