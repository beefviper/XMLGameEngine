<?xml version="1.0" encoding="UTF-8"?>
<!-- go.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <go direction="up">speed</go>: from now on it steps that way, so many cells a
     second (cells.xsl has the steps). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/object/actions/action/go | go/@direction" mode="knows" />
  <!-- a turn refused stops the action there -->
  <xsl:template match="action/go[following-sibling::*]" mode="knows" priority="2">with something after it</xsl:template>

  <!-- go(head, Side::Up, status.speed); -->
  <xsl:template match="go" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('go(', $thing, ', Side::')" />
    <xsl:choose>
      <xsl:when test="@direction = 'left'">Left</xsl:when>
      <xsl:when test="@direction = 'right'">Right</xsl:when>
      <xsl:when test="@direction = 'up'">Top</xsl:when>
      <xsl:otherwise>Bottom</xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="go" mode="verb"><xsl:choose><xsl:when test="$walkers">
// Goes that way from now on: at once when that is where it came from, else at the
// first tile where it can.
inline void go(Thing&amp; walker, Side way, float speed)
{
	walker.walk.told = Walk::Told::Go;
	walker.walk.speed = speed;
	walker.walk.wish = way;
}
</xsl:when><xsl:otherwise>
// Something that steps from cell to cell by itself once told to: which way, how
// many seconds from step to step, and how long until the next.
struct Goer : Thing
{
	bool going = false;
	Side way = Side::Right;
	float every = 0;
	float wait = 0;
<xsl:if test="$chains">	std::vector&lt;Thing*&gt; links; // what follows it, the nearest first
</xsl:if><xsl:if test="//grow">	int growing = 0; // links still to come
</xsl:if>};

// The next cell that way.
inline Cell beside(Cell cell, Side way)
{
	switch (way)
	{
	case Side::Left: return { cell.column - 1, cell.row };
	case Side::Right: return { cell.column + 1, cell.row };
	case Side::Top: return { cell.column, cell.row - 1 };
	default: return { cell.column, cell.row + 1 };
	}
}

// Goes on that way, so many cells a second<xsl:if test="$chains">, but never straight back into what
// follows it</xsl:if>.
inline void go(Goer&amp; goer, Side way, float speed)
{
<xsl:if test="$chains">	if (!goer.links.empty() &amp;&amp; goer.links.front()->cell == beside(goer.cell, way)) { return; }
</xsl:if>	goer.every = 1 / speed;
	if (!goer.going || goer.wait > goer.every) { goer.wait = goer.every; }
	goer.going = true;
	goer.way = way;
}

// Whether its next step is due, and if so the wait for the one after begins.
inline bool due(Goer&amp; goer)
{
	if (!goer.going || goer.wait > slack) { return false; }
	goer.wait += goer.every;
	return true;
}
<xsl:if test="$chains">
// What follows a thing: of `things` the one beside it, the one beside that, and so
// on to the last.
template &lt;typename Things>
std::vector&lt;Thing*&gt; linksOf(const Thing&amp; thing, Things&amp; things)
{
	std::vector&lt;Thing*&gt; links;
	for (const Thing* end = &amp;thing; end; end = links.back())
	{
		const auto next = std::find_if(things.begin(), things.end(), [&amp;](const Thing&amp; each)
		{
			const int apart = std::abs(each.cell.column - end->cell.column) + std::abs(each.cell.row - end->cell.row);
			return apart == 1 &amp;&amp; std::find(links.begin(), links.end(), &amp;each) == links.end();
		});
		if (next == things.end()) { break; }
		links.push_back(&amp;*next);
	}
	return links;
}

// Into a cell, each of what follows into that of the one ahead. Gives the cell the
// last of them left.
inline Cell stepInto(Goer&amp; goer, const Map&amp; map, Cell cell)
{
	Cell left = goer.cell;
	putInCell(goer, map, cell);
	for (Thing* link : goer.links)
	{
		const Cell from = link->cell;
		putInCell(*link, map, left);
		left = from;
	}
	return left;
}
</xsl:if></xsl:otherwise></xsl:choose></xsl:template>
</xsl:stylesheet>
