<?xml version="1.0" encoding="UTF-8"?>
<!-- ride.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <ride />: taken along by what it touches, for as long as it does. Whatever asks how
     fast a thing goes then asks goesX and goesY. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision[not(@edge)]/ride" mode="knows"><xsl:if test="node() and $in-parts">where what touches is in parts</xsl:if></xsl:template>
  <xsl:variable name="riders" select="//collision/ride | //collision/carry" />

  <xsl:variable name="flowing" select="$movable[surface/flow]" />
  <xsl:variable name="shares" select="//collision/ride[node()]" />
  <xsl:variable name="shared-unlesses" select="//collision/@unless[. = ancestor::*[self::object or self::group]/collisions/collision[ride[node()]]/@class]" />
  <xsl:template match="ride[node()][following-sibling::*]" mode="knows" priority="2">with something done only if it rides</xsl:template>

  <!-- if (isMostlyOn(frog, [other], 0.33)) frog.riding = other; -->
  <xsl:template match="ride" mode="do">
    <xsl:param name="it" />
    <xsl:if test="node()"><xsl:value-of select="concat('if (isMostlyOn(', $it, ', [other], ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>)) </xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="$flowing"><xsl:value-of select="concat('ride(', $it, ', other);')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($it, '.riding = other;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="ride" mode="function-of">
    <xsl:if test="$flowing"><xsl:text>
// A thing is taken along by what it is on, at that one's speed and as fast as its ground
// flows. Of several that flow, the one nearest its middle has it.
function ride(thing, other) {
  const { x, y, width, height, velocityX = 0, velocityY = 0, flowX = 0, flowY = 0 } = other;
  let far = 0;
  if ('flowX' in other || 'flowY' in other) {
    const middleX = thing.x + thing.width / 2;
    const middleY = thing.y + thing.height / 2;
    far = Math.hypot(middleX - Math.max(x, Math.min(middleX, x + width)), middleY - Math.max(y, Math.min(middleY, y + height)));
    if (thing.riding?.far &lt; far) return;
  }
  thing.riding = { velocityX: velocityX + flowX, velocityY: velocityY + flowY, far };
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="riding-share">
    <xsl:if test="$shares">
      <xsl:text>
// Whether a thing is on one of some others by so much of the smaller of the two.
function isMostlyOn(thing, others, share) {
  return others.some(other =&gt; {
</xsl:text>
      <xsl:if test="$hides"><xsl:text>    if (!other.visible) return false;&#10;</xsl:text></xsl:if>
      <xsl:if test="$untouched"><xsl:text>    if (other.touchable === false) return false;&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$boxed or $in-parts"><xsl:text>    const its = solidPart(thing);
    const that = solidPart(other);
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    const its = thing;
    const that = other;
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>    const across = Math.min(its.x + its.width, that.x + that.width) - Math.max(its.x, that.x);
    const down = Math.min(its.y + its.height, that.y + that.height) - Math.max(its.y, that.y);
    return across &gt; 0 &amp;&amp; down &gt; 0
      &amp;&amp; across * down &gt;= share * Math.min(its.width * its.height, that.width * that.height);
  });
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- thing.velocityX, or goesX(thing) -->
  <xsl:template name="goes">
    <xsl:param name="it" select="'thing'" />
    <xsl:param name="axis" />
    <xsl:choose>
      <xsl:when test="$whole-speeds"><xsl:value-of select="concat('(', $it, '.pace', $axis, ' ?? 0)')" /></xsl:when>
      <xsl:when test="$riders or $striding"><xsl:value-of select="concat('goes', $axis, '(', $it, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($it, '.velocity', $axis)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="riding">
    <xsl:if test="$riders and not($striding or $whole-speeds)">
      <xsl:text>
// How fast a thing goes, with what takes it along.
function goesX({ velocityX, riding }) {
  return velocityX + (riding?.velocityX ?? 0);
}

function goesY({ velocityY, riding }) {
  return velocityY + (riding?.velocityY ?? 0);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$striding and not($whole-speeds)">
      <xsl:variable name="rides"><xsl:if test="$riders">, riding</xsl:if></xsl:variable>
      <xsl:text>
// How fast a thing goes this frame</xsl:text><xsl:if test="$riders">, with what takes it along</xsl:if><xsl:text>: what is stepped, only as it steps.
function goesX({ velocityX, stride = 1</xsl:text><xsl:value-of select="$rides" /><xsl:text> }) {
  return velocityX * stride</xsl:text><xsl:if test="$riders"> + (riding?.velocityX ?? 0)</xsl:if><xsl:text>;
}

function goesY({ velocityY, stride = 1</xsl:text><xsl:value-of select="$rides" /><xsl:text> }) {
  return velocityY * stride</xsl:text><xsl:if test="$riders"> + (riding?.velocityY ?? 0)</xsl:if><xsl:text>;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
