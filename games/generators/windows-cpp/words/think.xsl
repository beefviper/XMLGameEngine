<?xml version="1.0" encoding="UTF-8"?>
<!-- think.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <think object="cursor" button="space">: the computer looks some moves ahead on the
     board, walks the picker to the cells of the move it likes best and presses the
     button there. How it weighs a board is its <strategy>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="looking-ahead" select="$states/computer/condition/think[@object = $maps/object/@name]" />
  <xsl:variable name="ahead-players" select="/game/computers/computer[lookahead]" />
  <xsl:variable name="slipping" select="$ahead-players/manner/slip" />
  <!-- the sides' computers weigh a board each its own way: a <think> with no computer
       has the engine's, four ahead for pieces alone -->
  <xsl:variable name="unlike" select="$moving-pieces and $looking-ahead[not(@by)][string(@computer) != string($looking-ahead[1]/@computer)]" />
  <xsl:variable name="weights" select="$ahead-players[1]/strategy/*[not(self::worth)] | $ahead-players[$unlike][position() &gt; 1]/strategy/*[not(self::worth)][not(name() = $ahead-players[1]/strategy/*[not(self::worth)]/@*)][not(name(../../preceding-sibling::computer/strategy/*) = name())]" />

  <xsl:template match="computer/condition/think[@object = //map[cells]/object/@name]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not($pieces)">over no board</xsl:when>
      <xsl:when test="@class or @depth or *">of a class or a depth of its own</xsl:when>
      <xsl:when test="not(../@variable = 'turn') or not(../@object = $players/member/@name)">when it is no player's turn</xsl:when>
      <xsl:when test="not(@by or @computer) and not($unlike and $ahead-players[1]/strategy/pieces and not($goals))">by no computer</xsl:when>
      <xsl:when test="count($looking-ahead) != 2 or $looking-ahead[1]/@button != $looking-ahead[2]/@button or not($unlike) and string($looking-ahead[1]/@computer) != string($looking-ahead[2]/@computer) or $unlike and $ahead-players/manner[. != $ahead-players[1]/manner] or $looking-ahead/ancestor::state[2]">unlike the other side's</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="computer/condition/think/@object | computer/condition/think/@button" mode="knows" priority="2" />
  <xsl:template match="computers/computer/strategy[//map/group/moves]" mode="knows" priority="2">
    <xsl:if test="*[not(self::lines or self::middle or self::chain[../ways and not($unlike)] or self::ways[../chain and not($unlike)] or self::pieces or self::mobility or self::claims or self::worth or self::corners or self::toward or self::hindmost)] or . != ../../computer[1]/strategy and not($unlike)">that weighs more than lines, or another way than the first</xsl:if>
  </xsl:template>
  <xsl:template match="computers/computer/lookahead[//map/group/moves][depth or games or @method] | computers/computer/manner[//map/group/moves][not(*[not(self::slip or self::pause or self::pace or self::beat)])]" mode="knows" priority="2" />

  <!-- board.h: how each computer plays -->
  <xsl:template name="skill-types">
    <xsl:if test="$looking-ahead">
      <xsl:text>
	// How a computer plays: the moves it looks ahead</xsl:text><xsl:if test="$slipping">, and how often it takes one
	// that is a step worse than the best</xsl:if><xsl:text>.
	struct Skill
	{
		int ahead</xsl:text><xsl:if test="$chance-players"> = 0</xsl:if><xsl:text>;
</xsl:text>
      <xsl:call-template name="way-fields" />
      <xsl:if test="$unlike"><xsl:text>		// what each thing about a board counts for
</xsl:text><xsl:for-each select="$weights"><xsl:value-of select="concat('&#9;&#9;float ', name(), ' = 0;&#10;')" /></xsl:for-each></xsl:if>
      <xsl:if test="$slipping">&#9;&#9;float slips = 0;&#10;</xsl:if>
      <xsl:text>	};
