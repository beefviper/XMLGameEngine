<?xml version="1.0" encoding="UTF-8"?>
<!-- pictures.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Pictures written as text, a letter a square: those of the <pictures> once,
     by name, and a thing's look names the one it shows. A look that changes some
     of it (its colors, its size, which way round) is that picture with those
     changed. How big each comes out is worked out beforehand (prepare.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/pictures | pictures/bitmap | pictures/bitmap/@name | sprite/bitmap | frame/bitmap | bitmap/@from | bitmap/@style" mode="knows" />
  <xsl:template match="bitmap/row | bitmap/scale | bitmap/color | bitmap/color/@char | bitmap/flip | bitmap/width | bitmap/height" mode="knows" />
  <xsl:template match="style/scale | style/color/@char" mode="knows" />

  <!-- One drawn with lines instead: from here to there, so thick. -->
  <xsl:template match="bitmap/line | line/from | line/to | from/x | from/y | to/x | to/y | line/color | line/thickness" mode="knows" />
  <xsl:template match="line[not(parent::checks)]//*[not(*)][not(self::color)][string(number(.)) = 'NaN']" mode="knows" priority="2">worked out</xsl:template>
  <xsl:variable name="lined" select="$bitmaps[line or key('picture', @from)/line]" />
  <xsl:variable name="squared" select="$bitmaps[not(line or key('picture', @from)/line)]" />

  <!-- One filled in between its corners. -->
  <xsl:template match="bitmap/polygon | polygon/point | point/x | point/y | polygon/color" mode="knows" />
  <xsl:template match="bitmap/polygon" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="point/*[string(number(.)) = 'NaN']">worked out</xsl:when>
      <xsl:when test="following-sibling::polygon and count(.. | $filled-in) = count($filled-in)">one of several, where it is touched as it is drawn</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- One that is touched as it is drawn is filled in square by square, in rows as others
       are; else it is painted all at once. -->
  <xsl:variable name="solid-corners" select="$bitmaps[polygon or key('picture', @from)/polygon][ancestor::*[self::object or self::group][count(. | $drawn) = count($drawn)]]" />
  <xsl:variable name="filled-in" select="$solid-corners[polygon] | /game/pictures/bitmap[polygon][@name = $solid-corners/@from or substring-before(@name, '-') = $solid-corners[@by = 'scenes']/../../@name]" />
  <xsl:variable name="cornered" select="$bitmaps[polygon and count(. | $filled-in) != count($filled-in) or key('picture', @from)[polygon][count(. | $filled-in) != count($filled-in)]]" />
  <xsl:variable name="in-rows" select="$bitmaps[row or key('picture', @from)/row] | $filled-in" />
  <xsl:template match="bitmap/@by" mode="knows" />

  <xsl:variable name="bitmaps" select="//objects//sprite/bitmap | //objects//frame/bitmap | /game/pictures/animation[@name = //objects//animation/@from]/frame/bitmap | $outline-patterns | $outline-shapes | $particles/sprite/bitmap | $bar-pictures" />
  <!-- those a thing shows; a wall has its own way to -->
  <xsl:variable name="shown-pictures" select="$bitmaps[not(ancestor::outline or ancestor::particle)]" />

  <!-- An animation: so many seconds a picture, round and round. -->
  <xsl:template match="pictures/animation | animation/@name | sprite/animation | animation/@from | animation/width | animation/height" mode="knows" />
  <xsl:template match="animation/seconds[number(.) &gt; 0 or not(* or @update) and normalize-space(.) = /game/variables/variable/@name] | animation/frame[bitmap][not(@* | *[not(self::bitmap or self::seconds or self::hitbox)])] | frame/seconds[number(.) &gt; 0]" mode="knows" />
  <xsl:variable name="animations" select="//objects//sprite/animation" />
  <!-- One shown once ends with its last picture, and then does something. -->
  <xsl:template match="sprite/animation/once | sprite/animation/then" mode="knows" />
  <!-- One of several looks gives way to the look it says, or else to the one
       there was before it. -->
  <xsl:variable name="passing" select="//objects//sprite[preceding-sibling::sprite or following-sibling::sprite]/animation[once]" />
  <xsl:template match="sprite/animation/then/@sprite" mode="knows">
    <xsl:if test="not(ancestor::sprite/../sprite/@name = current())">that is not there</xsl:if>
  </xsl:template>
  <xsl:variable name="once" select="//objects//sprite/animation/once" />
  <xsl:variable name="uneven" select="($animations | /game/pictures/animation[@name = $animations/@from])/frame/seconds" />

  <xsl:template match="pictures/animation" mode="called">
    <xsl:text>animations.</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="animation" mode="looks-like">
    <xsl:param name="indent" select="'  '" />
    <xsl:apply-templates select="." mode="look-size" />
    <xsl:text>animation: </xsl:text>
    <xsl:choose>
      <xsl:when test="count(. | $marching) = count($marching)"><xsl:apply-templates select="." mode="beating"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:when>
      <xsl:when test="@from"><xsl:apply-templates select="/game/pictures/animation[@name = current()/@from]" mode="called" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="frames"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="animation" mode="frames">
    <xsl:param name="indent" />
    <xsl:value-of select="concat('{&#10;', $indent)" />
    <xsl:choose>
      <xsl:when test="frame/seconds">
        <xsl:text>  times: [</xsl:text>
        <xsl:for-each select="frame">
          <xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="number((seconds | ../seconds[not(current()/seconds)])[1])" />
        </xsl:for-each>
        <xsl:text>]</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:text>  seconds: </xsl:text><xsl:apply-templates select="seconds" mode="value" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>,&#10;</xsl:text>
    <xsl:if test="once"><xsl:value-of select="concat($indent, '  once: true,&#10;')" /></xsl:if>
    <xsl:value-of select="concat($indent, '  frames: [')" />
    <!-- a line each where they say more than whose picture it is -->
    <xsl:variable name="lined" select="frame[2] and frame/bitmap[@from]/color" />
    <xsl:for-each select="frame/bitmap">
      <xsl:choose>
        <xsl:when test="$lined"><xsl:value-of select="concat('&#10;', $indent, '    ')" /></xsl:when>
        <xsl:when test="position() &gt; 1">, </xsl:when>
      </xsl:choose>
      <xsl:apply-templates select="." mode="picture-said"><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:apply-templates>
      <xsl:if test="$lined">,</xsl:if>
    </xsl:for-each>
    <xsl:if test="$lined"><xsl:value-of select="concat('&#10;', $indent, '  ')" /></xsl:if>
    <xsl:text>],&#10;</xsl:text>
    <xsl:if test="frame/hitbox">
      <xsl:value-of select="concat($indent, '  parts: [')" />
      <xsl:for-each select="frame">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="part-list"><xsl:with-param name="boxes" select="hitbox" /><xsl:with-param name="shape" select="*[width]" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>], // while each shows&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat($indent, '}')" />
  </xsl:template>
  <xsl:variable name="flips" select="boolean(//bitmap[not(@drawing)]/flip)" />

  <xsl:key name="picture" match="pictures/bitmap" use="@name" />
  <xsl:key name="shown" match="sprite/bitmap | frame/bitmap | outline/bitmap | outline/*/bitmap" use="@from" />
  <!-- Those of a picture that says no scale itself, but has the same wherever it shows. -->
  <xsl:variable name="scale-shared" select="//objects//bitmap[@from][scale][not(key('picture', @from)/scale)][count(key('shown', @from)) = count(key('shown', @from)[string(scale) = string(key('shown', @from)[1]/scale)])]" />

  <!-- pictures.rocket -->
  <xsl:template match="pictures/bitmap" mode="called">
    <xsl:text>pictures.</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
  </xsl:template>

  <xsl:template name="pictures">
    <xsl:if test="$bitmaps[@from]">
      <xsl:choose>
        <xsl:when test="$in-rows[@from]"><xsl:text>
