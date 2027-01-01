<?xml version="1.0" encoding="UTF-8"?>
<!-- round.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <avoid> in a <chase>: how one that walks freely finds its way round some things:
     over tiles, from corner to corner of them, or through a mesh of the open ground.
     Each is written only where a game names it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="over-tiles" select="//avoid[not(@method) or @method = 'field']" />
  <xsl:variable name="by-corners" select="//avoid[@method = 'corners']" />
  <xsl:variable name="through-mesh" select="//avoid[@method = 'mesh']" />

  <xsl:template name="go-round"><xsl:text>
// What is in the way of one that goes round it: some boxes, each larger by half of
// that one, so that it can be looked at as a point; and how far that point can go.
struct InTheWay
{
	std::vector&lt;sf::FloatRect&gt; boxes;
	sf::Vector2f low;
	sf::Vector2f high;

	bool operator==(const InTheWay&amp;) const = default;

	bool isInside(sf::Vector2f point) const
	{
		return std::any_of(boxes.begin(), boxes.end(), [point](const sf::FloatRect&amp; box) { return isIn(box, point); });
	}

	// Whether a straight line goes through no box.
	bool isClear(sf::Vector2f from, sf::Vector2f to) const
	{
		const sf::Vector2f way = to - from;
		return std::none_of(boxes.begin(), boxes.end(), [&amp;](const sf::FloatRect&amp; box)
			{
				float first = 0;
				float last = 1;
				const auto within = [&amp;](float start, float along, float least, float most)
				{
					if (along == 0) { return start &gt; least &amp;&amp; start &lt; most; }
					const auto [in, out] = std::minmax({ (least - start) / along, (most - start) / along });
					first = std::max(first, in);
					last = std::min(last, out);
					return first &lt; last;
				};
				return within(from.x, way.x, box.position.x, box.position.x + box.size.x) &amp;&amp; within(from.y, way.y, box.position.y, box.position.y + box.size.y);
			});
	}
</xsl:text><xsl:if test="$by-corners or $through-mesh"><xsl:text>
	bool isOpen(sf::Vector2f point) const
	{
		return point.x &gt;= low.x &amp;&amp; point.y &gt;= low.y &amp;&amp; point.x &lt;= high.x &amp;&amp; point.y &lt;= high.y &amp;&amp; !isInside(point);
	}

	// The nearest open place to one in a box, out at one of its sides.
	sf::Vector2f nearestOpen(sf::Vector2f point) const
	{
		for (int tries = 0; tries &lt; 4; ++tries)
		{
			const auto in = std::find_if(boxes.begin(), boxes.end(), [point](const sf::FloatRect&amp; box) { return isIn(box, point); });
			if (in == boxes.end()) { return point; }
			const sf::Vector2f end = in-&gt;position + in-&gt;size;
			const std::array&lt;sf::Vector2f, 4&gt; sides{ { { in-&gt;position.x, point.y }, { end.x, point.y }, { point.x, in-&gt;position.y }, { point.x, end.y } } };
			point = *std::min_element(sides.begin(), sides.end(), [&amp;](sf::Vector2f one, sf::Vector2f other)
				{
					const bool oneOpen = isOpen(one);
					return oneOpen == isOpen(other) ? (one - point).length() &lt; (other - point).length() : oneOpen;
				});
		}
		return point;
	}
</xsl:text></xsl:if><xsl:text>
	static bool isIn(const sf::FloatRect&amp; box, sf::Vector2f point)
	{
		const sf::Vector2f end = box.position + box.size;
		return point.x &gt; box.position.x &amp;&amp; point.x &lt; end.x &amp;&amp; point.y &gt; box.position.y &amp;&amp; point.y &lt; end.y;
	}
};
</xsl:text><xsl:if test="$over-tiles"><xsl:text>
// Over the ground cut into tiles: for each tile it was after something on, how far
// every other is from there.
class OverTiles
{
public:
	OverTiles(InTheWay around, float tileSize) :
		ground(std::move(around)), tile(tileSize == 0 ? std::max({ ground.low.x * 2, ground.low.y * 2, 1.0f }) : tileSize),
		columns(static_cast&lt;int&gt;(std::ceil(windowWidth / tile))), rows(static_cast&lt;int&gt;(std::ceil(windowHeight / tile)))
	{
		for (int place = 0; place &lt; columns * rows; ++place) { shut.push_back(ground.isInside(middleOf(place))); }
	}

