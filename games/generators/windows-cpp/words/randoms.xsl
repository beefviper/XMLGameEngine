<?xml version="1.0" encoding="UTF-8"?>
<!-- randoms.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 30, 2026 -->

<!-- A game's own random numbers, <random name="fen" method="register">: each a type
     of its own in verbs.h, FenNumbers, written out for what it is, with only what the
     game does with it, and one of it in the game. The usual ones, when the game says
     how, are a Chance in place of the std::mt19937. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:include href="../../words/randoms.xsl" />

  <!-- what the game's random numbers are, wherever they are handed on -->
  <xsl:template name="random-type"><xsl:choose><xsl:when test="$own-usual">Chance</xsl:when><xsl:otherwise>std::mt19937</xsl:otherwise></xsl:choose></xsl:template>

  <xsl:template match="game/random" mode="field"><xsl:call-template name="number-name" /></xsl:template>
  <xsl:template match="game/random" mode="type">
    <xsl:choose>
      <xsl:when test="@name"><xsl:call-template name="capital"><xsl:with-param name="name"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:with-param></xsl:call-template>Numbers</xsl:when>
      <xsl:otherwise>Chance</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- fen.number, where a whole number is wanted, and static_cast<float>(fen.number) -->
  <xsl:template name="as-drawn">
    <xsl:param name="number" />
    <xsl:variable name="whole"><xsl:apply-templates select="ancestor-or-self::*[self::inc or self::dec or self::set or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal][1]" mode="whole" /></xsl:variable>
    <xsl:variable name="as-whole" select="$whole != '' or parent::bits or parent::text" />
    <xsl:variable name="is-whole" select="$named-randoms[@name = normalize-space(current()) or @name = current()/@from]/@method != 'congruential'" />
    <xsl:choose>
      <xsl:when test="$as-whole and $is-whole"><xsl:value-of select="$number" /></xsl:when>
      <xsl:when test="$as-whole"><xsl:value-of select="concat('static_cast&lt;int&gt;(', $number, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('static_cast&lt;float&gt;(', $number, ')')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="number-drawn">
    <xsl:param name="name" />
    <xsl:call-template name="as-drawn"><xsl:with-param name="number"><xsl:apply-templates select="$named-randoms[@name = $name]" mode="field" />.number</xsl:with-param></xsl:call-template>
  </xsl:template>

  <xsl:template match="random[@from][not(min)]" mode="operation" priority="1">
    <xsl:call-template name="as-drawn"><xsl:with-param name="number"><xsl:apply-templates select="$named-randoms[@name = current()/@from]" mode="field" />.next()</xsl:with-param></xsl:call-template>
  </xsl:template>
  <xsl:template match="random[@from]" mode="between">
    <xsl:param name="low" />
    <xsl:param name="high" />
    <xsl:apply-templates select="$named-randoms[@name = current()/@from]" mode="field" /><xsl:value-of select="concat('.between(', $low, ', ', $high, ')')" />
  </xsl:template>

  <!-- for (int i = 0; i < 3; ++i) { fen.next(); } -->
  <xsl:template match="draw" mode="statement">
    <xsl:variable name="steps"><xsl:apply-templates select="." mode="steps" /></xsl:variable>
    <xsl:variable name="goes"><xsl:apply-templates select="$named-randoms[@name = current()/@random]" mode="field" /><xsl:choose><xsl:when test="previous">.previous();</xsl:when><xsl:otherwise>.next();</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:choose>
      <xsl:when test="$steps = ''"><xsl:value-of select="$goes" /></xsl:when>
      <xsl:otherwise>
        <xsl:text>for (int i = 0; i &lt; </xsl:text>
        <xsl:choose>
          <xsl:when test="string(number(times)) != 'NaN'"><xsl:value-of select="round(times)" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('static_cast&lt;int&gt;(std::round(', $steps, '))')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat('; ++i) { ', $goes, ' }')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- bitsOf(fen.number, { 1, 4, 7 }) -->
  <xsl:template match="bits" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:variable name="whole"><xsl:apply-templates select="ancestor::*[self::inc or self::dec or self::set][1]" mode="whole" /></xsl:variable>
    <xsl:variable name="of"><xsl:if test="not(value/*)"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space(value)" /></xsl:call-template></xsl:if></xsl:variable>
    <xsl:if test="$whole = ''">static_cast&lt;float&gt;(</xsl:if>
    <xsl:text>bitsOf(</xsl:text>
    <xsl:if test="$of = ''">static_cast&lt;int&gt;(</xsl:if><xsl:apply-templates select="value" mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates><xsl:if test="$of = ''">)</xsl:if>
    <xsl:text>, { </xsl:text>
    <xsl:for-each select="bit"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:for-each>
    <xsl:text> })</xsl:text>
    <xsl:if test="$whole = ''">)</xsl:if>
  </xsl:template>
  <xsl:template match="bits/bit" mode="knows" priority="1"><xsl:if test="* or string(number(.)) = 'NaN'">worked out as it plays</xsl:if></xsl:template>

  <!-- In verbs.h. -->
  <xsl:template name="random-types">
    <xsl:if test="//bits[not(parent::random)]"><xsl:text>
// The number that some bits of another make, counted from 1, the lowest: the first
// is worth 1, the next 2, the next 4.
inline int bitsOf(int number, std::initializer_list&lt;int&gt; bits)
{
	int made = 0;
	int place = 0;
	for (const int bit : bits) { made |= (number >> (bit - 1) &amp; 1) &lt;&lt; place++; }
	return made;
}
</xsl:text></xsl:if>
    <xsl:apply-templates select="$own-usual | $named-randoms" mode="record" />
  </xsl:template>

  <xsl:template match="game/random" mode="record">
    <xsl:text>&#10;// </xsl:text>
    <xsl:choose><xsl:when test="@name"><xsl:value-of select="@name" />: </xsl:when><xsl:otherwise>The game's random numbers: </xsl:otherwise></xsl:choose>
    <xsl:apply-templates select="." mode="kind-of" />
    <xsl:text>.&#10;struct </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&#10;{&#10;</xsl:text>
    <xsl:apply-templates select="." mode="own-parts" />
    <xsl:if test="not(@name) or //random[@from = current()/@name]/min">
      <xsl:text>&#10;&#9;float between(float low, float high)&#10;&#9;{&#10;&#9;&#9;return </xsl:text>
      <xsl:variable name="all"><xsl:if test="bits"><xsl:apply-templates select="." mode="all-bits" /></xsl:if></xsl:variable>
      <xsl:variable name="least"><xsl:apply-templates select="." mode="least" /></xsl:variable>
      <xsl:variable name="most"><xsl:apply-templates select="." mode="most" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="@method = 'twister'">std::uniform_real_distribution&lt;float&gt;(low, high)(numbers)</xsl:when>
        <xsl:otherwise>
          <xsl:text>low + static_cast&lt;float&gt;(</xsl:text>
          <xsl:choose>
            <xsl:when test="bits"><xsl:value-of select="concat('next() - 1) / ', $all)" /></xsl:when>
            <xsl:when test="modulo"><xsl:value-of select="concat('next()) / ', format-number(modulo, '0'))" /></xsl:when>
            <xsl:when test="number"><xsl:call-template name="less"><xsl:with-param name="number" select="'next()'" /><xsl:with-param name="by" select="number($least)" /></xsl:call-template><xsl:value-of select="concat(') / ', $most - $least + 1)" /></xsl:when>
            <xsl:otherwise><xsl:call-template name="less"><xsl:with-param name="number" select="'next()'" /><xsl:with-param name="by" select="number(min)" /></xsl:call-template><xsl:value-of select="concat(') / ', max - min + 1)" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text>.0f * (high - low)</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>;&#10;&#9;}&#10;</xsl:text>
    </xsl:if>
    <!-- what the standard library asks of random numbers -->
    <xsl:if test="not(@name)"><xsl:text>
	// What the standard library draws from, as from its own.
	using result_type = std::uint32_t;
	explicit Chance(unsigned from) { seed(from); }
	void seed(unsigned from) { start(from); }
	static constexpr result_type min() { return 0; }
	static constexpr result_type max() { return 4294967295u; }
	result_type operator()() { return static_cast&lt;result_type&gt;(static_cast&lt;double&gt;(between(0, 1)) * 4294967295.0); }
</xsl:text></xsl:if>
    <xsl:text>};&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="random[@method = 'twister']" mode="own-parts">
    <xsl:text>	std::mt19937 numbers;

	void start(unsigned seed) { numbers.seed(seed); }
</xsl:text>
    <xsl:if test="//draw[@random = current()/@name]"><xsl:text>	void next() { numbers.discard(1); }&#10;</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template match="random[@method = 'register']" mode="own-parts">
    <xsl:variable name="all"><xsl:apply-templates select="." mode="all-bits" /></xsl:variable>
    <xsl:text>&#9;int number = 1;&#10;&#10;&#9;void start(unsigned seed) { number = static_cast&lt;int&gt;(</xsl:text>
    <xsl:choose>
      <xsl:when test="seed">seed</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('seed >= 1 &amp;&amp; seed &lt;= ', $all, ' ? seed : 1 + seed % ', $all)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>); }

	// The bits go up by one, and the odd one of some goes in at the bottom.
	int next()
	{
		const int bit = (</xsl:text><xsl:apply-templates select="." mode="bit-in"><xsl:with-param name="number" select="'number'" /></xsl:apply-templates>
    <xsl:value-of select="concat(') &amp; 1;&#10;&#9;&#9;number = (number &lt;&lt; 1 | bit) &amp; ', $all, ';&#10;&#9;&#9;return number;&#10;&#9;}&#10;')" />
    <xsl:if test="//draw[@random = current()/@name]/previous">
      <xsl:text>
	// And down again, the one that was lost going in at the top.
	void previous()
	{
		const int bit = (</xsl:text><xsl:apply-templates select="." mode="bit-back"><xsl:with-param name="number" select="'number'" /></xsl:apply-templates>
      <xsl:value-of select="concat(') &amp; 1;&#10;&#9;&#9;number = number >> 1 | bit &lt;&lt; ', bits - 1, ';&#10;&#9;}&#10;')" />
    </xsl:if>
  </xsl:template>

  <xsl:template match="random[@method = 'congruential']" mode="own-parts">
    <xsl:variable name="add" select="number(concat('0', add))" />
    <xsl:text>&#9;std::uint64_t number = 0;&#10;&#10;&#9;void start(unsigned seed) { number = seed</xsl:text>
    <xsl:if test="not(seed)"><xsl:value-of select="concat(' % ', format-number(modulo, '0'), 'u')" /></xsl:if>
    <xsl:text>;</xsl:text>
    <xsl:if test="not(seed) and not($add &gt; 0)"> if (number == 0) { number = 1; }</xsl:if>
    <xsl:text> }&#10;&#9;std::uint64_t next()&#10;&#9;{&#10;&#9;&#9;number = (</xsl:text>
    <xsl:value-of select="concat('number * ', format-number(multiply, '0'), 'u')" /><xsl:if test="$add &gt; 0"><xsl:value-of select="concat(' + ', format-number($add, '0'), 'u')" /></xsl:if>
    <xsl:value-of select="concat(') % ', format-number(modulo, '0'), 'u;&#10;&#9;&#9;return number;&#10;&#9;}&#10;')" />
  </xsl:template>

  <xsl:template match="random[@method = 'table']" mode="own-parts">
    <xsl:variable name="size" select="count(number)" />
    <xsl:value-of select="concat('&#9;static constexpr std::array&lt;int, ', $size, '> table{ ')" /><xsl:apply-templates select="." mode="numbers" /><xsl:text> };&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;unsigned place = 0;&#10;&#9;int number = 0;&#10;&#10;&#9;void start(unsigned seed) { goTo((seed % ', $size, ' + ', $size - 1, ') % ', $size, '); }&#10;')" />
    <xsl:value-of select="concat('&#9;int next() { return goTo((place + 1) % ', $size, '); }&#10;')" />
    <xsl:if test="//draw[@random = current()/@name]/previous"><xsl:value-of select="concat('&#9;void previous() { goTo((place + ', $size - 1, ') % ', $size, '); }&#10;')" /></xsl:if>
    <xsl:text>	int goTo(unsigned to)
	{
		place = to;
		number = table[place];
		return number;
	}
</xsl:text>
  </xsl:template>

  <xsl:template match="random[@method = 'bag']" mode="own-parts">
    <xsl:text>	std::vector&lt;int> left;
	std::uint32_t place = 0;
	int number = 0;

	void start(unsigned seed)
	{
		place = seed;
		left.clear();
		number = 0;
	}
	int next()
	{
		if (left.empty())
		{
			left.resize(</xsl:text><xsl:value-of select="max - min + 1" /><xsl:text>);
			std::iota(left.begin(), left.end(), </xsl:text><xsl:value-of select="number(min)" /><xsl:text>);
		}
		place = place * 1664525u + 1013904223u;
		const auto picked = left.begin() + static_cast&lt;std::ptrdiff_t>(std::uint64_t{ place } * left.size() >> 32);
		number = *picked;
		left.erase(picked);
		return number;
	}
</xsl:text>
  </xsl:template>

  <!-- In the game. -->
  <xsl:template name="random-names"><xsl:if test="$unseeded-randoms">&#9;&#9;void startNamed(unsigned seed);&#10;</xsl:if></xsl:template>
  <xsl:template name="random-fields">
    <xsl:for-each select="$named-randoms"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text> </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="randoms-from">
    <xsl:param name="seed" select="'std::random_device{}()'" />
    <xsl:if test="$unseeded-randoms"><xsl:value-of select="concat('&#9;&#9;startNamed(', $seed, ');&#10;')" /></xsl:if>
  </xsl:template>
  <xsl:template name="randoms-again">
    <xsl:for-each select="$usual-random[seed] | $named-randoms[seed]">
      <xsl:variable name="first"><xsl:apply-templates select="." mode="first" /></xsl:variable>
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:choose>
        <xsl:when test="@name"><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat('.start(', $first, ');&#10;')" /></xsl:when>
        <xsl:when test="$chances"><xsl:value-of select="concat('random.seed(', $first, ');&#10;')" /></xsl:when>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="random-functions">
    <xsl:if test="$unseeded-randoms">
      <xsl:text>
	// Each from a number of its own that the seed makes.
	void Game::startNamed(unsigned seed)
	{
</xsl:text>
      <xsl:for-each select="$named-randoms[not(seed) or following-sibling::random[@name][not(seed)]]">
        <xsl:text>&#9;&#9;seed = seed * 2654435761u + 40503u;&#10;</xsl:text>
        <xsl:if test="not(seed)"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.start(seed ^ seed >> 16);&#10;</xsl:text></xsl:if>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
