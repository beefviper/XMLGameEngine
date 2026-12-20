<?xml version="1.0" encoding="UTF-8"?>
<!-- tracks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 4, 2026 -->

<!-- A track (Speedway): a map of ground, not cells (kinds.xsl,
     $ground-maps), a tile a letter; things with a wheel's <grip>; and
     things that fly a <path> round and round. Written out, the rows are
     the track, the ground under a car is read from them, the walls are a
     list made from them, and a path is a table of legs:

       const Ground p1Ground = groundUnder(p1, { tarmac, hold });
       p1.velocity *= std::pow(0.5f, elapsed / p1Ground.drag);
       grip(p1, p1.heading, p1Ground.grip, elapsed);
       follow(cpu1, outerPath, elapsed); -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- the paths things fly -->
  <xsl:variable name="flown" select="/game/paths/path[@name = $followers/timers/timer/follow/@path]" />

  <!-- trackRows, outerPath -->
  <xsl:template name="rows-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' rows')" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="path-name">
    <xsl:param name="path" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($path, ' path')" /></xsl:call-template>
  </xsl:template>

  <!-- The track's rows and size, and the paths, for the header. -->
  <xsl:template name="track-constants">
    <xsl:for-each select="$ground-maps">
      <xsl:variable name="map"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ', a tile a letter:')" />
      <xsl:for-each select="group">
        <xsl:if test="position() &gt; 1">,</xsl:if>
        <xsl:value-of select="concat(' ', @char, ' ', @name)" />
      </xsl:for-each>
      <xsl:text>.&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;constexpr sf::Vector2f ', $map, 'Tile{ ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/width" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/height" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text> }; // a tile's size&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;constexpr sf::Vector2f ', $map, 'Position{ ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text> }; // its top left&#10;&#9;inline const std::vector&lt;std::string&gt; </xsl:text>
      <xsl:call-template name="rows-name" />
      <xsl:text>{&#10;</xsl:text>
      <xsl:for-each select="row">
        <xsl:value-of select="concat('&#9;&#9;&quot;', normalize-space(.), '&quot;,&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$flown">
      <xsl:text>
	// A path flown round and round: its speed, and its legs, each so far
	// across and down from where the leg began.
	struct Path
	{
		float speed;
		std::vector&lt;sf::Vector2f&gt; legs;
	};
</xsl:text>
      <xsl:for-each select="$flown">
        <xsl:text>&#9;inline const Path </xsl:text>
        <xsl:call-template name="path-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="speed" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, {</xsl:text>
        <xsl:for-each select="step">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:text> { </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="x" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:text>, </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="y" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:text> }</xsl:text>
        </xsl:for-each>
        <xsl:text> } };&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- A follower's place on its path, in its record. -->
  <xsl:template name="follower-fields">
    <xsl:if test="count(. | $followers) = count($followers)">
      <xsl:text>&#9;&#9;std::size_t leg{ 0 }; // the leg of its path it is on&#10;</xsl:text>
      <xsl:text>&#9;&#9;sf::Vector2f legLeft; // how far it has still to go on that leg&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="follower-start">
    <xsl:param name="thing" />
    <xsl:if test="count(. | $followers) = count($followers)">
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.leg = 0;&#10;&#9;&#9;', $thing, '.legLeft = ')" />
      <xsl:call-template name="path-name"><xsl:with-param name="path" select="timers/timer/follow/@path" /></xsl:call-template>
      <xsl:text>.legs[0];&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- startBarriers(): a wall of the track for each of its letter. -->
  <xsl:template name="ground-walls-start">
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="map"><xsl:call-template name="camel"><xsl:with-param name="name" select="../@name" /></xsl:call-template></xsl:variable>
    <xsl:variable name="rows"><xsl:for-each select=".."><xsl:call-template name="rows-name" /></xsl:for-each></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// The ', @name, ', a tile each where the ', ../@name, ' has a ', $quote, @char, $quote, '.&#10;&#9;void ', $class, '::')" />
    <xsl:call-template name="start-name" />
    <xsl:text>()&#10;&#9;{&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;', $named, '.clear();&#10;')" />
    <xsl:if test="velocity">
      <xsl:text>&#9;&#9;const sf::Vector2f size</xsl:text>
      <xsl:call-template name="size" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#9;&#9;for (std::size_t row = 0; row &lt; ', $rows, '.size(); ++row)&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;for (std::size_t column = 0; column &lt; ', $rows, '[row].size(); ++column)&#10;&#9;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $rows, '[row][column] != ', $quote, @char, $quote, ') { continue; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const sf::Vector2f corner{ static_cast&lt;float&gt;(column) * ', $map, 'Tile.x, static_cast&lt;float&gt;(row) * ', $map, 'Tile.y };&#10;')" />
    <xsl:choose>
      <!-- moving: its own size in the middle of its tile -->
      <xsl:when test="velocity">
        <xsl:variable name="velocity"><xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /><xsl:with-param name="self" select="." /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $named, '.push_back({ ', $map, 'Position + corner + (', $map, 'Tile - size) / 2.0f, ', $velocity, ', size });&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $named, '.push_back({ ', $map, 'Position + corner, {}, ', $map, 'Tile });&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
    <xsl:for-each select="timers/timer">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="wall-timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select=".." /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- Walls of a map that turn round together, every so long. -->
  <xsl:template name="wall-timer-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until ', ../../@name, ' ', local-name(*[not(self::every)][1]))" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="wall-timer-fields">
    <xsl:for-each select="$ground-maps/group/timers/timer">
      <xsl:text>&#9;&#9;float </xsl:text>
      <xsl:call-template name="wall-timer-name" />
      <xsl:value-of select="concat('{ 0 }; // until the ', ../../@name, ' turn round&#10;')" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="wall-timer-lines">
    <xsl:for-each select="$ground-maps/group/timers/timer">
      <xsl:variable name="timer"><xsl:call-template name="wall-timer-name" /></xsl:variable>
      <xsl:variable name="list"><xsl:for-each select="../.."><xsl:call-template name="object-name" /></xsl:for-each></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $timer, ' -= elapsed;&#10;&#9;&#9;while (', $timer, ' &lt;= 0)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;for (Thing&amp; ', ../../@class, ' : ', $list, ') { ', ../../@class, '.velocity = -', ../../@class, '.velocity; }&#10;&#9;&#9;&#9;', $timer, ' += ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="../.." /></xsl:call-template>
      <xsl:text>;&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The frame's share for gripping things and followers: the ground's
       drag and grip, or the way along the path. -->
  <xsl:template name="track-lines">
    <xsl:if test="$grippers">
      <xsl:text>&#9;&#9;// the ground under each: its drag and grip there, else its own&#10;</xsl:text>
      <xsl:for-each select="$grippers">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;const Ground ', $thing, 'Ground = ')" />
        <xsl:choose>
          <xsl:when test="$ground-maps/group/surface">
            <xsl:value-of select="concat('groundUnder(', $thing, ', { ')" />
          </xsl:when>
          <xsl:otherwise><xsl:text>{ </xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="value"><xsl:with-param name="node" select="drag" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="grip" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> }</xsl:text>
        <xsl:if test="$ground-maps/group/surface">)</xsl:if>
        <xsl:text>;&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;', $thing, '.velocity *= std::pow(0.5f, elapsed / ', $thing, 'Ground.drag);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;grip(', $thing, ', ', $thing, '.heading, ', $thing, 'Ground.grip, elapsed);&#10;')" />
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$followers">
      <xsl:text>&#9;&#9;// round their paths, facing the way they go&#10;</xsl:text>
      <xsl:for-each select="$followers">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;follow(', $thing, ', ')" />
        <xsl:call-template name="path-name"><xsl:with-param name="path" select="timers/timer/follow/@path" /></xsl:call-template>
        <xsl:text>, elapsed);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- The helpers the track needs, as parts of the helpers' namespace. -->
  <xsl:template name="track-helpers">
    <xsl:if test="$grippers">
      <part>		// How a thing goes over some ground: how soon its speed halves, and how
		// soon its speed across the way it points does.
		struct Ground
		{
			float drag;
			float grip;
		};