	// The middle of the tile beside `from` that the shortest way to `to` goes by and
	// that can be walked to straight; nothing when `to` can be, or no way leads there.
	std::optional&lt;sf::Vector2f&gt; toward(sf::Vector2f from, sf::Vector2f to)
	{
		if (ground.isClear(from, to)) { return std::nullopt; }
		const std::vector&lt;int&gt;&amp; lengths = lengthsTo(placeAt(to));
		std::optional&lt;sf::Vector2f&gt; best;
		std::optional&lt;sf::Vector2f&gt; bestShut;
		float least = std::numeric_limits&lt;float&gt;::max();
		float leastShut = least;
		const auto look = [&amp;](int place, float more)
		{
			if (place &lt; 0 || lengths[static_cast&lt;std::size_t&gt;(place)] &lt; 0) { return; }
			const sf::Vector2f middle = middleOf(place);
			const float length = static_cast&lt;float&gt;(lengths[static_cast&lt;std::size_t&gt;(place)]) * tile / 5 + std::hypot(middle.x - from.x, middle.y - from.y) + more;
			if (length &lt; least &amp;&amp; ground.isClear(from, middle))
			{
				least = length;
				best = middle;
			}
			if (length &lt; leastShut)
			{
				leastShut = length;
				bestShut = middle;
			}
		};
		for (const int place : around(placeAt(from))) { look(place, 0); }
		// Its own, when a box's corner hides the next one from the edge of it.
		const sf::Vector2f own = middleOf(placeAt(from));
		if (std::hypot(own.x - from.x, own.y - from.y) &gt; 1) { look(placeAt(from), tile / 10); }
		return best ? best : bestShut;
	}

private:
	InTheWay ground;
	float tile;
	int columns;
	int rows;
	std::vector&lt;char&gt; shut;
	std::map&lt;int, std::vector&lt;int&gt;&gt; kept; // by the tile they lead to

	sf::Vector2f middleOf(int place) const { return { (static_cast&lt;float&gt;(place % columns) + 0.5f) * tile, (static_cast&lt;float&gt;(place / columns) + 0.5f) * tile }; }
	int placeAt(sf::Vector2f point) const
	{
		const int column = std::clamp(static_cast&lt;int&gt;(std::floor(point.x / tile)), 0, columns - 1);
		return std::clamp(static_cast&lt;int&gt;(std::floor(point.y / tile)), 0, rows - 1) * columns + column;
	}

	// The tiles about one, those beside it first; -1 past the edge.
	std::array&lt;int, 8&gt; around(int place) const
	{
		const int column = place % columns;
		const int row = place / columns;
		const auto at = [this](int c, int r) { return c &lt; 0 || r &lt; 0 || c &gt;= columns || r &gt;= rows ? -1 : r * columns + c; };
		return { at(column, row - 1), at(column - 1, row), at(column, row + 1), at(column + 1, row),
			at(column - 1, row - 1), at(column - 1, row + 1), at(column + 1, row + 1), at(column + 1, row - 1) };
	}

	// How far every tile is from that one round what is shut, out from it: 5 to a
	// tile beside, 7 to one at a corner, never past the corner of a box; -1, no way.
	const std::vector&lt;int&gt;&amp; lengthsTo(int there)
	{
		const auto [found, isNew] = kept.try_emplace(there, shut.size(), -1);
		std::vector&lt;int&gt;&amp; lengths = found-&gt;second;
		if (!isNew) { return lengths; }
		std::set&lt;std::pair&lt;int, int&gt;&gt; open{ { 0, there } };
		while (!open.empty())
		{
			const auto [length, place] = *open.begin();
			open.erase(open.begin());
			if (lengths[static_cast&lt;std::size_t&gt;(place)] &gt;= 0) { continue; }
			lengths[static_cast&lt;std::size_t&gt;(place)] = length;
			const std::array&lt;int, 8&gt; next = around(place);
			const auto isOpen = [&amp;](int each) { return each &gt;= 0 &amp;&amp; !shut[static_cast&lt;std::size_t&gt;(each)]; };
			for (std::size_t i = 0; i &lt; next.size(); ++i)
			{
				const bool corner = i &gt;= 4;
				if (!isOpen(next[i]) || (corner &amp;&amp; !(isOpen(next[i - 4]) &amp;&amp; isOpen(next[(i - 3) % 4])))) { continue; }
				open.insert({ length + (corner ? 7 : 5), next[i] });
			}
		}
		return lengths;
	}
};
</xsl:text></xsl:if><xsl:text></xsl:text><xsl:if test="$by-corners or $through-mesh"><xsl:text>
// The corner of a box that lies that way off its middle, 1 or -1 each way.
inline sf::Vector2f cornerOf(const sf::FloatRect&amp; box, sf::Vector2f out)
{
	return box.position + box.size.componentWiseMul((out + sf::Vector2f{ 1, 1 }) / 2.0f);
}
inline constexpr std::array&lt;sf::Vector2f, 4&gt; fourCorners{ { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } };

// Where to head for the next place of a way so as to go round each corner in a curve.
// A circle as wide each way as the bend lies in every corner, its edge on the corner
// itself; who would cut one goes along its tangent.
inline sf::Vector2f bentRound(sf::Vector2f from, sf::Vector2f next, float bend, const InTheWay&amp; ground)
{
	const float length = (next - from).length();
	if (bend &lt;= 0 || length == 0) { return next; }
	const sf::Vector2f ahead = (next - from) / length;

	// Of the circles the straight line cuts, the tangent that turns furthest off it,
	// to the side on which the line passes the first of them.
	struct Tangent { float off = 0; float length = 0; };
	std::array&lt;Tangent, 2&gt; sides;
	std::size_t side = 0;
	float nearest = length;
	for (const sf::FloatRect&amp; box : ground.boxes)
	{
		for (const sf::Vector2f out : fourCorners)
		{
			const sf::Vector2f corner = cornerOf(box, out);
			const sf::Vector2f middle = corner - out * (bend / std::numbers::sqrt2_v&lt;float&gt;);
			const float apart = (middle - from).length();
			const float along = ahead.dot(middle - from);
			const float across = ahead.cross(middle - from);
			if (along &lt;= 0 || std::abs(across) &gt;= bend - 0.01f || (next - middle).length() &lt; bend - 0.01f) { continue; }
			const float reached = along - std::sqrt(bend * bend - across * across);
			const sf::Vector2f beside{ out.x / 10, -out.y / 10 };
			if (reached &gt;= length || !ground.isOpen(corner + beside) || !ground.isOpen(corner - beside)) { continue; }
			const float off = std::asin(std::min(1.0f, bend / apart)) - std::asin(std::min(1.0f, std::abs(across) / apart));
			const std::size_t its = across &gt; 0 ? 0 : 1;
			if (off &gt; sides[its].off) { sides[its] = { off, std::sqrt(std::max(0.0f, apart * apart - bend * bend)) }; }
			if (reached &lt; nearest)
			{
				nearest = reached;
				side = its;
			}
		}
	}
	const Tangent tangent = sides[side];
	if (tangent.off &lt;= 0) { return next; }
	const sf::Vector2f bent = from + ahead.rotatedBy(sf::radians(side == 0 ? -tangent.off : tangent.off)) * std::max(tangent.length, bend / 2);
	return ground.isOpen(bent) &amp;&amp; ground.isClear(from, bent) ? bent : next;
}

// Where to go first from one place to another; nothing when that is straight on, or no
// way leads there. `first`: the first place of the way between two open ones.
template &lt;typename First&gt;
std::optional&lt;sf::Vector2f&gt; goingRound(const InTheWay&amp; ground, float bend, sf::Vector2f from, sf::Vector2f to, const First&amp; first)
{
	std::optional&lt;sf::Vector2f&gt; next = to;
	if (!ground.isClear(from, to))
	{
		const sf::Vector2f start = ground.nearestOpen(from);
		const sf::Vector2f end = ground.nearestOpen(to);
		next = start != from ? start : ground.isClear(start, end) ? end : first(start, end);
	}
	if (next) { next = bentRound(from, *next, bend, ground); }
	return next == to ? std::nullopt : next;
}
</xsl:text></xsl:if><xsl:text></xsl:text><xsl:if test="$by-corners"><xsl:text>
// From corner to corner of what is in the way, the shortest way there is. The corners
// that see each other are joined once, and a way goes along those lines.
class ByCorners
{
public:
	ByCorners(InTheWay around, float bendOver) : ground(std::move(around)), bend(bendOver)
	{
		for (const sf::FloatRect&amp; box : ground.boxes)
		{
			for (const sf::Vector2f out : fourCorners)
			{
				if (ground.isOpen(cornerOf(box, out))) { corners.push_back({ cornerOf(box, out), out, {} }); }
			}
		}
		for (std::size_t one = 0; one &lt; corners.size(); ++one)
		{
			for (std::size_t other = 0; other &lt; one; ++other)
			{
				const sf::Vector2f way = corners[other].place - corners[one].place;
				if (!corners[one].isPassed(way) || !corners[other].isPassed(way) || !ground.isClear(corners[one].place, corners[other].place)) { continue; }
				corners[one].lines.push_back({ other, way.length() });
				corners[other].lines.push_back({ one, way.length() });
			}
		}
	}

