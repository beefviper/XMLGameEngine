<?xml version="1.0" encoding="UTF-8"?>
<!-- sheet.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- Pictures from files, whole (<image>) or a cell of a sheet of them (<cell
     sheet="tins">): the file, and how it is cut, is a constant, a whole picture
     being a sheet of one. How big each comes out is worked out beforehand
     (../../words/images.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:variable name="cuts" select="//objects//sprite/cell" />
  <xsl:variable name="images" select="//objects//sprite/image" />
  <xsl:variable name="sheets" select="/game/pictures/sheet[@name = $cuts/@sheet]" />
  <xsl:key name="image-file" match="objects//sprite/image" use="normalize-space(path)" />
  <xsl:variable name="image-files" select="$images[generate-id() = generate-id(key('image-file', normalize-space(path))[1])]" />
  <xsl:variable name="picture-files" select="$image-files/path | $sheets/path | $drawing-files" />

  <xsl:template match="sprite/image | image/path | image/width | image/height | pictures/sheet | sheet/@name | sheet/path | sheet/cell | sheet/cell/width | sheet/cell/height
      | sheet/margin | sheet/gap | sheet/columns | sheet/rows | cell/@sheet | sprite/cell/column | sprite/cell/row | sprite/cell/width | sprite/cell/height | sprite/cell/scale" mode="knows" />
  <xsl:template match="sprite/cell" mode="knows">
    <xsl:choose>
      <xsl:when test="not(width)">of a sheet that says no size</xsl:when>
      <xsl:when test="../../sprite[text or rectangle or circle]">beside other looks</xsl:when>
      <xsl:when test="ancestor::*[self::object or self::group]/collisions/type">that touches by its pixels</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- tins; galleryImage of gallery.png -->
  <xsl:template match="sheet" mode="called"><xsl:call-template name="cpp-name" /></xsl:template>
  <!-- not as the things that show it are -->
  <xsl:template match="sheet[@name = //states//objects/*/@name]" mode="called"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' sheet')" /></xsl:call-template></xsl:template>
  <xsl:template match="image" mode="called">
    <xsl:variable name="file"><xsl:call-template name="after-last"><xsl:with-param name="path" select="normalize-space(path)" /></xsl:call-template></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(substring-before($file, '.'), ' image')" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="after-last">
    <xsl:param name="path" />
    <xsl:choose>
      <xsl:when test="contains($path, '/')"><xsl:call-template name="after-last"><xsl:with-param name="path" select="substring-after($path, '/')" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$path" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="sheet-constants">
    <xsl:if test="$sheets | $image-files">
      <xsl:text>
	// The pictures in files: how big one is there</xsl:text><xsl:if test="$sheets/margin | $sheets/gap">, how far in from its edge the first
	// one is and how far apart they are</xsl:if><xsl:text>.
</xsl:text>
      <xsl:for-each select="$image-files">
        <xsl:text>&#9;inline const Sheet </xsl:text><xsl:apply-templates select="." mode="called" />
        <xsl:value-of select="concat('{ &quot;', normalize-space(path), '&quot;, { ', number(width), ', ', number(height), ' } };&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$sheets">
        <xsl:variable name="cut" select="$cuts[@sheet = current()/@name][1]" />
        <xsl:variable name="scale" select="sum($cut/scale) + not($cut/scale)" />
        <xsl:text>&#9;inline const Sheet </xsl:text><xsl:apply-templates select="." mode="called" />
        <xsl:value-of select="concat('{ &quot;', normalize-space(path), '&quot;, { ', $cut/width div $scale, ', ', $cut/height div $scale, ' }')" />
        <xsl:if test="margin or gap"><xsl:value-of select="concat(', ', sum(margin), ', ', sum(gap))" /></xsl:if>
        <xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- show(target, tins, 2, 1); -->
  <xsl:template match="sprite[cell]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:value-of select="concat($indent, 'show(', $thing, ', ')" /><xsl:apply-templates select="/game/pictures/sheet[@name = current()/cell/@sheet]" mode="called" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="cell/column" mode="value" />
    <!-- its own, by where it is in its group -->
    <xsl:if test="not(cell/column)"><xsl:value-of select="concat($thing, '.', ../columns/@name)" /></xsl:if>
    <xsl:text>, </xsl:text><xsl:apply-templates select="cell/row" mode="value" />
    <xsl:if test="not(cell/row)"><xsl:value-of select="concat($thing, '.', ../rows/@name)" /></xsl:if>
    <xsl:if test="cell/scale"><xsl:text>, </xsl:text><xsl:apply-templates select="cell/scale" mode="value" /></xsl:if>
    <xsl:text>);&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="sprite[image]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:value-of select="concat($indent, 'show(', $thing, ', ')" /><xsl:apply-templates select="image" mode="called" /><xsl:text>);&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="sheet-type">
    <xsl:if test="$cuts | $images">
      <xsl:text>
// A picture in a file, or many of one size in columns and rows: how big one is,
// how far the first is from the edge and how far apart they are.
struct Sheet
{
	const char* file;
	sf::Vector2i cell;
	int margin = 0;
	int gap = 0;
};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="sheet-field">
    <xsl:if test="$cuts | $images">&#9;const Sheet* sheet = nullptr; // drawn as a cell of that when it has one&#10;&#9;sf::Vector2i cut{ 1, 1 }; // which column and row of it&#10;</xsl:if>
  </xsl:template>

  <!-- one of the two writes it for both -->
  <xsl:template name="sheet-verb">
// Drawn as that picture of a sheet, so many times as big.
inline void show(Thing&amp; thing, const Sheet&amp; sheet, int column = 1, int row = 1, float scale = 1)
{
	thing.sheet = &amp;sheet;
	thing.cut = { column, row };
	thing.size = sf::Vector2f(sheet.cell) * scale;
<xsl:if test="$bitmaps">	thing.picture = nullptr;
</xsl:if>}
</xsl:template>
  <xsl:template match="cell[@sheet]" mode="verb"><xsl:if test="not($images)"><xsl:call-template name="sheet-verb" /></xsl:if></xsl:template>
  <xsl:template match="image" mode="verb"><xsl:call-template name="sheet-verb" /></xsl:template>

  <xsl:template name="sheet-prototype">
    <xsl:if test="$cuts | $images">const sf::Texture&amp; loaded(const char* file);&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="sheet-window">
    <xsl:if test="$cuts | $images">
// A picture in a file, read once.
const sf::Texture&amp; loaded(const char* file)
{
	static std::map&lt;std::string, sf::Texture&gt; all;
	if (const auto done = all.find(file); done != all.end()) { return done->second; }
	return all.try_emplace(file, file).first->second;
}
</xsl:if>
  </xsl:template>
  <xsl:template name="draw-sheets">
    <xsl:if test="$cuts | $images">
      <xsl:text>	if (thing.sheet)
	{
		const Sheet&amp; sheet = *thing.sheet;
		const sf::Vector2i apart = sheet.cell + sf::Vector2i{ sheet.gap, sheet.gap };
		const sf::Vector2i corner{ sheet.margin + (thing.cut.x - 1) * apart.x, sheet.margin + (thing.cut.y - 1) * apart.y };
		sf::Sprite sprite(loaded(sheet.file), { corner, sheet.cell });
		sprite.setPosition(</xsl:text><xsl:value-of select="$drawn-at" /><xsl:text>);
		sprite.setScale(thing.size.componentWiseDiv(sf::Vector2f(sheet.cell)));
		</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(sprite);
		return;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
