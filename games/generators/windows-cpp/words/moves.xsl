<?xml version="1.0" encoding="UTF-8"?>
<!-- moves.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <moves> of pieces that go from cell to cell: <step>, <slide>, <jump> and <leap>. The
     board then holds what stands in each cell, by its side and its look, and board.cpp
     says how each of them goes. One hop is what a player makes with one press; a whole
     move, a run of jumps to its end, is what the computer chooses between.

     The picker's verbs: <pick> takes up a piece, <place> moves it and <drop> puts it
     back. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="moving-pieces" select="$pieces[moves[step or jump or leap or slide]]" />
  <xsl:variable name="hop-kinds" select="$moving-pieces/moves" />
  <xsl:variable name="straight-ways" select="' 1,0 -1,0 0,1 0,-1 '" />

  <xsl:template match="moves/forced | moves/step | moves/slide | moves/jump | moves/leap | moves/promote | moves/promote/row | moves/promote/@sprite | moves/step/x | moves/step/y | moves/slide/x | moves/slide/y | moves/jump/x | moves/jump/y | moves/leap/x | moves/leap/y | moves/step/@class | moves/slide/@class | moves/jump/@class | moves/@sprite" mode="knows" priority="3" />
  <xsl:template match="map/group/moves[step or jump or leap or slide]" mode="knows" priority="4">
    <xsl:variable name="own" select="../@class" />
    <xsl:variable name="foe" select="$players/member[not(owns/@class = $own)]/owns/@class" />
    <xsl:choose>
      <xsl:when test="not($players/member/owns/@class = $own) or count($players/member) != 2">of a side no player owns, or of more than two</xsl:when>
      <xsl:when test="$pieces[count(. | $moving-pieces) != count($moving-pieces)]">beside pieces that are put</xsl:when>
      <xsl:when test="$moving-pieces/parent::map[count(. | $board-map) != 1]">on more than one board</xsl:when>
      <xsl:when test="*/@class[parent::step or parent::slide or parent::jump][. != $foe]">that take pieces of their own side</xsl:when>
      <xsl:when test="slide[not(@class)] or step/x[string(number(.)) = 'NaN']">that slide and take nothing, or by a name</xsl:when>
      <xsl:when test="leap and (jump or forced) or $hop-kinds[forced] and $hop-kinds[not(forced)]">of jumps and leaps both, or forced for some</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- <toward class="bottom" />: the cells of that class, on a map laid in the same place -->
  <xsl:variable name="goals" select="$moving-pieces/moves/toward" />
  <xsl:variable name="goal-map" select="//map[group/@class = $goals[1]/@class]" />
  <xsl:template match="moves/toward | moves/toward/@class" mode="knows" priority="3" />
  <xsl:template match="moves/toward" mode="knows" priority="4">
    <xsl:if test="not($goal-map[group/@class = $second-side-goal]) or string($goal-map/position) != string($board-map/position) or string($goal-map/tile) != string($board-map/tile) or count($goal-map/row) != count($board-map/row)">a class of no other map laid there</xsl:if>
  </xsl:template>
  <xsl:variable name="second-side-goal" select="$moving-pieces[@class = $second-side]/moves/toward/@class" />
  <xsl:variable name="first-goals" select="$goal-map/group[@class = $goals/@class][@class != $second-side-goal]" />
  <xsl:variable name="second-goals" select="$goal-map/group[@class = $second-side-goal]" />

  <!-- the live numbers: how many of its cells have a piece, how many of its pieces are there -->
  <xsl:template match="condition[@total = 'sum'][@variable = 'covered'][@class = //moves/toward/@class][atleast]" mode="test" priority="3">
    <xsl:value-of select="concat('boardNow().covered(', 1 + (@class = $second-side-goal), ') &gt;= ', normalize-space(atleast))" />
  </xsl:template>
  <xsl:template match="condition[@total = 'sum'][@variable = 'arrived'][@class = //map/group[moves/toward]/@class][atleast]" mode="test" priority="3">
    <xsl:value-of select="concat('boardNow().arrived(', 1 + (@class = $second-side), ') &gt;= ', normalize-space(atleast))" />
  </xsl:template>
  <xsl:template match="condition[@variable = 'covered' or @variable = 'arrived']/@total" mode="knows" priority="3" />

  <xsl:template name="goals-struct">
    <xsl:if test="$goals"><xsl:text>		int covered(int side) const; // of the cells that side is going to, those with a piece
		int arrived(int side) const; // of its pieces, those that are there
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="goals-rows">
    <xsl:variable name="others"><xsl:for-each select="$goal-map/group[count(. | $first-goals | $second-goals) != count($first-goals | $second-goals)]"><xsl:value-of select="@char" /></xsl:for-each></xsl:variable>
    <xsl:text>		// Where the sides are going: the cells of each, by its number.
		constexpr std::string_view goals[]{
</xsl:text>
    <xsl:for-each select="$goal-map/row"><xsl:value-of select="concat('&#9;&#9;&#9;&quot;', translate(., concat($first-goals/@char, $second-goals/@char, $others), concat('12', translate($others, $others, '....................'))), '&quot;,&#10;')" /></xsl:for-each>
    <xsl:text>		};

		bool isGoal(int side, Cell cell)
		{
			return goals[static_cast&lt;std::size_t&gt;(cell.row - 1)][static_cast&lt;std::size_t&gt;(cell.column - 1)] == (side == 1 ? '1' : '2');
		}
