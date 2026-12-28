<?xml version="1.0" encoding="UTF-8"?>
<!-- settle.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <settle>: a shape is no more, and its blocks stay where they are, loose. Then the
     map's <checks> are asked: every full row, or every line of so many alike, with
     what is done to it; a <connects> of so many finds patches, each beside the next.
     A <fall> in it lets what is loose drop first. <clear> takes them out, <collapse> brings all above a row
     down one, <fall> lets each drop as far as it can. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/group[shape]//settle" mode="knows" />
  <xsl:template match="settle" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('settle(', $it, ');')" /></xsl:template>

  <xsl:template match="settle/fall[not(node())]" mode="knows">
    <xsl:choose>
      <xsl:when test="$joined">where some are joined</xsl:when>
      <xsl:when test="$pieced//settle[not(fall)]">here and not there</xsl:when>
      <xsl:when test="@class and $piece-blocks[not(ancestor-or-self::*[@class][1]/@class = current()/@class)]">of only some of what lies there</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="settle/fall/@class" mode="knows" />

  <xsl:template match="map/checks" mode="knows"><xsl:if test="not(../group/shape)">of a map with no shapes</xsl:if></xsl:template>
  <xsl:template match="checks/full | checks/line | checks/connects[atleast]" mode="knows">
    <xsl:choose>
      <xsl:when test="not(clear)">that takes nothing away</xsl:when>
      <xsl:when test="@class and $piece-blocks[not(ancestor-or-self::*[@class][1]/@class = current()/@class)]">of only some of what lies there</xsl:when>
      <xsl:when test="not(self::full) and not(number(atleast) &gt; 1)">of a number worked out</xsl:when>
      <xsl:when test="self::connects and ../../cells/*">in cells that are not square</xsl:when>
      <xsl:when test="alike[not(@variable)] or alike and $piece-blocks[not(ancestor-or-self::group/variables/variable/@name = current()/alike/@variable)]">alike in what some do not have</xsl:when>
      <xsl:when test="not(self::full) and collapse or self::full and fall">with what is of another check</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="connects/atleast | connects/alike | connects/alike/@variable | connects/clear | connects/fall" mode="knows" />
  <xsl:template match="checks/*/@class | line/atleast | line/straight | line/alike | line/alike/@variable | full/clear | line/clear | full/collapse | line/fall" mode="knows" />
  <xsl:template match="line/fall/@class | connects/fall/@class" mode="knows"><xsl:if test="not(. = $piece-blocks/ancestor-or-self::group/@class)">of a class that nothing there has</xsl:if></xsl:template>

  <xsl:variable name="falls-on-settling" select="$pieced//settle/fall" />
  <xsl:variable name="checks" select="$pieced/../checks" />
  <xsl:variable name="joined" select="$piece-blocks[ancestor-or-self::group/joins]" />
  <xsl:variable name="ask-checks"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('check ', $pieced/../@name)" /></xsl:call-template></xsl:variable>

  <xsl:template match="settle" mode="function-of">
    <xsl:value-of select="concat('&#10;// A ', $shape-one, ' is no more, and its blocks lie loose where they are.&#10;function settle(', $shape-one, ') {&#10;  for (const block of ', $shape-one, '.blocks) block.shape = undefined;&#10;  ', $shape-one, '.gone = true;&#10;  ', $shape-list, '.splice(', $shape-list, '.indexOf(', $shape-one, '), 1);&#10;')" />
    <xsl:if test="$falls-on-settling"><xsl:value-of select="concat('  fall(', $shape-home, ');&#10;')" /></xsl:if>
    <xsl:if test="$checks"><xsl:value-of select="concat('  ', $ask-checks, '();&#10;')" /></xsl:if>
    <xsl:text>}&#10;</xsl:text>
    <xsl:if test="$checks or $falls-on-settling">
      <xsl:text>
