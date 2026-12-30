<?xml version="1.0" encoding="UTF-8"?>
<!-- claims.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <moves> with <on> and <close>: a piece put on a place that waits for one, and what
     it walls in beside it claimed, the same side going again. The board then holds
     what is in each cell, and the computer looks at one of the puts that touch
     nothing yet for them all. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="claiming" select="$putting[moves[on][close]]" />
  <xsl:variable name="claim-places" select="$board-map/group[@class = $claiming/moves/on/@class]" />
  <xsl:variable name="claimable" select="$board-map/group[@class = $claiming/moves/close/@class]" />

  <xsl:template match="moves/on | moves/on/@class | moves/close | moves/close/@class | moves/close/@object" mode="knows" />
  <xsl:template match="moves[on or close]" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not(on and close) or on[2] or close[2] or *[not(self::on or self::close)] or $putting[not(moves/on and moves/close)]">of more than a place and what it closes</xsl:when>
      <xsl:when test="$claimable[2] or not($claimable) or not($claim-places) or not(close/@object = ../../group/@name)">of what is not on its board</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="computer/strategy/claims" mode="weighs">
    <xsl:text>
		// How many it has claimed more than the other side.
		float claimsOf(const Board&amp; board, int side)
		{
			const auto first = std::ranges::count(board.cells, Is::First);
			const auto second = std::ranges::count(board.cells, Is::Second);
			return static_cast&lt;float&gt;(side == 1 ? first - second : second - first);
		}
</xsl:text>
  </xsl:template>

  <!-- redBox, of side 1 -->
  <xsl:template name="claimed"><xsl:param name="side" /><xsl:value-of select="$claiming[@class = $players/member[$side]/owns/@class][1]/moves/close/@object" /></xsl:template>
  <xsl:variable name="claimed-first"><xsl:call-template name="claimed"><xsl:with-param name="side" select="1" /></xsl:call-template></xsl:variable>
  <xsl:variable name="claimed-second"><xsl:call-template name="claimed"><xsl:with-param name="side" select="2" /></xsl:call-template></xsl:variable>

  <!-- the game's own -->
  <xsl:template name="claims-now">
    <xsl:text>
	// What is in each cell.
	Board Game::boardNow() const
	{
		Board now;
</xsl:text>
    <xsl:for-each select="$claim-places | $claiming | $claimable | $board-map/group[@name = $claimed-first or @name = $claimed-second]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#9;&#9;for (const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one, ' : ')" /><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(') { now.at(', $one, '.cell) = Is::')" />
      <xsl:choose>
        <xsl:when test="count(. | $claim-places) = count($claim-places)">Free</xsl:when>
        <xsl:when test="count(. | $claiming) = count($claiming)">Taken</xsl:when>
        <xsl:when test="@name = $claimed-first">First</xsl:when>
        <xsl:when test="@name = $claimed-second">Second</xsl:when>
        <xsl:otherwise>Open</xsl:otherwise>
      </xsl:choose>
      <xsl:text>; }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>		return now;
	}
