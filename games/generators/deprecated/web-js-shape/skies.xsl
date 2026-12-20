<?xml version="1.0" encoding="UTF-8"?>
<!-- skies.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- A sky (Swarm Dive's pollen), as windows-cpp-shape's skies.xsl writes it
     (arcade.xsl covers it): one array of motes, each its kind, made from
     the map's rows (startSky()); a mote is a box of its kind's colour
     while its picture is lit. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- The rows, the motes, and startSky(). -->
  <xsl:template name="sky-state">
    <xsl:for-each select="$skies">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="group" /></xsl:call-template></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="sky-one" /></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', @name, ', a tile a letter: ')" />
      <xsl:for-each select="group/group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat(@char, ' ', @name)" />
      </xsl:for-each>
      <xsl:text>.&#10;</xsl:text>
      <xsl:value-of select="concat('const ', $named, 'Tile = { x: ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/width" /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/height" /></xsl:call-template>
      <xsl:value-of select="concat(' }; // a tile', $quote, 's size&#10;const ', $named, 'Position = { x: ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
      <xsl:value-of select="concat(' }; // its top left&#10;const ', $named, 'Rows = [&#10;')" />
      <xsl:for-each select="row">
        <xsl:value-of select="concat('&#9;&quot;', normalize-space(.), '&quot;,&#10;')" />
      </xsl:for-each>
      <xsl:text>];&#10;</xsl:text>
      <xsl:value-of select="concat('let ', $list, ' = []; // each with its kind, drifting&#10;')" />
      <xsl:value-of select="concat('let ', $list, 'Time = 0; // how long their pictures have taken turns&#10;')" />
      <xsl:value-of select="concat('&#10;// The ', @name, $quote, 's ', group/@name, ', one for each letter, in the middle of its tile.&#10;function ')" />
      <xsl:call-template name="sky-start-name" />
      <xsl:value-of select="concat('() {&#10;&#9;', $list, ' = [];&#10;&#9;const kinds = { ')" />
      <xsl:for-each select="group/group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat(@char, ': &quot;', @name, '&quot;')" />
      </xsl:for-each>
      <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = current()/group/sprite[1]/bitmap/@from]" />
      <xsl:text> };&#10;&#9;const size = { x: </xsl:text>
      <xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
      <xsl:text>, y: </xsl:text>
      <xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;for (let row = 0; row &lt; ', $named, 'Rows.length; ++row) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;for (let column = 0; column &lt; ', $named, 'Rows[row].length; ++column) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;const kind = kinds[', $named, 'Rows[row][column]];&#10;&#9;&#9;&#9;if (!kind) { continue; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $list, '.push({&#10;&#9;&#9;&#9;&#9;kind,&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;position: { x: ', $named, 'Position.x + column * ', $named, 'Tile.x + (', $named, 'Tile.x - size.x) / 2, y: ', $named, 'Position.y + row * ', $named, 'Tile.y + (', $named, 'Tile.y - size.y) / 2 },&#10;')" />
      <xsl:text>&#9;&#9;&#9;&#9;velocity: { x: </xsl:text>
      <xsl:choose><xsl:when test="group/velocity/x"><xsl:call-template name="value"><xsl:with-param name="node" select="group/velocity/x" /></xsl:call-template></xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose>
      <xsl:text>, y: </xsl:text>
      <xsl:choose><xsl:when test="group/velocity/y"><xsl:call-template name="value"><xsl:with-param name="node" select="group/velocity/y" /></xsl:call-template></xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose>
      <xsl:text> },&#10;&#9;&#9;&#9;&#9;size,&#10;&#9;&#9;&#9;});&#10;&#9;&#9;}&#10;&#9;}&#10;}&#10;</xsl:text>
      <xsl:call-template name="sky-start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="sky-starts">
    <xsl:for-each select="$skies">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="sky-start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="sky-timer-lines">
    <xsl:for-each select="$skies">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="object-name"><xsl:with-param name="object" select="group" /></xsl:call-template>
      <xsl:text>Time += elapsed;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drifting, and back in from the other side once off an edge -->
  <xsl:template name="sky-move-lines">
    <xsl:for-each select="$skies">
      <xsl:variable name="one"><xsl:call-template name="sky-one" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ')" />
      <xsl:call-template name="object-name"><xsl:with-param name="object" select="group" /></xsl:call-template>
      <xsl:value-of select="concat(') {&#10;&#9;&#9;', $one, '.position.x += ', $one, '.velocity.x * elapsed;&#10;&#9;&#9;', $one, '.position.y += ', $one, '.velocity.y * elapsed;&#10;')" />
      <xsl:for-each select="group/collisions/collision">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:apply-templates select="wrap" mode="edge"><xsl:with-param name="of" select="concat($one, '.')" /><xsl:with-param name="edge" select="@edge" /></xsl:apply-templates>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drawn: each a box of its kind's colour while its animation's picture is lit -->
  <xsl:template name="sky-draw-lines">
    <xsl:variable name="motes" select="group" />
    <xsl:variable name="one"><xsl:call-template name="sky-one" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="group" /></xsl:call-template></xsl:variable>
    <line><xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') {')" /></line>
    <line depth="1">
      <xsl:text>const lit = </xsl:text>
      <xsl:for-each select="$motes/group[animation]">
        <xsl:value-of select="concat($one, '.kind === &quot;', @name, '&quot; ? ')" />
        <xsl:call-template name="sky-lit"><xsl:with-param name="animation" select="animation" /><xsl:with-param name="list" select="$list" /></xsl:call-template>
        <xsl:text> : </xsl:text>
      </xsl:for-each>
      <xsl:call-template name="sky-lit"><xsl:with-param name="animation" select="$motes/animation" /><xsl:with-param name="list" select="$list" /></xsl:call-template>
      <xsl:text>;</xsl:text>
    </line>
    <line depth="1">
      <xsl:value-of select="concat('if (lit) { box(', $one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y, ')" />
      <xsl:for-each select="$motes/group">
        <xsl:if test="position() &lt; last()">
          <xsl:value-of select="concat($one, '.kind === &quot;', @name, '&quot; ? ')" />
        </xsl:if>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/bitmap/color)" /></xsl:call-template>
        <xsl:if test="position() &lt; last()"> : </xsl:if>
      </xsl:for-each>
      <xsl:text>); }</xsl:text>
    </line>
    <line>}</line>
  </xsl:template>
  <!-- Math.floor(motesTime / 0.4) % 3 !== 2: on a lit frame -->
  <xsl:template name="sky-lit">
    <xsl:param name="animation" />
    <xsl:param name="list" />
    <xsl:variable name="motes" select="$skies/group" />
    <xsl:variable name="frame" select="concat('Math.floor(', $list, 'Time / ', normalize-space($animation/seconds), ') % ', count($animation/frame))" />
    <!-- the frames whose picture has a pixel lit, by number from 0 -->
    <xsl:variable name="lit-list">
      <xsl:for-each select="$animation/frame">
        <xsl:variable name="sprite" select="@sprite" />
        <xsl:variable name="rows" select="/game/pictures/bitmap[@name = $motes/sprite[@name = $sprite]/bitmap/@from]/row" />
        <xsl:variable name="all"><xsl:for-each select="$rows"><xsl:value-of select="normalize-space(.)" /></xsl:for-each></xsl:variable>
        <xsl:if test="translate($all, '.', '') != ''"><n><xsl:value-of select="position() - 1" /></n></xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="lit" select="exsl:node-set($lit-list)/n" />
    <xsl:variable name="frames" select="count($animation/frame)" />
    <xsl:choose>
      <xsl:when test="count($lit) = $frames">true</xsl:when>
      <xsl:when test="not($lit)">false</xsl:when>
      <xsl:when test="count($lit) = 1"><xsl:value-of select="concat($frame, ' === ', $lit)" /></xsl:when>
      <xsl:when test="count($lit) = $frames - 1">
        <xsl:variable name="unlit"><xsl:for-each select="$animation/frame"><xsl:if test="not($lit = position() - 1)"><xsl:value-of select="position() - 1" /></xsl:if></xsl:for-each></xsl:variable>
        <xsl:value-of select="concat($frame, ' !== ', $unlit)" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>(</xsl:text>
        <xsl:for-each select="$lit">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:value-of select="concat($frame, ' === ', .)" />
        </xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
