<?xml version="1.0" encoding="UTF-8"?>
<!-- paths.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <paths>, and <follow path="outer">: a thing goes along a path, its steps one after
     the other, and stops at the end of it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/paths | paths/path | path/@name | path/speed | path/step | step/x | step/y" mode="knows" />
  <xsl:template match="path/step" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="*[not(self::x or self::y)]">with something to do on the way</xsl:when>
      <xsl:when test=".//*[not(*)][contains(., '.') and string(number(.)) = 'NaN']">as far as something is</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="follow[@path] | follow/@path" mode="knows"><xsl:if test="ancestor-or-self::follow[@object]">by another thing</xsl:if></xsl:template>

  <xsl:variable name="followers" select="$kinds[(. | ancestor::group)/*[self::timers or self::actions or self::collisions]//follow[@path]]" />

  <xsl:template name="paths">
    <xsl:variable name="flown" select="paths/path[@name = //follow/@path]" />
    <xsl:if test="$flown">
      <xsl:text>
// The ways to go: how fast, and each step across and down.
const paths = {
</xsl:text>
      <xsl:for-each select="$flown">
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>: {&#10;    speed: </xsl:text><xsl:apply-templates select="speed" mode="value" />
        <xsl:text>,&#10;    steps: [&#10;</xsl:text>
        <xsl:for-each select="step">
          <xsl:text>      { x: </xsl:text><xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if>
          <xsl:text>, y: </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if><xsl:text> },&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>    ],&#10;  },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- followPath(cpu1, paths.outer); -->
  <xsl:template match="follow[@path]" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('followPath(', $it, ', paths.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@path" /></xsl:call-template><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="follow[@path]" mode="function-of">
    <xsl:text>
// Sets off along a path; one on its way already goes on.
function followPath(thing, path) {
  thing.onPath ??= { path, step: 0, left: { ...path.steps[0] } };
}
</xsl:text>
  </xsl:template>

  <!-- What is on a path goes so fast that this frame takes it as far as it should. -->
  <xsl:template name="along-paths">
    <xsl:if test="$followers">
      <xsl:text>
// What is on a path goes so fast that this frame takes it as far along as it
// should: past the corners it reaches, and on from there.
function goAlongPaths(seconds) {
  for (const thing of </xsl:text><xsl:call-template name="all-there" /><xsl:text>) {
    const { onPath } = thing;
    if (!onPath</xsl:text><xsl:if test="$hides"> || !thing.visible</xsl:if><xsl:text>) continue;
    const { steps, speed } = onPath.path;
    let further = speed * seconds;
    while (onPath.step &lt; steps.length - 1 &amp;&amp; Math.hypot(onPath.left.x, onPath.left.y) &lt;= further) {
      const { x, y } = onPath.left;
      thing.x += x;
      thing.y += y;
      further -= Math.hypot(x, y);
      onPath.step += 1;
      onPath.left = { ...steps[onPath.step] };
    }
    const { x, y } = onPath.left;
    const distance = Math.hypot(x, y);
    const part = distance &lt; 0.001 ? 0 : Math.min(further / distance, 1);
    thing.velocityX = x * part / seconds;
    thing.velocityY = y * part / seconds;
    if (part === 0) thing.onPath = undefined; // at its end
    else onPath.left = { x: x * (1 - part), y: y * (1 - part) };
</xsl:text>
      <xsl:if test="$followers/heading"><xsl:value-of select="concat('    if (part &gt; 0', substring(&quot; &amp;&amp; 'heading' in thing&quot;, 1, 99 * boolean($followers[not(heading)])), ') thing.heading = headingOf(x, y);&#10;')" /></xsl:if>
      <xsl:text>  }
}
</xsl:text>
      <xsl:if test="$followers/heading and not(//aim or //chase or $seeking)"><xsl:call-template name="heading-of" /></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
