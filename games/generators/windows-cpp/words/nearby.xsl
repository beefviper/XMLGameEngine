<?xml version="1.0" encoding="UTF-8"?>
<!-- nearby.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- <nearby>: how what is near enough to touch is found, where some things are looked at
     with some others: by a grid of cells, in a sorted list, on the tiles under it or by
     rows, asked for those near one. Named `pairs`, or not at all, each is looked at with
     every other (collision.xsl). A block in <lockstep method="block" /> is looked for as
     one thing first, whichever is named. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    xmlns:str="http://exslt.org/strings"
    extension-element-prefixes="exsl str">

  <xsl:variable name="by-grid" select="/game/physics/nearby/@method = 'grid'" />
  <xsl:variable name="by-list" select="/game/physics/nearby/@method = 'sorted'" />

  <xsl:variable name="by-tiles" select="/game/physics/nearby/@method = 'tiles'" />
  <xsl:variable name="by-rows" select="/game/physics/nearby/@method = 'rows'" />
  <xsl:variable name="near-only" select="$by-grid or $by-list or $by-tiles or $by-rows" />
  <xsl:variable name="as-one" select="$grids[collisions/lockstep/@method = 'block']" />
  <xsl:variable name="block-names"><xsl:text> </xsl:text><xsl:for-each select="$as-one"><xsl:apply-templates select="." mode="field" /><xsl:text> </xsl:text></xsl:for-each></xsl:variable>

  <!-- The loops that look at what touches, those over some things within others made to
       go over the near ones alone, and those over a block over all of it or none. -->
  <xsl:template name="near-loops">
    <xsl:param name="touched" />
    <xsl:param name="seconds" />
    <xsl:choose>
      <xsl:when test="not($near-only or $as-one)"><xsl:value-of select="$touched" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="lines">
          <xsl:for-each select="str:tokenize($touched, '&#10;')">
            <xsl:variable name="its" select="substring-before(substring-after(., ' : '), ')')" />
            <xsl:variable name="args" select="substring-after(substring-after(., 'touches.between'), '(')" />
            <xsl:choose>
              <xsl:when test="starts-with(., '&#9;&#9;&#9;for (')">
                <loop of="{$its}" head="{substring-before(., ' : ')}" called="{str:tokenize(substring-before(., ' : '), ' &amp;*')[last()]}" listed="{contains($its, '{')}" block="{contains($block-names, concat(' ', $its, ' '))}"><xsl:value-of select="." /></loop>
              </xsl:when>
              <xsl:otherwise><line one="{substring-before($args, ', ')}" other="{substring-before(substring-after($args, ', '), ', ')}"><xsl:value-of select="." /></line></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="found"><xsl:apply-templates select="exsl:node-set($lines)/*" mode="near" /></xsl:variable>
        <xsl:for-each select="exsl:node-set($found)/line[@by][not(@by = preceding-sibling::line/@by)]">
          <xsl:choose>
            <xsl:when test="starts-with(@by, 'around')"><xsl:value-of select="concat('&#9;&#9;&#9;const Around ', @by, '(', @of, ', ', $seconds, ');&#10;')" /></xsl:when>
            <xsl:when test="$by-tiles"><xsl:value-of select="concat('&#9;&#9;&#9;static Nearby&lt;decltype(', @of, ')&gt; ', @by, '; // what stands is kept from look to look&#10;&#9;&#9;&#9;', @by, '.look(', @of, ', ', $seconds, ');&#10;')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;&#9;const Nearby ', @by, '(', @of, ', ', $seconds, ');&#10;')" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:for-each select="exsl:node-set($found)/line"><xsl:value-of select="concat(., '&#10;')" /></xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="line" mode="near"><line><xsl:value-of select="." /></line></xsl:template>
  <xsl:template match="loop" mode="near">
    <xsl:variable name="outer" select="preceding-sibling::*[1][self::loop]" />
    <xsl:variable name="inner" select="following-sibling::*[1][self::loop]" />
    <xsl:variable name="touch" select="following-sibling::*[starts-with(., '&#9;&#9;&#9;&#9;')][1]" />
    <xsl:choose>
      <!-- a block is looked for by each of the others -->
      <xsl:when test="@block = 'true' and $inner/@block = 'false'"><line><xsl:value-of select="$inner" /></line></xsl:when>
      <xsl:when test="$outer/@block = 'true' and @block = 'false'"><xsl:apply-templates select="$outer" mode="near-one"><xsl:with-param name="touch" select="$touch" /><xsl:with-param name="by" select="'around'" /></xsl:apply-templates></xsl:when>
      <xsl:when test="@block = 'true' and not($inner) and not($outer/@block = 'true')"><xsl:apply-templates select="." mode="near-one"><xsl:with-param name="touch" select="$touch" /><xsl:with-param name="by" select="'around'" /></xsl:apply-templates></xsl:when>
      <xsl:when test="$near-only and $outer and @listed = 'false'"><xsl:apply-templates select="." mode="near-one"><xsl:with-param name="touch" select="$touch" /><xsl:with-param name="by" select="'near'" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><line><xsl:value-of select="." /></line></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="loop" mode="near-one">
    <xsl:param name="touch" />
    <xsl:param name="by" />
    <xsl:variable name="near" select="concat($by, translate(substring(@of, 1, 1), 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'), translate(substring(@of, 2), '.', ''))" />
    <line of="{@of}" by="{$near}">
      <xsl:value-of select="concat(@head, ' : ', $near)" />
      <xsl:choose>
        <xsl:when test="$touch/@one = ''">.toSides())</xsl:when>
        <xsl:when test="translate($touch/@one, '*', '') = @called"><xsl:value-of select="concat('.to(', $touch/@other, '))')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('.to(', $touch/@one, '))')" /></xsl:otherwise>
      </xsl:choose>
    </line>
  </xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="nearby-verbs"><xsl:if test="($near-only or $as-one) and $touches">
