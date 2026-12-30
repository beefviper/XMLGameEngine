// think.cpp
// XML Game Engine
// author: beefviper
// date: Nov 1, 2026
//
// <think>: the computer playing a board game's pieces. The pieces on the
// board are copied into a small table (where each is, its side and its
// look), and every move each side could make is played out on it, a few
// moves deep, by the same rules the pieces have (<moves>: steps, jumps,
// forced jumps, runs of jumps, promotion). The best move is then made by
// walking the picker to the piece and to each cell of the move and
// pressing the button there, as a player would. A game whose pieces are
// put rather than moved (<flank>) is played the same way: each move is a
// new piece in a cell and the pieces it turns, a side with no move passes,
// and the game is over when neither side can move.
//
// That is one way to look ahead (Lookahead::AlphaBeta, or Minimax, which
// leaves nothing out). The other plays each move out to the end of the game
// many times, both sides moving by chance, and takes the one that wins most.
//
// The table is all the search reads: it holds its own copy of what it
// needs of each kind of piece, so the search can run beside the game, on a
// thread of its own, while the game goes on drawing and playing sounds.

#include "game/think.h"
#include "engine/work.h"
#include "game/cells.h"
#include "game/few.h"
#include "game/game.h"
#include "game/random.h"

#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <deque>
#include <limits>
#include <map>
#include <optional>
#include <span>
#include <thread>
#include <unordered_map>
#include <tuple>
#include <utility>

namespace xge
{
	namespace
	{
		int whole(float number) noexcept { return static_cast<int>(std::lround(number)); }

		// A won or lost game, worth more than any count of pieces.
		constexpr float decided = 1.0e6f;

		// A game played out by chance that is not over after so many moves
		// goes to whoever is better off.
		constexpr int longestPlayout = 200;

		std::atomic<std::optional<Lookahead>> lookaheadGiven{ std::nullopt };

		// What the search needs of a kind of piece: its class, its rules
		// and its looks (a copy, so the game may change while it thinks).
		struct PieceKind
		{
			std::string objClass;
			std::vector<Object::MoveSet> moveSets;
			std::size_t look{};
			std::vector<std::string> lookNames;

			// Worked out once the board is set (Board::prepare), so the
			// search compares no names: its place in the board's kinds, its
			// moves at its own look, the kinds that set goes <on>, and whether
			// it is a place pieces go on, or what a side closes or owns.
			std::size_t index{};
			const Object::MoveSet* ownSet{ nullptr };
			std::vector<char> goesOn;
			bool isPlace{ false };
			bool closedBy[2]{ false, false };
			bool ownedBy[2]{ false, false };
		};

		struct Piece
		{
			const PieceKind* object{ nullptr };
			int column{};
			int row{};
			std::size_t look{};
			int side{ -1 };       // 0 the computer's, 1 the other's, -1 neither (it only takes up room)
			bool alive{ true };
			int owner{ -1 };      // a piece <close>d in the search: the side it is claimed by
		};

		// One move: the piece, the cells it goes to in turn, the pieces it
		// takes, and the look it ends with. A put: a new piece (index
		// `piece`, at the end of the table) in its one cell, and the pieces
		// it turns.
		struct Move
		{
			std::size_t piece{};
			Few<std::pair<int, int>, 3> cells;
			Few<std::size_t, 2> taken;
			std::size_t look{};
			bool put{ false };
			int side{ 0 };
			std::vector<std::size_t> turned;
			const PieceKind* kind{ nullptr };  // a put: the piece it copies
			int under{ -1 };                // a put <on> a piece: that piece
			// The other side's piece a line with <take /> made by this move
			// takes (its cell is the last of `cells`); -1 for none.
			int removed{ -1 };
		};

		// A <line> check of the board's map: so many alike in a row (of
		// that class, or any) wins for the side that makes it.
		struct LineRule
		{
			std::string objClass;
			int count{};
			bool straight{ false };
		};

		// A <connects> check: a chain of that class from one edge to the
		// other wins for the side whose pieces they are.
		struct ConnectRule
		{
			std::string objClass;
			Edge from{ Edge::Top };
			Edge to{ Edge::Bottom };
		};

		struct Board
		{
			std::deque<PieceKind> types;   // every kind on the board (a deque: pointers to them stay good)
			std::map<const Object*, const PieceKind*> typeOf;
			std::vector<Piece> pieces;
			int columns{};
			int rows{};
			std::vector<int> grid;    // a piece's index + 1 in each cell, 0 for none
			std::vector<std::string> sides;
			// Each side's piece a put copies (none: its pieces are moved).
			const PieceKind* kinds[2]{ nullptr, nullptr };
			// Every piece each side may put (one of each group), the classes
			// they go <on>, and what a side's put <close>s and the class of
			// what it claims with.
			std::vector<const PieceKind*> allKinds[2];
			std::vector<std::string> places;
			std::string closeClass[2];
			std::string ownClass[2];
			std::vector<LineRule> lines;
			// <line>s with <take />: one made takes a piece of the other's;
			// with <spare />, not one in such a line while another is in none.
			std::vector<LineRule> takeLines;
			bool spare{ false };
			// <supply>: how many each side has still to put before it moves (0: none to put).
			int supply[2]{ 0, 0 };
			std::vector<ConnectRule> connects;
			// A map of hexagons: six cells beside each, three ways a line runs.
			bool hex{ false };
			// <cells><gap>: the tiles that are no cell, a row after another.
			std::vector<bool> gaps;
			std::vector<std::uint8_t> edges;
			// <toward>: each side's cells it is going to (1 in a cell that
			// is one), and the one furthest from the middle, which it is
			// brought toward.
			std::vector<char> goal[2];
			std::pair<int, int> tip[2]{};
			bool goesToward() const { return !goal[0].empty() || !goal[1].empty(); }
			// The game's parts, where each piece's moves are.
			const Parts* parts{ nullptr };

			// The kind of a piece of the game, copied the first time.
			const PieceKind* kindOf(const Object* object)
			{
				if (!object) { return nullptr; }
				if (const auto found = typeOf.find(object); found != typeOf.end()) { return found->second; }
				PieceKind kind;
				kind.objClass = object->objClass;
				if (const Object::Moves* moves = parts->moves.find(object->id)) { kind.moveSets = moves->sets; }
				kind.look = object->looks.shown;
				for (const auto& look : object->looks.all()) { kind.lookNames.push_back(look.name); }
				types.push_back(std::move(kind));
				typeOf[object] = &types.back();
				return &types.back();
			}

			bool claims() const { return !closeClass[0].empty() || !closeClass[1].empty(); }

			// Each kind's names worked out against the others, once.
			void prepare()
			{
				std::size_t i = 0;
				for (PieceKind& kind : types)
				{
					kind.index = i++;
					kind.isPlace = std::find(places.begin(), places.end(), kind.objClass) != places.end();
					for (int side = 0; side < 2; ++side)
					{
						kind.closedBy[side] = !closeClass[side].empty() && kind.objClass == closeClass[side];
						kind.ownedBy[side] = !ownClass[side].empty() && kind.objClass == ownClass[side];
					}
				}
				for (PieceKind& kind : types)
				{
					kind.ownSet = setOf(kind, kind.look);
					kind.goesOn.assign(types.size(), 0);
					if (!kind.ownSet) { continue; }
					for (const PieceKind& other : types)
					{
						kind.goesOn[other.index] = std::find(kind.ownSet->on.begin(), kind.ownSet->on.end(), other.objClass) != kind.ownSet->on.end();
					}
				}
			}

			// What the board is, as one number: each piece in play by its
			// cell, kind, look, side and owner, in any order. Two orders of
			// the same moves come to the same number.
			std::uint64_t key() const
			{
				std::uint64_t all = 0;
				for (const Piece& piece : pieces)
				{
					if (!piece.alive) { continue; }
					std::uint64_t one = reinterpret_cast<std::uintptr_t>(piece.object);
					one = mix(one ^ (static_cast<std::uint64_t>(piece.column) << 40) ^ (static_cast<std::uint64_t>(piece.row) << 48));
					one = mix(one ^ (static_cast<std::uint64_t>(piece.look) << 8) ^ static_cast<std::uint64_t>(piece.side + 1) ^ (static_cast<std::uint64_t>(piece.owner + 1) << 4));
					all ^= one;
				}
				return all ^ mix(static_cast<std::uint64_t>(supply[0]) * 101u + static_cast<std::uint64_t>(supply[1]) + 7u);
			}

