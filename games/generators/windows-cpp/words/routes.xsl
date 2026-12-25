<?xml version="1.0" encoding="UTF-8"?>
<!-- routes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- Pieces that go along a <route> by the <steps> a holder has, each worth used once: the
     rules of it are Board's, which has how many pieces of each side stand at each place
     of its route. A <hit> sends one that stands alone back to where it comes in. A
     computer plays every way to use the steps, and takes the first piece of the best. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="racing" select="$pieces[moves/route]" />
  <xsl:variable name="steps-holder" select="$holders[@name = $racing[1]/moves/steps/@holder]" />
  <xsl:variable name="spent-holder" select="$holders[@name = $racing[1]/moves/steps/@into]" />
  <xsl:variable name="first-racing" select="$racing[@class = $players/member[1]/owns/@class]" />
  <xsl:variable name="second-racing" select="$racing[@class = $players/member[2]/owns/@class]" />

  <xsl:template match="map/group/moves[route]" mode="knows" priority="5">
    <xsl:choose>
      <xsl:when test="count($racing) != 2 or count($pieces) != 2 or not($first-racing and $second-racing)">of other than one kind of piece a side</xsl:when>
      <xsl:when test="not(route/start and route/end/home and steps/@holder and steps/@into and hit) or *[not(self::route or self::steps or self::hit)]">with no start or end, or with more to it</xsl:when>
      <xsl:when test="not($steps-holder and $spent-holder)">by what nothing holds</xsl:when>
      <xsl:when test="string($first-racing/moves/route/end/home) != string($second-racing/moves/route/end/home) or string($first-racing/moves/steps/@holder) != string($second-racing/moves/steps/@holder)">that differ from side to side</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="moves/route | moves/route//* | moves/route//@* | moves/steps | moves/steps/@* | moves/hit | moves/hit/@class" mode="knows" priority="3" />
  <xsl:template match="map/object/actions/action/pick[//moves/route] | map/object/actions/action/place[//moves/route] | map/object/actions/action/drop[//moves/route]" mode="knows" priority="4" />
  <xsl:template match="map/object/marks/held[//moves/route] | map/object/marks/moves[//moves/route]" mode="knows" priority="5" />

  <!-- how far along the pieces of a side are, the furthest back or furthest on of them -->
  <xsl:template match="condition[@variable = 'along'][@class = //map/group[moves/route]/@class][@total = 'lowest' or @total = 'highest'][not(@sprite or any or remaining)]" mode="knows" priority="4" />
  <xsl:template match="condition[@variable = 'along']/@total | condition[@variable = 'along']/@class" mode="knows" priority="3" />
  <xsl:template match="condition[@variable = 'along'][@class = //map/group[moves/route]/@class][@total]" mode="test" priority="4">
    <xsl:value-of select="concat('boardNow().', substring('hindmost', 1, 8 * (@total = 'lowest')), substring('foremost', 1, 8 * (@total = 'highest')), '(')" /><xsl:call-template name="whose" /><xsl:text>)</xsl:text>
    <xsl:for-each select="atleast | atmost | above | below | equal | unequal"><xsl:call-template name="compares" /><xsl:value-of select="normalize-space(.)" /></xsl:for-each>
  </xsl:template>
  <xsl:template name="compares">
    <xsl:choose>
      <xsl:when test="self::atleast"> &gt;= </xsl:when>
      <xsl:when test="self::atmost"> &lt;= </xsl:when>
      <xsl:when test="self::above"> &gt; </xsl:when>
      <xsl:when test="self::below"> &lt; </xsl:when>
      <xsl:when test="self::equal"> == </xsl:when>
      <xsl:otherwise> != </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- board.h -->
  <xsl:template name="race-header">
    <xsl:variable name="steps" select="$first-racing/moves/route/row" />
    <xsl:text>	// A piece from one place of its side's route to another, for a step of that worth.
	struct Step
	{
		int from;
		int to;
		int worth;
	};

	struct Board
	{
		// Along a side's route: the first is where its pieces come in, the last where
		// they are off.
		static constexpr int places = </xsl:text>
    <xsl:call-template name="places-of"><xsl:with-param name="route" select="$first-racing/moves/route" /></xsl:call-template><xsl:text>;
		static constexpr int last = places - 1;

		std::array&lt;std::array&lt;int, places&gt;, 2&gt; pieces{}; // how many of each side stand at each place
		std::vector&lt;int&gt; steps; // what is still to use, the least first

		int&amp; at(int side, int place) { return pieces[static_cast&lt;std::size_t&gt;(side - 1)][static_cast&lt;std::size_t&gt;(place)]; }
		int at(int side, int place) const { return pieces[static_cast&lt;std::size_t&gt;(side - 1)][static_cast&lt;std::size_t&gt;(place)]; }
		int hindmost(int side) const; // the place of the piece furthest back
		int foremost(int side) const;
</xsl:text>
    <xsl:if test="$pips-asked">&#9;&#9;int stillToGo(int side) const; // all its pieces, to the end&#10;</xsl:if>
    <xsl:text>
		std::vector&lt;Step&gt; moves(int side) const;
		std::vector&lt;Step&gt; movesFrom(int side, Cell cell) const;
		bool canMove(int side) const { return !moves(side).empty(); }
		Board after(int side, const Step&amp; step) const;

		auto operator&lt;=&gt;(const Board&amp;) const = default;

	private:
		int others(int side, int place) const; // how many of the other side's are there
		std::optional&lt;int&gt; landing(int side, int from, int worth) const;
		int mostUsed(int side) const;
	};

	Cell cellOf(int side, int place);
	int placeOf(int side, Cell cell);
