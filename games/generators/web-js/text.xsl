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
    xmlns:exsl="http://exslt.org/common"
    xmlns:files="urn:xge:files"
    exclude-result-prefixes="exsl files">

  <xsl:template match="game/styles | styles/style | style/@name | style/size | style/color | style/font | text/font" mode="knows" />
  <xsl:template match="sprite/text | text/@style | text/size | text/color | text/content | text/number | text/place" mode="knows" />
  <xsl:template match="sprite/text[not(@style) and not(size)]" mode="knows" priority="2">with no size and no style</xsl:template>
  <xsl:template match="text/number[*[not(self::self or self::scene)]]" mode="knows" priority="2">worked out in the text</xsl:template>
  <xsl:template match="*[self::object or self::group][collisions]/sprite/text | *[self::object or self::group][collisions]/member/sprite/text" mode="knows" priority="3"><xsl:if test="not(ancestor::group[1]/@copies or ancestor::map/cells)">that something can touch</xsl:if></xsl:template>
  <!-- one made while the game runs is measured as it is made -->
  <xsl:variable name="measured" select="$kinds[@copies][collisions or words][sprite/text]" />
  <xsl:template match="rectangle/color | window/background" mode="knows" />

  <xsl:variable name="texts" select="//objects//sprite/text" />

  <!-- Whether the page has more than plain white rectangles to draw. -->
  <xsl:variable name="colored" select="//rectangle/color | //circle | //objects//bitmap | //objects//animation | $outlines | $tethers | /game/window/background | $texts | $images | $cuts" />

  <!-- 'white', or the name of the page's own colour where a browser means
       another by it. -->
  <xsl:variable name="same-in-a-browser" select="' black white red blue yellow magenta cyan grey orange purple darkblue darkgreen forestgreen '" />
  <xsl:template match="color | background | field/claimed | field/lines | field/drawing | field/fuse" mode="color">
    <xsl:variable name="name" select="normalize-space(.)" />
    <xsl:choose>
      <xsl:when test="contains($same-in-a-browser, concat(' ', $name, ' '))"><xsl:value-of select="concat(&quot;'&quot;, $name, &quot;'&quot;)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:key name="color" match="color | background | field/claimed | field/lines | field/drawing | field/fuse" use="normalize-space(.)" />

  <xsl:variable name="writing" select="/game/styles/style[@name = $texts/@style or @name = //content/@style or not(@name = //bitmap/@style or @name = $palettes/@name)]" />
  <xsl:template name="styles">
    <xsl:variable name="own" select="(//color | //background | //field/*)[generate-id() = generate-id(key('color', normalize-space(.))[1])][not(contains($same-in-a-browser, concat(' ', normalize-space(.), ' ')))]" />
    <xsl:if test="$own">
      <xsl:text>&#10;// The colors.&#10;</xsl:text>
      <xsl:for-each select="$own">
        <xsl:value-of select="concat('const ', normalize-space(.), &quot; = 'rgb(&quot;)" />
        <xsl:call-template name="rgb"><xsl:with-param name="color" select="." /></xsl:call-template>
        <xsl:text>)';&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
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

  <!-- The fonts, by their files. Where there is one, it is the page's Letters. -->
  <xsl:variable name="plain-font" select="'assets/fonts/tuffy.ttf'" />
  <xsl:template match="text | style" mode="font">
    <xsl:variable name="style" select="/game/styles/style[@name = current()/@style]" />
    <xsl:value-of select="normalize-space((font | $style[not(current()/font)]/font)[1])" />
    <xsl:if test="not(font or $style/font)"><xsl:value-of select="$plain-font" /></xsl:if>
  </xsl:template>
  <xsl:variable name="font-files">
    <xsl:for-each select="$texts | /game/styles/style[@name = $texts//content/@style]"><file><xsl:apply-templates select="." mode="font" /></file></xsl:for-each>
  </xsl:variable>
  <xsl:variable name="fonts" select="exsl:node-set($font-files)/file[not(. = preceding-sibling::file)]" />
  <!-- pressstart2p of assets/fonts/pressstart2p.ttf -->
  <xsl:template name="font-name">
    <xsl:param name="path" />
    <xsl:choose>
      <xsl:when test="contains($path, '/')"><xsl:call-template name="font-name"><xsl:with-param name="path" select="substring-after($path, '/')" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="substring-before($path, '.')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="text | style" mode="font-field">
    <xsl:if test="count($fonts) &gt; 1">
      <xsl:text>, font: '</xsl:text>
      <xsl:call-template name="font-name"><xsl:with-param name="path"><xsl:apply-templates select="." mode="font" /></xsl:with-param></xsl:call-template>
      <xsl:text>'</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- a style for some words of a page that says not all leaves the rest as the page has it -->
  <xsl:variable name="part-styles" select="/game/styles/style[@name = //content/@style][not(@name = $texts/@style)][not(size and color)]" />
  <xsl:template match="style" mode="size-and-color" priority="1">
    <xsl:choose>
      <xsl:when test="count(. | $part-styles) = count($part-styles)">
        <xsl:variable name="said">
          <xsl:for-each select="size"><xsl:text>, size: </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
          <xsl:for-each select="color"><xsl:text>, color: </xsl:text><xsl:apply-templates select="." mode="color" /></xsl:for-each>
          <xsl:if test="font"><xsl:apply-templates select="." mode="font-field" /></xsl:if>
        </xsl:variable>
        <xsl:value-of select="concat('{', substring($said, 2), ' }')" />
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="size-and-color" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="style | text" mode="size-and-color" name="size-and-color">
    <xsl:text>{ size: </xsl:text><xsl:apply-templates select="size" mode="value" /><xsl:text>, color: </xsl:text>
    <xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">'white'</xsl:if>
    <xsl:apply-templates select="." mode="font-field" />
    <xsl:text> }</xsl:text>
  </xsl:template>

  <!-- In a record: words: () => 'VOLLEY', style: banner -->
  <xsl:template match="text" mode="looks-like">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:text>words: </xsl:text><xsl:choose><xsl:when test="word and ancestor::group[count(. | $lettered) = count($lettered)]">thing</xsl:when><xsl:otherwise>()</xsl:otherwise></xsl:choose><xsl:text> => </xsl:text><xsl:apply-templates select="." mode="words"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:text>, style: </xsl:text>
    <xsl:variable name="style" select="/game/styles/style[@name = current()/@style]" />
    <xsl:choose>
      <xsl:when test="$style and (size or color or font)">
        <xsl:text>{ ...</xsl:text><xsl:apply-templates select="$style" mode="called" />
        <xsl:if test="size"><xsl:text>, size: </xsl:text><xsl:apply-templates select="size" mode="value" /></xsl:if>
        <xsl:if test="color"><xsl:text>, color: </xsl:text><xsl:apply-templates select="color" mode="color" /></xsl:if>
        <xsl:if test="font"><xsl:apply-templates select="." mode="font-field" /></xsl:if>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:when test="$style"><xsl:apply-templates select="$style" mode="called" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="size-and-color" /></xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="paper"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
  </xsl:template>

  <!-- The pieces with a space between them, as JavaScript says a text. -->
  <xsl:template match="text" mode="words">
    <xsl:param name="it" />
    <xsl:variable name="mark">
      <xsl:choose>
        <xsl:when test="choose and count(content | number | choose | word | place) = 1" />
        <xsl:when test="word and count(content | number | choose | word | place) = 1" />
        <xsl:when test="number or choose or word or place or names or speaker">`</xsl:when>
        <xsl:otherwise>'</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:value-of select="$mark" />
    <xsl:for-each select="content | number | choose | word | place | names | speaker">
      <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
      <xsl:apply-templates select="." mode="piece"><xsl:with-param name="it" select="$it" /><xsl:with-param name="mark" select="$mark" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:value-of select="$mark" />
  </xsl:template>

  <!-- One piece of it, where a text goes between such marks. -->
  <xsl:template match="text/* | paragraph/* | say/* | says/* | answer/words/*" mode="piece">
    <xsl:param name="it" />
    <xsl:param name="mark" />
    <xsl:choose>
      <!-- what was typed in another thing -->
      <xsl:when test="self::word/@object"><xsl:text>${</xsl:text><xsl:apply-templates select="//objects//object[@name = current()/@object]" mode="called" /><xsl:text>.word}</xsl:text></xsl:when>
      <!-- of the one of a group that shows it -->
      <xsl:when test="self and $it != ''">
        <xsl:value-of select="concat('${', $it, '.')" /><xsl:call-template name="field-name"><xsl:with-param name="name" select="normalize-space(self)" /></xsl:call-template><xsl:text>}</xsl:text>
      </xsl:when>
      <!-- which one of its group it is -->
      <xsl:when test="self::place">
        <xsl:text>${</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="called" /><xsl:text>.indexOf(</xsl:text>
        <xsl:value-of select="$it" /><xsl:if test="$it = ''"><xsl:apply-templates select="ancestor::group[1]" mode="one" /></xsl:if><xsl:text>) + 1}</xsl:text>
      </xsl:when>
      <xsl:when test="self::choose">
        <xsl:if test="$mark != ''">${</xsl:if><xsl:text>oneOf([</xsl:text>
        <xsl:for-each select="word"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>'</xsl:text><xsl:call-template name="quoted"><xsl:with-param name="text" select="normalize-space(.)" /><xsl:with-param name="marks" select="concat('\', &quot;'&quot;)" /></xsl:call-template><xsl:text>'</xsl:text></xsl:for-each>
        <xsl:text>], </xsl:text><xsl:apply-templates select="by" mode="value" /><xsl:text>)</xsl:text><xsl:if test="$mark != ''">}</xsl:if>
      </xsl:when>
      <xsl:when test="self::word"><xsl:if test="$mark != ''">${</xsl:if><xsl:choose><xsl:when test="ancestor::group[count(. | $lettered) = count($lettered)]">thing</xsl:when><xsl:otherwise><xsl:value-of select="$it" /></xsl:otherwise></xsl:choose><xsl:if test="($it = '' or ancestor::*[@copies]) and not(ancestor::group[count(. | $lettered) = count($lettered)])"><xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="one" /></xsl:if>.word<xsl:if test="$mark != ''">}</xsl:if></xsl:when>
      <xsl:when test="self::number"><xsl:text>${</xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>}</xsl:text></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="first" select="substring(normalize-space(.), 1, 1)" />
        <xsl:variable name="trimmed"><xsl:choose>
          <xsl:when test="contains(., '&#10;')"><xsl:value-of select="normalize-space(.)" /></xsl:when>
          <xsl:otherwise><xsl:call-template name="without-end"><xsl:with-param name="text" select="concat($first, substring-after(., $first))" /></xsl:call-template></xsl:otherwise>
        </xsl:choose></xsl:variable>
        <xsl:call-template name="quoted"><xsl:with-param name="text" select="string($trimmed)" /><xsl:with-param name="marks" select="concat($mark, '\', substring('$', 1, number($mark = '`')))" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="text/choose | choose/by | choose/word" mode="knows" />

  <!-- A text without the spaces at its end. -->
  <xsl:template name="without-end">
    <xsl:param name="text" />
    <xsl:variable name="shorter" select="substring($text, 1, string-length($text) - 1)" />
    <xsl:choose>
      <xsl:when test="$text = concat($shorter, ' ') and $text != ''"><xsl:call-template name="without-end"><xsl:with-param name="text" select="$shorter" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$text" /></xsl:otherwise>
    </xsl:choose>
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

  <!-- What stands beside words, by how wide or high those are, goes with them. -->
  <xsl:variable name="beside-words" select="$objects[count((self::object | self::member/parent::group) | $moving) != count($moving)][position//*[not(*)][substring-before(normalize-space(.), '.width') = //object[sprite/text]/@name or substring-before(normalize-space(.), '.height') = //object[sprite/text]/@name]]
      [not(position//*[not(*)][normalize-space(.) = concat(ancestor::object/@name, '.width') or normalize-space(.) = concat(ancestor::object/@name, '.height')])]" />

  <!-- Those placed by the size of their words. -->
  <xsl:variable name="placed-by-size" select="($objects[sprite/text or parent::group/sprite/text])[
      (position | parent::group/position)//*[self::centered or self::right or self::bottom][parent::x or parent::y][not(ancestor::window)]
      or (position | parent::group/position)//*[not(*)][normalize-space(.) = concat(../ancestor::object/@name, '.width') or normalize-space(.) = concat(../ancestor::object/@name, '.height')]]
      | $objects[self::object][sprite/text][concat(@name, '.width') = $beside-words/position//*[not(*)]/text() or concat(@name, '.height') = $beside-words/position//*[not(*)]/text()]" />

  <xsl:template match="object | member" mode="place-function">
    <xsl:param name="indent" />
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:value-of select="concat($indent, 'place() {&#10;', $indent, '  ', $it, '.x = ')" />
    <xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
    <xsl:value-of select="concat(';&#10;', $indent, '  ', $it, '.y = ')" />
    <xsl:apply-templates select="." mode="where"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
    <xsl:text>;&#10;</xsl:text>
    <xsl:for-each select="$beside-words[position//*[not(*)][normalize-space(.) = concat(current()/@name, '.width') or normalize-space(.) = concat(current()/@name, '.height')]]">
      <xsl:value-of select="concat($indent, '  ')" /><xsl:apply-templates select="." mode="start-name" /><xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat($indent, '},&#10;')" />
  </xsl:template>

  <xsl:template name="writing">
    <xsl:if test="$texts/choose">
      <xsl:text>
// One of some words, the first for 0 and the last for any more than there are.
function oneOf(words, number) {
  return words[Math.max(0, Math.min(words.length - 1, Math.trunc(number)))];
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$texts">
      <xsl:text>
// Words, from the top left of their letters. Their size is the letters' own</xsl:text>
      <xsl:if test="$placed-by-size">; a
// thing placed by its size is placed again when that changes</xsl:if>
      <xsl:text>.
</xsl:text>
      <xsl:choose>
        <xsl:when test="$measured"><xsl:text>function measure(thing, words = thing.words(</xsl:text><xsl:if test="$lettered">thing</xsl:if><xsl:text>), style = thing.style) {</xsl:text></xsl:when>
        <xsl:otherwise>function write(thing, words, style) {</xsl:otherwise>
      </xsl:choose><xsl:text>
  pen.font = `${style.size}px </xsl:text><xsl:choose><xsl:when test="count($fonts) &gt; 1">${style.font}</xsl:when><xsl:otherwise>Letters</xsl:otherwise></xsl:choose><xsl:text>`;
</xsl:text><xsl:if test="not($measured)"><xsl:text>  pen.fillStyle = style.color;
</xsl:text></xsl:if><xsl:text>  const ink = pen.measureText(words);
  const width = ink.actualBoundingBoxLeft + ink.actualBoundingBoxRight;
  const height = ink.actualBoundingBoxAscent + ink.actualBoundingBoxDescent;
  if (width !== thing.width || height !== thing.height) {
    thing.width = width;
    thing.height = height;
</xsl:text>
      <xsl:if test="$placed-by-size"><xsl:text>    thing.place?.();&#10;</xsl:text></xsl:if>
      <xsl:text>  }
</xsl:text><xsl:if test="$measured"><xsl:text>  return ink;
}

function write(thing, words, style) {
  const ink = measure(thing, words, style);
  pen.fillStyle = style.color;
</xsl:text></xsl:if><xsl:text>  pen.fillText(words, thing.x + ink.actualBoundingBoxLeft, thing.y + ink.actualBoundingBoxAscent);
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
</xsl:text>
      <xsl:for-each select="$fonts">
        <xsl:text>@font-face { font-family: </xsl:text>
        <xsl:choose>
          <xsl:when test="count($fonts) = 1">Letters</xsl:when>
          <xsl:otherwise><xsl:call-template name="font-name"><xsl:with-param name="path" select="." /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
        <xsl:text>; src: url(data:font/ttf;base64,</xsl:text>
        <xsl:value-of select="files:base64(string(.))" />
        <xsl:text>); }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&lt;/style&gt;
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