			static std::uint64_t mix(std::uint64_t x)
			{
				// splitmix64's finish: every bit of x moves every bit out.
				x += 0x9e3779b97f4a7c15ull;
				x = (x ^ (x >> 30)) * 0xbf58476d1ce4e5b9ull;
				x = (x ^ (x >> 27)) * 0x94d049bb133111ebull;
				return x ^ (x >> 31);
			}

			int& at(int column, int row) { return grid[static_cast<std::size_t>((row - 1) * columns + (column - 1))]; }
			bool onBoard(int column, int row) const
			{
				return column >= 1 && row >= 1 && column <= columns && row <= rows
					&& (gaps.empty() || !gaps[static_cast<std::size_t>((row - 1) * columns + (column - 1))]);
			}
			bool empty(int column, int row) { return onBoard(column, row) && at(column, row) == 0; }
			// The cell that way (on a map with edges, along the edge drawn that way); 0, 0 for none.
			std::pair<int, int> thatWay(int column, int row, int across, int down) const
			{
				return cellThatWay(columns, rows, gaps.empty() ? nullptr : &gaps, edges.empty() ? nullptr : &edges, column, row, across, down);
			}

			static const Object::MoveSet* setOf(const PieceKind& object, std::size_t look)
			{
				const Object::MoveSet* any = nullptr;
				for (const Object::MoveSet& set : object.moveSets)
				{
					if (set.look && *set.look == look) { return &set; }
					if (!set.look && !any) { any = &set; }
				}
				return any;
			}
			const Object::MoveSet* setOf(const Piece& piece) const { return setOf(*piece.object, piece.look); }

			// Whether the side's pieces are put rather than moved.
			bool puts(int side) const
			{
				const PieceKind* kind = kinds[side];
				const Object::MoveSet* set = kind ? setOf(*kind, kind->look) : nullptr;
				return set && set->puts();
			}

			// Whether the side's pieces turn others (reversi): then a game
			// that stops is won by more pieces; else it is drawn.
			bool flanks(int side) const
			{
				const PieceKind* kind = kinds[side];
				const Object::MoveSet* set = kind ? setOf(*kind, kind->look) : nullptr;
				return set && !set->flanks.empty();
			}

			// How many more side 0 has than side 1 when neither can go on:
			// boxes claimed, or pieces.
			int lead() const
			{
				int total = 0;
				for (const Piece& piece : pieces)
				{
					if (!piece.alive) { continue; }
					if (!claims()) { total += piece.side == 0 ? 1 : piece.side == 1 ? -1 : 0; }
					else if (piece.owner == 0 || piece.object->ownedBy[0]) { ++total; }
					else if (piece.owner == 1 || piece.object->ownedBy[1]) { --total; }
				}
				return total;
			}

			// Whether the piece just put makes a line of a <line> rule, or a
			// chain of a <connects> rule.
			bool madeLine(const Move& move)
			{
				if (!move.put && goesToward() && arrived(pieces[move.piece].side)) { return true; }
				if (!move.put) { return false; }
				for (const ConnectRule& rule : connects)
				{
					if (kinds[move.side]->objClass == rule.objClass && joined(rule, move.side)) { return true; }
				}
				if (lines.empty()) { return false; }
				const auto [column, row] = move.cells.front();
				const auto ours = [&](int c, int r)
				{
					if (!onBoard(c, r) || at(c, r) == 0) { return false; }
					return pieces[static_cast<std::size_t>(at(c, r) - 1)].side == move.side;
				};
				for (const LineRule& rule : lines)
				{
					if (!rule.objClass.empty() && kinds[move.side]->objClass != rule.objClass) { continue; }
					for (const auto& [across, down] : lineWays(hex, rule.straight))
					{
						int length = 1;
						for (int c = column + across, r = row + down; ours(c, r); c += across, r += down) { ++length; }
						for (int c = column - across, r = row - down; ours(c, r); c -= across, r -= down) { ++length; }
						if (length >= rule.count) { return true; }
					}
				}
				return false;
			}

			// How many more pieces the side needs to put to reach each cell
			// from the edge `from`: the fewest free cells on a way there (the
			// cell's own counted), its own pieces free to go over, the other
			// side's in the way (cells x rows where there is no way).
			std::vector<int> reach(Edge from, int side)
			{
				const int none = columns * rows;
				std::vector<int> best(static_cast<std::size_t>(columns * rows), none);
				std::vector<std::pair<int, int>> open;       // as near as any left
				std::vector<std::pair<int, int>> further;    // a step on
				for (int row = 1; row <= rows; ++row)
				{
					for (int column = 1; column <= columns; ++column)
					{
						const int step = cost(column, row, side);
						if (!atEdge(from, column, row) || step < 0) { continue; }
						best[cell(column, row)] = step;
						(step == 0 ? open : further).push_back({ column, row });
					}
				}
				const std::span<const std::pair<int, int>> beside = besideCells(hex, true);
				while (!open.empty() || !further.empty())
				{
					if (open.empty()) { open.swap(further); }
					const auto [column, row] = open.back();
					open.pop_back();
					const int here = best[cell(column, row)];
					for (const auto& [across, down] : beside)
					{
						const int c = column + across;
						const int r = row + down;
						if (!onBoard(c, r)) { continue; }
						const int step = cost(c, r, side);
						if (step < 0) { continue; }
						int& there = best[cell(c, r)];
						if (here + step >= there) { continue; }
						there = here + step;
						(step == 0 ? open : further).push_back({ c, r });
					}
				}
				return best;
			}

			std::size_t cell(int column, int row) const { return static_cast<std::size_t>((row - 1) * columns + (column - 1)); }

			bool atEdge(Edge edge, int column, int row) const
			{
				switch (edge)
				{
				case Edge::Top: return row == 1;
				case Edge::Bottom: return row == rows;
				case Edge::Left: return column == 1;
				case Edge::Right: return column == columns;
				}
				return false;
			}

			// 0 for one of the side's own pieces, 1 for a free cell, -1 for
			// the other side's.
			int cost(int column, int row, int side)
			{
				const int there = at(column, row);
				if (there == 0) { return 1; }
				return pieces[static_cast<std::size_t>(there - 1)].side == side ? 0 : -1;
			}

			// Whether the side's chain of the rule is made.
			bool joined(const ConnectRule& rule, int side)
			{
				const std::vector<int> there = reach(rule.from, side);
				for (int row = 1; row <= rows; ++row)
				{
					for (int column = 1; column <= columns; ++column)
					{
						if (atEdge(rule.to, column, row) && there[cell(column, row)] == 0) { return true; }
					}
				}
				return false;
			}

			// How far each cell is from the edge `from` for the side, the
			// other side to move in between (two-distance): a free cell on
			// the edge is 1; a free cell further in is one more than the
			// second nearest cell beside it, since the other side would take
			// the nearest; a piece of the side's own is as near as the
			// nearest beside it, or 0 on the edge. The other side's pieces
			// are never reached (cells x rows).
			std::vector<int> twoDistance(Edge from, int side)
			{
				const int none = columns * rows;
				std::vector<int> far(static_cast<std::size_t>(columns * rows), none);
				const std::span<const std::pair<int, int>> beside = besideCells(hex, true);
				for (bool changed = true; changed;)
				{
					changed = false;
					for (int row = 1; row <= rows; ++row)
					{
						for (int column = 1; column <= columns; ++column)
						{
							const int step = cost(column, row, side);
							if (step < 0) { continue; }
							int nearest = none;
							int second = none;
							for (const auto& [across, down] : beside)
							{
								const int c = column + across;
								const int r = row + down;
								if (!onBoard(c, r) || cost(c, r, side) < 0) { continue; }
								const int there = far[cell(c, r)];
								if (there < nearest) { second = nearest; nearest = there; }
								else if (there < second) { second = there; }
							}
							const bool edge = atEdge(from, column, row);
							const int now = step == 0 ? (edge ? 0 : nearest)
								: edge ? 1
								: second < none ? second + 1 : none;
							if (now < far[cell(column, row)])
							{
								far[cell(column, row)] = now;
								changed = true;
							}
						}
					}
				}
				return far;
			}