inline const Thing&amp; thingOf(const Thing&amp; thing) { return thing; }
inline const Thing&amp; thingOf(const Thing* thing) { return *thing; }

// The box that all of a thing's move in so many seconds is in, with a pixel to spare.
struct MoveBox
{
	MoveBox(const Thing&amp; thing, float seconds)
	{
		const sf::Vector2f way = <xsl:call-template name="motion"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template> * seconds;
		const float spare = 1<xsl:if test="$swinging"> + std::hypot(thing.size.x, thing.size.y)</xsl:if>;
		left = thing.position.x - std::abs(way.x) - spare;
		top = thing.position.y - std::abs(way.y) - spare;
		right = thing.position.x + thing.size.x + std::abs(way.x) + spare;
		bottom = thing.position.y + thing.size.y + std::abs(way.y) + spare;
	}

	bool meets(const MoveBox&amp; other) const
	{
		return left &lt;= other.right &amp;&amp; other.left &lt;= right &amp;&amp; top &lt;= other.bottom &amp;&amp; other.top &lt;= bottom;
	}

	float left;
	float top;
	float right;
	float bottom;
};
</xsl:if><xsl:if test="$as-one and $touches">
// A block that goes as one: what is nowhere near the box around it is looked at with
// none of it.
template &lt;typename Things&gt;
class Around
{
public:
	using One = typename Things::value_type;

	Around(Things&amp; things, float howLong) : all(things), seconds(howLong)
	{
<xsl:choose><xsl:when test="$dying">		const auto first = std::find_if(all.begin(), all.end(), [](const One&amp; one) { return one.visible; });
</xsl:when><xsl:otherwise>		const auto first = all.begin();
</xsl:otherwise></xsl:choose>		if (first == all.end()) { return; }
		Thing whole = *first; // they all go the same way
		sf::Vector2f end = whole.position + whole.size;
		for (const One&amp; one : all)
		{
<xsl:if test="$dying">			if (!one.visible) { continue; }
</xsl:if>			whole.position = { std::min(whole.position.x, one.position.x), std::min(whole.position.y, one.position.y) };
			end = { std::max(end.x, one.position.x + one.size.x), std::max(end.y, one.position.y + one.size.y) };
		}
		whole.size = end - whole.position;
		box = MoveBox(whole, seconds);
	}

	// All of it for one that may come to it, or none.
	std::span&lt;One&gt; to(const Thing&amp; one) const { return box &amp;&amp; box->meets(MoveBox(one, seconds)) ? all : std::span&lt;One&gt;{}; }
	// The same for the sides of the window.
	std::span&lt;One&gt; toSides() const
	{
		return box &amp;&amp; (box->left &lt;= 0 || box->top &lt;= 0 || box->right >= windowWidth || box->bottom >= windowHeight) ? all : std::span&lt;One&gt;{};
	}

private:
	std::span&lt;One&gt; all;
	float seconds;
	std::optional&lt;MoveBox&gt; box; // none when none of it is left
};
</xsl:if><xsl:if test="$by-grid and $touches">
// Some things, each put in every cell of a grid that its move goes over: one is looked
// at with those in its own cells, and not with all.
template &lt;typename Things&gt;
class Nearby
{
public:
	using One = typename Things::value_type;

