<?xml version="1.0" encoding="UTF-8"?>
<!-- courses.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 5, 2026 -->

<!-- A course (Putt Park), windows-cpp-shape's courses.xsl written as JavaScript:
     a list of walls, each a line from one place to another, each scene its
     own (scenes.xsl); a round thing meets a wall within half the wall's
     thickness, and goes off it the way out from the nearest point of it:

       for (const wall of course) {
           if (touchingWall(ball, wall)) { bounceOff(ball, awayFrom(wall, ball), 0.8); }
       }

     The pieces a scene takes by from= are lists of things (posts), and a
     round thing goes off a round one the way out from its middle. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- courseThickness -->
  <xsl:template name="thickness-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' thickness')" /></xsl:call-template>
  </xsl:template>

  <!-- How thick each course's walls are. -->
  <xsl:template name="course-constants">
    <xsl:for-each select="$courses">
      <xsl:if test="position() = 1"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:text>const </xsl:text>
      <xsl:call-template name="thickness-name" />
      <xsl:value-of select="concat(' = ', normalize-space(sprite/line[1]/thickness), '; // how thick its walls are&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- The game's lists of them, the first scene's: let course = holes[0].course; -->
  <xsl:template name="course-lets">
    <xsl:for-each select="$courses">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('let ', $named, ' = ', $scene-list, '[0].', $named, '; // its walls, each from one place to another&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$scene-lists">
      <xsl:variable name="named"><xsl:call-template name="scene-list-name" /></xsl:variable>
      <xsl:value-of select="concat('let ', $named, ' = ', $scene-list, '[0].', $named, ';&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- The helpers they need, as parts of the helpers. -->
  <xsl:template name="course-helpers">
    <xsl:if test="$courses">
      <part>// The point of a wall nearest to a place.
function nearestOn(wall, place) {
	const along = { x: wall.to.x - wall.from.x, y: wall.to.y - wall.from.y };
	const length = along.x * along.x + along.y * along.y;
	const share = length === 0 ? 0 : ((place.x - wall.from.x) * along.x + (place.y - wall.from.y) * along.y) / length;
	const clamped = Math.min(Math.max(share, 0), 1);
	return { x: wall.from.x + along.x * clamped, y: wall.from.y + along.y * clamped };
}
</part>
      <xsl:for-each select="$courses">
        <xsl:variable name="thickness"><xsl:call-template name="thickness-name" /></xsl:variable>
        <part>
          <xsl:value-of select="concat('// A round thing over a wall of the ', @name, ', as thick as its walls are.&#10;')" />
          <xsl:text>function touchingWall(thing, wall) {
	const nearest = nearestOn(wall, middleOf(thing));
	const apart = { x: middleOf(thing).x - nearest.x, y: middleOf(thing).y - nearest.y };
</xsl:text>
          <xsl:value-of select="concat('&#9;const reach = (thing.size.x + ', $thickness, ') / 2;&#10;')" />
          <xsl:text>	return apart.x * apart.x + apart.y * apart.y &lt; reach * reach;
}
</xsl:text>
        </part>
      </xsl:for-each>
    </xsl:if>
    <xsl:if test="$courses or $round-bounces">
      <part>// The way out from what it met to a thing, one long: from the nearest
// point of a wall, or from a round thing's middle; none when it is on it.
function awayFrom(met, thing) {
	const from = met.from ? nearestOn(met, middleOf(thing)) : middleOf(met);
	const apart = { x: middleOf(thing).x - from.x, y: middleOf(thing).y - from.y };
	const distance = Math.hypot(apart.x, apart.y);
	return distance === 0 ? { x: 0, y: 0 } : { x: apart.x / distance, y: apart.y / distance };
}

// Off what it met, `out` the way out of it, if it is going into it: its
// speed that way turned round, keeping `share` of it.
function bounceOff(thing, out, share) {
	const into = thing.velocity.x * out.x + thing.velocity.y * out.y;
	if (into &lt; 0) {
		thing.velocity.x -= out.x * into * (1 + share);
		thing.velocity.y -= out.y * into * (1 + share);
	}
}
</part>
    </xsl:if>
  </xsl:template>

  <!-- A course drawn, a wall at a time. -->
  <xsl:template name="course-draw-lines">
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="thickness"><xsl:call-template name="thickness-name" /></xsl:variable>
    <line>
      <xsl:value-of select="concat('for (const wall of ', $named, ') { thickLine(wall.from, wall.to, ', $thickness, ', ')" />
      <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/line[1]/color)" /></xsl:call-template>
      <xsl:text>); }</xsl:text>
    </line>
  </xsl:template>
</xsl:stylesheet>