// What lies loose in a map: all that is no block of a shape still falling.
function looseIn(map) {
  return map.things.flat().filter(thing =&gt; thing.map === map &amp;&amp; !thing.shape);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$checks">
      <xsl:value-of select="concat('&#10;// What there is to clear once something has settled.&#10;function ', $ask-checks, '() {&#10;')" />
      <xsl:for-each select="$checks/*">
        <xsl:variable name="found"><xsl:choose><xsl:when test="self::full">full</xsl:when><xsl:when test="self::connects">patches</xsl:when><xsl:otherwise>lines</xsl:otherwise></xsl:choose></xsl:variable>
        <xsl:choose>
          <xsl:when test="self::full">
            <xsl:value-of select="concat('  // from the bottom up, and a row brought down is asked about again&#10;  for (let row = ', $shape-home, '.rows.length; row &gt;= 1;) {&#10;    const full = looseIn(', $shape-home, ').filter(thing =&gt; thing.row === row);&#10;    if (full.length &lt; ', $shape-home, '.rows[0].length) {&#10;      row -= 1;&#10;      continue;&#10;    }&#10;')" />
          </xsl:when>
          <xsl:when test="self::connects">
            <xsl:value-of select="concat('  // what drops can make new patches&#10;  for (let patches; (patches = patchesIn(', $shape-home, ', ', normalize-space(atleast), ')).length;) {&#10;')" />
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('  // what drops can make new lines&#10;  for (let lines; (lines = linesIn(', $shape-home, ', ', normalize-space(atleast), ')).length;) {&#10;')" />
          </xsl:otherwise>
        </xsl:choose>
        <xsl:for-each select="*[not(self::atleast or self::straight or self::alike)]">
          <xsl:text>    </xsl:text>
          <xsl:choose>
            <xsl:when test="self::clear"><xsl:value-of select="concat('clear(', $found, ');')" /></xsl:when>
            <xsl:when test="self::collapse"><xsl:value-of select="concat('collapse(', $shape-home, ', row);')" /></xsl:when>
            <xsl:when test="self::fall">
              <xsl:value-of select="concat('fall(', $shape-home)" />
              <xsl:variable name="falling" select="$piece-blocks[ancestor-or-self::*[@class][1]/@class = current()/@class]" />
              <xsl:if test="@class and count($falling) != count($piece-blocks)"><xsl:text>, </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$falling" /></xsl:call-template></xsl:if>
              <xsl:text>);</xsl:text>
            </xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="do" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>  }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
      <xsl:for-each select="$checks/line[1] | $checks/connects[1]">
        <xsl:variable name="alike"><xsl:choose>
          <xsl:when test="alike"><xsl:call-template name="field-name"><xsl:with-param name="name" select="alike/@variable" /></xsl:call-template></xsl:when>
          <xsl:when test="$piece-blocks[@any or @told]">look</xsl:when>
          <xsl:otherwise>list</xsl:otherwise>
        </xsl:choose></xsl:variable>
        <xsl:if test="self::connects"><xsl:value-of select="concat('&#10;// All that is in a patch of so many or more that are alike, each beside the next.&#10;function patchesIn(map, count) {&#10;  const loose = new Set(looseIn(map));&#10;  const found = [];&#10;  for (const first of loose) {&#10;    loose.delete(first);&#10;    const patch = [first];&#10;    for (const thing of patch) {&#10;      for (const next of loose) {&#10;        const apart = Math.abs(next.column - thing.column) + Math.abs(next.row - thing.row);&#10;        if (apart !== 1 || next.', $alike, ' !== first.', $alike, ') continue;&#10;        loose.delete(next);&#10;        patch.push(next);&#10;      }&#10;    }&#10;    if (patch.length &gt;= count) found.push(...patch);&#10;  }&#10;  return found;&#10;}&#10;')" /></xsl:if>
        <xsl:if test="self::line"><xsl:value-of select="concat('&#10;// All that is in a line with so many or more that are alike, across', substring(' or down', 1, 8 * boolean(straight)), substring(', down or on a slant', 1, 20 * not(straight)), '.&#10;function linesIn(map, count) {&#10;  const loose = new Map(looseIn(map).map(thing =&gt; [String([thing.column, thing.row]), thing]));&#10;  const found = new Set();&#10;  for (const first of loose.values()) {&#10;    for (const [across, down] of [[1, 0], [0, 1]', substring(', [1, 1], [1, -1]', 1, 17 * not(straight)), ']) {&#10;      const line = [];&#10;      for (let next = first; next?.', $alike, ' === first.', $alike, ';) {&#10;        line.push(next);&#10;        next = loose.get(String([next.column + across, next.row + down]));&#10;      }&#10;      if (line.length &gt;= count) line.forEach(thing =&gt; found.add(thing));&#10;    }&#10;  }&#10;  return [...found];&#10;}&#10;')" /></xsl:if>
      </xsl:for-each>
      <xsl:variable name="list"><xsl:choose><xsl:when test="count($piece-blocks) = 1"><xsl:apply-templates select="$piece-blocks" mode="called" /></xsl:when><xsl:otherwise>thing.list</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:text>&#10;function clear(things) {&#10;  for (const thing of things) </xsl:text>
      <xsl:choose>
        <xsl:when test="$joined"><xsl:value-of select="concat('{&#10;    ', $list, '.splice(', $list, '.indexOf(thing), 1);&#10;    // what it was joined to is alone now&#10;    thing.mates?.splice(thing.mates.indexOf(thing), 1);&#10;  }&#10;}&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($list, '.splice(', $list, '.indexOf(thing), 1);&#10;}&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$checks//collapse"><xsl:text>
// All above a row comes down one.
function collapse(map, row) {
  for (const thing of looseIn(map)) if (thing.row &lt; row) putInCell(thing, map, thing.column, thing.row + 1);
}
</xsl:text></xsl:if>
    </xsl:if>
    <xsl:if test="$checks//fall or $falls-on-settling"><xsl:call-template name="falling" /></xsl:if>
  </xsl:template>

  <xsl:template name="falling">
    <xsl:choose>
      <xsl:when test="$joined"><xsl:text>
// These drop as far as they can, those that are joined together, until nothing moves.
function fall(map, things) {
  const loose = looseIn(map).filter(thing =&gt; things.includes(thing));
  for (let moved = true; moved;) {
    moved = false;
    for (const { mates } of loose) {
      const fits = ({ column, row }) =&gt; {
        const under = inCell(map, column, row + 1);
        return row &lt; map.rows.length &amp;&amp; (!under || mates.includes(under));
      };
      while (mates.every(fits)) {
        for (const mate of mates) putInCell(mate, map, mate.column, mate.row + 1);
        moved = true;
      }
    }
  }
}
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>
// All that is loose drops as far as it can, the lowest first.
function fall(map) {
  for (const thing of looseIn(map).sort((one, other) =&gt; other.row - one.row)) {
    while (thing.row &lt; map.rows.length &amp;&amp; !inCell(map, thing.column, thing.row + 1)) putInCell(thing, map, thing.column, thing.row + 1);
  }
}
</xsl:text></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