			// How near the side is to its chain: the fewest moves it needs
			// with the other side answering (each free cell's two-distances
			// from both edges added, the least of them), and how many free
			// cells give that least: the more, the harder to stop.
			std::pair<int, int> potential(const ConnectRule& rule, int side)
			{
				const std::vector<int> there = twoDistance(rule.from, side);
				const std::vector<int> back = twoDistance(rule.to, side);
				int least = 2 * columns * rows;
				int ways = 0;
				for (int row = 1; row <= rows; ++row)
				{
					for (int column = 1; column <= columns; ++column)
					{
						if (cost(column, row, side) != 1) { continue; }
						const int both = there[cell(column, row)] + back[cell(column, row)];
						if (both < least) { least = both; ways = 0; }
						if (both == least) { ++ways; }
					}
				}
				return { least, ways };
			}

			// Steps from the middle of the board: pieces nearer it reach
			// either edge more easily.
			int fromMiddle(int column, int row) const
			{
				const int across = 2 * column - (columns + 1);
				const int down = 2 * row - (rows + 1);
				const int steps = hex ? (std::abs(across) + std::abs(down) + std::abs(across + down)) / 2 : std::abs(across) + std::abs(down);
				return steps / 2;
			}

			// Whether the side has filled where it is going: every piece of
			// it there, or every cell there taken (a piece the other side left
			// in it counting as its own) with one of its own among them.
			bool arrived(int side) const
			{
				if (side < 0 || goal[side].empty()) { return false; }
				bool all = true;
				for (const Piece& piece : pieces)
				{
					if (piece.alive && piece.side == side && goal[side][static_cast<std::size_t>((piece.row - 1) * columns + (piece.column - 1))] == 0) { all = false; break; }
				}
				if (all) { return true; }
				bool own = false;
				for (std::size_t cell = 0; cell < goal[side].size(); ++cell)
				{
					if (goal[side][cell] == 0) { continue; }
					if (grid[cell] == 0) { return false; }
					own = own || pieces[static_cast<std::size_t>(grid[cell] - 1)].side == side;
				}
				return own;
			}

			// Steps between two cells: on hexagons the six ways, on squares
			// the eight.
			int stepsBetween(int column, int row, std::pair<int, int> to) const
			{
				const int across = to.first - column;
				const int down = to.second - row;
				return hex ? (std::abs(across) + std::abs(down) + std::abs(across + down)) / 2 : std::max(std::abs(across), std::abs(down));
			}

			// How much nearer side 0's pieces are to where they are going
			// than side 1's, each counted from its side's furthest goal cell:
			// all the steps, and those of the hindmost piece alone (left
			// behind, it is shut in).
			std::pair<float, float> towardMeasures() const
			{
				float far[2]{};
				int hindmost[2]{};
				for (const Piece& piece : pieces)
				{
					if (!piece.alive || piece.side < 0 || goal[piece.side].empty()) { continue; }
					const int steps = stepsBetween(piece.column, piece.row, tip[piece.side]);
					far[piece.side] += static_cast<float>(steps);
					hindmost[piece.side] = std::max(hindmost[piece.side], steps);
				}
				return { far[1] - far[0], static_cast<float>(hindmost[1] - hindmost[0]) };
			}

			// How much nearer side 0 is to its chains than side 1 to theirs:
			// the moves each still needs, and the cells that give that few.
			std::pair<float, float> connectMeasures()
			{
				float chain = 0.0f;
				float ways = 0.0f;
				for (const ConnectRule& rule : connects)
				{
					for (int side = 0; side < 2; ++side)
					{
						if (!kinds[side] || kinds[side]->objClass != rule.objClass) { continue; }
						const auto [least, count] = potential(rule, side);
						chain += side == 0 ? -static_cast<float>(least) : static_cast<float>(least);
						ways += side == 0 ? static_cast<float>(count) : -static_cast<float>(count);
					}
				}
				return { chain, ways };
			}

			// How much nearer the middle side 0's pieces are than side 1's.
			float middleMeasure() const
			{
				float total = 0.0f;
				for (const Piece& piece : pieces)
				{
					if (!piece.alive || piece.side < 0) { continue; }
					const float middle = static_cast<float>(fromMiddle(piece.column, piece.row));
					total += piece.side == 0 ? -middle : middle;
				}
				return total;
			}

			// How many more of the board's four corner cells side 0 holds than side 1.
			float cornersMeasure() const
			{
				float total = 0.0f;
				for (const Piece& piece : pieces)
				{
					if (!piece.alive || piece.side < 0) { continue; }
					if ((piece.column == 1 || piece.column == columns) && (piece.row == 1 || piece.row == rows)) { total += piece.side == 0 ? 1.0f : -1.0f; }
				}
				return total;
			}

			// How near each side is to a line: every run of cells as long as
			// a line with pieces of one side only, the more the better.
			float lineScore()
			{
				float total = 0.0f;
				for (const LineRule& rule : lines)
				{
					const std::span<const std::pair<int, int>> ways = lineWays(hex, rule.straight);
					for (int row = 1; row <= rows; ++row)
					{
						for (int column = 1; column <= columns; ++column)
						{
							for (const auto& [across, down] : ways)
							{
								const int way[2]{ across, down };
								const int endColumn = column + way[0] * (rule.count - 1);
								const int endRow = row + way[1] * (rule.count - 1);
								if (!onBoard(endColumn, endRow)) { continue; }
								int counts[2]{ 0, 0 };
								for (int i = 0; i < rule.count; ++i)
								{
									const int there = at(column + way[0] * i, row + way[1] * i);
									if (there == 0) { continue; }
									const int side = pieces[static_cast<std::size_t>(there - 1)].side;
									if (side >= 0) { ++counts[side]; }
								}
								if (counts[1] == 0 && counts[0] > 0) { total += static_cast<float>(counts[0] * counts[0]); }
								if (counts[0] == 0 && counts[1] > 0) { total -= static_cast<float>(counts[1] * counts[1]); }
							}
						}
					}
				}
				return total;
			}

			// Every put the side can make: a free cell (or one holding what
			// it goes <on>), and the lines it traps; the first of the side's
			// pieces that fits each cell.
			void putMoves(int side, std::vector<Move>& out, std::size_t enough = std::numeric_limits<std::size_t>::max())
			{
				std::vector<const PieceKind*> each = allKinds[side];
				if (each.empty()) { each.push_back(kinds[side]); }
				std::vector<std::size_t> line;
				for (int row = 1; row <= rows; ++row)
				{
					for (int column = 1; column <= columns; ++column)
					{
						for (const PieceKind* kind : each)
						{
							const Object::MoveSet* set = kind->ownSet;
							if (!set) { continue; }
							const int there = at(column, row);
							int under = -1;
							if (!set->on.empty())
							{
								if (there == 0) { continue; }
								const Piece& piece = pieces[static_cast<std::size_t>(there - 1)];
								if (!kind->goesOn[piece.object->index]) { continue; }
								under = there - 1;
							}
							else if (there != 0) { continue; }
							// Falling: onto the floor or a piece only.
							if (set->fall && row < rows && at(column, row + 1) == 0) { continue; }
							Move put;
							put.put = true;
							put.side = side;
							put.kind = kind;
							put.under = under;
							put.piece = pieces.size();
							put.cells.push_back({ column, row });
							put.look = kind->look;
							if (set->flanks.empty())
							{
								out.push_back(std::move(put));
								if (out.size() >= enough) { return; }
								break;
							}
							for (const Object::Flank& flank : set->flanks)
							{
								for (int dy = -1; dy <= 1; ++dy)
								{
									for (int dx = -1; dx <= 1; ++dx)
									{
										if ((dx == 0 && dy == 0) || (flank.straight && dx != 0 && dy != 0)) { continue; }
										line.clear();
										for (int c = column + dx, r = row + dy; onBoard(c, r); c += dx, r += dy)
										{
											const int other = at(c, r);
											if (other == 0) { break; }
											const Piece& piece = pieces[static_cast<std::size_t>(other - 1)];
											if (piece.side != side && piece.object->objClass == flank.objClass)
											{
												line.push_back(static_cast<std::size_t>(other - 1));
												continue;
											}
											if (piece.side == side)
											{
												for (const std::size_t one : line)
												{
													if (std::find(put.turned.begin(), put.turned.end(), one) == put.turned.end()) { put.turned.push_back(one); }
												}
											}
											break;
										}
									}
								}
							}
							if (!put.turned.empty())
							{
								out.push_back(std::move(put));
								if (out.size() >= enough) { return; }
								break;
							}
						}
					}
				}
			}

