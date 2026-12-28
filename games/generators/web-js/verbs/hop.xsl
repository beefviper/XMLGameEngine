<?xml version="1.0" encoding="UTF-8"?>
<!-- hop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <hop>: a step into the next cell of its map, at once (takeStep, cells.xsl), or
     of a distance, so far at once, or
     with <seconds> a leap: so far through the air, touching nothing until it lands. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map//action/hop[not(node())] | map//condition/hop[not(node())] | map//collision/hop[not(node())] | map//timer/hop[not(node())]" mode="knows" />
  <xsl:template match="hop/@direction" mode="knows">
    <xsl:if test="contains(., '-') and not(../node())">to a cell that is slanting</xsl:if>
  </xsl:template>

  <xsl:template match="action/hop[seconds] | timer/hop[seconds] | condition/hop[seconds] | otherwise/hop[seconds] | hop[seconds]/seconds | hop[seconds]/arc" mode="knows">
    <xsl:if test="ancestor-or-self::hop/*[not(self::seconds or self::x or self::y or self::arc)]">with something other than how far, <xsl:text>&lt;seconds&gt; and &lt;arc&gt;</xsl:text></xsl:if>
    <xsl:if test="ancestor-or-self::hop[not(text()[normalize-space()] or x and y)]">of no distance</xsl:if>
  </xsl:template>
  <xsl:variable name="leaping" select="$kinds[ancestor-or-self::*[self::object or self::group][.//hop/seconds]]" />

  <xsl:template match="action/hop[not(seconds)][node()] | timer/hop[not(seconds)][node()] | condition/hop[not(seconds)][node()] | otherwise/hop[not(seconds)][node()] | hop/x | hop/y" mode="knows">
    <xsl:if test="ancestor-or-self::hop[not(seconds)]/*[not(self::seconds or self::x or self::y)]">with something other than how far</xsl:if>
  </xsl:template>
  <xsl:variable name="hopping" select="$kinds[ancestor-or-self::*[self::object or self::group][.//hop[node()][not(seconds or onto)]]]" />

  <!-- <onto>: to the next piece of these classes, however far -->
  <xsl:variable name="onto-maps" select="$maps[*/@class = $maps//onto/@class]" />
  <xsl:template match="map/object/actions/action/hop[onto] | map/object/actions/action/track[onto]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="*[not(self::onto)] or contains(@direction, '-')">and something else</xsl:when>
      <xsl:when test="not($board) or $onto-maps[2] or onto[not(@class = $onto-maps/group/@class)]">what is not on one map</xsl:when>
      <xsl:when test="ancestor::map[normalize-space(tile) != normalize-space($onto-maps/tile) or normalize-space(position) != normalize-space($onto-maps/position)]">on a map laid in another place</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="action/hop/onto | action/track/onto | onto/@class" mode="knows" />
  <xsl:template match="onto" mode="value"><xsl:value-of select="concat($quote, @class, $quote)" /></xsl:template>
  <xsl:template name="onto-kinds">[<xsl:for-each select="onto"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="value" /></xsl:for-each>]</xsl:template>
  <xsl:template match="hop[onto]" mode="asked" priority="3">
    <xsl:param name="it" />
    <xsl:value-of select="concat('hopOnto(', $it, ', ', $quote, @direction, $quote, ', ')" /><xsl:call-template name="onto-kinds" /><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template name="hop-onto">
    <xsl:if test="$maps//hop/onto"><xsl:text>
