<?xml version="1.0" encoding="UTF-8"?>
<!-- bouts.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 3, 2026 -->

<!-- Things that touch by boxes of their own (kinds.xsl, $boxed): Sparring's
     boxers, each a body and a fist that is out only mid-jab. Written out,
     each box is a Thing worked out once a frame, a box a pose holds has a
     test of whether it is out, and what touches what is found before
     anything moves, as the engine finds its touches before any rule runs:

       const Thing boxer1Body = inset(boxer1, 4, 0, 22, 0);
       const bool boxer1FistOut = boxer1.look == Boxer::Look::Jab && ...;
       const bool boxer2FistOnBoxer1Body = boxer2FistOut && touching(boxer2Fist, boxer1Body);

     Each rule is then an if on its touch, the rules inside it by the
     thing's own look as it lands, the first that holds. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- A number written as a float, rounded off what sums of tenths leave. -->
  <xsl:template name="float-literal">
    <xsl:param name="number" />
    <xsl:variable name="rounded" select="round($number * 10000) div 10000" />
    <xsl:value-of select="$rounded" />
    <xsl:if test="floor($rounded) != $rounded">f</xsl:if>
  </xsl:template>

  <!-- boxer1Body, boxer1Fist; a thing's one unnamed box boxer1Body; a thing
       touching by its picture, itself. -->
  <xsl:template name="box-name">
    <xsl:param name="thing" />
    <xsl:param name="box" />
    <xsl:variable name="name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$thing" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="not($box)"><xsl:value-of select="$name" /></xsl:when>
      <xsl:when test="$box/@name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($thing/@name, ' ', $box/@name)" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($name, 'Body')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The boxes a thing touches with, by name or all of them: its own
       (or its picture) and those its poses hold, each <box name out />. -->
  <xsl:template name="box-list">
    <xsl:param name="thing" />
    <xsl:param name="named" select="''" />
    <xsl:variable name="own" select="$thing/collisions/hitbox" />
    <xsl:if test="not($own) and $named = ''">
      <box><xsl:attribute name="name"><xsl:call-template name="box-name"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="box" select="/.." /></xsl:call-template></xsl:attribute></box>
    </xsl:if>
    <xsl:for-each select="$own[$named = '' or @name = $named]">
      <box><xsl:attribute name="name"><xsl:call-template name="box-name"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="box" select="." /></xsl:call-template></xsl:attribute></box>
    </xsl:for-each>
    <xsl:for-each select="$thing/animation/frame/hitbox[$named = '' or @name = $named]">
      <xsl:variable name="name"><xsl:call-template name="box-name"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="box" select="." /></xsl:call-template></xsl:variable>
      <box name="{$name}" out="{$name}Out" />
    </xsl:for-each>
  </xsl:template>

  <!-- The boxes of the things that touch by them, a frame's worth. -->
  <xsl:template name="boxes">
    <xsl:value-of select="concat('&#9;&#9;// the boxes ', $boxed[1]/@class, 's touch with: ')" />
    <xsl:for-each select="$boxed[1]/collisions/hitbox">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:value-of select="concat('a ', @name)" />
    </xsl:for-each>
    <xsl:for-each select="$boxed[1]/animation/frame/hitbox">
      <xsl:value-of select="concat(', and a ', @name, ' while its ', ../../@name, ' has it out')" />
    </xsl:for-each>
    <xsl:text>&#10;</xsl:text>
    <xsl:for-each select="$boxed">
      <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:for-each select="collisions/hitbox">
        <xsl:text>&#9;&#9;const Thing </xsl:text>
        <xsl:call-template name="box-name"><xsl:with-param name="thing" select="../.." /><xsl:with-param name="box" select="." /></xsl:call-template>
        <xsl:text> = </xsl:text>
        <xsl:for-each select="../.."><xsl:call-template name="body"><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:for-each>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="animation/frame/hitbox">
        <xsl:variable name="box"><xsl:call-template name="box-name"><xsl:with-param name="thing" select="../../.." /><xsl:with-param name="box" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="frames" select="../preceding-sibling::frame" />
        <xsl:variable name="from" select="count($frames[not(seconds)]) * number(../../seconds) + sum($frames/seconds)" />
        <xsl:variable name="own" select="../seconds | ../../seconds[not(current()/../seconds)]" />
        <xsl:variable name="until" select="$from + number($own)" />
        <xsl:value-of select="concat('&#9;&#9;const bool ', $box, 'Out = ', $thing, '.look == ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="../../.." /><xsl:with-param name="look" select="../../@name" /></xsl:call-template>
        <xsl:if test="$from &gt; 0">
          <xsl:value-of select="concat(' &amp;&amp; ', $thing, '.age &gt;= ')" />
          <xsl:call-template name="float-literal"><xsl:with-param name="number" select="$from" /></xsl:call-template>
        </xsl:if>
        <xsl:if test="../following-sibling::frame">
          <xsl:value-of select="concat(' &amp;&amp; ', $thing, '.age &lt; ')" />
          <xsl:call-template name="float-literal"><xsl:with-param name="number" select="$until" /></xsl:call-template>
        </xsl:if>
        <xsl:text>;&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;const Thing ', $box, '{ ', $thing, '.position + sf::Vector2f{ ', normalize-space(position/x), ', ', normalize-space(position/y), ' }, {}, { ', normalize-space(rectangle/width), ', ', normalize-space(rectangle/height), ' } };&#10;')" />
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- boxer2FistOnBoxer1Body: the touch a rule (or a rule inside it) is on. -->
  <xsl:template name="touch-name">
    <xsl:param name="object" />
    <xsl:param name="other" />
    <xsl:param name="by" />
    <xsl:param name="hitbox" />
    <xsl:call-template name="camel">
      <xsl:with-param name="name" select="normalize-space(concat($other/@name, ' ', $by, ' on ', $object/@name, ' ', $hitbox))" />
    </xsl:call-template>
  </xsl:template>

  <!-- Each touch the rules are on, once, found before anything moves. -->
  <xsl:template name="box-touches">
    <xsl:variable name="all">
      <xsl:for-each select="$boxed">
        <xsl:variable name="object" select="." />
        <xsl:for-each select="collisions/collision[not(@edge)][@by or @hitbox or collision] | collisions/collision[not(@edge)][@by or collision]/collision[@hitbox]">
          <xsl:variable name="rule" select="ancestor-or-self::collision[parent::collisions]" />
          <xsl:variable name="other" select="$things[@class = $rule/@class][generate-id() != generate-id($object)]" />
          <touch object="{$object/@name}" other="{$other/@name}" by="{$rule/@by}" hitbox="{(@hitbox | $rule/@hitbox)[1]}">
            <xsl:attribute name="name">
              <xsl:call-template name="touch-name">
                <xsl:with-param name="object" select="$object" />
                <xsl:with-param name="other" select="$other" />
                <xsl:with-param name="by" select="string($rule/@by)" />
                <xsl:with-param name="hitbox" select="string((@hitbox | $rule/@hitbox)[1])" />
              </xsl:call-template>
            </xsl:attribute>
          </touch>
        </xsl:for-each>
      </xsl:for-each>
    </xsl:variable>
    <xsl:text>&#9;&#9;// what touches what, found before anything moves&#10;</xsl:text>
    <xsl:for-each select="exsl:node-set($all)/touch[not(@name = preceding-sibling::touch/@name)]">
      <xsl:variable name="touch" select="." />
      <xsl:variable name="theirs">
        <xsl:call-template name="box-list"><xsl:with-param name="thing" select="$things[@name = $touch/@other]" /><xsl:with-param name="named" select="string(@by)" /></xsl:call-template>
      </xsl:variable>
      <xsl:variable name="mine">
        <xsl:call-template name="box-list"><xsl:with-param name="thing" select="$things[@name = $touch/@object]" /><xsl:with-param name="named" select="string(@hitbox)" /></xsl:call-template>
      </xsl:variable>
      <xsl:variable name="mine-boxes" select="exsl:node-set($mine)/box" />
      <xsl:value-of select="concat('&#9;&#9;const bool ', @name, ' = ')" />
      <xsl:for-each select="exsl:node-set($theirs)/box">
        <xsl:variable name="box" select="@name" />
        <xsl:variable name="tests">
          <xsl:for-each select="$mine-boxes">
            <xsl:if test="position() &gt; 1"> || </xsl:if>
            <xsl:if test="@out">
              <xsl:if test="count($mine-boxes) &gt; 1">(</xsl:if>
              <xsl:value-of select="concat(@out, ' &amp;&amp; ')" />
            </xsl:if>
            <xsl:value-of select="concat('touching(', $box, ', ', @name, ')')" />
            <xsl:if test="@out and count($mine-boxes) &gt; 1">)</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:choose>
          <xsl:when test="@out and count($mine-boxes) &gt; 1"><xsl:value-of select="concat(@out, ' &amp;&amp; (', $tests, ')')" /></xsl:when>
          <xsl:when test="@out"><xsl:value-of select="concat(@out, ' &amp;&amp; ', $tests)" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$tests" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- A thing's rules on touching by boxes: each an if on its touch, alike
       ones in one; inside it, the rules by its own look, the first that holds. -->
  <xsl:template name="boxed-meetings">
    <xsl:param name="thing" />
    <xsl:variable name="object" select="." />
    <xsl:variable name="rules" select="collisions/collision[not(@edge)][@by or @hitbox or collision]" />
    <xsl:for-each select="$rules">
      <xsl:variable name="rule" select="." />
      <xsl:variable name="other" select="$things[@class = $rule/@class][generate-id() != generate-id($object)]" />
      <xsl:variable name="alike" select="$rules[@class = $rule/@class and string(@by) = string($rule/@by) and string(@hitbox) = string($rule/@hitbox)]" />
      <xsl:if test="generate-id($alike[1]) = generate-id($rule)">
        <xsl:variable name="touch">
          <xsl:call-template name="touch-name">
            <xsl:with-param name="object" select="$object" />
            <xsl:with-param name="other" select="$other" />
            <xsl:with-param name="by" select="string(@by)" />
            <xsl:with-param name="hitbox" select="string(@hitbox)" />
          </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="other-name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$other" /></xsl:call-template></xsl:variable>
        <xsl:variable name="body">
          <xsl:for-each select="$alike">
            <xsl:choose>
              <xsl:when test="collision">
                <xsl:for-each select="collision">
                  <xsl:variable name="inner">
                    <xsl:call-template name="rule-lines">
                      <xsl:with-param name="who" select="$thing" />
                      <xsl:with-param name="self" select="$object" />
                      <xsl:with-param name="other" select="$other-name" />
                    </xsl:call-template>
                  </xsl:variable>
                  <xsl:variable name="test">
                    <xsl:if test="@hitbox">
                      <xsl:call-template name="touch-name">
                        <xsl:with-param name="object" select="$object" />
                        <xsl:with-param name="other" select="$other" />
                        <xsl:with-param name="by" select="string($rule/@by)" />
                        <xsl:with-param name="hitbox" select="string(@hitbox)" />
                      </xsl:call-template>
                      <xsl:text> &amp;&amp; </xsl:text>
                    </xsl:if>
                    <xsl:value-of select="concat($thing, '.look == ')" />
                    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
                  </xsl:variable>
                  <xsl:call-template name="block-lines">
                    <xsl:with-param name="header">
                      <xsl:if test="position() &gt; 1">else </xsl:if>
                      <xsl:value-of select="concat('if (', $test, ')')" />
                    </xsl:with-param>
                    <xsl:with-param name="lines" select="exsl:node-set($inner)/line" />
                  </xsl:call-template>
                </xsl:for-each>
              </xsl:when>
              <xsl:otherwise>
                <xsl:call-template name="rule-lines">
                  <xsl:with-param name="who" select="$thing" />
                  <xsl:with-param name="self" select="$object" />
                  <xsl:with-param name="other" select="$other-name" />
                </xsl:call-template>
              </xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
        </xsl:variable>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="concat('if (', $touch, ')')" />
          <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
          <xsl:with-param name="indent" select="'&#9;&#9;'" />
        </xsl:call-template>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- A pose played through: back to the first look. -->
  <xsl:template name="poses-through">
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="object" select="." />
    <xsl:for-each select="animation">
      <xsl:variable name="length" select="count(frame[not(seconds)]) * number(seconds) + sum(frame/seconds)" />
      <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.look == ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
      <xsl:value-of select="concat(' &amp;&amp; ', $thing, '.age &gt;= ')" />
      <xsl:call-template name="float-literal"><xsl:with-param name="number" select="$length" /></xsl:call-template>
      <xsl:value-of select="concat(') { ', $thing, '.look = ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="$object/sprite[1]/@name" /></xsl:call-template>
      <xsl:text>; }&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- A row written back to front. -->
  <xsl:template name="reversed">
    <xsl:param name="text" />
    <xsl:if test="$text != ''">
      <xsl:call-template name="reversed"><xsl:with-param name="text" select="substring($text, 2)" /></xsl:call-template>
      <xsl:value-of select="substring($text, 1, 1)" />
    </xsl:if>
  </xsl:template>

  <!-- The pictures things that pose show flipped across: each picture
       once, its rows back to front (guardFlippedPicture). -->
  <xsl:variable name="flipped-sprites" select="$posing/sprite[bitmap/flip]" />
  <xsl:template name="flipped-pictures">
    <xsl:for-each select="$flipped-sprites">
      <xsl:if test="not(bitmap/@from = preceding::sprite[count(. | $flipped-sprites) = count($flipped-sprites)]/bitmap/@from)">
        <xsl:variable name="bitmap" select="$pictures[@name = current()/bitmap/@from]" />
        <xsl:value-of select="concat('&#10;&#9;// The ', $bitmap/@name, ' picture flipped across, its rows back to front.&#10;&#9;inline const std::vector&lt;std::string&gt; ')" />
        <xsl:call-template name="flipped-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
        <xsl:text>{</xsl:text>
        <xsl:for-each select="$bitmap/row">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:text> "</xsl:text>
          <xsl:call-template name="reversed"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template>
          <xsl:text>"</xsl:text>
        </xsl:for-each>
        <xsl:text> };&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="flipped-name">
    <xsl:param name="bitmap" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($bitmap/@name, ' flipped picture')" /></xsl:call-template>
  </xsl:template>

  <!-- A pose's picture: the sprite's, flipped or not. -->
  <xsl:template name="pose-picture">
    <xsl:param name="sprite" />
    <xsl:variable name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" />
    <xsl:choose>
      <xsl:when test="$sprite/bitmap/flip"><xsl:call-template name="flipped-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The colours a sprite of a thing that poses is drawn in, as a key:
       its picture's, each letter it gives a colour of its own changed. -->
  <xsl:template name="pose-palette-key">
    <xsl:param name="sprite" />
    <xsl:variable name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" />
    <xsl:for-each select="$bitmap/color[not(@char = $sprite/bitmap/color/@char)] | $sprite/bitmap/color">
      <xsl:sort select="@char" />
      <xsl:value-of select="concat(@char, '=', normalize-space(.), ';')" />
    </xsl:for-each>
  </xsl:template>

  <!-- Things that pose with colours of their own: a palette each
       (boxer2Colors), its picture's with its own letters changed. -->
  <xsl:template name="pose-palettes">
    <xsl:for-each select="$posing[sprite/bitmap/color]">
      <xsl:variable name="sprite" select="sprite[bitmap/color][1]" />
      <xsl:variable name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" />
      <xsl:variable name="colors" select="$bitmap/color[not(@char = $sprite/bitmap/color/@char)] | $sprite/bitmap/color" />
      <xsl:value-of select="concat('&#9;const Colors ', @name, 'Colors{ ')" />
      <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($colors[not(@char)][1])" /></xsl:call-template>
      <xsl:text>, {</xsl:text>
      <xsl:for-each select="$bitmap/color[@char]">
        <xsl:if test="position() &gt; 1">,</xsl:if>
        <xsl:value-of select="concat(' { ', $quote, @char, $quote, ', ')" />
        <xsl:variable name="own" select="$sprite/bitmap/color[@char = current()/@char]" />
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($own | current()[not($own)])" /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:for-each>
      <xsl:text> } };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- A thing that poses drawn: the picture of its pose by how long it has
       held it, else its first look's; its colours, one palette for all,
       or each picture's own chosen the same way. -->
  <xsl:template name="pose-drawing">
    <xsl:variable name="object" select="." />
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="game" select="concat('game.', $thing)" />
    <line>
      <xsl:value-of select="concat('// ', @name, ': the picture of its pose, by how long it has held it')" />
    </line>
    <line>
      <xsl:value-of select="concat('const std::vector&lt;std::string&gt;&amp; ', $thing, 'Look = ')" />
      <xsl:call-template name="pose-choice"><xsl:with-param name="game" select="$game" /></xsl:call-template>
      <xsl:text>;</xsl:text>
    </line>
    <xsl:variable name="keys">
      <xsl:for-each select="sprite"><k><xsl:call-template name="pose-palette-key"><xsl:with-param name="sprite" select="." /></xsl:call-template></k></xsl:for-each>
    </xsl:variable>
    <xsl:variable name="unlike" select="exsl:node-set($keys)/k[. != exsl:node-set($keys)/k[1]]" />
    <xsl:variable name="colors">
      <xsl:choose>
        <xsl:when test="$unlike"><xsl:value-of select="concat($thing, 'LookColors')" /></xsl:when>
        <xsl:when test="sprite/bitmap/color"><xsl:value-of select="concat(@name, 'Colors')" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$pictures[@name = current()/sprite[1]/bitmap/@from]" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$unlike and sprite/bitmap/color">
      <xsl:message terminate="yes">windows-cpp-shape cannot draw a thing that poses in pictures of different colours of its own yet; use windows-engine for this game</xsl:message>
    </xsl:if>
    <xsl:if test="$unlike">
      <line>
        <xsl:value-of select="concat('const Colors&amp; ', $thing, 'LookColors = ')" />
        <xsl:call-template name="pose-choice"><xsl:with-param name="game" select="$game" /><xsl:with-param name="palettes" select="true()" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </line>
    </xsl:if>
    <line><xsl:value-of select="concat('picture.pixels(', $thing, 'Look, ', $game, '.position, ', $game, '.size, ', $colors, ');')" /></line>
  </xsl:template>

  <!-- things that pose in pictures each of its own colours -->
  <xsl:variable name="pose-colored-list">
    <xsl:for-each select="$posing[not(sprite/bitmap/color)]">
      <xsl:variable name="keys">
        <xsl:for-each select="sprite"><k><xsl:call-template name="pose-palette-key"><xsl:with-param name="sprite" select="." /></xsl:call-template></k></xsl:for-each>
      </xsl:variable>
      <xsl:if test="exsl:node-set($keys)/k[. != exsl:node-set($keys)/k[1]]"><n><xsl:value-of select="@name" /></n></xsl:if>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="pose-colored" select="$posing[@name = exsl:node-set($pose-colored-list)/n]" />

  <!-- the picture of a thing's pose, by how long it has held it, or that
       picture's palette -->
  <xsl:template name="pose-choice">
    <xsl:param name="game" />
    <xsl:param name="palettes" select="false()" />
    <xsl:variable name="object" select="." />
    <xsl:for-each select="animation">
      <xsl:variable name="names">
        <xsl:for-each select="frame">
          <n>
            <xsl:attribute name="end">
              <xsl:call-template name="float-literal"><xsl:with-param name="number" select="count((preceding-sibling::frame | .)[not(seconds)]) * number(../seconds) + sum((preceding-sibling::frame | .)/seconds)" /></xsl:call-template>
            </xsl:attribute>
            <xsl:call-template name="pose-leaf"><xsl:with-param name="sprite" select="$object/sprite[@name = current()/@sprite]" /><xsl:with-param name="palettes" select="$palettes" /></xsl:call-template>
          </n>
        </xsl:for-each>
      </xsl:variable>
      <xsl:variable name="all" select="exsl:node-set($names)/n" />
      <xsl:value-of select="concat($game, '.look == ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
      <xsl:text> ? </xsl:text>
      <xsl:choose>
        <xsl:when test="not($all[. != $all[1]])"><xsl:value-of select="$all[1]" /></xsl:when>
        <xsl:otherwise>
          <xsl:text>(</xsl:text>
          <xsl:for-each select="$all[position() &lt; last()]">
            <xsl:variable name="at" select="position()" />
            <xsl:if test=". != $all[$at + 1]"><xsl:value-of select="concat($game, '.age &lt; ', @end, ' ? ', ., ' : ')" /></xsl:if>
          </xsl:for-each>
          <xsl:value-of select="concat($all[last()], ')')" />
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text> : </xsl:text>
    </xsl:for-each>
    <xsl:call-template name="pose-leaf"><xsl:with-param name="sprite" select="sprite[1]" /><xsl:with-param name="palettes" select="$palettes" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="pose-leaf">
    <xsl:param name="sprite" />
    <xsl:param name="palettes" />
    <xsl:choose>
      <xsl:when test="$palettes"><xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="pose-picture"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
