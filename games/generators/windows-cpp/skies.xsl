<?xml version="1.0" encoding="UTF-8"?>
<!-- skies.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- A sky (Swarm Dive's pollen): a map shared by every state, of motes
     that drift and wrap, each kind its own colour lit on its own beat.
     Written out, the motes are one list of a record (Mote) with its kind,
     made from the map's rows (startSky()); a mote is a box of its kind's
     colour while its picture is lit. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:template name="sky-type">
    <xsl:call-template name="record-name"><xsl:with-param name="object" select="group" /></xsl:call-template>
  </xsl:template>
  <!-- In the header: the rows and each mote's record. -->
  <xsl:template name="sky-constants">
    <xsl:for-each select="$skies">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="sky-type" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ', a tile a letter: ')" />
      <xsl:for-each select="group/group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat(@char, ' ', @name)" />
      </xsl:for-each>
      <xsl:text>.&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;constexpr sf::Vector2f ', $named, 'Tile{ ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/width" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/height" /></xsl:call-template>
      <xsl:value-of select="concat(' };&#10;&#9;constexpr sf::Vector2f ', $named, 'Position{ ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
      <xsl:value-of select="concat(' };&#10;&#9;inline const std::vector&lt;std::string&gt; ', $named, 'Rows{&#10;')" />
      <xsl:for-each select="row">
        <xsl:value-of select="concat('&#9;&#9;&quot;', normalize-space(.), '&quot;,&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// One of the ', group/@name, ': its kind, drifting.&#10;&#9;struct ', $type, ' : Thing&#10;&#9;{&#10;&#9;&#9;enum class Kind { ')" />
      <xsl:for-each select="group/group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#10;&#9;&#9;Kind kind{ Kind::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="group/group[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;&#9;};&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="sky-members">
    <xsl:for-each select="$skies">
      <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="group" /></xsl:call-template></xsl:variable>
      <xsl:text>&#9;&#9;std::vector&lt;</xsl:text>
      <xsl:call-template name="sky-type" />
      <xsl:value-of select="concat('&gt; ', $list, ';&#10;&#9;&#9;float ', $list, 'Time{ 0 }; // how long their pictures have taken turns&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="sky-private">
    <xsl:for-each select="$skies">
      <xsl:text>&#9;&#9;void </xsl:text>
      <xsl:call-template name="sky-start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="sky-starts">
    <xsl:for-each select="$skies">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="sky-start-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- startSky: a mote for each letter, in the middle of its tile -->
  <xsl:template name="sky-functions">
    <xsl:for-each select="$skies">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="group" /></xsl:call-template></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="sky-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="sky-one" /></xsl:variable>
      <xsl:variable name="size"><xsl:call-template name="picture-size"><xsl:with-param name="named" select="group/sprite[1]/bitmap/@from" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, $quote, 's ', group/@name, ', one for each letter, in the middle of its tile.&#10;')" />
      <xsl:value-of select="concat('&#9;void ', $class, '::')" />
      <xsl:call-template name="sky-start-name" />
      <xsl:value-of select="concat('()&#10;&#9;{&#10;&#9;&#9;', $list, '.clear();&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;for (std::size_t row = 0; row &lt; ', $named, 'Rows.size(); ++row)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;for (std::size_t column = 0; column &lt; ', $named, 'Rows[row].size(); ++column)&#10;&#9;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $type, ' ', $one, ';&#10;&#9;&#9;&#9;&#9;switch (', $named, 'Rows[row][column])&#10;&#9;&#9;&#9;&#9;{&#10;')" />
      <xsl:for-each select="group/group">
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;case ', $quote, @char, $quote, ': ', $one, '.kind = ', $type, '::Kind::')" />
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>; break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;&#9;&#9;default: continue;&#10;&#9;&#9;&#9;&#9;}&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.size = ', $size, ';&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.position = ', $named, 'Position + sf::Vector2f{ static_cast&lt;float&gt;(column) * ', $named, 'Tile.x, static_cast&lt;float&gt;(row) * ', $named, 'Tile.y } + (', $named, 'Tile - ', $one, '.size) / 2.0f;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.velocity = { ')" />
      <xsl:choose><xsl:when test="group/velocity/x"><xsl:call-template name="value"><xsl:with-param name="node" select="group/velocity/x" /></xsl:call-template></xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose>
      <xsl:text>, </xsl:text>
      <xsl:choose><xsl:when test="group/velocity/y"><xsl:call-template name="value"><xsl:with-param name="node" select="group/velocity/y" /></xsl:call-template></xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose>
      <xsl:value-of select="concat(' };&#10;&#9;&#9;&#9;&#9;', $list, '.push_back(', $one, ');&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="sky-timer-lines">
    <xsl:for-each select="$skies">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="object-name"><xsl:with-param name="object" select="group" /></xsl:call-template>
      <xsl:text>Time += elapsed;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drifting, and back in from the other side once off an edge -->
  <xsl:template name="sky-move-lines">
    <xsl:for-each select="$skies">
      <xsl:variable name="type"><xsl:call-template name="sky-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="sky-one" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ')" />
      <xsl:call-template name="object-name"><xsl:with-param name="object" select="group" /></xsl:call-template>
      <xsl:value-of select="concat(')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $one, '.position += ', $one, '.velocity * elapsed;&#10;')" />
      <xsl:for-each select="group/collisions/collision">
        <xsl:text>&#9;&#9;&#9;</xsl:text>
        <xsl:apply-templates select="wrap" mode="edge"><xsl:with-param name="of" select="concat($one, '.')" /><xsl:with-param name="edge" select="@edge" /></xsl:apply-templates>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drawn: each a box of its kind's colour while its animation's picture is lit -->
  <xsl:template name="sky-draw-lines">
    <xsl:variable name="motes" select="group" />
    <xsl:variable name="type"><xsl:call-template name="sky-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="sky-one" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="group" /></xsl:call-template></xsl:variable>
    <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $list, ')')" /></line>
    <line>{</line>
    <line depth="1">
      <xsl:text>const bool lit = </xsl:text>
      <xsl:for-each select="$motes/group[animation]">
        <xsl:value-of select="concat($one, '.kind == ', $type, '::Kind::')" />
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text> ? </xsl:text>
        <xsl:call-template name="sky-lit"><xsl:with-param name="animation" select="animation" /><xsl:with-param name="list" select="$list" /></xsl:call-template>
        <xsl:text> : </xsl:text>
      </xsl:for-each>
      <xsl:call-template name="sky-lit"><xsl:with-param name="animation" select="$motes/animation" /><xsl:with-param name="list" select="$list" /></xsl:call-template>
      <xsl:text>;</xsl:text>
    </line>
    <line depth="1">
      <xsl:value-of select="concat('if (lit) { ', $canvas-name, '.box(', $one, '.position, ', $one, '.size, ')" />
      <xsl:for-each select="$motes/group">
        <xsl:if test="position() &lt; last()">
          <xsl:value-of select="concat($one, '.kind == ', $type, '::Kind::')" />
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text> ? </xsl:text>
        </xsl:if>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/bitmap/color)" /></xsl:call-template>
        <xsl:if test="position() &lt; last()"> : </xsl:if>
      </xsl:for-each>
      <xsl:text>); }</xsl:text>
    </line>
    <line>}</line>
  </xsl:template>
  <!-- static_cast<int>(game.motesTime / 0.4f) % 3 != 2: on a lit frame -->
  <xsl:template name="sky-lit">
    <xsl:param name="animation" />
    <xsl:param name="list" />
    <xsl:variable name="motes" select="$skies/group" />
    <xsl:variable name="frame">
      <xsl:value-of select="concat('static_cast&lt;int&gt;(game.', $list, 'Time / ')" />
      <xsl:call-template name="float-literal"><xsl:with-param name="number" select="number($animation/seconds)" /></xsl:call-template>
      <xsl:if test="floor(number($animation/seconds)) = number($animation/seconds)">.0f</xsl:if>
      <xsl:value-of select="concat(') % ', count($animation/frame))" />
    </xsl:variable>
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
      <xsl:when test="count($lit) = 1"><xsl:value-of select="concat($frame, ' == ', $lit)" /></xsl:when>
      <xsl:when test="count($lit) = $frames - 1">
        <xsl:variable name="unlit"><xsl:for-each select="$animation/frame"><xsl:if test="not($lit = position() - 1)"><xsl:value-of select="position() - 1" /></xsl:if></xsl:for-each></xsl:variable>
        <xsl:value-of select="concat($frame, ' != ', $unlit)" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>(</xsl:text>
        <xsl:for-each select="$lit">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:value-of select="concat($frame, ' == ', .)" />
        </xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