</xsl:text>
    <xsl:if test="$weights[self::toward or self::hindmost]"><xsl:text>
		int stepsBetween(Cell from, Cell to)
		{
			const int across = std::abs(to.column - from.column);
			const int down = std::abs(to.row - from.row);
			return </xsl:text><xsl:choose><xsl:when test="$hexagons">(across + down + std::abs(to.column - from.column + to.row - from.row)) / 2</xsl:when><xsl:otherwise>std::max(across, down)</xsl:otherwise></xsl:choose><xsl:text>;
		}

		// The goal's cell furthest from the middle of the board.
		Cell tipOf(int side)
		{
			Cell tip;
			int furthest = -1;
			for (const Cell cell : allCells)
			{
				const int across = std::abs(2 * cell.column - Board::columns - 1);
				const int down = std::abs(2 * cell.row - Board::rows - 1);
				const int steps = </xsl:text><xsl:choose><xsl:when test="$hexagons">(across + down + std::abs(2 * (cell.column + cell.row - 1) - Board::columns - Board::rows)) / 2</xsl:when><xsl:otherwise>across + down</xsl:otherwise></xsl:choose><xsl:text>;
				if (isGoal(side, cell) &amp;&amp; steps / 2 &gt; furthest) { tip = cell; furthest = steps / 2; }
			}
			return tip;
		}
		const Cell tips[]{ tipOf(1), tipOf(2) };
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="goals-rules">
    <xsl:text>
	int Board::covered(int side) const
	{
		return static_cast&lt;int&gt;(std::ranges::count_if(allCells, [&amp;](Cell cell) { return isGoal(side, cell) &amp;&amp; at(cell) != Piece::None; }));
	}

	int Board::arrived(int side) const
	{
		return static_cast&lt;int&gt;(std::ranges::count_if(allCells, [&amp;](Cell cell) { return isGoal(side, cell) &amp;&amp; isOf(side, cell); }));
	}
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/toward" mode="weighs"><xsl:text>
		// How many steps nearer its pieces are to the far tip of where they are
		// going than the other side's to theirs.
		float towardOf(const Board&amp; board, int side)
		{
			const auto far = [&amp;](int one)
			{
				int steps = 0;
				for (const Cell cell : allCells) { if (board.isOf(one, cell)) { steps += stepsBetween(cell, tips[one - 1]); } }
				return steps;
			};
			return static_cast&lt;float&gt;(far(3 - side) - far(side));
		}
</xsl:text></xsl:template>
  <xsl:template match="strategy/hindmost" mode="weighs"><xsl:text>
		// The same of the piece furthest behind: left there, it is shut in.
		float hindmostOf(const Board&amp; board, int side)
		{
			const auto far = [&amp;](int one)
			{
				int steps = 0;
				for (const Cell cell : allCells) { if (board.isOf(one, cell)) { steps = std::max(steps, stepsBetween(cell, tips[one - 1])); } }
				return steps;
			};
			return static_cast&lt;float&gt;(far(3 - side) - far(side));
		}
</xsl:text></xsl:template>
  <xsl:template name="goals-search"><xsl:text>
		// Whether a side has filled where it is going: all its pieces there, or
		// every cell taken and one of them its own.
		bool hasFilled(const Board&amp; board, int side)
		{
			const int there = board.arrived(side);
			const auto own = std::ranges::count_if(allCells, [&amp;](Cell cell) { return board.isOf(side, cell); });
			const auto all = std::ranges::count_if(allCells, [&amp;](Cell cell) { return isGoal(side, cell); });
			return there == own || (there &gt; 0 &amp;&amp; board.covered(side) == all);
		}
</xsl:text></xsl:template>

  <xsl:template match="map/group[moves]/sprite/@name" mode="knows" />

  <!-- the picker's -->
  <xsl:template match="map/object/actions/action/pick | pick/only | map/object/actions/action/place" mode="knows"><xsl:if test="not($moving-pieces) or @class">where no piece goes from cell to cell</xsl:if></xsl:template>
  <xsl:template match="map/object/actions/action/drop" mode="knows" priority="3"><xsl:if test="not($moving-pieces)">by one that carries nothing</xsl:if></xsl:template>
  <xsl:template match="pick" mode="refusable" priority="2"><xsl:param name="thing" /><xsl:value-of select="concat('pick(', $thing, '.cell)')" /></xsl:template>
  <xsl:template match="pick[only]" mode="refusable" priority="3">pickOnly()</xsl:template>
  <xsl:template match="place" mode="refusable" priority="2"><xsl:param name="thing" /><xsl:value-of select="concat('place(', $thing, '.cell)')" /></xsl:template>
  <xsl:template match="map//drop" mode="refusable" priority="2">drop()</xsl:template>
  <xsl:template match="pick | place | map//drop" mode="statement" priority="2"><xsl:param name="thing" /><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>;<xsl:text /></xsl:template>

  <!-- RedKing: a piece as the board tells it, its side and its look -->
  <xsl:key name="kinds-of-piece" match="map/group[moves]/sprite" use="concat(../@class, '/', @name)" />
  <xsl:variable name="piece-kinds" select="$moving-pieces/sprite[generate-id() = generate-id(key('kinds-of-piece', concat(../@class, '/', @name))[1])]" />
  <xsl:template match="sprite" mode="piece-kind">
    <xsl:call-template name="capital"><xsl:with-param name="name"><xsl:call-template name="camel"><xsl:with-param name="name" select="../@class" /></xsl:call-template></xsl:with-param></xsl:call-template>
    <xsl:if test="@name"><xsl:call-template name="capital"><xsl:with-param name="name"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:with-param></xsl:call-template></xsl:if>
  </xsl:template>
  <xsl:template name="lower">
    <xsl:param name="name" />
    <xsl:value-of select="concat(translate(substring($name, 1, 1), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), substring($name, 2))" />
  </xsl:template>
  <xsl:variable name="second-side" select="$players/member[2]/owns/@class" />

  <!-- ways as a list: named where they are all there are of a sort -->
  <xsl:template name="ways-of">
    <xsl:param name="ways" />
    <xsl:variable name="straight" select="$ways[(x = 0) != (y = 0)]" />
    <xsl:choose>
      <xsl:when test="count($ways) = 8 or $hexagons and count($ways) = 6">everyWay</xsl:when>
      <xsl:when test="count($ways) = 4 and count($straight) = 4">straight</xsl:when>
      <xsl:when test="count($ways) = 4 and count($straight) = 0">slanted</xsl:when>
      <xsl:otherwise>
        <xsl:text>{ </xsl:text>
        <xsl:for-each select="$ways"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat('{ ', normalize-space(x), ', ', normalize-space(y), ' }')" /></xsl:for-each>
        <xsl:text> }</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="way-lists" select="$hop-kinds/step[not(@class)][1] | $hop-kinds/step[@class][1] | $hop-kinds/slide[1] | $hop-kinds/jump[1] | $hop-kinds/leap[1]" />
  <xsl:template name="named-ways">
    <xsl:variable name="used"><xsl:for-each select="$way-lists">
      <xsl:text> </xsl:text>
      <xsl:call-template name="ways-of"><xsl:with-param name="ways" select="../*[name() = name(current())][boolean(@class) = boolean(current()/@class)]" /></xsl:call-template>
    </xsl:for-each></xsl:variable>
    <xsl:if test="contains($used, 'everyWay')"><xsl:text>		const std::vector&lt;Cell&gt; everyWay</xsl:text><xsl:choose><xsl:when test="$hexagons">{ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, -1 }, { -1, 1 } };&#10;</xsl:when><xsl:otherwise>{ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } };&#10;</xsl:otherwise></xsl:choose></xsl:if>
    <xsl:if test="contains($used, 'straight')">&#9;&#9;const std::vector&lt;Cell&gt; straight{ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } };&#10;</xsl:if>
    <xsl:if test="contains($used, 'slanted')">&#9;&#9;const std::vector&lt;Cell&gt; slanted{ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } };&#10;</xsl:if>
  </xsl:template>

  <!-- board.h -->
  <xsl:template name="moves-kinds">
    <xsl:text>	// What stands in a cell.
	enum class Piece : unsigned char { None</xsl:text>
    <xsl:for-each select="$piece-kinds[not(../@class = $second-side)] | $piece-kinds[../@class = $second-side]"><xsl:sort select="number(../@class = $second-side)" data-type="number" /><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="piece-kind" /></xsl:for-each>
    <xsl:text> };
	int sideOf(Piece piece); // 1 or 2, and 0 of none

	// What a piece can do at once: where it comes to</xsl:text><xsl:if test="$hop-kinds[jump or step/@class or slide]">, where what it takes stands (column 0
	// when it takes nothing)</xsl:if><xsl:if test="$hop-kinds[jump or leap]">, and whether it may go on from there</xsl:if><xsl:text>.
	struct Hop
	{
		Cell to;
</xsl:text>
    <xsl:if test="$hop-kinds[jump or step/@class or slide]">&#9;&#9;Cell taken{};&#10;</xsl:if>
    <xsl:if test="$hop-kinds[jump or leap]">&#9;&#9;bool goesOn = false;&#10;</xsl:if>
    <xsl:text>	};