			// The runs of jumps from where the piece is now, each to its end:
			// a piece taken is off the board at once, as the game despawns it
			// at once, and a promotion ends the run.
			// Every cell a run of leaps takes the piece to, never the same
			// cell twice: each a move ending with its last cell again, where
			// the picker places it to stop.
			void leaps(std::size_t index, const Move& so, std::vector<Move>& out)
			{
				const Object::MoveSet* set = setOf(pieces[index]);
				if (!set || std::none_of(set->moves.begin(), set->moves.end(), [](const Object::PieceMove& move) { return move.leap; })) { return; }
				std::vector<std::pair<int, int>> seen{ so.cells.front() };
				std::vector<Move> open{ so };
				const int startColumn = pieces[index].column;
				const int startRow = pieces[index].row;
				at(startColumn, startRow) = 0;
				for (std::size_t next = 0; next < open.size(); ++next)
				{
					const auto [column, row] = open[next].cells.back();
					for (const Object::PieceMove& move : set->moves)
					{
						if (!move.leap) { continue; }
						const auto [overColumn, overRow] = thatWay(column, row, move.x, move.y);
						if (overColumn == 0 || at(overColumn, overRow) == 0) { continue; }
						const auto [toColumn, toRow] = thatWay(overColumn, overRow, move.x, move.y);
						if (toColumn == 0 || !empty(toColumn, toRow)) { continue; }
						if (std::find(seen.begin(), seen.end(), std::pair<int, int>{ toColumn, toRow }) != seen.end()) { continue; }
						seen.emplace_back(toColumn, toRow);
						Move on = open[next];
						on.cells.push_back({ toColumn, toRow });
						open.push_back(on);
						Move stop = std::move(on);
						stop.cells.push_back({ toColumn, toRow });
						out.push_back(std::move(stop));
					}
				}
				at(startColumn, startRow) = static_cast<int>(index) + 1;
			}

			void jumps(std::size_t index, Move so, std::vector<Move>& out)
			{
				const Piece& piece = pieces[index];
				const Object::MoveSet* set = setOf(piece);
				bool any = false;
				if (set)
				{
					for (const Object::PieceMove& move : set->moves)
					{
						if (!move.jump) { continue; }
						const auto [overColumn, overRow] = thatWay(piece.column, piece.row, move.x, move.y);
						if (overColumn == 0) { continue; }
						const auto [toColumn, toRow] = thatWay(overColumn, overRow, move.x, move.y);
						if (toColumn == 0 || !empty(toColumn, toRow)) { continue; }
						const int over = at(overColumn, overRow);
						if (over == 0 || pieces[static_cast<std::size_t>(over - 1)].object->objClass != move.objClass) { continue; }
						any = true;

						// Made on the board, gone on with, then taken back.
						const std::size_t taken = static_cast<std::size_t>(over - 1);
						const Piece before = piece;
						pieces[taken].alive = false;
						at(overColumn, overRow) = 0;
						at(before.column, before.row) = 0;
						pieces[index].column = toColumn;
						pieces[index].row = toRow;
						at(toColumn, toRow) = static_cast<int>(index) + 1;

						Move next = so;
						next.cells.push_back({ toColumn, toRow });
						next.taken.push_back(taken);
						bool promoted = false;
						if (set->promoteLook && toRow == set->promoteRow && pieces[index].look != *set->promoteLook)
						{
							pieces[index].look = *set->promoteLook;
							promoted = true;
						}
						next.look = pieces[index].look;
						if (promoted) { out.push_back(next); }
						else { jumps(index, next, out); }

						at(toColumn, toRow) = 0;
						pieces[index] = before;
						at(before.column, before.row) = static_cast<int>(index) + 1;
						pieces[taken].alive = true;
						at(overColumn, overRow) = static_cast<int>(taken) + 1;
					}
				}
				if (!any && !so.taken.empty()) { out.push_back(std::move(so)); }
			}

			// Every move the side can make, by the rules its pieces have.
			// Whether the side has any move at all: for a put, the first
			// one found is enough.
			bool canMove(int side)
			{
				if (!puts(side)) { return !moves(side).empty(); }
				std::vector<Move> one;
				putMoves(side, one, 1);
				return !one.empty();
			}

			// A put into any free cell, while the side has a supply to put.
			std::vector<Move> supplyMoves(int side)
			{
				std::vector<Move> putting;
				for (int row = 1; row <= rows; ++row)
				{
					for (int column = 1; column <= columns; ++column)
					{
						if (!empty(column, row)) { continue; }
						Move put;
						put.put = true;
						put.side = side;
						put.kind = kinds[side];
						put.look = kinds[side]->look;
						put.cells.push_back({ column, row });
						putting.push_back(std::move(put));
					}
				}
				return putting;
			}

			// <fly>: while few enough of its class are left, to every empty
			// cell not one step away (the steps give those).
			void flights(std::size_t index, const Move& start, const Object::PieceMove& move, std::vector<Move>& out)
			{
				const Piece& piece = pieces[index];
				if (move.flyAtMost > 0)
				{
					int count = 0;
					for (const Piece& other : pieces)
					{
						if (other.alive && other.side == piece.side && other.object->objClass == piece.object->objClass) { ++count; }
					}
					if (count > move.flyAtMost) { return; }
				}
				const Object::MoveSet* set = setOf(piece);
				for (int row = 1; row <= rows; ++row)
				{
					for (int column = 1; column <= columns; ++column)
					{
						if (!empty(column, row)) { continue; }
						bool stepped = false;
						for (const Object::PieceMove& step : set->moves)
						{
							if (step.fly || step.jump || step.leap || step.slide) { continue; }
							stepped = stepped || thatWay(piece.column, piece.row, step.x, step.y) == std::pair<int, int>{ column, row };
						}
						if (stepped) { continue; }
						Move flight = start;
						flight.cells.push_back({ column, row });
						out.push_back(std::move(flight));
					}
				}
			}

			// Whether the side's pieces make a line of a <take /> rule through
			// that cell.
			bool takeLineThrough(int side, int column, int row)
			{
				const auto ours = [&](std::pair<int, int> cell)
				{
					if (cell.first == 0 || at(cell.first, cell.second) == 0) { return false; }
					const Piece& piece = pieces[static_cast<std::size_t>(at(cell.first, cell.second) - 1)];
					return piece.alive && piece.side == side;
				};
				for (const LineRule& rule : takeLines)
				{
					if (!rule.objClass.empty() && (!kinds[side] || kinds[side]->objClass != rule.objClass)) { continue; }
					for (const auto& [across, down] : lineWays(hex, rule.straight))
					{
						int length = 1;
						for (auto cell = thatWay(column, row, across, down); ours(cell); cell = thatWay(cell.first, cell.second, across, down)) { ++length; }
						for (auto cell = thatWay(column, row, -across, -down); ours(cell); cell = thatWay(cell.first, cell.second, -across, -down)) { ++length; }
						if (length >= rule.count) { return true; }
					}
				}
				return false;
			}

			// Each move that makes a line of a <take /> rule, once for every
			// piece of the other side it could take.
			void addTakes(int side, std::vector<Move>& moves)
			{
				if (takeLines.empty()) { return; }
				// The other side's pieces that may be taken: with <spare />,
				// those in a line only when every one of them is.
				std::vector<bool> takeable(pieces.size(), false);
				bool anyOutside = false;
				for (std::size_t i = 0; i < pieces.size(); ++i)
				{
					if (!pieces[i].alive || pieces[i].side != 1 - side) { continue; }
					takeable[i] = !spare || !takeLineThrough(1 - side, pieces[i].column, pieces[i].row);
					anyOutside = anyOutside || takeable[i];
				}
				if (!anyOutside)
				{
					for (std::size_t i = 0; i < pieces.size(); ++i) { takeable[i] = pieces[i].alive && pieces[i].side == 1 - side; }
				}
				std::vector<Move> all;
				all.reserve(moves.size());
				for (Move& move : moves)
				{
					const Undo undo = make(move);
					const auto [column, row] = move.put ? move.cells.front() : move.cells.back();
					const bool line = takeLineThrough(side, column, row);
					unmake(move, undo);
					if (!line)
					{
						all.push_back(std::move(move));
						continue;
					}
					bool any = false;
					for (std::size_t i = 0; i < pieces.size(); ++i)
					{
						if (!takeable[i]) { continue; }
						Move take = move;
						take.removed = static_cast<int>(i);
						take.cells.push_back({ pieces[i].column, pieces[i].row });
						all.push_back(std::move(take));
						any = true;
					}
					if (!any) { all.push_back(std::move(move)); }
				}
				moves = std::move(all);
			}

