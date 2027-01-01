<?xml version="1.0" encoding="UTF-8"?>
<!-- rising.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- An <altitude>: a thing is as high above its place as that says, and is drawn
     there (page.xsl). It meets things where it stands on the ground. The page has
     one function that goes over all of it:

       function riseAll(seconds)

     A <shadow object> is kept under a thing as other live numbers are (live.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="aloft" select="$kinds/altitude" />

  <xsl:template name="aloft">
    <xsl:param name="part" />
    <xsl:apply-templates select="$part" mode="value" />
    <xsl:if test="not($part)">0</xsl:if>
  </xsl:template>

  <xsl:template name="rising">
    <xsl:if test="$aloft">
      <xsl:text>
// What is in the air rises, slower and slower, and falls. From the ground it
// springs up again with a share of its speed, until that is next to nothing.
function riseAll(seconds) {
  for (const thing of </xsl:text>
      <xsl:choose>
        <xsl:when test="$staged">current().things</xsl:when>
        <xsl:otherwise>things</xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="$flat" />
      <xsl:text>) {
    if (thing.altitude === undefined</xsl:text><xsl:if test="$hides"> || !thing.visible</xsl:if><xsl:text>) continue;
    thing.altitude += (thing.rise</xsl:text><xsl:choose>
        <xsl:when test="$gains-when = 'each'"> - thing.fall * seconds * shareOfGain(thing, true)</xsl:when>
        <xsl:when test="$gains-when = 'before'"> - thing.fall * seconds</xsl:when>
        <xsl:when test="$gains-when = 'after'" />
        <xsl:otherwise> - thing.fall * seconds / 2</xsl:otherwise>
      </xsl:choose><xsl:text>) * seconds;
    thing.rise -= thing.fall * seconds;
    if (thing.altitude &gt; 0) continue;
    thing.altitude = 0;
    if (thing.rise &gt;= 0) continue;
    const up = -thing.rise * thing.springs;
    thing.rise = up &gt; thing.fall * Math.max(seconds, 1 / 60) ? up : 0;
  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
