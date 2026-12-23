<?xml version="1.0" encoding="UTF-8"?>
<!-- timers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What goes off after some seconds, or every so many: a list in the record of
     the state or the thing it belongs to. A thing's count while it is in play,
     a state's while it is the one played. How long one waits is worked out as it
     starts to, so a <random> waits another time each round. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/timers | object/timers | group/timers | timers/timer | timer/after | timer/every" mode="knows" />
  <xsl:template match="state/timers/timer/@name" mode="knows" />
  <xsl:template match="timer/every[number(.) &lt;= 0]" mode="knows" priority="2">of no time</xsl:template>
  <xsl:template match="map/*/timers | group[group or columns or rows or member]/timers" mode="knows" priority="4">of each of several</xsl:template>

  <xsl:variable name="timed" select="$kinds[timers]" />
  <!-- Whether time does something to the things themselves. -->
  <xsl:variable name="ticking" select="$timed or $animations" />

  <!-- timers: [ { every: () => 2, run() { ... } } ], in a record -->
  <xsl:template match="timers" mode="record">
    <xsl:param name="indent" />
    <xsl:param name="it" />
    <xsl:value-of select="concat($indent, 'timers: [&#10;')" />
    <xsl:for-each select="timer">
      <xsl:variable name="runs" select="*[not(self::after or self::every)]" />
      <xsl:value-of select="concat($indent, '  { ', name(after | every), ': () =&gt; ')" />
      <xsl:apply-templates select="after | every" mode="value" />
      <xsl:value-of select="concat(', run(', $it, ') {')" />
      <xsl:choose>
        <xsl:when test="$runs[self::condition or self::hop or self::shove or self::fire or self::spawn][following-sibling::*] or $runs/self::condition">
          <xsl:text>&#10;</xsl:text>
          <xsl:call-template name="commands"><xsl:with-param name="things" select="$runs" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '    ')" /></xsl:call-template>
          <xsl:value-of select="concat($indent, '  }')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:for-each select="$runs"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:for-each>
          <xsl:text> }</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat($indent, '],&#10;')" />
  </xsl:template>

  <xsl:template name="timers">
    <xsl:if test="$states/timers or $timed">
      <xsl:text>
// The timers of a state</xsl:text><xsl:if test="$timed"> or a thing</xsl:if><xsl:text>, from the start.
function startTimers({ timers = [] }) {
  for (const timer of timers) timer.left = undefined;
}

// Those due run, one that comes `every` so long as often as it is due.
function countTimers(owner, seconds) {
  for (const timer of owner.timers ?? []) {
    let due = seconds;
    while (due &gt; 1e-4</xsl:text><xsl:if test="$timed and $copied"> &amp;&amp; !owner.gone</xsl:if><xsl:text>) {
      timer.left ??= (timer.after ?? timer.every)();
      timer.left -= due;
      if (timer.left &gt; 1e-4) break;
      due = -timer.left;
      timer.left = timer.after ? Infinity : undefined;
      timer.run(owner);
    }
  }
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$ticking">
      <xsl:text>
// Time goes by for all that is there.
function passTime(seconds) {
  for (const thing of </xsl:text><xsl:if test="$staged">current().</xsl:if><xsl:text>things</xsl:text><xsl:value-of select="$flat" /><xsl:text>) {
</xsl:text>
      <xsl:if test="$hides"><xsl:text>    if (!thing.visible) continue;&#10;</xsl:text></xsl:if>
      <xsl:if test="$animations"><xsl:text>    if ('shown' in thing) thing.shown += seconds;&#10;</xsl:text></xsl:if>
      <xsl:if test="$timed"><xsl:text>    countTimers(thing, seconds);&#10;</xsl:text></xsl:if>
      <xsl:text>  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
