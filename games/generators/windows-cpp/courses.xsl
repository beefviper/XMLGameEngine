<?xml version="1.0" encoding="UTF-8"?>
<!-- courses.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 5, 2026 -->

<!-- A course (Putt Park): a scene's own thing drawn as lines and met by
     its pixels (kinds.xsl, $courses). Written out, it is a list of walls,
     each a line from one place to another, each scene its own (scenes.xsl);
     a round thing meets a wall within half the wall's thickness, and goes
     off it the way out from the nearest point of it:

       for (const Wall& wall : course)
       {
           if (touchingWall(ball, wall)) { bounceOff(ball, awayFrom(wall, ball), 0.8f); }
       }

     The pieces a scene takes by from= are lists of Things (posts), and a
     round thing goes off a round one the way out from its middle. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- courseThickness -->
  <xsl:template name="thickness-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' thickness')" /></xsl:call-template>
  </xsl:template>

  <!-- A wall, and how thick each course's walls are, for the header. -->
  <xsl:template name="course-constants">
    <xsl:if test="$courses">
      <xsl:text>
	// A wall of a course: a line from one place to another.
	struct Wall
	{
		sf::Vector2f from;
		sf::Vector2f to;
	};
</xsl:text>
      <xsl:for-each select="$courses">
        <xsl:text>&#9;constexpr float </xsl:text>
        <xsl:call-template name="thickness-name" />
        <xsl:value-of select="concat(' = ', normalize-space(sprite/line[1]/thickness), '; // how thick its walls are&#10;')" />
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- The game's lists of them: std::vector<Wall> course; std::vector<Thing> posts; -->
  <xsl:template name="course-members">
    <xsl:for-each select="$courses">
      <xsl:text>&#9;&#9;std::vector&lt;Wall&gt; </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$scene-lists">
      <xsl:text>&#9;&#9;std::vector&lt;Thing&gt; </xsl:text>
      <xsl:call-template name="scene-list-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The helpers they need, as parts of the helpers' namespace. -->
  <xsl:template name="course-helpers">
    <xsl:if test="$courses">
      <part>		// The point of a wall nearest to a place.
		sf::Vector2f nearestOn(const Wall&amp; wall, sf::Vector2f place)
		{
			const sf::Vector2f along = wall.to - wall.from;
			const float length = along.x * along.x + along.y * along.y;
			const float share = length == 0 ? 0 : ((place.x - wall.from.x) * along.x + (place.y - wall.from.y) * along.y) / length;
			return wall.from + along * std::clamp(share, 0.0f, 1.0f);
		}
</part>
      <xsl:for-each select="$courses">
        <xsl:variable name="thickness"><xsl:call-template name="thickness-name" /></xsl:variable>
        <part>
          <xsl:value-of select="concat('&#9;&#9;// A round thing over a wall of the ', @name, ', as thick as its walls are.&#10;')" />
          <xsl:text>		bool touchingWall(const Thing&amp; thing, const Wall&amp; wall)
		{
			const sf::Vector2f apart = middleOf(thing) - nearestOn(wall, middleOf(thing));
</xsl:text>
          <xsl:value-of select="concat('&#9;&#9;&#9;const float reach = (thing.size.x + ', $thickness, ') / 2;&#10;')" />
          <xsl:text>			return apart.x * apart.x + apart.y * apart.y &lt; reach * reach;
		}
</xsl:text>
        </part>
      </xsl:for-each>
      <part>		// The way out from a wall to a thing, one long; none when it is on the line.
		sf::Vector2f awayFrom(const Wall&amp; wall, const Thing&amp; thing)
		{
			const sf::Vector2f apart = middleOf(thing) - nearestOn(wall, middleOf(thing));
			const float distance = std::hypot(apart.x, apart.y);
			return distance == 0 ? sf::Vector2f{} : apart / distance;
		}
</part>
    </xsl:if>
    <xsl:if test="$round-bounces">
      <part>		// The way out from a round thing's middle to another's, one long.
		sf::Vector2f awayFrom(const Thing&amp; round, const Thing&amp; thing)
		{
			const sf::Vector2f apart = middleOf(thing) - middleOf(round);
			const float distance = std::hypot(apart.x, apart.y);
			return distance == 0 ? sf::Vector2f{} : apart / distance;
		}
</part>
    </xsl:if>
    <xsl:if test="$courses or $round-bounces">
      <part>		// Off what it met, `out` the way out of it, if it is going into it: its
		// speed that way turned round, keeping `share` of it.
		void bounceOff(Thing&amp; thing, sf::Vector2f out, float share)
		{
			const float into = thing.velocity.x * out.x + thing.velocity.y * out.y;
			if (into &lt; 0) { thing.velocity -= out * (into * (1 + share)); }
		}
</part>
    </xsl:if>
  </xsl:template>

  <!-- A course drawn, a wall at a time. -->
  <xsl:template name="course-draw-lines">
    <xsl:param name="in" />
    <xsl:param name="box" />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="thickness"><xsl:call-template name="thickness-name" /></xsl:variable>
    <line>
      <xsl:value-of select="concat('for (const Wall&amp; wall : ', $in, $named, ') { ', $box, 'wall.from, wall.to, ', $thickness, ', ')" />
      <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/line[1]/color)" /></xsl:call-template>
      <xsl:text>); }</xsl:text>
    </line>
  </xsl:template>
</xsl:stylesheet>
