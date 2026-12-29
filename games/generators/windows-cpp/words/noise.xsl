<?xml version="1.0" encoding="UTF-8"?>
<!-- noise.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- <noise>: made where a thing is, and heard once everything has moved by each that
     is near enough and <hears> such a thing. <remember>: one place a thing keeps in
     mind, that of another as it is now or of a noise; <forget /> leaves it with
     none. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="noisy" select="$kinds[.//noise]" />
  <xsl:variable name="hearers" select="$kinds[hears][$noisy]" />
  <!-- as words/sees.xsl goes through them -->
  <xsl:variable name="walls-type">std::vector&lt;<xsl:choose><xsl:when test="$in-sight[columns or rows]">std::reference_wrapper&lt;const Thing&gt;</xsl:when><xsl:otherwise>const Thing*</xsl:otherwise></xsl:choose>&gt;</xsl:variable>
  <xsl:variable name="minded" select="$kinds[.//remember]" />

  <xsl:template match="noise" mode="knows">
    <xsl:choose>
      <xsl:when test="not(ancestor::objects) or ancestor::map">by nothing, or in a map</xsl:when>
      <xsl:when test="past/@class = ancestor::*/@class">past others like it</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object/hears | group/hears" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of what is in a map</xsl:when>
      <xsl:when test=".//other or .//*[not(self::remember)]/@who = 'other'">of what is done to what it hears</xsl:when>
      <xsl:when test="*[not(self::remember or self::forget or self::trigger or self::play or self::become or self::stop or self::condition)]">that does more</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hears/@class | hears/@object | hears/@sprite" mode="knows" />

  <!-- makeNoise(fox, step, { &bale1, &bale2 }); -->
  <xsl:template match="noise" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('makeNoise(', $thing, ', ')" /><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template>
    <xsl:if test="past">
      <xsl:text>, { </xsl:text>
      <xsl:for-each select="$in-sight[@class = current()/past/@class][columns or rows]"><xsl:apply-templates select="." mode="field" />.begin(), <xsl:apply-templates select="." mode="field" />.end()</xsl:for-each>
      <xsl:for-each select="$in-sight[@class = current()/past/@class][not(columns or rows)]/descendant-or-self::*[self::object or self::member]"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each>
      <xsl:text> }</xsl:text>
    </xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="noise" mode="verb">
// A noise that a thing made where it was, heard so far off<xsl:if test="//noise/past">, though not from behind
// one of the walls</xsl:if>.
struct Noise
{
	const Thing* maker = nullptr;
	Thing place;
	float reach = 0;
<xsl:if test="//noise/past">	<xsl:value-of select="$walls-type" /> walls;
</xsl:if>};
<xsl:if test="past and not(//sees or //seen or //sight[past])"><xsl:call-template name="sees-verb" /></xsl:if>
  </xsl:template>

  <xsl:template name="noise-names">
    <xsl:if test="$noisy"><xsl:text>&#9;&#9;void makeNoise(const Thing&amp; maker, float reach</xsl:text><xsl:if test="//noise/past">, <xsl:value-of select="$walls-type" /> walls = {}</xsl:if><xsl:text>);&#10;&#9;&#9;void hearNoises();&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$hearers"><xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="hears-head" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="noise-field"><xsl:if test="$noisy">&#9;&#9;std::vector&lt;Noise&gt; noises; // not heard yet&#10;</xsl:if></xsl:template>
  <xsl:template name="hears-head">
    <xsl:param name="class" select="''" />
    <xsl:value-of select="$class" /><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'Hears'" /></xsl:call-template><xsl:text>(</xsl:text>
    <xsl:if test="self::group"><xsl:apply-templates select="." mode="type" />&amp; <xsl:apply-templates select="." mode="one" />, </xsl:if>
    <xsl:text>const Noise&amp; noise)</xsl:text>
  </xsl:template>

  <xsl:template name="noise-functions">
    <xsl:if test="$noisy">
      <xsl:text>
	void Game::makeNoise(const Thing&amp; maker, float reach</xsl:text><xsl:if test="//noise/past">, <xsl:value-of select="$walls-type" /> walls</xsl:if><xsl:text>)
	{
		noises.push_back({ &amp;maker, maker, reach</xsl:text><xsl:if test="//noise/past">, std::move(walls)</xsl:if><xsl:text> });
	}
