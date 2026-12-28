<?xml version="1.0" encoding="UTF-8"?>
<!-- connects.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <connects class="red" from="top" to="bottom"> of a board: a player's pieces, each
     beside the next, from one edge to the other: hasChain(). And how a computer weighs
     that: <chain>, the pieces each side has still to put for its own with the other
     answering, <ways>, the cells that would do, and <middle>, how near the middle its
     pieces stand. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="first-chain" select="$board-chains[@class = $players/member[1]/owns/@class]" />
  <xsl:variable name="second-chain" select="$board-chains[@class = $players/member[2]/owns/@class]" />

  <xsl:template match="map[group/moves]/checks/connects" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="atleast">of so many alike, on a board</xsl:when>
      <xsl:when test="not($putting)">of pieces that are not put</xsl:when>
      <xsl:when test="count($first-chain) != 1 or count($second-chain) != 1 or count($board-chains) != 2">of one side only, or of more than one way</xsl:when>
      <xsl:when test="not(@from and @to)">from no edge to another</xsl:when>
      <xsl:when test="$gap-maps[generate-id() = generate-id($board-map)]">on a board with gaps</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="@from | @to" mode="chain-edge">
    <xsl:choose>
      <xsl:when test=". = 'top'">cell.row == 1</xsl:when>
      <xsl:when test=". = 'bottom'">cell.row == Board::rows</xsl:when>
      <xsl:when test=". = 'left'">cell.column == 1</xsl:when>
      <xsl:otherwise>cell.column == Board::columns</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- board.cpp -->
  <xsl:template name="chain-rules">
    <xsl:if test="$board-chains">
      <xsl:text>
	namespace
	{
		constexpr std::array around</xsl:text>
      <xsl:choose>
        <xsl:when test="$hexagons">{ Cell{ 1, 0 }, Cell{ -1, 0 }, Cell{ 0, 1 }, Cell{ 0, -1 }, Cell{ 1, -1 }, Cell{ -1, 1 } }; // the six cells beside one</xsl:when>
        <xsl:otherwise>{ Cell{ 1, 0 }, Cell{ -1, 0 }, Cell{ 0, 1 }, Cell{ 0, -1 } }; // the four cells beside one</xsl:otherwise>
      </xsl:choose>
      <xsl:text>

		// The two edges a side's chain is to join.
		bool isAtStart(int side, Cell cell) { return side == 1 ? </xsl:text>
      <xsl:apply-templates select="$first-chain/@from" mode="chain-edge" /> : <xsl:apply-templates select="$second-chain/@from" mode="chain-edge" />
      <xsl:text>; }
		bool isAtEnd(int side, Cell cell) { return side == 1 ? </xsl:text>
      <xsl:apply-templates select="$first-chain/@to" mode="chain-edge" /> : <xsl:apply-templates select="$second-chain/@to" mode="chain-edge" />
      <xsl:text>; }
	}

	bool Board::hasChain(int side) const
	{
		std::vector&lt;Cell&gt; reached;
		const auto reach = [&amp;](Cell cell)
		{
			if (has(cell) &amp;&amp; at(cell) == side &amp;&amp; std::ranges::find(reached, cell) == reached.end()) { reached.push_back(cell); }
		};
		for (const Cell cell : allCells) { if (isAtStart(side, cell)) { reach(cell); } }
		for (std::size_t i = 0; i &lt; reached.size(); ++i)
		{
			const Cell from = reached[i];
			if (isAtEnd(side, from)) { return true; }
			for (const Cell way : around) { reach(from + way); }
		}
		return false;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- how a computer weighs it: <ways> with its <chain>, as both come from the same count -->
  <xsl:template match="strategy/chain" mode="weighs">
    <xsl:text>
		using Distances = std::array&lt;int, Board::columns * Board::rows&gt;;
		constexpr int never = Board::columns * Board::rows; // further than any cell is

		std::size_t indexOf(Cell cell) { return static_cast&lt;std::size_t&gt;((cell.row - 1) * Board::columns + cell.column - 1); }

		// The pieces a side has still to put to come from an edge to each cell, when the
		// other side takes the best cell each time: so the second best beside it counts.
		Distances distancesFrom(const Board&amp; board, int side, bool (&amp;isAtEdge)(int, Cell))
		{
			Distances far;
			far.fill(never);
			for (bool changed = true; changed;)
			{
				changed = false;
				for (const Cell cell : allCells)
				{
					if (board.at(cell) == 3 - side) { continue; }
					int nearest = never;
					int second = never;
					for (const Cell way : around)
					{
						if (!board.has(cell + way)) { continue; }
						const int there = far[indexOf(cell + way)];
						if (there &lt; nearest) { second = std::exchange(nearest, there); }
						else if (there &lt; second) { second = there; }
					}
					const bool atEdge = isAtEdge(side, cell);
					int now = atEdge ? 1 : std::min(second + 1, never);
					if (board.at(cell) == side) { now = atEdge ? 0 : nearest; }
					if (now &lt; far[indexOf(cell)])
					{
						far[indexOf(cell)] = now;
						changed = true;
					}
				}
			}
			return far;
		}

		// How near a side is to its chain: the fewer pieces it needs the better,
		// and the more cells there are that would do, the harder it is to stop.
		float nearnessOf(const Board&amp; board, int side)
		{
			const Distances there = distancesFrom(board, side, isAtStart);
			const Distances back = distancesFrom(board, side, isAtEnd);
			int needed = 2 * never;
			int ways = 0;
			for (const Cell cell : allCells)
			{
				if (board.at(cell) != 0) { continue; }
				const int both = there[indexOf(cell)] + back[indexOf(cell)];
				if (both &lt; needed) { needed = both; ways = 0; }
				if (both == needed) { ++ways; }
			}
			return </xsl:text>
    <xsl:if test="number(../ways) != 1"><xsl:apply-templates select="../ways" mode="value" /> * </xsl:if>
    <xsl:text>static_cast&lt;float&gt;(ways) - </xsl:text><xsl:if test="number(.) != 1"><xsl:apply-templates select="." mode="value" /> * </xsl:if><xsl:text>static_cast&lt;float&gt;(needed);
		}

		// How much nearer its chain is than the other side's.
		float chainOf(const Board&amp; board, int side) { return nearnessOf(board, side) - nearnessOf(board, 3 - side); }
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/ways" mode="weighs" />
  <xsl:template match="strategy/middle" mode="weighs">
    <xsl:text>
		// How many steps nearer the middle its pieces are than the other side's.
		float middleOf(const Board&amp; board, int side)
		{
			int total = 0;
			for (const Cell cell : allCells)
			{
				if (board.at(cell) == 0) { continue; }
				const int across = 2 * cell.column - (Board::columns + 1);
				const int down = 2 * cell.row - (Board::rows + 1);
				const int steps = (std::abs(across) + std::abs(down)</xsl:text><xsl:if test="$hexagons"> + std::abs(across + down)) / 2</xsl:if><xsl:if test="not($hexagons)">)</xsl:if><xsl:text> / 2;
				total += board.at(cell) == side ? -steps : steps;
			}
			return static_cast&lt;float&gt;(total);
		}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
