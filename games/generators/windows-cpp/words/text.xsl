<?xml version="1.0" encoding="UTF-8"?>
<!-- text.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <text>: words in a <style>, as big as the box their letters cover. One that
     shows a number is written again each frame, and placed again if where it is
     hangs on how big it is. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:variable name="written" select="$objects[parent::group/menu/marked/@style and sprite/text or sprite/text[not(page or content/@style)]/*[self::number or self::choose or self::names or self::speaker or self::word[not(ancestor::*[@copies])]]]" />
  <!-- rows that each show numbers of their own -->
  <xsl:variable name="written-rows" select="$grids[not(ancestor::map)][count(sprite) = 1]/sprite[text/*[self::number or self::word[not(ancestor::*[@copies])] or self::place]]/.." />

  <!-- those with several looks, some of them words -->
  <xsl:variable name="written-looks" select="$grids[@many][not(ancestor::map)][sprite[2]][sprite/text/*[self::number or self::word]]" />
  <!-- and rows that each say something else -->
  <xsl:variable name="worded-rows" select="$grids[@many][rows][not(columns or sprite[2])][sprite/text][not(row[not(sprite/text/content)]) and count(row) = rows][not(row/sprite/*/*[not(self::content)] or row/sprite/*/@*)]" />

  <!-- pieces of a map with a number on them -->
  <xsl:variable name="written-cells" select="$map-groups[sprite/text/number]" />

  <xsl:template match="member/sprite | styles | style | style/@name | style/size | sprite/text | text/@style | text/content | text/size | number[parent::text]" mode="knows" />
  <xsl:template match="style" mode="knows"><xsl:if test="not(size) and //text/@style = @name">a &lt;style&gt; with no &lt;size&gt;</xsl:if></xsl:template>
  <xsl:template match="style/size | text/size" mode="knows"><xsl:if test="string(number(.)) = 'NaN'">a size that is not a plain number</xsl:if></xsl:template>
  <xsl:template match="text" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="word and count(*) = 1 and @style and ancestor::*[@copies]" />
      <xsl:when test="ancestor::map and (@style or size) and (count(../../sprite) = 1 or not(number))" />
      <xsl:when test="($worded-rows | $worded-rows/row)[count(. | current()/../..) = 1]" />
      <xsl:when test="($written-rows | $written-looks)[count(. | current()/../..) = 1]"><xsl:if test="ancestor::group[1]/velocity or ancestor::group[1]/position//centered">numbers of a group that is centered, or moves</xsl:if></xsl:when>
      <xsl:when test="ancestor::group and not(ancestor::member)">words in a group, the same for all of it</xsl:when>
      <xsl:when test="ancestor::member and ../../sprite[2] and not(../../../turns)">words that one of a group changes</xsl:when>
      <xsl:when test="ancestor::member and number[starts-with(normalize-space(.), 'self.') or not(contains(., '.'))]">a number one of a group shows</xsl:when>
      <xsl:when test="not(@style) and not(size)">words with no size</xsl:when>
      <xsl:when test="number and ../../velocity">a number that moves</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="text/number" mode="knows">
    <xsl:variable name="count"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template></xsl:variable>
    <xsl:variable name="part" select="substring-after(normalize-space(.), '.')" />
    <xsl:if test="$part != 'length' and $count = '' and not(/game/variables/variable/@name = normalize-space(current())) and not(self or scene and count(*) = 1) and not($holders[@name = substring-before(normalize-space(current()), '.')][$part = 'held' or $part = 'cards' or $part = 'hidden' or $part = 'worth' and holds/counts or $part = 'deadwood' and holds/score/melds or $part = 'pattern' and holds/score[not(melds)]]) and not($part = '@scene' and $objects[@name = substring-before(normalize-space(current()), '.')]) and not($objects[@name = substring-before(normalize-space(current()), '.')][(. | parent::group)/variables/variable/@name = $part or contains(' x y width height velocity.x velocity.y ', concat(' ', $part, ' '))])">a number nothing here has</xsl:if>
  </xsl:template>

  <!-- <place />: which of its rows it is -->
  <xsl:template match="text/place" mode="knows"><xsl:if test="not($written-rows[count(. | current()/ancestor::group[1]) = 1])">of what is not in rows</xsl:if></xsl:template>

  <!-- the files of the fonts, each once -->
  <xsl:template match="style/font | text/font" mode="knows" />
  <xsl:template match="text | style" mode="font">
    <xsl:variable name="style" select="/game/styles/style[@name = current()/@style]" />
    <xsl:value-of select="normalize-space((font | $style[not(current()/font)]/font)[1])" />
    <xsl:if test="not(font or $style/font)">assets/fonts/tuffy.ttf</xsl:if>
  </xsl:template>
  <xsl:variable name="font-files"><xsl:for-each select="//text | /game/styles/style[@name = //text//content/@style]"><file><xsl:apply-templates select="." mode="font" /></file></xsl:for-each></xsl:variable>
  <xsl:variable name="fonts" select="exsl:node-set($font-files)/file[not(. = preceding-sibling::file)]" />
  <!-- Tuffy of assets/fonts/tuffy.ttf -->
  <xsl:template name="font-name">
    <xsl:param name="path" />
    <xsl:choose>
      <xsl:when test="contains($path, '/')"><xsl:call-template name="font-name"><xsl:with-param name="path" select="substring-after($path, '/')" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="capital"><xsl:with-param name="name" select="substring-before($path, '.')" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="font-type">
    <xsl:if test="$fonts[2]">
      <xsl:text>&#10;// The fonts words are written in.&#10;enum class Font { </xsl:text>
      <xsl:for-each select="$fonts"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="font-name"><xsl:with-param name="path" select="string(.)" /></xsl:call-template></xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- constexpr Style banner{ 160, gold }; -->
  <xsl:template match="style" mode="constant">
    <xsl:text>&#9;constexpr Style </xsl:text>
    <xsl:call-template name="style-name"><xsl:with-param name="name" select="@name" /></xsl:call-template>
    <xsl:call-template name="style" />
    <xsl:text>;&#10;</xsl:text>
  </xsl:template>
  <!-- banner, or goldStyle where gold is a color -->
  <xsl:template name="style-name">
    <xsl:param name="name" />
    <xsl:call-template name="number-name">
      <xsl:with-param name="name">
        <xsl:value-of select="$name" />
        <xsl:if test="//*[self::color or self::background][normalize-space(.) = $name] or $states//group[@class = $name][not(@name = $name)] or $states//group[@name = concat($name, 's')]">Style</xsl:if>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <!-- { 160, gold }, what a text leaves out taken from its style -->
  <xsl:template name="style">
    <xsl:variable name="style" select="/game/styles/style[@name = current()/@style]" />
    <xsl:text>{ </xsl:text>
    <xsl:value-of select="normalize-space((size | $style[not(current()/size)]/size)[1])" />
    <xsl:text>, </xsl:text>
    <xsl:variable name="color" select="color | $style[not(current()/color)]/color[not(@char)]" />
    <xsl:apply-templates select="$color" mode="color" />
    <xsl:if test="not($color)">sf::Color::White</xsl:if>
    <xsl:if test="$fonts[2]"><xsl:variable name="font"><xsl:apply-templates select="." mode="font" /></xsl:variable><xsl:text>, Font::</xsl:text><xsl:call-template name="font-name"><xsl:with-param name="path" select="string($font)" /></xsl:call-template></xsl:if>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <!-- its words, without the blanks around them -->
  <xsl:template match="content" mode="words">
    <xsl:param name="text" select="concat(substring(normalize-space(.), 1, 1), substring-after(., substring(normalize-space(.), 1, 1)))" />
    <xsl:choose>
      <xsl:when test="$text != '' and normalize-space(substring($text, string-length($text))) = ''"><xsl:apply-templates select="." mode="words"><xsl:with-param name="text" select="substring($text, 1, string-length($text) - 1)" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:value-of select="$text" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- write(title, "VOLLEY", banner); -->
  <xsl:template match="sprite[text]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:value-of select="concat($indent, 'write(', $thing, ', ')" />
    <xsl:call-template name="written-together"><xsl:with-param name="pieces" select="text/*[self::content or self::number or self::choose or self::names or self::word or self::place or self::speaker]" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
    <xsl:text>, </xsl:text>
    <xsl:for-each select="text"><xsl:call-template name="text-style" /></xsl:for-each>
    <xsl:text>);&#10;</xsl:text>
  </xsl:template>
  <!-- std::string("level") + " " + shown(level) -->
  <xsl:template name="written-together">
    <xsl:param name="pieces" />
    <xsl:param name="thing" />
    <xsl:for-each select="$pieces">
      <xsl:if test="position() &gt; 1"> + " " + </xsl:if>
      <xsl:choose>
        <xsl:when test="self::place"><xsl:value-of select="concat('std::to_string(&amp;', $thing, ' - ')" /><xsl:apply-templates select="ancestor::group[1]" mode="field" /><xsl:text>.data() + 1)</xsl:text></xsl:when>
        <xsl:when test="self::word[@object]"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" />.word</xsl:when>
        <xsl:when test="self::word"><xsl:value-of select="concat($thing, '.word')" /></xsl:when>
        <xsl:when test="self::speaker">speaker()</xsl:when>
        <xsl:when test="self::choose or self::names"><xsl:apply-templates select="." mode="written" /></xsl:when>
        <xsl:when test="self::number">
          <xsl:variable name="count"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template><xsl:apply-templates select="self/ancestor::group[1][count(. | $written-rows | $written-looks) = count($written-rows | $written-looks)]/variables/variable[@name = normalize-space(current())]" mode="is-count" /></xsl:variable>
          <xsl:choose><xsl:when test="$count != '' or scene">std::to_string(</xsl:when><xsl:otherwise>shown(</xsl:otherwise></xsl:choose><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>)</xsl:text>
        </xsl:when>
        <xsl:when test="position() = 1 and last() &gt; 1">
          <xsl:text>std::string(</xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text"><xsl:apply-templates select="." mode="words" /></xsl:with-param></xsl:call-template><xsl:text>)</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="cpp-string"><xsl:with-param name="text"><xsl:apply-templates select="." mode="words" /></xsl:with-param></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="text-style">
    <xsl:apply-templates select="." mode="marked-style" />
    <xsl:choose>
      <xsl:when test="@style and not(size | color | font)"><xsl:call-template name="style-name"><xsl:with-param name="name" select="@style" /></xsl:call-template></xsl:when>
      <xsl:when test="ancestor::group[1]/menu/marked/@style">Style<xsl:call-template name="style" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="style" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="ancestor::group[1]/menu/marked/@style">)</xsl:if>
  </xsl:template>

  <xsl:template name="write-numbers">
    <xsl:if test="$written or $written-cells or $written-rows or $written-looks">
      <xsl:text>
	// The words that show a number, as it is now.
	void Game::writeNumbers()
	{
</xsl:text>
      <xsl:for-each select="$written">
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:if test="sprite[2]"><xsl:text>&#9;&#9;become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:value-of select="concat('(', $field, '.look);&#10;')" /></xsl:if>
        <xsl:apply-templates select="sprite[not(../sprite[2])]" mode="look"><xsl:with-param name="thing" select="$field" /></xsl:apply-templates>
        <xsl:variable name="hangs"><xsl:apply-templates select="." mode="hangs-on-size" /></xsl:variable>
        <xsl:if test="$hangs != '' and not(sprite[2])"><xsl:apply-templates select="." mode="put-in-place" /></xsl:if>
      </xsl:for-each>
      <xsl:for-each select="$written-cells">
        <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
        <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates><xsl:text>&#9;&#9;{&#10;</xsl:text>
        <xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
        <xsl:value-of select="concat('&#9;&#9;&#9;putInCell(', $one, ', ')" /><xsl:apply-templates select=".." mode="field" /><xsl:value-of select="concat(', ', $one, '.cell);&#10;&#9;&#9;}&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$written-rows">
        <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
        <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates><xsl:text>&#9;&#9;{&#10;</xsl:text>
        <xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates><xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$written-looks">
        <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
        <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
        <xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { become')" /><xsl:apply-templates select="." mode="become-title" /><xsl:value-of select="concat('(', $one, ', ', $one, '.look); }&#10;')" />
      </xsl:for-each>
      <!-- what stands beside words that grow -->
      <xsl:apply-templates select="$objects[position//*[not(*)][substring-after(normalize-space(.), '.') = 'width' or substring-after(normalize-space(.), '.') = 'height'][substring-before(normalize-space(.), '.') = $written/@name]][count(. | $written) != count($written)][not(position/*[@update])]" mode="put-in-place" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="text" mode="verb">
// How words look: pixels to the em, and their color.
struct Style
{
	unsigned size;
	sf::Color color;
<xsl:if test="$fonts[2]">	Font font;
</xsl:if>};

// How big words are drawn: the box their letters cover (main.cpp, which has the
// font).
sf::Vector2f measured(const std::string&amp; text, unsigned size<xsl:if test="$fonts[2]">, Font in</xsl:if>);

inline void write(Thing&amp; thing, const std::string&amp; text, const Style&amp; style)
{
	thing.color = style.color;
	if (thing.text == text &amp;&amp; thing.textSize == style.size<xsl:if test="$fonts[2]"> &amp;&amp; thing.font == style.font</xsl:if>) { return; }
	thing.text = text;
	thing.textSize = style.size;
<xsl:if test="$fonts[2]">	thing.font = style.font;
</xsl:if>	thing.size = measured(text, style.size<xsl:if test="$fonts[2]">, style.font</xsl:if>);
}
<xsl:if test="$worded-rows">
template &lt;typename Things&gt;
void writeEach(Things&amp; things, std::initializer_list&lt;const char*&gt; lines, const Style&amp; style)
{
	auto thing = things.begin();
	for (const char* line : lines) { write(*thing++, line, style); }
}
</xsl:if></xsl:template>

  <!-- shows one that is no count -->
  <xsl:template match="number" mode="verb">
    <xsl:variable name="others"><xsl:for-each select="//text/number | //paragraph/number"><xsl:variable name="count"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template></xsl:variable><xsl:if test="$count = '' and not(scene)">yes</xsl:if></xsl:for-each></xsl:variable>
    <xsl:if test="$others != ''">
// A number in words: 120, or 0.250000 for one that is not whole.
inline std::string shown(float number)
{
	return number == std::floor(number) ? std::to_string(static_cast&lt;long long>(number)) : std::to_string(number);
}
</xsl:if>
  </xsl:template>

  <xsl:template match="text" mode="window-prototype"><xsl:text>const sf::Font&amp; font(</xsl:text><xsl:if test="$fonts[2]">Font which</xsl:if><xsl:text>);&#10;</xsl:text></xsl:template>
  <xsl:template match="text" mode="window">
const sf::Font&amp; font(<xsl:if test="$fonts[2]">Font which</xsl:if>)
{
<xsl:for-each select="$fonts"><xsl:variable name="its"><xsl:call-template name="font-name"><xsl:with-param name="path" select="string(.)" /></xsl:call-template></xsl:variable>	static const sf::Font <xsl:value-of select="concat(translate(substring($its, 1, 1), $upper, $lower), substring($its, 2), '(&quot;', ., '&quot;);&#10;')" /></xsl:for-each>
<xsl:text>	return </xsl:text><xsl:for-each select="$fonts"><xsl:variable name="its"><xsl:call-template name="font-name"><xsl:with-param name="path" select="string(.)" /></xsl:call-template></xsl:variable><xsl:if test="position() != last()"><xsl:value-of select="concat('which == Font::', $its, ' ? ')" /></xsl:if><xsl:value-of select="concat(translate(substring($its, 1, 1), $upper, $lower), substring($its, 2))" /><xsl:if test="position() != last()"> : </xsl:if></xsl:for-each>;
}

sf::Vector2f measured(const std::string&amp; text, unsigned size<xsl:if test="$fonts[2]">, Font in</xsl:if>)
{
	return sf::Text(font(<xsl:if test="$fonts[2]">in</xsl:if>), text, size).getLocalBounds().size;
}
</xsl:template>
</xsl:stylesheet>
