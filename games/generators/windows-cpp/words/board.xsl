<?xml version="1.0" encoding="UTF-8"?>
<!-- board.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A board game's pieces: those of a map that have <moves>, each side's the class a
     player <owns />. Its rules are a file of their own, board.h: whose piece is in each
     cell and what a side can do, for the game to ask and for the computer to play
     ahead on. What is in <moves> writes the part of it that is about it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="pieces" select="$maps/group[moves]" />
  <xsl:variable name="board-map" select="$pieces[1]/.." />
  <xsl:variable name="putting" select="$pieces[moves[not(step or jump or leap or slide or route)]]" />
  <xsl:variable name="hexagons" select="$board-map/cells/hex" />
  <!-- its lines and chains, asked after each move -->
  <xsl:variable name="board-lines" select="$board-map/checks/line[not(take)]" />
  <xsl:variable name="board-chains" select="$board-map/checks/connects" />

  <xsl:template match="map/group/moves | member/owns | owns/@class | moves/fall[not(* or @*)] | moves/flank[not(*)] | moves/flank/@class" mode="knows" />
  <xsl:template match="map/group/moves" mode="knows" priority="1">
    <xsl:variable name="class" select="../@class" />
    <xsl:choose>
      <xsl:when test="not($players/member/owns/@class = $class)">of a side no player owns</xsl:when>
      <xsl:when test="$pieces/parent::map[count(. | $board-map) != 1]">on more than one board</xsl:when>
      <xsl:when test="$players/member[3]">of more than two sides</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- none of a side's moves left: !boardNow().canMove(1) -->
  <xsl:template match="condition[@variable = 'moves'][@total = 'sum'][@class = //group/member/owns/@class]" mode="knows" priority="5">
    <xsl:if test="*[self::atleast or self::atmost or self::above or self::below or self::unequal] or not(equal = 0)">but whether there are any</xsl:if>
  </xsl:template>
  <xsl:template match="condition[@variable = 'moves'][@total = 'sum'][@class = //group/member/owns/@class]" mode="test" priority="5">
    <xsl:text>!boardNow().canMove(</xsl:text><xsl:call-template name="whose" />)<xsl:text />
  </xsl:template>
  <xsl:variable name="asks-moves" select="//condition[@variable = 'moves'][@total = 'sum'] or $putting/moves/flank and $looking-ahead" />

  <!-- 1 or 2: whose a class of piece is -->
  <xsl:template name="whose">
    <xsl:param name="class" select="@class" />
    <xsl:value-of select="count($players/member[owns/@class = $class]/preceding-sibling::member) + 1" />
  </xsl:template>

  <!-- <put />, as an action's verb: true when one more is there -->
  <xsl:template match="action/put[not(@* or *)]" mode="knows">
    <xsl:choose>
      <xsl:when test="not($putting)">where no piece is put</xsl:when>
      <xsl:when test="not(ancestor::map)">by what is in no cell</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="put" mode="refusable"><xsl:param name="thing" /><xsl:value-of select="concat('put(', $thing, '.cell)')" /></xsl:template>
  <xsl:template match="put" mode="statement"><xsl:param name="thing" /><xsl:value-of select="concat('put(', $thing, '.cell);')" /></xsl:template>

  <!-- checks of a board: <line class="x"> -->
  <xsl:template match="map[group/moves]/checks | connects/@class | connects/@from | connects/@to" mode="knows" />
  <xsl:template match="map[group/moves]/checks/line" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(@class = $players/member/owns/@class)">of no player's pieces</xsl:when>
      <xsl:when test="straight or alike or clear or fall or atleast != ../line[1]/atleast">with more to it than pieces side by side</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="map[group/moves]/checks" mode="check-board">
    <xsl:text>&#9;&#9;const Board now = boardNow();&#10;</xsl:text>
    <xsl:for-each select="line | connects">
      <xsl:value-of select="concat('&#9;&#9;if (now.has', substring('Line', 1, 4 * boolean(self::line)), substring('Chain', 1, 5 * boolean(self::connects)), '(')" /><xsl:call-template name="whose" /><xsl:text>))&#10;&#9;&#9;{&#10;</xsl:text>
      <xsl:for-each select="*[not(self::atleast)]"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="board-names">
    <xsl:if test="$pieces">&#9;&#9;Board boardNow() const;&#10;</xsl:if>
    <xsl:if test="//action/put">&#9;&#9;bool put(Cell spot);&#10;</xsl:if>
    <xsl:call-template name="moves-names" />
  </xsl:template>

  <xsl:template name="board-functions">
    <xsl:if test="$claiming"><xsl:call-template name="claims-now" /></xsl:if>
    <xsl:if test="$moving-pieces"><xsl:call-template name="moves-now" /><xsl:call-template name="moves-functions" /></xsl:if>
    <xsl:if test="$racing"><xsl:call-template name="race-functions" /></xsl:if>
    <xsl:if test="$pieces and not($claiming or $moving-pieces or $racing)">
      <xsl:text>&#10;&#9;// Whose piece is in each cell.&#10;&#9;Board Game::boardNow() const&#10;&#9;{&#10;&#9;&#9;Board now;&#10;</xsl:text>
      <xsl:for-each select="$pieces">
        <xsl:text>&#9;&#9;for (const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text> : </xsl:text><xsl:apply-templates select="." mode="field" />
        <xsl:text>) { </xsl:text><xsl:if test="$leaving"><xsl:text>if (!</xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>.gone) { </xsl:text></xsl:if>
        <xsl:text>now.at(</xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>.cell) = </xsl:text><xsl:call-template name="whose" /><xsl:text>; }</xsl:text><xsl:if test="$leaving"> }</xsl:if><xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;return now;&#10;&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$claiming and //action/put"><xsl:call-template name="claims-put" /></xsl:if>
    <xsl:if test="//action/put and not($claiming or $moving-pieces)">
      <xsl:variable name="map"><xsl:apply-templates select="$board-map" mode="field" /></xsl:variable>
      <xsl:text>
	// A new piece of the player's whose turn it is; false where the rules forbid it.
	bool Game::put(Cell spot)
	{
		const Board now = boardNow();
</xsl:text>
      <xsl:if test="$putting/moves/fall">&#9;&#9;spot = now.landing(spot);&#10;</xsl:if>
      <xsl:text>		if (!now.canPut(seat(), spot)) { return false; }
</xsl:text>
      <xsl:for-each select="$putting">
        <xsl:text>&#9;&#9;</xsl:text><xsl:if test="position() &gt; 1">else<xsl:if test="not(moves/flank)"><xsl:text> </xsl:text></xsl:if></xsl:if>
        <xsl:if test="position() != last()"><xsl:text>if (seat() == </xsl:text><xsl:call-template name="whose" />)<xsl:if test="not(moves/flank)"><xsl:text> </xsl:text></xsl:if></xsl:if>
        <xsl:choose>
          <xsl:when test="moves/flank">
            <xsl:variable name="others"><xsl:apply-templates select="$putting[@class = current()/moves/flank/@class]" mode="field" /></xsl:variable>
            <xsl:variable name="make"><xsl:text>putInCell(make</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(), ', $map, ', ')" /></xsl:variable>
            <xsl:text>&#10;&#9;&#9;</xsl:text>
            <xsl:value-of select="concat('{&#10;&#9;&#9;&#9;', $make, 'spot);&#10;&#9;&#9;&#9;for (const Cell turned : now.turned(')" /><xsl:call-template name="whose" />
            <xsl:value-of select="concat(', spot))&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;', $others, '.remove_if([&amp;](const Thing&amp; thing) { return thing.cell == turned; });&#10;&#9;&#9;&#9;&#9;', $make, 'turned);&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;')" />
          </xsl:when>
          <xsl:otherwise><xsl:text>{ putInCell(make</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(), ', $map, ', spot); }&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:if test="$last-marked">&#9;&#9;lastMove = { spot };&#10;</xsl:if>
      <xsl:for-each select="$board-map[checks]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="check-name" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
      <xsl:text>		return true;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- board.h -->
  <xsl:template name="board-header">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'board.h'" /></xsl:call-template>
    <xsl:text>//
// The board as its rules see it: whose piece is in each cell, and what each side
// can do. The game asks it</xsl:text><xsl:if test="$looking-ahead">, and the computer plays ahead on copies of it</xsl:if><xsl:text>.

#pragma once

#include "verbs.h"

#include &lt;array&gt;
</xsl:text><xsl:if test="$racing">#include &lt;compare&gt;&#10;#include &lt;optional&gt;&#10;</xsl:if><xsl:text>#include &lt;vector&gt;

namespace </xsl:text><xsl:call-template name="namespace" /><xsl:text>
{
</xsl:text>
    <xsl:if test="$racing"><xsl:call-template name="race-header" /></xsl:if>
    <xsl:if test="not($racing)"><xsl:call-template name="cells-header" /></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
  <xsl:template name="cells-header">
    <xsl:if test="$claiming"><xsl:call-template name="claims-kinds" /></xsl:if><xsl:if test="$moving-pieces"><xsl:call-template name="moves-kinds" /></xsl:if><xsl:text>	struct Board
	{
		static constexpr int columns = </xsl:text><xsl:value-of select="string-length($board-map/row[1])" /><xsl:text>;
		static constexpr int rows = </xsl:text><xsl:value-of select="count($board-map/row)" /><xsl:text>;
</xsl:text>
    <xsl:if test="$claiming"><xsl:call-template name="claims-struct" /></xsl:if>
    <xsl:if test="$moving-pieces"><xsl:call-template name="moves-struct" /></xsl:if>
    <xsl:if test="not($claiming or $moving-pieces)"><xsl:text>
		std::array&lt;int, columns * rows&gt; sides{}; // whose each cell is, 1 or 2; 0 of a free one

		bool has(Cell cell) const { return cell.column &gt;= 1 &amp;&amp; cell.column &lt;= columns &amp;&amp; cell.row &gt;= 1 &amp;&amp; cell.row &lt;= rows; }
		int&amp; at(Cell cell) { return sides[static_cast&lt;std::size_t&gt;((cell.row - 1) * columns + cell.column - 1)]; }
		int at(Cell cell) const { return sides[static_cast&lt;std::size_t&gt;((cell.row - 1) * columns + cell.column - 1)]; }
</xsl:text></xsl:if>
    <xsl:if test="$putting and not($claiming)">
      <xsl:text>
		bool canPut(int side, Cell cell) const;
		std::vector&lt;Cell&gt; puts(int side) const; // each cell it can put a piece in
</xsl:text><xsl:if test="$asks-moves">&#9;&#9;bool canMove(int side) const;&#10;</xsl:if><xsl:text>		void put(int side, Cell cell);
</xsl:text>
    </xsl:if>
    <xsl:if test="$putting/moves/fall">&#9;&#9;Cell landing(Cell cell) const; // of a piece let fall in that column&#10;</xsl:if>
    <xsl:if test="$putting/moves/flank">&#9;&#9;std::vector&lt;Cell&gt; turned(int side, Cell cell) const; // the pieces one put there would trap&#10;</xsl:if>
    <xsl:if test="$board-lines">&#9;&#9;bool hasLine(int side) const;&#10;</xsl:if>
    <xsl:if test="$board-chains">&#9;&#9;bool hasChain(int side) const;&#10;</xsl:if>
    <xsl:text>	};
</xsl:text>
    <xsl:if test="$moving-pieces"><xsl:call-template name="moves-after" /></xsl:if>
    <xsl:call-template name="skill-types" />
  </xsl:template>

  <!-- the ways a line of pieces runs, one of the two ways round -->
  <xsl:template name="line-ways">
    <xsl:choose>
      <xsl:when test="$hexagons">{ Cell{ 1, 0 }, Cell{ 0, 1 }, Cell{ 1, -1 } }</xsl:when>
      <xsl:otherwise>{ Cell{ 1, 0 }, Cell{ 0, 1 }, Cell{ 1, 1 }, Cell{ 1, -1 } }</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- board.cpp -->
  <xsl:template name="board-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'board.cpp'" /></xsl:call-template>
    <xsl:if test="$racing"><xsl:call-template name="race-file" /></xsl:if>
    <xsl:if test="not($racing)"><xsl:call-template name="cells-file" /></xsl:if>
  </xsl:template>
  <xsl:template name="cells-file">
    <xsl:text>
#include "board.h"

#include &lt;algorithm&gt;
</xsl:text><xsl:if test="$weights[self::middle]">#include &lt;cstdlib&gt;&#10;</xsl:if><xsl:text>#include &lt;iterator&gt;
</xsl:text><xsl:if test="$slipping or $claiming or $moving-pieces or $board-chains">#include &lt;utility&gt;&#10;</xsl:if><xsl:text>
namespace </xsl:text><xsl:call-template name="namespace" /><xsl:text>
{
	namespace
	{
</xsl:text><xsl:if test="$board-lines">&#9;&#9;constexpr Cell operator*(Cell way, int times) { return { way.column * times, way.row * times }; }&#10;</xsl:if>
    <xsl:if test="$putting/moves/flank or $board-lines">
      <xsl:text>
		// </xsl:text><xsl:choose><xsl:when test="$putting/moves/flank">All eight ways a line may run.</xsl:when><xsl:otherwise>The ways a line may run.</xsl:otherwise></xsl:choose><xsl:text>
		constexpr std::array ways</xsl:text>
      <xsl:choose>
        <xsl:when test="$putting/moves/flank">{ Cell{ -1, -1 }, Cell{ 0, -1 }, Cell{ 1, -1 }, Cell{ -1, 0 }, Cell{ 1, 0 }, Cell{ -1, 1 }, Cell{ 0, 1 }, Cell{ 1, 1 } }</xsl:when>
        <xsl:otherwise><xsl:call-template name="line-ways" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>;
</xsl:text>
    </xsl:if>
    <xsl:if test="$board-lines"><xsl:text>
		constexpr int longEnough = </xsl:text><xsl:value-of select="normalize-space($board-lines[1]/atleast)" /><xsl:text>; // for a line
</xsl:text></xsl:if>
    <xsl:text>
		// The cells, row after row.
		constexpr auto allCells = []
		{
			std::array&lt;Cell, Board::columns * Board::rows&gt; cells{};
			for (std::size_t i = 0; i &lt; cells.size(); ++i) { cells[i] = { static_cast&lt;int&gt;(i) % Board::columns + 1, static_cast&lt;int&gt;(i) / Board::columns + 1 }; }
			return cells;
		}();
	}
</xsl:text>
    <xsl:if test="$claiming"><xsl:call-template name="claims-rules" /></xsl:if>
    <xsl:if test="$moving-pieces"><xsl:call-template name="moves-rules" /></xsl:if>
    <xsl:if test="$putting and not($claiming)"><xsl:call-template name="put-rules" /></xsl:if>
    <xsl:if test="$board-lines">
      <xsl:text>
	bool Board::hasLine(int side) const
	{
		for (const Cell from : allCells)
		{
			for (const Cell way : ways)
			{
				int many = 0;
				while (has(from + way * many) &amp;&amp; at(from + way * many) == side) { ++many; }
				if (many &gt;= longEnough) { return true; }
			}
		}
		return false;
	}
</xsl:text>
    </xsl:if>
    <xsl:call-template name="chain-rules" />
    <xsl:call-template name="looking-ahead" />
    <xsl:text>}
</xsl:text>
  </xsl:template>

  <xsl:template name="put-rules">
    <xsl:text>
	bool Board::canPut(</xsl:text><xsl:choose><xsl:when test="$putting/moves/flank">int side</xsl:when><xsl:otherwise>int</xsl:otherwise></xsl:choose><xsl:text>, Cell cell) const
	{
		return has(cell) &amp;&amp; at(cell) == 0</xsl:text>
    <xsl:if test="$putting/moves/fall"> &amp;&amp; landing(cell) == cell</xsl:if>
    <xsl:if test="$putting/moves/flank"> &amp;&amp; !turned(side, cell).empty()</xsl:if>
    <xsl:text>;
	}

	std::vector&lt;Cell&gt; Board::puts(int side) const
	{
		std::vector&lt;Cell&gt; cells;
		std::ranges::copy_if(allCells, std::back_inserter(cells), [&amp;](Cell cell) { return canPut(side, cell); });
		return cells;
	}

</xsl:text><xsl:if test="$asks-moves"><xsl:text>	bool Board::canMove(int side) const
	{
		return std::ranges::any_of(allCells, [&amp;](Cell cell) { return canPut(side, cell); });
	}

</xsl:text></xsl:if><xsl:text>	void Board::put(int side, Cell cell)
	{
</xsl:text>
    <xsl:if test="$putting/moves/flank">&#9;&#9;for (const Cell other : turned(side, cell)) { at(other) = side; }&#10;</xsl:if>
    <xsl:text>		at(cell) = side;
	}
</xsl:text>
    <xsl:if test="$putting/moves/fall">
      <xsl:text>
	Cell Board::landing(Cell cell) const
	{
		cell.row = 1;
		while (cell.row &lt; rows &amp;&amp; at({ cell.column, cell.row + 1 }) == 0) { ++cell.row; }
		return cell;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$putting/moves/flank">
      <xsl:text>
	std::vector&lt;Cell&gt; Board::turned(int side, Cell cell) const
	{
		std::vector&lt;Cell&gt; all;
		for (const Cell way : ways)
		{
			std::vector&lt;Cell&gt; line; // of the other side's, with one of its own at the end
			Cell next = cell + way;
			for (; has(next) &amp;&amp; at(next) == 3 - side; next = next + way) { line.push_back(next); }
			if (has(next) &amp;&amp; at(next) == side) { all.insert(all.end(), line.begin(), line.end()); }
		}
		return all;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
