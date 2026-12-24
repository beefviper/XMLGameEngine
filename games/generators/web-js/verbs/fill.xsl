<?xml version="1.0" encoding="UTF-8"?>
<!-- fill.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <fill object="mown" class="cut" />: the line a thing has drawn, and every patch it
     shuts off with nothing in it, are made into more of a kind. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map//collision/fill | map//action/fill" mode="knows">
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:if test="not($map/group[not(group)]/@name = @object)">with what is not on its map</xsl:if>
    <xsl:if test="@class and not($map/group[not(group)]/@class = @class)">of a line that is not on its map</xsl:if>
  </xsl:template>
  <xsl:template match="fill/@object | fill/@class" mode="knows" />

  <xsl:template match="fill" mode="do">
    <xsl:param name="it" />
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:variable name="made" select="$map/group[@name = current()/@object]" />
    <xsl:value-of select="concat('fill(', $it, ', ')" /><xsl:apply-templates select="$made" mode="maker-name" /><xsl:text>, </xsl:text>
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$map/*[@class = $made/@class] | $made" /></xsl:call-template>
    <xsl:if test="@class"><xsl:text>, </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$map/group[@class = current()/@class]" /></xsl:call-template></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="fill" mode="function-of"><xsl:text>
// The line a thing has drawn and the cell it stands in are made into wall, and so
// is every patch that they and the wall shut in with nothing in it.
function fill(thing, makeWall, walls, line = []) {
  const { map } = thing;
  const cells = map.rows.map(letters => [...letters].fill('nothing'));
  const mark = (each, what) => { cells[each.row - 1][each.column - 1] = what; };
  for (const each of map.things.flat()) if (each !== thing) mark(each, 'something');
  mark(thing, 'line');
  for (const each of line) mark(each, 'line');
  for (const each of walls) mark(each, 'wall');

  const filled = [];
  cells.forEach((row, down) => row.forEach((what, across) => {
    if (what === 'line') filled.push([across, down]);
    if (what !== 'nothing') return;
    const patch = [];
    const next = [[across, down]];
    let empty = true;
    while (next.length) {
      const [x, y] = next.pop();
      const there = cells[y]?.[x];
      if (there === 'something') empty = false;
      else if (there !== 'nothing') continue;
      cells[y][x] = 'seen';
      patch.push([x, y]);
      next.push([x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]);
    }
    if (empty) filled.push(...patch);
  }));

  </xsl:text><xsl:choose><xsl:when test="$gathered">despawnAll(line);</xsl:when><xsl:otherwise>line.length = 0;</xsl:otherwise></xsl:choose><xsl:text>
  for (const [across, down] of filled) </xsl:text>
    <xsl:choose>
      <xsl:when test="$demo and $chances"><xsl:text>{
    if (demoPlaying) random(); // one was drawn for each as the demo was played
    putInCell(makeWall(), map, across + 1, down + 1);
  }</xsl:text></xsl:when>
      <xsl:otherwise>putInCell(makeWall(), map, across + 1, down + 1);</xsl:otherwise>
    </xsl:choose>
    <xsl:text>
}
</xsl:text></xsl:template>
</xsl:stylesheet>