// Into the cell of the nearest thing of these kinds: along the row, or in the
// next row that has one, there the nearest to the column it set out from. Says whether
// there is one.
function hopOnto(thing, direction, onto) {
  const { map, column, row, setOut } = thing;
  const [across, down] = ways[direction];
  const from = down &amp;&amp; setOut?.at === cellOf(thing) ? setOut.column : column;
  const steps = to =&gt; across * (to.column - column) + down * (to.row - row);
  const [next] = </xsl:text><xsl:apply-templates select="$onto-maps" mode="called" /><xsl:text>.things.flat()
    .filter(to =&gt; onto.includes(to.kind) &amp;&amp; steps(to) &gt; 0 &amp;&amp; (down || to.row === row))
    .sort((one, two) =&gt; steps(one) - steps(two)
      || Math.abs(one.column - from) - Math.abs(two.column - from) || one.column - two.column);
  thing.setOut = down &amp;&amp; { at: cellOf(next ?? thing), column: from };
  if (!next) return false;
  putInCell(thing, map, next.column, next.row);
  return true;
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:variable name="arched" select="//objects//hop[seconds]/arc" />

  <!-- hop(hedgehog, 0, -cell) or leap(mouse, 0, drop, 0.3) -->
  <xsl:template match="hop[node()]" mode="asked" priority="2">
    <xsl:param name="it" />
    <xsl:value-of select="concat(substring('hop', 1, 3 * not(seconds)), substring('leap', 1, 4 * boolean(seconds)), '(', $it, ', ')" />
    <xsl:call-template name="hop-along"><xsl:with-param name="back" select="contains(@direction, 'left')" /><xsl:with-param name="on" select="contains(@direction, 'right')" /><xsl:with-param name="far" select="x" /></xsl:call-template>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="hop-along"><xsl:with-param name="back" select="contains(@direction, 'up')" /><xsl:with-param name="on" select="contains(@direction, 'down')" /><xsl:with-param name="far" select="y" /></xsl:call-template>
    <xsl:if test="seconds"><xsl:text>, </xsl:text><xsl:apply-templates select="seconds" mode="value" /></xsl:if>
    <xsl:if test="arc"><xsl:text>, </xsl:text><xsl:apply-templates select="arc" mode="value" /></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <!-- cell, -cell or 0 -->
  <xsl:template name="hop-along">
    <xsl:param name="back" />
    <xsl:param name="on" />
    <xsl:param name="far" />
    <xsl:choose>
      <xsl:when test="not($back or $on)">0</xsl:when>
      <xsl:otherwise>
        <xsl:if test="$back">-</xsl:if>
        <xsl:apply-templates select="$far" mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates>
        <xsl:if test="not($far)"><xsl:apply-templates select="." mode="lead-value" /></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="hopping">
    <xsl:if test="$hopping">
      <xsl:text>
// So far at once, but not out of the window. Of two in a frame the later counts,
// from where the thing stood.
const stood = new Map();
function hop(thing, across, down) {
  const from = stood.get(thing) ?? { x: thing.x, y: thing.y };
  const x = from.x + across;
  const y = from.y + down;
  const inside = x >= 0 &amp;&amp; x + thing.width &lt;= windowWidth &amp;&amp; y >= 0 &amp;&amp; y + thing.height &lt;= windowHeight;
  if (</xsl:text><xsl:if test="$leaping">thing.leap || </xsl:if><xsl:text>!inside) return false;
  stood.set(thing, from);
  thing.x = x;
  thing.y = y;
</xsl:text>
      <xsl:if test="$newcomers"><xsl:text>  newcomers.add(thing);&#10;</xsl:text></xsl:if>
      <xsl:text>  return true;
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="leaping">
    <xsl:if test="$leaping">
      <xsl:text>
// Off through the air, so far in so many seconds. Not when it is in the air
// already, nor out of the window</xsl:text><xsl:if test="$arched">. Midway it is so high above the straight way there</xsl:if><xsl:text>.
function leap(thing, across, down, seconds</xsl:text><xsl:if test="$arched">, arc = 0</xsl:if><xsl:text>) {
  const x = thing.x + across;
  const y = thing.y + down;
  const inside = x >= 0 &amp;&amp; x + thing.width &lt;= windowWidth &amp;&amp; y >= 0 &amp;&amp; y + thing.height &lt;= windowHeight;
  if (thing.leap || !inside) return false;
  thing.leap = { across, down, seconds, </xsl:text><xsl:if test="$arched">arc, </xsl:if><xsl:text>flown: 0 };
</xsl:text>
      <xsl:if test="$mirrored"><xsl:text>  if (across) thing.toward = across &lt; 0 ? 'left' : 'right';&#10;</xsl:text></xsl:if>
      <xsl:text>  return true;
}

// Those in the air go on. One that lands may touch what it lands on.
function leapAll(seconds) {
  for (const thing of </xsl:text><xsl:call-template name="all-there" /><xsl:text>) {
    const { leap } = thing;
    if (!leap</xsl:text><xsl:if test="$hides"> || !thing.visible</xsl:if><xsl:text>) continue;
    const step = Math.min(seconds, leap.seconds - leap.flown);
    thing.x += leap.across * step / leap.seconds;
    thing.y += leap.down * step / leap.seconds;
    leap.flown += step;
</xsl:text>
      <xsl:if test="$arched"><xsl:text>    const share = leap.flown / leap.seconds;
    thing.lift = 4 * leap.arc * share * (1 - share);
</xsl:text></xsl:if>
      <xsl:text>    if (leap.flown &lt; leap.seconds - 1e-4) continue;
</xsl:text>
      <xsl:if test="$arched"><xsl:text>    thing.lift = 0;&#10;</xsl:text></xsl:if>
      <xsl:text>    thing.leap = undefined;
</xsl:text>
      <xsl:if test="$newcomers"><xsl:text>    newcomers.add(thing);&#10;</xsl:text></xsl:if>
      <xsl:text>  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- What moves in the state that is played. -->
  <xsl:template name="all-there">
    <xsl:choose>
      <xsl:when test="$gathered">current().movers</xsl:when>
      <xsl:when test="$staged and $some-still"><xsl:value-of select="concat(substring('(', 1, string-length($flat)), 'current().moving ?? current().things', substring(')', 1, string-length($flat)), $flat)" /></xsl:when>
      <xsl:when test="$staged"><xsl:value-of select="concat('current().things', $flat)" /></xsl:when>
      <xsl:otherwise>things</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="hop" mode="asked"><xsl:param name="it" /><xsl:value-of select="concat('takeStep(', $it, &quot;, '&quot;, @direction, &quot;')&quot;)" /></xsl:template>
</xsl:stylesheet>