	std::optional&lt;sf::Vector2f&gt; toward(sf::Vector2f from, sf::Vector2f to) const
	{
		return goingRound(ground, bend, from, to, [this](sf::Vector2f start, sf::Vector2f end) { return firstCorner(start, end); });
	}

private:
	struct Line { std::size_t to; float length; };
	struct Corner
	{
		sf::Vector2f place;
		sf::Vector2f out;
		std::vector&lt;Line&gt; lines;

		// The shortest way goes on along one of its two sides, never straight off it.
		bool isPassed(sf::Vector2f way) const { return out.x * way.x * out.y * way.y &lt;= 0; }
	};
	struct Reached { float length = std::numeric_limits&lt;float&gt;::max(); std::size_t first = 0; bool done = false; };

	InTheWay ground;
	float bend;
	std::vector&lt;Corner&gt; corners;

	// Out from the start, the corner whose whole way may be shortest first.
	std::optional&lt;sf::Vector2f&gt; firstCorner(sf::Vector2f start, sf::Vector2f end) const
	{
		std::vector&lt;Reached&gt; reached(corners.size());
		std::set&lt;std::pair&lt;float, std::size_t&gt;&gt; open;
		const auto reach = [&amp;](std::size_t corner, float length, std::size_t first)
		{
			if (length &gt;= reached[corner].length) { return; }
			reached[corner] = { length, first, false };
			open.insert({ length + (end - corners[corner].place).length(), corner });
		};
		for (std::size_t i = 0; i &lt; corners.size(); ++i)
		{
			const sf::Vector2f way = corners[i].place - start;
			if (corners[i].isPassed(way) &amp;&amp; ground.isClear(start, corners[i].place)) { reach(i, way.length(), i); }
		}
		float shortest = std::numeric_limits&lt;float&gt;::max();
		std::optional&lt;sf::Vector2f&gt; best;
		while (!open.empty() &amp;&amp; open.begin()-&gt;first &lt; shortest)
		{
			const auto [whole, at] = *open.begin();
			open.erase(open.begin());
			if (std::exchange(reached[at].done, true)) { continue; }
			if (ground.isClear(corners[at].place, end))
			{
				shortest = whole;
				best = corners[reached[at].first].place;
			}
			for (const Line&amp; line : corners[at].lines) { reach(line.to, reached[at].length + line.length, reached[at].first); }
		}
		return best;
	}
};
</xsl:text></xsl:if><xsl:text></xsl:text><xsl:if test="$through-mesh"><xsl:text>
// Through the open ground, cut upright into a few boxes at the sides of what is in the
// way: from box to box by the doorways between them, then pulled tight.
class ThroughMesh
{
public:
	ThroughMesh(InTheWay around, float bendOver) : ground(std::move(around)), bend(bendOver) { cut(); }

	std::optional&lt;sf::Vector2f&gt; toward(sf::Vector2f from, sf::Vector2f to) const
	{
		return goingRound(ground, bend, from, to, [this](sf::Vector2f start, sf::Vector2f end) { return firstTurn(start, end); });
	}

private:
	struct Doorway { std::size_t to = 0; float x = 0; float top = 0; float bottom = 0; };
	struct Piece
	{
		float left;
		float top;
		float right;
		float bottom;
		std::vector&lt;Doorway&gt; doorways;
	};
	// The two posts of a doorway as one goes through it.
	struct Posts { sf::Vector2f left; sf::Vector2f right; };

	InTheWay ground;
	float bend;
	std::vector&lt;Piece&gt; pieces;

