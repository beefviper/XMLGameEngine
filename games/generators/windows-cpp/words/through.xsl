<?xml version="1.0" encoding="UTF-8"?>
<!-- through.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- <knock> against a thing with no mass goes through it, to what rests on the other
     side, which runs its rules with through="floor". prepare.xsl calls the one a
     <knock-through> and the others <felt>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="felts" select="$kinds/collisions/felt" />
  <xsl:variable name="knocks-through" select="$kinds//knock-through" />

  <xsl:template match="collision/knock-through | collisions/felt | felt/@class | felt/@through | felt/collision" mode="knows" />
  <xsl:template match="collisions/felt" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test=".//*[@who = 'other']">of whichever knocked</xsl:when>
      <xsl:when test="ancestor::map or ../../group">of things of a map, or of several groups</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="knock-through" mode="knows" priority="1"><xsl:if test="not($felts[@through = current()/ancestor::collision[@class][1]/@class])">that nothing feels</xsl:if></xsl:template>

  <!-- knockThroughFloor(tam, other, side, 0); -->
  <xsl:template match="knock-through" mode="statement">
    <xsl:param name="thing" />
    <xsl:text>knockThrough</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="ancestor::collision[@class][1]/@class" /></xsl:call-template>
    <xsl:value-of select="concat('(', $thing, ', other, side')" />
    <xsl:text>, </xsl:text><xsl:choose><xsl:when test="node()"><xsl:apply-templates select="." mode="value" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:key name="through" match="felt" use="@through" />
  <xsl:template name="felt-name">
    <xsl:variable name="felt" select="." />
    <xsl:for-each select="../.."><xsl:call-template name="rule-name"><xsl:with-param name="what">
      <xsl:text>Feels</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="$felt/@class" /></xsl:call-template>
    </xsl:with-param></xsl:call-template></xsl:for-each>
  </xsl:template>
  <xsl:template name="through-names">
    <xsl:for-each select="$felts">
      <xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="felt-name" /><xsl:text>(</xsl:text>
      <xsl:for-each select="../../self::group"><xsl:apply-templates select="." mode="type" />&amp; <xsl:apply-templates select="." mode="one" /></xsl:for-each><xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$felts[generate-id() = generate-id(key('through', @through)[1])]">
      <xsl:text>&#9;&#9;void knockThrough</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@through" /></xsl:call-template><xsl:text>(const Thing&amp; thing, const Thing&amp; other, Side side, float bounciness);&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="through-functions">
    <xsl:for-each select="$felts">
      <xsl:variable name="one"><xsl:apply-templates select="../.." mode="one" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// A ', @class, ' hit the ', @through, ' it stands on.&#10;&#9;void Game::')" /><xsl:call-template name="felt-name" /><xsl:text>(</xsl:text>
      <xsl:for-each select="../../self::group"><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one)" /></xsl:for-each><xsl:text>)&#10;&#9;{&#10;</xsl:text>
      <xsl:if test=".//collision/@sprite and .//become[not(@object)]"><xsl:value-of select="concat('&#9;&#9;const auto look = ', $one, '.look; // as it was felt&#10;')" /></xsl:if>
      <xsl:call-template name="lines"><xsl:with-param name="commands" select="*" /><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$felts[generate-id() = generate-id(key('through', @through)[1])]">
      <xsl:variable name="through" select="@through" />
      <xsl:value-of select="concat('&#10;&#9;// What rests on the other side of the ', $through, ' feels it.&#10;&#9;void Game::knockThrough')" /><xsl:call-template name="capital"><xsl:with-param name="name" select="$through" /></xsl:call-template><xsl:text>(const Thing&amp; thing, const Thing&amp; other, Side side, float bounciness)&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select="$kinds[mass][not(parent::map)]">
        <xsl:variable name="it"><xsl:apply-templates select="." mode="it" /></xsl:variable>
        <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
        <xsl:variable name="knocked" select="concat('knockedThrough(', $it, ', thing, other, side, bounciness)')" />
        <xsl:value-of select="$loop" /><xsl:if test="$loop != ''">&#9;&#9;{&#10;&#9;</xsl:if><xsl:text>&#9;&#9;</xsl:text>
        <xsl:choose>
          <xsl:when test="collisions/felt[@through = $through]">
            <xsl:value-of select="concat('if (', $knocked, ') { ')" />
            <xsl:for-each select="collisions/felt[@through = $through]"><xsl:call-template name="felt-name" /><xsl:value-of select="concat('(', substring($it, 1, string-length($it) * boolean(../../self::group)), '); ')" /></xsl:for-each><xsl:text>}&#10;</xsl:text>
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($knocked, ';&#10;')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="$loop != ''">&#9;&#9;}&#10;</xsl:if>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="through-verb">
    <xsl:if test="$knocks-through">
// What rests on the far side of a thing that another just hit is knocked by that
// one, as if it were as heavy as can be. False when it does not rest there.
inline bool knockedThrough(Thing&amp; thing, const Thing&amp; knocker, const Thing&amp; between, Side side, float bounciness)
{
<xsl:if test="$dying">	if (!thing.visible) { return false; } // out of the game
</xsl:if><xsl:if test="$rooms">	if (!thing.here) { return false; }
</xsl:if>	const sf::Vector2f end = thing.position + thing.size;
	const sf::Vector2f far = between.position + between.size;
	const bool over = thing.position.x &lt; far.x &amp;&amp; between.position.x &lt; end.x;
	const bool beside = thing.position.y &lt; far.y &amp;&amp; between.position.y &lt; end.y;
	sf::Vector2f way;
	float gap = 0;
	switch (side)
	{
	case Side::Top: way = { 0, -1 }; gap = over ? between.position.y - end.y : 2; break;
	case Side::Bottom: way = { 0, 1 }; gap = over ? thing.position.y - far.y : 2; break;
	case Side::Left: way = { -1, 0 }; gap = beside ? between.position.x - end.x : 2; break;
	case Side::Right: way = { 1, 0 }; gap = beside ? thing.position.x - far.x : 2; break;
	}
	const sf::Vector2f speed = knocker.velocity - thing.velocity;
	const float closing = speed.x * way.x + speed.y * way.y;
	if (std::abs(gap) > 1 || closing &lt;= 0) { return false; }
	thing.velocity += way * ((1 + bounciness) * closing);
	return true;
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
