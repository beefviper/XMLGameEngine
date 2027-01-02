<?xml version="1.0" encoding="UTF-8"?>
<!-- light.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <light> and <dark>. Once a frame, after everything has moved, what is dark is
     lit or not; drawing asks it. A light can have things it does not shine
     through: its shade. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/light | group/light | light/past" mode="knows" />
  <xsl:template match="light/past/@class" mode="knows"><xsl:if test="$kinds[ancestor-or-self::*[@class][1]/@class = current()][sprite/circle or sprite/text or sprite/bitmap and ancestor-or-self::*[collisions/type][1]/collisions/type = 'pixel']">that are no rectangles</xsl:if></xsl:template>
  <xsl:template match="object/dark[. = 'unlit' or . = 'unseen'] | group/dark[. = 'unlit' or . = 'unseen']" mode="knows" />

  <xsl:template match="objects[//dark]//variables/variable[@name = 'light' or @name = 'dark' or @name = 'lit' or @name = 'shade']" mode="knows" priority="4">named as a field of its own</xsl:template>

  <xsl:variable name="dark" select="$kinds[dark]" />
  <xsl:variable name="shaded" select="$kinds/light/past" />

  <xsl:template match="object | group" mode="light-fields">
    <xsl:param name="indent" />
    <xsl:if test="light">
      <xsl:value-of select="concat($indent, 'light: ')" /><xsl:apply-templates select="light" mode="lead-value" /><xsl:text>,&#10;</xsl:text>
      <xsl:if test="light/past">
        <xsl:value-of select="concat($indent, 'shade: () =&gt; ')" />
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/light/past/@class]" /></xsl:call-template>
        <xsl:text>,&#10;</xsl:text>
        <xsl:for-each select="light"><xsl:call-template name="seeing-fields"><xsl:with-param name="how" select="'shines'" /><xsl:with-param name="side" select="'shineTile'" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:for-each>
      </xsl:if>
      <xsl:apply-templates select="light" mode="glow-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    </xsl:if>
    <xsl:for-each select="opacity"><xsl:value-of select="concat($indent, 'opacity: ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
    <xsl:apply-templates select="." mode="bar-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="page-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="word-held"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="stream" mode="fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:if test="dark"><xsl:value-of select="concat($indent, &quot;dark: '&quot;, dark, &quot;',&#10;&quot;, $indent, 'lit: false,&#10;')" /></xsl:if>
  </xsl:template>
  <!-- As it starts, a light is as bright as it was, and nobody has seen what is unseen. -->
  <xsl:template match="object | member | group" mode="light-back">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:variable name="kind" select="self::object | self::group | self::member/parent::group" />
    <xsl:if test="//@variable = concat(@name, '.light') and light"><xsl:value-of select="concat($indent, $it, '.light = ')" /><xsl:apply-templates select="light" mode="lead-value" /><xsl:text>;&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$kind/opacity"><xsl:value-of select="concat($indent, $it, '.opacity = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="$kind/stream"><xsl:value-of select="concat($indent, $it, '.stream = ')" /><xsl:apply-templates select="." mode="lead-value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    <xsl:apply-templates select="." mode="page-back"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="$kind" mode="word-back"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:if test="$kind/dark = 'unseen'"><xsl:value-of select="concat($indent, $it, '.lit = false;&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template name="lighting">
    <xsl:call-template name="beam-test" />
    <xsl:if test="$dark">
      <xsl:text>
// What is dark is drawn only where there is light</xsl:text><xsl:if test="$dark/dark = 'unseen'">; what is unseen, from the first
// time it is lit</xsl:if><xsl:text>.
function lightAll() {
  const there = </xsl:text><xsl:if test="$staged">current().</xsl:if><xsl:text>things</xsl:text><xsl:value-of select="$flat" /><xsl:if test="$hides">.filter(thing =&gt; thing.visible)</xsl:if><xsl:text>;
  const lights = there.filter(thing =&gt; thing.light &gt; 0);
</xsl:text><xsl:if test="$tiles-looking[self::light]"><xsl:text>  for (const light of lights) {
    light.outlook = light.shines === 'tiles' || light.shines === 'shadows' ? outlookOf(light, light.shade(), light.shines, light.shineTile, light.light) : undefined;
  }
</xsl:text></xsl:if><xsl:text>  for (const thing of there) {
    </xsl:text>
      <xsl:choose>
        <xsl:when test="$dark/dark = 'unseen' and $dark/dark = 'unlit'">if (thing.dark === 'unlit' || thing.dark &amp;&amp; !thing.lit)</xsl:when>
        <xsl:when test="$dark/dark = 'unseen'">if (thing.dark &amp;&amp; !thing.lit)</xsl:when>
        <xsl:otherwise>if (thing.dark)</xsl:otherwise>
      </xsl:choose>
      <xsl:text> thing.lit = lights.some(light =&gt; shinesOn(light, thing));
  }
}

// Whether the nearest part of a thing is within the reach of a light</xsl:text><xsl:if test="$shaded">, with
// nothing of its shade between them</xsl:if><xsl:text>.
function shinesOn(light, thing) {
  const x = light.x + light.width / 2;
  const y = light.y + light.height / 2;
  const nearX = Math.max(thing.x, Math.min(x, thing.x + thing.width));
  const nearY = Math.max(thing.y, Math.min(y, thing.y + thing.height));
</xsl:text><xsl:if test="$kinds/light/angle"><xsl:text>  if (!isInBeam(light, nearX - x, nearY - y)) return false;
</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$shaded"><xsl:text>  if (Math.hypot(nearX - x, nearY - y) &gt; light.light) return false;
</xsl:text><xsl:if test="$kinds[light][not(light/past)]"><xsl:text>  if (!light.shade) return true;
</xsl:text></xsl:if><xsl:text>  // a pixel further in, so that what it only touches is not in the way
  const inX = thing.x + thing.width / 2 - nearX;
  const inY = thing.y + thing.height / 2 - nearY;
  const far = Math.max(1, Math.hypot(inX, inY));
  const across = nearX + inX / far - x;
  const down = nearY + inY / far - y;
</xsl:text><xsl:if test="$tiles-looking[self::light]"><xsl:text>  if (light.outlook) return isTileClear(light.outlook, tileOf(light.outlook, x + across, y + down));
</xsl:text></xsl:if><xsl:if test="$by-steps[self::light]"><xsl:text>  if (light.shines === 'steps') return isClearByJumps(x, y, across, down, light.shade().filter(wall =&gt; </xsl:text><xsl:if test="$hides">wall.visible &amp;&amp; </xsl:if><xsl:text>wall !== thing &amp;&amp; wall !== light));
</xsl:text></xsl:if><xsl:text>  return !light.shade().some(wall =&gt; </xsl:text><xsl:if test="$hides">wall.visible &amp;&amp; </xsl:if><xsl:text>wall !== thing &amp;&amp; isAcross(wall, x, y, across, down));
}
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  return Math.hypot(nearX - x, nearY - y) &lt;= light.light;
}
</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
