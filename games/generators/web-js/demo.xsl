<?xml version="1.0" encoding="UTF-8"?>
<!-- demo.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The game's <demo>: a game someone played, its keys pressed again at the same
     times on the same random numbers. Any key ends it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/demo | demo/seed | demo/seconds | demo/press | demo/release | press/@button | release/@button | state/timers/timer/demo" mode="knows" />
  <xsl:template match="press/@button | release/@button" mode="knows" priority="2">
    <xsl:variable name="code"><xsl:apply-templates select="." mode="key-code" /></xsl:variable>
    <xsl:if test="$code = ''"><xsl:value-of select="concat('the button ', .)" /></xsl:if>
  </xsl:template>

  <!-- One the game never plays is left out. -->
  <xsl:variable name="demo" select="/game/demo[//timer/demo]" />

  <xsl:template match="timer/demo" mode="do">startDemo();</xsl:template>

  <xsl:template name="demo">
    <xsl:if test="$demo">
      <xsl:text>
// The demo: a game played before, each key and whether it went down or up, at
// so many seconds in.
const demo = {
  seed: </xsl:text><xsl:value-of select="$demo/seed" /><xsl:text>,
  seconds: </xsl:text><xsl:value-of select="number($demo/seconds)" /><xsl:text>,
  keys: [</xsl:text>
      <xsl:for-each select="$demo/press | $demo/release">
        <xsl:choose>
          <xsl:when test="position() mod 4 = 1"><xsl:text>&#10;    </xsl:text></xsl:when>
          <xsl:otherwise><xsl:text> </xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat('[', normalize-space(.), &quot;, '&quot;)" /><xsl:apply-templates select="@button" mode="key-code" />
        <xsl:value-of select="concat(&quot;', &quot;, boolean(self::press), '],')" />
      </xsl:for-each>
      <xsl:text>
  ],
};
let demoPlaying = false;
let demoTime;
let demoNext;
</xsl:text>
      <xsl:if test="$kept"><xsl:text>let keptBefore;&#10;</xsl:text></xsl:if>
      <xsl:text>
function startDemo() {
  for (const key of [...held]) keyChanged(key, false);
</xsl:text>
      <xsl:if test="$kept"><xsl:text>  keptBefore = kept();&#10;</xsl:text></xsl:if>
      <xsl:if test="$chances and not($own-usual)"><xsl:text>  random = seeded(demo.seed);&#10;</xsl:text></xsl:if>
      <xsl:call-template name="randoms-from"><xsl:with-param name="seed" select="'demo.seed'" /></xsl:call-template>
      <xsl:text>  demoPlaying = true;
  demoTime = 0;
  demoNext = 0;
  newGame();
</xsl:text>
      <!-- the engine works one out as it loads a piece, before any is made -->
      <xsl:variable name="drawn-before" select="count($copied/position//random | $copied/velocity//random | $copied/variables//random | $copied/words)" />
      <xsl:if test="$chances and $drawn-before = 1"><xsl:text>  random(); // the recorded game drew one more at its start&#10;</xsl:text></xsl:if>
      <xsl:if test="$chances and $drawn-before &gt; 1"><xsl:value-of select="concat('  for (let i = 0; i &lt; ', $drawn-before, '; ++i) random(); // the recorded game drew as many more at its start&#10;')" /></xsl:if>
      <xsl:text>}

// Over, or a key was pressed: back to the first state, as if it never was.
function stopDemo() {
  for (const key of [...held]) keyChanged(key, false);
</xsl:text>
      <xsl:if test="$chances and not($own-usual)"><xsl:text>  random = Math.random;&#10;</xsl:text></xsl:if>
      <xsl:call-template name="randoms-from" />
      <xsl:text>  newGame();&#10;  demoPlaying = false;&#10;</xsl:text>
      <xsl:if test="$kept"><xsl:text>  putBack(keptBefore);&#10;</xsl:text></xsl:if>
      <xsl:text>}

// The demo's keys come at their own times, wherever in a frame that is.
function playDemo(seconds) {
  const end = demoTime + seconds;
  while (demoNext &lt; demo.keys.length &amp;&amp; demo.keys[demoNext][0] &lt; end - 0.0005) {
    const [time, key, down] = demo.keys[demoNext++];
    if (time - demoTime &gt; 0.0005) {
      advance(time - demoTime);
      demoTime = time;
    }
</xsl:text>
      <xsl:choose>
        <xsl:when test="$seated"><xsl:text>    if (!(seats[key] &gt; people)) keyChanged(key, down);&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    keyChanged(key, down);&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  }
  advance(end - demoTime);
  demoTime = end;
  if (demoTime &gt;= demo.seconds) stopDemo();
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- Random numbers that come the same each time, for the demo. -->
  <xsl:template name="seeded">
    <xsl:text>
// Numbers from 0 to 1, always the same ones from the same seed (the Mersenne
// Twister, MT19937).
function seeded(seed) {
  const numbers = [seed &gt;&gt;&gt; 0];
  for (let i = 1; i &lt; 624; ++i) {
    const last = numbers[i - 1] ^ numbers[i - 1] &gt;&gt;&gt; 30;
    numbers[i] = Math.imul(1812433253, last) + i &gt;&gt;&gt; 0;
  }
  let next = 0;
  return () =&gt; {
    const both = numbers[next] &amp; 0x80000000 | numbers[(next + 1) % 624] &amp; 0x7fffffff;
    numbers[next] = numbers[(next + 397) % 624] ^ both &gt;&gt;&gt; 1 ^ (both &amp; 1 ? 0x9908b0df : 0);
    let number = numbers[next];
    next = (next + 1) % 624;
    number ^= number &gt;&gt;&gt; 11;
    number ^= number &lt;&lt; 7 &amp; 0x9d2c5680;
    number ^= number &lt;&lt; 15 &amp; 0xefc60000;
    number ^= number &gt;&gt;&gt; 18;
    return (number &gt;&gt;&gt; 0) / 2 ** 32;
  };
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
