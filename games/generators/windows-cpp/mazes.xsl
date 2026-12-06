<?xml version="1.0" encoding="UTF-8"?>
<!-- mazes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Walkers of a room map's tiles (Dark Manor's rats and moths) written
     out. Each keeps to the middle of its lane and, in the middle of a
     tile, takes a way that is open: the one on the shortest way round the
     walls to what it hunts (<hunt><search /></hunt>), or any but back
     (<wander>). Its way is its velocity, so nothing else is kept: one that
     stands still sets off from the middle of its tile. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- what walks a room map, told how once as it starts -->
  <xsl:variable name="walkers" select="$things[maze]" />
  <!-- the map they walk: one -->
  <xsl:variable name="walked" select="$room-maps[@name = $walkers[1]/maze/@map]" />
  <!-- the letters of its tiles that are walls to them -->
  <xsl:variable name="maze-walls" select="$walked//group[@char][(ancestor-or-self::group/@class)[last()] = $walkers[1]/maze/wall/@class]" />

  <!-- covered: walking a map of the rooms, past walls of a class; its way
       told once as it starts, by a <hunt> by the shortest way or a <wander> -->
  <xsl:template match="object/maze" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'map'] or *[not(self::wall)] or wall[@*[local-name() != 'class'] or node()] or not($room-maps[@name = current()/@map])
        or count(../timers/timer) != 1 or ../timers/timer[@* or not(after) or normalize-space(after) != '0' or count(*) != 2 or not(hunt or wander)]
        or ../maze[count(. | current()) != 1] or count(.. | $things) != count($things)
        or $walkers/maze[@map != current()/@map or wall/@class != current()/wall/@class]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;maze&gt; other than of a map of the rooms, its way told once as it starts'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object[maze]/timers/timer" mode="covers" priority="3">
    <xsl:apply-templates select="hunt | wander" mode="covers" />
  </xsl:template>
  <xsl:template match="object[maze]/timers/timer/hunt" mode="covers" priority="2">
    <xsl:if test="*[not(self::search)] or not(search) or not($things[@name = current()/@object]) or string(number(normalize-space(text()))) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;hunt&gt; other than of a thing by the shortest way, at a number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object[maze]/timers/timer/wander" mode="covers" priority="2">
    <xsl:if test="@* or * or string(number(.)) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;wander&gt; other than at a number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template name="maze-private">
    <xsl:if test="$walkers">
      <part>
        <xsl:text>		void walk(Thing&amp; walker, float speed, const Thing* hunted, float elapsed);
		std::optional&lt;sf::Vector2f&gt; wayOn(sf::Vector2i from, sf::Vector2f now, const Thing* hunted);
		std::vector&lt;int&gt; stepsTo(sf::Vector2i to) const;
		bool wallAt(sf::Vector2i at) const;
		sf::Vector2i tileOf(sf::Vector2f point) const;
