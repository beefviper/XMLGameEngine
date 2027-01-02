<?xml version="1.0" encoding="UTF-8"?>
<!-- bitmap.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Pictures written as text, a letter a square: a constant each, and a thing
     shows one. A look that changes some of a picture (its colors, its size,
     which way round) is a constant of its own, made on that picture's rows. How
     big each comes out is worked out beforehand (../../words/prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/pictures | pictures/bitmap | pictures/bitmap/@name | sprite/bitmap | bitmap/@from | bitmap/@style
      | bitmap/row | bitmap/scale | bitmap/color/@char | bitmap/flip | bitmap/width | bitmap/height | style/scale | style/color/@char" mode="knows" />
  <xsl:template match="bitmap/@scene | look | look/@name | look/bitmap" mode="knows" />
  <xsl:template match="sprite/bitmap" mode="knows" priority="1">
    <xsl:if test="../../sprite/text and not($written-looks[count(. | current()/../..) = 1])">beside words among its looks</xsl:if>
  </xsl:template>

  <xsl:key name="picture" match="pictures/bitmap" use="@name" />
  <!-- looks that change a picture the same way are one -->
  <!-- those of lines (line.xsl), and those in rows -->
  <xsl:variable name="in-rows" select="$bitmaps[row or key('picture', @from)/row or $pixels and (polygon or key('picture', @from)/polygon)]" />
  <xsl:key name="picture-made" match="objects//sprite/bitmap[not(@scene)] | look/bitmap | particle/sprite/bitmap" use="concat(@from, @drawing, ' ', @style, ' ', flip, ' ', normalize-space(.), ' ', line[1]/color, ' ', color[1]/@char, color[2]/@char, color[3]/@char, color[4]/@char)" />
  <xsl:variable name="bitmaps" select="//objects//sprite/bitmap[not(@scene)] | $scenes/scene/look/bitmap | $animated/frame/bitmap | $outline-pictures | $particles/sprite/bitmap | $bar-pictures" />
  <!-- those a thing shows; a wall has its own way to -->
  <xsl:variable name="shown-pictures" select="$bitmaps[not(ancestor::outline)]" />
  <xsl:variable name="made-pictures" select="$bitmaps[not(@from) or @style or row or scale or color or flip][generate-id() = generate-id(key('picture-made', concat(@from, @drawing, ' ', @style, ' ', flip, ' ', normalize-space(.), ' ', line[1]/color, ' ', color[1]/@char, color[2]/@char, color[3]/@char, color[4]/@char))[1]) or parent::frame or ancestor::outline]" />
  <xsl:variable name="flips" select="$made-pictures/flip | pictures/bitmap/flip" />

  <!-- rocketPicture; gateOpenPicture for one look of the gate -->
  <xsl:template match="pictures/bitmap" mode="called">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' picture')" /></xsl:call-template>
  </xsl:template>
  <!-- *wave().raiders: another in each scene (../prepare.xsl) -->
  <xsl:template match="bitmap[@scene]" mode="called" priority="2"><xsl:text>*</xsl:text><xsl:apply-templates select="$scenes" mode="scene-one" /><xsl:text>().</xsl:text><xsl:call-template name="scene-look-name"><xsl:with-param name="name" select="@scene" /></xsl:call-template></xsl:template>
  <xsl:template match="sprite/bitmap | look/bitmap" mode="called">
    <xsl:choose>
      <xsl:when test="@from and not(@style or row or scale or color or flip)"><xsl:apply-templates select="key('picture', @from)" mode="called" /></xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="key('picture-made', concat(@from, @drawing, ' ', @style, ' ', flip, ' ', normalize-space(.), ' ', line[1]/color, ' ', color[1]/@char, color[2]/@char, color[3]/@char, color[4]/@char))[1]">
          <xsl:variable name="name">
            <xsl:value-of select="ancestor::*[self::object or self::member or self::group or self::particle][1]/@name" />
            <xsl:if test="parent::look"><xsl:value-of select="concat(../@name, ' ', ancestor::scene/@name)" /></xsl:if>
            <xsl:if test="ancestor::member[not(@name)]"><xsl:value-of select="concat(ancestor::group[1]/@name, count(ancestor::member/preceding-sibling::member) + 1)" /></xsl:if>
            <xsl:if test="../../sprite[2]"><xsl:value-of select="concat(' ', ../@name)" /></xsl:if>
          </xsl:variable>
          <xsl:call-template name="camel">
            <xsl:with-param name="name"><xsl:value-of select="$name" /><xsl:if test="key('picture', $name)[@name = $bitmaps[not(row or line)]/@from]"> own</xsl:if> picture</xsl:with-param>
          </xsl:call-template>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- emberPicture2, the second of the ember's -->
  <xsl:template match="frame/bitmap" mode="called">
    <xsl:choose>
      <xsl:when test="@from and not(@style or row or scale or color or flip)"><xsl:apply-templates select="key('picture', @from)" mode="called" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="animation"><xsl:apply-templates select="ancestor::animation" mode="called" /></xsl:variable>
        <xsl:value-of select="concat(substring($animation, 1, string-length($animation) - string-length('Animation')), 'Picture', count(../preceding-sibling::frame) + 1)" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="picture-constants">
    <xsl:if test="$bitmaps">
      <xsl:call-template name="drawing-files" />
      <xsl:if test="$in-rows"><xsl:text>
	// The pictures: a letter a square, how many pixels wide and high that is, and
	// the color of each letter. A dot is clear.
