<?xml version="1.0" encoding="UTF-8"?>
<!-- grounds.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Ground (Cannon Hill's hill), windows-cpp-shape's grounds.xsl written as
     JavaScript: a scene's own thing drawn as one filled polygon, its
     picture rows of pixels filled from the scene's corners as it starts;
     what meets it meets a lit pixel under its box, and a hole clears those
     about where it struck:

       ground.picture = filled(field().groundCorners, ground.size);
       if (touchingGround(ground, shell)) { ... cutHole(ground, shell, crater, 0.5); }

     It is drawn a run of lit pixels at a time. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- its size: as far as any scene's corners reach -->
  <xsl:template name="ground-extent">
    <xsl:variable name="x"><xsl:call-template name="ground-size"><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="y"><xsl:call-template name="ground-size"><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('{ x: ', $x, ', y: ', $y, ' }')" />
  </xsl:template>

  <!-- in a scene's row: its corners, its own or those of the scene it is from= -->
  <xsl:template name="ground-scene-row">
    <xsl:param name="scene" />
    <xsl:for-each select="$grounds">
      <xsl:variable name="named" select="@name" />
      <xsl:variable name="mine" select="$scene/objects/object[@name = $named]/sprite/polygon" />
      <xsl:variable name="from" select="$scenes[@name = $scene/@from]/objects/object[@name = $named]/sprite/polygon" />
      <xsl:variable name="own" select="$mine | $from[not($mine)] | $scenes[1]/objects/object[@name = $named]/sprite/polygon[not($mine or $from)]" />
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="corners-name" />
      <xsl:text>: [&#10;&#9;&#9;&#9;</xsl:text>
      <xsl:for-each select="$own/point">
        <xsl:if test="position() &gt; 1">
          <xsl:choose>
            <xsl:when test="(position() - 1) mod 5 = 0"><xsl:text>,&#10;&#9;&#9;&#9;</xsl:text></xsl:when>
            <xsl:otherwise>, </xsl:otherwise>
          </xsl:choose>
        </xsl:if>
        <xsl:value-of select="concat('{ x: ', normalize-space(x), ', y: ', normalize-space(y), ' }')" />
      </xsl:for-each>
      <xsl:text>,&#10;&#9;&#9;],&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- and filled as the scene starts -->
  <xsl:template name="ground-scene-starts">
    <xsl:for-each select="$grounds">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;', $named, '.picture = filled(', $scene-one, '().')" />
      <xsl:call-template name="corners-name" />
      <xsl:value-of select="concat(', ', $named, '.size);&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- the first scene's, filled as the page starts -->
  <xsl:template name="ground-lets">
    <xsl:for-each select="$grounds">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat($named, '.picture = filled(', $scene-one, '().')" />
      <xsl:call-template name="corners-name" />
      <xsl:value-of select="concat(', ', $named, '.size); // the first ', $scene-word, $quote, 's&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- filled(), touchingGround() and cutHole() -->
  <xsl:template name="ground-helpers">
    <xsl:if test="$grounds">
      <part>// A polygon's corners filled, as rows of pixels `size` big: a pixel is lit
// where its middle is inside, by how many edges a line from it crosses.
function filled(corners, size) {
	const rows = [];
	for (let row = 0; row &lt; size.y; ++row) {
		const y = row + 0.5;
		const crossings = [];
		corners.forEach((from, i) =&gt; {
			const to = corners[(i + 1) % corners.length];
			if ((from.y &lt;= y) !== (to.y &lt;= y)) { crossings.push(from.x + (y - from.y) / (to.y - from.y) * (to.x - from.x)); }
		});
		crossings.sort((a, b) =&gt; a - b);
		const pixels = Array(size.x).fill(".");
		for (let i = 0; i + 1 &lt; crossings.length; i += 2) {
			for (let column = 0; column &lt; size.x; ++column) {
				const x = column + 0.5;
				if (x &gt;= crossings[i] &amp;&amp; x &lt; crossings[i + 1]) { pixels[column] = "*"; }
			}
		}
		rows.push(pixels.join(""));
	}
	return rows;
}
</part>
      <part>// Whether a lit pixel of the ground is under `thing`'s box.
function touchingGround(ground, thing) {
	const from = { x: thing.position.x - ground.position.x, y: thing.position.y - ground.position.y };
	const left = Math.max(0, Math.floor(from.x));
	const top = Math.max(0, Math.floor(from.y));
	const right = Math.min(ground.size.x, Math.ceil(from.x + thing.size.x));
	const bottom = Math.min(ground.size.y, Math.ceil(from.y + thing.size.y));
	for (let row = top; row &lt; bottom; ++row) {
		for (let column = left; column &lt; right; ++column) {
			if (ground.picture[row][column] !== ".") { return true; }
		}
	}
	return false;
}
</part>
      <part>// A hole in the ground where `other` struck it: each lit pixel within
// `radius` of the other's middle cleared, each at the edge kept at random
// by up to `rough` of the radius.
function cutHole(land, other, radius, rough) {
	const middle = { x: other.position.x + other.size.x / 2 - land.position.x, y: other.position.y + other.size.y / 2 - land.position.y };
	const top = Math.max(0, Math.floor(middle.y - radius));
	const bottom = Math.min(land.size.y, Math.ceil(middle.y + radius));
	const left = Math.max(0, Math.floor(middle.x - radius));
	const right = Math.min(land.size.x, Math.ceil(middle.x + radius));
	for (let row = top; row &lt; bottom; ++row) {
		const pixels = [...land.picture[row]];
		for (let column = left; column &lt; right; ++column) {
			const apart = { x: column + 0.5 - middle.x, y: row + 0.5 - middle.y };
			const within = radius * (1 - rough * between(0, 1));
			if (apart.x * apart.x + apart.y * apart.y &lt;= within * within) { pixels[column] = "."; }
		}
		land.picture[row] = pixels.join("");
	}
}
</part>
      <part>// The lit pixels of a big picture's rows, a pixel each, at `position`: a
// run of them along a row at a time, each half a pixel over the next row so
// no seam shows between rows when the canvas is scaled.
function runs(rows, position, color) {
	rows.forEach((pixels, row) =&gt; {
		let column = 0;
		while (column &lt; pixels.length) {
			if (pixels[column] === ".") { ++column; continue; }
			const start = column;
			while (column &lt; pixels.length &amp;&amp; pixels[column] !== ".") { ++column; }
			box(position.x + start, position.y + row, column - start, 1.5, color);
		}
	});
}
</part>
    </xsl:if>
  </xsl:template>

  <!-- drawn a run of lit pixels at a time -->
  <xsl:template name="ground-draw-line">
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/polygon/color)" /></xsl:call-template></xsl:variable>
    <line><xsl:value-of select="concat('runs(', $named, '.picture, ', $named, '.position, ', $color, ');')" /></line>
  </xsl:template>
</xsl:stylesheet>