// The pictures: a letter a square, `scale` pixels wide and high, and the color
// of each letter. A dot is clear.
</xsl:text></xsl:when>
        <xsl:when test="$cornered[@from]"><xsl:text>&#10;// The pictures, filled in between their corners.&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>&#10;// The pictures, drawn with lines.&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>const pictures = {
</xsl:text>
      <xsl:for-each select="pictures/bitmap[@name = $bitmaps/@from or count(. | $filled-in) = count($filled-in)]">
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: </xsl:text>
        <xsl:apply-templates select="." mode="picture"><xsl:with-param name="indent" select="'  '" /></xsl:apply-templates>
        <xsl:text>,&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$animations/@from">
      <xsl:text>
// Pictures shown in turn, so many seconds each.
const animations = {
</xsl:text>
      <xsl:for-each select="pictures/animation[@name = $animations/@from]">
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: </xsl:text>
        <xsl:apply-templates select="." mode="frames"><xsl:with-param name="indent" select="'  '" /></xsl:apply-templates>
        <xsl:text>,&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- { lines: [{ from: { x: 0, y: 10 }, to: { x: 50, y: 10 }, thickness: 4, color: brown }, ...] } -->
  <xsl:template match="bitmap[line]" mode="picture" priority="2">
    <xsl:param name="indent" />
    <xsl:value-of select="concat('{&#10;', $indent, '  lines: [&#10;')" />
    <xsl:for-each select="line">
      <xsl:value-of select="concat($indent, '    { from: { x: ', number(from/x), ', y: ', number(from/y), ' }, to: { x: ', number(to/x), ', y: ', number(to/y), ' }, thickness: ', number(sum(thickness) + not(thickness)), ', color: ')" />
      <xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">'white'</xsl:if>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat($indent, '  ],&#10;', $indent, '}')" />
  </xsl:template>

  <!-- { width: 12, height: 12, polygons: [{ color: 'yellow', corners: [[6, 0], [12, 12], [0, 12]] }] } -->
  <xsl:template match="bitmap[polygon]" mode="picture" priority="2">
    <xsl:param name="indent" />
    <xsl:choose>
      <xsl:when test="count(. | $filled-in) = count($filled-in)"><xsl:apply-templates select="." mode="picture-in-rows"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="picture-by-corners"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="bitmap" mode="picture-by-corners">
    <xsl:param name="indent" />
    <xsl:variable name="xs"><xsl:for-each select="polygon/point/x"><xsl:sort select="." data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="ceiling(.)" /></xsl:if></xsl:for-each></xsl:variable>
    <xsl:variable name="ys"><xsl:for-each select="polygon/point/y"><xsl:sort select="." data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="ceiling(.)" /></xsl:if></xsl:for-each></xsl:variable>
    <xsl:value-of select="concat('{&#10;', $indent, '  width: ', $xs, ', height: ', $ys, ',&#10;', $indent, '  polygons: [&#10;')" />
    <xsl:for-each select="polygon">
      <xsl:value-of select="concat($indent, '    { color: ')" /><xsl:apply-templates select="color" mode="color" /><xsl:if test="not(color)">'white'</xsl:if>
      <xsl:text>, corners: [</xsl:text>
      <xsl:for-each select="point"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat('[', number(x), ', ', number(y), ']')" /></xsl:for-each>
      <xsl:text>] },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat($indent, '  ],&#10;', $indent, '}')" />
  </xsl:template>

  <!-- { scale: 1, colors: { '*': 'green' }, rows: filled([[0, 600], [0, 450], ...]) } -->
  <xsl:template match="bitmap[polygon]" mode="picture-in-rows">
    <xsl:param name="indent" />
    <xsl:value-of select="concat('{&#10;', $indent, &quot;  scale: 1,&#10;&quot;, $indent, &quot;  colors: { '*': &quot;)" /><xsl:apply-templates select="polygon/color" mode="color" /><xsl:if test="not(polygon/color)">'white'</xsl:if>
    <xsl:value-of select="concat(' },&#10;', $indent, '  rows: filled([&#10;')" />
    <xsl:for-each select="polygon/point[position() mod 8 = 1]">
      <xsl:value-of select="concat($indent, '    ')" />
      <xsl:for-each select=". | following-sibling::point[position() &lt; 8]"><xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if><xsl:value-of select="concat('[', number(x), ', ', number(y), '],')" /></xsl:for-each><xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat($indent, '  ]),&#10;', $indent, '}')" />
  </xsl:template>

  <!-- A whole picture. -->
  <xsl:template match="bitmap" mode="picture">
    <xsl:param name="indent" />
    <xsl:variable name="line" select="concat('&#10;', $indent, '  ')" />
    <xsl:value-of select="concat('{', $line, 'scale: ')" />
    <xsl:variable name="shared" select="key('shown', self::*[parent::pictures]/@name)[count(. | $scale-shared) = count($scale-shared)]/scale" />
    <xsl:variable name="scale" select="(scale | /game/styles/style[@name = current()/@style]/scale[not(current()/scale)] | $shared[not(current()/scale)])[1]" />
    <xsl:choose>
      <xsl:when test="$scale"><xsl:apply-templates select="$scale" mode="value" /></xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(',', $line, 'colors: { ')" /><xsl:apply-templates select="." mode="colors" /><xsl:text> },</xsl:text>
    <xsl:if test="flip"><xsl:value-of select="concat($line, &quot;flip: '&quot;, normalize-space(flip), &quot;',&quot;)" /></xsl:if>
    <xsl:value-of select="concat($line, 'rows: ')" /><xsl:apply-templates select="." mode="rows"><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:apply-templates>
    <xsl:value-of select="concat(',&#10;', $indent, '}')" />
  </xsl:template>

  <xsl:template match="bitmap" mode="rows">
    <xsl:param name="indent" />
    <xsl:text>[&#10;</xsl:text>
    <xsl:for-each select="row"><xsl:value-of select="concat($indent, &quot;  '&quot;, normalize-space(.), &quot;',&#10;&quot;)" /></xsl:for-each>
    <xsl:value-of select="concat($indent, ']')" />
  </xsl:template>

  <!-- '*': 'red', w: 'white': those the picture says itself, then those of the
       style it is in, then the plain one, which is white when nothing says. -->
  <xsl:template match="bitmap" mode="colors">
    <xsl:variable name="style" select="/game/styles/style[@name = current()/@style]" />
    <xsl:variable name="own" select="color" />
    <xsl:variable name="all" select="$own | $style/color[not(string(@char) = $own/@char) and not(not(@char) and $own[not(@char)])]" />
    <xsl:variable name="plain" select="contains(string(row[contains(., '*')][1]), '*')" />
    <xsl:choose>
      <xsl:when test="$all[not(@char)]"><xsl:apply-templates select="$all[not(@char)]" mode="letter-color" /></xsl:when>
      <xsl:when test="$plain">'*': 'white'</xsl:when>
    </xsl:choose>
    <xsl:for-each select="$all[@char]">
      <xsl:if test="position() &gt; 1 or $plain or $all[not(@char)]">, </xsl:if>
      <xsl:apply-templates select="." mode="letter-color" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="color" mode="letter-color">
    <xsl:choose>
      <xsl:when test="not(@char)">'*'</xsl:when>
      <xsl:when test="contains(concat($lower, $upper), @char)"><xsl:value-of select="@char" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(&quot;'&quot;, @char, &quot;'&quot;)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>: </xsl:text><xsl:apply-templates select="." mode="color" />
  </xsl:template>

  <!-- In a record: picture: pictures.rocket -->
  <xsl:template match="bitmap" mode="looks-like">
    <xsl:param name="indent" select="'  '" />
    <xsl:apply-templates select="." mode="look-size" />
    <xsl:text>picture: </xsl:text><xsl:apply-templates select="." mode="picture-said"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="bitmap" mode="picture-said">
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="from" select="key('picture', @from)" />
    <xsl:choose>
      <xsl:when test="not(@from)"><xsl:apply-templates select="." mode="picture"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:when>
      <xsl:when test="not(@style or row or scale[count(.. | $scale-shared) != count($scale-shared)] or color or flip)"><xsl:apply-templates select="$from" mode="called" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="name"><xsl:apply-templates select="$from" mode="called" /></xsl:variable>
        <xsl:variable name="scale" select="(scale[count(.. | $scale-shared) != count($scale-shared)] | /game/styles/style[@name = current()/@style]/scale[not(current()/scale or $from/scale)])[1]" />
        <xsl:value-of select="concat('{ ...', $name)" />
        <xsl:if test="$scale"><xsl:text>, scale: </xsl:text><xsl:apply-templates select="$scale" mode="value" /></xsl:if>
        <xsl:if test="@style or color"><xsl:value-of select="concat(', colors: { ...', $name, '.colors, ')" /><xsl:apply-templates select="." mode="own-colors" /><xsl:text> }</xsl:text></xsl:if>
        <xsl:if test="flip"><xsl:value-of select="concat(&quot;, flip: '&quot;, normalize-space(flip), &quot;'&quot;)" /></xsl:if>
        <xsl:if test="row"><xsl:text>, rows: </xsl:text><xsl:apply-templates select="." mode="rows"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:if>
        <xsl:text> }</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What a look changes of its picture's colors. A color the picture says
       itself is not changed by the look's style, only by the look. -->
  <xsl:template match="bitmap" mode="own-colors">
    <xsl:variable name="from" select="key('picture', @from)" />
    <xsl:variable name="said" select="color | $from/color" />
    <xsl:for-each select="color | /game/styles/style[@name = current()/@style]/color[not(string(@char) = $said/@char) and not(not(@char) and $said[not(@char)])]">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:apply-templates select="." mode="letter-color" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="painting">
    <xsl:if test="$bitmaps">
      <xsl:if test="$animations">
        <xsl:text>
