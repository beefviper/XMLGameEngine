<?xml version="1.0" encoding="UTF-8"?>
<!-- live.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Numbers written update="live": worked out again each frame, after everything has
     moved, from what they read. In the record of a thing, one function for all of
     its own: follow(beam) { beam.x = player.x + 18; } -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="@update[. = 'once']" mode="knows" />
  <xsl:template match="object/position/*/@update | group[@copies or @many]/position/*/@update | object/variables/variable/@update | group[member]/variables/variable/@update | group[member]/heading/@update | member/position/*/@update | member/variables/variable/@update | group[@copies]/variables/variable/@update | object/heading/@update" mode="knows">
    <xsl:if test=". != 'live' and . != 'once'"><xsl:value-of select="." /></xsl:if>
    <xsl:if test="ancestor::map">of a map's</xsl:if>
  </xsl:template>

  <xsl:variable name="live" select="($kinds | $kinds/member)/position/*[@update = 'live'] | $kinds/member/variables/variable[@update = 'live'] | $kinds[sprite or self::group]/variables/variable[@update = 'live'] | $kinds/heading[@update = 'live'] | $kinds/shadow | $hand-kinds" />

  <xsl:template match="object | group" mode="follow">
    <xsl:param name="indent" />
    <xsl:param name="it" />
    <xsl:param name="member" select="/.." />
    <!-- all of a group's, then what is one member's own -->
    <xsl:variable name="numbers" select="(position/*[not(name() = $member/position/*[name()])] | heading | variables/variable[not(@name = $member/variables/variable/@name)] | $member/position/* | $member/variables/variable)[@update = 'live']" />
    <xsl:if test="$numbers or shadow">
      <xsl:value-of select="concat($indent, 'follow(', $it, ') {&#10;')" />
      <xsl:for-each select="$numbers">
        <xsl:value-of select="concat($indent, '  ', $it, '.')" />
        <xsl:choose>
          <xsl:when test="self::variable"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:value-of select="name()" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="ancestor::*[self::object or self::group][1]" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="shadow">
        <xsl:variable name="of"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="called" /></xsl:variable>
        <xsl:value-of select="concat($indent, '  ', $it, '.x = ', $of, '.x + ', $of, '.width / 2 - ', $it, '.width / 2;&#10;')" />
        <xsl:value-of select="concat($indent, '  ', $it, '.y = ', $of, '.y + ', $of, '.height / 2 - ', $it, '.height / 2;&#10;')" />
        <xsl:if test="$hides"><xsl:value-of select="concat($indent, '  ', $it, '.visible = ', $of, '.visible;&#10;')" /></xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat($indent, '},&#10;')" />
    </xsl:if>
  </xsl:template>

  <xsl:template name="follow-all">
    <xsl:if test="$live">
      <xsl:text>
// What goes by the numbers of others is where they say.
function followAll() {
  for (const thing of </xsl:text><xsl:if test="$staged">current().</xsl:if><xsl:text>things</xsl:text><xsl:value-of select="$flat" /><xsl:text>) thing.follow?.(thing);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
