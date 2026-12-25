<?xml version="1.0" encoding="UTF-8"?>
<!-- drawing.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <svg>: a picture that is a part of a drawing in an SVG file, <bitmap drawing="...">
     (../../words/drawings.xsl). LunaSVG draws it, once, and it is shown as any other
     painted picture is (bitmap.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="with-drawings" select="$bitmaps[@drawing]" />
  <xsl:key name="drawing-file" match="objects//bitmap" use="@drawing" />
  <xsl:variable name="drawing-files" select="$with-drawings[generate-id() = generate-id(key('drawing-file', @drawing)[1])]/@drawing" />

  <xsl:template match="bitmap/@drawing | bitmap/part | bitmap/hide | part/x | part/y | part/width | part/height" mode="knows" />
  <xsl:template match="bitmap[@drawing]" mode="knows" priority="1">
    <xsl:if test="ancestor::*[self::object or self::group]/collisions/type">from a drawing, touched where it is drawn</xsl:if>
  </xsl:template>

  <!-- inline const Picture beamPicture{ {}, 1, {}, { prismsheet, { 46, 4 }, { 4, 24 }, 1.5f, "#backdrop{display:none}" } }; -->
  <xsl:template match="bitmap[@drawing]" mode="constant" priority="1">
    <xsl:text>&#9;inline const Picture </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ </xsl:text>
    <xsl:if test="$in-rows">{}, 1, {}, </xsl:if><xsl:if test="$drawn-with-lines">{}, </xsl:if><xsl:if test="$with-polygons">{}, </xsl:if>
    <xsl:text>{ </xsl:text><xsl:apply-templates select="@drawing" mode="called" />
    <xsl:text>, </xsl:text><xsl:for-each select="part"><xsl:call-template name="part-pair"><xsl:with-param name="x" select="x" /><xsl:with-param name="y" select="y" /></xsl:call-template>, <xsl:call-template name="part-pair"><xsl:with-param name="x" select="width" /><xsl:with-param name="y" select="height" /></xsl:call-template></xsl:for-each>
    <xsl:if test="scale or hide or flip"><xsl:text>, </xsl:text><xsl:choose><xsl:when test="scale"><xsl:apply-templates select="scale" mode="value" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose></xsl:if>
    <xsl:if test="hide or flip"><xsl:text>, "</xsl:text><xsl:for-each select="hide"><xsl:value-of select="concat('#', normalize-space(.), '{display:none}')" /></xsl:for-each>"</xsl:if>
    <xsl:if test="flip"><xsl:value-of select="concat(', ', boolean(flip = 'horizontal'), ', ', boolean(flip = 'vertical'))" /></xsl:if>
    <xsl:text> } };&#10;</xsl:text>
  </xsl:template>
  <xsl:template name="part-pair">
    <xsl:param name="x" />
    <xsl:param name="y" />
    <xsl:text>{ </xsl:text><xsl:apply-templates select="$x" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="$y" mode="value" /><xsl:text> }</xsl:text>
  </xsl:template>

  <!-- the files, a name each: prismsheet -->
  <xsl:template match="@drawing" mode="called">
    <xsl:variable name="file"><xsl:call-template name="after-last"><xsl:with-param name="path" select="string(.)" /></xsl:call-template></xsl:variable>
    <xsl:call-template name="number-name"><xsl:with-param name="name" select="substring-before($file, '.')" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="drawing-files">
    <xsl:if test="$drawing-files"><xsl:text>
	// The drawings in files.
</xsl:text><xsl:for-each select="$drawing-files"><xsl:text>&#9;constexpr const char* </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:value-of select="concat(' = &quot;', ., '&quot;;&#10;')" /></xsl:for-each></xsl:if>
  </xsl:template>

  <!-- in verbs.h, before pictures -->
  <xsl:template name="drawing-type">
    <xsl:if test="$with-drawings">
// A part of a drawing in an SVG file, from its corner, and how many times as big it
// is shown<xsl:if test="$with-drawings/hide">; the style leaves out what is not to be seen</xsl:if>.
struct Drawing
{
	std::string file;
	sf::Vector2f corner;
	sf::Vector2f size;
	float scale = 1;
<xsl:if test="$with-drawings[hide or flip]">	std::string style{};
</xsl:if><xsl:if test="$with-drawings/flip">	bool mirrored = false;
	bool upsideDown = false;
</xsl:if>};
</xsl:if>
  </xsl:template>

  <xsl:template name="drawing-prototype"><xsl:if test="$with-drawings">sf::Image drawn(const Drawing&amp; drawing);&#10;</xsl:if></xsl:template>
  <xsl:template name="drawing-window">
    <xsl:if test="$with-drawings">
// What a drawing shows, as pixels.
sf::Image drawn(const Drawing&amp; drawing)
{
	const auto document = lunasvg::Document::loadFromFile(drawing.file);
	if (!document) { throw std::runtime_error("there is no drawing in " + drawing.file); }
<xsl:if test="$with-drawings/hide">	document->applyStyleSheet(drawing.style);
</xsl:if>	const sf::Vector2i size(sizeOf(drawing));
	lunasvg::Bitmap bitmap(size.x, size.y);
	bitmap.clear(0);
	const sf::Vector2f corner = drawing.corner * drawing.scale;
	document->render(bitmap, lunasvg::Matrix(drawing.scale, 0, 0, drawing.scale, -corner.x, -corner.y));
	bitmap.convertToRGBA();
	<xsl:if test="not($with-drawings/flip)">return sf::Image(sf::Vector2u(size), bitmap.data());
</xsl:if><xsl:if test="$with-drawings/flip">sf::Image image(sf::Vector2u(size), bitmap.data());
	if (drawing.mirrored) { image.flipHorizontally(); }
	if (drawing.upsideDown) { image.flipVertically(); }
	return image;
</xsl:if>}
</xsl:if>
  </xsl:template>

  <!-- in CMakeLists.txt -->
  <xsl:template name="drawing-library">
    <xsl:if test="$with-drawings"><xsl:text>
# LunaSVG for the drawings: as installed (vcpkg install lunasvg), or else built here too.
find_package(Threads QUIET) # an installed one may ask for it
find_package(lunasvg 3 QUIET)
if (NOT lunasvg_FOUND)
	include(FetchContent)
	set(LUNASVG_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
	FetchContent_Declare(lunasvg GIT_REPOSITORY https://github.com/sammycage/lunasvg.git GIT_TAG v3.5.0 EXCLUDE_FROM_ALL SYSTEM)
	FetchContent_MakeAvailable(lunasvg)
endif()
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
