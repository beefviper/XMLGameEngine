<?xml version="1.0" encoding="UTF-8"?>
<!-- playouts.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 30, 2026 -->

<!-- <lookahead method="...">: how a computer looks ahead on the board (think.xsl). With
     alphabeta, value() leaves out what cannot matter; with minimax, fullValue() is the
     same with nothing left out; with playouts, winsOf() plays each move out to the end
     by chance many times. A program has those its computers name. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:key name="computer-named" match="/game/computers/computer" use="@name" />
  <xsl:variable name="full-players" select="$ahead-players[lookahead/@method = 'minimax' or lookahead[not(@method)] and key('computer-named', @from)/lookahead/@method = 'minimax']" />
  <xsl:variable name="chance-players" select="$ahead-players[lookahead/@method = 'playouts' or lookahead[not(@method)] and key('computer-named', @from)/lookahead/@method = 'playouts']" />
  <xsl:variable name="cutting" select="$looking-ahead[not(@by or @computer)] or $ahead-players[count(. | $full-players | $chance-players) != count($full-players | $chance-players)]" />
  <!-- the usual number of games, as in the engine -->
  <xsl:variable name="usual-games" select="200" />
  <xsl:variable name="skill-named" select="$unlike or $full-players or $chance-players" />

  <xsl:template match="lookahead/@method" mode="knows" priority="2" />
  <xsl:template match="lookahead/games" mode="knows" priority="2" />

  <!-- in Skill, and in each -->
  <xsl:template name="way-fields">
    <xsl:if test="$chance-players">&#9;&#9;int games = 0; // it plays each move out by chance so many times, and does not look ahead&#10;</xsl:if>
    <xsl:if test="$full-players and $cutting">&#9;&#9;bool all = false; // it looks at every move, not only at those that could matter&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="way-values">
    <xsl:if test="count(. | $chance-players) = count($chance-players)">
      <xsl:text>.games = </xsl:text>
      <xsl:choose>
        <xsl:when test="lookahead/games"><xsl:value-of select="normalize-space(lookahead/games)" /></xsl:when>
        <xsl:when test="not(lookahead/@method) and key('computer-named', @from)/lookahead/games"><xsl:value-of select="normalize-space(key('computer-named', @from)/lookahead/games)" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$usual-games" /></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="count(. | $chance-players) != count($chance-players)">
      <xsl:if test="$skill-named">.ahead = </xsl:if>
      <xsl:value-of select="normalize-space(lookahead/depth)" /><xsl:if test="not(lookahead/depth)">4</xsl:if>
    </xsl:if>
    <xsl:if test="$cutting and count(. | $full-players) = count($full-players)">, .all = true</xsl:if>
  </xsl:template>

  <!-- what choose() needs besides -->
  <xsl:template name="chance-type">
    <xsl:if test="$chance-players">&#10;&#9;using Chance = std::function&lt;float(float, float)&gt;; // a number between two&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="chance-given"><xsl:if test="$chance-players">, const Chance&amp; between</xsl:if></xsl:template>
  <xsl:template name="chance-from-game"><xsl:if test="$chance-players">, [this](float low, float high) { return between(low, high); }</xsl:if></xsl:template>

  <!-- What a move is good for, the board after it given: by the ways there are. -->
  <xsl:template name="looked-ahead">
    <xsl:param name="after" select="'after'" />
    <xsl:param name="low" select="'best - 0.5f'" />
    <xsl:param name="high" select="'0.5f - best'" />
    <xsl:param name="again" select="false()" />
    <xsl:variable name="skill"><xsl:if test="$unlike">, skill</xsl:if></xsl:variable>
    <xsl:variable name="between" select="'&#10;&#9;&#9;&#9;&#9;: '" />
    <xsl:if test="$chance-players">
      <xsl:if test="$cutting or $full-players">skill.games &gt; 0 ? </xsl:if>
      <xsl:value-of select="concat('winsOf(', $after, ', ', substring('again ? side : ', 1, 15 * $again), '3 - side, side, skill, between)')" />
      <xsl:if test="$cutting or $full-players"><xsl:value-of select="$between" /></xsl:if>
    </xsl:if>
    <xsl:if test="$full-players">
      <xsl:if test="$cutting">skill.all ? </xsl:if>
      <xsl:if test="$again and $cutting">(</xsl:if>
      <xsl:if test="$again"><xsl:value-of select="concat('again ? fullValue(', $after, ', side, skill.ahead - 1', $skill, ') : ')" /></xsl:if>
      <xsl:value-of select="concat('-fullValue(', $after, ', 3 - side, skill.ahead - 1', $skill, ')')" />
      <xsl:if test="$again and $cutting">)</xsl:if>
      <xsl:if test="$cutting"><xsl:value-of select="$between" /></xsl:if>
    </xsl:if>
    <xsl:if test="$cutting">
      <xsl:if test="$again"><xsl:value-of select="concat('again ? value(', $after, ', side, skill.ahead - 1, ', $low, ', 2 * won', $skill, ') : ')" /></xsl:if>
      <xsl:value-of select="concat('-value(', $after, ', 3 - side, skill.ahead - 1, -2 * won, ', $high, $skill, ')')" />
    </xsl:if>
  </xsl:template>

  <!-- the head of value() or fullValue() -->
  <xsl:template name="value-head">
    <xsl:param name="cuts" />
    <xsl:choose>
      <xsl:when test="$cuts"><xsl:text>
		// How good it is for a side to move now, the best the other can do after
		// each of its moves weighed: more than atLeast is worth knowing, and more
		// than atMost the other side will not let it have.
		float value(const Board&amp; board, int side, int ahead, float atLeast, float atMost</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>
		// How good it is for a side to move now, the best the other can do after
		// each of its moves weighed</xsl:text><xsl:if test="$cutting">, with nothing left out</xsl:if><xsl:text>.
		float fullValue(const Board&amp; board, int side, int ahead</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$unlike">, const Skill&amp; skill</xsl:if><xsl:text>)
		{
</xsl:text>
  </xsl:template>

  <!-- how many more pieces, for a board whose pieces turn others: the one with more wins -->
  <xsl:template name="lead-of">
    <xsl:if test="$putting/moves/flank and not($weights[self::pieces])"><xsl:text>
		// How many pieces it has more than the other side.
		float piecesOf(const Board&amp; board, int side)
		{
			return static_cast&lt;float&gt;(std::ranges::count(board.sides, side) - std::ranges::count(board.sides, 3 - side));
		}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="playouts">
    <xsl:if test="$chance-players">
      <xsl:variable name="skill"><xsl:if test="$unlike">, skill</xsl:if></xsl:variable>
      <xsl:text>
		constexpr int longestGame = 200; // moves by chance: then whoever is better off has it

		float partWon(float more) { return more &gt; 0 ? 1.0f : more &lt; 0 ? 0.0f : 0.5f; }

		// What that side has of the game, a draw being half, when both go on by chance
		// to the end.
		float playedOut(Board board, int toMove, int side</xsl:text><xsl:if test="$unlike">, const Skill&amp; skill</xsl:if><xsl:text>, const Chance&amp; between)
		{
			for (int i = 0; i &lt; longestGame; ++i)
			{
				const auto moves = board.</xsl:text><xsl:choose><xsl:when test="$moving-pieces">moves</xsl:when><xsl:otherwise>puts</xsl:otherwise></xsl:choose><xsl:text>(toMove);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$putting/moves/flank"><xsl:text>				if (moves.empty())
				{
					if (!board.canMove(3 - toMove)) { return partWon(piecesOf(board, side)); }
					toMove = 3 - toMove; // it passes
					continue;
				}
</xsl:text></xsl:when>
        <xsl:when test="$claiming">				if (moves.empty()) { return partWon(claimsOf(board, side)); }&#10;</xsl:when>
        <xsl:when test="$moving-pieces">				if (moves.empty()) { return toMove == side ? 0.0f : 1.0f; } // it has lost&#10;</xsl:when>
        <xsl:otherwise>				if (moves.empty()) { return 0.5f; }&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>				const auto&amp; move = moves[std::min(static_cast&lt;std::size_t&gt;(between(0, static_cast&lt;float&gt;(moves.size()))), moves.size() - 1)];
</xsl:text>
      <xsl:choose>
        <xsl:when test="$claiming">				if (!board.put(toMove, move)) { toMove = 3 - toMove; }&#10;</xsl:when>
        <xsl:otherwise>
          <xsl:choose><xsl:when test="$moving-pieces">				board = move.after;&#10;</xsl:when><xsl:otherwise>				board.put(toMove, move);&#10;</xsl:otherwise></xsl:choose>
          <xsl:variable name="wins"><xsl:choose>
            <xsl:when test="$moving-pieces"><xsl:if test="$goals">hasFilled(board, toMove)</xsl:if></xsl:when>
            <xsl:when test="$board-lines">board.hasLine(toMove)</xsl:when>
            <xsl:when test="$board-chains">board.hasChain(toMove)</xsl:when>
          </xsl:choose></xsl:variable>
          <xsl:if test="string($wins)"><xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $wins, ') { return toMove == side ? 1.0f : 0.0f; }&#10;')" /></xsl:if>
          <xsl:text>				toMove = 3 - toMove;&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>			}
			return partWon(worth(board, side</xsl:text><xsl:value-of select="$skill" /><xsl:text>));
		}

		// How many of its games that side wins, the other to move or it again.
		float winsOf(const Board&amp; board, int toMove, int side, const Skill&amp; skill, const Chance&amp; between)
		{
			float wins = 0;
			for (int i = 0; i &lt; skill.games; ++i) { wins += playedOut(board, toMove, side</xsl:text><xsl:value-of select="$skill" /><xsl:text>, between); }
			return wins;
		}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