</xsl:text>
    <xsl:if test="$race-think"><xsl:text>
	// The first step of the best way a side has to use them all.
	std::optional&lt;Step&gt; choose(const Board&amp; board, int side);
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="places-of">
    <xsl:param name="route" />
    <xsl:param name="at" select="1" />
    <xsl:param name="many" select="2" />
    <xsl:variable name="row" select="$route/row[$at]" />
    <xsl:choose>
      <xsl:when test="$row">
        <xsl:variable name="way" select="$row/to - $row/from" />
        <xsl:call-template name="places-of"><xsl:with-param name="route" select="$route" /><xsl:with-param name="at" select="$at + 1" /><xsl:with-param name="many" select="$many + 1 + $way * (1 - 2 * ($way &lt; 0))" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$many" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- board.cpp -->
  <xsl:template name="race-route">
    <xsl:for-each select="moves/route">
      <xsl:value-of select="concat('{ { ', start/row, ', ', start/column, ', ', start/column, ' }')" />
      <xsl:for-each select="row"><xsl:value-of select="concat(', { ', @number, ', ', from, ', ', to, ' }')" /></xsl:for-each>
      <xsl:value-of select="concat(', { ', end/row, ', ', end/column, ', ', end/column, ' } }')" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="race-file">
    <xsl:text>
#include "board.h"

#include &lt;algorithm&gt;
#include &lt;initializer_list&gt;
#include &lt;iterator&gt;
#include &lt;limits&gt;
#include &lt;map&gt;

namespace </xsl:text><xsl:call-template name="namespace" /><xsl:text>
{
	namespace
	{
		using Route = std::array&lt;Cell, Board::places&gt;;

		// Cells of one row, from a column to another.
		struct Run
		{
			int row;
			int from;
			int to;
		};

		constexpr Route routeOf(std::initializer_list&lt;Run&gt; runs)
		{
			Route route{};
			std::size_t place = 0;
			for (const Run&amp; run : runs)
			{
				const int way = run.to &lt; run.from ? -1 : 1;
				for (int column = run.from; column != run.to + way; column += way) { route[place++] = { column, run.row }; }
			}
			return route;
		}

		// From where a side's pieces come in to where they are off.
		constexpr std::array&lt;Route, 2&gt; routes{
			routeOf(</xsl:text><xsl:for-each select="$first-racing"><xsl:call-template name="race-route" /></xsl:for-each><xsl:text>),
			routeOf(</xsl:text><xsl:for-each select="$second-racing"><xsl:call-template name="race-route" /></xsl:for-each><xsl:text>) };

		constexpr int home = </xsl:text><xsl:value-of select="normalize-space($first-racing/moves/route/end/home)" /><xsl:text>; // the places before the end that all are to be in before any goes off
	}

	Cell cellOf(int side, int place) { return routes[static_cast&lt;std::size_t&gt;(side - 1)][static_cast&lt;std::size_t&gt;(place)]; }

	// None is -1.
	int placeOf(int side, Cell cell)
	{
		const Route&amp; route = routes[static_cast&lt;std::size_t&gt;(side - 1)];
		const auto found = std::ranges::find(route, cell);
		return found == route.end() ? -1 : static_cast&lt;int&gt;(found - route.begin());
	}