</xsl:text>
      </part>
    </xsl:if>
  </xsl:template>

  <xsl:template name="maze-functions">
    <xsl:if test="$walkers">
      <xsl:variable name="map"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$walked" /></xsl:call-template></xsl:variable>
      <xsl:variable name="room" select="'[static_cast&lt;std::size_t&gt;(room)]'" />
      <xsl:value-of select="concat('&#10;&#9;// Walks `walker` through the halls at `speed`: down the middle of its lane, its way chosen in the middle of each tile.&#10;&#9;void ', $class, '::walk(Thing&amp; walker, float speed, const Thing* hunted, float elapsed)&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const sf::Vector2i on = tileOf(walker.position + walker.size / 2.0f);&#10;&#9;&#9;const sf::Vector2f lane = ', $map, 'Position + sf::Vector2f{ (static_cast&lt;float&gt;(on.x) + 0.5f) * ', $map, 'Tile.x, (static_cast&lt;float&gt;(on.y) + 0.5f) * ', $map, 'Tile.y };&#10;')" />
      <xsl:text>		const sf::Vector2f now{ walker.velocity.x &gt; 0 ? 1.0f : walker.velocity.x &lt; 0 ? -1.0f : 0.0f, walker.velocity.y &gt; 0 ? 1.0f : walker.velocity.y &lt; 0 ? -1.0f : 0.0f };
		float ahead = 0; // how far on the middle of the tile is
		if (now != sf::Vector2f{})
		{
			if (now.x != 0) { walker.position.y = lane.y - walker.size.y / 2.0f; }
			else { walker.position.x = lane.x - walker.size.x / 2.0f; }
			const sf::Vector2f middle = walker.position + walker.size / 2.0f;
			ahead = (lane.x - middle.x) * now.x + (lane.y - middle.y) * now.y;
			if (ahead &lt; 0 || ahead &gt;= speed * elapsed) // not this step
			{
				walker.velocity = now * speed;
				return;
			}
		}
		const std::optional&lt;sf::Vector2f&gt; way = wayOn(on, now, hunted);
		if (!way) // nowhere to go: it stands in the middle
		{
			walker.position = lane - walker.size / 2.0f;
			walker.velocity = {};
			return;
		}
		walker.position = lane - walker.size / 2.0f - *way * ahead; // round the corner at the middle
		walker.velocity = *way * speed;
	}
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// The way on from tile `from` of those open, never back unless it must: the first on the shortest way to what it hunts, or any.&#10;&#9;std::optional&lt;sf::Vector2f&gt; ', $class, '::wayOn(sf::Vector2i from, sf::Vector2f now, const Thing* hunted)&#10;&#9;{&#10;')" />
      <xsl:text>		static const sf::Vector2i ways[]{ { 0, -1 }, { -1, 0 }, { 0, 1 }, { 1, 0 } }; // up, left, down, right: a tie goes to the first
		const sf::Vector2i back{ -static_cast&lt;int&gt;(now.x), -static_cast&lt;int&gt;(now.y) };
		std::vector&lt;sf::Vector2i&gt; open;
		for (const sf::Vector2i way : ways)
		{
			if ((way != back || now == sf::Vector2f{}) &amp;&amp; !wallAt(from + way)) { open.push_back(way); }
		}
		if (open.empty())
		{
			if (now == sf::Vector2f{} || wallAt(from + back)) { return std::nullopt; }
			open.push_back(back); // a dead end: it turns round
		}
		sf::Vector2i chosen = open.front();
		if (!hunted) { chosen = open[static_cast&lt;std::size_t&gt;(between(0, static_cast&lt;float&gt;(open.size()) - 0.001f))]; }
		else
		{
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;const std::size_t columns = ', $map, 'Rows', $room, '[0].size();&#10;')" />
      <xsl:text>			const std::vector&lt;int&gt; steps = stepsTo(tileOf(hunted-&gt;position + hunted-&gt;size / 2.0f));
			int fewest = -1;
			for (const sf::Vector2i way : open)
			{
				const sf::Vector2i next = from + way;
				const int count = steps[static_cast&lt;std::size_t&gt;(next.y) * columns + static_cast&lt;std::size_t&gt;(next.x)];
				if (count &gt;= 0 &amp;&amp; (fewest &lt; 0 || count &lt; fewest))
				{
					chosen = way;
					fewest = count;
				}
			}
		}
		return sf::Vector2f{ static_cast&lt;float&gt;(chosen.x), static_cast&lt;float&gt;(chosen.y) };
	}
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// How many steps each tile of the room is from `to`, row by row, going round the walls; -1 for one it cannot reach.&#10;&#9;std::vector&lt;int&gt; ', $class, '::stepsTo(sf::Vector2i to) const&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const std::vector&lt;std::string&gt;&amp; rows = ', $map, 'Rows', $room, ';&#10;')" />
      <xsl:text>		const int columns = static_cast&lt;int&gt;(rows[0].size());
		std::vector&lt;int&gt; steps(rows.size() * rows[0].size(), -1);
		const auto index = [columns](sf::Vector2i at) { return static_cast&lt;std::size_t&gt;(at.y * columns + at.x); };
		std::deque&lt;sf::Vector2i&gt; next{ to };
		steps[index(to)] = 0;
		while (!next.empty())
		{
			const sf::Vector2i at = next.front();
			next.pop_front();
			for (const sf::Vector2i way : { sf::Vector2i{ 0, -1 }, sf::Vector2i{ -1, 0 }, sf::Vector2i{ 0, 1 }, sf::Vector2i{ 1, 0 } })
			{
				const sf::Vector2i on = at + way;
				if (wallAt(on) || steps[index(on)] &gt;= 0) { continue; }
				steps[index(on)] = steps[index(at)] + 1;
				next.push_back(on);
			}
		}
		return steps;
	}
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// Whether tile `at` of the room is a wall to a walker, or off the map.&#10;&#9;bool ', $class, '::wallAt(sf::Vector2i at) const&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const std::vector&lt;std::string&gt;&amp; rows = ', $map, 'Rows', $room, ';&#10;')" />
      <xsl:text>		if (at.x &lt; 0 || at.y &lt; 0 || at.y &gt;= static_cast&lt;int&gt;(rows.size()) || at.x &gt;= static_cast&lt;int&gt;(rows[0].size())) { return true; }
		const char letter = rows[static_cast&lt;std::size_t&gt;(at.y)][static_cast&lt;std::size_t&gt;(at.x)];
		return </xsl:text>
      <xsl:for-each select="$maze-walls">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:value-of select="concat('letter == ', $quote, @char, $quote)" />
      </xsl:for-each>
      <xsl:text>;
	}
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// The tile of the room `point` is on.&#10;&#9;sf::Vector2i ', $class, '::tileOf(sf::Vector2f point) const&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;return { static_cast&lt;int&gt;(std::floor((point.x - ', $map, 'Position.x) / ', $map, 'Tile.x)), static_cast&lt;int&gt;(std::floor((point.y - ', $map, 'Position.y) / ', $map, 'Tile.y)) };&#10;&#9;}&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- in the frame, before anything moves: each walker in play, its way -->
  <xsl:template name="maze-walk-lines">
    <xsl:if test="$walkers">
      <xsl:text>		// through the halls
</xsl:text>
      <xsl:for-each select="$walkers">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="steer" select="timers/timer/*[self::hunt or self::wander]" />
        <xsl:value-of select="concat('&#9;&#9;if (', $named, '.inPlay) { walk(', $named, ', ')" />
        <xsl:call-template name="float-value"><xsl:with-param name="node" select="$steer/text()[normalize-space()]" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:choose>
          <xsl:when test="$steer/self::hunt">
            <xsl:text>&amp;</xsl:text>
            <xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $steer/@object]" /></xsl:call-template>
          </xsl:when>
          <xsl:otherwise>nullptr</xsl:otherwise>
        </xsl:choose>
        <xsl:text>, elapsed); }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