</xsl:text></xsl:if>
      <xsl:if test="$drawn-with-lines">&#10;&#9;// The drawings: each line from where to where, how thick, and its color.&#10;</xsl:if>
      <xsl:apply-templates select="pictures/bitmap[@name = $bitmaps[not(row or line)]/@from]" mode="constant" />
      <xsl:apply-templates select="$made-pictures" mode="constant" />
      <xsl:call-template name="animation-constants" />
    </xsl:if>
  </xsl:template>

  <!-- What a look leaves out is as in the picture it is from, and what neither
       says as in a style. -->
  <xsl:template match="bitmap[line]" mode="constant" priority="1"><xsl:call-template name="lines-constant" /></xsl:template>
  <xsl:template match="bitmap" mode="constant">
    <xsl:variable name="from" select="self::*[parent::sprite or parent::frame or parent::look or ancestor::outline]/@from" />
    <xsl:variable name="picture" select="key('picture', $from)" />
    <xsl:variable name="style" select="/game/styles/style[@name = current()/@style]" />
    <xsl:variable name="its-style" select="/game/styles/style[@name = $picture/@style]" />
    <xsl:variable name="scale" select="(scale | $picture/scale[not(current()/scale)] | $style/scale[not(current()/scale or $picture/scale)] | $its-style/scale[not(current()/scale or $picture/scale or $style/scale)])[1]" />
    <xsl:variable name="flip" select="(flip | $picture/flip[not(current()/flip)][current()/row])[1]" />
    <xsl:variable name="turned" select="concat(substring('mirrored(', 1, 9 * ($flip = 'horizontal')), substring('upsideDown(', 1, 11 * ($flip = 'vertical')))" />
    <xsl:text>&#9;inline const Picture </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ </xsl:text>
    <xsl:value-of select="$turned" />
    <xsl:choose>
      <xsl:when test="row">
        <xsl:text>{&#10;</xsl:text>
        <xsl:for-each select="row"><xsl:value-of select="concat('&#9;&#9;&quot;', normalize-space(.), '&quot;,&#10;')" /></xsl:for-each>
        <xsl:text>&#9;}</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$picture" mode="called" /><xsl:text>.rows</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$turned != ''">)</xsl:if>
    <xsl:text>, </xsl:text>
    <xsl:choose>
      <xsl:when test="$scale"><xsl:value-of select="number($scale)" /><xsl:if test="contains(number($scale), '.')">f</xsl:if></xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
    <xsl:text>, { </xsl:text>
    <xsl:call-template name="letter-colors">
      <xsl:with-param name="rows" select="row | $picture/row[not(current()/row)]" />
      <xsl:with-param name="first" select="color" />
      <xsl:with-param name="then" select="$picture/color" />
      <xsl:with-param name="third" select="$style/color" />
      <xsl:with-param name="last" select="$its-style/color" />
    </xsl:call-template>
    <xsl:text> }</xsl:text>
    <xsl:variable name="letters"><xsl:apply-templates select="." mode="solid-letters" /></xsl:variable>
    <xsl:if test="$letters != ''"><xsl:value-of select="concat(substring(', {}', 1, 4 * boolean($drawn-with-lines)), ', &quot;', $letters, '&quot;')" /></xsl:if>
    <xsl:text> };&#10;</xsl:text>
  </xsl:template>

  <!-- <solid char>: only those letters of its pictures touch others -->
  <xsl:variable name="solids" select="($kinds | $outer-groups)/collisions/solid" />
  <xsl:template match="collisions/solid | solid/@char" mode="knows" />
  <xsl:template match="collisions/solid" mode="knows" priority="1">
    <xsl:variable name="its" select="../.." />
    <xsl:choose>
      <xsl:when test="../type[normalize-space(.) != 'pixel'] or not(../type)">of what is touched by a box</xsl:when>
      <xsl:when test="$kinds[not(count(. | $its | $its//group) = count($its | $its//group))][(. | ancestor::group)/collisions/type][.//bitmap/@from = $its//bitmap/@from]">of a picture another shows too</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="bitmap" mode="solid-letters">
    <xsl:for-each select="(ancestor::*[self::object or self::group] | $kinds[current()/parent::pictures][.//bitmap/@from = current()/@name]/ancestor-or-self::*[self::object or self::group])/collisions/solid"><xsl:value-of select="@char" /></xsl:for-each>
  </xsl:template>

  <!-- { '*', red }, { 'w', sf::Color::White }: of each letter, what is said first.
       The plain one is white when nothing says. -->
  <xsl:template name="letter-colors">
    <xsl:param name="rows" />
    <xsl:param name="first" />
    <xsl:param name="then" />
    <xsl:param name="third" />
    <xsl:param name="last" />
    <xsl:variable name="said" select="$first
        | $then[not(string(@char) = $first/@char) and not(not(@char) and $first[not(@char)])]" />
    <xsl:variable name="also" select="$said | $third[not(string(@char) = $said/@char) and not(not(@char) and $said[not(@char)])]" />
    <xsl:variable name="all" select="$also | $last[not(string(@char) = $also/@char) and not(not(@char) and $also[not(@char)])]" />
    <xsl:variable name="plain" select="$rows[contains(., '*')]" />
    <xsl:if test="$plain">
      <xsl:text>{ '*', </xsl:text>
      <xsl:apply-templates select="$all[not(@char)][1]" mode="color" /><xsl:if test="not($all[not(@char)])">sf::Color::White</xsl:if>
      <xsl:text> }</xsl:text>
    </xsl:if>
    <xsl:variable name="colored"><xsl:for-each select="$all[@char]"><xsl:if test="$rows[contains(., current()/@char)]"><xsl:value-of select="@char" /></xsl:if></xsl:for-each></xsl:variable>
    <xsl:for-each select="$all[@char][contains($colored, @char)]"><xsl:if test="$plain or position() &gt; 1">, </xsl:if><xsl:value-of select="concat(&quot;{ '&quot;, @char, &quot;', &quot;)" /><xsl:apply-templates select="." mode="color" /><xsl:text> }</xsl:text></xsl:for-each>
  </xsl:template>

  <xsl:template match="sprite[bitmap]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:value-of select="concat($indent, 'show(', $thing, ', ')" /><xsl:apply-templates select="bitmap" mode="called" /><xsl:text>);&#10;</xsl:text>
    <xsl:call-template name="in-its-square"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
  </xsl:template>

  <!-- in verbs.h, before the things that show them -->
  <xsl:template name="picture-type">
    <xsl:if test="$palettes">
