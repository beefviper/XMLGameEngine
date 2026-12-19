<?xml version="1.0" encoding="UTF-8"?>
<!-- cells.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 28, 2026 -->

<!-- A map of cells (Snake's field): its rows of letters kept as they are
     drawn, each kind of piece a list of Spots (a column and a row) read from
     them, and a piece that goes on by itself a record of its own (Head),
     stepping a cell every so often. A step into a taken cell is a touch:
     both sides' rules run, and it is refused unless they took what was
     there away. A chain's links follow its head. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- Spot, and each map's size, place and rows. -->
  <xsl:template name="map-constants">
    <xsl:text>
	// A cell of a map: its column and row, from 0 at the top left.
	struct Spot
	{
		int column{ 0 };
		int row{ 0 };

		bool operator==(const Spot&amp;) const = default;
	};
</xsl:text>
    <xsl:for-each select="$cell-maps">
      <xsl:variable name="map"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="(group | object)[@char]">
          <xsl:value-of select="concat('&#10;&#9;// The ', @name, ', a cell a letter: ')" />
          <xsl:for-each select="group[@char] | object | group[count(. | $chain-lists) = count($chain-lists)]/group">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:value-of select="concat(@char, ' ', @name)" />
          </xsl:for-each>
          <xsl:text>.&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('&#10;&#9;// The ', @name, ', empty as it starts: its ')" />
          <xsl:for-each select="group">
            <xsl:if test="position() &gt; 1"> and </xsl:if>
            <xsl:value-of select="@name" />
          </xsl:for-each>
          <xsl:text> come as the game goes.&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="row">
        <xsl:value-of select="concat('&#9;constexpr int ', $map, 'Columns = ', string-length(row[1]), ';&#10;')" />
        <xsl:value-of select="concat('&#9;constexpr int ', $map, 'Rows = ', count(row), ';&#10;')" />
      </xsl:if>
      <xsl:if test="columns and rows">
        <xsl:value-of select="concat('&#9;constexpr int ', $map, 'Columns = ', normalize-space(columns), ';&#10;')" />
        <xsl:value-of select="concat('&#9;constexpr int ', $map, 'Rows = ', normalize-space(rows), ';&#10;')" />
      </xsl:if>
      <xsl:value-of select="concat('&#9;constexpr sf::Vector2f ', $map, 'Tile{ ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/width" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/height" /></xsl:call-template>
      <xsl:text> }; // a cell's size&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;constexpr sf::Vector2f ', $map, 'Position{ ')" />
      <xsl:call-template name="axis-value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="axis-value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
      <xsl:text> }; // its top left&#10;</xsl:text>
      <xsl:if test="row">
        <xsl:value-of select="concat('&#9;inline const std::vector&lt;std::string&gt; ', $map, 'Map{&#10;')" />
        <xsl:for-each select="row">
          <xsl:value-of select="concat('&#9;&#9;&quot;', ., '&quot;,&#10;')" />
        </xsl:for-each>
        <xsl:text>&#9;};&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- A list whose pieces each have a look or numbers: struct Crate. -->
  <xsl:template name="map-list-record">
    <xsl:variable name="list" select="." />
    <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ': its cell')" />
    <xsl:if test="count(sprite) &gt; 1">, its look</xsl:if>
    <xsl:if test="variables/variable"> and what it counts</xsl:if>
    <xsl:text>.&#10;&#9;struct </xsl:text>
    <xsl:call-template name="record-name" />
    <xsl:text>&#10;&#9;{&#10;</xsl:text>
    <xsl:if test="count(sprite) &gt; 1">
      <xsl:text>&#9;&#9;enum class Look { </xsl:text>
      <xsl:for-each select="sprite">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#10;</xsl:text>
    </xsl:if>
    <xsl:text>&#9;&#9;Spot spot;&#10;</xsl:text>
    <xsl:if test="count(sprite) &gt; 1">
      <xsl:text>&#9;&#9;Look look{ Look::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="sprite[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="variables/variable">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="variable-type" />
      <xsl:text> </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>{ </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$list" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#10;&#9;&#9;bool operator==(const </xsl:text>
    <xsl:call-template name="record-name" />
    <xsl:text>&amp;) const = default;&#10;&#9;};&#10;</xsl:text>
  </xsl:template>

  <!-- A piece that goes: struct Head. -->
  <xsl:template name="goer-record">
    <xsl:value-of select="concat('&#10;&#9;// The ', @name, ': its cell, and the way it goes on by itself, a cell every so often.&#10;&#9;struct ')" />
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
    <xsl:text>
	{
		Spot spot;
		Spot way; // a cell up, down, left or right
		bool going{ false };
		float every{ 0 }; // seconds a step
		float wait{ 0 }; // until the next step
</xsl:text>
    <xsl:if test="collisions/collision/grow">
      <xsl:text>&#9;&#9;int growing{ 0 }; // links still to come at the tail&#10;</xsl:text>
    </xsl:if>
    <xsl:text>&#9;};&#10;</xsl:text>
  </xsl:template>

  <!-- The class's lists and pieces of each map. -->
  <xsl:template name="map-members">
    <xsl:for-each select="$cell-maps/group | $cell-maps/object">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:choose>
        <xsl:when test="count(. | $record-lists) = count($record-lists) or count(. | $chain-lists) = count($chain-lists)">std::vector&lt;<xsl:call-template name="record-name" />&gt;</xsl:when>
        <xsl:when test="self::group">std::vector&lt;Spot&gt;</xsl:when>
        <xsl:when test="count(. | $goers) = count($goers)"><xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:when>
        <xsl:otherwise>Spot</xsl:otherwise>
      </xsl:choose>
      <xsl:text> </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- What a list's piece is called in a loop or a function: crate. -->
  <xsl:template name="map-one-name">
    <xsl:param name="list" select="." />
    <xsl:choose>
      <xsl:when test="count($list | $chain-lists) = count($chain-lists)"><xsl:call-template name="chain-one"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$list" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- go, step, a chain's test and a free cell: their names. -->
  <xsl:template name="go-name">
    <xsl:param name="goer" select="." />
    <xsl:text>go</xsl:text>
    <xsl:if test="count($goers) &gt; 1"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$goer/@name" /></xsl:call-template></xsl:if>
  </xsl:template>
  <xsl:template name="step-name">
    <xsl:param name="piece" select="." />
    <xsl:text>step</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$piece/@name" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="chain-test-name">
    <xsl:param name="goer" select="." />
    <xsl:text>in</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$goer/chain/@object" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="shove-name">
    <xsl:param name="list" select="." />
    <xsl:text>shove</xsl:text>
    <xsl:call-template name="record-name"><xsl:with-param name="object" select="$list" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="slide-name">
    <xsl:param name="list" select="." />
    <xsl:text>slide</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$list/@name" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="map-start-name">
    <xsl:text>start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
  </xsl:template>

  <!-- Their declarations, private. -->
  <xsl:template name="map-declarations">
    <xsl:for-each select="$cell-maps">
      <xsl:text>&#9;&#9;void </xsl:text>
      <xsl:call-template name="map-start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$chain-lists">
      <xsl:call-template name="chain-declarations" />
    </xsl:for-each>
    <xsl:for-each select="$hoppers">
      <xsl:text>&#9;&#9;bool </xsl:text>
      <xsl:call-template name="step-name" />
      <xsl:text>(Spot way);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$shoved">
      <xsl:text>&#9;&#9;bool </xsl:text>
      <xsl:call-template name="shove-name" />
      <xsl:text>(</xsl:text>
      <xsl:call-template name="map-piece-type" />
      <xsl:text>&amp; </xsl:text>
      <xsl:call-template name="map-one-name" />
      <xsl:text>, Spot way);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$slid">
      <xsl:text>&#9;&#9;bool </xsl:text>
      <xsl:call-template name="slide-name" />
      <xsl:text>(Spot way);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$map-lists/actions/action">
      <xsl:text>&#9;&#9;void </xsl:text>
      <xsl:call-template name="action-name"><xsl:with-param name="action" select="@name" /></xsl:call-template>
      <xsl:text>(</xsl:text>
      <xsl:for-each select="../.."><xsl:call-template name="map-piece-type" /></xsl:for-each>
      <xsl:text>&amp; </xsl:text>
      <xsl:call-template name="map-one-name"><xsl:with-param name="list" select="../.." /></xsl:call-template>
      <xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$goers">
      <xsl:variable name="type"><xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:text>&#9;&#9;void </xsl:text>
      <xsl:call-template name="go-name" />
      <xsl:text>(Spot way, float speed);&#10;&#9;&#9;void </xsl:text>
      <xsl:call-template name="step-name" />
      <xsl:text>();&#10;</xsl:text>
      <xsl:if test="chain">
        <xsl:text>&#9;&#9;bool </xsl:text>
        <xsl:call-template name="chain-test-name" />
        <xsl:text>(Spot spot) const;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:if test="$free-spawns">
      <xsl:text>&#9;&#9;std::optional&lt;Spot&gt; freeSpot(</xsl:text>
      <xsl:if test="$free-stepping">Spot stepping</xsl:if>
      <xsl:text>);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- What a move changes, kept so it can be taken back: the played
       screen's numbers and the pieces that move. -->
  <xsl:variable name="undoes" select="$played/inputs//input[undo]" />
  <xsl:variable name="moment-parts" select="$records[count(.. | $played/objects) = 1] | $steppers | $shoved" />

  <xsl:template name="moment-record">
    <xsl:text>&#10;&#9;// The game as it was before a move: what a move changes.&#10;&#9;struct Moment&#10;&#9;{&#10;</xsl:text>
    <xsl:for-each select="$moment-parts">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="moment-type" />
      <xsl:text> </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;};&#10;</xsl:text>
  </xsl:template>
  <xsl:template name="moment-type">
    <xsl:choose>
      <xsl:when test="count(. | $map-lists) = count($map-lists)">std::vector&lt;<xsl:call-template name="map-piece-type" />&gt;</xsl:when>
      <xsl:when test="count(. | $goers) = count($goers)"><xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:when>
      <xsl:when test="ancestor::map">Spot</xsl:when>
      <xsl:otherwise><xsl:call-template name="record-name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Moment before{ status, crates, worker }; first in a press. -->
  <xsl:template name="moment-before">
    <xsl:text>const Moment before{ </xsl:text>
    <xsl:for-each select="$moment-parts">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="object-name" />
    </xsl:for-each>
    <xsl:text> };</xsl:text>
  </xsl:template>
  <!-- Last in a press: kept when a piece moved. -->
  <xsl:template name="moment-kept">
    <xsl:text>if (</xsl:text>
    <xsl:for-each select="$moment-parts[ancestor::map]">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="concat($named, ' != before.', $named)" />
    </xsl:for-each>
    <xsl:text>) { history.push_back(before); }</xsl:text>
  </xsl:template>

  <!-- undo(): the last move taken back. -->
  <xsl:template name="undo-function">
    <xsl:value-of select="concat('&#10;&#9;// The last move taken back: everything as it was before it.&#10;&#9;void ', $class, '::undo()&#10;&#9;{&#10;&#9;&#9;if (history.empty()) { return; }&#10;')" />
    <xsl:for-each select="$moment-parts">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $named, ' = history.back().', $named, ';&#10;')" />
    </xsl:for-each>
    <xsl:text>&#9;&#9;history.pop_back();&#10;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- What one of a list is: Crate, or a plain Spot. -->
  <xsl:template name="map-piece-type">
    <xsl:choose>
      <xsl:when test="count(. | $record-lists) = count($record-lists) or count(. | $chain-lists) = count($chain-lists)"><xsl:call-template name="record-name" /></xsl:when>
      <xsl:otherwise>Spot</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The functions. -->
  <xsl:template name="map-functions">
    <xsl:for-each select="$cell-maps">
      <xsl:call-template name="map-start-function" />
    </xsl:for-each>
    <xsl:for-each select="$chain-lists">
      <xsl:call-template name="chain-functions" />
    </xsl:for-each>
    <xsl:for-each select="$goers">
      <xsl:call-template name="go-function" />
      <xsl:call-template name="step-function" />
      <xsl:if test="chain"><xsl:call-template name="chain-test-function" /></xsl:if>
    </xsl:for-each>
    <xsl:for-each select="$hoppers">
      <xsl:call-template name="step-function" />
    </xsl:for-each>
    <xsl:for-each select="$shoved">
      <xsl:call-template name="shove-function" />
    </xsl:for-each>
    <xsl:for-each select="$slid">
      <xsl:call-template name="slide-function" />
    </xsl:for-each>
    <xsl:for-each select="$map-lists/actions/action">
      <xsl:call-template name="map-action-function" />
    </xsl:for-each>
    <xsl:if test="$free-spawns">
      <xsl:call-template name="free-spot-function" />
    </xsl:if>
  </xsl:template>

  <!-- startField(): every piece where its letter is. -->
  <xsl:template name="map-start-function">
    <xsl:variable name="map"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="row or count(. | $scene-maps) = count($scene-maps)"><xsl:value-of select="concat('&#10;&#9;// The ', @name, ' as its map draws it, a cell a letter.&#10;&#9;void ', $class, '::')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#10;&#9;// The ', @name, ' empty, as it starts.&#10;&#9;void ', $class, '::')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="map-start-name" />
    <xsl:text>()&#10;&#9;{&#10;</xsl:text>
    <xsl:for-each select="(group | object)[count(. | $chain-lists) != count($chain-lists)]">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:choose>
        <xsl:when test="self::group">.clear();&#10;</xsl:when>
        <xsl:otherwise> = {};&#10;</xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="row or count(. | $scene-maps) = count($scene-maps)">
    <!-- its rows: its own, or the scene's -->
    <xsl:variable name="rows">
      <xsl:choose>
        <xsl:when test="row"><xsl:value-of select="concat($map, 'Map')" /></xsl:when>
        <xsl:otherwise>rows</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="not(row)">
      <xsl:value-of select="concat('&#9;&#9;const std::vector&lt;std::string&gt;&amp; rows = ', $scene-one, '().', $map, ';&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat('&#9;&#9;for (std::size_t row = 0; row &lt; ', $rows, '.size(); ++row)&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;for (std::size_t column = 0; column &lt; ', $rows, '[row].size(); ++column)&#10;&#9;&#9;&#9;{&#10;')" />
    <xsl:text>&#9;&#9;&#9;&#9;const Spot spot{ static_cast&lt;int&gt;(column), static_cast&lt;int&gt;(row) };&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;switch (', $rows, '[row][column])&#10;&#9;&#9;&#9;&#9;{&#10;')" />
    <xsl:for-each select="(group | object)[count(. | $chain-lists) != count($chain-lists)]">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;case ', $quote, @char, $quote, ': ')" />
      <xsl:choose>
        <xsl:when test="count(. | $record-lists) = count($record-lists)"><xsl:value-of select="concat($named, '.push_back({ spot }); break;&#10;')" /></xsl:when>
        <xsl:when test="self::group"><xsl:value-of select="concat($named, '.push_back(spot); break;&#10;')" /></xsl:when>
        <xsl:when test="count(. | $goers) = count($goers)"><xsl:value-of select="concat($named, '.spot = spot; break;&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($named, ' = spot; break;&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&#9;&#9;&#9;&#9;default: break;&#10;&#9;&#9;&#9;&#9;}&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="object[chain]">
      <xsl:variable name="head"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="links"><xsl:call-template name="object-name"><xsl:with-param name="object" select="../group[@name = current()/chain/@object]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;&#9;// the ', $links, ' in order from the ', $head, ', each link the one beside the last&#10;')" />
      <xsl:text>&#9;&#9;std::vector&lt;Spot&gt; links;&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;for (Spot last = ', $head, '.spot;;)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;const auto next = std::find_if(', $links, '.begin(), ', $links, '.end(), [&amp;](Spot link) { return std::abs(link.column - last.column) + std::abs(link.row - last.row) == 1; });&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (next == ', $links, '.end()) { break; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;last = *next;&#10;&#9;&#9;&#9;links.push_back(last);&#10;&#9;&#9;&#9;', $links, '.erase(next);&#10;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $links, ' = links;&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="group[count(. | $chain-lists) = count($chain-lists)]">
      <xsl:text>&#9;&#9;start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="object-name" /></xsl:with-param></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- go(): off on its way, `speed` cells a second. -->
  <xsl:template name="go-function">
    <xsl:variable name="goer"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// The ', $goer, ' off on its way, `speed` cells a second')" />
    <xsl:if test="chain">, never straight back into its <xsl:value-of select="chain/@object" /></xsl:if>
    <xsl:value-of select="concat('.&#10;&#9;void ', $class, '::')" />
    <xsl:call-template name="go-name" />
    <xsl:text>(Spot way, float speed)&#10;&#9;{&#10;</xsl:text>
    <xsl:if test="chain">
      <xsl:variable name="links"><xsl:call-template name="object-name"><xsl:with-param name="object" select="../group[@name = current()/chain/@object]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;if (!', $links, '.empty() &amp;&amp; ', $links, '.front() == Spot{ ', $goer, '.spot.column + way.column, ', $goer, '.spot.row + way.row }) { return; }&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat('&#9;&#9;', $goer, '.every = 1 / speed;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (!', $goer, '.going || ', $goer, '.wait &gt; ', $goer, '.every) { ', $goer, '.wait = ', $goer, '.every; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $goer, '.going = true;&#10;&#9;&#9;', $goer, '.way = way;&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- stepHead(): a cell on its way, a touch for each kind of piece it
       steps into; refused unless the touch took the piece away. A piece
       that hops, stepWorker(way): a cell that way, true when it went, the
       piece it steps into shoved on by its rule if it can be. -->
  <xsl:template name="step-function">
    <xsl:variable name="goer-node" select="." />
    <xsl:variable name="goer"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="hops" select="count(. | $hoppers) = count($hoppers)" />
    <xsl:variable name="map" select=".." />
    <xsl:variable name="map-name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$map" /></xsl:call-template></xsl:variable>
    <xsl:variable name="chained" select="$map/group[@name = current()/chain/@object]" />
    <xsl:variable name="refused">
      <xsl:choose>
        <xsl:when test="$hops">return false;</xsl:when>
        <xsl:otherwise>return;</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$hops">
        <xsl:value-of select="concat('&#10;&#9;// The ', $goer, ' a cell that way, and whether it went. A step into another piece is a&#10;&#9;// touch, and is refused unless the touch moves that piece out of the way.&#10;&#9;bool ', $class, '::')" />
        <xsl:call-template name="step-name" />
        <xsl:text>(Spot way)&#10;&#9;{&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;const Spot next{ ', $goer, '.column + way.column, ', $goer, '.row + way.row };&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#10;&#9;// The ', $goer, ' a cell on its way. A step into another piece is a touch, and is&#10;&#9;// refused unless the touch takes that piece away.&#10;&#9;void ', $class, '::')" />
        <xsl:call-template name="step-name" />
        <xsl:text>()&#10;&#9;{&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;const Spot next{ ', $goer, '.spot.column + ', $goer, '.way.column, ', $goer, '.spot.row + ', $goer, '.way.row };&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="walled"><xsl:call-template name="map-walled"><xsl:with-param name="map" select="$map" /></xsl:call-template></xsl:variable>
    <xsl:if test="$walled != 'yes'">
      <xsl:value-of select="concat('&#9;&#9;if (next.column &lt; 0 || next.row &lt; 0 || next.column &gt;= ', $map-name, 'Columns || next.row &gt;= ', $map-name, 'Rows) { ', $refused, ' }&#10;')" />
    </xsl:if>
    <!-- the lists and pieces nobody's rules name: a plain refusal -->
    <xsl:variable name="quiet" select="($map/group | $map/object[count(. | $goer-node) != 1])
        [not(@class = $goer-node/collisions/collision/@class) and not(collisions/collision/@class = $goer-node/@class)]" />
    <xsl:if test="$quiet">
      <xsl:text>&#9;&#9;if (</xsl:text>
      <xsl:for-each select="$quiet">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:call-template name="spot-test"><xsl:with-param name="goer" select="$goer-node" /></xsl:call-template>
      </xsl:for-each>
      <xsl:value-of select="concat(') { ', $refused, ' }&#10;')" />
    </xsl:if>
    <xsl:for-each select="($map/group | $map/object[count(. | $goer-node) != 1])[count(. | $quiet) != count($quiet)]">
      <xsl:variable name="met" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
      <xsl:variable name="record" select="count(. | $record-lists) = count($record-lists)" />
      <xsl:variable name="taken" select="boolean(collisions/collision[@class = $goer-node/@class]/despawn[not(@* or node())])" />
      <xsl:variable name="mine" select="$goer-node/collisions/collision[@class = current()/@class]" />
      <xsl:variable name="shoves" select="boolean($mine/shove)" />
      <xsl:variable name="who">
        <xsl:if test="$record"><xsl:value-of select="concat('*', $one)" /></xsl:if>
      </xsl:variable>
      <xsl:variable name="body">
        <xsl:for-each select="$mine[shove]">
          <!-- a shove that cannot go ends its rule there -->
          <xsl:variable name="rest">
            <xsl:for-each select="shove/following-sibling::*">
              <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$goer-node" /></xsl:apply-templates></line>
            </xsl:for-each>
          </xsl:variable>
          <xsl:variable name="header">
            <xsl:text>if (</xsl:text>
            <xsl:call-template name="shove-name"><xsl:with-param name="list" select="$met" /></xsl:call-template>
            <xsl:value-of select="concat('(', $who, ', way))')" />
          </xsl:variable>
          <xsl:call-template name="block-lines">
            <xsl:with-param name="header" select="$header" />
            <xsl:with-param name="lines" select="exsl:node-set($rest)/line" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:for-each select="$mine[not(shove)]/*">
          <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$goer-node" /></xsl:apply-templates></line>
        </xsl:for-each>
        <xsl:for-each select="collisions/collision[@class = $goer-node/@class]/*">
          <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$met" /><xsl:with-param name="who" select="$who" /></xsl:apply-templates></line>
        </xsl:for-each>
        <xsl:choose>
          <xsl:when test="$taken" />
          <xsl:when test="$shoves and $record"><line><xsl:value-of select="concat('if (', $one, '-&gt;spot == next) { ', $refused, ' }')" /></line></xsl:when>
          <xsl:when test="$shoves">
            <line>
              <xsl:text>if (</xsl:text>
              <xsl:call-template name="spot-test"><xsl:with-param name="goer" select="$goer-node" /></xsl:call-template>
              <xsl:value-of select="concat(') { ', $refused, ' }')" />
            </line>
          </xsl:when>
          <xsl:otherwise><line><xsl:value-of select="$refused" /></line></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header">
          <xsl:choose>
            <xsl:when test="$record">
              <xsl:value-of select="concat('if (const auto ', $one, ' = std::find_if(', $named, '.begin(), ', $named, '.end(), [&amp;](const ')" />
              <xsl:call-template name="record-name" />
              <xsl:value-of select="concat('&amp; one) { return one.spot == next; }); ', $one, ' != ', $named, '.end())')" />
            </xsl:when>
            <xsl:when test="$taken"><xsl:value-of select="concat('if (const auto met = std::find(', $named, '.begin(), ', $named, '.end(), next); met != ', $named, '.end())')" /></xsl:when>
            <xsl:otherwise>
              <xsl:text>if (</xsl:text>
              <xsl:call-template name="spot-test"><xsl:with-param name="goer" select="$goer-node" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:with-param>
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:choose>
      <xsl:when test="$chained">
        <xsl:variable name="links"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chained" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#10;&#9;&#9;// the ', $links, ' after it, each link into the cell of the one ahead&#10;')" />
        <!-- shifted along rather than inserted at the front: GCC's Release
             build flags a vector insert as a null dereference -->
        <xsl:if test="collisions/collision/grow">
          <xsl:value-of select="concat('&#9;&#9;if (', $goer, '.growing &gt; 0) { --', $goer, '.growing; ', $links, '.push_back(', $goer, '.spot); }&#10;')" />
        </xsl:if>
        <xsl:value-of select="concat('&#9;&#9;if (!', $links, '.empty())&#10;&#9;&#9;{&#10;&#9;&#9;&#9;std::shift_right(', $links, '.begin(), ', $links, '.end(), 1);&#10;&#9;&#9;&#9;', $links, '.front() = ', $goer, '.spot;&#10;&#9;&#9;}&#10;')" />
      </xsl:when>
      <xsl:otherwise><xsl:text>&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$hops"><xsl:value-of select="concat('&#9;&#9;', $goer, ' = next;&#10;&#9;&#9;return true;&#10;&#9;}&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $goer, '.spot = next;&#10;&#9;}&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Whether every row of a map, its own or each scene's, is closed by
       pieces at its ends, and the first and last rows by pieces all along:
       nothing steps off it. -->
  <xsl:template name="map-walled">
    <xsl:param name="map" />
    <xsl:variable name="all">
      <xsl:for-each select="$map/group | $map/object"><xsl:value-of select="@char" /></xsl:for-each>
    </xsl:variable>
    <xsl:variable name="sets">
      <xsl:choose>
        <xsl:when test="$map/row"><set><xsl:copy-of select="$map/row" /></set></xsl:when>
        <xsl:otherwise>
          <xsl:for-each select="$scenes/objects/map[@name = $map/@name]"><set><xsl:copy-of select="row" /></set></xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="open">
      <xsl:for-each select="exsl:node-set($sets)/set">
        <xsl:if test="translate(row[1], $all, '') != '' or translate(row[last()], $all, '') != ''">x</xsl:if>
        <xsl:for-each select="row">
          <xsl:if test="translate(substring(., 1, 1), $all, '') != '' or translate(substring(., string-length(.)), $all, '') != ''">x</xsl:if>
        </xsl:for-each>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="$open = ''">yes</xsl:if>
  </xsl:template>

  <!-- shoveCrate(): one of a list a cell on, when nothing of its map is
       in that cell. -->
  <xsl:template name="shove-function">
    <xsl:variable name="list" select="." />
    <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
    <xsl:variable name="spot">
      <xsl:choose>
        <xsl:when test="count(. | $record-lists) = count($record-lists)"><xsl:value-of select="concat($one, '.spot')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// A ', $one, ' shoved a cell that way, when nothing is in that cell.&#10;&#9;bool ', $class, '::')" />
    <xsl:call-template name="shove-name" />
    <xsl:text>(</xsl:text>
    <xsl:call-template name="map-piece-type" />
    <xsl:value-of select="concat('&amp; ', $one, ', Spot way)&#10;&#9;{&#10;&#9;&#9;const Spot next{ ', $spot, '.column + way.column, ', $spot, '.row + way.row };&#10;&#9;&#9;if (')" />
    <xsl:for-each select="../group | ../object">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:call-template name="spot-test" />
    </xsl:for-each>
    <xsl:value-of select="concat(') { return false; }&#10;&#9;&#9;', $spot, ' = next;&#10;&#9;&#9;return true;&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- slideTiles(way): every one of a list as far as it goes that way, the
       nearest that way first so the rest come up behind it; one meeting
       its own kind runs the list's rule, whose <merge> takes the one met
       away and leaves the mover the sum, each once a slide. Whether any
       moved. -->
  <xsl:template name="slide-function">
    <xsl:variable name="list" select="." />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="map-piece-type" /></xsl:variable>
    <xsl:variable name="map-name"><xsl:call-template name="object-name"><xsl:with-param name="object" select=".." /></xsl:call-template></xsl:variable>
    <xsl:variable name="rule" select="collisions/collision[@class = current()/@class]" />
    <xsl:variable name="number"><xsl:call-template name="camel"><xsl:with-param name="name" select="$rule/merge/@variable" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// Every one of the ', @name, ' as far as it goes that way, the nearest that way first so the&#10;&#9;// rest come up behind it. One meeting its like takes it in, once a slide. Whether any moved.&#10;&#9;bool ', $class, '::')" />
    <xsl:call-template name="slide-name" />
    <xsl:text>(Spot way)&#10;&#9;{&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;std::stable_sort(', $named, '.begin(), ', $named, '.end(), [&amp;](const ', $type, '&amp; a, const ', $type, '&amp; b)&#10;')" />
    <xsl:text>&#9;&#9;&#9;{ return a.spot.column * way.column + a.spot.row * way.row &gt; b.spot.column * way.column + b.spot.row * way.row; });&#10;</xsl:text>
    <xsl:text>&#9;&#9;std::vector&lt;Spot&gt; made; // where one took another in this slide&#10;</xsl:text>
    <xsl:text>&#9;&#9;bool moved = false;&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $named, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.', $number, ' == 0) { continue; } // taken in already&#10;')" />
    <xsl:text>&#9;&#9;&#9;for (;;)&#10;&#9;&#9;&#9;{&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const Spot next{ ', $one, '.spot.column + way.column, ', $one, '.spot.row + way.row };&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (next.column &lt; 0 || next.row &lt; 0 || next.column &gt;= ', $map-name, 'Columns || next.row &gt;= ', $map-name, 'Rows) { break; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const auto met = std::find_if(', $named, '.begin(), ', $named, '.end(), [&amp;](const ', $type, '&amp; other) { return other.spot == next &amp;&amp; other.', $number, ' != 0; });&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (met != ', $named, '.end())&#10;&#9;&#9;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;if (met-&gt;', $number, ' != ', $one, '.', $number, ' || contains(made, next) || contains(made, ', $one, '.spot)) { break; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $one, '.', $number, ' += met-&gt;', $number, ';&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;met-&gt;', $number, ' = 0; // taken away below&#10;')" />
    <xsl:text>&#9;&#9;&#9;&#9;&#9;made.push_back(next);&#10;</xsl:text>
    <xsl:for-each select="$rule/merge/following-sibling::*">
      <xsl:text>&#9;&#9;&#9;&#9;&#9;</xsl:text>
      <xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$list" /></xsl:apply-templates>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;&#9;&#9;&#9;}&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.spot = next;&#10;&#9;&#9;&#9;&#9;moved = true;&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;std::erase_if(', $named, ', [](const ', $type, '&amp; ', $one, ') { return ', $one, '.', $number, ' == 0; });&#10;')" />
    <xsl:text>&#9;&#9;return moved;&#10;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- look(crate): an action of one of a list, its verbs on that one. -->
  <xsl:template name="map-action-function">
    <xsl:variable name="list" select="../.." />
    <xsl:variable name="one"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="count($list | $chain-lists) = count($chain-lists)"><xsl:value-of select="concat('&#10;&#9;// ', @name, ': what a ', $one, ' does when told.&#10;&#9;void ', $class, '::')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#10;&#9;// ', @name, ': what one of the ', $list/@name, ' does when told.&#10;&#9;void ', $class, '::')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@name" /></xsl:call-template>
    <xsl:text>(</xsl:text>
    <xsl:for-each select="$list"><xsl:call-template name="map-piece-type" /></xsl:for-each>
    <xsl:value-of select="concat('&amp; ', $one, ')&#10;&#9;{&#10;')" />
    <xsl:variable name="body">
      <xsl:for-each select="*">
        <xsl:choose>
          <xsl:when test="self::condition">
            <xsl:variable name="inner">
              <xsl:for-each select="*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal)]">
                <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$list" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates></line>
              </xsl:for-each>
            </xsl:variable>
            <xsl:variable name="test"><xsl:call-template name="test"><xsl:with-param name="self" select="$list" /></xsl:call-template></xsl:variable>
            <xsl:call-template name="block-lines">
              <xsl:with-param name="header" select="concat('if (', $test, ')')" />
              <xsl:with-param name="lines" select="exsl:node-set($inner)/line" />
            </xsl:call-template>
          </xsl:when>
          <xsl:otherwise>
            <line><xsl:apply-templates select="." mode="cell"><xsl:with-param name="self" select="$list" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates></line>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- Whether the cell stepped into holds this list or piece. -->
  <xsl:template name="spot-test">
    <xsl:param name="goer" select="/.." />
    <xsl:param name="spot" select="'next'" />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="@name = $goer/chain/@object"><xsl:call-template name="chain-test-name"><xsl:with-param name="goer" select="$goer" /></xsl:call-template><xsl:value-of select="concat('(', $spot, ')')" /></xsl:when>
      <xsl:when test="count(. | $record-lists) = count($record-lists)">
        <xsl:value-of select="concat('std::any_of(', $named, '.begin(), ', $named, '.end(), [&amp;](const ')" />
        <xsl:call-template name="record-name" />
        <xsl:value-of select="concat('&amp; one) { return one.spot == ', $spot, '; })')" />
      </xsl:when>
      <xsl:when test="self::group"><xsl:value-of select="concat('contains(', $named, ', ', $spot, ')')" /></xsl:when>
      <xsl:when test="count(. | $goers) = count($goers)"><xsl:value-of select="concat($spot, ' == ', $named, '.spot')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($spot, ' == ', $named)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- inBody(): the links but the tail, which moves on as the head comes
       unless it grows. -->
  <xsl:template name="chain-test-function">
    <xsl:variable name="goer"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="links"><xsl:call-template name="object-name"><xsl:with-param name="object" select="../group[@name = current()/chain/@object]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// Whether the ', $links, ' is in that cell; its tail moves on as the ', $goer, ' comes')" />
    <xsl:if test="collisions/collision/grow">, unless it grows</xsl:if>
    <xsl:value-of select="concat('.&#10;&#9;bool ', $class, '::')" />
    <xsl:call-template name="chain-test-name" />
    <xsl:text>(Spot spot) const&#10;&#9;{&#10;</xsl:text>
    <xsl:text>&#9;&#9;const auto end = </xsl:text>
    <xsl:if test="collisions/collision/grow"><xsl:value-of select="concat($goer, '.growing &gt; 0 || ')" /></xsl:if>
    <xsl:value-of select="concat($links, '.empty() ? ', $links, '.end() : ', $links, '.end() - 1;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;return std::find(', $links, '.begin(), end, spot) != end;&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- freeSpot(): a cell at random that nothing is in; nor the cell a
       piece steps into, when it comes of a step (Snake's food). -->
  <xsl:variable name="free-stepping" select="boolean($cell-maps//spawn[free])" />
  <xsl:template name="free-spot-function">
    <xsl:variable name="map" select="$free-map" />
    <xsl:variable name="map-name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$map" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// A cell of the ', $map/@name, ' at random that nothing is in')" />
    <xsl:if test="$free-stepping">, nor stepping into</xsl:if>
    <xsl:value-of select="concat('; none when it is full.&#10;&#9;std::optional&lt;Spot&gt; ', $class, '::freeSpot(')" />
    <xsl:if test="$free-stepping">Spot stepping</xsl:if>
    <xsl:text>)&#10;&#9;{&#10;&#9;&#9;std::vector&lt;Spot&gt; free;&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;for (int row = 0; row &lt; ', $map-name, 'Rows; ++row)&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;for (int column = 0; column &lt; ', $map-name, 'Columns; ++column)&#10;&#9;&#9;&#9;{&#10;')" />
    <xsl:text>&#9;&#9;&#9;&#9;const Spot spot{ column, row };&#10;&#9;&#9;&#9;&#9;if (</xsl:text>
    <xsl:if test="$free-stepping">spot == stepping || </xsl:if>
    <xsl:for-each select="$map/group | $map/object">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:call-template name="spot-test"><xsl:with-param name="spot" select="'spot'" /></xsl:call-template>
    </xsl:for-each>
    <xsl:text>) { continue; }&#10;&#9;&#9;&#9;&#9;free.push_back(spot);&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
    <xsl:text>&#9;&#9;if (free.empty()) { return std::nullopt; }&#10;</xsl:text>
    <xsl:text>&#9;&#9;return free[std::uniform_int_distribution&lt;std::size_t&gt;(0, free.size() - 1)(random)];&#10;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- In frame(): each piece that goes, as often as its time owes a step. -->
  <xsl:template name="map-steps">
    <xsl:param name="after" select="true()" />
    <xsl:for-each select="$goers">
      <xsl:variable name="goer"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:if test="$after or position() &gt; 1"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;// the ', $goer, ' goes on, a cell every so often&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $goer, '.going)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $goer, '.wait -= elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;while (', $goer, '.wait &lt;= 0)&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;', $goer, '.wait += ', $goer, '.every;&#10;&#9;&#9;&#9;&#9;')" />
      <xsl:call-template name="step-name" />
      <xsl:text>();&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$chain-lists">
      <xsl:if test="$after or $goers or position() &gt; 1"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:call-template name="chain-steps" />
    </xsl:for-each>
  </xsl:template>

  <!-- A verb on stepping into a cell is written as anywhere else, but
       for those that take or add pieces. -->
  <xsl:template match="*" mode="cell">
    <xsl:param name="self" />
    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
  </xsl:template>

  <!-- The drawing of a map's pieces, each in the middle of its cell. -->
  <xsl:template name="map-draw-lines">
    <xsl:variable name="map"><xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="group[not(hidden)] | object">
      <xsl:choose>
      <xsl:when test="count(. | $chain-lists) = count($chain-lists)">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
        <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
        <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $named, ') { draw', $type, '(picture, ', $one, '); }')" /></line>
      </xsl:when>
      <xsl:otherwise>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="record" select="count(. | $record-lists) = count($record-lists)" />
      <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
      <xsl:variable name="spot">
        <xsl:choose>
          <xsl:when test="$record"><xsl:value-of select="concat($one, '.spot')" /></xsl:when>
          <xsl:when test="self::group">spot</xsl:when>
          <xsl:when test="count(. | $goers) = count($goers)"><xsl:value-of select="concat('game.', $named, '.spot')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('game.', $named)" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="shape">
        <xsl:choose>
          <xsl:when test="count(. | $looked-lists) = count($looked-lists)">
            <xsl:text>draw</xsl:text>
            <xsl:call-template name="record-name" />
            <xsl:value-of select="concat('(picture, ', $one, ');')" />
          </xsl:when>
          <xsl:when test="sprite/bitmap">
            <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = current()/sprite/bitmap/@from]" />
            <xsl:variable name="style" select="/game/styles/style[@name = $bitmap/@style]" />
            <xsl:variable name="scale" select="normalize-space(($bitmap/scale | $style/scale)[1])" />
            <xsl:variable name="size" select="concat('{ ', string-length(normalize-space($bitmap/row[1])) * $scale, ', ', count($bitmap/row) * $scale, ' }')" />
            <xsl:text>picture.pixels(</xsl:text>
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
            <xsl:value-of select="concat(', on', $map, '(', $spot, ', ', $size, '), ', $size)" />
            <xsl:if test="($bitmap/color | $style/color)[not(@char)]">
              <xsl:text>, </xsl:text>
              <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(($bitmap/color[not(@char)] | $style/color)[1])" /></xsl:call-template>
            </xsl:if>
            <xsl:text>);</xsl:text>
          </xsl:when>
          <xsl:when test="sprite/text">
            <!-- its own number, in the middle of its cell -->
            <xsl:variable name="style"><xsl:call-template name="style-name"><xsl:with-param name="style" select="sprite/text/@style" /></xsl:call-template></xsl:variable>
            <xsl:variable name="number"><xsl:call-template name="camel"><xsl:with-param name="name" select="sprite/text/number/self" /></xsl:call-template></xsl:variable>
            <xsl:value-of select="concat('const std::string words = std::to_string(', $one, '.', $number, '); picture.text(words, ', $style, ', on', $map, '(', $spot, ', picture.measure(words, ', $style, ')));')" />
          </xsl:when>
          <xsl:when test="sprite/circle">
            <xsl:value-of select="concat(substring-before($box, 'box('), 'disc(on', $map, '(', $spot, ', {}), ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="sprite/circle/radius" /></xsl:call-template>
            <xsl:text>, </xsl:text>
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/circle/color)" /></xsl:call-template>
            <xsl:text>);</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:variable name="size">
              <xsl:text>{ </xsl:text>
              <xsl:call-template name="value"><xsl:with-param name="node" select="sprite[1]/rectangle/width" /></xsl:call-template>
              <xsl:text>, </xsl:text>
              <xsl:call-template name="value"><xsl:with-param name="node" select="sprite[1]/rectangle/height" /></xsl:call-template>
              <xsl:text> }</xsl:text>
            </xsl:variable>
            <xsl:value-of select="concat($box, 'on', $map, '(', $spot, ', ', $size, '), ', $size, ', ')" />
            <xsl:call-template name="map-look-color"><xsl:with-param name="one" select="$one" /></xsl:call-template>
            <xsl:text>);</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <line>
        <xsl:choose>
          <xsl:when test="$record">
            <xsl:text>for (const </xsl:text>
            <xsl:call-template name="record-name" />
            <xsl:value-of select="concat('&amp; ', $one, ' : game.', $named, ') { ', $shape, ' }')" />
          </xsl:when>
          <xsl:when test="self::group"><xsl:value-of select="concat('for (const Spot&amp; spot : game.', $named, ') { ', $shape, ' }')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$shape" /></xsl:otherwise>
        </xsl:choose>
      </line>
      </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- A rectangle's colour, by its look when its looks differ only in
       colour: crate.look == Crate::Look::Home ? gold : peach. -->
  <xsl:template name="map-look-color">
    <xsl:param name="one" />
    <xsl:variable name="piece" select="." />
    <xsl:choose>
      <xsl:when test="count(sprite) &gt; 1">
        <xsl:for-each select="sprite[position() &gt; 1]">
          <xsl:sort select="position()" data-type="number" order="descending" />
          <xsl:value-of select="concat($one, '.look == ')" />
          <xsl:call-template name="look-name"><xsl:with-param name="object" select="$piece" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
          <xsl:text> ? </xsl:text>
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(rectangle/color)" /></xsl:call-template>
          <xsl:text> : </xsl:text>
        </xsl:for-each>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite[1]/rectangle/color)" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/rectangle/color)" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Lists whose looks differ in more than colour: drawn by a function each. -->
  <xsl:variable name="looked-lists" select="$map-lists[not(hidden)][sprite[2]][sprite[not(rectangle)] or sprite/rectangle[normalize-space(width) != normalize-space(../../sprite[1]/rectangle/width) or normalize-space(height) != normalize-space(../../sprite[1]/rectangle/height)]]" />

  <!-- drawSquare(): one of a list as its look draws it, in the middle of its cell. -->
  <xsl:template name="map-look-functions">
    <xsl:for-each select="$chain-lists">
      <xsl:call-template name="chain-draw-function" />
    </xsl:for-each>
    <xsl:for-each select="$looked-lists">
      <xsl:variable name="list" select="." />
      <xsl:variable name="one"><xsl:call-template name="map-one-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
      <xsl:variable name="map"><xsl:call-template name="type-word"><xsl:with-param name="name" select="../@name" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ' as its look draws it, in the middle of its cell.&#10;&#9;void draw', $type, '(Picture&amp; picture, const ', $type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;switch (', $one, '.look)&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="sprite">
        <xsl:text>&#9;&#9;case </xsl:text>
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
        <xsl:text>: </xsl:text>
        <xsl:choose>
          <xsl:when test="text">
            <xsl:variable name="style"><xsl:call-template name="style-name"><xsl:with-param name="style" select="text/@style" /></xsl:call-template></xsl:variable>
            <xsl:variable name="words"><xsl:call-template name="string"><xsl:with-param name="text" select="text/content" /></xsl:call-template></xsl:variable>
            <xsl:value-of select="concat('picture.text(', $words, ', ', $style, ', on', $map, '(', $one, '.spot, picture.measure(', $words, ', ', $style, ')));')" />
          </xsl:when>
          <xsl:when test="circle">
            <xsl:value-of select="concat('picture.disc(on', $map, '(', $one, '.spot, {}), ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="circle/radius" /></xsl:call-template>
            <xsl:text>, </xsl:text>
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(circle/color)" /></xsl:call-template>
            <xsl:text>);</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:variable name="size">
              <xsl:text>{ </xsl:text>
              <xsl:call-template name="value"><xsl:with-param name="node" select="rectangle/width" /></xsl:call-template>
              <xsl:text>, </xsl:text>
              <xsl:call-template name="value"><xsl:with-param name="node" select="rectangle/height" /></xsl:call-template>
              <xsl:text> }</xsl:text>
            </xsl:variable>
            <xsl:value-of select="concat('picture.box(on', $map, '(', $one, '.spot, ', $size, '), ', $size, ', ')" />
            <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(rectangle/color)" /></xsl:call-template>
            <xsl:text>);</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:text> break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- onField(): where something that big sits, in the middle of its cell. -->
  <xsl:template name="map-place-functions">
    <!-- the maps with something drawn on them -->
    <xsl:for-each select="$cell-maps[group[not(hidden)] | object]">
      <xsl:variable name="map"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// Where something that big sits on the ', @name, ': in the middle of its cell.&#10;&#9;sf::Vector2f on')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>(Spot spot, sf::Vector2f size)&#10;&#9;{&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;return ', $map, 'Position + sf::Vector2f{ (static_cast&lt;float&gt;(spot.column) + 0.5f) * ', $map, 'Tile.x, (static_cast&lt;float&gt;(spot.row) + 0.5f) * ', $map, 'Tile.y } - size / 2.0f;&#10;&#9;}&#10;')" />
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
