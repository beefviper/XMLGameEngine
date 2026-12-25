<?xml version="1.0" encoding="UTF-8"?>
<!-- reveal.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <reveal>: the first of some that are out of play, or so many of them, back in
     it, from where each starts (objects.xsl has the function of each). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/reveal | action/reveal | timer/reveal | condition/reveal | input/reveal | then/reveal | otherwise/reveal" mode="knows" />
  <xsl:template match="reveal/@object" mode="knows">
    <xsl:variable name="named" select="($kinds | $families | $objects)[@name = current()]" />
    <xsl:variable name="one-of" select="$kinds/self::group[@name = substring-before(current(), '.')][member[position() = substring-after(current(), '.')] or @many &gt;= substring-after(current(), '.')]" />
    <xsl:choose>
      <xsl:when test="$one-of" />
      <xsl:when test="not($named)">that is not there</xsl:when>
      <xsl:when test="$named[ancestor-or-self::group/@copies or parent::map]">that is made while the game runs, or of a map</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="reveal" mode="do">
    <xsl:text>reveal(</xsl:text>
    <!-- beetles.2 -->
    <xsl:variable name="one-of" select="$kinds/self::group[@name = substring-before(current()/@object, '.')]/member[position() = substring-after(current()/@object, '.')]" />
    <xsl:variable name="many" select="$kinds/self::group[@many][@name = substring-before(current()/@object, '.')]" />
    <xsl:if test="$many">[<xsl:apply-templates select="$many" mode="called" /><xsl:value-of select="concat('[', substring-after(@object, '.') - 1, ']]')" /></xsl:if>
    <xsl:if test="$one-of">[<xsl:apply-templates select="$one-of" mode="called" />]</xsl:if>
    <xsl:if test="not($one-of or $many)"><xsl:call-template name="list-of"><xsl:with-param name="matched" select="($kinds | $objects/self::member | $families//*[self::group or self::object][not(group or object)])[ancestor-or-self::*[@name = current()/@object]][not(self::member and parent::*[ancestor-or-self::*/@name = current()/@object])]" /></xsl:call-template></xsl:if>
    <xsl:if test="normalize-space(.) != ''"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="reveal" mode="function-of">
    <xsl:text>
// Puts the first of some things that is out of play back in it, where it starts</xsl:text>
    <xsl:if test="//reveal[normalize-space(.) != '']">;
// or so many of them</xsl:if>
    <xsl:text>.
function reveal(things</xsl:text><xsl:if test="//reveal[normalize-space(.) != '']">, count = 1</xsl:if><xsl:text>) {
  for (const thing of things.filter(one => !one.visible).slice(0, </xsl:text>
    <xsl:choose><xsl:when test="//reveal[normalize-space(.) != '']">count</xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose>
    <xsl:text>)) {
    thing.reset(thing);
</xsl:text>
    <xsl:if test="$timed"><xsl:text>    startTimers(thing);&#10;</xsl:text></xsl:if>
    <xsl:if test="$animations"><xsl:text>    </xsl:text><xsl:if test="$marching">if ('waited' in thing) startMarching(thing);
    else </xsl:if><xsl:text>if ('shown' in thing) thing.shown = 0;&#10;</xsl:text></xsl:if>
    <xsl:text>    thing.visible = true;
  }
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