</xsl:text>
      <xsl:for-each select="$hearers">
        <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
        <xsl:text>&#10;&#9;void </xsl:text><xsl:call-template name="hears-head"><xsl:with-param name="class" select="'Game::'" /></xsl:call-template><xsl:text>&#10;&#9;{&#10;</xsl:text>
        <xsl:text>&#9;&#9;if (!</xsl:text><xsl:value-of select="$one" /><xsl:text>.visible || noise.maker == &amp;</xsl:text><xsl:value-of select="$one" /><xsl:text> || distance(</xsl:text><xsl:value-of select="$one" /><xsl:text>, noise.place) &gt; noise.reach</xsl:text>
        <xsl:if test="//noise/past"> || !sees(noise.place, &amp;<xsl:value-of select="$one" />, noise.walls)</xsl:if><xsl:text>) { return; }&#10;</xsl:text>
        <xsl:variable name="kind" select="." />
        <xsl:for-each select="hears">
          <xsl:variable name="heard" select="$noisy[not(current()/@class) or ancestor-or-self::*[@class][1]/@class = current()/@class][not(current()/@object) or descendant-or-self::*/@name = current()/@object]" />
          <xsl:variable name="tests">
            <xsl:if test="count($heard) != count($noisy)">
              <xsl:text> &amp;&amp; (</xsl:text>
              <xsl:for-each select="$heard"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:apply-templates select="." mode="made-by" /></xsl:for-each>
              <xsl:text>)</xsl:text>
            </xsl:if>
            <xsl:if test="@sprite"><xsl:variable name="sprite" select="@sprite" /><xsl:value-of select="concat(' &amp;&amp; ', $one, '.look == ')" /><xsl:for-each select="$kind"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each></xsl:if>
          </xsl:variable>
          <xsl:call-template name="when"><xsl:with-param name="test" select="substring($tests, 5)" /><xsl:with-param name="commands" select="*" /><xsl:with-param name="thing" select="string($one)" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>
	// Those made since the last frame, for each that listens.
	void Game::hearNoises()
	{
</xsl:text>
      <xsl:choose>
        <xsl:when test="not($hearers)">&#9;&#9;noises.clear(); // nothing listens&#10;</xsl:when>
        <xsl:otherwise>
          <xsl:text>		for (const Noise&amp; noise : std::exchange(noises, {}))
		{
</xsl:text>
          <xsl:for-each select="$hearers">
            <xsl:variable name="indent" select="'&#9;&#9;&#9;'" />
            <xsl:variable name="state" select="ancestor::state" />
            <xsl:variable name="on"><xsl:if test="$screens and $state">if (screen() == <xsl:apply-templates select="$state" mode="screen" />) { </xsl:if></xsl:variable>
            <xsl:variable name="call"><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'Hears'" /></xsl:call-template><xsl:text>(</xsl:text><xsl:if test="self::group"><xsl:apply-templates select="." mode="it" />, </xsl:if><xsl:text>noise);</xsl:text></xsl:variable>
            <xsl:choose>
              <xsl:when test="self::group[count(member) != 1]">
                <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="''" /></xsl:apply-templates></xsl:variable>
                <xsl:value-of select="concat($indent, $on, substring-before($loop, '&#10;'), ' { ', $call, ' }')" />
              </xsl:when>
              <xsl:otherwise><xsl:value-of select="concat($indent, $on, $call)" /></xsl:otherwise>
            </xsl:choose>
            <xsl:if test="$on != ''"> }</xsl:if><xsl:text>&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>&#9;&#9;}&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- noise.maker == &fox; of several, one of them -->
  <xsl:template match="object" mode="made-by">noise.maker == &amp;<xsl:apply-templates select="." mode="field" /></xsl:template>
  <xsl:template match="group" mode="made-by">
    <xsl:choose>
      <xsl:when test="columns or rows or @copies"><xsl:text>std::any_of(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.begin(), </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.end(), [&amp;](const Thing&amp; thing) { return noise.maker == &amp;thing; })</xsl:text></xsl:when>
      <xsl:otherwise><xsl:for-each select="member"><xsl:if test="position() &gt; 1"> || </xsl:if>noise.maker == &amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- dog.mind = fox; or of the nearest of some, or of the noise -->
  <xsl:template match="remember" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="@who = 'other' and ancestor::hears" />
      <xsl:when test="@who or @class or not(($objects | $kinds)[not(ancestor::map)]/@name = @object) or ancestor::map">of what is not there, or in a map</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="remember/@object | remember/@who | forget | chase/remembered | distance/remembered" mode="knows" priority="2" />
  <xsl:template match="condition/distance" mode="knows" priority="2">
    <xsl:if test="not(remembered) or count(*) != 2 or ../@* or not(ancestor::*[count(. | $minded) = count($minded)])">of what is no one thing</xsl:if>
  </xsl:template>
  <xsl:template match="remember" mode="statement">
    <xsl:param name="thing" />
    <xsl:variable name="one" select="$objects[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="@who = 'other'"><xsl:value-of select="concat($thing, '.mind = noise.place;')" /></xsl:when>
      <xsl:when test="$one and count(($one | $one/self::member/parent::group) | $dying) = count($dying)"><xsl:value-of select="'if ('" /><xsl:apply-templates select="$one" mode="field" /><xsl:value-of select="concat('.visible) { ', $thing, '.mind = ')" /><xsl:apply-templates select="$one" mode="field" /><xsl:text>; }</xsl:text></xsl:when>
      <xsl:when test="$one"><xsl:value-of select="concat($thing, '.mind = ')" /><xsl:apply-templates select="$one" mode="field" /><xsl:text>;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>if (const Thing* one = </xsl:text><xsl:call-template name="nearest-of"><xsl:with-param name="name" select="@object" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template><xsl:value-of select="concat(') { ', $thing, '.mind = *one; }')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="forget" mode="statement"><xsl:param name="thing" /><xsl:value-of select="concat($thing, '.mind = {};')" /></xsl:template>
  <xsl:template match="condition/distance" mode="test">
    <xsl:param name="thing" />
    <xsl:value-of select="concat($thing, '.mind &amp;&amp; distance(', $thing, ', *', $thing, '.mind)')" />
    <xsl:for-each select="*[not(self::remembered)]"><xsl:text> </xsl:text><xsl:call-template name="weighed" /><xsl:text> </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:for-each>
  </xsl:template>
  <xsl:template name="mind-field"><xsl:if test="count(. | $minded) = count($minded)">&#9;&#9;std::optional&lt;Thing&gt; mind; // what it keeps in mind, as and where that was&#10;</xsl:if></xsl:template>
</xsl:stylesheet>
