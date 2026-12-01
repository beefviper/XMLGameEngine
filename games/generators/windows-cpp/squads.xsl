<?xml version="1.0" encoding="UTF-8"?>
<!-- squads.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 1, 2026 -->

<!-- A squad (kinds.xsl): a group piece of members that every scene takes,
     each scene giving it a picture and a way of its own. Its members are a
     list of a record of their own (Junk), each with its look and its own
     timers; one that dies is taken off the list, so none left is the list
     empty. What a scene gives it are columns of the scenes' table (wave()
     .junkVelocity), and the scene starts it anew (startJunk). Its timers,
     moves, edges and meetings are a grid's (game.xsl), looped over the list. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- each squad's record: wave1Moths and wave2Moths are both Moth -->
  <xsl:variable name="squad-type-list">
    <xsl:for-each select="$squads"><s id="{generate-id()}"><xsl:call-template name="record-name" /></s></xsl:for-each>
  </xsl:variable>
  <xsl:variable name="squad-types" select="exsl:node-set($squad-type-list)/s" />

  <!-- One axis of the way a scene gives a squad, written out: its own, the
       scene's it is from=, or the squad's (0 when none says). -->
  <xsl:template name="squad-speed">
    <xsl:param name="squad" select="." />
    <xsl:param name="scene" />
    <xsl:param name="axis" />
    <xsl:variable name="own" select="$scene/objects/group[@name = $squad/@name]/velocity/*[local-name() = $axis]" />
    <xsl:choose>
      <xsl:when test="$own"><xsl:call-template name="value"><xsl:with-param name="node" select="$own" /><xsl:with-param name="self" select="$squad" /></xsl:call-template></xsl:when>
      <xsl:when test="$scene/@from"><xsl:call-template name="squad-speed"><xsl:with-param name="squad" select="$squad" /><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /><xsl:with-param name="axis" select="$axis" /></xsl:call-template></xsl:when>
      <xsl:when test="$squad/velocity/*[local-name() = $axis]"><xsl:call-template name="value"><xsl:with-param name="node" select="$squad/velocity/*[local-name() = $axis]" /><xsl:with-param name="self" select="$squad" /></xsl:call-template></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- { 30, 18 }: a picture's size. -->
  <xsl:template name="picture-size">
    <xsl:param name="named" />
    <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = $named]" />
    <xsl:variable name="scale"><xsl:call-template name="picture-scale"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('{ ', string-length(normalize-space($bitmap/row[1])) * $scale, ', ', count($bitmap/row) * $scale, ' }')" />
  </xsl:template>

  <!-- junkLook, junkSize, junkVelocity: a squad's columns in the table. -->
  <xsl:template name="squad-column">
    <xsl:param name="what" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' ', $what)" /></xsl:call-template>
  </xsl:template>

  <!-- struct Junk : Thing { its looks, its timers }; before the table, which names its looks. -->
  <xsl:template name="squad-record">
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="squad-looks"><xsl:with-param name="kin" select="$squads[generate-id() = $squad-types[. = $type]/@id]" /></xsl:call-template></xsl:variable>
    <xsl:variable name="looks" select="exsl:node-set($named)/look" />
    <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ', each its own')" />
    <xsl:if test="timers/timer"> with its own timers</xsl:if>
    <xsl:text>.&#10;&#9;struct </xsl:text>
    <xsl:call-template name="record-name" />
    <xsl:text> : Thing&#10;&#9;{&#10;</xsl:text>
    <xsl:if test="count($looks) &gt; 1">
      <xsl:text>&#9;&#9;enum class Look { </xsl:text>
      <xsl:for-each select="$looks">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;Look look{ Look::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="$looks[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="timers/timer">
      <xsl:text>&#9;&#9;float </xsl:text>
      <xsl:call-template name="timer-name" />
      <xsl:text>{ 0 };&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;};&#10;</xsl:text>
  </xsl:template>

  <!-- A scene's struct: what it gives each squad. -->
  <xsl:template name="squad-scene-fields">
    <xsl:for-each select="$squads">
      <xsl:if test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:call-template name="record-name" />
        <xsl:text>::Look </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'look'" /></xsl:call-template>
        <xsl:text>;&#10;&#9;&#9;sf::Vector2f </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'size'" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:text>&#9;&#9;sf::Vector2f </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'velocity'" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- , Junk::Look::Wave2, { 24, 21 }, { 120, 60 }: a scene's row, what it gives each squad. -->
  <xsl:template name="squad-scene-values">
    <xsl:param name="scene" />
    <xsl:for-each select="$squads">
      <xsl:variable name="squad" select="." />
      <xsl:if test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:variable name="picture"><xsl:call-template name="squad-picture"><xsl:with-param name="scene" select="$scene" /></xsl:call-template></xsl:variable>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="$picture" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="picture-size"><xsl:with-param name="named" select="$picture" /></xsl:call-template>
      </xsl:if>
      <xsl:if test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:text>, { </xsl:text>
        <xsl:call-template name="squad-speed"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="squad-speed"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- startJunk(): the list anew, each member where the file puts it, as
       the scene has it, its timers wound up. -->
  <xsl:template name="squad-start-function">
    <xsl:variable name="squad" select="." />
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="own-ways" select="boolean(member/velocity)" />
    <xsl:variable name="kin" select="$squads[generate-id() = $squad-types[. = $type]/@id]" />
    <xsl:variable name="kin-looks"><xsl:call-template name="squad-looks"><xsl:with-param name="kin" select="$kin" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="count(. | $scene-squads) = count($scene-squads)">
        <xsl:value-of select="concat('&#10;&#9;// The ', ../../@name, $quote, 's ', @name, ': each where the file puts it.&#10;&#9;void ', $class, '::')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' as a ', $scene-word, ' starts: each where the file puts it, as the ', $scene-word, ' has it.&#10;&#9;void ', $class, '::')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="start-name" />
    <xsl:text>()&#10;&#9;{&#10;</xsl:text>
    <xsl:if test="count(. | $scene-squads) != count($scene-squads)"><xsl:value-of select="concat('&#9;&#9;', $list, '.clear();&#10;')" /></xsl:if>
    <xsl:choose>
      <!-- each its own way too: where it starts and how it goes -->
      <xsl:when test="$own-ways"><xsl:text>&#9;&#9;struct Start { sf::Vector2f position, velocity; };&#10;&#9;&#9;const Start starts[]{&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>&#9;&#9;const sf::Vector2f spots[]{&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:for-each select="member">
      <xsl:text>&#9;&#9;&#9;</xsl:text>
      <xsl:if test="$own-ways"><xsl:text>{ </xsl:text></xsl:if>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="position | $squad/position[not(current()/position)]" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
      <xsl:if test="$own-ways">
        <xsl:text>, </xsl:text>
        <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity | $squad/velocity[not(current()/velocity)]" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:if>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:choose>
      <xsl:when test="$own-ways">
        <xsl:value-of select="concat('&#9;&#9;};&#10;&#9;&#9;for (const Start&amp; start : starts)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $type, ' ', $one, ';&#10;&#9;&#9;&#9;', $one, '.position = start.position;&#10;&#9;&#9;&#9;', $one, '.velocity = start.velocity')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#9;&#9;};&#10;&#9;&#9;for (const sf::Vector2f spot : spots)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $type, ' ', $one, ';&#10;&#9;&#9;&#9;', $one, '.position = spot;&#10;&#9;&#9;&#9;', $one, '.velocity = ')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$own-ways" />
      <xsl:when test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:value-of select="concat($scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'velocity'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(';&#10;&#9;&#9;&#9;', $one, '.size = ')" />
    <xsl:choose>
      <xsl:when test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:value-of select="concat($scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'size'" /></xsl:call-template>
        <xsl:value-of select="concat(';&#10;&#9;&#9;&#9;', $one, '.look = ', $scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'look'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="size" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>;&#10;</xsl:text>
    <xsl:if test="count(. | $scene-squads) = count($scene-squads) and count(exsl:node-set($kin-looks)/look) &gt; 1">
      <!-- its first picture, of those its record has -->
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.look = ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="." /><xsl:with-param name="look" select="(animation/frame/@sprite | sprite[1]/@name)[1]" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="timers/timer">
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.')" />
      <xsl:call-template name="timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;&#9;&#9;', $list, '.push_back(', $one, ');&#10;&#9;&#9;}&#10;')" />
    <xsl:if test="count(. | $animated-squads) = count($animated-squads)">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="squad-picture-timer" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- junkDrawings: a squad's picture and colours by look. -->
  <xsl:template name="squad-drawings">
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="squad-looks"><xsl:with-param name="kin" select="$squads[generate-id() = $squad-types[. = $type]/@id]" /></xsl:call-template></xsl:variable>
    <xsl:variable name="looks" select="exsl:node-set($named)/look" />
    <xsl:value-of select="concat('&#10;&#9;// one of the ', @name, ': its picture and colours by its look&#10;&#9;const std::array&lt;Drawing, ', count($looks), '&gt; ')" />
    <xsl:call-template name="squad-drawings-name" />
    <xsl:text>{ {</xsl:text>
    <xsl:for-each select="$looks">
      <xsl:variable name="bitmap" select="$pictures[@name = current()/@picture]" />
      <xsl:if test="position() &gt; 1">,</xsl:if>
      <xsl:text>&#10;&#9;&#9;{ </xsl:text>
      <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="count($bitmap | $colored-pictures) = count($colored-pictures)"><xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:when>
        <xsl:otherwise>{}</xsl:otherwise>
      </xsl:choose>
      <xsl:text> }</xsl:text>
    </xsl:for-each>
    <xsl:text>&#10;&#9;} };&#10;</xsl:text>
  </xsl:template>

  <!-- junkDrawings, mothDrawings: by the record, which squads may share. -->
  <xsl:template name="squad-drawings-name">
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:value-of select="concat(translate(substring($type, 1, 1), $upper, $lower), substring($type, 2), 'Drawings')" />
  </xsl:template>

  <!-- untilWave1MothsPicture: until a scene's own group show their next picture. -->
  <xsl:template name="squad-picture-timer">
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until ', $list, ' picture')" /></xsl:call-template>
  </xsl:template>

  <!-- A scene's own group's pictures in turn, all of them together, every so long. -->
  <xsl:template name="squad-animation-lines">
    <xsl:variable name="squad" select="." />
    <xsl:variable name="timer"><xsl:call-template name="squad-picture-timer" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="frames" select="animation/frame" />
    <xsl:value-of select="concat('&#9;&#9;', $timer, ' -= elapsed;&#10;&#9;&#9;while (', $timer, ' &lt;= 0)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $list, ') { ', $one, '.look = ')" />
    <xsl:for-each select="$frames[position() &lt; last()]">
      <xsl:value-of select="concat($one, '.look == ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
      <xsl:text> ? </xsl:text>
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="following-sibling::frame[1]/@sprite" /></xsl:call-template>
      <xsl:text> : </xsl:text>
    </xsl:for-each>
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="$frames[1]/@sprite" /></xsl:call-template>
    <xsl:value-of select="concat('; }&#10;&#9;&#9;&#9;', $timer, ' += ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
    <xsl:text>;&#10;&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- Each of a squad drawn: its picture by its look, or its one picture. -->
  <xsl:template name="squad-draw-lines">
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="count(. | $drawn-squads) = count($drawn-squads)">
        <xsl:variable name="drawings"><xsl:call-template name="squad-drawings-name" /></xsl:variable>
        <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $list, ')')" /></line>
        <line>{</line>
        <line><xsl:value-of select="concat('&#9;const Drawing&amp; drawing = ', $drawings, '[static_cast&lt;std::size_t&gt;(', $one, '.look)];')" /></line>
        <line><xsl:value-of select="concat('&#9;picture.pixels(drawing.rows, ', $one, '.position, ', $one, '.size, drawing.colors);')" /></line>
        <line>}</line>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="bitmap" select="$pictures[@name = current()/sprite/bitmap/@from]" />
        <line>
          <xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $list, ') { picture.pixels(')" />
          <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          <xsl:value-of select="concat(', ', $one, '.position, ', $one, '.size')" />
          <xsl:if test="count($bitmap | $colored-pictures) = count($colored-pictures)">
            <xsl:text>, </xsl:text>
            <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          </xsl:if>
          <xsl:text>); }</xsl:text>
        </line>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

</xsl:stylesheet>