	int Board::hindmost(int side) const
	{
		int place = 0;
		while (place &lt; last &amp;&amp; at(side, place) == 0) { ++place; }
		return place;
	}

	int Board::foremost(int side) const
	{
		int place = last;
		while (place &gt; 0 &amp;&amp; at(side, place) == 0) { --place; }
		return place;
	}

</xsl:text>
    <xsl:if test="$pips-asked"><xsl:text>	int Board::stillToGo(int side) const
	{
		int total = 0;
		for (int place = 0; place &lt; last; ++place) { total += at(side, place) * (last - place); }
		return total;
	}

</xsl:text></xsl:if>
    <xsl:text>	int Board::others(int side, int place) const
	{
		const int there = placeOf(3 - side, cellOf(side, place));
		return there &lt; 0 ? 0 : at(3 - side, there);
	}

	// Where a piece goes from a place by a step of that worth; none when it may not.
	std::optional&lt;int&gt; Board::landing(int side, int from, int worth) const
	{
		if (at(side, from) == 0 || from == last) { return {}; }
		if (from != 0 &amp;&amp; at(side, 0) &gt; 0) { return {}; } // those still to come in go first
		const int to = from + worth;
		if (to &gt;= last)
		{
			// off, once all are home; with more than it needs, only the one furthest back
			if (hindmost(side) &lt; last - home || (to &gt; last &amp;&amp; hindmost(side) &lt; from)) { return {}; }
			return last;
		}
		if (others(side, to) &gt; 1) { return {}; }
		return to;
	}

	// The board with that done; one of the other side's that stood there alone is hit,
	// and has to come in again.
	Board Board::after(int side, const Step&amp; step) const
	{
		Board board = *this;
		--board.at(side, step.from);
		++board.at(side, step.to);
		if (step.to != last &amp;&amp; others(side, step.to) &gt; 0)
		{
			--board.at(3 - side, placeOf(3 - side, cellOf(side, step.to)));
			++board.at(3 - side, 0);
		}
		board.steps.erase(std::ranges::find(board.steps, step.worth));
		return board;
	}

	// How many of the steps can be used, one after the other.
	int Board::mostUsed(int side) const
	{
		static std::map&lt;std::pair&lt;int, Board&gt;, int&gt; known; // so no board is worked out twice
		if (steps.empty()) { return 0; }
		if (known.size() &gt; 100000) { known.clear(); }
		const auto seen = known.find({ side, *this });
		if (seen != known.end()) { return seen-&gt;second; }
		const int all = static_cast&lt;int&gt;(steps.size());
		int most = 0;
		for (std::size_t i = 0; i &lt; steps.size(); ++i)
		{
			if (i &gt; 0 &amp;&amp; steps[i] == steps[i - 1]) { continue; }
			for (int from = 0; from &lt; last &amp;&amp; most &lt; all; ++from)
			{
				if (const auto to = landing(side, from, steps[i])) { most = std::max(most, 1 + after(side, { from, *to, steps[i] }).mostUsed(side)); }
			}
		}
		known[{ side, *this }] = most;
		return most;
	}

	// What a side can do: as many of the steps as can be are to be used, and the
	// greatest when only one can.
	std::vector&lt;Step&gt; Board::moves(int side) const
	{
		std::vector&lt;Step&gt; all;
		const int most = mostUsed(side);
		for (std::size_t i = 0; i &lt; steps.size(); ++i)
		{
			if (i &gt; 0 &amp;&amp; steps[i] == steps[i - 1]) { continue; }
			for (int from = 0; from &lt; last; ++from)
			{
				const auto to = landing(side, from, steps[i]);
				if (!to) { continue; }
				const Step step{ from, *to, steps[i] };
				if (1 + after(side, step).mostUsed(side) == most) { all.push_back(step); }
			}
		}
		if (most == 1) { std::erase_if(all, [greatest = all.back().worth](const Step&amp; step) { return step.worth != greatest; }); }
		return all;
	}

	std::vector&lt;Step&gt; Board::movesFrom(int side, Cell cell) const
	{
		std::vector&lt;Step&gt; all = moves(side);
		std::erase_if(all, [&amp;](const Step&amp; step) { return cellOf(side, step.from) != cell; });
		return all;
	}
</xsl:text>
    <xsl:call-template name="race-search" />
    <xsl:text>}