	Nearby(Things&amp; things, float howLong) : seconds(howLong)
	{
<xsl:choose><xsl:when test="/game/physics/nearby/cell">		cell = <xsl:value-of select="normalize-space(/game/physics/nearby/cell)" />;
		for (One&amp; one : things) { all.push_back({ &amp;one, MoveBox(thingOf(one), seconds) }); }
</xsl:when><xsl:otherwise>		// a cell is twice as wide as the things are: most are in one or two of them
		float sides = 0;
		for (One&amp; one : things)
		{
			all.push_back({ &amp;one, MoveBox(thingOf(one), seconds) });
			sides += std::max(thingOf(one).size.x, thingOf(one).size.y);
		}
		if (sides > 0) { cell = std::max(1.0f, 2 * sides / static_cast&lt;float&gt;(all.size())); }
</xsl:otherwise></xsl:choose>		columns = 1 + static_cast&lt;int&gt;(windowWidth / cell);
		rows = 1 + static_cast&lt;int&gt;(windowHeight / cell);
		cells.resize(static_cast&lt;std::size_t&gt;(columns * rows));
		for (std::size_t each = 0; each &lt; all.size(); ++each)
		{
			for (const std::size_t in : cellsOf(all[each].reach)) { cells[in].push_back(each); }
		}
	}

	// Those near enough to touch that one, in their own order.
	std::vector&lt;std::reference_wrapper&lt;One&gt;&gt; to(const Thing&amp; one) const
	{
		const MoveBox its(one, seconds);
		std::vector&lt;std::size_t&gt; numbers;
		for (const std::size_t in : cellsOf(its))
		{
			for (const std::size_t each : cells[in])
			{
				if (its.meets(all[each].reach)) { numbers.push_back(each); }
			}
		}
		// one in several of the cells is there once
		std::sort(numbers.begin(), numbers.end());
		numbers.erase(std::unique(numbers.begin(), numbers.end()), numbers.end());
		std::vector&lt;std::reference_wrapper&lt;One&gt;&gt; found;
		for (const std::size_t each : numbers) { found.push_back(*all[each].one); }
		return found;
	}

private:
	struct Entry
	{
		One* one;
		MoveBox reach;
	};

	// What is past the window is in the cells at its sides.
	std::vector&lt;std::size_t&gt; cellsOf(const MoveBox&amp; reach) const
	{
		const auto at = [this](float place, int most) { return static_cast&lt;int&gt;(std::clamp(place / cell, 0.0f, static_cast&lt;float&gt;(most - 1))); };
		std::vector&lt;std::size_t&gt; over;
		for (int row = at(reach.top, rows); row &lt;= at(reach.bottom, rows); ++row)
		{
			for (int column = at(reach.left, columns); column &lt;= at(reach.right, columns); ++column)
			{
				over.push_back(static_cast&lt;std::size_t&gt;(row * columns + column));
			}
		}
		return over;
	}

	float seconds;
	float cell = windowWidth;
	int columns;
	int rows;
	std::vector&lt;Entry&gt; all;
	std::vector&lt;std::vector&lt;std::size_t&gt;&gt; cells;
};
</xsl:if><xsl:if test="$by-list and $touches">
// Some things in a list by their left sides: one is looked at with those from the first
// that may reach it to the last that begins before its right side, and not with all.
template &lt;typename Things&gt;
class Nearby
{
public:
	using One = typename Things::value_type;

	Nearby(Things&amp; things, float howLong) : seconds(howLong)
	{
		for (One&amp; one : things)
		{
			const MoveBox reach(thingOf(one), seconds);
			list.push_back({ &amp;one, list.size(), reach });
			widest = std::max(widest, reach.right - reach.left);
		}
		std::sort(list.begin(), list.end(), [](const Entry&amp; one, const Entry&amp; other) { return one.reach.left &lt; other.reach.left; });
	}

