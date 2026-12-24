<?xml version="1.0" encoding="UTF-8"?>
<!-- supply.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <moves> with a <supply>: that many pieces each player puts before any of its pieces
     moves, counted down in its number supply. <fly>: while few are left, a piece goes to
     any empty cell. And <line> with <take>: who makes a line owes the taking of a piece of
     the other's, <take />, before its turn passes; with <spare />, not one in a line while
     another is in none. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="supplied" select="$moving-pieces[moves/supply]" />
  <xsl:variable name="board-flies" select="$hop-kinds/fly" />
  <xsl:variable name="mills" select="$board-map[$moving-pieces]/checks/line[take]" />

  <xsl:template match="moves/supply | moves/fly | fly/atmost" mode="knows" priority="3" />
  <xsl:template match="moves/supply" mode="knows" priority="4"><xsl:if test="string(number(.)) = 'NaN' or ../../sprite[2] or $moving-pieces[not(moves/supply = current())]">of some, or of pieces of several kinds</xsl:if></xsl:template>
  <xsl:template match="moves/fly" mode="knows" priority="4"><xsl:if test="*[not(self::atmost)] or not(atmost) or ../jump or ../leap or $hop-kinds[not(fly = current())]">for some, or beside jumps</xsl:if></xsl:template>
  <xsl:template match="map[group/moves]/checks/line[take]" mode="knows" priority="3">
    <xsl:if test="@class or not(straight and moved) or ../*[2] or $slanted-maps or not($moving-pieces) or not(//take[parent::action])">of one side's pieces, or beside other checks</xsl:if>
  </xsl:template>
  <xsl:template match="line/take | line/take/spare | line/moved" mode="knows" priority="3" />
  <xsl:template match="map/object/actions/action/take" mode="knows"><xsl:if test="not($mills) or * or @*">where no line owes one</xsl:if></xsl:template>
  <xsl:template match="action/put[not(@* or *)]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not($putting or $supplied)">where no piece is put</xsl:when>
      <xsl:when test="not(ancestor::map)">by what is in no cell</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="action/take" mode="refusable" priority="2"><xsl:param name="thing" /><xsl:value-of select="concat('take(', $thing, '.cell)')" /></xsl:template>
  <xsl:template match="action/take" mode="statement" priority="2"><xsl:param name="thing" /><xsl:value-of select="concat('take(', $thing, '.cell);')" /></xsl:template>
  <xsl:template match="condition[@variable = 'taking'][equal = 1 or equal = 0]" mode="test" priority="3"><xsl:if test="equal = 0">!</xsl:if>owesTake</xsl:template>
  <xsl:template match="condition[@variable = 'taking']/@variable" mode="knows" priority="3" />

  <!-- board.h -->
  <xsl:template name="supply-fields">
    <xsl:if test="$supplied">&#9;&#9;std::array&lt;int, 2&gt; supply{}; // the pieces each side has still to put, before any of them moves&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="supply-struct">
    <xsl:if test="$supplied"><xsl:text>		bool canPut(int side, Cell cell) const { return supply[static_cast&lt;std::size_t&gt;(side - 1)] &gt; 0 &amp;&amp; isFree(cell); }
		void put(int side, Cell cell);
</xsl:text></xsl:if>
    <xsl:if test="$mills"><xsl:text>		bool isInLine(Cell cell) const; // the piece there, with others of its side
		bool canTake(int side, Cell cell) const;
