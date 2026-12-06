<?xml version="1.0" encoding="UTF-8"?>
<!-- grounds.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Ground (Cannon Hill's hill): a scene's own thing drawn as one filled
     polygon, met by its pixels, with holes blown in it (kinds.xsl,
     $grounds). Written out, its picture is rows of pixels as any picture's,
     filled from the scene's corners as it starts; what meets it meets a
     lit pixel under its box, and a hole clears those about where it struck:

       ground.picture = filled(field().groundCorners, ground.size);
       if (touchingGround(ground, *shell)) { ... cutHole(ground, *shell, crater, 0.5f); }

     main.cpp draws it a run of lit pixels at a time. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template name="ground-extent">
    <xsl:variable name="x"><xsl:call-template name="ground-size"><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="y"><xsl:call-template name="ground-size"><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('{ ', $x, ', ', $y, ' }')" />
  </xsl:template>

  <!-- the record's own: its pixels -->
  <xsl:template name="ground-fields">
    <xsl:if test="count(. | $grounds) = count($grounds)">
      <xsl:text>&#9;&#9;std::vector&lt;std::string&gt; picture; // a row of pixels a line, lit where it is not a dot&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in a scene's row: its corners -->
  <xsl:template name="ground-scene-fields">
    <xsl:for-each select="$grounds">
      <xsl:text>&#9;&#9;std::vector&lt;sf::Vector2f&gt; </xsl:text>
      <xsl:call-template name="corners-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="ground-scene-row">
    <xsl:param name="scene" />
    <xsl:for-each select="$grounds">
      <xsl:variable name="named" select="@name" />
      <!-- its own corners, or those of the scene it is from= -->
      <xsl:variable name="mine" select="$scene/objects/object[@name = $named]/sprite/polygon" />
      <xsl:variable name="from" select="$scenes[@name = $scene/@from]/objects/object[@name = $named]/sprite/polygon" />
      <xsl:variable name="own" select="$mine | $from[not($mine)] | $scenes[1]/objects/object[@name = $named]/sprite/polygon[not($mine or $from)]" />
      <xsl:value-of select="concat('&#9;&#9;&#9;{ // ', @name, '&#10;&#9;&#9;&#9;&#9;')" />
      <xsl:for-each select="$own/point">
        <xsl:if test="position() &gt; 1">
          <xsl:choose>
            <xsl:when test="(position() - 1) mod 5 = 0"><xsl:text>,&#10;&#9;&#9;&#9;&#9;</xsl:text></xsl:when>
            <xsl:otherwise>, </xsl:otherwise>
          </xsl:choose>
        </xsl:if>
        <xsl:value-of select="concat('{ ', normalize-space(x), ', ', normalize-space(y), ' }')" />
      </xsl:for-each>
      <xsl:text>,&#10;&#9;&#9;&#9;},&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- and filled as the scene starts -->
  <xsl:template name="ground-scene-starts">
    <xsl:for-each select="$grounds">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $named, '.picture = filled(', $scene-one, '().')" />
      <xsl:call-template name="corners-name" />
      <xsl:value-of select="concat(', ', $named, '.size);&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- what meets it: a lit pixel under the other's box -->
  <xsl:template name="ground-touch">
    <xsl:param name="ground" />
    <xsl:param name="other" />
    <xsl:value-of select="concat('touchingGround(', $ground, ', ', $other, ')')" />
  </xsl:template>

  <!-- filled(), touchingGround() and cutHole(), for the class -->
  <xsl:template name="ground-helpers">
    <xsl:if test="$grounds">
      <xsl:variable name="type"><xsl:call-template name="type-name"><xsl:with-param name="object" select="$grounds[1]" /></xsl:call-template></xsl:variable>
      <part>		// A polygon's corners filled, as rows of pixels `size` big: a pixel is lit
		// where its middle is inside, by how many edges a line from it crosses.
		std::vector&lt;std::string&gt; filled(const std::vector&lt;sf::Vector2f&gt;&amp; corners, sf::Vector2f size)
		{
			std::vector&lt;std::string&gt; rows(static_cast&lt;std::size_t&gt;(size.y), std::string(static_cast&lt;std::size_t&gt;(size.x), '.'));
			for (std::size_t row = 0; row &lt; rows.size(); ++row)
			{
				const float y = static_cast&lt;float&gt;(row) + 0.5f;
				std::vector&lt;float&gt; crossings;
				for (std::size_t i = 0; i &lt; corners.size(); ++i)
				{
					const sf::Vector2f from = corners[i];
					const sf::Vector2f to = corners[(i + 1) % corners.size()];
					if ((from.y &lt;= y) != (to.y &lt;= y)) { crossings.push_back(from.x + (y - from.y) / (to.y - from.y) * (to.x - from.x)); }
				}
				std::sort(crossings.begin(), crossings.end());
				for (std::size_t i = 0; i + 1 &lt; crossings.size(); i += 2)
				{
					for (std::size_t column = 0; column &lt; rows[row].size(); ++column)
					{
						const float x = static_cast&lt;float&gt;(column) + 0.5f;
						if (x &gt;= crossings[i] &amp;&amp; x &lt; crossings[i + 1]) { rows[row][column] = '*'; }
					}
				}
			}
			return rows;
		}
