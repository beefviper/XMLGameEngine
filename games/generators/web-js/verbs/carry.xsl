<?xml version="1.0" encoding="UTF-8"?>
<!-- carry.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <carry />: a thing takes what it touches along with it, one at a time, until it
     drops it or either starts again. What is carried goes as fast as its carrier in
     the frame's move (ride.xsl), then is put where it is held. By what turns about its
     <pivot> it is held at that point of it, and goes as fast as the point does. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="carriers" select="$movable[ancestor-or-self::*/collisions//carry]" />
  <xsl:template match="collision[not(@edge)]/carry" mode="knows">
    <xsl:choose>
      <xsl:when test="$carriers/heading and $carriers[not(pivot) or count(. | $swinging) != count($swinging)]">by what is turned, but swings about no <xsl:text>&lt;pivot&gt;</xsl:text></xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="action/drop | timer/drop | collision/drop" mode="knows">
    <xsl:if test="not(count(ancestor::*[self::object or self::group][1]/descendant-or-self::* | $carriers) &lt; count(ancestor::*[self::object or self::group][1]/descendant-or-self::*) + count($carriers))">of what carries nothing</xsl:if>
  </xsl:template>
  <xsl:variable name="drops" select="//drop[not(ancestor::actions//pick)]" />

  <xsl:template match="carry" mode="asked"><xsl:param name="it" /><xsl:value-of select="concat('carry(', $it, ', other)')" /></xsl:template>
  <xsl:template match="drop" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('letDrop(', $it, ');')" /></xsl:template>

  <xsl:template name="carrier-list">
    <xsl:param name="outside" select="false()" />
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$carriers[not($outside and ancestor-or-self::*/@in = 'scenes')]" /></xsl:call-template>
  </xsl:template>

  <xsl:template match="carry" mode="function-of">
    <xsl:variable name="told" select="//carry[following-sibling::*]" />
    <xsl:text>
// A thing takes another along, from whatever had it</xsl:text><xsl:if test="$drops">, but not one it has just put
// down and still touches</xsl:if><xsl:text>.
function carry(thing, other) {
  if (thing.carried === other</xsl:text><xsl:if test="$drops"> || thing.dropped === other</xsl:if><xsl:text>) return</xsl:text><xsl:if test="$told"> false</xsl:if><xsl:text>;
  putDown(other);
  thing.carried = other;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$carriers/pivot"><xsl:text>  // where the middle of it is from the hinge, as the thing is turned now
  const middle = middleOfBox(other);
  const hinge = hingeOf(thing);
  thing.held = { x: middle.x - hinge.x, y: middle.y - hinge.y, heading: thing.heading };
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  thing.held = { x: other.x - thing.x, y: other.y - thing.y };
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$told"><xsl:text>  return true;&#10;</xsl:text></xsl:if>
    <xsl:text>}

// Nothing carries it any more.
function putDown(thing) {
  for (const carrier of </xsl:text><xsl:call-template name="carrier-list" /><xsl:text>) {
    if (carrier.carried === thing) carrier.carried = undefined;
  }
}
</xsl:text>
  </xsl:template>
  <xsl:template match="drop" mode="function-of">
    <xsl:if test="$drops"><xsl:text>
function letDrop(thing) {
  if (!thing.carried) return;
  thing.dropped = thing.carried;
  thing.carried = undefined;
}
</xsl:text></xsl:if>
  </xsl:template>

  <!-- As a thing starts again it carries nothing, and nothing carries it. -->
  <xsl:template match="object | member | group" mode="carry-back">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:if test="$carriers">
      <xsl:variable name="kind" select="self::object | self::group | self::member/parent::group" />
      <xsl:variable name="names" select="$kind/ancestor-or-self::*[self::object or self::group]/@name | self::member/@name" />
      <xsl:variable name="class" select="$kind/ancestor-or-self::*[@class][1]/@class" />
      <xsl:if test="count($kind | $carriers) = count($carriers)"><xsl:value-of select="concat($indent, $it, '.carried = undefined;&#10;')" /></xsl:if>
      <xsl:if test="$carriers/ancestor-or-self::*/collisions//carry/ancestor::collision[@class = $class or @object = $names]"><xsl:value-of select="concat($indent, 'putDown(', $it, ');&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="carrying">
    <xsl:if test="$carriers">
      <xsl:text>
// What is carried goes as its carrier does this frame.
function takeAlong() {
  for (const thing of </xsl:text><xsl:call-template name="carrier-list" /><xsl:text>) {
    const { carried } = thing;
    if (carried) carried.riding = { velocityX: thing.velocityX - carried.velocityX, velocityY: thing.velocityY - carried.velocityY };
  }
}

// After the move it is where it is held, wherever its carrier was stopped</xsl:text><xsl:if test="$drops">. What was
// put down can be taken again once its carrier is off it</xsl:if><xsl:text>.
function holdAll() {
  for (const thing of </xsl:text><xsl:call-template name="carrier-list" /><xsl:text>) {
    const { carried, held</xsl:text><xsl:if test="$drops">, dropped</xsl:if><xsl:text> } = thing;
    if (carried) {
</xsl:text>
      <xsl:choose>
        <xsl:when test="$carriers/pivot"><xsl:text>      const turned = thing.heading - held.heading;
      const hinge = hingeOf(thing);
      const point = {
        x: hinge.x + held.x * </xsl:text><xsl:value-of select="$exact-cosine" /><xsl:text>(turned) - held.y * </xsl:text><xsl:value-of select="$exact-sine" /><xsl:text>(turned),
        y: hinge.y + held.x * </xsl:text><xsl:value-of select="$exact-sine" /><xsl:text>(turned) + held.y * </xsl:text><xsl:value-of select="$exact-cosine" /><xsl:text>(turned),
      };
      const speed = speedAt(thing, point);
      carried.x = point.x - carried.width / 2;
      carried.y = point.y - carried.height / 2;
      carried.velocityX = speed.x;
      carried.velocityY = speed.y;
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>      carried.x = thing.x + held.x;
      carried.y = thing.y + held.y;
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>    }
</xsl:text>
      <xsl:if test="$drops"><xsl:text>    if (dropped &amp;&amp; !(dropped.x &lt; thing.x + thing.width &amp;&amp; thing.x &lt; dropped.x + dropped.width
      &amp;&amp; dropped.y &lt; thing.y + thing.height &amp;&amp; thing.y &lt; dropped.y + dropped.height)) thing.dropped = undefined;
</xsl:text></xsl:if>
      <xsl:text>  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