</xsl:text>
    <xsl:if test="$board-marks[self::moves]">&#9;std::vector&lt;Cell&gt; endsOf(const std::vector&lt;Hop&gt;&amp; hops);&#10;&#10;</xsl:if>
    <xsl:if test="$looking-ahead">&#9;struct Move;&#10;&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="moves-struct">
    <xsl:variable name="on" select="$hop-kinds[jump or leap]" />
    <xsl:text>
		std::array&lt;Piece, columns * rows&gt; cells{};
</xsl:text><xsl:call-template name="supply-fields" /><xsl:text>
		bool </xsl:text><xsl:value-of select="concat(substring('has', 1, 3 * not($board-map/cells/gap)), substring('isInside', 1, 8 * boolean($board-map/cells/gap)))" /><xsl:text>(Cell cell) const { return cell.column &gt;= 1 &amp;&amp; cell.column &lt;= columns &amp;&amp; cell.row &gt;= 1 &amp;&amp; cell.row &lt;= rows; }
</xsl:text><xsl:if test="$board-map/cells/gap">		bool has(Cell cell) const; // a cell, and not a gap
</xsl:if><xsl:if test="$board-map/cells/edge">		Cell along(Cell from, Cell way) const; // the cell at the end of the line drawn that way
</xsl:if><xsl:text>		Piece&amp; at(Cell cell) { return cells[static_cast&lt;std::size_t&gt;((cell.row - 1) * columns + cell.column - 1)]; }
		Piece at(Cell cell) const { return cells[static_cast&lt;std::size_t&gt;((cell.row - 1) * columns + cell.column - 1)]; }
		bool isFree(Cell cell) const { return has(cell) &amp;&amp; at(cell) == Piece::None; }
		bool isOf(int side, Cell cell) const { return has(cell) &amp;&amp; sideOf(at(cell)) == side; }

		std::vector&lt;Hop&gt; hops(Cell from</xsl:text><xsl:if test="$on">, bool goingOn = false</xsl:if><xsl:text>) const; // by the piece's own ways</xsl:text><xsl:if test="$on">; going on, only its <xsl:value-of select="concat(name(($hop-kinds/jump | $hop-kinds/leap)[1]), 's')" /></xsl:if><xsl:text>
</xsl:text>
    <xsl:if test="$hop-kinds/forced">&#9;&#9;std::vector&lt;Hop&gt; allowed(Cell from) const; // of those: only the jumps, when its side has any&#10;</xsl:if>
    <xsl:choose>
      <xsl:when test="$on">&#9;&#9;bool make(Cell from, const Hop&amp; hop); // true when it can go on&#10;</xsl:when>
      <xsl:otherwise>&#9;&#9;void make(Cell from, const Hop&amp; hop);&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>		bool canMove(int side) const;