</part>
      <part>
        <xsl:value-of select="concat('&#9;&#9;// Whether a lit pixel of the ground is under `thing`', $quote, 's box.&#10;&#9;&#9;bool touchingGround(const ', $type, '&amp; ground, const Thing&amp; thing)&#10;')" />
        <xsl:text>		{
			const sf::Vector2f from = thing.position - ground.position;
			const int left = std::max(0, static_cast&lt;int&gt;(from.x));
			const int top = std::max(0, static_cast&lt;int&gt;(from.y));
			const int right = std::min(static_cast&lt;int&gt;(ground.size.x), static_cast&lt;int&gt;(std::ceil(from.x + thing.size.x)));
			const int bottom = std::min(static_cast&lt;int&gt;(ground.size.y), static_cast&lt;int&gt;(std::ceil(from.y + thing.size.y)));
			for (int row = top; row &lt; bottom; ++row)
			{
				for (int column = left; column &lt; right; ++column)
				{
					if (ground.picture[static_cast&lt;std::size_t&gt;(row)][static_cast&lt;std::size_t&gt;(column)] != '.') { return true; }
				}
			}
			return false;
		}
</xsl:text>
      </part>
    </xsl:if>
  </xsl:template>
  <xsl:template name="ground-functions">
    <xsl:if test="$grounds">
      <xsl:variable name="type"><xsl:call-template name="type-name"><xsl:with-param name="object" select="$grounds[1]" /></xsl:call-template></xsl:variable>
      <xsl:text>
	// A hole in the ground where `other` struck it: each lit pixel within
	// `radius` of the other's middle cleared, each at the edge kept at random
	// by up to `rough` of the radius.
</xsl:text>
      <xsl:value-of select="concat('&#9;void ', $class, '::cutHole(', $type, '&amp; land, const Thing&amp; other, float radius, float rough)&#10;')" />
      <xsl:text>	{
		const sf::Vector2f middle = other.position + other.size / 2.0f - land.position;
		const int left = std::max(0, static_cast&lt;int&gt;(middle.x - radius));
		const int top = std::max(0, static_cast&lt;int&gt;(middle.y - radius));
		const int right = std::min(static_cast&lt;int&gt;(land.size.x), static_cast&lt;int&gt;(std::ceil(middle.x + radius)));
		const int bottom = std::min(static_cast&lt;int&gt;(land.size.y), static_cast&lt;int&gt;(std::ceil(middle.y + radius)));
		for (int row = top; row &lt; bottom; ++row)
		{
			for (int column = left; column &lt; right; ++column)
			{
				const sf::Vector2f apart = sf::Vector2f{ static_cast&lt;float&gt;(column) + 0.5f, static_cast&lt;float&gt;(row) + 0.5f } - middle;
				const float within = radius * (1 - rough * between(0, 1));
				if (apart.x * apart.x + apart.y * apart.y &lt;= within * within) { land.picture[static_cast&lt;std::size_t&gt;(row)][static_cast&lt;std::size_t&gt;(column)] = '.'; }
			}
		}
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="ground-private">
    <xsl:if test="$grounds">
      <xsl:variable name="type"><xsl:call-template name="type-name"><xsl:with-param name="object" select="$grounds[1]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;void cutHole(', $type, '&amp; land, const Thing&amp; other, float radius, float rough);&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- main.cpp: drawn a run of lit pixels at a time -->
  <xsl:template name="ground-picture-method">
    <xsl:if test="$grounds">
      <xsl:text>
		// The lit pixels of a big picture's rows, a pixel each, at `position`: a
		// run of them along a row at a time.
		void runs(const std::vector&lt;std::string&gt;&amp; rows, sf::Vector2f position, sf::Color color)
		{
			for (std::size_t row = 0; row &lt; rows.size(); ++row)
			{
				std::size_t column = 0;
				while (column &lt; rows[row].size())
				{
					if (rows[row][column] == '.') { ++column; continue; }
					const std::size_t start = column;
					while (column &lt; rows[row].size() &amp;&amp; rows[row][column] != '.') { ++column; }
					box(position + sf::Vector2f{ static_cast&lt;float&gt;(start), static_cast&lt;float&gt;(row) }, { static_cast&lt;float&gt;(column - start), 1 }, color);
				}
			}
		}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="ground-draw-line">
    <xsl:param name="box" />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/polygon/color)" /></xsl:call-template></xsl:variable>
    <line><xsl:value-of select="concat(substring-before($box, 'box('), 'runs(game.', $named, '.picture, game.', $named, '.position, ', $color, ');')" /></line>
  </xsl:template>
</xsl:stylesheet>
