<?xml version="1.0" encoding="UTF-8"?>
<!-- page.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The page itself: the canvas, the game's numbers, then each part of the game
     in turn, one frame(), drawing, and the browser's loop. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/window | game/window/@name | game/window/width | game/window/height" mode="knows" />
  <xsl:template match="game/variables | game/variables/variable | variable/@name" mode="knows" />
  <xsl:template match="game/states | states/state[not(preceding-sibling::state)] | state/@name" mode="knows" />
  <xsl:template match="states/state[preceding-sibling::state]" mode="knows">more than one state</xsl:template>

  <xsl:template match="game" mode="page">
    <xsl:variable name="title">
      <xsl:call-template name="escaped"><xsl:with-param name="text" select="window/@name" /></xsl:call-template>
    </xsl:variable>
    <xsl:text>&lt;!DOCTYPE html&gt;
&lt;html lang="en"&gt;
&lt;head&gt;
&lt;meta charset="utf-8"&gt;
&lt;title&gt;</xsl:text><xsl:value-of select="$title" /><xsl:text>&lt;/title&gt;
&lt;style&gt;
  body { margin: 0; height: 100vh; display: flex; background: #222; }
  canvas { margin: auto; max-width: 100%; max-height: 100%; background: black; }
  canvas:fullscreen { width: 100%; height: 100%; object-fit: contain; }
&lt;/style&gt;
&lt;/head&gt;
&lt;body&gt;
&lt;canvas&gt;&lt;/canvas&gt;
&lt;script&gt;
'use strict';

const windowWidth = </xsl:text><xsl:apply-templates select="window/width" mode="value" /><xsl:text>;
const windowHeight = </xsl:text><xsl:apply-templates select="window/height" mode="value" /><xsl:text>;
</xsl:text>
    <xsl:if test="variables/variable">
      <xsl:text>&#10;// The game's numbers.&#10;</xsl:text>
      <xsl:for-each select="variables/variable">
        <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = </xsl:text>
        <xsl:apply-templates select="." mode="value" />
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
    <xsl:call-template name="value-functions" />
    <xsl:call-template name="objects" />
    <xsl:call-template name="verbs" />
    <xsl:call-template name="rules" />
    <xsl:call-template name="actions" />
    <xsl:call-template name="keys" />
    <xsl:call-template name="moving" />
    <xsl:text>
// One frame: the keys held, then everything moves and meets.
function frame(seconds) {
</xsl:text>
    <xsl:if test="$held"><xsl:text>  steer();&#10;</xsl:text></xsl:if>
    <xsl:text>  moveAll(seconds);
}

const canvas = document.querySelector('canvas');
canvas.width = windowWidth;
canvas.height = windowHeight;
const pen = canvas.getContext('2d');

function draw() {
  pen.clearRect(0, 0, windowWidth, windowHeight);
  pen.fillStyle = 'white';
  for (const thing of things) {
    pen.fillRect(thing.x, thing.y, thing.width, thing.height);
  }
}

// The browser calls this for each picture it shows. A page left and come back
// to carries on from where it was.
let last;
function play(now) {
  if (last !== undefined) {
    frame(Math.min((now - last) / 1000, 0.1));
  }
  last = now;
  draw();
  requestAnimationFrame(play);
}
</xsl:text>
    <xsl:call-template name="starting" />
    <xsl:text>requestAnimationFrame(play);
&lt;/script&gt;
&lt;/body&gt;
&lt;/html&gt;
</xsl:text>
  </xsl:template>

  <!-- Text safe in HTML. -->
  <xsl:template name="escaped">
    <xsl:param name="text" />
    <xsl:choose>
      <xsl:when test="$text = ''" />
      <xsl:otherwise>
        <xsl:variable name="first" select="substring($text, 1, 1)" />
        <xsl:choose>
          <xsl:when test="$first = '&lt;'">&amp;lt;</xsl:when>
          <xsl:when test="$first = '&amp;'">&amp;amp;</xsl:when>
          <xsl:otherwise><xsl:value-of select="$first" /></xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="escaped"><xsl:with-param name="text" select="substring($text, 2)" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