	// Those near enough to touch that one, in their own order.
	std::vector&lt;std::reference_wrapper&lt;One&gt;&gt; to(const Thing&amp; one) const
	{
		const MoveBox its(one, seconds);
		std::vector&lt;Entry&gt; entries;
		auto each = std::lower_bound(list.begin(), list.end(), its.left - widest, [](const Entry&amp; entry, float place) { return entry.reach.left &lt; place; });
		for (; each != list.end() &amp;&amp; each->reach.left &lt;= its.right; ++each)
		{
			if (its.meets(each->reach)) { entries.push_back(*each); }
		}
		std::sort(entries.begin(), entries.end(), [](const Entry&amp; first, const Entry&amp; second) { return first.number &lt; second.number; });
		std::vector&lt;std::reference_wrapper&lt;One&gt;&gt; found;
		for (const Entry&amp; entry : entries) { found.push_back(*entry.one); }
		return found;
	}

private:
	struct Entry
	{
		One* one;
		std::size_t number; // in their own order
		MoveBox reach;
	};

	float seconds;
	float widest = 0;
	std::vector&lt;Entry&gt; list;
};
</xsl:if><xsl:if test="$by-rows and $touches">
// Some things, each put in every row of the window that its move goes over: one is
// looked at with those in its own rows, and not with all.
template &lt;typename Things&gt;
class Nearby
{
public:
	using One = typename Things::value_type;

	Nearby(Things&amp; things, float howLong) : seconds(howLong)
	{
<xsl:choose><xsl:when test="/game/physics/nearby/row">		high = <xsl:value-of select="normalize-space(/game/physics/nearby/row)" />;
		for (One&amp; one : things) { all.push_back({ &amp;one, MoveBox(thingOf(one), seconds) }); }
</xsl:when><xsl:otherwise>		// a row is twice as high as the things are: most are in one or two of them
		float heights = 0;
		for (One&amp; one : things)
		{
			all.push_back({ &amp;one, MoveBox(thingOf(one), seconds) });
			heights += thingOf(one).size.y;
		}
		if (heights > 0) { high = std::max(1.0f, 2 * heights / static_cast&lt;float&gt;(all.size())); }
</xsl:otherwise></xsl:choose>		rows.resize(1 + static_cast&lt;std::size_t&gt;(windowHeight / high));
		for (std::size_t each = 0; each &lt; all.size(); ++each)
		{
			for (std::size_t row = rowAt(all[each].reach.top); row &lt;= rowAt(all[each].reach.bottom); ++row) { rows[row].push_back(each); }
		}
	}

	// Those near enough to touch that one, in their own order.
	std::vector&lt;std::reference_wrapper&lt;One&gt;&gt; to(const Thing&amp; one) const
	{
		const MoveBox its(one, seconds);
		std::vector&lt;std::size_t&gt; numbers;
		for (std::size_t row = rowAt(its.top); row &lt;= rowAt(its.bottom); ++row)
		{
			for (const std::size_t each : rows[row])
			{
				if (its.meets(all[each].reach)) { numbers.push_back(each); }
			}
		}
		// one in several of the rows is there once
		std::sort(numbers.begin(), numbers.end());
		numbers.erase(std::unique(numbers.begin(), numbers.end()), numbers.end());
		std::vector&lt;std::reference_wrapper&lt;One&gt;&gt; found;
		for (const std::size_t each : numbers) { found.push_back(*all[each].one); }
		return found;
	}

private:
	struct Entry
	{
		One* one;
		MoveBox reach;
	};

	// What is past the window is in the row at that side.
	std::size_t rowAt(float place) const { return static_cast&lt;std::size_t&gt;(std::clamp(place / high, 0.0f, static_cast&lt;float&gt;(rows.size() - 1))); }

	float seconds;
	float high = windowHeight;
	std::vector&lt;Entry&gt; all;
	std::vector&lt;std::vector&lt;std::size_t&gt;&gt; rows;
};
</xsl:if><xsl:if test="$by-tiles and $touches">
// Some things, those that stand on tiles as big as most of them are: one is looked at
// with what stands on the tiles under it and with what moves, and not with all. The
// tiles are kept from look to look: only what began to move, came or went changes them.
template &lt;typename Things&gt;
class Nearby
{
public:
	using One = typename Things::value_type;