</xsl:text>
    <xsl:if test="//pick/only or $board-marks[self::movable]">&#9;&#9;std::vector&lt;Cell&gt; movable(int side) const; // the cells of the pieces that can move&#10;</xsl:if>
    <xsl:if test="$looking-ahead">&#9;&#9;std::vector&lt;Move&gt; moves(int side) const;&#10;</xsl:if>
    <xsl:call-template name="supply-struct" />
    <xsl:call-template name="goals-struct" />
    <xsl:if test="$counts-turns"><xsl:text>
		bool operator==(const Board&amp;) const = default;
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="moves-after">
    <xsl:if test="$looking-ahead">
      <xsl:text>
	// A whole move: the cells to press at, first the piece's own, and the board after.
	struct Move
	{
		std::vector&lt;Cell&gt; cells;
		Board after;
	};
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- board.cpp -->
  <!-- the next cell that way: along the line drawn there, on a board with lines -->
  <xsl:template name="way-on">
    <xsl:param name="from" />
    <xsl:param name="way" select="'way'" />
    <xsl:choose>
      <xsl:when test="$board-map/cells/edge"><xsl:value-of select="concat('along(', $from, ', ', $way, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($from, ' + ', $way)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="moves-rules">
    <xsl:variable name="on" select="$hop-kinds[jump or leap]" />
    <xsl:variable name="second"><xsl:for-each select="$piece-kinds[../@class = $second-side][1]"><xsl:apply-templates select="." mode="piece-kind" /></xsl:for-each></xsl:variable>
    <xsl:text>
	namespace
	{
</xsl:text>
    <xsl:call-template name="board-shape" />
    <xsl:if test="$goals"><xsl:call-template name="goals-rows" /><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:call-template name="named-ways" />
    <xsl:text>
		// The ways a kind of piece goes.
		struct Goes
		{
</xsl:text>
    <xsl:if test="$hop-kinds/step[not(@class)]">&#9;&#9;&#9;std::vector&lt;Cell&gt; steps{}; // to a free cell&#10;</xsl:if>
    <xsl:if test="$hop-kinds/step[@class]">&#9;&#9;&#9;std::vector&lt;Cell&gt; takes{}; // steps that may take what is there&#10;</xsl:if>
    <xsl:if test="$hop-kinds/slide">&#9;&#9;&#9;std::vector&lt;Cell&gt; slides{}; // on and on, till something is in the way: it may take that&#10;</xsl:if>
    <xsl:if test="$hop-kinds/jump">&#9;&#9;&#9;std::vector&lt;Cell&gt; jumps{}; // over one of the other side's, which it takes&#10;</xsl:if>
    <xsl:if test="$hop-kinds/leap">&#9;&#9;&#9;std::vector&lt;Cell&gt; leaps{}; // over any piece&#10;</xsl:if>
    <xsl:if test="$hop-kinds/promote">&#9;&#9;&#9;int lastRow = 0; // where it becomes another&#10;&#9;&#9;&#9;Piece becomes = Piece::None;&#10;</xsl:if>
    <xsl:text>		};

		const Goes&amp; goesOf(Piece piece)
		{
</xsl:text>
    <xsl:for-each select="$piece-kinds">
      <xsl:variable name="moves" select="(../moves[@sprite = current()/@name] | ../moves[not(@sprite)][not(../moves/@sprite = current()/@name)])[1]" />
      <xsl:text>&#9;&#9;&#9;static const Goes </xsl:text><xsl:variable name="kind"><xsl:apply-templates select="." mode="piece-kind" /></xsl:variable><xsl:call-template name="lower"><xsl:with-param name="name" select="string($kind)" /></xsl:call-template><xsl:text>{</xsl:text>
      <xsl:variable name="said">
        <xsl:if test="$moves/step[not(@class)]">, .steps = <xsl:call-template name="ways-of"><xsl:with-param name="ways" select="$moves/step[not(@class)]" /></xsl:call-template></xsl:if>
        <xsl:if test="$moves/step[@class]">, .takes = <xsl:call-template name="ways-of"><xsl:with-param name="ways" select="$moves/step[@class]" /></xsl:call-template></xsl:if>
        <xsl:if test="$moves/slide">, .slides = <xsl:call-template name="ways-of"><xsl:with-param name="ways" select="$moves/slide" /></xsl:call-template></xsl:if>
        <xsl:if test="$moves/jump">, .jumps = <xsl:call-template name="ways-of"><xsl:with-param name="ways" select="$moves/jump" /></xsl:call-template></xsl:if>
        <xsl:if test="$moves/leap">, .leaps = <xsl:call-template name="ways-of"><xsl:with-param name="ways" select="$moves/leap" /></xsl:call-template></xsl:if>
        <xsl:for-each select="$moves/promote"><xsl:value-of select="concat(', .lastRow = ', normalize-space(row), ', .becomes = Piece::')" /><xsl:apply-templates select="../../sprite[@name = current()/@sprite]" mode="piece-kind" /></xsl:for-each>
      </xsl:variable>
      <xsl:value-of select="concat(substring($said, 2), ' };&#10;')" />
    </xsl:for-each>
    <xsl:text>			static const Goes nowhere;
			switch (piece)
			{
</xsl:text>
    <xsl:for-each select="$piece-kinds"><xsl:variable name="kind"><xsl:apply-templates select="." mode="piece-kind" /></xsl:variable><xsl:value-of select="concat('&#9;&#9;&#9;case Piece::', $kind, ': return ')" /><xsl:call-template name="lower"><xsl:with-param name="name" select="string($kind)" /></xsl:call-template>;<xsl:text>&#10;</xsl:text></xsl:for-each>
    <xsl:text>			case Piece::None: break;
			}
			return nowhere;
		}
	}

	int sideOf(Piece piece)
	{
		if (piece == Piece::None) { return 0; }
		return piece &lt; Piece::</xsl:text><xsl:value-of select="$second" /><xsl:text> ? 1 : 2;
	}

</xsl:text><xsl:if test="$board-map/cells/gap">	bool Board::has(Cell cell) const
	{
		return isInside(cell) &amp;&amp; shape[static_cast&lt;std::size_t&gt;(cell.row - 1)][static_cast&lt;std::size_t&gt;(cell.column - 1)] == '.';
	}

</xsl:if><xsl:if test="$board-map/cells/edge">	Cell Board::along(Cell from, Cell way) const
	{
		const char line = way.row == 0 ? '-' : way.column == 0 ? '|' : way.column == way.row ? '\\' : '/';
		const auto isLine = [&amp;](Cell cell) { return isInside(cell) &amp;&amp; shape[static_cast&lt;std::size_t&gt;(cell.row - 1)][static_cast&lt;std::size_t&gt;(cell.column - 1)] == line; };
		Cell next = from + way;
		if (!isLine(next)) { return {}; } // which is no cell
		while (isLine(next)) { next = next + way; }
		return next;
	}

</xsl:if><xsl:text>	std::vector&lt;Hop&gt; Board::hops(Cell from</xsl:text><xsl:if test="$on">, bool goingOn</xsl:if><xsl:text>) const
	{
		const Goes&amp; goes = goesOf(at(from));
</xsl:text>
    <xsl:if test="$hop-kinds[jump or step/@class or slide]">&#9;&#9;const int other = 3 - sideOf(at(from));&#10;</xsl:if>
    <xsl:text>		std::vector&lt;Hop&gt; all;
</xsl:text>
    <xsl:if test="$hop-kinds/jump"><xsl:text>		for (const Cell way : goes.jumps)
		{
			const Cell over = </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text>;
			if (isOf(other, over) &amp;&amp; isFree(</xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'over'" /></xsl:call-template><xsl:text>)) { all.push_back({ </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'over'" /></xsl:call-template><xsl:text>, over, true }); }
		}