</xsl:text>
      <xsl:for-each select="$ahead-players">
        <xsl:text>&#9;inline constexpr Skill </xsl:text><xsl:call-template name="skill-name" /><xsl:text>{ </xsl:text>
        <xsl:variable name="own" select="strategy/*" />
        <xsl:call-template name="way-values" />
        <xsl:if test="$unlike"><xsl:for-each select="$weights"><xsl:value-of select="concat(', .', name(), ' = ')" /><xsl:for-each select="$own[name() = name(current())]"><xsl:apply-templates select="." mode="value" /></xsl:for-each><xsl:if test="not($own[name() = name(current())])">0</xsl:if></xsl:for-each></xsl:if>
        <xsl:for-each select="manner/slip"><xsl:text>, </xsl:text><xsl:if test="$skill-named">.slips = </xsl:if><xsl:apply-templates select="." mode="value" /></xsl:for-each>
        <xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="$looking-ahead[not(@by or @computer)]">&#9;inline constexpr Skill plainSkill{ .ahead = 4, .pieces = 1 };&#10;</xsl:if>
      <xsl:text>
	// The moves a side finds best, all of them as good</xsl:text><xsl:if test="$slipping">, and those next best</xsl:if><xsl:text>.
	struct Choices
	{
		std::vector&lt;</xsl:text><xsl:choose><xsl:when test="$moving-pieces">std::vector&lt;Cell&gt;</xsl:when><xsl:otherwise>Cell</xsl:otherwise></xsl:choose><xsl:text>&gt; best;
</xsl:text>
      <xsl:if test="$slipping">&#9;&#9;std::vector&lt;Cell&gt; next;&#10;</xsl:if>
      <xsl:text>	};
</xsl:text>
      <xsl:call-template name="chance-type" />
      <xsl:text>	Choices choose(const Board&amp; board, int side, const Skill&amp; skill</xsl:text><xsl:call-template name="chance-given" /><xsl:text>);
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="skill-name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' skill')" /></xsl:call-template></xsl:template>

  <!-- board.cpp -->
  <xsl:template name="looking-ahead">
    <xsl:if test="$looking-ahead">
      <xsl:text>
	namespace
	{
		constexpr float won = 1.0e6f; // more than any board is worth
</xsl:text>
      <xsl:apply-templates select="$weights" mode="weighs" />
      <xsl:text>
		// What the board is worth to that side</xsl:text><xsl:if test="$unlike">, as that computer weighs it</xsl:if><xsl:text>.
		float worth(const Board&amp; board, int side</xsl:text><xsl:if test="$unlike">, const Skill&amp; skill</xsl:if><xsl:text>)
		{
			</xsl:text>
      <xsl:if test="$unlike">
        <xsl:text>float total = 0;&#10;</xsl:text>
        <xsl:for-each select="$weights"><xsl:value-of select="concat('&#9;&#9;&#9;if (skill.', name(), ' != 0) { total += skill.', name(), ' * ', name(), 'Of(board, side); }&#10;')" /></xsl:for-each>
        <xsl:text>&#9;&#9;&#9;return total</xsl:text>
      </xsl:if>
      <xsl:if test="not($unlike)">return </xsl:if>
      <xsl:for-each select="$weights[not($unlike)][not(self::ways)]">
        <xsl:if test="position() &gt; 1"> + </xsl:if>
        <xsl:if test="number(.) != 1 and not(self::chain)"><xsl:apply-templates select="." mode="value" /> * </xsl:if>
        <xsl:value-of select="concat(name(), 'Of(board, side)')" />
      </xsl:for-each>
      <xsl:text>;
		}
</xsl:text>
      <xsl:choose>
        <xsl:when test="$claiming"><xsl:call-template name="claims-search" /></xsl:when>
        <xsl:when test="$moving-pieces"><xsl:call-template name="moves-search" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="put-search" /></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>
  <xsl:template name="made-it"><xsl:if test="$board-lines or $board-chains">after.has<xsl:if test="$board-lines">Line</xsl:if><xsl:if test="not($board-lines)">Chain</xsl:if>(side) ? won + static_cast&lt;float&gt;(</xsl:if></xsl:template>
  <xsl:template name="put-value">
    <xsl:param name="cuts" select="true()" />
    <xsl:variable name="best" select="concat(substring('atLeast', 1, 7 * $cuts), substring('best', 1, 4 * not($cuts)))" />
    <xsl:variable name="name" select="concat(substring('value', 1, 5 * $cuts), substring('fullValue', 1, 9 * not($cuts)))" />
    <xsl:variable name="turned" select="concat(substring(', -atMost, -atLeast', 1, 99 * $cuts), substring(', skill', 1, 9 * $unlike))" />
    <xsl:call-template name="value-head"><xsl:with-param name="cuts" select="$cuts" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="$putting/moves/flank"><xsl:text>			if (!board.canMove(side))
			{
				if (board.canMove(3 - side)) { return ahead == 0 ? worth(board, side) : -</xsl:text><xsl:value-of select="$name" /><xsl:text>(board, 3 - side, ahead - 1</xsl:text><xsl:value-of select="$turned" /><xsl:text>); } // it passes
				const float more = piecesOf(board, side);
				const float sure = won + static_cast&lt;float&gt;(ahead); // the end, and the sooner a win the better
				return more &gt; 0 ? sure + more : more &lt; 0 ? more - sure : 0;
			}
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>			const std::vector&lt;Cell&gt; moves = board.puts(side);
			if (moves.empty()) { return 0; } // the board is full: a draw
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>			if (ahead == 0) { return worth(board, side); }
</xsl:text>
    <xsl:if test="not($cuts)">&#9;&#9;&#9;float best = -2 * won;&#10;</xsl:if>
    <xsl:text>			for (const Cell cell : </xsl:text><xsl:choose><xsl:when test="$putting/moves/flank">board.puts(side)</xsl:when><xsl:otherwise>moves</xsl:otherwise></xsl:choose><xsl:text>)
			{
				Board after = board;
				after.put(side, cell);
				const float good = </xsl:text><xsl:call-template name="made-it" /><xsl:if test="$board-lines or $board-chains">ahead) : </xsl:if><xsl:value-of select="concat('-', $name, '(after, 3 - side, ahead - 1', $turned, ');&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $best, ' = std::max(', $best, ', good);&#10;')" />
    <xsl:if test="$cuts">&#9;&#9;&#9;&#9;if (atLeast &gt;= atMost) { break; }&#10;</xsl:if>
    <xsl:text>			}
			return </xsl:text><xsl:value-of select="$best" /><xsl:text>;
		}
