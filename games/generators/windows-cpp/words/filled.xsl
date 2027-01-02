<?xml version="1.0" encoding="UTF-8"?>
<!-- filled.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <filled>: a bar. Once a frame Game::fillBars says how full each of them is and how
     that part looks; drawing one cuts its picture where the filled part ends. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="bars" select="$kinds[filled]" />
  <xsl:variable name="bar-pictures" select="$bars/filled/*/bitmap" />
  <xsl:variable name="bars-recolored" select="$bars[sprite/bitmap]/filled/*/color" />
  <xsl:variable name="in-bar-steps" select="$bars/filled[@method = 'steps']" />
  <xsl:variable name="bars-from" select="$bars/filled/@from" />
  <xsl:variable name="bars-backward" select="$bars/filled[@from = 'right' or @from = 'bottom']" />

  <xsl:template match="object/filled | group/filled" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of what is in a map</xsl:when>
      <xsl:when test="$drawn-by">beside a screen method=</xsl:when>
      <xsl:when test="$palettes">beside a palette</xsl:when>
      <xsl:when test="parent::group and not(../columns or ../rows)">of a group not in rows</xsl:when>
      <xsl:when test="count(../sprite) != 1 or ../member/sprite">of what has not one look</xsl:when>
      <xsl:when test="../sprite/*[not(self::rectangle or self::circle or self::bitmap)]">of what is no plain shape or bitmap</xsl:when>
      <xsl:when test="key('picture', ../sprite/bitmap/@from)[not(row)] or ../sprite/bitmap[not(@from or row)]">of a bitmap with no rows</xsl:when>
      <xsl:when test="//*[self::spawn or self::fire or self::release]/@object = ../@name">of what is made as the game goes</xsl:when>
      <xsl:when test="parent::group and .//self">of a group, by a number of each</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="filled/@from | filled/@method | filled/value | filled/most | filled/steps | filled/when | filled/when/* | filled/rest | filled/rest/color" mode="knows" />
  <xsl:template match="filled/when/bitmap | filled/rest/bitmap" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(@from) or @style or *[not(self::width or self::height)]">that is none of the pictures as it is</xsl:when>
      <xsl:when test="width != ../../../sprite/*/width or height != ../../../sprite/*/height">of another size than the bar</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="filled/when/bitmap/@from | filled/rest/bitmap/@from" mode="knows" />
  <xsl:template match="filled/*/bitmap/width | filled/*/bitmap/height" mode="knows" priority="2" />
  <xsl:template match="variables/variable[@name = 'filled' or @name = 'fillsFrom' or @name = 'paint' or @name = 'rest']" mode="knows" priority="4"><xsl:if test="$bars">named as a number of its own</xsl:if></xsl:template>

  <xsl:template name="bar-types">
    <xsl:if test="$bars">
      <xsl:text>
// The side a bar is filled from, when a thing is one.
enum class FillsFrom { Nowhere, Left</xsl:text>
      <xsl:if test="$bars-from = 'right'">, Right</xsl:if><xsl:if test="$bars-from = 'top'">, Top</xsl:if><xsl:if test="$bars-from = 'bottom'">, Bottom</xsl:if>
      <xsl:text> };

