<?xml version="1.0" encoding="UTF-8"?>
<!-- hole.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <hole>9<rough>0.5</rough></hole>: what touched it takes a piece out of its picture,
     which is its own from then on. A new game gives it the whole one back. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="holed" select="$kinds[ancestor-or-self::*/collisions//hole]" />

  <xsl:template match="collision[not(@edge)]/hole | hole/rough" mode="knows">
    <xsl:if test="$holed[ancestor::map or sprite[2] or row/sprite or not(sprite/bitmap[row or key('picture', @from)[row or polygon] or polygon]) or heading or mirror]">in what is not one drawn picture</xsl:if>
  </xsl:template>

  <xsl:template match="hole" mode="value"><xsl:apply-templates select="." mode="lead-value" /></xsl:template>
  <xsl:template match="hole" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('makeHole(', $it, ', other, ')" /><xsl:apply-templates select="." mode="value" />
    <xsl:if test="rough"><xsl:text>, </xsl:text><xsl:apply-templates select="rough" mode="value" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="hole" mode="function-of">
    <xsl:text>
// Takes a round piece out of a thing's picture where something struck it. Of its rim</xsl:text>
    <xsl:choose>
      <xsl:when test="//hole/rough"> up to
// that share is left standing, here and there. The picture is the thing's own from then on.
</xsl:when>
      <xsl:otherwise> nothing
// is left. The picture is the thing's own from then on.
</xsl:otherwise>
    </xsl:choose>
    <xsl:text>function makeHole(thing, other, radius</xsl:text><xsl:if test="//hole/rough">, rough<xsl:if test="//hole[not(rough)]"> = 0</xsl:if></xsl:if><xsl:text>) {
  const { colors } = thing.picture;
  const rows = pixelRows(thing.picture);
  const { x, y } = struckAt(thing, other, rows);
  const within = (pixel, middle) => pixel >= Math.floor(middle - radius) &amp;&amp; pixel &lt;= Math.ceil(middle + radius);
  thing.picture = {
    scale: 1,
    colors,
    rows: rows.map((row, down) => !within(down, y) ? row : [...row].map((letter, across) => {
      if (!within(across, x)) return letter;
</xsl:text>
    <xsl:choose>
      <xsl:when test="//hole/rough"><xsl:text>      const reach = radius * (1 - rough * between(0, 1));
      return Math.hypot(across + 0.5 - x, down + 0.5 - y) > reach ? letter : '.';
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>      return Math.hypot(across + 0.5 - x, down + 0.5 - y) > radius ? letter : '.';
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>    }).join('')),
  };
}

// The rows of a picture, a letter a pixel.
function pixelRows(picture) {
</xsl:text>
    <xsl:call-template name="read-rows" />
    <xsl:text>  if (scale === 1) return rows;
  return rows.flatMap(row => Array(scale).fill([...row].map(letter => letter.repeat(scale)).join('')));
}

// The pixel of a thing nearest the middle of what struck it, a pixel or two off it at
// most; that middle itself if there is none.
function struckAt(thing, other, rows) {
  const left = other.x - thing.x;
  const top = other.y - thing.y;
  const middle = { x: left + other.width / 2, y: top + other.height / 2 };
  const howFarOff = ({ x, y }) => Math.hypot(x - middle.x, y - middle.y);
  let nearest;
  for (let y = Math.floor(top) - 2; y &lt;= Math.ceil(top + other.height) + 2; ++y) {
    for (let x = Math.floor(left) - 2; x &lt;= Math.ceil(left + other.width) + 2; ++x) {
      if ((rows[y]?.[x] ?? '.') === '.') continue;
      const pixel = { x: x + 0.5, y: y + 0.5 };
      if (!nearest || howFarOff(pixel) &lt; howFarOff(nearest)) nearest = pixel;
    }
  }
  return nearest ?? middle;
}
</xsl:text>
  </xsl:template>

  <!-- pylon.picture = pictures.pylons; -->
  <xsl:template match="*" mode="whole-again"><xsl:param name="it" /><xsl:param name="indent" select="'  '" /></xsl:template>
  <xsl:template match="object | group" mode="whole-again">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:if test="count(. | $holed) = count($holed)">
      <xsl:value-of select="concat($indent, $it, '.picture = ')" />
      <!-- as it is in this scene -->
      <xsl:if test="sprite/bitmap/@by = 'scenes'">
        <xsl:value-of select="concat($scene-one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="not(sprite/bitmap/@by)"><xsl:apply-templates select="sprite/bitmap" mode="picture-said"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