</xsl:text>
  </xsl:template>
  <xsl:template name="put-search">
      <xsl:call-template name="lead-of" />
      <xsl:if test="$cutting"><xsl:call-template name="put-value" /></xsl:if>
      <xsl:if test="$full-players"><xsl:call-template name="put-value"><xsl:with-param name="cuts" select="false()" /></xsl:call-template></xsl:if>
      <xsl:call-template name="playouts" />
      <xsl:text>	}

	Choices choose(const Board&amp; board, int side, const Skill&amp; skill</xsl:text><xsl:call-template name="chance-given" /><xsl:text>)
	{
		Choices choices;
		float best = -2 * won;
</xsl:text>
      <xsl:if test="$slipping">&#9;&#9;float next = best;&#10;</xsl:if>
      <xsl:text>		for (const Cell cell : board.puts(side))
		{
			Board after = board;
			after.put(side, cell);
</xsl:text>
      <xsl:if test="$slipping and $cutting">&#9;&#9;&#9;const float atLeast = skill.slips &gt; 0 ? -2 * won : best - 0.5f; // worse than that is not worth knowing&#10;</xsl:if>
      <xsl:text>			const float good = </xsl:text><xsl:call-template name="made-it" /><xsl:if test="$board-lines or $board-chains">skill.ahead) : </xsl:if>
      <xsl:call-template name="looked-ahead"><xsl:with-param name="high"><xsl:choose><xsl:when test="$slipping">-atLeast</xsl:when><xsl:otherwise>0.5f - best</xsl:otherwise></xsl:choose></xsl:with-param></xsl:call-template><xsl:text>;
			if (good &gt; best)
			{
</xsl:text>
      <xsl:if test="$slipping">&#9;&#9;&#9;&#9;next = std::exchange(best, good);&#10;&#9;&#9;&#9;&#9;choices.next = std::exchange(choices.best, {});&#10;</xsl:if>
      <xsl:if test="not($slipping)">&#9;&#9;&#9;&#9;best = good;&#10;&#9;&#9;&#9;&#9;choices.best.clear();&#10;</xsl:if>
      <xsl:text>			}
</xsl:text>
      <xsl:if test="$slipping"><xsl:text>			else if (good &lt; best &amp;&amp; good &gt; next)
			{
				next = good;
				choices.next.clear();
			}
</xsl:text></xsl:if>
      <xsl:text>			if (good == best) { choices.best.push_back(cell); }
</xsl:text>
      <xsl:if test="$slipping">&#9;&#9;&#9;else if (good == next) { choices.next.push_back(cell); }&#10;</xsl:if>
      <xsl:text>		}
		return choices;
	}
