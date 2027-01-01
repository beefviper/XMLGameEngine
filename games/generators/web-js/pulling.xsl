<?xml version="1.0" encoding="UTF-8"?>
<!-- pulling.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What the place of another thing does to one, each frame: <pull> is a push towards
     the middle of the nearest of some, <seek> turns the way it goes towards it. A
     thing has a function that says so (shipDrawn). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="pulled" select="$movable[ancestor-or-self::*[pull]]" />
  <!-- some are looked at again after the move, and some are not -->
  <xsl:variable name="pulls-differ" select="$pulled-twice and $ways-to-pull[@class][(@method = 'verlet') != ($usual-pull = 'verlet')]" />
  <xsl:variable name="seeking" select="$movable[ancestor-or-self::*[seek]]" />
  <xsl:variable name="pullers" select="//objects//*[self::object or self::group][pull or seek][.//sprite or ancestor::*/sprite]" />

  <xsl:template match="object/pull | group/pull | object/seek | group/seek" mode="knows">
    <xsl:choose>
      <xsl:when test="../ancestor::group[pull or seek]">besides that of its group</xsl:when>
      <xsl:when test="ancestor::map">of a tile</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="pull/@object | seek/@object" mode="knows">
    <xsl:if test="not($kinds[ancestor-or-self::*[self::object or self::group]/@name = current()] | $objects[self::member][@name = current()])">what is not there</xsl:if>
  </xsl:template>

  <xsl:template match="object | group" mode="pull-fields">
    <xsl:param name="indent" />
    <xsl:for-each select="ancestor-or-self::*[pull or seek][1]">
      <xsl:value-of select="concat($indent, 'drawnTo: ')" /><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'drawn'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="drawn-list">
    <xsl:choose>
      <xsl:when test="$gathered">current().movers</xsl:when>
      <xsl:when test="$staged and $some-still">current().moving ?? current().things</xsl:when>
      <xsl:when test="$staged">current().things</xsl:when>
      <xsl:when test="$some-still">moving</xsl:when>
      <xsl:otherwise>things</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="pulling">
    <xsl:if test="$pulled | $seeking">
      <xsl:for-each select="$pullers">
        <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
        <xsl:variable name="driven-too" select="ancestor-or-self::*/actions/action[count(. | $driving) = count($driving)]/thrust" />
        <xsl:text>&#10;// Each frame: what it is drawn to.&#10;function </xsl:text>
        <xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'drawn'" /></xsl:apply-templates>
        <xsl:value-of select="concat('(', $one, substring(', seconds', 1, 9 * boolean(seek)), ') {&#10;')" />
        <xsl:if test="pull and not($driven-too)">
          <xsl:variable name="pushed" select="($movable[ancestor-or-self::*[generate-id() = generate-id(current())]])[1]" />
          <xsl:value-of select="concat('  ', $one, '.accelerationX = ')" /><xsl:apply-templates select="$pushed" mode="push"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
          <xsl:value-of select="concat(';&#10;  ', $one, '.accelerationY = ')" /><xsl:apply-templates select="$pushed" mode="push"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text>
        </xsl:if>
        <xsl:for-each select="pull | seek">
          <xsl:value-of select="concat('  ', name(), '(', $one, ', ')" />
          <xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
          <xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="wrap" select="1 * boolean(self::seek)" /></xsl:apply-templates>
          <xsl:if test="self::seek"> * seconds</xsl:if>
          <xsl:if test="self::pull and $pulls-differ">
            <xsl:variable name="way"><xsl:apply-templates select=".." mode="pull-way" /></xsl:variable>
            <xsl:if test="$way = 'verlet'">, true</xsl:if>
          </xsl:if>
          <xsl:text>);&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="$pulled">
        <xsl:text>
// Pushes a thing towards another: what it gains in speed each second.
function pull(thing, other, push</xsl:text><xsl:if test="$pulls-differ">, again</xsl:if><xsl:text>) {
  if (!other) return;
  const { x, y } = wayTo(thing, other);
  thing.accelerationX += x * push;
  thing.accelerationY += y * push;
</xsl:text>
        <xsl:if test="$pulled-twice">
          <xsl:value-of select="concat('  ', substring('if (again) ', 1, 99 * boolean($pulls-differ)), 'thing.pulledBy = { other, push, x, y };&#10;')" />
        </xsl:if>
        <xsl:text>}
</xsl:text>
      </xsl:if>
      <xsl:if test="$seeking">
        <xsl:text>
// Turns the way a thing goes towards another, by so many degrees at most</xsl:text><xsl:if test="$seeking/heading">, and it
// is turned that way</xsl:if><xsl:text>.
function seek(thing, other, most) {
  if (!other) return;
  const way = wayTo(thing, other);
  const speed = Math.hypot(thing.velocityX, thing.velocityY);
  if (speed === 0 || way.distance === 0) return;
  const now = Math.atan2(thing.velocityY, thing.velocityX);
  let turned = Math.atan2(way.y, way.x) - now;
  if (turned &gt; Math.PI) turned -= 2 * Math.PI;
  if (turned &lt; -Math.PI) turned += 2 * Math.PI;
  const angle = now + Math.max(-1, Math.min(1, most * Math.PI / 180 / Math.abs(turned) || 0)) * turned;
  thing.velocityX = speed * Math.cos(angle);
  thing.velocityY = speed * Math.sin(angle);
</xsl:text>
        <xsl:if test="$seeking/heading"><xsl:value-of select="concat('  ', substring(&quot;if ('heading' in thing) &quot;, 1, 99 * boolean($seeking[not(heading)])), 'thing.heading = headingOf(thing.velocityX, thing.velocityY);&#10;')" /></xsl:if>
        <xsl:text>}
</xsl:text>
      </xsl:if>
      <xsl:if test="not(//aim or //chase or //flock)"><xsl:call-template name="aiming" /></xsl:if>
      <xsl:text>
function drawAllTo(seconds) {
  for (const thing of </xsl:text><xsl:call-template name="drawn-list" />
      <xsl:text>) </xsl:text><xsl:if test="$hides">if (thing.visible) </xsl:if><xsl:text>thing.drawnTo?.(thing, seconds);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
