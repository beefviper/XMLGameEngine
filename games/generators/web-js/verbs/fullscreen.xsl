<?xml version="1.0" encoding="UTF-8"?>
<!-- fullscreen.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <fullscreen /> on a key: the canvas fills the screen, or goes back. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="input/fullscreen" mode="knows" />

  <xsl:template match="fullscreen" mode="do">fullscreen();</xsl:template>

  <xsl:template match="fullscreen" mode="function-of">
    <xsl:text>
// The game fills the screen, or goes back into the page.
function fullscreen() {
  if (document.fullscreenElement) document.exitFullscreen();
  else canvas.requestFullscreen();
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
