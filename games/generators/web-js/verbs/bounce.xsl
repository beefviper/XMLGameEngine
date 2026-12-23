<?xml version="1.0" encoding="UTF-8"?>
<!-- bounce.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <bounce /> at a side of the window or of another thing: back off it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/bounce" mode="knows" />

  <xsl:template match="bounce" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('bounce(', $it, ', side')" /><xsl:apply-templates select="." mode="share" />);</xsl:template>
  <xsl:template match="bounce" mode="share"><xsl:if test="node()">, <xsl:apply-templates select="." mode="value" /></xsl:if></xsl:template>
  <xsl:variable name="bounce-shares" select="boolean(//bounce[node()])" />
  <!-- where round things or pictures meet, by the way apart and not by the side -->
  <xsl:template match="collision[not(@edge)]/bounce" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:choose>
      <xsl:when test="$slanted"><xsl:value-of select="concat('bounceOff(', $it, ', other, side')" /><xsl:apply-templates select="." mode="share" />);</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('bounce(', $it, ', side')" /><xsl:apply-templates select="." mode="share" />);</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="bounce" mode="function-of">
    <xsl:if test="$slanted and //collision[not(@edge)]/bounce">
      <xsl:text>
// Off what it met as light off a mirror, unless it is already on its way</xsl:text><xsl:call-template name="share-kept" /><xsl:text>.
function bounceOff(thing, other, side</xsl:text><xsl:if test="$bounce-shares">, share = 1</xsl:if><xsl:text>) {
  const way = </xsl:text><xsl:value-of select="$way-off" /><xsl:text>(thing, other, side);
  const speed = thing.velocityX * way.x + thing.velocityY * way.y;
  if (speed &gt;= 0) return;
</xsl:text>
      <xsl:if test="$rubbed"><xsl:text>  const before = { x: thing.velocityX, y: thing.velocityY };&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$settling">
          <xsl:text>  // what is pulled settles rather than bounce for ever
  const settles = </xsl:text><xsl:if test="$bounce-shares">share &lt;= 1 &amp;&amp; </xsl:if><xsl:text>-speed &lt; settlingSpeed(thing, way);
  const lost = settles ? speed : </xsl:text><xsl:value-of select="$twice" /><xsl:text> * speed;
  thing.velocityX -= lost * way.x;
  thing.velocityY -= lost * way.y;
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:text>  thing.velocityX -= </xsl:text><xsl:value-of select="$twice" /><xsl:text> * speed * way.x;
  thing.velocityY -= </xsl:text><xsl:value-of select="$twice" /><xsl:text> * speed * way.y;
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$rubbed"><xsl:text>  rub(thing, other, way, before);&#10;</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
    <xsl:if test="not($slanted) or //collision[@edge]/bounce"><xsl:call-template name="bounce-side" /></xsl:if>
  </xsl:template>

  <xsl:variable name="twice"><xsl:choose><xsl:when test="$bounce-shares">(1 + share)</xsl:when><xsl:otherwise>2</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:template name="share-kept"><xsl:if test="$bounce-shares"><xsl:text>.
// Of the speed it came at it keeps a share</xsl:text></xsl:if></xsl:template>

  <xsl:template name="bounce-side">
    <xsl:text>
</xsl:text>
    <xsl:choose>
      <xsl:when test="not($slanted) and //collision[not(@edge)]/bounce">// Back off what it met with that side of it<xsl:choose><xsl:when test="$bounce-shares">, with a share of its speed</xsl:when><xsl:otherwise>, at the same speed</xsl:otherwise></xsl:choose>.</xsl:when>
      <xsl:otherwise>// Back off a side of the window <xsl:choose><xsl:when test="$bounce-shares">with a share of its</xsl:when><xsl:otherwise>at the same</xsl:otherwise></xsl:choose> speed.</xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="kept"><xsl:if test="$bounce-shares"> * share</xsl:if></xsl:variable>
    <xsl:text>
function bounce(thing, side</xsl:text><xsl:if test="$bounce-shares">, share = 1</xsl:if><xsl:text>) {
  if (side === 'left') thing.velocityX = Math.abs(thing.velocityX)</xsl:text><xsl:value-of select="$kept" /><xsl:text>;
  if (side === 'right') thing.velocityX = -Math.abs(thing.velocityX)</xsl:text><xsl:value-of select="$kept" /><xsl:text>;
  if (side === 'top') thing.velocityY = Math.abs(thing.velocityY)</xsl:text><xsl:value-of select="$kept" /><xsl:text>;
  if (side === 'bottom') thing.velocityY = -Math.abs(thing.velocityY)</xsl:text><xsl:value-of select="$kept" /><xsl:text>;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