</xsl:text></xsl:if>
    <xsl:if test="$hop-kinds/leap"><xsl:text>		for (const Cell way : goes.leaps)
		{
			const Cell over = </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text>;
			if (has(over) &amp;&amp; !isFree(over) &amp;&amp; isFree(</xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'over'" /></xsl:call-template><xsl:text>)) { all.push_back({ </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'over'" /></xsl:call-template><xsl:text>, true }); }
		}
</xsl:text></xsl:if>
    <xsl:if test="$on">&#9;&#9;if (goingOn) { return all; }&#10;</xsl:if>
    <xsl:if test="$hop-kinds/step[not(@class)]"><xsl:text>		for (const Cell way : goes.steps)
		{
			if (isFree(</xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text>)) { all.push_back({ </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text> }); }
		}
</xsl:text></xsl:if>
    <xsl:if test="$hop-kinds/step[@class]"><xsl:text>		for (const Cell way : goes.takes)
		{
			if (isFree(</xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text>)) { all.push_back({ </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text> }); }
			if (isOf(other, </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text>)) { all.push_back({ </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text>, </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text> }); }
		}
</xsl:text></xsl:if>
    <xsl:if test="$hop-kinds/slide"><xsl:text>		for (const Cell way : goes.slides)
		{
			Cell to = </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'from'" /></xsl:call-template><xsl:text>;
			for (; isFree(to); to = </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'to'" /></xsl:call-template><xsl:text>) { all.push_back({ to }); }
			if (isOf(other, to)) { all.push_back({ to, to }); }
		}
</xsl:text></xsl:if>
    <xsl:call-template name="fly-hops" />
    <xsl:text>		return all;
	}
</xsl:text>
    <xsl:call-template name="supply-rules" />
    <xsl:if test="$hop-kinds/forced"><xsl:text>
	std::vector&lt;Hop&gt; Board::allowed(Cell from) const
	{
		const int side = sideOf(at(from));
		return hops(from, std::ranges::any_of(allCells, [&amp;](Cell cell) { return isOf(side, cell) &amp;&amp; !hops(cell, true).empty(); }));
	}