</xsl:text>
  </xsl:template>
  <xsl:template name="claims-put">
    <xsl:variable name="map"><xsl:apply-templates select="$board-map" mode="field" /></xsl:variable>
    <xsl:text>
	// A new piece of the player's whose turn it is, on a place for one, and what it
	// walls in claimed; false where there is no such place, or when it claimed
	// something and the player goes again.
	bool Game::put(Cell spot)
	{
		const Board now = boardNow();
		if (!now.canPut(seat(), spot)) { return false; }
</xsl:text>
    <xsl:for-each select="$claim-places">
      <xsl:variable name="place" select="." />
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:text>&#9;&#9;</xsl:text><xsl:if test="position() &gt; 1">else </xsl:if><xsl:value-of select="concat('if (inCell(', $field, ', spot))&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $field, '.remove_if([&amp;](const Thing&amp; thing) { return thing.cell == spot; });&#10;&#9;&#9;&#9;putInCell(seat() == 1 ? ')" />
      <xsl:for-each select="$players/member">
        <xsl:if test="position() = 2"> : </xsl:if>
        <xsl:text>make</xsl:text><xsl:apply-templates select="$claiming[@class = current()/owns/@class][moves/on/@class = $place/@class]" mode="title" /><xsl:text>()</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat(', ', $map, ', spot);&#10;&#9;&#9;}&#10;')" />
    </xsl:for-each>
    <xsl:if test="$last-marked">&#9;&#9;lastMove = { spot };&#10;</xsl:if>
    <xsl:variable name="open"><xsl:apply-templates select="$claimable" mode="field" /></xsl:variable>
    <xsl:text>		const std::vector&lt;Cell&gt; closed = now.closed(spot);
		for (const Cell cell : closed)
		{
			</xsl:text><xsl:value-of select="$open" /><xsl:text>.remove_if([&amp;](const Thing&amp; thing) { return thing.cell == cell; });
			putInCell(seat() == 1 ? make</xsl:text><xsl:apply-templates select="$board-map/group[@name = $claimed-first]" mode="title" /><xsl:text>() : make</xsl:text><xsl:apply-templates select="$board-map/group[@name = $claimed-second]" mode="title" /><xsl:value-of select="concat('(), ', $map, ', cell);')" /><xsl:text>
		}
		return closed.empty();
	}
</xsl:text>
  </xsl:template>

  <!-- board.h -->
  <xsl:template name="claims-kinds">
    <xsl:text>	// What is in a cell: nothing that matters, a place for a piece, one with a
	// piece on it, and what the pieces wall in: open, or claimed by a side.
	enum class Is : unsigned char { Blank, Free, Taken, Open, First, Second };

</xsl:text>
  </xsl:template>
  <xsl:template name="claims-struct">
    <xsl:text>
		std::array&lt;Is, columns * rows&gt; cells{};

		bool has(Cell cell) const { return cell.column &gt;= 1 &amp;&amp; cell.column &lt;= columns &amp;&amp; cell.row &gt;= 1 &amp;&amp; cell.row &lt;= rows; }
		Is&amp; at(Cell cell) { return cells[static_cast&lt;std::size_t&gt;((cell.row - 1) * columns + cell.column - 1)]; }
		Is at(Cell cell) const { return has(cell) ? cells[static_cast&lt;std::size_t&gt;((cell.row - 1) * columns + cell.column - 1)] : Is::Blank; }

		bool canPut(int side, Cell cell) const;
		std::vector&lt;Cell&gt; puts(int side) const; // each place it can put a piece on
		std::vector&lt;Cell&gt; closed(Cell cell) const; // what a piece put there would wall in
		bool quiet(Cell cell) const; // whether nothing beside it has a piece beside it yet
		bool put(int side, Cell cell); // true when it claimed something: the side goes again
</xsl:text>
  </xsl:template>

  <!-- board.cpp -->
  <xsl:template name="claims-rules">
    <xsl:text>
	namespace
	{
		constexpr std::array beside{ Cell{ 1, 0 }, Cell{ -1, 0 }, Cell{ 0, 1 }, Cell{ 0, -1 } };

		// How many of the four cells beside it are that.
		auto besideIt(const Board&amp; board, Cell cell, Is what)
		{
			return std::ranges::count_if(beside, [&amp;](Cell way) { return board.at(cell + way) == what; });
		}
	}

	bool Board::canPut(int, Cell cell) const
	{
		return at(cell) == Is::Free;
	}

	std::vector&lt;Cell&gt; Board::puts(int side) const
	{
		std::vector&lt;Cell&gt; all;
		std::ranges::copy_if(allCells, std::back_inserter(all), [&amp;](Cell cell) { return canPut(side, cell); });
		return all;
	}

	std::vector&lt;Cell&gt; Board::closed(Cell cell) const
	{
		std::vector&lt;Cell&gt; all;
		for (const Cell way : beside)
		{
			// this is the last free place round it
			if (at(cell + way) == Is::Open &amp;&amp; besideIt(*this, cell + way, Is::Free) == 1) { all.push_back(cell + way); }
		}
		return all;
	}

	bool Board::quiet(Cell cell) const
	{
		return std::ranges::all_of(beside, [&amp;](Cell way) { return at(cell + way) != Is::Open || besideIt(*this, cell + way, Is::Taken) == 0; });
	}

	bool Board::put(int side, Cell cell)
	{
		const std::vector&lt;Cell&gt; claimed = closed(cell);
		at(cell) = Is::Taken;
		for (const Cell one : claimed) { at(one) = side == 1 ? Is::First : Is::Second; }
		return !claimed.empty();
	}
</xsl:text>
  </xsl:template>

  <xsl:template name="claims-search">
    <xsl:text>
		// The puts worth looking at. Those that touch nothing yet are all as good, so
		// only the first of them is there; what claims something comes first.
		std::vector&lt;Cell&gt; worthLooking(const Board&amp; board, int side)
		{
			std::vector&lt;Cell&gt; claiming;
			std::vector&lt;Cell&gt; others;
			bool quiet = false;
			for (const Cell cell : board.puts(side))
			{
				if (!board.closed(cell).empty()) { claiming.push_back(cell); }
				else if (!board.quiet(cell)) { others.push_back(cell); }
				else if (!std::exchange(quiet, true)) { others.push_back(cell); }
			}
			claiming.insert(claiming.end(), others.begin(), others.end());
			return claiming;
		}
</xsl:text>
    <xsl:if test="$cutting"><xsl:call-template name="claim-value" /></xsl:if>
    <xsl:if test="$full-players"><xsl:call-template name="claim-value"><xsl:with-param name="cuts" select="false()" /></xsl:call-template></xsl:if>
    <xsl:call-template name="playouts" />
    <xsl:text>	}

	Choices choose(const Board&amp; board, int side, const Skill&amp; skill</xsl:text><xsl:call-template name="chance-given" /><xsl:text>)
	{
		Choices choices;
		float best = -2 * won;
		const std::vector&lt;Cell&gt; puts = board.puts(side);
		std::vector&lt;Cell&gt; quiet; // the first of them is looked at for them all
		std::ranges::copy_if(puts, std::back_inserter(quiet), [&amp;](Cell cell) { return board.quiet(cell); });
		for (const Cell cell : puts)
		{
			const bool isQuiet = board.quiet(cell);
			if (isQuiet &amp;&amp; cell != quiet.front()) { continue; }
			Board after = board;
			const bool again = after.put(side, cell);
			const float good = </xsl:text><xsl:call-template name="looked-ahead"><xsl:with-param name="again" select="true()" /></xsl:call-template><xsl:text>;
			if (good &lt; best) { continue; }
			if (good &gt; best) { choices.best.clear(); }
			best = good;
			if (isQuiet) { choices.best.insert(choices.best.end(), quiet.begin(), quiet.end()); }
			else { choices.best.push_back(cell); }
		}
		return choices;
	}