			std::vector<Move> moves(int side)
			{
				if (supply[side] > 0 && kinds[side])
				{
					std::vector<Move> putting = supplyMoves(side);
					addTakes(side, putting);
					return putting;
				}
				if (puts(side))
				{
					std::vector<Move> putting;
					putMoves(side, putting);
					return putting;
				}
				std::vector<Move> jumping;
				std::vector<Move> taking;
				std::vector<Move> stepping;
				bool forced = false;
				for (std::size_t i = 0; i < pieces.size(); ++i)
				{
					const Piece& piece = pieces[i];
					if (!piece.alive || piece.side != side) { continue; }
					const Object::MoveSet* set = setOf(piece);
					if (!set) { continue; }
					forced = forced || set->forced;
					Move start;
					start.piece = i;
					start.cells.push_back({ piece.column, piece.row });
					start.look = piece.look;
					jumps(i, start, jumping);
					leaps(i, start, taking);
					for (const Object::PieceMove& move : set->moves)
					{
						if (move.fly)
						{
							flights(i, start, move, stepping);
							continue;
						}
						if (move.jump || move.leap) { continue; }
						// A step, or a slide a cell at a time, to each empty
						// cell, and onto a piece it may take where it stops
						// (taking first, so the search looks at those first).
						for (auto [column, row] = thatWay(piece.column, piece.row, move.x, move.y); column != 0; std::tie(column, row) = thatWay(column, row, move.x, move.y))
						{
							const int there = at(column, row);
							const bool takes = there != 0 && !move.objClass.empty() && pieces[static_cast<std::size_t>(there - 1)].object->objClass == move.objClass.str();
							if (there != 0 && !takes) { break; }
							Move step = start;
							step.cells.push_back({ column, row });
							if (set->promoteLook && row == set->promoteRow) { step.look = *set->promoteLook; }
							if (takes)
							{
								step.taken.push_back(static_cast<std::size_t>(there - 1));
								taking.push_back(std::move(step));
								break;
							}
							stepping.push_back(std::move(step));
							if (!move.slide) { break; }
						}
					}
				}
				if (forced && !jumping.empty()) { return jumping; }
				jumping.insert(jumping.end(), taking.begin(), taking.end());
				jumping.insert(jumping.end(), stepping.begin(), stepping.end());
				addTakes(side, jumping);
				return jumping;
			}

			struct Undo
			{
				Piece before;
				Few<Piece, 2> taken;
				std::vector<std::size_t> closed;   // pieces a put <close>d
				bool supplied{ false };            // a put from the side's supply
			};

			// Walled in: no place left beside it that a piece goes <on>.
			bool walled(int column, int row)
			{
				const int around[4][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } };
				for (const auto& side : around)
				{
					const int c = column + side[0];
					const int r = row + side[1];
					if (!onBoard(c, r) || at(c, r) == 0) { return false; }
					const Piece& piece = pieces[static_cast<std::size_t>(at(c, r) - 1)];
					if (piece.object->isPlace) { return false; }
				}
				return true;
			}

			// Whether a put would close something: a piece of what its side
			// closes beside it, walled in but for this cell.
			bool closes(const Move& move)
			{
				if (!move.put || closeClass[move.side].empty()) { return false; }
				const int column = move.cells.front().first;
				const int row = move.cells.front().second;
				const int around[4][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } };
				for (const auto& way : around)
				{
					const int c = column + way[0];
					const int r = row + way[1];
					if (!onBoard(c, r) || at(c, r) == 0) { continue; }
					const Piece& box = pieces[static_cast<std::size_t>(at(c, r) - 1)];
					if (box.owner >= 0 || !box.alive || !box.object->closedBy[move.side]) { continue; }
					int open = 0;
					for (const auto& side : around)
					{
						const int bc = c + side[0];
						const int br = r + side[1];
						if (!onBoard(bc, br) || at(bc, br) == 0) { open = 2; break; }
						if (pieces[static_cast<std::size_t>(at(bc, br) - 1)].object->isPlace) { ++open; }
					}
					// Only the place this put goes on is still open.
					if (open == 1 && move.under >= 0) { return true; }
				}
				return false;
			}

