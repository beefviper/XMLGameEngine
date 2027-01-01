<?xml version="1.0" encoding="UTF-8"?>
<!-- stop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <stop />: a thing stands still until something sends it on. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/stop | hears/stop | timer/stop | condition/stop | then/stop | collision/stop | otherwise/stop" mode="knows">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]" />
    <xsl:variable name="kinds-of" select="$movable[ancestor-or-self::*[generate-id() = generate-id($its)]]" />
    <xsl:variable name="moved" select="$kinds-of/ancestor-or-self::*/actions/action[@name = $inputs/trigger/@action]" />
    <xsl:choose>
      <xsl:when test="not(ancestor::objects)">of nothing that is there</xsl:when>
      <xsl:when test="$its//maze" />
      <xsl:when test="$kinds-of/ancestor-or-self::*[pull]">of what something pulls</xsl:when>
      <xsl:when test="$moved[thrust or turn or move] and (not($staged) or $its[not(self::object)] or $held[@object = $its/@name][preceding-sibling::trigger or following-sibling::trigger])">of several that keys move</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- Those that held keys move, but not after a stop: until one of the keys is
       pressed again, or any is let go. -->
  <xsl:variable name="stood" select="$objects[actions/action[move or thrust or turn]/@name = $inputs/trigger/@action][.//stop]" />

  <xsl:template match="stop" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('stop(', $it, ');')" />
    <xsl:for-each select="ancestor::object[count(. | $stood) = count($stood)]"><xsl:text> stand(</xsl:text><xsl:apply-templates select="." mode="keys-name" /><xsl:text>);</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template match="object" mode="keys-name">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($it, ' keys')" /></xsl:call-template>
  </xsl:template>

  <xsl:template name="standing">
    <xsl:if test="$stood">
      <xsl:text>
// Keys that are down but move nothing, since a stop, until any key is let go.
const standing = new Set();
</xsl:text>
      <xsl:for-each select="$stood"><xsl:text>const </xsl:text><xsl:apply-templates select="." mode="keys-name" /><xsl:text> = [</xsl:text><xsl:apply-templates select="." mode="steering-keys"><xsl:with-param name="among" select="$held | $driven" /></xsl:apply-templates><xsl:text>];&#10;</xsl:text></xsl:for-each>
      <xsl:text>
function stand(keys) {
  for (const key of keys) {
    if (held.delete(key)) standing.add(key);
  }
}

function moveAgain() {
  for (const key of standing) held.add(key);
  standing.clear();
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="stop" mode="function-of">
    <xsl:variable name="walking" select="//stop/ancestor::*[self::object or self::group][1][.//maze]" />
    <xsl:variable name="who"><xsl:choose><xsl:when test="$walking">walker</xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:value-of select="concat('&#10;// A ', $who, ' stands still.&#10;function stop(', $who, ') {&#10;')" />
    <xsl:if test="$walking"><xsl:text>  walker.walk = undefined;&#10;</xsl:text></xsl:if>
    <xsl:value-of select="concat('  ', $who, '.velocityX = 0;&#10;  ', $who, '.velocityY = 0;&#10;')" />
    <xsl:if test="$followers//stop or $followers/ancestor::group/*[self::timers or self::actions or self::collisions]//stop"><xsl:value-of select="concat('  ', $who, '.onPath = undefined;&#10;')" /></xsl:if>
    <xsl:if test="$accelerating and not($walking)"><xsl:text>  thing.accelerationX = 0;
  thing.accelerationY = 0;
</xsl:text></xsl:if>
    <xsl:if test="$halted"><xsl:text>  thing.stopped = true;
</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