</xsl:text>
  </xsl:template>

  <!-- the computer's -->
  <xsl:variable name="race-think" select="$states/computer/condition/think[@object = $racing/ancestor::objects//map/object/@name]" />
  <xsl:variable name="race-player" select="/game/computers/computer[@name = $race-think[1]/@computer]" />
  <xsl:template match="computer/condition/think[@object = //map[cells]/object/@name][//moves/route]" mode="knows" priority="4">
    <xsl:choose>
      <xsl:when test="@class or @depth or @by or *">of a class or a depth of its own</xsl:when>
      <xsl:when test="not($race-player/strategy)">by no computer with a strategy</xsl:when>
      <xsl:when test="$race-think[@button != $race-think[1]/@button or @object != $race-think[1]/@object or @computer != $race-think[1]/@computer]">unlike the other side's</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="computers/computer/strategy[//map/group/moves/route]" mode="knows" priority="4"><xsl:if test="*[not(self::race or self::points or self::risk)] or not(race)">that weighs more than the race, points and what is at risk</xsl:if></xsl:template>
  <xsl:template match="computers/computer/*[not(self::strategy or self::manner)][//map/group/moves/route]" mode="knows" priority="4">of a race</xsl:template>

  <xsl:template name="race-search">
    <xsl:if test="$race-think">
      <xsl:text>
	namespace
	{
		// How much further the other side has to go.
		float raceOf(const Board&amp; board, int side)
		{
			int total = 0;
			for (int place = 0; place &lt; Board::last; ++place) { total += (board.at(3 - side, place) - board.at(side, place)) * (Board::last - place); }
			return static_cast&lt;float&gt;(total);
		}
</xsl:text>
      <xsl:if test="$race-player/strategy/points"><xsl:text>
		// The places it has made its own, two pieces or more on them: at home they count double.
		float pointsOf(const Board&amp; board, int side)
		{
			int total = 0;
			for (int place = 1; place &lt; Board::last; ++place)
			{
				if (board.at(side, place) &gt;= 2) { total += place &gt;= Board::last - 6 ? 2 : 1; }
			}
			return static_cast&lt;float&gt;(total);
		}
</xsl:text></xsl:if>
      <xsl:if test="$race-player/strategy/risk"><xsl:text>
		// Of the 36 ways two dice fall, how many come to that far: by one of them, by both,
		// or by doubles.
		int rollsReaching(int far)
		{
			constexpr std::array rolls{ 0, 11, 12, 14, 15, 15, 17, 6, 6, 5, 3, 2, 3, 0, 0, 1, 1, 0, 1, 0, 1, 0, 0, 0, 1 };
			return far &lt; static_cast&lt;int&gt;(rolls.size()) ? rolls[static_cast&lt;std::size_t&gt;(far)] : 0;
		}

		// What it may lose of each piece that stands alone, by how likely it is hit.
		float riskOf(const Board&amp; board, int side)
		{
			float total = 0;
			for (int place = 1; place &lt; Board::last; ++place)
			{
				if (board.at(side, place) != 1) { continue; }
				const int there = placeOf(3 - side, cellOf(side, place));
				int shots = 0;
				for (int from = 0; from &lt; there; ++from)
				{
					if (board.at(3 - side, from) &gt; 0) { shots += rollsReaching(there - from); }
				}
				total += static_cast&lt;float&gt;(std::min(shots, 36)) / 36.0f * static_cast&lt;float&gt;(place + 8);
			}
			return total;
		}
</xsl:text></xsl:if>
      <xsl:text>
		float worth(const Board&amp; board, int side)
		{
			return </xsl:text>
      <xsl:for-each select="$race-player/strategy/*">
        <xsl:sort select="not(self::race)" /><xsl:sort select="not(self::points)" />
        <xsl:if test="position() &gt; 1"><xsl:choose><xsl:when test="self::risk"> - </xsl:when><xsl:otherwise> + </xsl:otherwise></xsl:choose></xsl:if>
        <xsl:if test="number(.) != 1"><xsl:apply-templates select="." mode="value" /> * </xsl:if><xsl:value-of select="concat(name(), 'Of(board, side)')" />
      </xsl:for-each>
      <xsl:text>;
		}

		// What the board is worth once the steps left are used the best way.
		float value(const Board&amp; board, int side, std::map&lt;Board, float&gt;&amp; known)
		{
			if (const auto seen = known.find(board); seen != known.end()) { return seen-&gt;second; }
			const std::vector&lt;Step&gt; moves = board.moves(side);
			float best = moves.empty() ? worth(board, side) : std::numeric_limits&lt;float&gt;::lowest();
			for (const Step&amp; step : moves) { best = std::max(best, value(board.after(side, step), side, known)); }
			known[board] = best;
			return best;
		}
	}

	std::optional&lt;Step&gt; choose(const Board&amp; board, int side)
	{
		std::map&lt;Board, float&gt; known;
		std::optional&lt;Step&gt; best;
		float most = 0;
		for (const Step&amp; step : board.moves(side))
		{
			const float good = value(board.after(side, step), side, known);
			if (!best || good &gt; most)
			{
				best = step;
				most = good;
			}
		}
		return best;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- the game's -->
  <xsl:template name="race-names">
    <xsl:if test="$racing">&#9;&#9;std::vector&lt;Cell&gt; endsHeld() const;&#10;&#9;&#9;bool pick(Cell spot);&#10;&#9;&#9;bool drop();&#10;&#9;&#9;bool place(Cell spot);&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="race-functions">
    <xsl:variable name="map"><xsl:apply-templates select="$board-map" mode="field" /></xsl:variable>
    <xsl:variable name="first"><xsl:apply-templates select="$first-racing" mode="field" /></xsl:variable>
    <xsl:variable name="second"><xsl:apply-templates select="$second-racing" mode="field" /></xsl:variable>
    <xsl:variable name="steps"><xsl:apply-templates select="$steps-holder" mode="field" /></xsl:variable>
    <xsl:variable name="spent"><xsl:apply-templates select="$spent-holder" mode="field" /></xsl:variable>
    <xsl:text>
	// How far along each piece is, and the steps there are to use.
	Board Game::boardNow() const
	{
		Board now;
</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;for (const Thing&amp; piece : ', $first, ') { ++now.at(1, placeOf(1, piece.cell)); }&#10;&#9;&#9;for (const Thing&amp; piece : ', $second, ') { ++now.at(2, placeOf(2, piece.cell)); }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (const ', $held-type, '* ', $held-one, ' : ', $steps, '.has) { now.steps.push_back(', $held-one, '-&gt;worth); }&#10;')" />
    <xsl:text>		std::ranges::sort(now.steps);
		return now;
	}

	// Where the piece held can go.
	std::vector&lt;Cell&gt; Game::endsHeld() const
	{
		std::vector&lt;Cell&gt; ends;
		if (held)
		{
			for (const Step&amp; step : boardNow().movesFrom(seat(), *held)) { ends.push_back(cellOf(seat(), step.to)); }
		}
		return ends;
	}

	// A piece there taken up, when it is the player's whose turn it is and can move.
	bool Game::pick(Cell spot)
	{
		if (boardNow().movesFrom(seat(), spot).empty()) { return false; }
		held = spot;
		changed = true;
		return true;
	}

	// Put back where it stands.
	bool Game::drop()
	{
		if (!held) { return false; }
		held.reset();
		changed = true;
		return true;
	}

	// The piece held goes there, and the step it used is spent. One it hits has to come
	// in again.
	bool Game::place(Cell spot)
	{
		if (!held) { return false; }
		const int side = seat();
		const std::vector&lt;Step&gt; steps = boardNow().movesFrom(side, *held);
		const auto step = std::ranges::find_if(steps, [&amp;](const Step&amp; each) { return cellOf(side, each.to) == spot; });
		if (step == steps.end()) { return false; }
</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;auto&amp; own = side == 1 ? ', $first, ' : ', $second, ';&#10;&#9;&#9;auto&amp; others = side == 1 ? ', $second, ' : ', $first, ';&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (auto* hit = inCell(others, spot)) { putInCell(*hit, ', $map, ', cellOf(3 - side, 0)); }&#10;&#9;&#9;putInCell(*inCell(own, *held), ', $map, ', spot);&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $held-type, '* const spent = *std::ranges::find(', $steps, '.has, step-&gt;worth, &amp;', $held-type, '::worth);&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;std::erase(', $steps, '.has, spent);&#10;&#9;&#9;layOut(', $steps, ');&#10;&#9;&#9;lay({ spent }, ', $spent, ');&#10;')" />
    <xsl:text>		held.reset();
		return true;
	}
</xsl:text>
  </xsl:template>

  <!-- how far a player has still to go: redside.pips -->
  <xsl:variable name="pips-asked" select="$racing and //text()[contains(., '.pips')]" />
</xsl:stylesheet>