	void look(Things&amp; things, float howLong)
	{
		seconds = howLong;
		movers.clear();
		if (tiles.empty()) { layTiles(things); }
		for (std::size_t each = things.size(); each &lt; all.size(); ++each) { takeUp(each); }
		all.resize(things.size());
		std::size_t number = 0;
		for (One&amp; one : things)
		{
			const Thing&amp; thing = thingOf(one);
			Entry&amp; entry = all[number];
			entry.one = &amp;one;
			const bool moves = <xsl:call-template name="motion"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template> != sf::Vector2f{}<xsl:if test="$swinging"> || thing.spin != 0</xsl:if>;
			if (moves || !entry.stands || entry.position != thing.position || entry.size != thing.size)
			{
				takeUp(number);
				entry.reach.emplace(thing, seconds);
				if (moves) { movers.push_back(number); }
				else { putDown(number, thing); }
			}
			++number;
		}
	}

	// Those near enough to touch that one, in their own order.
	std::vector&lt;std::reference_wrapper&lt;One&gt;&gt; to(const Thing&amp; one) const
	{
		const MoveBox its(one, seconds);
		std::vector&lt;std::size_t&gt; numbers;
		const auto look = [&amp;](std::size_t each)
		{
			if (its.meets(*all[each].reach)) { numbers.push_back(each); }
		};
		for (const std::size_t under : tilesUnder(its)) { std::for_each(tiles[under].begin(), tiles[under].end(), look); }
		std::for_each(movers.begin(), movers.end(), look);
		// one on several of the tiles is there once
		std::sort(numbers.begin(), numbers.end());
		numbers.erase(std::unique(numbers.begin(), numbers.end()), numbers.end());
		std::vector&lt;std::reference_wrapper&lt;One&gt;&gt; found;
		for (const std::size_t each : numbers) { found.push_back(*all[each].one); }
		return found;
	}

private:
	struct Entry
	{
		One* one = nullptr;
		bool stands = false; // on the tiles, there and that big
		sf::Vector2f position;
		sf::Vector2f size;
		std::optional&lt;MoveBox&gt; reach;
	};

	// As big as the most of them are.
	void layTiles(Things&amp; things)
	{
		int most = 0;
		for (One&amp; one : things)
		{
			const sf::Vector2f size = thingOf(one).size;
			const auto times = static_cast&lt;int&gt;(std::count_if(things.begin(), things.end(), [&amp;](const One&amp; other) { return thingOf(other).size == size; }));
			if (times &lt;= most) { continue; }
			most = times;
			tile = { std::max(1.0f, size.x), std::max(1.0f, size.y) };
		}
		columns = 1 + static_cast&lt;int&gt;(windowWidth / tile.x);
		rows = 1 + static_cast&lt;int&gt;(windowHeight / tile.y);
		tiles.resize(static_cast&lt;std::size_t&gt;(columns * rows));
	}

	void putDown(std::size_t each, const Thing&amp; thing)
	{
		all[each].stands = true;
		all[each].position = thing.position;
		all[each].size = thing.size;
		for (const std::size_t under : tilesUnder(*all[each].reach)) { tiles[under].push_back(each); }
	}

	void takeUp(std::size_t each)
	{
		if (!std::exchange(all[each].stands, false)) { return; }
		for (const std::size_t under : tilesUnder(*all[each].reach)) { std::erase(tiles[under], each); }
	}

	// What is past the window is on the tiles at its sides.
	std::vector&lt;std::size_t&gt; tilesUnder(const MoveBox&amp; reach) const
	{
		const auto at = [](float place, float length, int most) { return static_cast&lt;int&gt;(std::clamp(place / length, 0.0f, static_cast&lt;float&gt;(most - 1))); };
		std::vector&lt;std::size_t&gt; under;
		for (int row = at(reach.top, tile.y, rows); row &lt;= at(reach.bottom, tile.y, rows); ++row)
		{
			for (int column = at(reach.left, tile.x, columns); column &lt;= at(reach.right, tile.x, columns); ++column)
			{
				under.push_back(static_cast&lt;std::size_t&gt;(row * columns + column));
			}
		}
		return under;
	}

	float seconds = 0;
	sf::Vector2f tile{ windowWidth, windowHeight };
	int columns = 1;
	int rows = 1;
	std::vector&lt;Entry&gt; all;
	std::vector&lt;std::size_t&gt; movers;
	std::vector&lt;std::vector&lt;std::size_t&gt;&gt; tiles;
};
</xsl:if></xsl:template>
</xsl:stylesheet>