</part>
    </xsl:if>
    <xsl:for-each select="$ground-maps[group/surface]">
      <xsl:variable name="map"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:variable name="rows"><xsl:call-template name="rows-name" /></xsl:variable>
      <part>
        <xsl:value-of select="concat('&#9;&#9;// The ground of the ', @name, ' under a thing', $quote, 's middle; `own` off it, or where it is none.&#10;')" />
        <xsl:text>		Ground groundUnder(const Thing&amp; thing, Ground own)
		{
</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;&#9;const sf::Vector2f middle = thing.position + thing.size / 2.0f - ', $map, 'Position;&#10;')" />
        <xsl:text>			if (middle.x &lt; 0 || middle.y &lt; 0) { return own; }
</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;&#9;const auto row = static_cast&lt;std::size_t&gt;(middle.y / ', $map, 'Tile.y);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;const auto column = static_cast&lt;std::size_t&gt;(middle.x / ', $map, 'Tile.x);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;if (row &gt;= ', $rows, '.size() || column &gt;= ', $rows, '[row].size()) { return own; }&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;switch (', $rows, '[row][column])&#10;&#9;&#9;&#9;{&#10;')" />
        <xsl:for-each select="group[surface]">
          <xsl:value-of select="concat('&#9;&#9;&#9;case ', $quote, @char, $quote, ': return { ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="surface/drag" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:text>, </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="surface/grip" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:value-of select="concat(' }; // ', @name, '&#10;')" />
        </xsl:for-each>
        <xsl:text>			default: return own;
			}
		}