</xsl:text>
  </xsl:template>
  <xsl:template name="claim-value">
    <xsl:param name="cuts" select="true()" />
    <xsl:variable name="best" select="concat(substring('atLeast', 1, 7 * $cuts), substring('best', 1, 4 * not($cuts)))" />
    <xsl:variable name="name" select="concat(substring('value', 1, 5 * $cuts), substring('fullValue', 1, 9 * not($cuts)))" />
    <xsl:call-template name="value-head"><xsl:with-param name="cuts" select="$cuts" /></xsl:call-template>
    <xsl:text>			std::vector&lt;Cell&gt; moves = worthLooking(board, side);
			const float now = worth(board, side);
			if (moves.empty()) // the end, and the sooner a win the better
			{
				const float sure = won + static_cast&lt;float&gt;(ahead);
				return now &gt; 0 ? sure + now : now &lt; 0 ? now - sure : 0;
			}
			if (ahead == 0) // what is there to claim is claimed first, or left as it is
			{
				if (board.closed(moves.front()).empty()) { return now; }
				Board after = board;
				after.put(side, moves.front());
</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;return std::max(now, ', $name, '(after, side, 0', substring(', std::max(atLeast, now), atMost', 1, 99 * $cuts), '));&#10;&#9;&#9;&#9;}&#10;')" />
    <xsl:if test="not($cuts)">&#9;&#9;&#9;float best = -2 * won;&#10;</xsl:if>
    <xsl:text>			for (const Cell cell : moves)
			{
				Board after = board;
				const bool again = after.put(side, cell);
</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const float good = again ? ', $name, '(after, side, ahead - 1', substring(', atLeast, atMost', 1, 99 * $cuts), ') : -', $name, '(after, 3 - side, ahead - 1', substring(', -atMost, -atLeast', 1, 99 * $cuts), ');&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $best, ' = std::max(', $best, ', good);&#10;')" />
    <xsl:if test="$cuts">&#9;&#9;&#9;&#9;if (atLeast &gt;= atMost) { break; }&#10;</xsl:if>
    <xsl:text>			}
			return </xsl:text><xsl:value-of select="$best" /><xsl:text>;
		}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
