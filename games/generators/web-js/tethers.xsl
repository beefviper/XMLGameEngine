<?xml version="1.0" encoding="UTF-8"?>
<!-- tethers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <tether>: a line between the middles of two things, there while both are. An end
     may be one of the copies of a thing by its number (flare.1): then each copy has
     the lowest number that no other has as it is made. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="sprite/tether | tether/thickness | tether/color" mode="knows" />
  <xsl:template match="tether/@from | tether/@to" mode="knows">
    <xsl:variable name="copy" select="$copied[@name = substring-before(current(), '.')][not(parent::group)]" />
    <xsl:if test="not($objects[@name = current()]) and not($copy and string(number(substring-after(., '.'))) != 'NaN')">of something it cannot find</xsl:if>
  </xsl:template>
  <xsl:template match="sprite[tether][../sprite[2] or parent::member or parent::group]" mode="knows" priority="4">with a line, of a thing with more than that</xsl:template>
  <xsl:template match="object[sprite/tether]/*[not(self::sprite or self::position)]" mode="knows" priority="5">of a line between two things</xsl:template>

  <xsl:variable name="tethers" select="//objects//sprite/tether" />
  <!-- the copies that one is named of by its number -->
  <xsl:key name="numbered" match="tether/@from | tether/@to" use="substring-before(., '.')" />
  <xsl:variable name="numbered" select="$copied[key('numbered', @name)]" />

  <xsl:template match="object[sprite/tether]" mode="fields" priority="3">
    <xsl:if test="$hides"><xsl:text>  visible: true,&#10;</xsl:text></xsl:if>
    <xsl:text>  ends: () =&gt; [</xsl:text>
    <xsl:apply-templates select="sprite/tether/@from" mode="end" /><xsl:text>, </xsl:text><xsl:apply-templates select="sprite/tether/@to" mode="end" />
    <xsl:text>],&#10;  thickness: </xsl:text>
    <xsl:choose><xsl:when test="sprite/tether/thickness"><xsl:apply-templates select="sprite/tether/thickness" mode="value" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose>
    <xsl:text>,&#10;  color: </xsl:text><xsl:apply-templates select="sprite/tether/color" mode="color" /><xsl:if test="not(sprite/tether/color)">'white'</xsl:if>
    <xsl:text>,&#10;</xsl:text>
  </xsl:template>

  <!-- tower, or the flare of that number -->
  <xsl:template match="@*" mode="end">
    <xsl:choose>
      <xsl:when test="$objects[@name = current()]"><xsl:apply-templates select="$objects[@name = current()]" mode="called" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$copied[@name = substring-before(current(), '.')]" mode="called" /><xsl:value-of select="concat('.find(({ number }) =&gt; number === ', number(substring-after(., '.')), ')')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="lines">
    <xsl:if test="$tethers">
      <xsl:text>
// A line between the middles of two things, while both are there.
function drawLine([from, to], thickness, color) {
  if (!from</xsl:text><xsl:if test="$hides">?.visible</xsl:if> || !to<xsl:if test="$hides">?.visible</xsl:if><xsl:text>) return;
  pen.strokeStyle = color;
  pen.lineWidth = thickness;
  pen.beginPath();
  pen.moveTo(from.x + from.width / 2, from.y + from.height / 2);
  pen.lineTo(to.x + to.width / 2, to.y + to.height / 2);
  pen.stroke();
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="numbering">
    <xsl:if test="$numbered">
      <xsl:text>
// The lowest number that none in a list has.
function freeNumber(list) {
  let number = 1;
  while (list.some(thing =&gt; thing.number === number)) ++number;
  return number;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
