<?xml version="1.0" encoding="UTF-8"?>
<!-- nearby.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- <nearby>: how what is near enough to touch is found, where some things are looked at
     with some others: by a grid of cells or in a sorted list, asked for those near one.
     Named `pairs`, or not at all, each is looked at with every other (collision.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    xmlns:str="http://exslt.org/strings"
    extension-element-prefixes="exsl str">

  <xsl:variable name="by-grid" select="/game/physics/nearby/@method = 'grid'" />
  <xsl:variable name="by-list" select="/game/physics/nearby/@method = 'sorted'" />

  <!-- The loops that look at what touches, those over some things within others made to
       go over the near ones alone. -->
  <xsl:template name="near-loops">
    <xsl:param name="touched" />
    <xsl:param name="seconds" />
    <xsl:choose>
      <xsl:when test="not($by-grid or $by-list)"><xsl:value-of select="$touched" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="found">
          <xsl:for-each select="str:tokenize($touched, '&#10;')">
            <xsl:variable name="its" select="substring-before(substring-after(., ' : '), ')')" />
            <xsl:choose>
              <xsl:when test="starts-with(., '&#9;&#9;&#9;for (') and starts-with(preceding-sibling::*[1], '&#9;&#9;&#9;for (') and not(contains($its, '{'))">
                <line of="{$its}" by="near{translate(substring($its, 1, 1), 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')}{translate(substring($its, 2), '.', '')}" one="{substring-before(substring-after(substring-after(following-sibling::*[2], 'touches.between'), '('), ',')}"><xsl:value-of select="substring-before(., ' : ')" /></line>
              </xsl:when>
              <xsl:otherwise><line><xsl:value-of select="." /></line></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
        </xsl:variable>
        <xsl:for-each select="exsl:node-set($found)/line[@by][not(@by = preceding-sibling::line/@by)]">
          <xsl:value-of select="concat('&#9;&#9;&#9;const Nearby ', @by, '(', @of, ', ', $seconds, ');&#10;')" />
        </xsl:for-each>
        <xsl:for-each select="exsl:node-set($found)/line">
          <xsl:value-of select="." />
          <xsl:if test="@by"><xsl:value-of select="concat(' : ', @by, '.to(', @one, '))')" /></xsl:if>
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="nearby-verbs"><xsl:if test="($by-grid or $by-list) and $touches">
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
</xsl:if></xsl:template>
</xsl:stylesheet>