</xsl:text></xsl:if>
    <xsl:text>
	</xsl:text><xsl:value-of select="concat(substring('bool', 1, 4 * boolean($on)), substring('void', 1, 4 * not($on)))" /><xsl:text> Board::make(Cell from, const Hop&amp; hop)
	{
</xsl:text>
    <xsl:if test="$hop-kinds/promote">&#9;&#9;const Goes&amp; goes = goesOf(at(from));&#10;</xsl:if>
    <xsl:if test="$hop-kinds[jump or step/@class or slide]">&#9;&#9;if (hop.taken.column &gt; 0) { at(hop.taken) = Piece::None; }&#10;</xsl:if>
    <xsl:text>		at(hop.to) = std::exchange(at(from), Piece::None);
</xsl:text>
    <xsl:if test="$hop-kinds/promote"><xsl:text>		if (goes.becomes != Piece::None &amp;&amp; hop.to.row == goes.lastRow)
		{
			at(hop.to) = goes.becomes;
</xsl:text><xsl:if test="$on">&#9;&#9;&#9;return false;&#10;</xsl:if><xsl:text>		}
</xsl:text></xsl:if>
    <xsl:if test="$on">&#9;&#9;return hop.goesOn &amp;&amp; !hops(hop.to, true).empty();&#10;</xsl:if>
    <xsl:text>	}

	bool Board::canMove(int side) const
	{
		return </xsl:text><xsl:if test="$supplied">supply[static_cast&lt;std::size_t&gt;(side - 1)] &gt; 0 || </xsl:if><xsl:text>std::ranges::any_of(allCells, [&amp;](Cell cell) { return isOf(side, cell) &amp;&amp; !hops(cell).empty(); });
	}
</xsl:text>
    <xsl:if test="//pick/only or $board-marks[self::movable]"><xsl:text>
	std::vector&lt;Cell&gt; Board::movable(int side) const
	{
		std::vector&lt;Cell&gt; all;
		std::ranges::copy_if(allCells, std::back_inserter(all), [&amp;](Cell cell) { return isOf(side, cell) &amp;&amp; !</xsl:text><xsl:choose><xsl:when test="$hop-kinds/forced">allowed</xsl:when><xsl:otherwise>hops</xsl:otherwise></xsl:choose><xsl:text>(cell).empty(); });
		return all;
	}
</xsl:text></xsl:if>
    <xsl:if test="$board-marks[self::moves]"><xsl:text>
	std::vector&lt;Cell&gt; endsOf(const std::vector&lt;Hop&gt;&amp; hops)
	{
		std::vector&lt;Cell&gt; ends;
		for (const Hop&amp; hop : hops) { ends.push_back(hop.to); }
		return ends;
	}
</xsl:text></xsl:if>
    <xsl:if test="$goals"><xsl:call-template name="goals-rules" /></xsl:if>
    <xsl:if test="$looking-ahead"><xsl:call-template name="whole-moves" /></xsl:if>
  </xsl:template>

  <xsl:template name="whole-moves">
    <xsl:choose>
      <xsl:when test="$hop-kinds/leap">
        <xsl:text>
	namespace
	{
		// Every cell a run of leaps takes the piece to, each once: a move that ends
		// with a press at the last cell again, to stop there.
		void addLeaps(const Board&amp; board, Cell from, std::vector&lt;Move&gt;&amp; all)
		{
			std::vector&lt;Cell&gt; seen{ from };
			std::vector&lt;Move&gt; open{ { { from }, board } };
			for (std::size_t next = 0; next &lt; open.size(); ++next)
			{
				for (const Hop&amp; hop : open[next].after.hops(open[next].cells.back(), true))
				{
					if (std::ranges::find(seen, hop.to) != seen.end()) { continue; }
					seen.push_back(hop.to);
					Move move = open[next];
					move.cells.push_back(hop.to);
					move.after.make(open[next].cells.back(), hop);
					open.push_back(move);
					move.cells.push_back(hop.to);
					all.push_back(move);
				}
			}
		}
	}
</xsl:text>
      </xsl:when>
      <xsl:when test="$hop-kinds/jump">
        <xsl:text>
	namespace
	{
		// The runs of jumps from the last of the cells, each to its end.
		void addJumps(const Board&amp; board, const std::vector&lt;Cell&gt;&amp; cells, std::vector&lt;Move&gt;&amp; all)
		{
			for (const Hop&amp; hop : board.hops(cells.back(), true))
			{
				Move move{ cells, board };
				move.cells.push_back(hop.to);
				if (move.after.make(cells.back(), hop)) { addJumps(move.after, move.cells, all); }
				else { all.push_back(move); }
			}
		}
	}
</xsl:text>
      </xsl:when>
    </xsl:choose>
    <xsl:call-template name="take-moves" />
    <xsl:text>
	std::vector&lt;Move&gt; Board::moves(int side) const
	{
		std::vector&lt;Move&gt; all;
</xsl:text>
    <xsl:call-template name="supply-moves" />
    <xsl:variable name="plain" select="not($hop-kinds[jump or leap or slide or step/@class])" />
    <xsl:if test="not($hop-kinds[jump or leap] or $plain)">&#9;&#9;std::vector&lt;Move&gt; others; // those that take nothing are looked at last&#10;</xsl:if>
    <xsl:if test="$hop-kinds[jump or leap]">
      <xsl:text>		for (const Cell from : allCells)
		{
			if (isOf(side, from)) { </xsl:text><xsl:choose><xsl:when test="$hop-kinds/leap">addLeaps(*this, from, all);</xsl:when><xsl:otherwise>addJumps(*this, { from }, all);</xsl:otherwise></xsl:choose><xsl:text> }
		}
</xsl:text>
      <xsl:if test="$hop-kinds/forced">&#9;&#9;if (!all.empty()) { return all; }&#10;</xsl:if>
    </xsl:if>
    <xsl:text>		for (const Cell from : allCells)
		{
			if (!isOf(side, from)) { continue; }
			for (const Hop&amp; hop : hops(from))
			{
</xsl:text>
    <xsl:if test="$hop-kinds[jump or leap]">&#9;&#9;&#9;&#9;if (hop.goesOn) { continue; }&#10;</xsl:if>
    <xsl:text>				Move move{ { from, hop.to }, *this };
				move.after.make(from, hop);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$mills">&#9;&#9;&#9;&#9;addTakes(move, side, all);&#10;</xsl:when>
      <xsl:when test="$hop-kinds[jump or leap] or $plain">&#9;&#9;&#9;&#9;all.push_back(move);&#10;</xsl:when>
      <xsl:otherwise>&#9;&#9;&#9;&#9;(hop.taken.column &gt; 0 ? all : others).push_back(move);&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>			}
		}
</xsl:text>
    <xsl:if test="not($hop-kinds[jump or leap] or $plain)">&#9;&#9;all.insert(all.end(), others.begin(), others.end());&#10;</xsl:if>
    <xsl:text>		return all;
	}
</xsl:text>
  </xsl:template>

  <xsl:template name="moves-search">
    <xsl:if test="$goals"><xsl:call-template name="goals-search" /></xsl:if>
    <xsl:if test="$cutting"><xsl:call-template name="move-value" /></xsl:if>
    <xsl:if test="$full-players"><xsl:call-template name="move-value"><xsl:with-param name="cuts" select="false()" /></xsl:call-template></xsl:if>
    <xsl:call-template name="playouts" />
    <xsl:text>	}

	Choices choose(const Board&amp; board, int side, const Skill&amp; skill</xsl:text><xsl:call-template name="chance-given" /><xsl:text>)
	{
		Choices choices;
		float best = -2 * won;
		for (const Move&amp; move : board.moves(side))
		{
			const float good = </xsl:text><xsl:if test="$goals">hasFilled(move.after, side) ? won + static_cast&lt;float&gt;(skill.ahead) : </xsl:if><xsl:call-template name="looked-ahead"><xsl:with-param name="after" select="'move.after'" /></xsl:call-template><xsl:text>;
			if (good &gt; best) { choices.best.clear(); }
			if (good &gt;= best) { choices.best.push_back(move.cells); }
			best = std::max(best, good);
		}
		return choices;
	}
</xsl:text>
  </xsl:template>
  <xsl:template name="move-value">
    <xsl:param name="cuts" select="true()" />
    <xsl:variable name="best" select="concat(substring('atLeast', 1, 7 * $cuts), substring('best', 1, 4 * not($cuts)))" />
    <xsl:variable name="skill"><xsl:if test="$unlike">, skill</xsl:if></xsl:variable>
    <xsl:call-template name="value-head"><xsl:with-param name="cuts" select="$cuts" /></xsl:call-template>
    <xsl:text>			if (ahead == 0 &amp;&amp; board.canMove(side)) { return worth(board, side</xsl:text><xsl:value-of select="$skill" /><xsl:text>); }
			const std::vector&lt;Move&gt; moves = board.moves(side);
			if (moves.empty()) { return -won - static_cast&lt;float&gt;(ahead); } // it has lost, and the later the better
</xsl:text>
    <xsl:if test="not($cuts)">&#9;&#9;&#9;float best = -2 * won;&#10;</xsl:if>
    <xsl:text>			for (const Move&amp; move : moves)
			{
</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $best, ' = std::max(', $best, ', ')" /><xsl:if test="$goals">hasFilled(move.after, side) ? won + static_cast&lt;float&gt;(ahead) : </xsl:if>
    <xsl:value-of select="concat(substring('-value', 1, 6 * $cuts), substring('-fullValue', 1, 10 * not($cuts)), '(move.after, 3 - side, ahead - 1', substring(', -atMost, -atLeast', 1, 99 * $cuts), $skill, '));&#10;')" />
    <xsl:if test="$cuts">&#9;&#9;&#9;&#9;if (atLeast &gt;= atMost) { break; }&#10;</xsl:if>
    <xsl:text>			}
			return </xsl:text><xsl:value-of select="$best" /><xsl:text>;
		}