// The picture a thing shows: of an animation, the one it is time for.
function pictureOf(thing) {
  const { picture, animation } = </xsl:text><xsl:if test="//objects//sprite[2]">thing.looks?.[thing.look] ?? </xsl:if><xsl:text>thing;
  if (!animation) return picture;
</xsl:text>
        <xsl:if test="$marching"><xsl:text>  if (animation.beat) return animation.frames[thing.shown];&#10;</xsl:text></xsl:if>
        <xsl:choose>
          <xsl:when test="$pictured-parts"><xsl:text>  return animation.frames[frameShown(animation, thing.shown)];
}

// Which picture of an animation it is time for after so long.
function frameShown(animation, shown) {
  const number = picturesShown(animation, shown);
  const { length } = animation.frames;
  return </xsl:text><xsl:if test="$once">animation.once ? Math.min(number, length - 1) : </xsl:if><xsl:text>number % length;
}
</xsl:text></xsl:when>
          <xsl:when test="$once"><xsl:text>  const { frames, once } = animation;
  const number = picturesShown(animation, thing.shown);
  return frames[once ? Math.min(number, frames.length - 1) : number % frames.length];
}
</xsl:text></xsl:when>
          <xsl:when test="$uneven"><xsl:text>  const { frames } = animation;
  return frames[picturesShown(animation, thing.shown) % frames.length];
}
</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>  const { seconds, frames } = animation;
  return frames[Math.floor(thing.shown / seconds + 1e-3) % frames.length];
}
</xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="$once or $uneven or $pictured-parts">
          <xsl:text>