</xsl:text></xsl:if>
  </xsl:template>

  <!-- board.cpp -->
  <xsl:template name="supply-rules">
    <xsl:if test="$supplied">
      <xsl:text>
	void Board::put(int side, Cell cell)
	{
		at(cell) = side == 1 ? </xsl:text>
      <xsl:for-each select="$piece-kinds[not(../@class = $second-side)]">Piece::<xsl:apply-templates select="." mode="piece-kind" /></xsl:for-each><xsl:text> : </xsl:text>
      <xsl:for-each select="$piece-kinds[../@class = $second-side]">Piece::<xsl:apply-templates select="." mode="piece-kind" /></xsl:for-each>
      <xsl:text>;
		--supply[static_cast&lt;std::size_t&gt;(side - 1)];
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$mills">
      <xsl:text>
	bool Board::isInLine(Cell cell) const
	{
		const int side = sideOf(at(cell));
		return std::ranges::any_of(std::array{ Cell{ 1, 0 }, Cell{ 0, 1 } }, [&amp;](Cell way)
		{
			const Cell back{ -way.column, -way.row };
			int many = 1;
			for (Cell next = </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'cell'" /></xsl:call-template>
      <xsl:text>; isOf(side, next); next = </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'next'" /></xsl:call-template><xsl:text>) { ++many; }
			for (Cell next = </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'cell'" /><xsl:with-param name="way" select="'back'" /></xsl:call-template>
      <xsl:text>; isOf(side, next); next = </xsl:text><xsl:call-template name="way-on"><xsl:with-param name="from" select="'next'" /><xsl:with-param name="way" select="'back'" /></xsl:call-template><xsl:text>) { ++many; }
			return many &gt;= </xsl:text><xsl:value-of select="normalize-space($mills/atleast)" /><xsl:text>;
		});
	}

	// One of the other side's</xsl:text><xsl:if test="$mills/take/spare">: not one in a line, unless they all are</xsl:if><xsl:text>.
	bool Board::canTake(int side, Cell cell) const
	{
		const int other = 3 - side;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$mills/take/spare"><xsl:text>		if (!isOf(other, cell)) { return false; }
		return !isInLine(cell) || std::ranges::none_of(allCells, [&amp;](Cell each) { return isOf(other, each) &amp;&amp; !isInLine(each); });
</xsl:text></xsl:when>
        <xsl:otherwise>&#9;&#9;return isOf(other, cell);&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>	}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- in hops(), after its steps -->
  <xsl:template name="fly-hops">
    <xsl:if test="$board-flies"><xsl:text>		const int side = sideOf(at(from));
		if (std::ranges::count_if(allCells, [&amp;](Cell cell) { return isOf(side, cell); }) &lt;= </xsl:text><xsl:value-of select="normalize-space($board-flies[1]/atmost)" /><xsl:text>) // so few that they go anywhere
		{
			all.clear();
			for (const Cell to : allCells) { if (isFree(to)) { all.push_back({ to }); } }
		}
</xsl:text></xsl:if>
  </xsl:template>

  <!-- a computer's whole moves: a put, and what a line takes -->
  <xsl:template name="supply-moves">
    <xsl:if test="$supplied"><xsl:text>		if (supply[static_cast&lt;std::size_t&gt;(side - 1)] &gt; 0)
		{
			for (const Cell cell : allCells)
			{
				if (!isFree(cell)) { continue; }
				Move move{ { cell }, *this };
				move.after.put(side, cell);
				</xsl:text><xsl:choose><xsl:when test="$mills">addTakes(move, side, all);</xsl:when><xsl:otherwise>all.push_back(move);</xsl:otherwise></xsl:choose><xsl:text>
			}
			return all;
		}
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="take-moves">
    <xsl:if test="$mills"><xsl:text>
	namespace
	{
		// The move, or, when it makes a line, one for each piece it can take.
		void addTakes(const Move&amp; move, int side, std::vector&lt;Move&gt;&amp; all)
		{
			if (!move.after.isInLine(move.cells.back()))
			{
				all.push_back(move);
				return;
			}
			for (const Cell cell : allCells)
			{
				if (!move.after.canTake(side, cell)) { continue; }
				Move take = move;
				take.cells.push_back(cell);
				take.after.at(cell) = Piece::None;
				all.push_back(take);
			}
		}
	}
</xsl:text></xsl:if>
  </xsl:template>

  <!-- the game's -->
  <xsl:template name="supply-names">
    <xsl:if test="$mills">&#9;&#9;bool take(Cell spot);&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="supply-game-fields">
    <xsl:if test="$mills">&#9;&#9;bool owesTake = false; // a line was made: a piece of the other's comes off before the turn passes&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="supply-again">
    <xsl:if test="$mills">&#9;&#9;owesTake = false;&#10;</xsl:if>
  </xsl:template>
  <!-- in boardNow() -->
  <xsl:template name="supply-now">
    <xsl:if test="$supplied">
      <xsl:text>&#9;&#9;now.supply = { </xsl:text>
      <xsl:for-each select="$players/member"><xsl:if test="position() &gt; 1">, </xsl:if>static_cast&lt;int&gt;(<xsl:apply-templates select="." mode="field" />.supply)</xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="supply-functions">
    <xsl:variable name="map"><xsl:apply-templates select="$board-map" mode="field" /></xsl:variable>
    <xsl:if test="$supplied">
      <xsl:text>
	// One of the player's own put there; false where it may not.
	bool Game::put(Cell spot)
	{
		Board now = boardNow();
		if (</xsl:text><xsl:if test="$mills">owesTake || </xsl:if><xsl:text>!now.canPut(seat(), spot)) { return false; }
		if (seat() == 1) { putInCell(</xsl:text>
      <xsl:for-each select="$supplied[not(@class = $second-side)]">make<xsl:apply-templates select="." mode="title" /></xsl:for-each><xsl:value-of select="concat('(), ', $map, ', spot); }&#10;&#9;&#9;else { putInCell(')" />
      <xsl:for-each select="$supplied[@class = $second-side]">make<xsl:apply-templates select="." mode="title" /></xsl:for-each><xsl:value-of select="concat('(), ', $map, ', spot); }&#10;')" />
      <xsl:text>		--onTurn-&gt;supply;
</xsl:text>
      <xsl:if test="$mills"><xsl:text>		now.put(seat(), spot);
		owesTake = now.isInLine(spot);
</xsl:text></xsl:if>
      <xsl:if test="$last-marked">&#9;&#9;lastMove = { spot };&#10;</xsl:if>
      <xsl:text>		return true;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$mills"><xsl:text>
	// The piece there off the board, when a line was made and it may be taken.
	bool Game::take(Cell spot)
	{
		if (!owesTake || !boardNow().canTake(seat(), spot)) { return false; }
		eachPiece([&amp;](auto&amp; pieces) { pieces.remove_if([&amp;](const Thing&amp; piece) { return piece.cell == spot; }); });
		owesTake = false;
		changed = true;
		return true;
	}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