</xsl:text>
  </xsl:template>

  <!-- the runs of cells as long as a line -->
  <xsl:template match="strategy/lines" mode="weighs">
    <xsl:text>
		// How near it is to a line, and the other side to one: each stretch that is
		// long enough and holds pieces of one side only, the more of them the better.
		float linesOf(const Board&amp; board, int side)
		{
			int total = 0;
			for (const Cell from : allCells)
			{
				for (const Cell way : ways)
				{
					if (!board.has(from + way * (longEnough - 1))) { continue; }
					std::array&lt;int, 3&gt; many{};
					for (int i = 0; i &lt; longEnough; ++i) { ++many[static_cast&lt;std::size_t&gt;(board.at(from + way * i))]; }
					if (many[2] == 0) { total += many[1] * many[1]; }
					if (many[1] == 0) { total -= many[2] * many[2]; }
				}
			}
			return static_cast&lt;float&gt;(side == 1 ? total : -total);
		}
</xsl:text>
  </xsl:template>

  <xsl:template match="strategy/worth" mode="worths" />
  <xsl:template match="strategy/pieces[//map/group/moves[step or jump or leap or slide]]" mode="weighs" priority="1">
    <xsl:variable name="worths" select="../worth" />
    <xsl:if test="$worths">
      <xsl:text>
		float worthOf(Piece piece)
		{
			switch (piece)
			{
			case Piece::None: return 0;
</xsl:text>
      <xsl:for-each select="$piece-kinds[@name = $worths/@sprite]"><xsl:text>&#9;&#9;&#9;case Piece::</xsl:text><xsl:apply-templates select="." mode="piece-kind" />: return <xsl:apply-templates select="$worths[@sprite = current()/@name]" mode="value" />;<xsl:text>&#10;</xsl:text></xsl:for-each>
      <xsl:text>			default: return 1;
			}
		}