// The color of some of a picture's letters.
using Palette = std::map&lt;char, sf::Color&gt;;
</xsl:if>
    <xsl:call-template name="line-type" />
    <xsl:call-template name="polygon-type" />
    <xsl:call-template name="drawing-type" />
    <xsl:if test="$pixels and $in-rows">
      <xsl:text>
</xsl:text><xsl:if test="$solids"><xsl:text>// Whether a square of a picture touches others: one of those letters, or any but a dot.
inline bool isSolid(char square, const std::string&amp; letters)
{
	return letters.empty() ? square != '.' : letters.find(square) != std::string::npos;
}

</xsl:text></xsl:if><xsl:text>// The </xsl:text><xsl:choose><xsl:when test="$solids">solid squares</xsl:when><xsl:otherwise>squares drawn</xsl:otherwise></xsl:choose><xsl:text> in the rows of a picture: a box for each run of them.
inline std::vector&lt;Box&gt; solidParts(const std::vector&lt;std::string&gt;&amp; rows, float scale</xsl:text><xsl:if test="$solids">, const std::string&amp; letters</xsl:if><xsl:text>)
{
	std::vector&lt;Box&gt; parts;
	for (std::size_t down = 0; down &lt; rows.size(); ++down)
	{
		const std::string&amp; row = rows[down];
</xsl:text><xsl:choose><xsl:when test="$solids"><xsl:text>		for (std::size_t to = 0; to &lt; row.size(); ++to)
		{
			const std::size_t from = to;
			while (to &lt; row.size() &amp;&amp; isSolid(row[to], letters)) { ++to; }
			if (to > from) { parts.push_back({ sf::Vector2f(sf::Vector2{ from, down }) * scale, sf::Vector2f(sf::Vector2{ to - from, std::size_t{ 1 } }) * scale }); }
		}
</xsl:text></xsl:when><xsl:otherwise><xsl:text>		for (std::size_t from = row.find_first_not_of('.'); from != std::string::npos;)
		{
			const std::size_t to = std::min(row.find('.', from), row.size());
			parts.push_back({ sf::Vector2f(sf::Vector2{ from, down }) * scale, sf::Vector2f(sf::Vector2{ to - from, std::size_t{ 1 } }) * scale });
			from = row.find_first_not_of('.', to);
		}
</xsl:text></xsl:otherwise></xsl:choose><xsl:text>	}
	return parts;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$bitmaps">
      <xsl:if test="$in-rows"><xsl:text>
// A picture in rows of squares, a letter each: how many pixels a square is wide
// and high, and the color of each letter. A dot is clear.</xsl:text></xsl:if>
      <xsl:if test="$drawn-with-lines"><xsl:text>
// A picture of lines</xsl:text><xsl:if test="$in-rows"> has no rows</xsl:if>.</xsl:if>
      <xsl:if test="$with-polygons"><xsl:text>
// A picture of filled shapes</xsl:text><xsl:if test="$in-rows or $drawn-with-lines"> has <xsl:if test="$in-rows">no rows</xsl:if><xsl:if test="$in-rows and $drawn-with-lines"> and </xsl:if><xsl:if test="$drawn-with-lines">no lines</xsl:if></xsl:if>.</xsl:if>
      <xsl:text>
struct Picture
{
</xsl:text>
      <xsl:if test="$in-rows">&#9;std::vector&lt;std::string&gt; rows;&#10;&#9;float scale;&#10;&#9;std::map&lt;char, sf::Color&gt; colors;&#10;</xsl:if>
      <xsl:if test="$drawn-with-lines">&#9;std::vector&lt;Line&gt; lines<xsl:if test="$painted">{}</xsl:if>;&#10;</xsl:if>
      <xsl:if test="$with-polygons">&#9;std::vector&lt;Polygon&gt; polygons<xsl:if test="$in-rows or $drawn-with-lines">{}</xsl:if>;&#10;</xsl:if>
      <xsl:if test="$with-drawings">&#9;Drawing drawing{};&#10;</xsl:if>
      <xsl:if test="$solids">&#9;std::string letters{}; // the only ones that touch others, when not all do&#10;</xsl:if>
      <xsl:if test="$pixels">&#9;std::vector&lt;Box&gt; solid = <xsl:choose>
        <xsl:when test="not($drawn-with-lines)">solidParts(rows, scale<xsl:if test="$solids">, letters</xsl:if>)</xsl:when>
        <xsl:when test="not($in-rows)">pixelsOf(lines, sizeOf(lines))</xsl:when>
        <xsl:otherwise>lines.empty() ? solidParts(rows, scale<xsl:if test="$solids">, letters</xsl:if>) : pixelsOf(lines, sizeOf(lines))</xsl:otherwise>
      </xsl:choose>;&#10;</xsl:if>
      <xsl:if test="$holed">&#9;int holes = 0; // cut in it, and it is painted again with each&#10;</xsl:if>
      <xsl:text>};&#10;</xsl:text>
      <xsl:call-template name="picture-size" />
    </xsl:if>
    <xsl:call-template name="animation-type" />
    <xsl:if test="$flips = 'horizontal'">
      <xsl:text>
inline std::vector&lt;std::string&gt; mirrored(std::vector&lt;std::string&gt; rows)
{
	for (std::string&amp; row : rows) { std::reverse(row.begin(), row.end()); }
	return rows;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$flips = 'vertical'">
      <xsl:text>
inline std::vector&lt;std::string&gt; upsideDown(std::vector&lt;std::string&gt; rows)
{
	std::reverse(rows.begin(), rows.end());
	return rows;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="bitmap" mode="verb">
    <xsl:if test="$shown-pictures">
      <xsl:text>
// Drawn as that picture, as big as its squares make it.
inline void show(Thing&amp; thing, const Picture&amp; picture)
{
	thing.picture = &amp;picture;
</xsl:text><xsl:if test="$cuts | $images">&#9;thing.sheet = nullptr;&#10;</xsl:if><xsl:text>&#9;thing.size = </xsl:text><xsl:choose><xsl:when test="$drawn-with-lines or $turned-pixels or $with-polygons or $with-drawings">sizeOf(picture)</xsl:when><xsl:otherwise>sf::Vector2f(sf::Vector2{ picture.rows.front().size(), picture.rows.size() }) * picture.scale</xsl:otherwise></xsl:choose><xsl:text>;&#10;</xsl:text>
      <xsl:if test="$moving-looks">&#9;thing.animation = nullptr;&#10;&#9;thing.at = 0;&#10;&#9;thing.shownFor = 0;&#10;</xsl:if>
      <xsl:text>}
</xsl:text>
      <xsl:call-template name="animation-verbs" />
    </xsl:if>
  </xsl:template>

  <xsl:template match="bitmap" mode="window-prototype"><xsl:if test="$painted">const sf::Texture&amp; painted(const Picture&amp; picture<xsl:if test="$palettes">, const Palette* wears</xsl:if>);&#10;</xsl:if></xsl:template>
  <xsl:template match="bitmap" mode="window">
    <xsl:if test="$painted">
      <xsl:text>
// A picture painted </xsl:text><xsl:choose><xsl:when test="$in-rows">square by square</xsl:when><xsl:when test="not($with-polygons)">from its drawing</xsl:when><xsl:otherwise>row by row</xsl:otherwise></xsl:choose><xsl:text>, once: from then on it is drawn whole</xsl:text><xsl:if test="$holed">,
// until a hole is cut in it</xsl:if><xsl:text>.
const sf::Texture&amp; painted(const Picture&amp; picture</xsl:text><xsl:if test="$palettes">, const Palette* wears</xsl:if><xsl:text>)
{
</xsl:text><xsl:choose><xsl:when test="$holed"><xsl:text>	struct Painting
	{
		sf::Texture texture;
		int holes;
	};
	static std::map&lt;const Picture*, Painting&gt; all;
	if (const auto done = all.find(&amp;picture); done != all.end() &amp;&amp; done->second.holes == picture.holes) { return done->second.texture; }
</xsl:text></xsl:when><xsl:when test="$palettes"><xsl:text>	static std::map&lt;std::pair&lt;const Picture*, const Palette*&gt;, sf::Texture&gt; all;
	const std::pair look{ &amp;picture, wears };
	if (const auto done = all.find(look); done != all.end()) { return done->second; }
</xsl:text></xsl:when><xsl:otherwise><xsl:text>	static std::map&lt;const Picture*, sf::Texture&gt; all;
	if (const auto done = all.find(&amp;picture); done != all.end()) { return done->second; }
</xsl:text></xsl:otherwise></xsl:choose>
      <xsl:if test="$with-drawings"><xsl:text>&#9;</xsl:text><xsl:if test="$in-rows or $with-polygons">if (!picture.drawing.file.empty()) { </xsl:if>return all.<xsl:choose><xsl:when test="$holed">insert_or_assign(&amp;picture, Painting{ sf::Texture(drawn(picture.drawing)), 0 }).first->second.texture;</xsl:when><xsl:otherwise>try_emplace(&amp;picture, drawn(picture.drawing)).first->second;</xsl:otherwise></xsl:choose><xsl:if test="$in-rows or $with-polygons"> }</xsl:if><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:if test="$in-rows or $with-polygons">
      <xsl:text>
	const sf::Vector2u size(</xsl:text><xsl:choose><xsl:when test="$with-polygons and $in-rows">picture.polygons.empty() ? sf::Vector2u(sf::Vector2{ picture.rows.front().size(), picture.rows.size() }) : sf::Vector2u(sizeOf(picture))</xsl:when><xsl:when test="$with-polygons">sizeOf(picture)</xsl:when><xsl:otherwise>sf::Vector2{ picture.rows.front().size(), picture.rows.size() }</xsl:otherwise></xsl:choose><xsl:text>);
	sf::Image image(size, sf::Color::Transparent);
</xsl:text>
      <xsl:if test="$with-polygons"><xsl:call-template name="paint-polygons"><xsl:with-param name="indent" select="'&#9;'" /></xsl:call-template></xsl:if>
      <xsl:if test="$in-rows"><xsl:text>	for (unsigned y = 0; y &lt; </xsl:text><xsl:choose><xsl:when test="$with-polygons">picture.rows.size()</xsl:when><xsl:otherwise>size.y</xsl:otherwise></xsl:choose><xsl:text>; ++y)
	{
		for (unsigned x = 0; x &lt; size.x; ++x)
		{
			const char letter = picture.rows[y][x];
</xsl:text><xsl:if test="$palettes">			const auto&amp; colors = wears &amp;&amp; wears->contains(letter) ? *wears : picture.colors;
</xsl:if><xsl:text>			if (letter != '.') { image.setPixel({ x, y }, </xsl:text><xsl:if test="not($palettes)">picture.</xsl:if><xsl:text>colors.at(letter)); }
		}
	}
</xsl:text></xsl:if><xsl:choose><xsl:when test="$holed"><xsl:text>	return all.insert_or_assign(&amp;picture, Painting{ sf::Texture(image), picture.holes }).first->second.texture;
}
</xsl:text></xsl:when><xsl:otherwise><xsl:text>	return all.try_emplace(</xsl:text><xsl:choose><xsl:when test="$palettes">look</xsl:when><xsl:otherwise>&amp;picture</xsl:otherwise></xsl:choose><xsl:text>, image).first->second;
}
</xsl:text></xsl:otherwise></xsl:choose>
      </xsl:if>
      <xsl:if test="not($in-rows or $with-polygons)">}&#10;</xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
