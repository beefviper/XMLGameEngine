<?xml version="1.0" encoding="UTF-8"?>
<!-- grip.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <grip>: a thing turned some way goes where it points, more or less. A <surface> is
     ground with a drag and a grip of its own, for what is over it. One turned no way
     slides into a walk and out of one. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="gripping" select="$kinds[grip][heading]" />
  <xsl:variable name="sliding" select="$kinds[grip][not(heading)]" />
  <xsl:variable name="grounds" select="$kinds[surface[drag or grip]]" />

  <xsl:template match="object/grip | group/grip" mode="knows"><xsl:if test="not(../heading) and count(.. | $footed) != count($footed)">of what is turned no way and does not jump</xsl:if><xsl:if test="$sliding and $grounds">where there is ground of another grip</xsl:if></xsl:template>
  <xsl:template match="object/surface | group/surface | surface/drag | surface/grip" mode="knows" />
  <xsl:template match="surface[drag or grip]" mode="knows" priority="1"><xsl:if test="not(drag and grip)">that leaves one as it is</xsl:if></xsl:template>

  <!-- ground: { drag: 0.14, grip: 0.032 } -->
  <xsl:template match="object | group" mode="ground-fields">
    <xsl:param name="indent" />
    <xsl:for-each select="surface[$gripping][drag]">
      <xsl:value-of select="concat($indent, 'ground: { drag: ')" /><xsl:apply-templates select="drag" mode="value" /><xsl:text>, grip: </xsl:text><xsl:apply-templates select="grip" mode="value" /><xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="gripping">
    <xsl:if test="$sliding"><xsl:text>
// What slides nears the speed its keys ask for, half of the way every `grip` seconds.
// In a jump it goes on as it was.
function slideAll(seconds) {
  for (const thing of </xsl:text><xsl:if test="$staged">current().</xsl:if><xsl:text>things</xsl:text><xsl:value-of select="$flat" /><xsl:text>) {
    if (!thing.grip || thing.jumping</xsl:text><xsl:if test="$gripping"> || 'heading' in thing</xsl:if><xsl:if test="$hides"> || !thing.visible</xsl:if><xsl:text>) continue;
    const { wantedX } = thing;
    thing.velocityX = wantedX + (thing.velocityX - wantedX) * 0.5 ** (seconds / thing.grip);
    if (Math.abs(thing.velocityX - wantedX) &lt; 3) thing.velocityX = wantedX;
  }
}
</xsl:text></xsl:if>
    <xsl:if test="$gripping">
      <xsl:if test="$grounds">
        <xsl:text>
// What each that grips is over: the last of the grounds that its middle is on, or none,
// and its own drag and grip count.
function findGround() {
  const grounds = </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$grounds" /></xsl:call-template><xsl:text>;
  for (const thing of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$gripping" /></xsl:call-template><xsl:text>) {
    const x = thing.x + thing.width / 2;
    const y = thing.y + thing.height / 2;
    const under = grounds.findLast(other =&gt; </xsl:text><xsl:if test="$hides">other.visible &amp;&amp; </xsl:if><xsl:text>x &gt;= other.x &amp;&amp; x &lt; other.x + other.width
      &amp;&amp; y &gt;= other.y &amp;&amp; y &lt; other.y + other.height);
    thing.under = under?.ground ?? thing;
  }
}
</xsl:text>
      </xsl:if>
      <xsl:text>
// What grips goes the way it is turned: half of what it slides across that way is gone
// every `grip` seconds.
function gripAll(seconds) {
  for (const thing of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$gripping" /></xsl:call-template><xsl:text>) {
    const { heading, velocityX, velocityY } = thing;
    const lost = 1 - 0.5 ** (seconds / thing.</xsl:text><xsl:if test="$grounds">under.</xsl:if><xsl:text>grip);
    const slide = velocityX * cosine(heading) + velocityY * sine(heading);
    thing.velocityX -= slide * cosine(heading) * lost;
    thing.velocityY -= slide * sine(heading) * lost;
  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
