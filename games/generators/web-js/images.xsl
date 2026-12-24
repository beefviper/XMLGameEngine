<?xml version="1.0" encoding="UTF-8"?>
<!-- images.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- Pictures from files, whole or a cell of a sheet of them. The page holds the
     files itself, at its end, and draws them by their names. How big each is has
     been read from the file beforehand (../words/images.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:files="urn:xge:files"
    exclude-result-prefixes="files">

  <xsl:variable name="images" select="//objects//sprite/image" />
  <xsl:variable name="cuts" select="//objects//sprite/cell" />
  <xsl:variable name="sheets" select="/game/pictures/sheet[@name = $cuts/@sheet]" />
  <xsl:variable name="image-paths" select="$images/path | $sheets/path" />

  <xsl:template match="sprite/image | image/width | image/height | image/path | sheet/path" mode="knows" />
  <xsl:template match="sprite/image[not(width)]" mode="knows" priority="2">that is no PNG</xsl:template>
  <xsl:template match="image/path | sheet/path" mode="name-of-file"><xsl:call-template name="font-name"><xsl:with-param name="path" select="normalize-space(.)" /></xsl:call-template></xsl:template>

  <xsl:template match="pictures/sheet | sheet/@name | sheet/cell | sheet/cell/width | sheet/cell/height | sheet/margin | sheet/gap | sheet/columns | sheet/rows" mode="knows" />
  <xsl:template match="sprite/cell | sprite/cell/@sheet | sprite/cell/column | sprite/cell/row | sprite/cell/width | sprite/cell/height | sprite/cell/scale" mode="knows" />
  <xsl:template match="sprite/cell[not(width)]" mode="knows" priority="2">of a sheet that says no size</xsl:template>

  <!-- image: 'gallery', and sheet: sheets.tins, cell: [1, 1] -->
  <xsl:template match="sprite/image" mode="looks-like">
    <xsl:text>image: '</xsl:text><xsl:apply-templates select="path" mode="name-of-file" /><xsl:text>'</xsl:text>
  </xsl:template>
  <xsl:template match="sprite/cell" mode="looks-like">
    <xsl:variable name="group" select="ancestor::group[1]" />
    <xsl:text>sheet: sheets.</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@sheet" /></xsl:call-template><xsl:text>, cell: [</xsl:text>
    <xsl:choose>
      <xsl:when test="column"><xsl:apply-templates select="column" mode="value" /></xsl:when>
      <xsl:when test="$group/columns &gt; 1">column + 1</xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:choose>
      <xsl:when test="row"><xsl:apply-templates select="row" mode="value" /></xsl:when>
      <xsl:when test="$group/rows &gt; 1">row + 1</xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template name="sheets">
    <xsl:if test="$sheets">
      <xsl:text>
// Sheets of pictures: how big each cell is, how far in from the edge the first
// one is, and how far apart they are.
const sheets = {
</xsl:text>
      <xsl:for-each select="$sheets">
        <xsl:variable name="cell" select="$cuts[@sheet = current()/@name][1]" />
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>: { image: '</xsl:text><xsl:apply-templates select="path" mode="name-of-file" />
        <xsl:value-of select="concat(&quot;', width: &quot;, $cell/width div (sum($cell/scale) + not($cell/scale)), ', height: ', $cell/height div (sum($cell/scale) + not($cell/scale)), ', margin: ', sum(margin), ', gap: ', sum(gap), ' },&#10;')" />
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="drawing-images">
    <xsl:if test="$images">
      <xsl:text>  if (image) {
    pen.drawImage(document.getElementById(image), thing.x, thing.y);
    return;
  }
</xsl:text>
    </xsl:if>
    <xsl:if test="$cuts">
      <xsl:text>  if (sheet) {
    drawCell(thing, sheet, cell);
    return;
  }
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="cell-drawing">
    <xsl:if test="$cuts">
      <xsl:text>
// One picture of a sheet, by its column and its row.
function drawCell(thing, { image, width, height, margin, gap }, [column, row]) {
  const x = margin + (column - 1) * (width + gap);
  const y = margin + (row - 1) * (height + gap);
  pen.drawImage(document.getElementById(image), x, y, width, height, thing.x, thing.y, thing.width, thing.height);
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- The files, as text, where nothing shows them but the game. -->
  <xsl:template name="image-files">
    <xsl:if test="$image-paths">
      <xsl:text>
&lt;!-- The pictures. --&gt;
</xsl:text>
      <xsl:for-each select="$image-paths[not(normalize-space(.) = preceding::path)]">
        <xsl:text>&lt;img hidden id="</xsl:text><xsl:apply-templates select="." mode="name-of-file" /><xsl:text>" src="data:image/png;base64,</xsl:text>
        <xsl:value-of select="files:base64(normalize-space(.))" /><xsl:text>"&gt;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