</xsl:text>
  </xsl:template>

  <!-- the game's own -->
  <xsl:template name="moves-names">
    <xsl:call-template name="race-names" />
    <xsl:if test="$moving-pieces">
      <xsl:text>		std::vector&lt;Hop&gt; hopsHeld(const Board&amp; now) const;
		bool pick(Cell spot);
</xsl:text>
      <xsl:call-template name="supply-names" />
      <xsl:if test="$counts-turns">&#9;&#9;int repeats() const;&#10;</xsl:if>
      <xsl:if test="//pick/only">&#9;&#9;bool pickOnly();&#10;</xsl:if>
      <xsl:text>		bool drop();
		bool place(Cell spot);
</xsl:text>
      <xsl:if test="$moving-pieces[2]"><xsl:text>		template &lt;typename What&gt;
		void eachPiece(const What&amp; what) // each of the lists the pieces are in
		{
</xsl:text><xsl:for-each select="$moving-pieces"><xsl:text>&#9;&#9;&#9;what(</xsl:text><xsl:apply-templates select="." mode="field" />);<xsl:text>&#10;</xsl:text></xsl:for-each><xsl:text>		}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="moves-fields">
    <xsl:if test="$moving-pieces or $racing">
      <xsl:text>
		std::optional&lt;Cell&gt; held; // where the piece picked up stands
</xsl:text>
      <xsl:if test="$hop-kinds[jump or leap]">&#9;&#9;bool goingOn = false; // it has <xsl:choose><xsl:when test="$hop-kinds/leap">leapt</xsl:when><xsl:otherwise>jumped</xsl:otherwise></xsl:choose>, and its move is not over&#10;</xsl:if>
      <xsl:call-template name="supply-game-fields" />
      <xsl:if test="$hop-kinds/leap and not($last-marked)">&#9;&#9;Cell setOut; // where the run began&#10;</xsl:if>
    </xsl:if>
    <xsl:if test="$counts-turns">
      <xsl:text>
		// The boards since a piece was last taken, and whose turn each was: for the
		// same one again and again, and for turns that come to nothing.
		std::vector&lt;std::pair&lt;int, Board&gt;&gt; seen;
		int quiet = 0;
</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- in newGame() -->
  <xsl:template name="moves-again">
    <xsl:if test="$moving-pieces or $racing">&#9;&#9;held.reset();&#10;<xsl:if test="$hop-kinds[jump or leap]">&#9;&#9;goingOn = false;&#10;</xsl:if></xsl:if>
    <xsl:call-template name="supply-again" />
    <xsl:if test="$counts-turns">&#9;&#9;seen.clear();&#10;&#9;&#9;quiet = 0;&#10;</xsl:if>
  </xsl:template>

  <xsl:template name="moves-now">
    <xsl:text>
	// What stands in each cell.
	Board Game::boardNow() const
	{
		Board now;
</xsl:text>
    <xsl:for-each select="$moving-pieces">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#9;&#9;for (const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one, ' : ')" /><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(') { now.at(', $one, '.cell) = ')" />
      <xsl:for-each select="sprite">
        <xsl:if test="position() != last()"><xsl:value-of select="concat($one, '.look == ')" /><xsl:variable name="sprite" select="@name" /><xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each> ? </xsl:if>
        <xsl:text>Piece::</xsl:text><xsl:apply-templates select="." mode="piece-kind" />
        <xsl:if test="position() != last()"> : </xsl:if>
      </xsl:for-each>
      <xsl:text>; }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="supply-now" />
    <xsl:text>		return now;
	}
</xsl:text>
  </xsl:template>

  <xsl:template name="moves-functions">
    <xsl:if test="$counts-turns"><xsl:text>
	// How often the board has been as it is now, with the same one to move.
	int Game::repeats() const
	{
		return seen.empty() ? 0 : static_cast&lt;int&gt;(std::ranges::count(seen, seen.back()));
	}
