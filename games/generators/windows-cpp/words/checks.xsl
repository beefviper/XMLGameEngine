<?xml version="1.0" encoding="UTF-8"?>
<!-- checks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- The <checks> of a map, asked when something settles in it: checkBoard(). <full>
     finds each row with something of a class in every cell, from the bottom up;
     what it says to do then is done once for each. <line> finds every line of so
     many alike, of the same look or the same <alike variable="..." />, does what it
     says for all of them at once, and looks again at what that left. A <connects> of so
     many does the same with patches of them, each beside the next. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="checked" select="$maps[checks/*[not(self::line[take])]]" />

  <xsl:template match="map[group/shape]/checks | checks/full | checks/full/@class | full/clear[not(* or @*)] | full/collapse[not(* or @*)]" mode="knows" />
  <xsl:template match="checks/full" mode="knows" priority="2"><xsl:if test="count(ancestor::map/group[not(shape)][not(current()/@class) or @class = current()/@class]) != 1">of several kinds of things</xsl:if></xsl:template>
  <xsl:template match="full/collapse" mode="knows" priority="2"><xsl:if test="not(../clear)">of a row that is not cleared</xsl:if></xsl:template>

  <xsl:template match="map[group/shape]/checks/line | checks/line/@class | line/atleast[number(.) = number(.)] | line/straight | line/alike | line/alike/@variable | line/clear[not(* or @*)] | line/fall[not(*)] | line/fall/@class" mode="knows" />
  <xsl:template match="connects[atleast]/@class | connects/atleast[number(.) = number(.)] | connects/alike | connects/alike/@variable | connects/clear[not(* or @*)] | connects/fall[not(*)] | connects/fall/@class" mode="knows" />
  <xsl:template match="map[group/shape]/checks/line | map[group/shape]/checks/connects[atleast]" mode="knows" priority="1">
    <xsl:variable name="lying" select="ancestor::map/group[not(shape)][not(current()/@class) or @class = current()/@class]" />
    <xsl:choose>
      <xsl:when test="count(../line | ../connects) != 1">beside another</xsl:when>
      <xsl:when test="ancestor::map/cells/*">in cells that are not square</xsl:when>
      <xsl:when test="not($lying)">of things that are not there</xsl:when>
      <xsl:when test="$lying[2] and not(alike)">of several kinds of things, and not what is alike in them</xsl:when>
      <xsl:when test="alike and $lying[not(variables/variable/@name = current()/alike/@variable)]">of a number they do not have</xsl:when>
      <xsl:when test="not(clear) or count(*[not(self::atleast or self::straight or self::alike)][1] | clear[1]) != 1">that is not cleared first</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="line/fall | connects/fall | settle/fall" mode="knows" priority="1"><xsl:if test="count(ancestor::map/group[not(shape)][not(current()/@class) or @class = current()/@class]) != 1">of several kinds of things</xsl:if></xsl:template>

  <xsl:key name="falls" match="checks/line/fall | checks/connects/fall | settle/fall" use="concat(generate-id(ancestor::map), @class)" />
  <xsl:variable name="fallen" select="$maps/group[not(shape)][key('falls', concat(generate-id(..), @class)) or key('falls', generate-id(..))]" />
  <xsl:template match="map" mode="check-name"><xsl:text>check</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template name="check-names"><xsl:for-each select="$checked"><xsl:text>&#9;&#9;void </xsl:text><xsl:apply-templates select="." mode="check-name" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="$fallen"><xsl:text>&#9;&#9;void fall</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="check-functions">
    <xsl:for-each select="$checked">
      <xsl:text>&#10;&#9;void Game::</xsl:text><xsl:apply-templates select="." mode="check-name" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:apply-templates select="checks[../group/moves]" mode="check-board" />
      <xsl:apply-templates select="checks[not(../group/moves)]/*" mode="check" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$fallen">
      <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="all"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:variable name="map"><xsl:apply-templates select=".." mode="field" /></xsl:variable>
      <xsl:choose>
      <xsl:when test="joins">
        <xsl:variable name="by"><xsl:apply-templates select="." mode="joined-by" /></xsl:variable>
        <xsl:text>
	// Each as far down as there is room for it and what it is joined to, again
	// and again until none has any.
	void Game::fall</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>()
	{
		for (bool fell = true; fell;)
		{
			fell = false;
			for (</xsl:text><xsl:value-of select="concat($type, '&amp; ', $one, ' : ', $all, ')')" /><xsl:text>
			{
				const auto isJoined = [&amp;](const </xsl:text><xsl:value-of select="concat($type, '&amp; other) { return !other.gone &amp;&amp; other.', $by, ' == ', $one, '.', $by, '; };')" /><xsl:text>
				const auto hasRoom = [&amp;](const </xsl:text><xsl:value-of select="$type" /><xsl:text>&amp; other)
				{
					const Cell below = beside(other.cell, Side::Bottom);
					const </xsl:text><xsl:value-of select="concat($type, '* under = inCell(', $all, ', below);')" /><xsl:text>
					return !isJoined(other) || (under ? isJoined(*under) : </xsl:text><xsl:value-of select="concat($map, '.has(below) &amp;&amp; !taken(', $map, ', below));')" /><xsl:text>
				};
				while (</xsl:text><xsl:value-of select="concat('!', $one, '.gone &amp;&amp; std::all_of(', $all, '.begin(), ', $all, '.end(), hasRoom))')" /><xsl:text>
				{
					for (</xsl:text><xsl:value-of select="concat($type, '&amp; other : ', $all, ') { if (isJoined(other)) { putInCell(other, ', $map)" /><xsl:text>, beside(other.cell, Side::Bottom)); } }
					fell = true;
				}
			}
		}
	}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>
      <xsl:text>
	// Each as far down as there is room, again and again until none has any.
	void Game::fall</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>()
	{
		for (bool fell = true; fell;)
		{
			fell = false;
			for (</xsl:text><xsl:value-of select="concat($type, '&amp; ', $one, ' : ', $all, ')')" /><xsl:text>
			{
				const auto below = [&amp;] { return beside(</xsl:text><xsl:value-of select="$one" /><xsl:text>.cell, Side::Bottom); };
				while (</xsl:text><xsl:value-of select="concat('!', $one, '.gone &amp;&amp; ', $map, '.has(below()) &amp;&amp; !taken(', $map, ', below()))')" /><xsl:text>
				{
					putInCell(</xsl:text><xsl:value-of select="concat($one, ', ', $map)" /><xsl:text>, below());
					fell = true;
				}
			}
		}
	}
</xsl:text>
      </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="line | connects[atleast]" mode="check">
    <xsl:variable name="line" select="." />
    <xsl:variable name="map"><xsl:apply-templates select="ancestor::map" mode="field" /></xsl:variable>
    <xsl:variable name="groups" select="ancestor::map/group[not(shape)][not(current()/@class) or @class = current()/@class]" />
    <xsl:variable name="lines"><xsl:value-of select="concat(substring('cellsInLines(', 1, 13 * boolean(self::line)), substring('cellsInPatches(', 1, 15 * boolean(self::connects)), $map, ', ', normalize-space(atleast), ', kindAt', substring(', true', 1, 6 * boolean(straight)), ')')" /></xsl:variable>
    <xsl:text>&#9;&#9;const auto kindAt = [this](Cell spot) -> std::optional&lt;</xsl:text>
    <xsl:choose>
      <xsl:when test="alike"><xsl:for-each select="$groups[1]/variables/variable[@name = current()/alike/@variable]"><xsl:variable name="count"><xsl:apply-templates select="." mode="is-count" /></xsl:variable><xsl:value-of select="concat(substring('int', 1, 3 * ($count != '')), substring('float', 1, 5 * ($count = '')))" /></xsl:for-each></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$groups[1]" mode="type" />::Look</xsl:otherwise>
    </xsl:choose>
    <xsl:text>&gt;&#10;&#9;&#9;{&#10;</xsl:text>
    <xsl:for-each select="$groups">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;&#9;if (const auto* ', $one, ' = inCell(')" /><xsl:apply-templates select="." mode="field" /><xsl:text>, spot)) { return </xsl:text>
      <xsl:choose>
        <xsl:when test="$line/alike"><xsl:value-of select="concat($one, '-&gt;')" /><xsl:for-each select="variables/variable[@name = $line/alike/@variable]"><xsl:call-template name="member-name" /></xsl:for-each></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($one, '-&gt;look')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>; }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;&#9;&#9;return std::nullopt;&#10;&#9;&#9;};&#10;</xsl:text>
    <xsl:value-of select="concat('&#10;&#9;&#9;// every ', substring('line', 1, 4 * boolean(self::line)), substring('patch', 1, 5 * boolean(self::connects)), ' there is, and then those that what is left makes&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (std::vector&lt;Cell&gt; found = ', $lines, '; !found.empty(); found = ', $lines, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:for-each select="*[not(self::atleast or self::straight or self::alike)]">
      <xsl:choose>
        <xsl:when test="self::clear">
          <xsl:for-each select="$groups">
            <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
            <xsl:value-of select="concat('&#9;&#9;&#9;for (const Cell spot : found) { if (auto* ', $one, ' = inCell(')" /><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(', spot)) { despawn(*', $one, '); } }&#10;')" />
          </xsl:for-each>
        </xsl:when>
        <xsl:when test="self::fall"><xsl:text>&#9;&#9;&#9;fall</xsl:text><xsl:apply-templates select="ancestor::map/group[not(shape)][not(current()/@class) or @class = current()/@class]" mode="titles" /><xsl:text>();&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="check-verbs">
    <xsl:if test="$checked[not(group/moves)]/checks/line"><xsl:text>
// The cells in a line of so many or more of one kind: across, down and, but for
// the straight ones, on a slant. The kind in a cell, if any, is what kindAt() says.
template &lt;typename KindAt&gt;
std::vector&lt;Cell&gt; cellsInLines(const Map&amp; map, std::size_t many, const KindAt&amp; kindAt, bool straight = false)
{
	std::vector&lt;Cell&gt; found;
	for (const Cell way : { Cell{ 1, 0 }, Cell{ 0, 1 }, Cell{ 1, 1 }, Cell{ 1, -1 } })
	{
		if (straight &amp;&amp; way.column != 0 &amp;&amp; way.row != 0) { continue; }
		for (Cell first{ 1, 1 }; map.has(first); first = map.has(beside(first, Side::Right)) ? beside(first, Side::Right) : Cell{ 1, first.row + 1 })
		{
			const auto kind = kindAt(first);
			if (!kind || kindAt(first - way) == kind) { continue; } // nothing, or not where a line begins
			std::vector&lt;Cell&gt; line;
			for (Cell cell = first; kindAt(cell) == kind; cell = cell + way) { line.push_back(cell); }
			if (line.size() &gt;= many) { found.insert(found.end(), line.begin(), line.end()); }
		}
	}
	return found;
}
</xsl:text></xsl:if>
    <xsl:if test="$checked/checks/connects[atleast]"><xsl:text>
// The cells in a patch of so many or more of one kind, each beside the next, round
// any corner. The kind in a cell, if any, is what kindAt() says.
template &lt;typename KindAt&gt;
std::vector&lt;Cell&gt; cellsInPatches(const Map&amp; map, std::size_t many, const KindAt&amp; kindAt)
{
	std::vector&lt;Cell&gt; found;
	std::vector&lt;Cell&gt; seen;
	for (Cell first{ 1, 1 }; map.has(first); first = map.has(beside(first, Side::Right)) ? beside(first, Side::Right) : Cell{ 1, first.row + 1 })
	{
		const auto kind = kindAt(first);
		const auto isSeen = [&amp;seen](Cell cell) { return std::find(seen.begin(), seen.end(), cell) != seen.end(); };
		if (!kind || isSeen(first)) { continue; }
		const std::size_t begins = seen.size();
		seen.push_back(first);
		for (std::size_t next = begins; next &lt; seen.size(); ++next)
		{
			for (const Side side : { Side::Left, Side::Right, Side::Top, Side::Bottom })
			{
				const Cell cell = beside(seen[next], side);
				if (kindAt(cell) == kind &amp;&amp; !isSeen(cell)) { seen.push_back(cell); }
			}
		}
		if (seen.size() - begins &gt;= many) { found.insert(found.end(), seen.begin() + static_cast&lt;std::ptrdiff_t&gt;(begins), seen.end()); }
	}
	return found;
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template match="full" mode="check">
    <xsl:variable name="group" select="ancestor::map/group[not(shape)][not(current()/@class) or @class = current()/@class]" />
    <xsl:variable name="type"><xsl:apply-templates select="$group" mode="type" /></xsl:variable>
    <xsl:variable name="one"><xsl:apply-templates select="$group" mode="one" /></xsl:variable>
    <xsl:variable name="all"><xsl:apply-templates select="$group" mode="field" /></xsl:variable>
    <xsl:variable name="map"><xsl:apply-templates select="ancestor::map" mode="field" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;// each full row, from the bottom up', substring('; the one that comes down in its place is looked at too', 1, 99 * boolean(collapse)), '&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (int row = static_cast&lt;int&gt;(', $map, '.rows.size()); row &gt;= 1;)')" />
    <xsl:text>
		{
			const auto inRow = [row](const Thing&amp; each) { return each.cell.row == row &amp;&amp; !each.gone; };
			if (std::count_if(</xsl:text><xsl:value-of select="concat($all, '.begin(), ', $all, '.end(), inRow) &lt; ', ancestor::map/columns)" /><xsl:text>)
			{
				--row;
				continue;
			}
</xsl:text>
    <xsl:for-each select="*">
      <xsl:choose>
        <xsl:when test="self::clear"><xsl:value-of select="concat('&#9;&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $all, ') { if (inRow(', $one, ')) { despawn(', $one, '); } }&#10;')" /></xsl:when>
        <xsl:when test="self::collapse"><xsl:value-of select="concat('&#9;&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $all, ') { if (', $one, '.cell.row &lt; row) { putInCell(', $one, ', ', $map, ', beside(', $one, '.cell, Side::Bottom)); } }&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="not(clear)">&#9;&#9;&#9;--row;&#10;</xsl:if>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
