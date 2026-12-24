<?xml version="1.0" encoding="UTF-8"?>
<!-- go.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <go>: keeps stepping a way, so many cells a second, until told another. What
     walks a map takes that way at the first tile it can (../walking.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map//action/go | map//action//condition/go | map//action//otherwise/go | go/@direction" mode="knows" />
  <xsl:template match="object[maze]/actions/action/go | group[.//maze]/actions/action/go" mode="knows" />
  <!-- a turn refused stops the action there -->
  <xsl:template match="action/go[following-sibling::*] | condition/go[following-sibling::*[not(self::condition or self::otherwise)]] | otherwise/go[following-sibling::*]" mode="knows" priority="2">with something after it</xsl:template>

  <xsl:template match="go" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('go(', $it, &quot;, '&quot;, @direction, &quot;', &quot;)" /><xsl:apply-templates select="." mode="value" /><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="go" mode="function-of">
    <xsl:choose><xsl:when test="$walkers"><xsl:call-template name="walk-go" /></xsl:when><xsl:otherwise><xsl:call-template name="step-go" /></xsl:otherwise></xsl:choose>
  </xsl:template>
  <xsl:template name="step-go">
    <xsl:text>
// Goes on a way, so many cells a second</xsl:text>
    <xsl:if test="$chains">, but never straight back into what
// follows it</xsl:if>
    <xsl:text>.
function go(thing, direction, speed) {
</xsl:text>
    <xsl:if test="$chains">
      <xsl:if test="$chains/parent::group"><xsl:text>  thing.links ??= linksOf(thing, </xsl:text><xsl:call-template name="chain-kind" /><xsl:text>);&#10;</xsl:text></xsl:if>
      <xsl:text>  const [across, down] = ways[direction];
  const first = thing.links</xsl:text><xsl:if test="$chains/parent::object">?.</xsl:if><xsl:text>[0];
  if (first &amp;&amp; first.column === thing.column + across &amp;&amp; first.row === thing.row + down) return;
</xsl:text>
    </xsl:if>
    <xsl:text>  thing.every = 1 / speed;
  thing.wait = thing.direction ? Math.min(thing.wait, thing.every) : thing.every;
  thing.direction = direction;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