</xsl:text>
    </xsl:if>
    <xsl:text>
		// What its pieces are worth more than the other side's.
		float piecesOf(const Board&amp; board, int side)
		{
			float total = 0;
			for (const Piece piece : board.cells)
			{
				if (piece != Piece::None) { total += sideOf(piece) == side ? </xsl:text><xsl:choose><xsl:when test="$worths">worthOf(piece) : -worthOf(piece)</xsl:when><xsl:otherwise>1.0f : -1.0f</xsl:otherwise></xsl:choose><xsl:text>; }
			}
			return total;
		}
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/pieces" mode="weighs">
    <xsl:text>
		// How many pieces it has more than the other side.
		float piecesOf(const Board&amp; board, int side)
		{
			return static_cast&lt;float&gt;(std::ranges::count(board.sides, side) - std::ranges::count(board.sides, 3 - side));
		}
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/mobility[//map/group/moves[step or jump or leap or slide]]" mode="weighs" priority="1">
    <xsl:text>
		// How many more moves it has than the other side.
		float mobilityOf(const Board&amp; board, int side)
		{
			return static_cast&lt;float&gt;(board.moves(side).size()) - static_cast&lt;float&gt;(board.moves(3 - side).size());
		}
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/mobility" mode="weighs">
    <xsl:text>
		// How many moves it has more than the other side.
		float mobilityOf(const Board&amp; board, int side)
		{
			return static_cast&lt;float&gt;(board.puts(side).size()) - static_cast&lt;float&gt;(board.puts(3 - side).size());
		}
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/corners" mode="weighs">
    <xsl:text>
		// How many corners it holds more than the other side.
		float cornersOf(const Board&amp; board, int side)
		{
			int total = 0;
			for (const Cell corner : { Cell{ 1, 1 }, Cell{ Board::columns, 1 }, Cell{ 1, Board::rows }, Cell{ Board::columns, Board::rows } })
			{
				if (board.at(corner) != 0) { total += board.at(corner) == side ? 1 : -1; }
			}
			return static_cast&lt;float&gt;(total);
		}
</xsl:text>
  </xsl:template>

  <!-- the hand that plays it -->
  <xsl:template name="plan-names"><xsl:if test="$looking-ahead">&#9;&#9;void computerPlays(float elapsed);&#10;</xsl:if></xsl:template>
  <xsl:template name="plan-fields">
    <xsl:if test="$looking-ahead">
      <xsl:text>
		// What the computer is about: the cells to press at, in turn, once it has
		// made up its mind, and the wait before it does more.
		struct Plan
		{
			std::vector&lt;Cell&gt; cells;
			std::size_t next = 0;
			float wait = </xsl:text><xsl:call-template name="manner"><xsl:with-param name="what" select="'pause'" /></xsl:call-template><xsl:text>;
			bool made = false;
		};
		std::optional&lt;Plan&gt; plan;
</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- as the engine has them where its file says nothing -->
  <xsl:template name="manner">
    <xsl:param name="what" />
    <xsl:variable name="said" select="$ahead-players[1]/manner/*[name() = $what]" />
    <xsl:choose>
      <xsl:when test="$said"><xsl:apply-templates select="$said" mode="value" /></xsl:when>
      <xsl:when test="$what = 'pause'">0.7f</xsl:when>
      <xsl:when test="$what = 'pace'">0.15f</xsl:when>
      <xsl:otherwise>0.35f</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="plan-functions">
    <xsl:for-each select="$looking-ahead[1]">
      <xsl:variable name="cursor" select="$maps/object[@name = current()/@object]" />
      <xsl:variable name="it"><xsl:apply-templates select="$cursor" mode="field" /></xsl:variable>
      <xsl:variable name="map"><xsl:apply-templates select="$cursor/.." mode="field" /></xsl:variable>
      <xsl:text>
	// The computer has the turn of a player nobody is: it waits a little, thinks,
	// walks the </xsl:text><xsl:value-of select="$it" /><xsl:text> there a cell at a time and presses, as a person would.
	void Game::computerPlays(float elapsed)
	{
		if (screen() != </xsl:text><xsl:apply-templates select="ancestor::state" mode="screen" /><xsl:text> || seat() &lt;= people</xsl:text><xsl:for-each select="$race-think[not(../@variable = 'turn')]"><xsl:value-of select="concat(' || (seat() == ', ancestor::computer/@seat, ' &amp;&amp; !(')" /><xsl:apply-templates select=".." mode="test" />))</xsl:for-each><xsl:text>)
		{
			plan.reset();
			return;
		}
		if (!plan)
		{
			plan = Plan{};
			plan-&gt;wait -= elapsed; // that long it has thought
		}
		plan-&gt;wait -= elapsed;
		if (plan-&gt;wait &gt; slack) { return; }
		if (!plan-&gt;made)
		{
			plan-&gt;made = true;
</xsl:text>
      <xsl:if test="$racing"><xsl:value-of select="concat('&#9;&#9;&#9;const auto step = choose(boardNow(), seat());&#10;&#9;&#9;&#9;if (step) { plan-&gt;cells = { cellOf(seat(), step-&gt;from), cellOf(seat(), step-&gt;to) }; }&#10;&#9;&#9;&#9;else { plan-&gt;cells = { ', $it, '.cell }; } // the button alone&#10;')" /></xsl:if>
      <xsl:if test="not($racing)"><xsl:call-template name="plan-chosen" /></xsl:if>
      <xsl:text>		}
		plan-&gt;wait = </xsl:text>
<xsl:call-template name="manner"><xsl:with-param name="what" select="'pace'" /></xsl:call-template><xsl:text>;
		if (plan-&gt;next == plan-&gt;cells.size()) // pressed, and still its turn
		{
			plan.reset();
			return;
		}
		const Cell to = plan-&gt;cells[plan-&gt;next];
</xsl:text>
      <xsl:if test="$putting/moves/fall"><xsl:value-of select="concat('&#9;&#9;const Cell at{ to.column, ', $it, '.cell.row };&#10;')" /></xsl:if>
      <xsl:variable name="to"><xsl:choose><xsl:when test="$putting/moves/fall">at</xsl:when><xsl:otherwise>to</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;if (', $it, '.cell != ', $to, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;putInCell(', $it, ', ', $map, ', stepToward(', $it, '.cell, ', $to, '));&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $it, '.cell == ', $to, ') { plan-&gt;wait = ')" /><xsl:call-template name="manner"><xsl:with-param name="what" select="'beat'" /></xsl:call-template><xsl:text>; }
			return;
		}
		++plan-&gt;next;