</xsl:text>
      </part>
    </xsl:for-each>
    <xsl:if test="$grippers">
      <part>		// A wheel's grip: its speed across the way it points halved in
		// `halfLife` seconds, so it goes where it points and slides when the
		// grip is long.
		void grip(Thing&amp; thing, float heading, float halfLife, float elapsed)
		{
			const sf::Vector2f way = pointing(heading);
			const float along = thing.velocity.x * way.x + thing.velocity.y * way.y;
			const sf::Vector2f across = thing.velocity - way * along;
			thing.velocity = way * along + across * std::pow(0.5f, elapsed / halfLife);
		}
</part>
    </xsl:if>
    <xsl:if test="$followers">
      <xsl:variable name="type"><xsl:call-template name="type-name"><xsl:with-param name="object" select="$followers[1]" /></xsl:call-template></xsl:variable>
      <part>
        <xsl:text>		// Along a path at its speed: a corner reached in this step is passed,
		// the thing put on it and the rest of the step along the next leg,
		// round again after the last.
		void follow(</xsl:text>
        <xsl:value-of select="$type" />
        <xsl:text>&amp; thing, const Path&amp; path, float elapsed)
		{
			float step = path.speed * elapsed;
			while (std::hypot(thing.legLeft.x, thing.legLeft.y) &lt;= step)
			{
				step -= std::hypot(thing.legLeft.x, thing.legLeft.y);
				thing.position += thing.legLeft;
				thing.leg = (thing.leg + 1) % path.legs.size();
				thing.legLeft = path.legs[thing.leg];
			}
			const sf::Vector2f way = thing.legLeft / std::hypot(thing.legLeft.x, thing.legLeft.y);
			thing.legLeft -= way * step;
			thing.velocity = elapsed &gt; 0 ? way * (step / elapsed) : sf::Vector2f{};
			thing.heading = headingOf(way);
		}
</xsl:text>
      </part>
    </xsl:if>
  </xsl:template>

  <!-- drawTrack(picture): the track, a tile at a time in its ground's colour. -->
  <xsl:template name="track-drawings">
    <xsl:for-each select="$ground-maps[not(group/velocity)]">
      <xsl:variable name="map"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:variable name="rows"><xsl:call-template name="rows-name" /></xsl:variable>
      <xsl:variable name="draw"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('draw ', @name)" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ', a tile at a time in its ground', $quote, 's colour.&#10;&#9;void ', $draw, '(')" />
      <xsl:choose>
        <xsl:when test="$texts-drawn">Picture&amp; picture</xsl:when>
        <xsl:otherwise>sf::RenderWindow&amp; window</xsl:otherwise>
      </xsl:choose>
      <xsl:text>)&#10;&#9;{&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;for (std::size_t row = 0; row &lt; ', $rows, '.size(); ++row)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;for (std::size_t column = 0; column &lt; ', $rows, '[row].size(); ++column)&#10;&#9;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const sf::Vector2f corner = ', $map, 'Position + sf::Vector2f{ static_cast&lt;float&gt;(column) * ', $map, 'Tile.x, static_cast&lt;float&gt;(row) * ', $map, 'Tile.y };&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;switch (', $rows, '[row][column])&#10;&#9;&#9;&#9;&#9;{&#10;')" />
      <xsl:for-each select="group">
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;case ', $quote, @char, $quote, ': ', $box, 'corner, ', $map, 'Tile, ')" />
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template>
        <xsl:text>); break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;&#9;&#9;default: break;&#10;&#9;&#9;&#9;&#9;}&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
