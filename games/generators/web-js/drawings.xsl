<?xml version="1.0" encoding="UTF-8"?>
<!-- drawings.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- Pictures that are parts of an SVG drawing. The drawing is in the page, as it is in its
     file but for what is hidden; a part of it is painted once, at the size it is shown. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="drawings" select="$bitmaps[@drawing]" />
  <xsl:key name="drawing" match="bitmap" use="@drawing" />

  <xsl:template match="bitmap/@drawing | bitmap/part | bitmap/part/* | bitmap[@drawing]/hide" mode="knows" />
  <xsl:template match="bitmap/@drawing[//bitmap[@drawing = current()][string(hide[1]) != string(key('drawing', @drawing)[1]/hide[1]) or hide[2]]]" mode="knows" priority="2">that hides other things elsewhere</xsl:template>

  <xsl:template match="bitmap/@drawing" mode="called"><xsl:call-template name="font-name"><xsl:with-param name="path" select="." /></xsl:call-template></xsl:template>

  <!-- { drawing: 'prismsheet', x: 2, y: 66, width: 28, height: 28, scale: zoom } -->
  <xsl:template match="bitmap[@drawing]" mode="picture" priority="3">
    <xsl:text>{ drawing: '</xsl:text><xsl:apply-templates select="@drawing" mode="called" /><xsl:text>'</xsl:text>
    <xsl:for-each select="part/*"><xsl:value-of select="concat(', ', name(), ': ')" /><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>, scale: </xsl:text><xsl:choose><xsl:when test="scale"><xsl:apply-templates select="scale" mode="value" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose>
    <xsl:if test="flip"><xsl:value-of select="concat(&quot;, flip: '&quot;, normalize-space(flip), &quot;'&quot;)" /></xsl:if>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <!-- The drawings, before the script. -->
  <xsl:template name="drawing-files">
    <xsl:for-each select="$drawings[generate-id() = generate-id(key('drawing', @drawing)[1])]">
      <xsl:variable name="hidden" select="hide" />
      <xsl:text>&#10;&lt;!-- The pictures are parts of this drawing. --&gt;&#10;</xsl:text>
      <xsl:apply-templates select="document(concat('../../', @drawing))/*" mode="markup">
        <xsl:with-param name="hidden" select="$hidden" />
        <xsl:with-param name="says"><xsl:text> hidden id="</xsl:text><xsl:apply-templates select="@drawing" mode="called" /><xsl:text>"</xsl:text></xsl:with-param>
      </xsl:apply-templates>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="*" mode="markup">
    <xsl:param name="hidden" select="/.." />
    <xsl:param name="says" />
    <xsl:if test="not(@id = $hidden)">
      <xsl:value-of select="concat('&lt;', name(), $says)" />
      <xsl:if test="$says != ''"><xsl:value-of select="concat(' xmlns=&quot;', namespace-uri(), '&quot;')" /></xsl:if>
      <xsl:for-each select="@*[not($says != '' and name() = 'id')]"><xsl:value-of select="concat(' ', name(), '=&quot;')" /><xsl:call-template name="escaped"><xsl:with-param name="text" select="." /></xsl:call-template><xsl:text>"</xsl:text></xsl:for-each>
      <xsl:choose>
        <xsl:when test="node()"><xsl:text>&gt;</xsl:text><xsl:apply-templates mode="markup"><xsl:with-param name="hidden" select="$hidden" /></xsl:apply-templates><xsl:value-of select="concat('&lt;/', name(), '&gt;')" /></xsl:when>
        <xsl:otherwise><xsl:text> /&gt;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>
  <xsl:template match="text()" mode="markup"><xsl:param name="hidden" select="/.." /><xsl:if test="not(preceding-sibling::*[1]/@id = $hidden and normalize-space(.) = '') and not(preceding-sibling::node()[1][self::comment()] and normalize-space(.) = '')"><xsl:call-template name="escaped"><xsl:with-param name="text" select="string(.)" /></xsl:call-template></xsl:if></xsl:template>
  <xsl:template match="comment() | processing-instruction()" mode="markup" />

  <xsl:template name="part-painting">
    <xsl:if test="$drawings">
      <xsl:text>
// The drawings in the page, as images a part can be taken of.
const drawings = {
</xsl:text>
      <xsl:for-each select="$drawings[generate-id() = generate-id(key('drawing', @drawing)[1])]">
        <xsl:text>  </xsl:text><xsl:apply-templates select="@drawing" mode="called" /><xsl:text>: openDrawing('</xsl:text><xsl:apply-templates select="@drawing" mode="called" /><xsl:text>'),&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};

function openDrawing(id) {
  const image = new Image();
  image.src = `data:image/svg+xml,${encodeURIComponent(document.getElementById(id).outerHTML)}`;
  return image;
}

// A part of a drawing painted once, as big as it is shown: from then on it is drawn whole.
function paintPart({ drawing, x, y, width, height, scale</xsl:text><xsl:if test="$drawings/flip">, flip</xsl:if><xsl:text> }) {
  const painted = document.createElement('canvas');
  painted.width = Math.ceil(width * scale - 0.001);
  painted.height = Math.ceil(height * scale - 0.001);
  const brush = painted.getContext('2d');
</xsl:text>
      <xsl:if test="$drawings/flip = 'vertical'"><xsl:text>  if (flip === 'vertical') {
    brush.translate(0, painted.height);
    brush.scale(1, -1);
  }
</xsl:text></xsl:if>
      <xsl:if test="$drawings/flip = 'horizontal'"><xsl:text>  if (flip === 'horizontal') {
    brush.translate(painted.width, 0);
    brush.scale(-1, 1);
  }
</xsl:text></xsl:if>
      <xsl:text>  brush.scale(scale, scale);
  brush.drawImage(drawings[drawing], -x, -y);
  return painted;
}
</xsl:text>
      <xsl:if test="$by-drawing">
        <xsl:text>
// The rows of a painted part, a letter a pixel: a dot where nothing is painted.
function paintedRows(picture) {
  const { width, height } = picture.painted ??= paintPart(picture);
  const { data } = picture.painted.getContext('2d').getImageData(0, 0, width, height);
  const letter = pixel => data[4 * pixel + 3] ? '*' : '.';
  return Array.from({ length: height }, (_, y) => Array.from({ length: width }, (_, x) => letter(y * width + x)).join(''));
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