</xsl:text></xsl:if>
    <xsl:variable name="on" select="$hop-kinds[jump or leap]" />
    <xsl:variable name="allowed"><xsl:choose><xsl:when test="$hop-kinds/forced">allowed</xsl:when><xsl:otherwise>hops</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="map"><xsl:apply-templates select="$board-map" mode="field" /></xsl:variable>
    <xsl:variable name="taking" select="$hop-kinds[jump or step/@class or slide]" />
    <xsl:call-template name="supply-functions" />
    <xsl:text>
	// Where the piece held can go now.
	std::vector&lt;Hop&gt; Game::hopsHeld(const Board&amp; now) const
	{
</xsl:text>
    <xsl:choose>
      <xsl:when test="$hop-kinds/leap">
        <xsl:value-of select="concat('&#9;&#9;std::vector&lt;Hop&gt; hops = ', substring('goingOn ? now.hops(*held, true) : now.allowed(*held)', 1, 52 * boolean($hop-kinds/forced)), substring('now.hops(*held, goingOn)', 1, 24 * not($hop-kinds/forced)), ';&#10;')" />
        <xsl:text>&#9;&#9;if (goingOn) { std::erase_if(hops, [this](const Hop&amp; hop) { return hop.to == </xsl:text><xsl:choose><xsl:when test="$last-marked">lastMove.front()</xsl:when><xsl:otherwise>setOut</xsl:otherwise></xsl:choose><xsl:text>; }); } // not back to where it began
		return hops;
</xsl:text>
      </xsl:when>
      <xsl:when test="$on and $hop-kinds/forced">&#9;&#9;return goingOn ? now.hops(*held, true) : now.allowed(*held);&#10;</xsl:when>
      <xsl:when test="$on">&#9;&#9;return now.hops(*held, goingOn);&#10;</xsl:when>
      <xsl:otherwise>&#9;&#9;return now.hops(*held);&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>	}

	// The piece there taken up, when it is the player's whose turn it is and can move.
	bool Game::pick(Cell spot)
	{
		const Board now = boardNow();
		if (</xsl:text><xsl:if test="$on">goingOn || </xsl:if><xsl:if test="$supplied">onTurn->supply &gt; 0 || </xsl:if><xsl:value-of select="concat('!now.isOf(seat(), spot) || now.', $allowed, '(spot).empty()) { return false; }')" /><xsl:text>
		held = spot;
		changed = true;
		return true;
	}
</xsl:text>
    <xsl:if test="//pick/only"><xsl:text>
	// The one piece that can move, wherever it is; false when there are several.
	bool Game::pickOnly()
	{
		const std::vector&lt;Cell&gt; movable = boardNow().movable(seat());
		return movable.size() == 1 &amp;&amp; held != movable.front() &amp;&amp; pick(movable.front());
	}
</xsl:text></xsl:if>
    <xsl:text>
	// Put back where it stands.
	bool Game::drop()
	{
		if (!held</xsl:text><xsl:if test="$on"> || goingOn</xsl:if><xsl:text>) { return false; }
		held.reset();
		changed = true;
		return true;
	}

	// The piece held goes there. True once its move is over</xsl:text><xsl:if test="$hop-kinds/jump">: one that has jumped
	// and can jump again must</xsl:if><xsl:if test="$hop-kinds/leap">: one that has leapt
	// may leap on, until it is placed where it stands</xsl:if><xsl:text>.
	bool Game::place(Cell spot)
	{
		if (!held) { return false; }
</xsl:text>
    <xsl:if test="$hop-kinds/leap"><xsl:text>		if (goingOn &amp;&amp; spot == *held)
		{
			goingOn = false;
			held.reset();
			changed = true;
			return true;
		}
</xsl:text></xsl:if>
    <xsl:text>		Board now = boardNow();
		const std::vector&lt;Hop&gt; hops = hopsHeld(now);
		const auto hop = std::ranges::find(hops, spot, &amp;Hop::to);
		if (hop == hops.end()</xsl:text><xsl:text>) { return false; }
</xsl:text>
    <xsl:if test="$last-marked">
      <xsl:choose>
        <xsl:when test="$on">&#9;&#9;lastMove = { goingOn ? lastMove.front() : *held, spot };&#10;</xsl:when>
        <xsl:otherwise>&#9;&#9;lastMove = { *held, spot };&#10;</xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="$hop-kinds/leap and not($last-marked)">&#9;&#9;if (!goingOn) { setOut = *held; }&#10;</xsl:if>
    <xsl:text>		eachPiece([&amp;](auto&amp; pieces)
		{
</xsl:text>
    <xsl:if test="$taking">&#9;&#9;&#9;pieces.remove_if([&amp;](const Thing&amp; piece) { return piece.cell == hop-&gt;taken; });&#10;</xsl:if>
    <xsl:value-of select="concat('&#9;&#9;&#9;if (auto* piece = inCell(pieces, *held)) { putInCell(*piece, ', $map, ', spot); }&#10;&#9;&#9;});&#10;')" />
    <xsl:choose>
      <xsl:when test="$on">&#9;&#9;goingOn = now.make(*held, *hop);&#10;</xsl:when>
      <xsl:when test="$hop-kinds/promote or $mills">&#9;&#9;now.make(*held, *hop);&#10;</xsl:when>
    </xsl:choose>
    <xsl:if test="$mills">&#9;&#9;owesTake = now.isInLine(spot);&#10;</xsl:if>
    <xsl:for-each select="$moving-pieces/moves/promote">
      <xsl:variable name="group" select="../.." />
      <xsl:text>&#9;&#9;if (now.at(spot) == Piece::</xsl:text><xsl:apply-templates select="$group/sprite[@name = current()/@sprite]" mode="piece-kind" />
      <xsl:text>) { for (</xsl:text><xsl:apply-templates select="$group" mode="type" /><xsl:text>&amp; piece : </xsl:text><xsl:apply-templates select="$group" mode="field" /><xsl:text>) { if (piece.cell == spot) { become</xsl:text><xsl:apply-templates select="$group" mode="become-title" /><xsl:text>(piece, </xsl:text>
      <xsl:variable name="sprite" select="@sprite" /><xsl:for-each select="$group"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each><xsl:text>); } } }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>		changed = true;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$on"><xsl:text>		held = goingOn ? std::optional(spot) : std::nullopt;
		return !goingOn;
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>		held.reset();
		return true;
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>	}
</xsl:text>
  </xsl:template>

  <!-- <repeats> and <quiet> of a player: the same board again, and turns with nothing taken -->
  <xsl:variable name="counts-turns" select="//condition[@variable = 'repeats' or @variable = 'quiet'][@object = $players/member/@name]" />
  <xsl:template match="condition[@variable = 'repeats'][@object = //group[turns]/member/@name][atleast]" mode="test" priority="3">
    <xsl:value-of select="concat('repeats() >= ', normalize-space(atleast))" />
  </xsl:template>
  <xsl:template match="condition[@variable = 'quiet'][@object = //group[turns]/member/@name][atleast]" mode="test" priority="3">
    <xsl:value-of select="concat('quiet >= ', normalize-space(atleast))" />
  </xsl:template>
  <!-- in passTurn(), at its end -->
  <xsl:template name="turn-noted">
    <xsl:if test="$counts-turns"><xsl:text>
		const Board now = boardNow();
		const auto pieces = [](const Board&amp; one) { return std::ranges::count_if(one.cells, sideOf); };
		const bool taken = !seen.empty() &amp;&amp; pieces(now) != pieces(seen.back().second);
		quiet = taken ? 0 : quiet + 1;
		if (taken) { seen.clear(); } // none of those can come again
		seen.emplace_back(seat(), now);
</xsl:text></xsl:if>
  </xsl:template>

  <!-- marks -->
  <xsl:template match="map/object/marks/held | map/object/marks/moves | map/object/marks/movable" mode="knows" priority="4"><xsl:if test="not($moving-pieces) or @class or *">of what goes from no cell to another</xsl:if></xsl:template>
  <xsl:template match="marks/held" mode="marked-cells">held ? std::vector{ *held } : std::vector&lt;Cell&gt;{}</xsl:template>
  <xsl:template match="marks/moves" mode="marked-cells"><xsl:choose><xsl:when test="$racing">endsHeld()</xsl:when><xsl:otherwise>held ? endsOf(hopsHeld(now)) : std::vector&lt;Cell&gt;{}</xsl:otherwise></xsl:choose></xsl:template>
  <xsl:template match="marks/movable" mode="marked-cells">now.movable(seat())</xsl:template>
</xsl:stylesheet>
