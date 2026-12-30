<?xml version="1.0" encoding="UTF-8"?>
<!-- randoms.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 30, 2026 -->

<!-- A game's own random numbers, <random name="fen" method="register">: each is an
     object with the number it is at, written out for what it is, with only what the
     game does with it. The usual ones, when the game says how, are one called
     chance. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:include href="../words/randoms.xsl" />

  <xsl:template match="game/random" mode="called"><xsl:call-template name="own-name"><xsl:with-param name="words" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template match="game/random[not(@name)]" mode="called">chance</xsl:template>

  <!-- fen.next(), fen.between(0, 100) -->
  <xsl:template match="random[@from][not(min)]" mode="operation" priority="1"><xsl:apply-templates select="$named-randoms[@name = current()/@from]" mode="called" />.next()</xsl:template>
  <xsl:template match="random[@from]" mode="between">
    <xsl:param name="low" />
    <xsl:param name="high" />
    <xsl:apply-templates select="$named-randoms[@name = current()/@from]" mode="called" /><xsl:value-of select="concat('.between(', $low, ', ', $high, ')')" />
  </xsl:template>

  <!-- for (let i = 0; i < 3; ++i) fen.next(); -->
  <xsl:template match="draw" mode="do">
    <xsl:variable name="steps"><xsl:apply-templates select="." mode="steps" /></xsl:variable>
    <xsl:if test="$steps != ''">
      <xsl:text>for (let i = 0; i &lt; </xsl:text>
      <xsl:choose>
        <xsl:when test="string(number($steps)) != 'NaN'"><xsl:value-of select="round($steps)" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('Math.round(', $steps, ')')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>; ++i) </xsl:text>
    </xsl:if>
    <xsl:apply-templates select="$named-randoms[@name = current()/@random]" mode="called" />
    <xsl:choose><xsl:when test="previous">.previous();</xsl:when><xsl:otherwise>.next();</xsl:otherwise></xsl:choose>
  </xsl:template>

  <!-- bitsOf(fen.number, 1, 4, 7) -->
  <xsl:template match="bits" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:text>bitsOf(</xsl:text><xsl:apply-templates select="value" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
    <xsl:for-each select="bit"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template name="random-functions">
    <xsl:if test="//bits[not(parent::random)]"><xsl:text>
// The number that some bits of another make, counted from 1, the lowest: the first
// is worth 1, the next 2, the next 4.
function bitsOf(number, ...bits) {
  return bits.reduce((made, bit, place) =&gt; made | (number &gt;&gt; bit - 1 &amp; 1) &lt;&lt; place, 0);
}
</xsl:text></xsl:if>
    <xsl:apply-templates select="$own-usual | $named-randoms" mode="object" />
    <xsl:if test="$own-usual">
      <xsl:text>
// A number drawn at random, from 0 to 1.
function random() {
  return chance.between(0, 1);
}

// And one between two.
function between(low, high) {
  return chance.between(low, high);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$unseeded-randoms or $own-usual[not(seed)]">
      <xsl:text>
// All from one seed, so that the same one makes the same game again.
function startRandom(seed) {
</xsl:text>
      <xsl:if test="$own-usual[not(seed)]"><xsl:text>  chance.start(seed);&#10;</xsl:text></xsl:if>
      <xsl:for-each select="$named-randoms[not(seed) or following-sibling::random[@name][not(seed)]]">
        <xsl:text>  seed = Math.imul(seed, 2654435761) + 40503 &gt;&gt;&gt; 0;&#10;</xsl:text>
        <xsl:if test="not(seed)"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>.start((seed ^ seed &gt;&gt;&gt; 16) &gt;&gt;&gt; 0);&#10;</xsl:text></xsl:if>
      </xsl:for-each>
      <xsl:text>}&#10;startRandom(Math.floor(Math.random() * 2 ** 32));&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$usual-random[seed] | $named-randoms[seed]">
      <xsl:text>
// Those that are the same in every game.
function startSeeded() {
</xsl:text>
      <xsl:for-each select="$usual-random[seed] | $named-randoms[seed]">
        <xsl:variable name="first"><xsl:apply-templates select="." mode="first" /></xsl:variable>
        <xsl:choose>
          <xsl:when test="not(@name) and @method = 'twister'"><xsl:value-of select="concat('  random = seeded(', $first, ');&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:value-of select="concat('.start(', $first, ');&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:text>}&#10;startSeeded();&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- as a new game begins, whichever way -->
  <xsl:template name="randoms-again"><xsl:if test="$usual-random[seed] | $named-randoms[seed]"><xsl:text>  startSeeded();&#10;</xsl:text></xsl:if></xsl:template>
  <!-- and by a demo, from its seed, or as it ends, from any -->
  <xsl:template name="randoms-from">
    <xsl:param name="seed" select="'Math.floor(Math.random() * 2 ** 32)'" />
    <xsl:if test="$unseeded-randoms or $own-usual[not(seed)]"><xsl:value-of select="concat('  startRandom(', $seed, ');&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template match="random" mode="object">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:text>&#10;// </xsl:text>
    <xsl:choose><xsl:when test="@name"><xsl:value-of select="$it" />: </xsl:when><xsl:otherwise>The game's random numbers: </xsl:otherwise></xsl:choose>
    <xsl:apply-templates select="." mode="kind-of" />
    <xsl:value-of select="concat('.&#10;const ', $it, ' = {&#10;')" />
    <xsl:choose>
      <xsl:when test="@method = 'twister'"><xsl:text>  start(seed) { this.random = seeded(seed); },
  next() { return this.random(); },
</xsl:text></xsl:when>
      <xsl:otherwise>
        <xsl:text>  number: 0, // the one it is at&#10;</xsl:text>
        <xsl:apply-templates select="." mode="own-parts" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="not(@name) or //random[@from = current()/@name]/min">
      <xsl:choose>
        <xsl:when test="@method = 'twister'"><xsl:text>  between(low, high) { return low + this.random() * (high - low); },&#10;</xsl:text></xsl:when>
        <xsl:otherwise>
          <xsl:variable name="all"><xsl:if test="bits"><xsl:apply-templates select="." mode="all-bits" /></xsl:if></xsl:variable>
          <xsl:variable name="least"><xsl:apply-templates select="." mode="least" /></xsl:variable>
          <xsl:variable name="most"><xsl:apply-templates select="." mode="most" /></xsl:variable>
          <xsl:text>  between(low, high) { return low + </xsl:text>
          <xsl:choose>
            <xsl:when test="bits"><xsl:value-of select="concat('(this.next() - 1) / ', $all)" /></xsl:when>
            <xsl:when test="modulo"><xsl:value-of select="concat('this.next() / ', number(modulo))" /></xsl:when>
            <xsl:when test="number">(<xsl:call-template name="less"><xsl:with-param name="number" select="'this.next()'" /><xsl:with-param name="by" select="number($least)" /></xsl:call-template><xsl:value-of select="concat(') / ', $most - $least + 1)" /></xsl:when>
            <xsl:otherwise>(<xsl:call-template name="less"><xsl:with-param name="number" select="'this.next()'" /><xsl:with-param name="by" select="number(min)" /></xsl:call-template><xsl:value-of select="concat(') / ', max - min + 1)" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text> * (high - low); },&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>};&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="random[@method = 'register']" mode="own-parts">
    <xsl:variable name="all"><xsl:apply-templates select="." mode="all-bits" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="seed"><xsl:text>  start(seed) { this.number = seed; },&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  start(seed) { this.number = seed &gt;= 1 &amp;&amp; seed &lt;= ', $all, ' ? seed : 1 + seed % ', $all, '; },&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>  // the bits go up by one, and the odd one of some goes in at the bottom&#10;  next() {&#10;    const bit = (</xsl:text>
    <xsl:apply-templates select="." mode="bit-in"><xsl:with-param name="number" select="'this.number'" /></xsl:apply-templates>
    <xsl:value-of select="concat(') &amp; 1;&#10;    return this.number = (this.number &lt;&lt; 1 | bit) &amp; ', $all, ';&#10;  },&#10;')" />
    <xsl:if test="//draw[@random = current()/@name]/previous">
      <xsl:text>  // and down again, the one that was lost going in at the top&#10;  previous() {&#10;    const bit = (</xsl:text>
      <xsl:apply-templates select="." mode="bit-back"><xsl:with-param name="number" select="'this.number'" /></xsl:apply-templates>
      <xsl:value-of select="concat(') &amp; 1;&#10;    return this.number = this.number &gt;&gt; 1 | bit &lt;&lt; ', bits - 1, ';&#10;  },&#10;')" />
    </xsl:if>
  </xsl:template>

  <xsl:template match="random[@method = 'congruential']" mode="own-parts">
    <xsl:variable name="add" select="number(concat('0', add))" />
    <xsl:variable name="plus"><xsl:if test="$add &gt; 0"> + <xsl:value-of select="format-number($add, '0')" /></xsl:if></xsl:variable>
    <xsl:choose>
      <xsl:when test="seed"><xsl:text>  start(seed) { this.number = seed; },&#10;</xsl:text></xsl:when>
      <xsl:when test="$add &gt; 0"><xsl:value-of select="concat('  start(seed) { this.number = seed % ', format-number(modulo, '0'), '; },&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  start(seed) { this.number = seed % ', format-number(modulo, '0'), ' || 1; }, // 0 would stay so&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <!-- past the whole numbers that a number holds -->
      <xsl:when test="(modulo - 1) * multiply + $add &gt; 9007199254740991">
        <xsl:value-of select="concat('  next() { return this.number = Number((BigInt(this.number) * ', format-number(multiply, '0'), 'n')" />
        <xsl:if test="$plus != ''"><xsl:value-of select="concat($plus, 'n')" /></xsl:if>
        <xsl:value-of select="concat(') % ', format-number(modulo, '0'), 'n); },&#10;')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  next() { return this.number = (this.number * ', format-number(multiply, '0'), $plus, ') % ', format-number(modulo, '0'), '; },&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="random[@method = 'table']" mode="own-parts">
    <xsl:variable name="size" select="count(number)" />
    <xsl:text>  place: 0,&#10;  table: [</xsl:text><xsl:apply-templates select="." mode="numbers" /><xsl:text>],&#10;</xsl:text>
    <xsl:value-of select="concat('  start(seed) { this.goTo((seed + ', $size - 1, ') % ', $size, '); },&#10;')" />
    <xsl:value-of select="concat('  next() { return this.goTo((this.place + 1) % ', $size, '); },&#10;')" />
    <xsl:if test="//draw[@random = current()/@name]/previous"><xsl:value-of select="concat('  previous() { return this.goTo((this.place + ', $size - 1, ') % ', $size, '); },&#10;')" /></xsl:if>
    <xsl:text>  goTo(place) {
    this.place = place;
    return this.number = this.table[place];
  },
</xsl:text>
  </xsl:template>

  <xsl:template match="random[@method = 'bag']" mode="own-parts">
    <xsl:text>  left: [],
  start(seed) {
    this.place = seed;
    this.left = [];
    this.number = 0;
  },
  next() {
    if (!this.left.length) this.left = Array.from({ length: </xsl:text><xsl:value-of select="max - min + 1" />
    <xsl:text> }, (_, i) =&gt; </xsl:text><xsl:call-template name="less"><xsl:with-param name="number" select="'i'" /><xsl:with-param name="by" select="-min" /></xsl:call-template>
    <xsl:text>);
    this.place = Math.imul(this.place, 1664525) + 1013904223 &gt;&gt;&gt; 0;
    [this.number] = this.left.splice(Math.floor(this.place / 2 ** 32 * this.left.length), 1);
    return this.number;
  },
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