</xsl:text>
      <xsl:for-each select="ancestor::state/inputs/seat[1]/input[button = current()/@button or @button = current()/@button]/*[not(self::button)]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
      <xsl:text>	}
</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="plan-chosen">
      <xsl:choose>
        <xsl:when test="@by">
          <xsl:text>&#9;&#9;&#9;const Skill&amp; skill = </xsl:text>
          <xsl:choose>
            <xsl:when test="$looking-ahead[1]/@by = $looking-ahead[2]/@by"><xsl:apply-templates select="." mode="skill-shown" /></xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="concat('seat() == ', count($players/member[@name = $looking-ahead[1]/../@object]/preceding-sibling::member) + 1, '&#10;&#9;&#9;&#9;&#9;? (')" />
              <xsl:apply-templates select="$looking-ahead[1]" mode="skill-shown" /><xsl:text>)&#10;&#9;&#9;&#9;&#9;: (</xsl:text><xsl:apply-templates select="$looking-ahead[2]" mode="skill-shown" /><xsl:text>)</xsl:text>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:when>
        <xsl:when test="$unlike">
          <xsl:text>&#9;&#9;&#9;const Skill&amp; skill = </xsl:text>
          <xsl:for-each select="$players/member">
            <xsl:variable name="think" select="$looking-ahead[../@object = current()/@name]" />
            <xsl:if test="position() != last()">onTurn == &amp;<xsl:apply-templates select="." mode="field" /> ? </xsl:if>
            <xsl:choose>
              <xsl:when test="$think/@computer"><xsl:for-each select="$ahead-players[@name = $think/@computer]"><xsl:call-template name="skill-name" /></xsl:for-each></xsl:when>
              <xsl:otherwise>plainSkill</xsl:otherwise>
            </xsl:choose>
            <xsl:if test="position() != last()"> : </xsl:if>
          </xsl:for-each>
        </xsl:when>
        <xsl:otherwise><xsl:text>&#9;&#9;&#9;const Skill&amp; skill = </xsl:text><xsl:for-each select="$ahead-players[@name = current()/@computer]"><xsl:call-template name="skill-name" /></xsl:for-each></xsl:otherwise>
      </xsl:choose>
      <xsl:text>;
			const Choices choices = choose(boardNow(), seat(), skill</xsl:text><xsl:call-template name="chance-from-game" /><xsl:text>);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$slipping"><xsl:text>			const std::vector&lt;Cell&gt;&amp; moves = skill.slips &gt; 0 &amp;&amp; !choices.next.empty() &amp;&amp; between(0, 1) &lt; skill.slips ? choices.next : choices.best;
</xsl:text></xsl:when>
        <xsl:otherwise>&#9;&#9;&#9;const auto&amp; moves = choices.best;&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>			if (!moves.empty()) { plan-&gt;cells</xsl:text><xsl:if test="$moving-pieces"> = </xsl:if><xsl:if test="not($moving-pieces)">.push_back(</xsl:if><xsl:text>moves[std::min(static_cast&lt;std::size_t&gt;(between(0, static_cast&lt;float&gt;(moves.size()))), moves.size() - 1)]</xsl:text><xsl:if test="not($moving-pieces)">)</xsl:if><xsl:text>; }
</xsl:text>
  </xsl:template>
  <!-- options.look == Options::Look::Smart ? smartSkill : easySkill -->
  <xsl:template match="think" mode="skill-shown">
    <xsl:variable name="by" select="$objects[@name = current()/@by]" />
    <xsl:for-each select="$by/sprite[@name = $ahead-players/@name]">
      <xsl:if test="position() != last()"><xsl:apply-templates select=".." mode="field" /><xsl:text>.look == </xsl:text><xsl:variable name="sprite" select="@name" /><xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each> ? </xsl:if>
      <xsl:call-template name="skill-name" />
      <xsl:if test="position() != last()"> : </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <!-- in verbs.h -->
  <xsl:template name="plan-verbs">
    <xsl:if test="$looking-ahead">
      <xsl:text>
// The next cell on the way there: along the row first, then the column.
inline Cell stepToward(Cell cell, Cell to)
{
	if (cell.column != to.column) { cell.column += cell.column &lt; to.column ? 1 : -1; }
	else if (cell.row != to.row) { cell.row += cell.row &lt; to.row ? 1 : -1; }
	return cell;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