	// Upright strips from each side of a box to the next; in each, what is open from
	// top to bottom. A piece goes on into the next strip while it is as high.
	void cut()
	{
		std::set&lt;float&gt; sides{ ground.low.x, ground.high.x };
		for (const sf::FloatRect&amp; box : ground.boxes)
		{
			for (const float side : { box.position.x, box.position.x + box.size.x })
			{
				if (side &gt; ground.low.x &amp;&amp; side &lt; ground.high.x) { sides.insert(side); }
			}
		}
		std::vector&lt;std::size_t&gt; lastStrip;
		for (auto side = sides.begin(); std::next(side) != sides.end(); ++side)
		{
			const float left = *side;
			const float right = *std::next(side);
			std::vector&lt;std::pair&lt;float, float&gt;&gt; shut{ { ground.high.y, ground.high.y } };
			for (const sf::FloatRect&amp; box : ground.boxes)
			{
				if (box.position.x &lt;= left &amp;&amp; box.position.x + box.size.x &gt;= right) { shut.push_back({ box.position.y, box.position.y + box.size.y }); }
			}
			std::sort(shut.begin(), shut.end());

			std::vector&lt;std::size_t&gt; strip;
			float top = ground.low.y;
			for (const auto&amp; [above, below] : shut)
			{
				const float bottom = std::min(above, ground.high.y);
				if (bottom &gt; top) { strip.push_back(pieceOn(lastStrip, left, top, right, bottom)); }
				top = std::max(top, below);
			}
			for (const std::size_t one : lastStrip) { for (const std::size_t other : strip) { join(one, other, left); } }
			lastStrip = strip;
		}
	}
	// One of the strip before that is as high, made wider, or else a new one.
	std::size_t pieceOn(const std::vector&lt;std::size_t&gt;&amp; before, float left, float top, float right, float bottom)
	{
		for (const std::size_t piece : before)
		{
			if (pieces[piece].top != top || pieces[piece].bottom != bottom) { continue; }
			pieces[piece].right = right;
			return piece;
		}
		pieces.push_back({ left, top, right, bottom, {} });
		return pieces.size() - 1;
	}
	void join(std::size_t one, std::size_t other, float x)
	{
		const float top = std::max(pieces[one].top, pieces[other].top);
		const float bottom = std::min(pieces[one].bottom, pieces[other].bottom);
		if (one == other || top &gt;= bottom) { return; }
		pieces[one].doorways.push_back({ other, x, top, bottom });
		pieces[other].doorways.push_back({ one, x, top, bottom });
	}
	std::optional&lt;std::size_t&gt; pieceAt(sf::Vector2f point) const
	{
		for (std::size_t i = 0; i &lt; pieces.size(); ++i)
		{
			if (point.x &gt;= pieces[i].left &amp;&amp; point.x &lt;= pieces[i].right &amp;&amp; point.y &gt;= pieces[i].top &amp;&amp; point.y &lt;= pieces[i].bottom) { return i; }
		}
		return std::nullopt;
	}

	std::optional&lt;sf::Vector2f&gt; firstTurn(sf::Vector2f from, sf::Vector2f to) const
	{
		const auto inWindow = [this](sf::Vector2f point) { return sf::Vector2f{ std::clamp(point.x, ground.low.x, ground.high.x), std::clamp(point.y, ground.low.y, ground.high.y) }; };
		if (inWindow(from) != from) { return inWindow(from); }
		const sf::Vector2f end = ground.nearestOpen(inWindow(to));
		const std::vector&lt;Posts&gt; doorways = doorwaysTo(from, end);
		return doorways.empty() ? std::nullopt : std::optional(pulledTight(from, end, doorways));
	}

	// Through each doorway where a straight line to the end would go, or nearest to it.
	std::vector&lt;Posts&gt; doorwaysTo(sf::Vector2f from, sf::Vector2f to) const
	{
		const std::optional&lt;std::size_t&gt; first = pieceAt(from);
		const std::optional&lt;std::size_t&gt; last = pieceAt(to);
		if (!first || !last) { return {}; }
		struct Entered { float length = std::numeric_limits&lt;float&gt;::max(); sf::Vector2f at; std::size_t from = 0; Doorway by; bool done = false; };
		std::vector&lt;Entered&gt; entered(pieces.size());
		entered[*first] = { 0, from, *first, {}, false };
		std::set&lt;std::pair&lt;float, std::size_t&gt;&gt; open{ { 0.0f, *first } };
		while (!open.empty() &amp;&amp; !entered[*last].done)
		{
			const std::size_t at = open.begin()-&gt;second;
			open.erase(open.begin());
			if (std::exchange(entered[at].done, true)) { continue; }
			const sf::Vector2f here = entered[at].at;
			const sf::Vector2f ahead = to - here;
			for (const Doorway&amp; doorway : pieces[at].doorways)
			{
				const float far = doorway.x - here.x;
				const float straight = far * ahead.x &gt; 0 ? here.y + ahead.y * std::min(1.0f, far / ahead.x) : here.y;
				const sf::Vector2f through{ doorway.x, std::clamp(straight, doorway.top, doorway.bottom) };
				const float length = entered[at].length + (through - here).length();
				if (entered[doorway.to].done || length &gt;= entered[doorway.to].length) { continue; }
				entered[doorway.to] = { length, through, at, doorway, false };
				open.insert({ length + (to - through).length(), doorway.to });
			}
		}
		if (!entered[*last].done) { return {}; }

		std::vector&lt;Posts&gt; posts{ { to, to } };
		for (std::size_t at = *last; at != *first; at = entered[at].from)
		{
			const Doorway&amp; by = entered[at].by;
			const bool goesRight = pieces[at].left == by.x;
			posts.push_back({ { by.x, goesRight ? by.top : by.bottom }, { by.x, goesRight ? by.bottom : by.top } });
		}
		std::reverse(posts.begin(), posts.end());
		return posts;
	}