			// A put that touches nothing yet: every piece of what its side
			// closes beside it has all its other places still free (a line
			// on an empty stretch of Dots and Boxes). Such moves are all
			// about as good as one another, so one of them stands for all.
			bool quiet(const Move& move)
			{
				if (!move.put || closeClass[move.side].empty()) { return false; }
				const int column = move.cells.front().first;
				const int row = move.cells.front().second;
				const int around[4][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } };
				for (const auto& way : around)
				{
					const int c = column + way[0];
					const int r = row + way[1];
					if (!onBoard(c, r) || at(c, r) == 0) { continue; }
					const Piece& box = pieces[static_cast<std::size_t>(at(c, r) - 1)];
					if (!box.alive || !box.object->closedBy[move.side]) { continue; }
					for (const auto& side : around)
					{
						const int bc = c + side[0];
						const int br = r + side[1];
						if (bc == column && br == row) { continue; }
						if (!onBoard(bc, br) || at(bc, br) == 0) { continue; }
						if (!pieces[static_cast<std::size_t>(at(bc, br) - 1)].object->isPlace) { return false; }
					}
				}
				return true;
			}

			Undo make(const Move& move)
			{
				Undo undo = place(move);
				if (move.removed >= 0)
				{
					Piece& gone = pieces[static_cast<std::size_t>(move.removed)];
					gone.alive = false;
					at(gone.column, gone.row) = 0;
				}
				if (move.put && supply[move.side] > 0)
				{
					--supply[move.side];
					undo.supplied = true;
				}
				return undo;
			}

			void unmake(const Move& move, const Undo& undo)
			{
				if (undo.supplied) { ++supply[move.side]; }
				unplace(move, undo);
				if (move.removed >= 0)
				{
					Piece& gone = pieces[static_cast<std::size_t>(move.removed)];
					gone.alive = true;
					at(gone.column, gone.row) = move.removed + 1;
				}
			}

			Undo place(const Move& move)
			{
				Undo undo;
				if (move.put)
				{
					const int side = move.side;
					for (const std::size_t each : move.turned)
					{
						undo.taken.push_back(pieces[each]);
						pieces[each].object = kinds[side];
						pieces[each].look = kinds[side]->look;
						pieces[each].side = side;
					}
					if (move.under >= 0) { pieces[static_cast<std::size_t>(move.under)].alive = false; }
					Piece made;
					made.object = move.kind ? move.kind : kinds[side];
					made.column = move.cells.front().first;
					made.row = move.cells.front().second;
					made.look = move.look;
					made.side = side;
					pieces.push_back(made);
					at(made.column, made.row) = static_cast<int>(pieces.size());
					// What it walls in beside it is the side's.
					if (!closeClass[side].empty())
					{
						const int around[4][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } };
						for (const auto& way : around)
						{
							const int c = made.column + way[0];
							const int r = made.row + way[1];
							if (!onBoard(c, r) || at(c, r) == 0) { continue; }
							const std::size_t box = static_cast<std::size_t>(at(c, r) - 1);
							if (pieces[box].owner >= 0 || !pieces[box].alive || !pieces[box].object->closedBy[side] || !walled(c, r)) { continue; }
							pieces[box].owner = side;
							undo.closed.push_back(box);
						}
					}
					return undo;
				}
				Piece& piece = pieces[move.piece];
				undo.before = piece;
				at(piece.column, piece.row) = 0;
				for (const std::size_t taken : move.taken)
				{
					undo.taken.push_back(pieces[taken]);
					pieces[taken].alive = false;
					at(pieces[taken].column, pieces[taken].row) = 0;
				}
				// Where it lands: the last cell, or before the one it takes.
				const auto& lands = move.cells[move.cells.size() - (move.removed >= 0 ? 2 : 1)];
				piece.column = lands.first;
				piece.row = lands.second;
				piece.look = move.look;
				at(piece.column, piece.row) = static_cast<int>(move.piece) + 1;
				return undo;
			}

			void unplace(const Move& move, const Undo& undo)
			{
				if (move.put)
				{
					for (const std::size_t box : undo.closed) { pieces[box].owner = -1; }
					at(move.cells.front().first, move.cells.front().second) = 0;
					pieces.pop_back();
					if (move.under >= 0)
					{
						pieces[static_cast<std::size_t>(move.under)].alive = true;
						at(move.cells.front().first, move.cells.front().second) = move.under + 1;
					}
					for (std::size_t i = 0; i < move.turned.size(); ++i) { pieces[move.turned[i]] = undo.taken[i]; }
					return;
				}
				Piece& piece = pieces[move.piece];
				at(piece.column, piece.row) = 0;
				piece = undo.before;
				at(piece.column, piece.row) = static_cast<int>(move.piece) + 1;
				for (std::size_t i = 0; i < move.taken.size(); ++i)
				{
					pieces[move.taken[i]] = undo.taken[i];
					at(undo.taken[i].column, undo.taken[i].row) = static_cast<int>(move.taken[i]) + 1;
				}
			}
		};

		struct Search
		{
			Board& board;
			const CmdThink& think;
			const std::atomic<bool>& stop;
			const Lookahead how;
			unsigned long long looked{ 0 };   // boards

			// Boards already worked out, by their key, whose turn and how
			// deep: the same lines drawn in another order are not looked at
			// again. What was found may be only a bound (the search of it
			// stopped early at alpha or beta).
			struct Known
			{
				float value{};
				enum class Bound { exact, atMost, atLeast } bound{ Bound::exact };
			};
			std::unordered_map<std::uint64_t, Known> known;

			float worthOf(const Piece& piece) const
			{
				const std::string& look = piece.look < piece.object->lookNames.size() ? piece.object->lookNames[piece.look] : std::string();
				for (const auto& [name, worth] : think.worths)
				{
					if (name == look) { return worth; }
				}
				return 1.0f;
			}

			// What the computer values (its <strategy>, or what the board
			// suggests): each measure of the board times its weight, added.
			std::array<float, kMeasures> weights{};

			float weight(Measure measure) const { return weights[static_cast<std::size_t>(measure)]; }

			float score()
			{
				float total = 0.0f;
				if (weight(Measure::chain) != 0.0f || weight(Measure::ways) != 0.0f)
				{
					const auto [chain, ways] = board.connectMeasures();
					total += weight(Measure::chain) * chain + weight(Measure::ways) * ways;
				}
				if (weight(Measure::middle) != 0.0f) { total += weight(Measure::middle) * board.middleMeasure(); }
				if (weight(Measure::corners) != 0.0f) { total += weight(Measure::corners) * board.cornersMeasure(); }
				if (weight(Measure::toward) != 0.0f || weight(Measure::hindmost) != 0.0f)
				{
					const auto [toward, hindmost] = board.towardMeasures();
					total += weight(Measure::toward) * toward + weight(Measure::hindmost) * hindmost;
				}
				if (weight(Measure::lines) != 0.0f) { total += weight(Measure::lines) * board.lineScore(); }
				if (weight(Measure::mobility) != 0.0f)
				{
					total += weight(Measure::mobility) * static_cast<float>(static_cast<int>(board.moves(0).size()) - static_cast<int>(board.moves(1).size()));
				}
				for (const Piece& piece : board.pieces)
				{
					if (!piece.alive) { continue; }
					// What each side has claimed.
					if (weight(Measure::claims) != 0.0f)
					{
						if (piece.owner == 0 || piece.object->ownedBy[0]) { total += weight(Measure::claims); }
						else if (piece.owner == 1 || piece.object->ownedBy[1]) { total -= weight(Measure::claims); }
					}
					if (weight(Measure::pieces) != 0.0f && piece.side >= 0)
					{
						total += weight(Measure::pieces) * (piece.side == 0 ? worthOf(piece) : -worthOf(piece));
					}
				}
				return total;
			}

			// With no <strategy>: what the board suggests, one measure (and
			// its helpers) by what the game's checks and moves say it is
			// about.
			void suggestWeights()
			{
				const auto set = [&](Measure measure, float weight) { weights[static_cast<std::size_t>(measure)] = weight; };
				if (!board.connects.empty())
				{
					set(Measure::chain, 100.0f);
					set(Measure::ways, 1.0f);
					set(Measure::middle, 2.0f);
				}
				else if (board.goesToward())
				{
					set(Measure::toward, 1.0f);
					set(Measure::hindmost, 6.0f);
				}
				else if (!board.lines.empty()) { set(Measure::lines, 1.0f); }
				else if (board.claims()) { set(Measure::claims, 1.0f); }
				else { set(Measure::pieces, 1.0f); }
			}

			// Past the last move looked at, in a game of claims: what is there
			// to close is closed first (closing keeps the turn), so a box left
			// ready for the other side is not counted as safe. It may stop
			// closing (as good as it stands). One closing never spoils
			// another, so they are made in the order found: every order
			// would come to the same boxes.
			float settled(int side, float now, float alpha, float beta)
			{
				const std::vector<Move> moves = board.moves(side);
				const auto closing = std::find_if(moves.begin(), moves.end(), [&](const Move& move) { return board.closes(move); });
				if (closing == moves.end()) { return now; }
				const Board::Undo undo = board.make(*closing);
				const float got = value(side, 0, std::max(alpha, now), beta);
				board.unmake(*closing, undo);
				return std::max(now, got);
			}

			// How good it is for `side` to move now, `depth` moves left to
			// look at (negamax with alpha-beta). A side with no move has lost;
			// sooner is worse, so it plays for the quickest win.
			float value(int side, int depth, float alpha, float beta)
			{
				// Its turn is over or the game was put back: nothing is wanted.
				if (stop.load(std::memory_order_relaxed)) { return 0.0f; }
				++looked;
				const bool cuts = how == Lookahead::AlphaBeta;
				if (!cuts)
				{
					alpha = -std::numeric_limits<float>::infinity();
					beta = std::numeric_limits<float>::infinity();
				}
				const float now = side == 0 ? score() : -score();
				// The last of the moves looked at: only whether the game is
				// over is wanted, not every move there is.
				const bool any = depth > 0 || board.canMove(side);
				const std::vector<Move> moves = depth > 0 ? board.moves(side) : std::vector<Move>{};
				if (depth <= 0 && any) { return board.claims() ? settled(side, now, alpha, beta) : now; }
				if (moves.empty() && board.puts(side))
				{
					// No put: it passes; neither can: the game is over, won
					// by the side with more (sooner is better), or, when
					// pieces put turn nothing, drawn (a full board).
					if (!board.canMove(1 - side))
					{
						if (!board.flanks(side) && !board.claims()) { return 0.0f; }
						const float more = static_cast<float>(side == 0 ? board.lead() : -board.lead());
						const float sooner = static_cast<float>(depth);
						return more > 0.0f ? decided + sooner + more : more < 0.0f ? -decided - sooner + more : 0.0f;
					}
					if (depth <= 0) { return now; }
					return -value(1 - side, depth - 1, -beta, -alpha);
				}
				if (moves.empty()) { return -(decided + static_cast<float>(depth)); }
				if (depth <= 0) { return now; }

				const std::uint64_t key = board.key() ^ Board::mix(static_cast<std::uint64_t>(side) * std::uint64_t{ 1000003 } + static_cast<std::uint64_t>(depth));
				if (const auto found = known.find(key); cuts && found != known.end())
				{
					const Known& seen = found->second;
					if (seen.bound == Known::Bound::exact) { return seen.value; }
					if (seen.bound == Known::Bound::atLeast) { alpha = std::max(alpha, seen.value); }
					else { beta = std::min(beta, seen.value); }
					if (alpha >= beta) { return seen.value; }
				}
				const float from = alpha;

				// Moves that close something first: they are most often the
				// best, and a good move found early cuts the rest short.
				std::vector<const Move*> order;
				order.reserve(moves.size());
				bool quietSeen = false;
				for (const Move& move : moves)
				{
					// One quiet move stands for them all.
					if (board.claims() && board.quiet(move))
					{
						if (quietSeen) { continue; }
						quietSeen = true;
					}
					order.push_back(&move);
				}
				// (Not worth it just above the last step, where every move is
				// only scored.)
				if (board.claims() && depth >= 2)
				{
					std::stable_partition(order.begin(), order.end(), [&](const Move* move) { return board.closes(*move); });
				}

				for (const Move* move : order)
				{
					const Board::Undo undo = board.make(*move);
					// Something closed: the same side goes again.
					const float got = board.madeLine(*move) ? decided + static_cast<float>(depth)
						: !undo.closed.empty() ? value(side, depth - 1, alpha, beta)
						: -value(1 - side, depth - 1, -beta, -alpha);
					board.unmake(*move, undo);
					alpha = std::max(alpha, got);
					if (alpha >= beta) { break; }
				}
				if (cuts && !stop.load(std::memory_order_relaxed))
				{
					known[key] = { alpha, alpha <= from ? Known::Bound::atMost : alpha >= beta ? Known::Bound::atLeast : Known::Bound::exact };
				}
				return alpha;
			}

			// Who wins when, with `side` to move, each moves by chance to the
			// end: 1 for the computer's side, 0 for the other, a half for
			// neither. The board is then as it was.
			float playedOut(int side, RandomNumbers& numbers)
			{
				std::vector<std::pair<Move, Board::Undo>> made;
				const auto winner = [](float more) { return more > 0.0f ? 1.0f : more < 0.0f ? 0.0f : 0.5f; };
				const auto result = [&]()
				{
					for (int i = 0; i < longestPlayout; ++i)
					{
						if (stop.load(std::memory_order_relaxed)) { return 0.5f; }
						++looked;
						std::vector<Move> moves = board.moves(side);
						if (moves.empty())
						{
							if (!board.puts(side)) { return winner(side == 0 ? -1.0f : 1.0f); }
							if (!board.canMove(1 - side)) { return board.flanks(side) || board.claims() ? winner(static_cast<float>(board.lead())) : 0.5f; }
							side = 1 - side;
							continue;
						}
						const std::size_t pick = std::min(moves.size() - 1, static_cast<std::size_t>(numbers.between(0.0f, static_cast<float>(moves.size()))));
						Board::Undo undo = board.make(moves[pick]);
						const bool won = board.madeLine(moves[pick]);
						const bool again = !undo.closed.empty();
						made.emplace_back(std::move(moves[pick]), std::move(undo));
						if (won) { return winner(side == 0 ? 1.0f : -1.0f); }
						if (!again) { side = 1 - side; }
					}
					return winner(score());
				}();
				for (; !made.empty(); made.pop_back()) { board.unmake(made.back().first, made.back().second); }
				return result;
			}
		};
	}

	std::optional<Lookahead> givenLookahead() noexcept { return lookaheadGiven.load(); }
	void giveLookahead(std::optional<Lookahead> how) noexcept { lookaheadGiven = how; }

	// A search: the table it is made on, what it is asked, and, once it is
	// done, the best moves. `stop` tells it to give up (its turn is over).
	struct ThinkJob
	{
		Board board;
		CmdThink think;
		int pickerRow{};
		std::atomic<bool> stop{ false };
		std::atomic<bool> done{ false };
		unsigned long long looked{ 0 };
		Computer computer;
		RandomNumbers numbers;   // the playouts' own, so that the search may run beside the game
		std::vector<std::vector<std::pair<int, int>>> best;
		std::vector<std::vector<std::pair<int, int>>> second;
	};

	// The table of the board as it is now, and the search to be made on it.
	std::shared_ptr<ThinkJob> Thinker::start(Game& game, const CmdThink& think, const Object& picker)
	{
		auto made = std::make_shared<ThinkJob>();
		made->think = think;
		made->computer = playing;
		made->pickerRow = whole(game.place(picker).row);
		if (playing.lookahead == Lookahead::Playouts) { made->numbers.start(static_cast<unsigned int>(randomBetween(0.0f, 1.0e6f))); }
		// Pieces along a route (a race with dice): the best move of the
		// turn's dice; with none to make, the button where the picker is
		// (it rolls, or passes).
		if (std::vector<std::pair<int, int>> route; game.cellMaps().routePlan(think.objClass, playing, route))
		{
			if (route.empty()) { route.emplace_back(whole(game.place(picker).column), whole(game.place(picker).row)); }
			made->best.push_back(std::move(route));
			made->done = true;
			return made;
		}
		Board& board = made->board;
		board.parts = &game.parts();
		// The board: the map of cells its pieces are on (the first piece of
		// its class with moves), and everything on that map.
		const Object* first = nullptr;
		for (const Object& object : game.getCurrentObjects())
		{
			if (object.objClass == think.objClass && !game.pieceMoves(object).sets.empty() && object.onCells && game.isShown(object)) { first = &object; break; }
		}
		// None on the board yet (pieces put): the one a put copies.
		if (!first) { first = game.cellMaps().putTemplate(think.objClass); }
		if (!first || game.pieceMoves(*first).sets.empty())
		{
			made->done = true;
			return made;
		}

		board.columns = game.mapOf(*first).columns;
		board.rows = game.mapOf(*first).rows;
		board.hex = game.mapOf(*first).hex;
		if (game.mapOf(*first).gaps) { board.gaps = *game.mapOf(*first).gaps; }
		if (game.mapOf(*first).edges) { board.edges = *game.mapOf(*first).edges; }
		board.grid.assign(static_cast<std::size_t>(board.columns * board.rows), 0);
		// The other side: what its pieces' jumps take.
		Name other;
		for (const Object::MoveSet& set : game.pieceMoves(*first).sets)
		{
			for (const Object::PieceMove& move : set.moves)
			{
				if (move.jump && other.empty()) { other = move.objClass; }
			}
			for (const Object::Flank& flank : set.flanks)
			{
				if (other.empty()) { other = flank.objClass; }
			}
		}
		// Neither: any other class of pieces with moves on the map.
		for (std::size_t i = 0; i < game.getCurrentObjects().size() && other.empty(); ++i)
		{
			const Object& object = game.getCurrentObjects()[i];
			if (object.onCells && game.mapOf(object).name == game.mapOf(*first).name && !game.pieceMoves(object).sets.empty() && object.objClass != think.objClass) { other = object.objClass; }
		}
		board.kinds[0] = board.kindOf(game.cellMaps().putTemplate(think.objClass));
		board.kinds[1] = other.empty() ? nullptr : board.kindOf(game.cellMaps().putTemplate(other));
		// <supply>: what each side has still to put before it moves.
		for (int side = 0; side < 2; ++side)
		{
			if (const Object* supplier = game.cellMaps().supplierOf(side == 0 ? think.objClass : other)) { board.supply[side] = whole(game.turnsOf(*supplier).supply); }
		}
		for (int side = 0; side < 2; ++side)
		{
			if (side == 1 && other.empty()) { break; }
			for (const Object* each : game.cellMaps().putTemplates(side == 0 ? think.objClass : other))
			{
				const PieceKind* kind = board.kindOf(each);
				board.allKinds[side].push_back(kind);
				if (const Object::MoveSet* set = Board::setOf(*kind, kind->look))
				{
					board.places.insert(board.places.end(), set->on.begin(), set->on.end());
					// What a side's put closes, and the class of what claims it.
					if (!set->closeClass.empty() && board.closeClass[side].empty())
					{
						board.closeClass[side] = set->closeClass;
						const Name owned = game.fullName(set->closeObject);
						for (const Object& object : game.getCurrentObjects())
						{
							if (object.named(owned)) { board.ownClass[side] = object.objClass; break; }
						}
					}
				}
			}
		}
		// The map's checks, as its pieces written carry them (a copy may not).
		const Object* written = game.cellMaps().putTemplate(think.objClass);
		if (!written) { written = first; }
		for (const Object::CellCheck& check : game.cellPart(*written).checks)
		{
			if (check.kind == "line") { (check.take ? board.takeLines : board.lines).push_back({ check.objClass, check.count, check.straight }); }
			if (check.kind == "line" && check.take && check.spare) { board.spare = true; }
			if (check.kind == "connects" && !check.joinsSoMany()) { board.connects.push_back({ check.objClass, check.from, check.to }); }
		}
		if (!board.kinds[1]) { board.kinds[0] = nullptr; }
		// What is on the board: in play, and put this frame (a piece put
		// joins the game at the end of the frame its put was made in).
		std::vector<const Object*> there;
		for (const Object& object : game.getCurrentObjects())
		{
			if (game.isShown(object)) { there.push_back(&object); }
		}
		for (const Object& object : game.spawning())
		{
			if (object.exists) { there.push_back(&object); }
		}
		for (const Object* each : there)
		{
			const Object& object = *each;
			if (!object.onCells || game.mapOf(object).name != game.mapOf(*first).name || &object == &picker) { continue; }
			const int column = whole(game.place(object).column);
			const int row = whole(game.place(object).row);
			if (!board.onBoard(column, row)) { continue; }
			Piece piece;
			piece.object = board.kindOf(&object);
			piece.column = column;
			piece.row = row;
			piece.look = object.looks.shown;
			if (!game.pieceMoves(object).sets.empty())
			{
				if (object.objClass == think.objClass) { piece.side = 0; }
				else if (other.empty() || object.objClass == other) { piece.side = 1; }
			}
			board.pieces.push_back(piece);
			board.at(column, row) = static_cast<int>(board.pieces.size());
		}

		// <toward>: each side's goal cells, those holding a piece of the
		// class its pieces go toward on a map laid where the board is.
		const Object::MapPlace& boardPlace = game.mapOf(*first);
		for (int side = 0; side < 2; ++side)
		{
			const Name sideClass = side == 0 ? think.objClass : other;
			Name toward;
			for (const Object& object : game.getCurrentObjects())
			{
				if (object.objClass != sideClass || !toward.empty()) { continue; }
				for (const Object::MoveSet& set : game.pieceMoves(object).sets)
				{
					if (!set.toward.empty()) { toward = set.toward; }
				}
			}
			if (toward.empty()) { continue; }
			board.goal[side].assign(static_cast<std::size_t>(board.columns * board.rows), 0);
			int furthest = -1;
			for (const Object& object : game.getCurrentObjects())
			{
				const Object::MapPlace& place = game.mapOf(object);
				if (object.objClass != toward || !object.onCells || !game.isShown(object)
					|| std::abs(place.origin.x - boardPlace.origin.x) > 0.5f || std::abs(place.origin.y - boardPlace.origin.y) > 0.5f) { continue; }
				const int column = whole(game.place(object).column);
				const int row = whole(game.place(object).row);
				if (!board.onBoard(column, row)) { continue; }
				board.goal[side][static_cast<std::size_t>((row - 1) * board.columns + (column - 1))] = 1;
				if (board.fromMiddle(column, row) > furthest)
				{
					furthest = board.fromMiddle(column, row);
					board.tip[side] = { column, row };
				}
			}
		}

		board.prepare();

		// Thought about beside the game, or at once.
		if (aside)
		{
			std::thread([made] { run(*made); }).detach();
		}
		else
		{
			run(*made);
		}
		return made;
	}

	// Every move it can make now, each played out: the best, all of them
	// that are as good; and, for a computer that slips, those a step worse.
	void Thinker::run(ThinkJob& asked)
	{
		try
		{
			Board& board = asked.board;
			const CmdThink& think = asked.think;
			const Lookahead how = asked.computer.lookahead;
			Search search{ board, think, asked.stop, how, 0, {} };
			if (asked.computer.hasStrategy())
			{
				for (std::size_t i = 0; i < kMeasures; ++i) { search.weights[i] = asked.computer.weights[i].value_or(0.0f); }
			}
			else { search.suggestWeights(); }
			const bool slips = asked.computer.slip > 0.0f;
			const std::vector<Move> moves = board.moves(0);
			std::vector<const Move*> best;
			std::vector<const Move*> second;
			const float infinity = std::numeric_limits<float>::infinity();
			float bestValue = -infinity;
			float secondValue = -infinity;
			// The quiet moves (touching nothing yet): the first is looked
			// at, and the others are as good as it.
			std::vector<const Move*> quiet;
			if (board.claims())
			{
				for (const Move& move : moves)
				{
					if (board.quiet(move)) { quiet.push_back(&move); }
				}
			}
			for (const Move& move : moves)
			{
				if (!quiet.empty() && &move != quiet.front() && std::find(quiet.begin(), quiet.end(), &move) != quiet.end()) { continue; }
				const Board::Undo undo = board.make(move);
				// Only whether it is as good as the best so far matters
				// (the many moves that come to the same are all kept), so a
				// move is looked at only until it is plainly worse; unless
				// it slips, when how much worse matters too.
				const float low = slips ? -infinity : bestValue - 0.5f;
				const auto wins = [&]()
				{
					float won = 0.0f;
					for (int i = 0; i < asked.computer.games; ++i) { won += search.playedOut(undo.closed.empty() ? 1 : 0, asked.numbers); }
					return won;
				};
				const float got = board.madeLine(move) ? decided + static_cast<float>(think.depth)
					: how == Lookahead::Playouts ? wins()
					: !undo.closed.empty() ? search.value(0, think.depth - 1, low, infinity)
					: -search.value(1, think.depth - 1, -infinity, -low);
				board.unmake(move, undo);
				std::vector<const Move*> these;
				if (!quiet.empty() && &move == quiet.front()) { these = quiet; }
				else { these.push_back(&move); }
				if (got > bestValue)
				{
					if (slips)
					{
						secondValue = bestValue;
						second = std::move(best);
					}
					bestValue = got;
					best.clear();
				}
				if (got == bestValue) { best.insert(best.end(), these.begin(), these.end()); }
				else if (slips && got > secondValue)
				{
					secondValue = got;
					second = std::move(these);
				}
				else if (slips && got == secondValue) { second.insert(second.end(), these.begin(), these.end()); }
			}
			asked.looked = search.looked;
			const auto cellsOf = [&](const Move& move)
			{
				std::vector<std::pair<int, int>> cells(move.cells.begin(), move.cells.end());
				// A piece that falls is dropped from the picker's own row.
				if (move.put)
				{
					const Object::MoveSet* set = Board::setOf(*board.kinds[0], board.kinds[0]->look);
					if (set && set->fall) { cells.front().second = asked.pickerRow; }
				}
				return cells;
			};
			for (const Move* move : best) { asked.best.push_back(cellsOf(*move)); }
			for (const Move* move : second) { asked.second.push_back(cellsOf(*move)); }
		}
		catch (...)
		{
			asked.best.clear();
			asked.second.clear();
		}
		asked.done = true;
	}

	void Thinker::forget()
	{
		job.reset();
		planned = false;
		cells.clear();
		next = 0;
		wait = 0.0f;
		thinking = 0.0f;
	}

	void Thinker::stop()
	{
		if (job) { job->stop = true; }
		forget();
	}

	std::optional<KeyCode> Thinker::think(Game& game, const CmdThink& think, float seconds)
	{
		Object* picker = nullptr;
		const Name name = game.fullName(think.picker);
		for (Object& object : game.getCurrentObjects())
		{
			if (object.exists && object.named(name)) { picker = &object; break; }
		}
		if (picker && game.isHand(*picker)) { return game.holders().thinkHeld(think, *picker, seconds); }
		if (!picker || !picker->onCells || think.objClass.empty()) { return std::nullopt; }

		// Its move is thought about first (the frame its turn came is drawn
		// before, the sounds of the move before it heard); then made.
		if (!planned)
		{
			if (!job)
			{
				// As its <computers> entry says, else as the <think> does.
				const Computer* named = think.computer.empty() ? nullptr : game.computerNamed(think.computer);
				playing = named ? *named : Computer{};
				playing.lookahead = given.value_or(playing.lookahead);
				CmdThink asked = think;
				if (named)
				{
					asked.depth = named->depth.value_or(think.depth);
					asked.worths = named->worths;
				}
				job = start(game, asked, *picker);
			}
			thinking += seconds;
			if (!job->done) { return std::nullopt; }
			countWork(Deed::Boards, static_cast<std::size_t>(job->looked));
			// Now and then, one that slips takes a move a step worse.
			const bool slip = !job->second.empty() && randomBetween(0.0f, 1.0f) < playing.slip;
			const std::vector<std::vector<std::pair<int, int>>> best = std::move(slip ? job->second : job->best);
			const float thought = thinking;
			forget();
			planned = true;
			if (!best.empty())
			{
				const std::size_t pick = std::min(best.size() - 1, static_cast<std::size_t>(randomBetween(0.0f, static_cast<float>(best.size()))));
				cells = best[pick];
			}
			wait = std::max(playing.pauseOr() - thought, playing.paceOr());
		}
		wait -= seconds;
		if (wait > kTimeSlack) { return std::nullopt; }
		wait = playing.paceOr();

		// Done, and still its turn (a press refused): think again.
		if (next >= cells.size())
		{
			planned = false;
			return std::nullopt;
		}

		// A cell at a time to the next cell of the move, then the button.
		const auto [column, row] = cells[next];
		const int atColumn = whole(game.place(*picker).column);
		const int atRow = whole(game.place(*picker).row);
		if (atColumn != column || atRow != row)
		{
			const int across = column > atColumn ? 1 : column < atColumn ? -1 : 0;
			const int down = atColumn != column ? 0 : (row > atRow ? 1 : -1);
			game.cellMaps().putInCell(*picker, atColumn + across, atRow + down);
			if (atColumn + across == column && atRow + down == row) { wait = playing.beatOr(); }
			return std::nullopt;
		}
		++next;
		return think.button;
	}
}
