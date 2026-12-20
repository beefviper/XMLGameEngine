<?xml version="1.0" encoding="UTF-8"?>
<!-- shapes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 5, 2026 -->

<!-- Shapes (Touchdown): things drawn as lines and met by them (kinds.xsl,
     $shaped). Written out, each is a list of Lines: one that stays put
     where it lies in the window (terrainLines), one that moves from the
     middle it turns about (podDrawing), placed each frame. Two meet where a
     line of one comes within half their thicknesses of a line of the other:

       const std::vector<Line> podLines = placed(podDrawing, middleOf(pod), pod.heading);
       if (meet(podLines, pad2Lines)) { pod.worth = 100; }

     Pieces of lines scattered all at once (the scrap, $scattered) are a
     list of Things, each member its own way, pulled by the group's
     acceleration. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    xmlns:math="http://exslt.org/math"
    extension-element-prefixes="exsl math">

  <!-- { 1, 501 }: a place, written with an f where it is not whole -->
  <xsl:template name="place-pair">
    <xsl:param name="x" />
    <xsl:param name="y" />
    <xsl:text>{ </xsl:text>
    <xsl:value-of select="$x" />
    <xsl:if test="$x != floor($x)">f</xsl:if>
    <xsl:text>, </xsl:text>
    <xsl:value-of select="$y" />
    <xsl:if test="$y != floor($y)">f</xsl:if>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <!-- { { 1, 501 }, { 41, 461 }, 2 }, ...: lines moved by dx, dy; a thick
       line lies half its thickness in from where its ends are written,
       unless it is measured from its middle -->
  <xsl:template name="line-list">
    <xsl:param name="lines" />
    <xsl:param name="dx" />
    <xsl:param name="dy" />
    <xsl:param name="inset" select="true()" />
    <xsl:for-each select="$lines">
      <xsl:variable name="thickness">
        <xsl:choose>
          <xsl:when test="thickness"><xsl:value-of select="number(thickness)" /></xsl:when>
          <xsl:otherwise>1</xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="half" select="number($inset) * $thickness div 2" />
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>{ </xsl:text>
      <xsl:call-template name="place-pair"><xsl:with-param name="x" select="$dx + from/x + $half" /><xsl:with-param name="y" select="$dy + from/y + $half" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="place-pair"><xsl:with-param name="x" select="$dx + to/x + $half" /><xsl:with-param name="y" select="$dy + to/y + $half" /></xsl:call-template>
      <xsl:value-of select="concat(', ', $thickness, ' }')" />
    </xsl:for-each>
  </xsl:template>


  <!-- { width, height } of a shape (lines.xsl). -->
  <xsl:template name="lines-size">
    <xsl:param name="object" select="." />
    <xsl:variable name="width"><xsl:call-template name="lines-extent"><xsl:with-param name="object" select="$object" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="height"><xsl:call-template name="lines-extent"><xsl:with-param name="object" select="$object" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('{ ', $width, ', ', $height, ' }')" />
  </xsl:template>

  <!-- A line, and each shape's lines, for the header. -->
  <xsl:template name="shape-constants">
    <xsl:if test="$shaped or $scattered">
      <xsl:text>
	// A straight bar from one place to another, so thick.
	struct Line
	{
		sf::Vector2f from;
		sf::Vector2f to;
		float thickness;
	};
</xsl:text>
      <xsl:for-each select="$shaped | $scattered">
        <xsl:variable name="sprite" select="(sprite | parent::group/sprite)[1]" />
        <xsl:variable name="lines" select="$sprite/line | $drawings[@name = $sprite/drawing/@from]/line" />
        <xsl:variable name="named"><xsl:call-template name="lines-name" /></xsl:variable>
        <xsl:variable name="turns"><xsl:call-template name="lines-turn" /></xsl:variable>
        <xsl:if test="not($sprite/drawing) or not(preceding::*[count(. | $shaped | $scattered) = count($shaped | $scattered)][(sprite | parent::group/sprite)[1]/drawing/@from = $sprite/drawing/@from])">
          <xsl:choose>
            <xsl:when test="count(. | $swingers) = count($swingers)">
              <xsl:call-template name="swinger-constants"><xsl:with-param name="lines" select="$lines" /></xsl:call-template>
            </xsl:when>
            <xsl:when test="$turns = 'yes'">
              <xsl:value-of select="concat('&#9;// The ', $sprite/drawing/@from, ' drawn, a line at a time, from the middle it turns about.&#10;')" />
              <xsl:variable name="mx"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
              <xsl:variable name="my"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
              <xsl:value-of select="concat('&#9;inline const std::vector&lt;Line&gt; ', $named, '{ ')" />
              <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="dx" select="-$mx" /><xsl:with-param name="dy" select="-$my" /><xsl:with-param name="inset" select="false()" /></xsl:call-template>
            </xsl:when>
            <xsl:when test="$sprite/drawing">
              <xsl:value-of select="concat('&#9;// The ', $sprite/drawing/@from, ' drawn, a line at a time, from its top left.&#10;')" />
              <xsl:value-of select="concat('&#9;inline const std::vector&lt;Line&gt; ', $named, '{ ')" />
              <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="dx" select="0" /><xsl:with-param name="dy" select="0" /></xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="concat('&#9;// The ', @name, ', a line at a time, where it lies.&#10;')" />
              <xsl:value-of select="concat('&#9;inline const std::vector&lt;Line&gt; ', $named, '{ ')" />
              <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="dx" select="number(position/x)" /><xsl:with-param name="dy" select="number(position/y)" /></xsl:call-template>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:if test="count(. | $swingers) != count($swingers)"><xsl:text> };&#10;</xsl:text></xsl:if>
        </xsl:if>
        <!-- a thruster's flame, about the same middle -->
        <xsl:if test="count(. | $thrusters) = count($thrusters)">
          <xsl:variable name="mx"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
          <xsl:variable name="my"><xsl:call-template name="lines-middle"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
          <xsl:value-of select="concat('&#9;// The ', sprite[2]/drawing/@from, ' drawn, a line at a time, from the same middle.&#10;&#9;inline const std::vector&lt;Line&gt; ')" />
          <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(sprite[2]/drawing/@from, ' drawing')" /></xsl:call-template>
          <xsl:text>{ </xsl:text>
          <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$drawings[@name = current()/sprite[2]/drawing/@from]/line" /><xsl:with-param name="dx" select="-$mx" /><xsl:with-param name="dy" select="-$my" /><xsl:with-param name="inset" select="false()" /></xsl:call-template>
          <xsl:text> };&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:text>
	// Lines turned `degrees` clockwise about where they are measured from, then moved by `by`.
	inline std::vector&lt;Line&gt; placed(const std::vector&lt;Line&gt;&amp; lines, sf::Vector2f by, float degrees = 0)
	{
		const float angle = degrees * 3.14159265358979f / 180;
		const auto turned = [&amp;](sf::Vector2f point) { return by + sf::Vector2f{ point.x * std::cos(angle) - point.y * std::sin(angle), point.x * std::sin(angle) + point.y * std::cos(angle) }; };
		std::vector&lt;Line&gt; moved;
		for (const Line&amp; stroke : lines) { moved.push_back({ turned(stroke.from), turned(stroke.to), stroke.thickness }); }
		return moved;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- The helpers they meet with, as parts of the helpers' namespace. -->
  <xsl:template name="shape-helpers">
    <!-- (on a table of flippers the ball meets lines by the nearest point of each: flippers.xsl) -->
    <xsl:if test="$meeting-shapes and not($rollers)">
      <part>		// The point of a line nearest to a place.
		sf::Vector2f nearestOn(const Line&amp; stroke, sf::Vector2f place)
		{
			const sf::Vector2f along = stroke.to - stroke.from;
			const float length = along.x * along.x + along.y * along.y;
			const float share = length == 0 ? 0 : ((place.x - stroke.from.x) * along.x + (place.y - stroke.from.y) * along.y) / length;
			return stroke.from + along * std::clamp(share, 0.0f, 1.0f);
		}

		// Which side of the line from `a` to `b` a place is: one way or the other, or on it.
		float sideOf(sf::Vector2f a, sf::Vector2f b, sf::Vector2f place)
		{
			return (b.x - a.x) * (place.y - a.y) - (b.y - a.y) * (place.x - a.x);
		}

		// How near two lines come: nothing where they cross.
		float apart(const Line&amp; a, const Line&amp; b)
		{
			if (sideOf(a.from, a.to, b.from) * sideOf(a.from, a.to, b.to) &lt; 0 &amp;&amp; sideOf(b.from, b.to, a.from) * sideOf(b.from, b.to, a.to) &lt; 0) { return 0; }
			const auto distance = [](sf::Vector2f one, sf::Vector2f other) { return std::hypot(one.x - other.x, one.y - other.y); };
			return std::min({ distance(a.from, nearestOn(b, a.from)), distance(a.to, nearestOn(b, a.to)),
				distance(b.from, nearestOn(a, b.from)), distance(b.to, nearestOn(a, b.to)) });
		}

		// Whether a line of one shape lies on a line of the other.
		bool meet(const std::vector&lt;Line&gt;&amp; one, const std::vector&lt;Line&gt;&amp; other)
		{
			for (const Line&amp; a : one)
			{
				for (const Line&amp; b : other)
				{
					if (apart(a, b) &lt; (a.thickness + b.thickness) / 2) { return true; }
				}
			}
			return false;
		}
</part>
    </xsl:if>
  </xsl:template>

  <!-- Where the moving shapes' lines are this frame, before what meets what. -->
  <xsl:template name="shape-lines">
    <xsl:for-each select="$shaped[heading or velocity or actions][collisions/collision[not(@edge)]][not($drift-sizes)][count(. | $swingers) != count($swingers)]">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="drawing"><xsl:call-template name="lines-name" /></xsl:variable>
      <xsl:variable name="turns"><xsl:call-template name="lines-turn" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;const std::vector&lt;Line&gt; ', $thing, 'Lines = placed(', $drawing, ', ')" />
      <xsl:choose>
        <xsl:when test="$turns = 'yes'"><xsl:value-of select="concat('middleOf(', $thing, '), ', $thing, '.heading);&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($thing, '.position);&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- The lines a shape meets with: podLines, this frame's; terrainLines, where it lies. -->
  <xsl:template name="shape-of">
    <xsl:param name="object" />
    <xsl:choose>
      <xsl:when test="$object[heading or velocity or actions]">
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template>
        <xsl:text>Lines</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="lines-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the inks of a drawing in more than one colour, a line each -->
  <xsl:template name="shape-inks">
    <xsl:for-each select="$inked-drawings">
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' drawing', $quote, 's colours, a line each.&#10;&#9;const std::vector&lt;sf::Color&gt; ')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' inks')" /></xsl:call-template>
      <xsl:text>{ </xsl:text>
      <xsl:for-each select="line">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(color)" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- A shape drawn, a line at a time; one in inks, all at once; one
       whose flame flickers while it thrusts, by whether it shows. -->
  <xsl:template name="shape-draw-lines">
    <xsl:param name="box" />
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="plain-drawing"><xsl:call-template name="lines-name" /></xsl:variable>
    <xsl:variable name="flame-drawing"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(sprite[2]/drawing/@from, ' drawing')" /></xsl:call-template></xsl:variable>
    <xsl:variable name="thrusts" select="count(. | $thrusters) = count($thrusters)" />
    <xsl:variable name="drawing">
      <xsl:choose>
        <xsl:when test="$thrusts"><xsl:value-of select="concat('game.', $thing, '.flameShows() ? ', $flame-drawing, ' : ', $plain-drawing)" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$plain-drawing" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="inked" select="$inked-drawings[@name = current()/sprite/drawing/@from]" />
    <xsl:variable name="turns"><xsl:call-template name="lines-turn" /></xsl:variable>
    <xsl:variable name="sprite" select="(sprite | parent::group/sprite)[1]" />
    <xsl:variable name="color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(($sprite/line | $drawings[@name = $sprite/drawing/@from]/line)[1]/color)" /></xsl:call-template></xsl:variable>
    <xsl:variable name="placed">
      <xsl:choose>
        <xsl:when test="count(. | $swingers) = count($swingers)">
          <xsl:value-of select="concat('placed(', $drawing, ', ')" />
          <xsl:call-template name="hinge-name" />
          <xsl:value-of select="concat(', game.', $thing, '.heading)')" />
        </xsl:when>
        <xsl:when test="$turns = 'yes'"><xsl:value-of select="concat('placed(', $drawing, ', game.', $thing, '.position + game.', $thing, '.size / 2.0f, game.', $thing, '.heading)')" /></xsl:when>
        <xsl:when test="velocity or actions or $sprite/drawing"><xsl:value-of select="concat('placed(', $drawing, ', game.', $thing, '.position)')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$drawing" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <line>
      <xsl:choose>
        <xsl:when test="$inked">
          <xsl:variable name="inks"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat((sprite | parent::group/sprite)[1]/drawing/@from, ' inks')" /></xsl:call-template></xsl:variable>
          <xsl:value-of select="concat(substring-before($box, 'line('), 'lines(', $placed, ', ')" />
          <xsl:choose>
            <xsl:when test="$thrusts">
              <xsl:value-of select="concat('game.', $thing, '.flameShows() ? ')" />
              <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(sprite[2]/drawing/@from, ' inks')" /></xsl:call-template>
              <xsl:value-of select="concat(' : ', $inks)" />
            </xsl:when>
            <xsl:otherwise><xsl:value-of select="$inks" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text>);</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('for (const Line&amp; stroke : ', $placed, ') { ', $box, 'stroke.from, stroke.to, stroke.thickness, ', $color, '); }')" />
        </xsl:otherwise>
      </xsl:choose>
    </line>
  </xsl:template>
  <!-- each piece from the thing's middle, its own way: for (const sf::Vector2f way : { ... }) -->
  <xsl:template match="spawn[@object = /game/objects/group[member][sprite/drawing]/@name]" mode="touch" priority="5">
    <xsl:param name="who" />
    <xsl:call-template name="scattered-spawn"><xsl:with-param name="from" select="translate($who, '*', '')" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="spawn[@object = /game/objects/group[member][sprite/drawing]/@name]" mode="do" priority="5">
    <xsl:param name="self" />
    <xsl:call-template name="scattered-spawn"><xsl:with-param name="from"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>
  <xsl:template name="scattered-spawn">
    <xsl:param name="from" />
    <xsl:variable name="group" select="$scattered[@name = current()/@object]" />
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$group" /></xsl:call-template></xsl:variable>
    <xsl:variable name="size"><xsl:call-template name="lines-size"><xsl:with-param name="object" select="$group" /></xsl:call-template></xsl:variable>
    <xsl:text>for (const sf::Vector2f way : { </xsl:text>
    <xsl:for-each select="$group/member">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>sf::Vector2f</xsl:text>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /><xsl:with-param name="self" select="$group" /></xsl:call-template>
    </xsl:for-each>
    <xsl:text> })&#10;{&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;const sf::Vector2f size', $size, ';&#10;')" />
    <xsl:value-of select="concat('&#9;', $list, '.push_back({ middleOf(', $from, ') - size / 2.0f, way, size });&#10;}')" />
  </xsl:template>
  <xsl:template match="despawn[@object = /game/objects/group[member][sprite/drawing]/@name]" mode="do" priority="5">
    <xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$scattered[@name = current()/@object]" /></xsl:call-template>
    <xsl:text>.clear();</xsl:text>
  </xsl:template>

  <!-- std::vector<Thing> scraps; -->
  <xsl:template name="scattered-members">
    <xsl:for-each select="$scattered">
      <xsl:text>&#9;&#9;std::vector&lt;Thing&gt; </xsl:text>
      <xsl:call-template name="fired-list-name" />
      <xsl:value-of select="concat('; // the ', @name, ' flung out&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- each pulled, then moved -->
  <xsl:template name="scattered-moves">
    <xsl:for-each select="$scattered">
      <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (Thing&amp; piece : ', $list, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:if test="acceleration">
        <xsl:text>&#9;&#9;&#9;piece.velocity += sf::Vector2f</xsl:text>
        <xsl:call-template name="pair"><xsl:with-param name="of" select="acceleration" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> * elapsed;&#10;</xsl:text>
      </xsl:if>
      <xsl:text>&#9;&#9;&#9;piece.position += piece.velocity * elapsed;&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- scattered pieces drawn, each a line at a time -->
  <xsl:template name="scattered-draw-lines">
    <xsl:param name="box" />
    <xsl:variable name="list"><xsl:call-template name="fired-list-name" /></xsl:variable>
    <xsl:variable name="drawing"><xsl:call-template name="lines-name" /></xsl:variable>
    <xsl:variable name="color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($drawings[@name = current()/sprite/drawing/@from]/line[1]/color)" /></xsl:call-template></xsl:variable>
    <line>
      <xsl:value-of select="concat('for (const Thing&amp; piece : game.', $list, ')')" />
    </line>
    <line>{</line>
    <line>
      <xsl:value-of select="concat('&#9;for (const Line&amp; stroke : placed(', $drawing, ', piece.position)) { ', $box, 'stroke.from, stroke.to, stroke.thickness, ', $color, '); }')" />
    </line>
    <line>}</line>
  </xsl:template>
</xsl:stylesheet>