	// What can be gone to straight narrows with each doorway; where that closes, the way
	// turns about the post it closes on.
	static sf::Vector2f pulledTight(sf::Vector2f from, sf::Vector2f to, const std::vector&lt;Posts&gt;&amp; doorways)
	{
		Posts seen{ from, from };
		std::size_t leftAt = 0;
		std::size_t rightAt = 0;
		for (std::size_t i = 0; i &lt; doorways.size(); ++i)
		{
			const auto [left, right] = doorways[i];
			if ((seen.right - from).cross(right - from) &lt;= 0)
			{
				if (from != seen.right &amp;&amp; (seen.left - from).cross(right - from) &lt;= 0)
				{
					if (seen.left != from) { return seen.left; }
					i = rightAt = leftAt;
					seen = { from, from };
					continue;
				}
				seen.right = right;
				rightAt = i;
			}
			if ((seen.left - from).cross(left - from) &gt;= 0)
			{
				if (from != seen.left &amp;&amp; (seen.right - from).cross(left - from) &gt;= 0)
				{
					if (seen.right != from) { return seen.right; }
					i = leftAt = rightAt;
					seen = { from, from };
					continue;
				}
				seen.left = left;
				leftAt = i;
			}
		}
		return to;
	}
};
</xsl:text></xsl:if><xsl:text>
// Round some things to the other, when they are in between: whether it is. `by`: how
// large the tiles are, or how wide it bends.
template &lt;typename Way, typename Things&gt;
bool goRound(Thing&amp; thing, const Thing* other, float speed, float elapsed, const Things&amp; things, float by, float within = 0)
{
	struct Seen { InTheWay ground; float by; Way way; };
	static std::vector&lt;Seen&gt; seen; // the ways as they were, while the things stay
	if (!other || !other-&gt;visible || distance(thing, *other) &lt;= within) { return false; }
	const sf::Vector2f half{ std::ceil(thing.size.x) / 2, std::ceil(thing.size.y) / 2 };
	InTheWay ground{ {}, half, sf::Vector2f{ windowWidth, windowHeight } - half };
	for (const auto&amp; each : things)
	{
		const Thing&amp; box = itself(each);
		if (box.visible</xsl:text><xsl:if test="$rooms"><xsl:text> &amp;&amp; box.here</xsl:text></xsl:if><xsl:text>) { ground.boxes.push_back({ box.position - half, box.size + half * 2.0f }); }
	}
	auto its = std::find_if(seen.begin(), seen.end(), [&amp;](const Seen&amp; each) { return each.by == by &amp;&amp; each.ground == ground; });
	if (its == seen.end())
	{
		if (seen.size() == 8) { seen.erase(seen.begin()); }
		its = seen.insert(seen.end(), Seen{ ground, by, Way(ground, by) });
	}
	const sf::Vector2f here = thing.position + thing.size / 2.0f;
	const std::optional&lt;sf::Vector2f&gt; next = its-&gt;way.toward(here, here + towards(thing, *other));
	if (!next) { return false; }
	const sf::Vector2f way = *next - here;
	const float length = std::hypot(way.x, way.y);
	thing.velocity = length == 0 ? sf::Vector2f{} : way * (std::min(speed, length / elapsed) / length);
	return true;
}
</xsl:text></xsl:template>
</xsl:stylesheet>
