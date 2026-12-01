<?xml version="1.0" encoding="UTF-8"?>
<!-- squads.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 1, 2026 -->

<!-- A squad (windows-cpp's kinds.xsl): a group piece of members that every
     scene takes, each scene giving it a picture and a way of its own. Its
     members are a list of objects, each with its look and its own timers;
     one that dies is spliced out, so none left is the list empty. What a
     scene gives it are columns of the scenes' table (wave().junkVelocity),
     and the scene starts it anew (junk = startJunk()). Its timers, moves,
     edges and meetings are a grid's (game.xsl), looped over the list. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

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

  <!-- junkLook, junkSize, junkVelocity: a squad's columns in the table. -->
  <xsl:template name="squad-column">
    <xsl:param name="what" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' ', $what)" /></xsl:call-template>
  </xsl:template>

  <!-- , junkLook: "wave2", junkSize: { x: 24, y: 21 }, junkVelocity: { x: 120, y: 60 }:
       what a scene's row gives each squad. -->
  <xsl:template name="squad-scene-values">
    <xsl:param name="scene" />
    <xsl:for-each select="$squads">
      <xsl:variable name="squad" select="." />
      <xsl:if test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:variable name="picture"><xsl:call-template name="squad-picture"><xsl:with-param name="scene" select="$scene" /></xsl:call-template></xsl:variable>
        <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = $picture]" />
        <xsl:variable name="scale"><xsl:call-template name="picture-scale"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:variable>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'look'" /></xsl:call-template>
        <xsl:text>: </xsl:text>
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="$picture" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'size'" /></xsl:call-template>
        <xsl:value-of select="concat(': { x: ', string-length(normalize-space($bitmap/row[1])) * $scale, ', y: ', count($bitmap/row) * $scale, ' }')" />
      </xsl:if>
      <xsl:if test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:text>, </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'velocity'" /></xsl:call-template>
        <xsl:text>: { x: </xsl:text>
        <xsl:call-template name="squad-speed"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
        <xsl:text>, y: </xsl:text>
        <xsl:call-template name="squad-speed"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- startJunk(): the list anew, each member where the file puts it, as
       the scene has it, its timers wound up. -->
  <xsl:template name="squad-start-function">
    <xsl:variable name="squad" select="." />
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// The ', @name, ' as a ', $scene-word, ' starts: each where the file puts it, as the ', $scene-word, ' has it.&#10;function ')" />
    <xsl:call-template name="start-name" />
    <xsl:text>() {&#10;&#9;const spots = [&#10;</xsl:text>
    <xsl:for-each select="member">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="position | $squad/position[not(current()/position)]" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;];&#10;&#9;return spots.map((spot) =&gt; ({&#10;&#9;&#9;position: spot,&#10;&#9;&#9;velocity: </xsl:text>
    <xsl:choose>
      <xsl:when test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:value-of select="concat('{ ...', $scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'velocity'" /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text>,&#10;&#9;&#9;size: </xsl:text>
    <xsl:choose>
      <xsl:when test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:value-of select="concat('{ ...', $scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'size'" /></xsl:call-template>
        <xsl:value-of select="concat(' },&#10;&#9;&#9;look: ', $scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'look'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="size" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>,&#10;</xsl:text>
    <xsl:for-each select="timers/timer">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="timer-name" />
      <xsl:text>: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;}));&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- const junkDrawings = { "wave1": ... }: a squad's picture and colours by look. -->
  <xsl:template name="squad-drawings">
    <xsl:variable name="squad" select="." />
    <xsl:variable name="named"><xsl:call-template name="squad-looks" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// one of the ', @name, ': its picture and colours by its look&#10;const ')" />
    <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'drawings'" /></xsl:call-template>
    <xsl:text> = {&#10;</xsl:text>
    <xsl:for-each select="exsl:node-set($named)/look">
      <xsl:variable name="bitmap" select="$pictures[@name = current()/@picture]" />
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="@picture" /></xsl:call-template>
      <xsl:text>: { rows: </xsl:text>
      <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
      <xsl:text>, colors: </xsl:text>
      <xsl:choose>
        <xsl:when test="count($bitmap | $colored-pictures) = count($colored-pictures)"><xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:when>
        <xsl:otherwise>undefined</xsl:otherwise>
      </xsl:choose>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>};&#10;</xsl:text>
  </xsl:template>

  <!-- Each of a squad drawn: its picture by its look, or its one picture. -->
  <xsl:template name="squad-draw-lines">
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="place" select="concat($one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y')" />
    <xsl:choose>
      <xsl:when test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:variable name="drawings"><xsl:call-template name="squad-column"><xsl:with-param name="what" select="'drawings'" /></xsl:call-template></xsl:variable>
        <line><xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') {')" /></line>
        <line><xsl:value-of select="concat('&#9;const drawing = ', $drawings, '[', $one, '.look];')" /></line>
        <line><xsl:value-of select="concat('&#9;pixels(drawing.rows, ', $place, ', drawing.colors);')" /></line>
        <line>}</line>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="bitmap" select="$pictures[@name = current()/sprite/bitmap/@from]" />
        <line>
          <xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') { pixels(')" />
          <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          <xsl:value-of select="concat(', ', $place)" />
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