// How many pictures of an animation are over after so long.
function picturesShown({ seconds</xsl:text><xsl:if test="$uneven">, times</xsl:if><xsl:text> }, shown) {
</xsl:text>
          <xsl:if test="$uneven"><xsl:text>  if (times) {
    const round = times.reduce((sum, time) => sum + time);
    const rounds = Math.floor(shown / round + 1e-3);
    let left = shown - rounds * round + 1e-4;
    return rounds * times.length + times.filter(time => (left -= time) >= 0).length;
  }
</xsl:text></xsl:if>
          <xsl:text>  return Math.floor(shown / seconds + 1e-3);
}
</xsl:text>
        </xsl:if>
      </xsl:if>
      <xsl:call-template name="picture-rows" />
      <xsl:call-template name="part-painting" />
      <xsl:if test="$lined"><xsl:call-template name="lines-drawn" /></xsl:if>
    </xsl:if>
    <xsl:if test="$cornered">
      <xsl:text>
// A picture painted once: from then on it is drawn whole.
function paint</xsl:text><xsl:if test="$in-rows">Polygons</xsl:if><xsl:text>({ width, height, polygons }) {
  const painted = document.createElement('canvas');
  painted.width = width;
  painted.height = height;
  const brush = painted.getContext('2d');
  for (const { color, corners } of polygons) {
    brush.fillStyle = color;
    brush.beginPath();
    for (const [x, y] of corners) brush.lineTo(x, y);
    brush.fill();
  }
  return painted;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$filled-in">
      <xsl:text>
// The rows of a picture that is all that is inside these corners: in each, from where a
// side crosses the middle of the row to the next one that does.
function filled(corners) {
  const width = Math.ceil(Math.max(...corners.map(([x]) => x)));
  const height = Math.ceil(Math.max(...corners.map(([, y]) => y)));
  return Array.from({ length: height }, (_, row) => {
    const y = row + 0.5;
    const crossed = corners.flatMap(([x, top], i) => {
      const [toX, bottom] = corners[(i + 1) % corners.length];
      return top &lt;= y === bottom &lt;= y ? [] : [Math.ceil(x + (y - top) / (bottom - top) * (toX - x) - 0.5)];
    }).sort((one, other) => one - other);
    let line = '';
    for (let i = 0; i &lt; crossed.length; i += 2) {
      line = line.padEnd(crossed[i], '.').padEnd(crossed[i + 1], '*');
    }
    return line.padEnd(width, '.');
  });
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$palettes"><xsl:text>
// A picture painted once, and once more in each palette.
function paintedIn(picture, palette) {
  const all = picture.painted ??= new Map();
  if (!all.has(palette)) all.set(palette, paint({ ...picture, colors: { ...picture.colors, ...palette } }));
  return all.get(palette);
}
</xsl:text></xsl:if>
    <xsl:if test="$in-rows">
      <xsl:text>
// A picture painted square by square, once: from then on it is drawn whole.
function paint(picture) {
</xsl:text>
      <xsl:if test="$cornered"><xsl:text>  if (picture.polygons) return paintPolygons(picture);&#10;</xsl:text></xsl:if>
      <xsl:if test="$drawings"><xsl:text>  if (picture.drawing) return paintPart(picture);&#10;</xsl:text></xsl:if>
      <xsl:call-template name="read-rows"><xsl:with-param name="also" select="', colors'" /></xsl:call-template>
      <xsl:text>  const painted = document.createElement('canvas');
  painted.width = rows[0].length * scale;
  painted.height = rows.length * scale;
  const brush = painted.getContext('2d');
  rows.forEach((row, down) => {
</xsl:text>
      <xsl:choose>
        <!-- where one is as big as a hill, not a square at a time -->
        <xsl:when test="$filled-in"><xsl:text>    for (const { 0: run, index } of row.matchAll(/([^.])\1*/g)) {
      brush.fillStyle = colors[run[0]];
      brush.fillRect(index * scale, down * scale, run.length * scale, scale);
    }
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    [...row].forEach((letter, across) => {
      if (letter === '.') return;
      brush.fillStyle = colors[letter];
      brush.fillRect(across * scale, down * scale, scale, scale);
    });
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  });
  return painted;
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- As the lines are drawn, so are they touched. -->
  <xsl:template name="lines-drawn">
    <xsl:variable name="turning" select="$lined[ancestor::*/heading]" />
    <xsl:text>
// A stroke a line, with round ends.
function drawLines(thing, picture) {
  for (const { from, to, thickness, color } of </xsl:text>
    <xsl:choose>
      <xsl:when test="$lined[not(ancestor::*/heading)] and $turning">'heading' in thing ? turnedLines(picture, <xsl:value-of select="$seen-heading" />, thing.width) : picture.lines</xsl:when>
      <xsl:when test="$turning">turnedLines(picture, <xsl:value-of select="$seen-heading" />, thing.width)</xsl:when>
      <xsl:otherwise>picture.lines</xsl:otherwise>
    </xsl:choose>
    <xsl:text>) {
    const x = thing.x + thickness / 2;
    const y = thing.y + thickness / 2;
    pen.strokeStyle = color;
    pen.lineWidth = thickness;
    pen.lineCap = 'round';
    pen.beginPath();
    pen.moveTo(x + from.x, y + from.y);
    pen.lineTo(x + to.x, y + to.y);
    pen.stroke();
  }
}
</xsl:text>
    <xsl:if test="$turning">
      <xsl:text>
// The lines turned so many degrees about their middle, in a square that wide.
function turnedLines({ lines }, degrees, side) {
  const ends = lines.flatMap(({ from, to }) => [from, to]);
  const middleOfAll = way => (Math.min(...ends.map(end => end[way])) + Math.max(...ends.map(end => end[way]))) / 2;
  const middleX = middleOfAll('x');
  const middleY = middleOfAll('y');
  const turned = ({ x, y }, { thickness }) => ({
    x: (side - thickness) / 2 + (x - middleX) * </xsl:text><xsl:value-of select="$exact-cosine" /><xsl:text>(degrees) - (y - middleY) * </xsl:text><xsl:value-of select="$exact-sine" /><xsl:text>(degrees),
    y: (side - thickness) / 2 + (x - middleX) * </xsl:text><xsl:value-of select="$exact-sine" /><xsl:text>(degrees) + (y - middleY) * </xsl:text><xsl:value-of select="$exact-cosine" /><xsl:text>(degrees),
  });
  return lines.map(({ from, to, ...line }) => ({ ...line, from: turned(from, line), to: turned(to, line) }));
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- What both the painting and the touching read of a picture. -->
  <xsl:template name="picture-rows">
    <xsl:if test="$flips">
      <xsl:text>
// The rows of a picture the way round it is shown.
function rowsOf({ rows, flip }) {
  if (flip === 'horizontal') return rows.map(row => [...row].reverse().join(''));
  if (flip === 'vertical') return [...rows].reverse();
  return rows;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="read-rows">
    <xsl:param name="also" />
    <xsl:choose>
      <xsl:when test="$flips"><xsl:value-of select="concat('  const { scale', $also, ' } = picture;&#10;  const rows = rowsOf(picture);&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('  const { scale, rows', $also, ' } = picture;&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
