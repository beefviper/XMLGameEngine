<?xml version="1.0" encoding="UTF-8"?>
<!-- tether.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <tether from="tower" to="flare.1">: a line between the middles of two things,
     while both are in the game. flare.1 is the first of the copies of a piece:
     each has the lowest number that none of the others has. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="lines" select="$objects[sprite/tether]" />
  <xsl:key name="numbered" match="tether/@from | tether/@to" use="substring-before(., '.')" />
  <xsl:variable name="numbered" select="$copied[key('numbered', @name)]" />

  <xsl:template match="sprite/tether | tether/thickness | tether/color" mode="knows" />
  <xsl:template match="tether/@from | tether/@to" mode="knows">
    <xsl:if test="not($objects[@name = current()]) and not($copied[@name = substring-before(current(), '.')] and string(number(substring-after(., '.'))) != 'NaN')">of what is not there</xsl:if>
  </xsl:template>
  <xsl:template match="sprite[tether][../sprite[2] or parent::member or parent::group]" mode="knows" priority="4">with a line, of a thing with more than that</xsl:template>
  <xsl:template match="object[sprite/tether]/*[not(self::sprite or self::position)]" mode="knows" priority="5">of a line between two things</xsl:template>

  <xsl:template match="sprite[tether]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:value-of select="concat($indent, $thing, '.thickness = ')" />
    <xsl:choose><xsl:when test="tether/thickness"><xsl:apply-templates select="tether/thickness" mode="value" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose><xsl:text>;&#10;</xsl:text>
    <xsl:for-each select="tether/color"><xsl:value-of select="concat($indent, $thing, '.color = ')" /><xsl:apply-templates select="." mode="color" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template match="object[sprite/tether]" mode="start" priority="2" />

  <!-- &amp;tower, numbered(flares, 1) -->
  <xsl:template match="@*" mode="end">
    <xsl:choose>
      <xsl:when test="$objects[@name = current()]">&amp;<xsl:apply-templates select="$objects[@name = current()]" mode="field" /></xsl:when>
      <xsl:otherwise><xsl:text>numbered(</xsl:text><xsl:apply-templates select="$copied[@name = substring-before(current(), '.')]" mode="field" /><xsl:value-of select="concat(', ', number(substring-after(., '.')), ')')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- what is written again each frame: words that show numbers, and lines -->
  <xsl:template name="shown-again">
    <xsl:if test="$written or $written-rows">&#9;&#9;writeNumbers();&#10;</xsl:if>
    <xsl:if test="$lines">&#9;&#9;tieLines();&#10;</xsl:if>
    <xsl:call-template name="shadow-lines" />
  </xsl:template>
  <xsl:template name="line-functions">
    <xsl:if test="$lines">
      <xsl:text>&#10;&#9;// The lines from one thing to another, where the two are now.&#10;&#9;void Game::tieLines()&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select="$lines">
        <xsl:text>&#9;&#9;tie(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="sprite/tether/@from" mode="end" /><xsl:text>, </xsl:text><xsl:apply-templates select="sprite/tether/@to" mode="end" /><xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="tether" mode="verb">
// A line from the middle of one to the middle of the other, when both are in the
// game: its size is how far it goes.
inline void tie(Thing&amp; line, const Thing* from, const Thing* to)
{
	line.visible = from &amp;&amp; to &amp;&amp; from->visible &amp;&amp; to->visible;
	if (!line.visible) { return; }
	line.position = from->position + from->size / 2.0f;
	line.size = to->position + to->size / 2.0f - line.position;
}
<xsl:if test="$numbered">
// The one of them with that number; nullptr when it has left.
template &lt;typename Things&gt;
const Thing* numbered(const Things&amp; things, int number)
{
	const auto found = std::find_if(things.begin(), things.end(), [number](const Thing&amp; thing) { return thing.number == number &amp;&amp; !thing.gone; });
	return found == things.end() ? nullptr : &amp;*found;
}

// The lowest number that none of either has.
template &lt;typename Things&gt;
int freeNumber(const Things&amp; things, const Things&amp; coming)
{
	int number = 1;
	while (numbered(things, number) || numbered(coming, number)) { ++number; }
	return number;
}
</xsl:if></xsl:template>
</xsl:stylesheet>
