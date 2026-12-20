<?xml version="1.0" encoding="UTF-8"?>
<!-- homing.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Things that home in (Hive Breaker's guard bee) written out, as
     windows-cpp-shape's homing.xsl does: <seek> turns a thing's way toward
     another's middle by at most so many degrees a second, its speed kept,
     before anything moves (seek()). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="seekers" select="$things[seek]" />

  <!-- covered: toward one thing, at a number of degrees a second -->
  <xsl:template match="object/seek" mode="covers" priority="2">
    <xsl:if test="@*[local-name() != 'object'] or * or not($things[@name = current()/@object]) or string(number(.)) = 'NaN' or count(.. | $things) != count($things)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;seek&gt; other than of a thing toward another, at a number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object/seek/@object" mode="covers" />

  <xsl:template name="seek-helpers">
    <xsl:if test="$seekers">
      <part>// Turns `thing`'s way toward `target`'s middle by at most `degrees` a second, its speed kept.
function seek(thing, target, degrees, elapsed) {
	const speed = Math.hypot(thing.velocity.x, thing.velocity.y);
	const x = target.position.x + target.size.x / 2 - (thing.position.x + thing.size.x / 2);
	const y = target.position.y + target.size.y / 2 - (thing.position.y + thing.size.y / 2);
	if (speed === 0 || (x === 0 &amp;&amp; y === 0)) { return; }
	const now = Math.atan2(thing.velocity.y, thing.velocity.x);
	const most = degrees * elapsed * Math.PI / 180;
	let turn = Math.atan2(y, x) - now;
	turn -= Math.round(turn / (2 * Math.PI)) * 2 * Math.PI; // the short way round
	turn = Math.max(-most, Math.min(most, turn));
	thing.velocity = { x: Math.cos(now + turn) * speed, y: Math.sin(now + turn) * speed };
}
</part>
    </xsl:if>
  </xsl:template>

  <!-- in the frame, before anything moves: each its way turned -->
  <xsl:template name="seek-lines">
    <xsl:if test="$seekers">
      <xsl:text>	// homing in
</xsl:text>
      <xsl:for-each select="$seekers">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="target-thing" select="$things[@name = current()/seek/@object]" />
        <xsl:variable name="target"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$target-thing" /></xsl:call-template></xsl:variable>
        <xsl:variable name="guards">
          <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat($named, '.inPlay &amp;&amp; ')" /></xsl:if>
          <xsl:if test="count($target-thing | $dying) = count($dying)"><xsl:value-of select="concat($target, '.inPlay &amp;&amp; ')" /></xsl:if>
        </xsl:variable>
        <xsl:variable name="call">
          <xsl:value-of select="concat('seek(', $named, ', ', $target, ', ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="seek" /><xsl:with-param name="self" select="." /></xsl:call-template>
          <xsl:text>, elapsed);</xsl:text>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="$guards != ''"><xsl:value-of select="concat('&#9;if (', substring($guards, 1, string-length($guards) - 4), ') { ', $call, ' }&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('&#9;', $call, '&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