// How a part of it looks, where that is not as the whole.
struct Paint
{
	std::optional&lt;sf::Color&gt; color = {};
</xsl:text>
      <xsl:if test="$bar-pictures">&#9;const Picture* picture = nullptr;&#10;</xsl:if>
      <xsl:text>};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="bar-fields">
    <xsl:if test="$bars">
      <xsl:text>	FillsFrom fillsFrom = FillsFrom::Nowhere;
	float filled = 1; // how much of it, as a bar
	Paint paint; // of that part
	std::optional&lt;Paint&gt; rest; // and of what is left
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- what never changes, as it is made -->
  <xsl:template name="bar-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | ancestor::group)/filled">
      <xsl:value-of select="concat($indent, $thing, '.fillsFrom = FillsFrom::')" />
      <xsl:call-template name="capital"><xsl:with-param name="name" select="concat(@from, substring('left', 1, 4 * not(@from)))" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
      <xsl:for-each select="rest"><xsl:value-of select="concat($indent, $thing, '.rest = ')" /><xsl:apply-templates select="." mode="paint" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- Paint{ .color = red } -->
  <xsl:template match="when | rest" mode="paint">
    <xsl:text>Paint{ </xsl:text>
    <xsl:for-each select="color"><xsl:text>.color = </xsl:text><xsl:apply-templates select="." mode="color" /></xsl:for-each>
    <xsl:for-each select="bitmap"><xsl:text>.picture = &amp;</xsl:text><xsl:apply-templates select="key('picture', @from)" mode="called" /></xsl:for-each>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <xsl:template match="filled" mode="verb">
    <xsl:if test="$bars">
      <xsl:text>
// From 0 to 1</xsl:text><xsl:if test="$in-bar-steps">; in steps, the least there is fills one</xsl:if><xsl:text>.
inline float fullness(auto value, auto most</xsl:text><xsl:if test="$in-bar-steps">, float steps = 0</xsl:if><xsl:text>)
{
	const float share = most > 0 ? std::clamp(static_cast&lt;float&gt;(value) / static_cast&lt;float&gt;(most), 0.0f, 1.0f) : 0;
	return </xsl:text><xsl:if test="$in-bar-steps">steps > 0 ? std::ceil(share * steps - 0.0001f) / steps : </xsl:if><xsl:text>share;
}

inline void fill(Thing&amp; bar, float share, const Paint&amp; paint = {})
{
	bar.filled = std::clamp(share, 0.0f, 1.0f);
	bar.paint = paint;
}
</xsl:text>
      <xsl:if test="$bars/self::group">
        <xsl:text>
// A row of them is filled one after another.
template &lt;typename Row&gt;
void fillRow(Row&amp; row, float share, const Paint&amp; paint = {})
{
	float left = share * static_cast&lt;float&gt;(row.size());
</xsl:text>
        <xsl:choose>
          <xsl:when test="$bars[self::group]/filled[@from = 'right' or @from = 'bottom']"><xsl:text>	const auto fillNext = [&amp;](Thing&amp; bar) { fill(bar, left--, paint); };
	const bool backward = </xsl:text><xsl:call-template name="bar-backward"><xsl:with-param name="thing" select="'row.front()'" /></xsl:call-template><xsl:text>;
	if (backward) { std::for_each(row.rbegin(), row.rend(), fillNext); }
	else { std::for_each(row.begin(), row.end(), fillNext); }
</xsl:text></xsl:when>
          <xsl:otherwise>&#9;for (Thing&amp; bar : row) { fill(bar, left--, paint); }&#10;</xsl:otherwise>
        </xsl:choose>
        <xsl:text>}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="bar-backward">
    <xsl:param name="thing" />
    <xsl:variable name="ways">
      <xsl:if test="$bars-from = 'right'"><xsl:value-of select="concat(' || ', $thing, '.fillsFrom == FillsFrom::Right')" /></xsl:if>
      <xsl:if test="$bars-from = 'bottom'"><xsl:value-of select="concat(' || ', $thing, '.fillsFrom == FillsFrom::Bottom')" /></xsl:if>
    </xsl:variable>
    <xsl:value-of select="substring($ways, 5)" />
  </xsl:template>

  <xsl:template name="bar-names"><xsl:if test="$bars">&#9;&#9;void fillBars();&#10;</xsl:if></xsl:template>
  <xsl:template name="bars-filled"><xsl:if test="$bars">&#9;&#9;fillBars();&#10;</xsl:if></xsl:template>
  <xsl:template name="bar-functions">
    <xsl:if test="$bars">
      <xsl:text>
	// How full each bar is, and how that part of it looks.
	void Game::fillBars()
	{
</xsl:text>
      <xsl:for-each select="$bars">
        <xsl:variable name="thing"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:variable name="value"><xsl:apply-templates select="filled/value" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;fill', substring('Row', 1, 3 * boolean(self::group)), '(', $thing, ', fullness(', $value, ', ')" />
        <xsl:apply-templates select="filled/most" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
        <xsl:if test="filled/@method = 'steps'"><xsl:value-of select="concat(', ', normalize-space(filled/steps))" /></xsl:if>
        <xsl:text>)</xsl:text>
        <xsl:if test="filled/when">
          <xsl:text>, </xsl:text>
          <xsl:for-each select="filled/when">
            <xsl:value-of select="$value" />
            <xsl:choose>
              <xsl:when test="atleast"> &gt;= </xsl:when>
              <xsl:when test="atmost"> &lt;= </xsl:when>
              <xsl:when test="above"> &gt; </xsl:when>
              <xsl:when test="below"> &lt; </xsl:when>
              <xsl:when test="equal"> == </xsl:when>
              <xsl:otherwise> != </xsl:otherwise>
            </xsl:choose>
            <xsl:apply-templates select="*[not(self::color or self::bitmap)]" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
            <xsl:text> ? </xsl:text><xsl:apply-templates select="." mode="paint" /><xsl:text> : </xsl:text>
          </xsl:for-each>
          <xsl:text>Paint{}</xsl:text>
        </xsl:if>
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in main.cpp -->
  <xsl:template name="bar-prototype"><xsl:if test="$bars">void drawBar(sf::RenderWindow&amp; window, const Thing&amp; thing);&#10;</xsl:if></xsl:template>
  <xsl:template name="draw-bar"><xsl:if test="$bars"><xsl:text>	if (thing.fillsFrom != FillsFrom::Nowhere)
	{
		drawBar(window, thing);
		return;
	}
</xsl:text></xsl:if></xsl:template>
  <xsl:template name="bar-window">
    <xsl:if test="$bars">
      <xsl:variable name="sideways"><xsl:text>thing.fillsFrom == FillsFrom::Left</xsl:text><xsl:if test="$bars-from = 'right'"> || thing.fillsFrom == FillsFrom::Right</xsl:if></xsl:variable>
      <xsl:if test="$bars-recolored">
        <xsl:text>
// The same picture all in one color, made once.
const Picture&amp; inColor(const Picture&amp; picture, sf::Color color)
{
	static std::map&lt;std::pair&lt;const Picture*, std::uint32_t&gt;, Picture&gt; all;
	const auto [it, isNew] = all.try_emplace(std::pair{ &amp;picture, color.toInteger() }, picture);
	if (isNew)
	{
		for (auto&amp; [letter, its] : it->second.colors) { its = color; }
	}
	return it->second;
}
</xsl:text>
      </xsl:if>
      <xsl:text>
// Only the part of a bar from one place along it to another, in its paint.
void drawPart(sf::RenderWindow&amp; window, const Thing&amp; thing, float from, float to, const Paint&amp; paint)
{
	if (to &lt;= from) { return; }
	const bool sideways = </xsl:text><xsl:value-of select="$sideways" /><xsl:text>;
	const sf::Vector2f corner = thing.position</xsl:text><xsl:if test="$flying or $arcs"> - sf::Vector2f{ 0, thing.altitude }</xsl:if><xsl:text>;
	const sf::Vector2f begin = corner + (sideways ? sf::Vector2f{ from, 0 } : sf::Vector2f{ 0, from });
	const sf::Vector2f end = corner + (sideways ? sf::Vector2f{ to, thing.size.y } : sf::Vector2f{ thing.size.x, to });
	const sf::View whole = window.getView();
	// as shares of the window, from its top left
	const auto inWindow = [&amp;](sf::Vector2f place)
	{
		const sf::Vector2f share = whole.getTransform().transformPoint(place); // from -1 to 1, and up
		const sf::FloatRect shown = whole.getViewport();
		const sf::Vector2f at = shown.position + shown.size.componentWiseMul({ (1 + share.x) / 2, (1 - share.y) / 2 });
		return sf::Vector2f{ std::clamp(at.x, 0.0f, 1.0f), std::clamp(at.y, 0.0f, 1.0f) };
	};
	sf::View cut = whole;
	cut.setScissor(sf::FloatRect(inWindow(begin), inWindow(end) - inWindow(begin)));

	Thing part = thing;
	part.fillsFrom = FillsFrom::Nowhere;
	if (paint.color) { part.color = *paint.color; }
</xsl:text>
      <xsl:if test="$bar-pictures">&#9;if (paint.picture) { part.picture = paint.picture; }&#10;</xsl:if>
      <xsl:if test="$bars-recolored">&#9;if (paint.color &amp;&amp; part.picture) { part.picture = &amp;inColor(*part.picture, *paint.color); }&#10;</xsl:if>
      <xsl:text>	window.setView(cut);
	draw(window, part);
	window.setView(whole);
}

// The filled part of a bar in its own paint, and what is left in that for the rest.
void drawBar(sf::RenderWindow&amp; window, const Thing&amp; thing)
{
	const float length = </xsl:text><xsl:value-of select="$sideways" /><xsl:text> ? thing.size.x : thing.size.y;
	const float across = std::ceil(thing.filled * length - 0.001f);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$bars-backward"><xsl:text>	const bool backward = </xsl:text><xsl:call-template name="bar-backward"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template><xsl:text>;
	const float cut = backward ? length - across : across;
	drawPart(window, thing, backward ? cut : 0, backward ? length : cut, thing.paint);
	if (thing.rest) { drawPart(window, thing, backward ? 0 : cut, backward ? cut : length, *thing.rest); }
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>	drawPart(window, thing, 0, across, thing.paint);
	if (thing.rest) { drawPart(window, thing, across, length, *thing.rest); }
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
