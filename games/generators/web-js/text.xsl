<?xml version="1.0" encoding="UTF-8"?>
<!-- text.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Words on the screen: a <text>, the <styles> it is written in, the <number>s
     it shows, and the colours. A text is as big as the ink of its letters, so one
     that is centred, or names its own width, is placed by its size, and again
     when that changes (its record's place()). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:files="urn:xge:files"
    exclude-result-prefixes="files">

  <xsl:template match="game/styles | styles/style | style/@name | style/size | style/color" mode="knows" />
  <xsl:template match="sprite/text | text/@style | text/size | text/color | text/content | text/number" mode="knows" />
  <xsl:template match="sprite/text[not(@style) and not(size)]" mode="knows" priority="2">with no size and no style</xsl:template>
  <xsl:template match="text/number[*]" mode="knows" priority="2">worked out in the text</xsl:template>
  <xsl:template match="*[self::object or self::group][collisions]/sprite/text | *[self::object or self::group][collisions]/member/sprite/text" mode="knows" priority="3">that something can touch</xsl:template>
  <xsl:template match="rectangle/color | window/background" mode="knows" />

  <xsl:variable name="texts" select="//objects//sprite/text" />

  <!-- Whether the page has more than plain white rectangles to draw. -->
  <xsl:variable name="colored" select="//rectangle/color | //circle | //objects//bitmap | //objects//animation | $tethers | /game/window/background | $texts" />

  <!-- 'white', or the name of the page's own colour where a browser means
       another by it. -->
  <xsl:variable name="same-in-a-browser" select="' black white red blue yellow magenta cyan grey orange purple darkblue darkgreen forestgreen '" />
  <xsl:template match="color | background" mode="color">
    <xsl:variable name="name" select="normalize-space(.)" />
    <xsl:choose>
      <xsl:when test="contains($same-in-a-browser, concat(' ', $name, ' '))"><xsl:value-of select="concat(&quot;'&quot;, $name, &quot;'&quot;)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:key name="color" match="color | background" use="normalize-space(.)" />

  <xsl:template name="styles">
    <xsl:variable name="own" select="(//color | //background)[generate-id() = generate-id(key('color', normalize-space(.))[1])][not(contains($same-in-a-browser, concat(' ', normalize-space(.), ' ')))]" />
    <xsl:if test="$own">
      <xsl:text>&#10;// The colors.&#10;</xsl:text>
      <xsl:for-each select="$own">
        <xsl:value-of select="concat('const ', normalize-space(.), &quot; = 'rgb(&quot;)" />
        <xsl:call-template name="rgb"><xsl:with-param name="color" select="." /></xsl:call-template>
        <xsl:text>)';&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
    <xsl:variable name="writing" select="styles/style[@name = $texts/@style or not(@name = //bitmap/@style)]" />
    <xsl:if test="$writing">
      <xsl:text>&#10;// How words are written.&#10;</xsl:text>
      <xsl:for-each select="$writing">
        <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = </xsl:text>
        <xsl:apply-templates select="." mode="size-and-color" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <xsl:template match="style" mode="called">
    <xsl:variable name="camel"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="$camel" />
    <xsl:if test="/game/variables/variable[@name = current()/@name] or key('color', @name) or contains($taken, concat(' ', $camel, ' '))">Style</xsl:if>
  </xsl:template>
  <xsl:template match="style | text" mode="size-and-color">
    <xsl:text>{ size: </xsl:text><xsl:apply-templates select="size" mode="value" /><xsl:text>, color: </xsl:text>
    <xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">'white'</xsl:if>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <!-- In a record: words: () => 'VOLLEY', style: banner -->
  <xsl:template match="text" mode="looks-like">
    <xsl:text>words: () => </xsl:text><xsl:apply-templates select="." mode="words" />
    <xsl:text>, style: </xsl:text>
    <xsl:variable name="style" select="/game/styles/style[@name = current()/@style]" />
    <xsl:choose>
      <xsl:when test="$style and (size or color)">
        <xsl:text>{ ...</xsl:text><xsl:apply-templates select="$style" mode="called" />
        <xsl:if test="size"><xsl:text>, size: </xsl:text><xsl:apply-templates select="size" mode="value" /></xsl:if>
        <xsl:if test="color"><xsl:text>, color: </xsl:text><xsl:apply-templates select="color" mode="color" /></xsl:if>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:when test="$style"><xsl:apply-templates select="$style" mode="called" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="size-and-color" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The pieces with a space between them, as JavaScript says a text. -->
  <xsl:template match="text" mode="words">
    <xsl:variable name="mark">
      <xsl:choose>
        <xsl:when test="number">`</xsl:when>
        <xsl:otherwise>'</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:value-of select="$mark" />
    <xsl:for-each select="content | number">
      <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="self::number"><xsl:text>${</xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>}</xsl:text></xsl:when>
        <xsl:otherwise>
          <xsl:call-template name="quoted"><xsl:with-param name="text" select="normalize-space(.)" /><xsl:with-param name="marks" select="concat($mark, '\', substring('$', 1, number($mark = '`')))" /></xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:value-of select="$mark" />
  </xsl:template>

  <!-- A text with a \ before each of the marks. -->
  <xsl:template name="quoted">
    <xsl:param name="text" />
    <xsl:param name="marks" />
    <xsl:if test="$text != ''">
      <xsl:variable name="first" select="substring($text, 1, 1)" />
      <xsl:if test="contains($marks, $first)">\</xsl:if>
      <xsl:value-of select="$first" />
      <xsl:call-template name="quoted"><xsl:with-param name="text" select="substring($text, 2)" /><xsl:with-param name="marks" select="$marks" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- Those placed by the size of their words. -->
  <xsl:variable name="placed-by-size" select="($objects[sprite/text or parent::group/sprite/text])[
      (position | parent::group/position)//*[self::centered or self::right or self::bottom][parent::x or parent::y][not(ancestor::window)]
      or (position | parent::group/position)//*[not(*)][normalize-space(.) = concat(../ancestor::object/@name, '.width') or normalize-space(.) = concat(../ancestor::object/@name, '.height')]]" />

  <xsl:template match="object | member" mode="place-function">
    <xsl:param name="indent" />
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:value-of select="concat($indent, 'place() {&#10;', $indent, '  ', $it, '.x = ')" />
    <xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
    <xsl:value-of select="concat(';&#10;', $indent, '  ', $it, '.y = ')" />
    <xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
    <xsl:value-of select="concat(';&#10;', $indent, '},&#10;')" />
  </xsl:template>

  <xsl:template name="writing">
    <xsl:if test="$texts">
      <xsl:text>
// Words, from the top left of their letters. Their size is the letters' own</xsl:text>
      <xsl:if test="$placed-by-size">; a
// thing placed by its size is placed again when that changes</xsl:if>
      <xsl:text>.
function write(thing, words, style) {
  pen.font = `${style.size}px Letters`;
  pen.fillStyle = style.color;
  const ink = pen.measureText(words);
  const width = ink.actualBoundingBoxLeft + ink.actualBoundingBoxRight;
  const height = ink.actualBoundingBoxAscent + ink.actualBoundingBoxDescent;
  if (width !== thing.width || height !== thing.height) {
    thing.width = width;
    thing.height = height;
</xsl:text>
      <xsl:if test="$placed-by-size"><xsl:text>    thing.place?.();&#10;</xsl:text></xsl:if>
      <xsl:text>  }
  pen.fillText(words, thing.x + ink.actualBoundingBoxLeft, thing.y + ink.actualBoundingBoxAscent);
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- The font goes in the page, at its very end, so the page is one file. -->
  <xsl:template name="font">
    <xsl:if test="$texts">
      <xsl:text>
&lt;!-- The letters the words are written in. --&gt;
&lt;style&gt;
@font-face { font-family: Letters; src: url(data:font/ttf;base64,</xsl:text>
      <xsl:value-of select="files:base64('assets/fonts/tuffy.ttf')" />
      <xsl:text>); }
&lt;/style&gt;
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
